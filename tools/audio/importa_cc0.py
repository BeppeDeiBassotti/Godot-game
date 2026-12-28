#!/usr/bin/env python3
"""Scarica i suoni CC0 elencati in sorgenti_cc0.py e li mette in assets/audio/ come OGG.

Uso (dalla cartella del progetto):
    python3 tools/audio/importa_cc0.py [cartella_cache] [id ...]

Con uno o più id (senza variante, es. `campana cinguettio`) converte solo quelli e
lascia gli altri file come sono; pulizia e crediti si fanno sempre.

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

from sorgenti_cc0 import PACCHETTI, SUONI, id_base, ids_coperti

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


def convert(src: str, dst: str, opz: dict) -> None:
	"""Converte un file secondo le opzioni della sua riga (elenco in sorgenti_cc0.py)."""
	loop: bool = opz.get("loop", False)
	max_len: float | None = opz.get("taglia")
	# un po' di margine: molte registrazioni superano lo zero e il file di passaggio le taglierebbe
	chain = [f"aresample={RATE}", "volume=-15dB"]
	if "inizio" in opz:
		chain += [f"atrim=start={opz['inizio']}", "asetpts=PTS-STARTPTS"]
		if max_len:
			chain.append(f"atrim=end={max_len}")
	if "passa_alto" in opz:
		chain += [f"highpass=f={opz['passa_alto']}"] * 2  # due volte: taglio più ripido
	if "semitoni" in opz:
		chain += [f"asetrate={round(RATE * 2 ** (opz['semitoni'] / 12))}", f"aresample={RATE}"]
	tmp = dst + ".tmp.wav"
	tmp2 = dst + ".tmp2.wav"
	_filter(src, tmp, ",".join(chain))
	# da qui il picco è 0 dB: la soglia del silenzio vale uguale per le registrazioni forti e piano
	chain = [f"volume={-peak_db(tmp):.2f}dB"]
	# un suono in loop resta intero: tagliare il silenzio o sfumare la fine farebbe un salto
	if not loop:
		chain.append("silenceremove=start_periods=1:start_threshold=-50dB,"
			"areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse")
	if max_len:
		chain.append(f"atrim=0:{max_len},afade=t=out:st={max(0.0, max_len - 0.15)}:d=0.15")
	if "soglia" in opz:
		chain.append(f"agate=threshold={opz['soglia']}dB:ratio=9:range=0.01:attack=0.5:release=50:detection=peak")
	if "spinta" in opz:
		chain.append(f"alimiter=level_in={opz['spinta']}dB:limit=0.9:attack=1:release=60:level=disabled")
	if "ripeti" in opz:
		times: list[float] = opz["ripeti"]
		chain[-1] += f",asplit={len(times)}" + "".join(f"[c{i}]" for i in range(len(times)))
		chain[-1] += "".join(f";[c{i}]adelay={round(at * 1000)}[d{i}]" for i, at in enumerate(times))
		chain[-1] += ";" + "".join(f"[d{i}]" for i in range(len(times)))
		chain[-1] += f"amix=inputs={len(times)}:duration=longest:normalize=0,volume=-3dB"
	_filter(tmp, tmp2, ",".join(chain))
	gain = 20.0 * math.log10(opz.get("picco", 0.8)) - peak_db(tmp2)
	_run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp2, "-af", f"volume={gain:.2f}dB",
		"-c:a", "libvorbis", "-q:a", QUALITY, dst])
	os.remove(tmp)
	os.remove(tmp2)


def _filter(src: str, dst: str, graph: str) -> None:
	_run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-filter_complex",
		"[0:a]aformat=channel_layouts=mono," + graph, "-c:a", "pcm_s24le", dst])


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
		if id_base(f[:-4]) in covered:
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
	only = set(sys.argv[2:])
	unknown = only - ids_coperti()
	if unknown:
		sys.exit("Id che non sono in sorgenti_cc0.py: " + ", ".join(sorted(unknown)))
	os.makedirs(cache, exist_ok=True)
	folders: dict[str, str] = {}
	for nome, key, src, opz in SUONI:
		if only and id_base(nome) not in only:
			continue
		if key not in folders:
			print("Pacchetto", PACCHETTI[key]["nome"])
			folders[key] = fetch(cache, key)
		dst = os.path.join(OUT, nome + ".ogg")
		convert(checkout(folders[key], key, src), dst, opz)
		if opz.get("loop", False):
			mark_loop(dst)
		print("  ", nome, "<-", src)
	remove_generated()
	remove_stale_ogg()
	write_credits()
	print("Crediti in", os.path.relpath(CREDITS, ROOT))


if __name__ == "__main__":
	main()
