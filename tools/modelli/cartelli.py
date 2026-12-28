"""Cartelli del paese: benvenuto, segnavia delle strade, divieti nel bosco, fermata, miniera.

Uso (dalla cartella del progetto), rifà solo i modelli dei cartelli:
    python3 tools/modelli/cartelli.py

Solo volumi pieni (niente superfici sottili appoggiate). Le scritte non stanno nel modello:
sono nodi `Scritta` (world/scritta.gd), lettere in rilievo che si cambiano nell'editor,
nelle scene di world/cartelli/. Il davanti di ogni cartello guarda +Z.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from lowpoly import Mesh  # noqa: E402

SASSI = ("muro_a", "muro_b", "muro_c", "muro_d", "muro_e")
LOSE = ("losa_a", "losa_b", "losa_c", "losa_e")


def palo(m: Mesh, x: float, z: float, y1: float, r: float = 0.085, color: str = "asse_scura_a", storto: float = 0.0) -> None:
	"""Palo di tronco a sette lati, appena rastremato, con la testa smussata più chiara."""
	pezzo = Mesh()
	pezzo.frustum((0, 0, 0), r * 1.1, r, -0.15, y1 - 0.06, 7, color, rot=x * 3 + 0.4)
	pezzo.frustum((0, 0, 0), r, r * 0.6, y1 - 0.06, y1, 7, "asse_testa", rot=x * 3 + 0.4)
	m.add_mesh(pezzo.transformed(lambda p: (p[0] + p[1] * storto, p[1], p[2])), (x, 0, z))


def sassi_al_piede(m: Mesh, x: float, z: float, seed: int, r: float = 0.17) -> None:
	"""Mucchietto di pietre che tiene fermo il palo, con un po' di muschio."""
	rng = random.Random(seed)
	n = 6
	for i in range(n):
		a = math.tau * i / n + rng.uniform(-0.2, 0.2)
		s = rng.uniform(0.08, 0.12)
		m.lathe([(0.0, -0.1), (s, -0.06), (s * 1.05, 0.04), (s * 0.55, s * 1.1), (0.0, s * 1.2)], 5, rng.choice(SASSI), center=(x + math.cos(a) * r, 0.0, z + math.sin(a) * r), rot=rng.random() * 3)
	m.lathe([(0.0, 0.0), (0.12, 0.0), (0.1, 0.13), (0.0, 0.16)], 6, "muschio", center=(x, 0, z))


def asse(m: Mesh, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, color: str, seed: int, dente: float = 0.03) -> None:
	"""Asse orizzontale spessa con le teste segate non proprio dritte."""
	rng = random.Random(seed)
	d = lambda: rng.uniform(-dente, dente)  # noqa: E731
	g = 0.012  # le assi non sono righe perfette
	poly = [(x0 + d(), y0 + rng.uniform(0, g), z0), (x1 + d(), y0 + rng.uniform(0, g), z0), (x1 + d(), y1 - rng.uniform(0, g), z0), (x0 + d(), y1 - rng.uniform(0, g), z0)]
	m.extrude(poly, (0, 0, z1 - z0), color)


def tettuccio(m: Mesh, half_w: float, y: float, depth: float, seed: int) -> None:
	"""Tettuccio a due falde di lose vere sovrapposte, come sulle case."""
	rng = random.Random(seed)
	rise = depth * 0.62
	# le due falde di legno sotto e il colmo
	for s in (1, -1):
		poly = [(-half_w, y, s * depth), (half_w, y, s * depth), (half_w, y + rise, 0.0), (-half_w, y + rise, 0.0)]
		m.extrude(poly if s > 0 else poly[::-1], (0, 0.035, 0), "asse_scura_b")
		for row in range(2):
			n = 6 if row == 0 else 5
			w = (half_w * 2 + 0.08) / n
			for i in range(n):
				xa = -half_w - 0.04 + i * w
				f0, f1 = (-0.12, 0.6) if row == 0 else (0.42, 1.03)  # dal bordo (0) al colmo (1)
				lift = 0.035 + row * 0.028 + rng.uniform(0.0, 0.012)
				p = lambda f: (y + rise * f + lift, s * depth * (1 - f))  # noqa: E731
				f0 += rng.uniform(-0.05, 0.05)
				(ya, za), (yb, zb) = p(f0), p(f1)
				quad = [(xa, ya, za), (xa + w - 0.008, ya, za), (xa + w - 0.008, yb, zb), (xa, yb, zb)]
				m.extrude(quad if s > 0 else quad[::-1], (0, 0.03, 0), rng.choice(LOSE))
	m.box((-half_w - 0.05, y + rise + 0.05, -0.06), (half_w + 0.05, y + rise + 0.12, 0.06), "losa_d")


