#!/usr/bin/env python3
"""Scarica i modelli 3D CC0 elencati qui sotto e li mette in assets/modelli/animali/cc0/.

Uso (dalla cartella del progetto):
    python3 tools/modelli/importa_cc0.py [cartella_cache]

Serve git. Il pacchetto si scarica a commit fisso da un mirror su GitHub (dal cloud
kenney.nl e opengameart non si raggiungono) in una cache fuori dal progetto (di serie
~/.cache/pianvecchio_modelli), e si prende solo il file che serve. Poi riscrive
docs/CREDITI_MODELLI.md. Gli FBX li importa Godot da solo (con le animazioni); come
stanno nel gioco (scala, verso, colori) lo decidono le scene
`<animale>.tscn` scritte da tools/modelli/genera_natura.py.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "modelli", "animali", "cc0")
CREDITS = os.path.join(ROOT, "docs", "CREDITI_MODELLI.md")

PACCHETTI = {
	"quaternius_fattoria": {
		"nome": "Farm Animals Pack, di Quaternius",
		"autore": "Quaternius (quaternius.com)",
		"git": "https://github.com/zuujis-cc0/opengameart-quaternius-3d-art",
		"commit": "dda1b40070b1a3a40711713a373caf404405108d",
		"cartella": "lowpoly-animated-farm-animal-pack/Farm Animals by @Quaternius/Farm Animals by @Quaternius",
		"licenza": "CC0 1.0 (License.txt del pacchetto)",
	},
}

## file nel pacchetto -> nome nel progetto
MODELLI = [
	("quaternius_fattoria", "FBX/Cow.fbx", "mucca.fbx"),
	("quaternius_fattoria", "FBX/Pig.fbx", "maiale.fbx"),
	("quaternius_fattoria", "FBX/Sheep.fbx", "pecora.fbx"),
	("quaternius_fattoria", "FBX/Horse.fbx", "cavallo.fbx"),
]


def _run(cmd: list[str]) -> str:
	return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout


def fetch(cache: str, key: str) -> str:
	p = PACCHETTI[key]
	dest = os.path.join(cache, key)
	if not os.path.isdir(os.path.join(dest, ".git")):
		_run(["git", "clone", "-q", "--filter=blob:none", "--no-checkout", p["git"], dest])
	_run(["git", "-C", dest, "fetch", "-q", "--depth", "1", "origin", p["commit"]])
	return dest


def checkout(dest: str, key: str, src: str) -> str:
	p = PACCHETTI[key]
	rel = "/".join(x for x in (p["cartella"], src) if x)
	_run(["git", "-C", dest, "checkout", "-q", p["commit"], "--", rel])
	return os.path.join(dest, rel)


def write_credits() -> None:
	lines = [
		"# Crediti dei modelli 3D",
		"",
		"Quasi tutti i modelli del gioco sono generati da codice (`tools/modelli/`).",
		"Questi vengono da pacchetti CC0 (pubblico dominio: si possono usare senza citare,",
		"ma lo facciamo volentieri). Si scaricano con `python3 tools/modelli/importa_cc0.py`.",
		"",
		"| File | Pacchetto | Autore | Licenza | Fonte |",
		"| --- | --- | --- | --- | --- |",
	]
	for key, src, dst in MODELLI:
		p = PACCHETTI[key]
		lines.append(f"| `assets/modelli/animali/cc0/{dst}` | {p['nome']} (`{src}`) | {p['autore']} | {p['licenza']} | {p['git']} @ `{p['commit'][:10]}` |")
	with open(CREDITS, "w", encoding="utf-8") as f:
		f.write("\n".join(lines) + "\n")


def main() -> None:
	cache = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/.cache/pianvecchio_modelli")
	os.makedirs(cache, exist_ok=True)
	os.makedirs(OUT, exist_ok=True)
	for key, src, dst in MODELLI:
		dest = fetch(cache, key)
		path = checkout(dest, key, src)
		shutil.copyfile(path, os.path.join(OUT, dst))
		print(f"{dst} <- {src}")
	write_credits()


if __name__ == "__main__":
	main()
