"""Genera il modello del Lungo, la creatura che segue chi va per i boschi di notte.

Uso (dalla cartella del progetto):
    python3 tools/modelli/genera_creatura.py

Scrive assets/modelli/creature/lungo.glb. Design originale (scheda nel
docs/sistemi/combattimento.md, sezione "Il Lungo"): alto quasi tre metri, curvo,
magrissimo, con le costole che si vedono e le braccia che arrivano alle ginocchia.
Sulle spalle porta una pelle scura a brandelli, come se l'avesse presa a qualcuno;
la testa è un teschio lungo da cervo, con un palco storto e un corno spezzato.

Il modello ha quattro nodi con il loro perno, così il gioco li muove da codice
(actors/stalker/stalker.gd): `Corpo` (gambe, busto, pelle), `Testa` (perno sul collo),
`BraccioS` e `BraccioD` (perno sulla spalla). Gli occhi accesi non sono nella palette:
li aggiunge il gioco (sono l'unica "luce" del Lungo). Davanti = -Z, piedi a y = 0.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from lowpoly import Mesh, add, cross, dot, mul, newell, norm, save_glb, sub, write_palette  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "modelli" / "creature"

PELLE = "pelle_lungo"
PELO = "pelo_lungo"
PALCO = "palco_lungo"
ORBITA = "orbita"
OSSO = "osso_lungo"

# Perni (devono restare uguali a Stalker.HEAD_PIVOT e ARM_PIVOT in actors/stalker/stalker.gd).
HEAD_PIVOT = (0.0, 2.42, -0.62)
ARM_PIVOT = (0.31, 2.16, -0.36)


def bone(m: Mesh, a, b, r0: float, r1: float, color: str, sides: int = 4, rot: float = 0.0) -> None:
	"""Un osso a sezione poligonale da `a` a `b`, largo r0 in cima e r1 in fondo."""
	v = norm(sub(b, a))
	ref = (0.0, 0.0, 1.0) if abs(v[2]) < 0.9 else (1.0, 0.0, 0.0)
	u = norm(cross(v, ref))
	w = norm(cross(v, u))
	ring_a, ring_b = [], []
	for i in range(sides):
		ang = rot + math.tau * i / sides
		d = add(mul(u, math.cos(ang)), mul(w, math.sin(ang)))
		ring_a.append(add(a, mul(d, r0)))
		ring_b.append(add(b, mul(d, r1)))
	# tappi: rivolti verso fuori
	cap_a = ring_a if dot(newell(ring_a), v) < 0 else list(reversed(ring_a))
	m.face(cap_a, color)
	if r1 > 1e-4:
		cap_b = ring_b if dot(newell(ring_b), v) > 0 else list(reversed(ring_b))
		m.face(cap_b, color)
	axis_mid = mul(add(a, b), 0.5)
	for i in range(sides):
		j = (i + 1) % sides
		quad = [ring_a[i], ring_a[j], ring_b[j], ring_b[i]] if r1 > 1e-4 else [ring_a[i], ring_a[j], b]
		mid = mul(add(ring_a[i], ring_a[j]), 0.5)
		out = sub(mid, axis_mid)
		if dot(newell(quad), out) < 0:
			quad = list(reversed(quad))
		m.face(quad, color)


def corpo() -> Mesh:
	m = Mesh()
	hip = (0.0, 1.42, 0.04)
	chest = (0.0, 2.2, -0.36)
	for sx in (-1, 1):
		# gambe da bestia: coscia indietro, ginocchio avanti, garretto alto, piede lungo
		h = (sx * 0.15, 1.42, 0.04)
		knee = (sx * 0.19, 0.86, -0.2)
		hock = (sx * 0.18, 0.32, 0.16)
		toe = (sx * 0.18, 0.0, -0.18)
		bone(m, h, knee, 0.085, 0.055, PELLE)
		bone(m, knee, hock, 0.055, 0.035, PELLE)
		bone(m, hock, (toe[0], 0.04, toe[2]), 0.035, 0.028, PELLE)
		# tre dita lunghe a terra
		for k, dx in enumerate((-0.05, 0.0, 0.05)):
			bone(m, (toe[0] + dx * 0.5, 0.04, toe[2]), (toe[0] + dx, 0.0, toe[2] - 0.12 - 0.03 * (k == 1)), 0.016, 0.006, OSSO, 3)
	# bacino e busto curvo
	bone(m, (0.0, 1.32, 0.06), hip, 0.16, 0.15, PELLE)
	waist = (0.0, 1.72, -0.06)
	bone(m, hip, waist, 0.13, 0.1, PELLE)  # vita strettissima
	bone(m, waist, chest, 0.12, 0.2, PELLE, 4, math.pi / 4)
	# costole che si vedono: strisce chiare sul davanti
	for k in range(4):
		t = 0.25 + 0.17 * k
		c = add(mul(waist, 1 - t), mul(chest, t))
		c = (c[0], c[1], c[2] - 0.085 - 0.07 * t)
		half = 0.07 + 0.08 * t
		m.obox(c, (1.0, 0.0, 0.0), (0.0, 1.0, 0.35), half * 2.0, 0.022, 0.03, OSSO)
	# collo lungo verso la testa
	bone(m, chest, (HEAD_PIVOT[0], HEAD_PIVOT[1] - 0.02, HEAD_PIVOT[2] + 0.04), 0.07, 0.05, PELLE)
	# spalle ossute
	bone(m, (-ARM_PIVOT[0] - 0.02, ARM_PIVOT[1], ARM_PIVOT[2]), (ARM_PIVOT[0] + 0.02, ARM_PIVOT[1], ARM_PIVOT[2]), 0.07, 0.07, PELLE)
	# la pelle presa a qualcuno: una gobba di pelo sulle spalle e brandelli sulla schiena
	bone(m, (0.0, 1.86, 0.1), (0.0, 2.34, -0.26), 0.17, 0.27, PELO, 6, 0.35)
	bone(m, (0.0, 2.3, -0.22), (0.0, 2.44, -0.4), 0.26, 0.12, PELO, 6, 0.1)
	for k, (x, length) in enumerate(((-0.2, 0.75), (-0.1, 1.05), (0.0, 0.6), (0.1, 0.95), (0.2, 0.7))):
		top = (x, 1.98, 0.16 + 0.02 * (k % 2))
		bone(m, top, (x * 1.3, 1.98 - length, 0.24 + 0.05 * (k % 3)), 0.06, 0.02, PELO, 3, 0.3 * k)
	# brandelli davanti sulle spalle
	for sx in (-1, 1):
		bone(m, (sx * 0.34, 2.22, -0.3), (sx * 0.4, 1.78, -0.42), 0.05, 0.015, PELO, 3)
	return m


def testa() -> Mesh:
	"""Teschio lungo da cervo, con il perno sul collo (origine). Muso verso -Z."""
	m = Mesh()
	# cranio
	m.box((-0.12, -0.08, -0.26), (0.12, 0.15, 0.02), OSSO)
	# muso lungo che si stringe
	bone(m, (0.0, 0.02, -0.24), (0.0, -0.03, -0.62), 0.11, 0.05, OSSO, 4, math.pi / 4)
	# orbite scure, un po' sporgenti (gli occhi accesi li mette il gioco davanti a queste)
	for sx in (-1, 1):
		m.box((sx * 0.125 - 0.035, 0.0, -0.25), (sx * 0.125 + 0.035, 0.07, -0.17), ORBITA)
	# narici
	m.box((-0.035, 0.0, -0.64), (0.035, 0.03, -0.6), ORBITA)
	# mascella appena aperta, con i denti
	bone(m, (0.0, -0.11, -0.18), (0.0, -0.15, -0.55), 0.06, 0.03, OSSO, 4, math.pi / 4)
	for k in range(5):
		z = -0.28 - 0.06 * k
		m.box((-0.03, -0.11, z - 0.012), (0.03, -0.075, z + 0.012), "osso")
	# palco: storto, un ramo spezzato a sinistra
	for sx in (-1, 1):
		base = (sx * 0.08, 0.13, -0.08)
		p1 = (sx * 0.24, 0.42, -0.02)
		bone(m, base, p1, 0.03, 0.024, PALCO)
		bone(m, p1, (sx * 0.16, 0.6, -0.22), 0.02, 0.008, PALCO, 4)
		if sx > 0:
			p2 = (0.36, 0.74, 0.06)
			bone(m, p1, p2, 0.024, 0.018, PALCO)
			bone(m, p2, (0.54, 0.92, 0.0), 0.016, 0.006, PALCO)
			bone(m, p2, (0.3, 1.0, 0.14), 0.016, 0.006, PALCO)
			bone(m, (0.3, 0.6, 0.02), (0.46, 0.66, -0.12), 0.013, 0.005, PALCO)
		else:
			bone(m, p1, (-0.3, 0.55, 0.1), 0.024, 0.022, PALCO)  # spezzato: finisce tronco
	return m


def braccio(sx: int) -> Mesh:
	"""Braccio lunghissimo con il perno sulla spalla; arriva alle ginocchia."""
	m = Mesh()
	elbow = (sx * 0.06, -0.7, 0.06)
	wrist = (sx * 0.03, -1.36, -0.06)
	bone(m, (0.0, 0.0, 0.0), elbow, 0.06, 0.042, PELLE)
	bone(m, elbow, wrist, 0.042, 0.03, PELLE)
	# palmo e quattro dita lunghe, un po' piegate
	palm = (sx * 0.03, -1.46, -0.08)
	bone(m, wrist, palm, 0.034, 0.04, PELLE, 4, math.pi / 4)
	for k, off in enumerate((-0.045, -0.015, 0.015, 0.045)):
		knuckle = (palm[0] + sx * off * 0.3, palm[1] - 0.02, palm[2] + off)
		mid = (knuckle[0], knuckle[1] - 0.2 - 0.03 * (k in (1, 2)), knuckle[2] - 0.05)
		tip = (mid[0], mid[1] - 0.14, mid[2] + 0.04)
		bone(m, knuckle, mid, 0.013, 0.01, PELLE, 3)
		bone(m, mid, tip, 0.01, 0.003, OSSO, 3)
	return m


def main() -> None:
	write_palette(ROOT / "assets" / "modelli" / "palette.png")
	OUT.mkdir(parents=True, exist_ok=True)
	nodes = [
		("Corpo", corpo(), True),
		("Testa", testa(), True, HEAD_PIVOT),
		("BraccioS", braccio(-1), True, (-ARM_PIVOT[0], ARM_PIVOT[1], ARM_PIVOT[2])),
		("BraccioD", braccio(1), True, ARM_PIVOT),
	]
	save_glb(OUT / "lungo.glb", nodes, "../palette.png")
	tris = sum(n[1].triangle_count() for n in nodes)
	print(f"lungo: {tris} triangoli")


if __name__ == "__main__":
	main()