def cartello() -> tuple[Mesh, Mesh]:
	"""Benvenuto all'ingresso del paese: tre assi di larice tra due tronchi, sotto un
	tettuccio di lose. Le assi stanno a 1,26–2,02 m; le scritte davanti, a z = 0,13."""
	m, c = Mesh(), Mesh()
	for x in (-0.86, 0.86):
		palo(m, x, 0.0, 2.2)
		sassi_al_piede(m, x, 0.0, int(x * 10) + 40)
	# le due traverse che portano il tetto e i puntoni
	for x in (-0.86, 0.86):
		m.box((x - 0.05, 2.12, -0.3), (x + 0.05, 2.2, 0.3), "asse_scura_b")
	m.box((-1.0, 2.16, -0.05), (1.0, 2.25, 0.05), "asse_scura_b")
	tettuccio(m, 1.08, 2.2, 0.36, 3)
	for i, (y0, y1, col) in enumerate(((1.26, 1.5, "asse_scura_c"), (1.51, 1.77, "asse_scura_a"), (1.78, 2.02, "asse_scura_c"))):
		asse(m, -1.0, 1.0, y0, y1, 0.07, 0.13, col, 11 + i)
	# due listelli dietro che tengono insieme le assi
	for x in (-0.45, 0.45):
		m.box((x - 0.05, 1.3, 0.02), (x + 0.05, 1.98, 0.07), "asse_scura_b")
	# chiodi grossi di ferro, uno per asse contro ogni palo
	for x in (-0.86, 0.86):
		for y in (1.38, 1.64, 1.9):
			m.obox((x, y, 0.135), (1, 1, 0), (-1, 1, 0), 0.035, 0.035, 0.03, "ferro")
	c.box((-0.95, 0, -0.1), (0.95, 2.2, 0.14), "legno")
	return m, c


def freccia(m: Mesh, y: float, x0: float, x1: float, z: float, col: str, inclina: float = 0.0, h: float = 0.21) -> None:
	"""Tavola a freccia del segnavia: un solo pieno, con la punta bianca e rossa del CAI.
	Punta verso x1 (che può stare a sinistra di x0)."""
	s = 1 if x1 > x0 else -1
	t = 0.05
	tip = h * 0.6
	pezzo = Mesh()

	def tratto(poly, color):
		pts = [(px, py, 0.0) for px, py in poly]
		pezzo.extrude(pts if s > 0 else pts[::-1], (0, 0, t), color)

	xb = x1 - s * tip  # dove comincia la punta
	b0, b1 = xb - s * 0.18, xb - s * 0.09  # fascia bianca, poi fascia rossa fino alla punta
	hh = h / 2
	tratto([(x0, -hh + 0.012), (b0, -hh), (b0, hh), (x0 - s * 0.02, hh - 0.008)], col)
	tratto([(b0, -hh), (b1, -hh), (b1, hh), (b0, hh)], "bianco")
	tratto([(b1, -hh), (xb, -hh), (x1, 0.0), (xb, hh), (b1, hh)], "scuro_rosso")
	ca, sa = math.cos(inclina), math.sin(inclina)
	m.add_mesh(pezzo.transformed(lambda p: (p[0] * ca - p[1] * sa, p[0] * sa + p[1] * ca, p[2])), (0, y, z))
	# i due bulloni sul palo
	for dy in (-0.05, 0.05):
		m.obox((0.0, y + dy, z + t + 0.005), (1, 1, 0), (-1, 1, 0), 0.03, 0.03, 0.03, "ferro")


def segnavia() -> tuple[Mesh, Mesh]:
	"""Segnavia di montagna: un tronco con tre tavole a freccia. Due vanno a destra (+X),
	quella in basso torna indietro (−X). Tavole larghe 21 cm a 2,02, 1,74 e 1,42 m."""
	m, c = Mesh(), Mesh()
	palo(m, 0.0, 0.0, 2.38, 0.08, "asse_scura_c")
	sassi_al_piede(m, 0.0, 0.0, 7, 0.19)
	# una losa piatta in cima, contro la pioggia
	m.frustum((0, 0, 0), 0.2, 0.17, 2.36, 2.42, 6, "losa_b", rot=0.3)
	freccia(m, 2.05, -0.24, 1.2, 0.075, "asse_miele_c", 0.015)
	freccia(m, 1.76, -0.2, 1.12, 0.075, "asse_testa", -0.025)
	freccia(m, 1.46, 0.24, -1.04, 0.075, "asse_miele_c", 0.012)
	c.box((-0.1, 0, -0.1), (0.1, 2.4, 0.12), "legno")
	return m, c


