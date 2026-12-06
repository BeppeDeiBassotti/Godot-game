#!/usr/bin/env python3
"""Scarica i suoni CC0 elencati in sorgenti_cc0.py e li mette in assets/audio/ come OGG.

Uso (dalla cartella del progetto):
    python3 tools/audio/importa_cc0.py [cartella_cache]

Serve git e ffmpeg. I pacchetti si scaricano (a commit fisso) in una cartella di
cache fuori dal progetto (di serie ~/.cache/pianvecchio_audio). Per ogni suono:
mono, 44,1 kHz, silenzio iniziale e finale tolto, picco normalizzato, OGG Vorbis.
Poi toglie i vecchi .wav generati con lo stesso id e riscrive docs/CREDITI_AUDIO.md.
"""
from __future__ import annotations

import math
import os
import subprocess
import sys

from sorgenti_cc0 import PACCHETTI, SUONI, ids_coperti

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio")
CREDITS = os.path.join(ROOT, "docs", "CREDITI_AUDIO.md")
RATE = 44100
QUALITY = "3"  # Vorbis -q: 3 basta per effetti brevi e tiene i file piccoli


def _run(cmd: list[str]) -> str:
	return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout


def fetch(cache: str, key: str) -> str:
	"""Clona il pacchetto alla versione fissata; restituisce la cartella dei suoni."""
	p = PACCHETTI[key]
	dest = os.path.join(cache, key)
	if not os.path.isdir(os.path.join(dest, ".git")):
		_run(["git", "clone", "-q", "--filter=blob:none", "--no-checkout", p["git"], dest])
	_run(["git", "-C", dest, "fetch", "-q", "--depth", "1", "origin", p["commit"]])
	return dest


def checkout(dest: str, key: str, src: str) -> str:
	"""Scarica solo il file che serve (i pacchetti di OpenGameArt pesano centinaia di mega)."""
	p = PACCHETTI[key]
	rel = "/".join(x for x in (p["cartella"], src) if x)
	_run(["git", "-C", dest, "checkout", "-q", p["commit"], "--", rel])
	return os.path.join(dest, rel)


def peak_db(path: str) -> float:
	"""Picco del file in dB (da ffmpeg volumedetect)."""
	err = subprocess.run(
		["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "volumedetect", "-f", "null", "-"],
		check=True, capture_output=True, text=True).stderr
	for line in err.splitlines():
		if "max_volume:" in line:
			return float(line.split("max_volume:")[1].split("dB")[0])
	return 0.0


def convert(src: str, dst: str, peak: float, max_len: float | None, loop: bool = False) -> None:
	# un suono in loop resta intero: tagliare il silenzio o sfumare la fine farebbe un salto
	trim = "anull" if loop else ("silenceremove=start_periods=1:start_threshold=-50dB,"
		"areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse")
	tmp = dst + ".tmp.wav"
	chain = trim + (f",atrim=0:{max_len},afade=t=out:st={max(0.0, max_len - 0.15)}:d=0.15" if max_len else "")
	_run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-ac", "1", "-ar", str(RATE), "-af", chain, tmp])
	gain = 20.0 * math.log10(peak) - peak_db(tmp)
	_run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-af", f"volume={gain:.2f}dB",
		"-c:a", "libvorbis", "-q:a", QUALITY, dst])
	os.remove(tmp)


def mark_loop(dst: str) -> None:
	"""Il loop dei suoni d'ambiente sta nel .import (Godot lo rilegge al prossimo import)."""
	imp = dst + ".import"
	if os.path.exists(imp):
		text = open(imp, encoding="utf-8").read().replace("loop=false", "loop=true")
	else:
		text = '[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\nloop=true\nloop_offset=0\n'
	with open(imp, "w", encoding="utf-8") as f:
		f.write(text)


def remove_generated() -> None:
	"""Toglie i .wav generati che ora arrivano da una registrazione."""
	covered = ids_coperti()
	for f in sorted(os.listdir(OUT)):
		if not f.endswith(".wav"):
			continue
		base = f[:-4]
		parts = base.rsplit("_", 1)
		sid = parts[0] if len(parts) == 2 and parts[1].isdigit() else base
		if sid in covered:
			for extra in (f, f + ".import"):
				if os.path.exists(os.path.join(OUT, extra)):
					os.remove(os.path.join(OUT, extra))
			print("   tolto il generato", f)


def remove_stale_ogg() -> None:
	"""Toglie gli OGG che non sono più nell'elenco."""
	wanted = {nome + ".ogg" for nome, *_ in SUONI}
	for f in sorted(os.listdir(OUT)):
		if f.endswith(".ogg") and f not in wanted:
			for extra in (f, f + ".import"):
				if os.path.exists(os.path.join(OUT, extra)):
					os.remove(os.path.join(OUT, extra))
			print("   tolto", f)


def write_credits() -> None:
	lines = [
		"# Crediti dei suoni",
		"",
		"Generato da `tools/audio/importa_cc0.py`: non modificarlo a mano, cambia `tools/audio/sorgenti_cc0.py`.",
		"",
		"Tutti i suoni registrati del gioco sono **CC0 1.0** (pubblico dominio): si possono usare,",
		"modificare e ridistribuire senza obblighi. I crediti qui sotto sono una cortesia.",
		"Gli altri suoni in `assets/audio/` (`.wav`) sono generati da codice (`tools/audio/genera_suoni.py`).",
		"",
		"## Pacchetti",
		"",
		"| Pacchetto | Autore | Licenza | Fonte originale | Copia scaricata |",
		"| --- | --- | --- | --- | --- |",
	]
	for p in PACCHETTI.values():
		git = p["git"].removesuffix(".git")
		lines.append(f"| {p['nome']} | {p['autore']} | {p['licenza']} | {p['originale']} | {git} (commit `{p['commit'][:7]}`) |")
	lines += ["", "## Suoni", "", "| File nel gioco | Pacchetto | Autore | File originale |", "| --- | --- | --- | --- |"]
	for nome, key, src, opz in SUONI:
		autore = opz.get("autore", PACCHETTI[key]["autore"])
		fonte = f" ([fonte]({opz['fonte']}))" if "fonte" in opz else ""
		lines.append(f"| `{nome}.ogg` | {PACCHETTI[key]['nome']} | {autore}{fonte} | `{src}` |")
	with open(CREDITS, "w", encoding="utf-8") as f:
		f.write("\n".join(lines) + "\n")


def main() -> None:
	cache = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/.cache/pianvecchio_audio")
	os.makedirs(cache, exist_ok=True)
	folders: dict[str, str] = {}
	for nome, key, src, opz in SUONI:
		if key not in folders:
			print("Pacchetto", PACCHETTI[key]["nome"])
			folders[key] = fetch(cache, key)
		dst = os.path.join(OUT, nome + ".ogg")
		convert(checkout(folders[key], key, src), dst,
			opz.get("picco", 0.8), opz.get("taglia"), opz.get("loop", False))
		if opz.get("loop", False):
			mark_loop(dst)
		print("  ", nome, "<-", src)
	remove_generated()
	remove_stale_ogg()
	write_credits()
	print("Crediti in", os.path.relpath(CREDITS, ROOT))


if __name__ == "__main__":
	main()