def _teschio(m: Mesh, at: tuple[float, float, float]) -> None:
	"""Teschio di caprone con le corna: muso, fronte, orbite scure e corna a segmenti."""
	t = Mesh()
	# fronte e muso: un solo pieno che si stringe verso il basso, un po' inclinato in avanti
	dietro = [(-0.085, 0.1, -0.06), (0.085, 0.1, -0.06), (0.075, -0.02, -0.05), (0.032, -0.22, 0.0), (-0.032, -0.22, 0.0), (-0.075, -0.02, -0.05)]
	t.extrude(dietro, (0, 0, 0.12), "crema")
	for s in (1, -1):
		t.box((s * 0.05 - 0.022, -0.02, 0.04), (s * 0.05 + 0.022, 0.03, 0.075), "nero")
		t.box((s * 0.014 - 0.008, -0.2, 0.1), (s * 0.014 + 0.008, -0.16, 0.125), "nero")
		# corna: cinque pezzi che si assottigliano girando in fuori e all'indietro
		p = (s * 0.06, 0.1, 0.0)
		for i in range(5):
			ang = 0.35 + i * 0.42
			q = (p[0] + s * math.sin(ang) * 0.085, p[1] + math.cos(ang) * 0.085, p[2] - 0.012 * i)
			mid = tuple((a + b) / 2 for a, b in zip(p, q))
			d = (q[0] - p[0], q[1] - p[1], q[2] - p[2])
			w = 0.055 - i * 0.009
			t.obox(mid, d, (0, 0, 1), 0.1, w, w, "corno" if i % 2 else "asse_grigia_a")
			p = q
	m.add_mesh(t, at)


def cartello_divieto() -> tuple[Mesh, Mesh]:
	"""Avvertimento fatto a mano: tre assi di recupero inchiodate storte a un palo, un teschio
	di caprone in cima. Assi a 1,98, 1,66 e 1,38 m; scritte davanti a z = 0,125."""
	m, c = Mesh(), Mesh()
	palo(m, 0.0, 0.0, 2.32, 0.075, "asse_grigia_b", storto=0.015)
	sassi_al_piede(m, 0.0, 0.0, 21)
	for i, (y, w, h, ang, col) in enumerate(DIVIETO):
		tavola = Mesh()
		rng = random.Random(50 + i)
		# testa spezzata a scheggia a destra, segata storta a sinistra
		b = [(-w + rng.uniform(0, 0.05), -h), (w - 0.05, -h), (w + 0.03, -h * 0.4), (w - 0.06, 0.0), (w + 0.05, h * 0.45), (w - 0.02, h), (-w, h)]
		_concavo(tavola, b, 0.045, col)
		ca, sa = math.cos(ang), math.sin(ang)
		m.add_mesh(tavola.transformed(lambda p: (p[0] * ca - p[1] * sa, p[0] * sa + p[1] * ca, p[2])), (0, y, 0.08))
		for dx, s in ((-0.03, 1), (0.03, -1)):
			m.obox((dx, y + s * h * 0.78, 0.13), (1, 0.4, 0), (-0.4, 1, 0), 0.026, 0.026, 0.03, "ruggine")
	_teschio(m, (0.035, 2.38, 0.07))
	c.box((-0.1, 0, -0.1), (0.1, 2.3, 0.13), "legno")
	return m, c


# (quota, mezza larghezza, mezza altezza, inclinazione, colore) delle assi del divieto
DIVIETO = ((1.96, 0.86, 0.15, 0.045, "asse_grigia_c"), (1.63, 0.72, 0.12, -0.05, "asse_grigia_a"), (1.35, 0.68, 0.115, 0.025, "asse_grigia_c"))


def _concavo(m: Mesh, poly: list[tuple[float, float]], t: float, col: str) -> None:
	"""Estrude un profilo in pianta che può rientrare: facce davanti e dietro a ventaglio
	dal centro, bordo tutto attorno."""
	cx, cy = -0.2, 0.0
	n = len(poly)
	for i in range(n):
		a, b = poly[i], poly[(i + 1) % n]
		m.face([(cx, cy, t), (a[0], a[1], t), (b[0], b[1], t)], col)
		m.face([(cx, cy, 0), (b[0], b[1], 0), (a[0], a[1], 0)], col)
		m.face([(a[0], a[1], 0), (b[0], b[1], 0), (b[0], b[1], t), (a[0], a[1], t)], col)


def palina(m: Mesh) -> None:
	"""La palina della corriera: palo tondo di ferro su un piede di pietra, targa blu smaltata
	con la corriera bianca (la scritta FERMATA è una Scritta), e sotto la cassetta degli orari."""
	m.frustum((0, 0, 0), 0.2, 0.16, -0.1, 0.12, 8, "pietra")
	m.frustum((0, 0, 0), 0.035, 0.035, 0.1, 2.72, 8, "acciaio_scuro")
	m.frustum((0, 0, 0), 0.045, 0.0, 2.72, 2.78, 8, "acciaio_scuro")
	# targa: bordo bianco e campo blu, due pieni uno dentro l'altro
	m.box((-0.33, 1.98, 0.03), (0.33, 2.66, 0.06), "bianco")
	m.box((-0.3, 2.01, 0.03), (0.3, 2.63, 0.075), "piastrella_blu_b")
	# la corriera di fianco: cassa col muso, finestrini e ruote in rilievo
	z = 0.075
	m.extrude([(-0.22, 2.3, z), (0.23, 2.3, z), (0.23, 2.4, z), (0.2, 2.55, z), (-0.22, 2.55, z)], (0, 0, 0.02), "bianco")
	for x in (-0.185, -0.085, 0.015):
		m.box((x, 2.42, z + 0.02), (x + 0.075, 2.51, z + 0.028), "piastrella_blu_b")
	m.extrude([(0.115, 2.42, z + 0.02), (0.2, 2.42, z + 0.02), (0.182, 2.51, z + 0.02), (0.115, 2.51, z + 0.02)], (0, 0, 0.008), "piastrella_blu_b")
	for x in (-0.12, 0.13):
		ruota = [(x + math.cos(math.tau * i / 8) * 0.045, 2.3 + math.sin(math.tau * i / 8) * 0.045, z) for i in range(8)]
		m.extrude(ruota, (0, 0, 0.032), "nero")
	# cassetta degli orari: cornice di ferro, foglio e righe di orari in rilievo
	m.box((-0.17, 1.28, 0.03), (0.17, 1.76, 0.07), "acciaio_scuro")
	m.box((-0.145, 1.305, 0.03), (0.145, 1.735, 0.08), "crema")
	m.box((-0.145, 1.655, 0.03), (0.145, 1.735, 0.086), "piastrella_blu_b")
	for i in range(6):
		y = 1.6 - i * 0.048
		m.box((-0.12, y, 0.03), (-0.04, y + 0.02, 0.085), "ferro")
		m.box((-0.015, y, 0.03), (0.12 - (i % 3) * 0.03, y + 0.02, 0.085), "ferro")


def pericolo(m: Mesh, x: float, z: float) -> None:
	"""Il cartello davanti alla galleria: triangolo giallo di lamiera con il punto esclamativo
	e sotto una tavola per la scritta (a z + 0,1), su un palo di ferro."""
	m.box((x - 0.035, -0.1, z - 0.035), (x + 0.035, 1.98, z + 0.035), "ruggine")

	def tri(r: float, z0: float, t: float, col: str) -> None:
		pts = []
		for i in range(3):  # tre vertici, ognuno smussato
			a = math.pi / 2 + math.tau * i / 3
			for da in (-0.13, 0.13):
				pts.append((x + math.cos(a + da) * r, 1.62 + math.sin(a + da) * r, z0))
		m.extrude(pts, (0, 0, t), col)

	tri(0.36, z + 0.035, 0.03, "nero")
	tri(0.285, z + 0.035, 0.042, "giallo")
	zf = z + 0.07
	m.extrude([(x - 0.02, 1.58, zf), (x + 0.02, 1.58, zf), (x + 0.034, 1.76, zf), (x - 0.034, 1.76, zf)], (0, 0, 0.02), "nero")
	m.extrude([(x + math.cos(math.tau * i / 6) * 0.026, 1.53 + math.sin(math.tau * i / 6) * 0.026, zf) for i in range(6)], (0, 0, 0.02), "nero")
	asse(m, x - 0.46, x + 0.46, 1.02, 1.34, z + 0.035, z + 0.085, "asse_grigia_c", 5)


def main() -> None:
	from genera_paesaggio import OUT, PALETTE_URI, fermata, miniera
	from lowpoly import save_glb

	for name, fn in {"cartello": cartello, "segnavia": segnavia, "cartello_divieto": cartello_divieto, "fermata": fermata, "miniera": miniera}.items():
		vis, col = fn()
		save_glb(OUT / f"{name}.glb", [("Modello", vis, True), ("Collisione-colonly", col, False)], PALETTE_URI)
		print(f"{name}.glb: {vis.triangle_count()} triangoli")


if __name__ == "__main__":
	main()
