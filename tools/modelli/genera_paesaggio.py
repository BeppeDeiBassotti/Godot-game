"""Genera alberi e montagne di sfondo in assets/modelli/paesaggio/.

Uso (dalla cartella del progetto):
    python3 tools/modelli/genera_paesaggio.py
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from lowpoly import Mesh, by_normal, newell, save_glb, write_palette  # noqa: E402
from terreno import PATHS, build_river, build_terrain  # noqa: E402
from valle import RECINTO  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets" / "modelli" / "paesaggio"
PALETTE_URI = "../palette.png"


def abete(height: float, layers: int, color: str, seed: int) -> Mesh:
	"""Abete a palchi: tronco esagonale e coni sovrapposti, un po' storti."""
	rng = random.Random(seed)
	m = Mesh()
	m.frustum((0, 0, 0), 0.22 * height / 10, 0.12 * height / 10, 0.0, height * 0.35, 6, "corteccia")
	base = height * 0.18
	width = height * 0.26
	for i in range(layers):
		f = i / layers
		y0 = base + f * (height - base) * 0.82
		r = width * (1.0 - f * 0.75)
		h = (height - y0) * (0.55 if i < layers - 1 else 1.0)
		off = (rng.uniform(-0.08, 0.08) * r, 0, rng.uniform(-0.08, 0.08) * r)
		m.frustum(off, r, 0.0, y0, y0 + h, 7, color, rot=rng.uniform(0, 1))
	return m


def larice(height: float, seed: int) -> Mesh:
	"""Larice d'autunno: chioma più rada e gialla."""
	rng = random.Random(seed)
	m = Mesh()
	m.frustum((0, 0, 0), 0.2 * height / 10, 0.08 * height / 10, 0.0, height * 0.7, 6, "corteccia")
	for i in range(4):
		y0 = height * (0.25 + i * 0.16)
		r = height * 0.2 * (1.0 - i * 0.2)
		color = "larice" if i % 2 == 0 else "larice_scuro"
		m.frustum((rng.uniform(-0.1, 0.1), 0, rng.uniform(-0.1, 0.1)), r, 0.0, y0, y0 + height * 0.3, 6, color, rot=rng.uniform(0, 1))
	return m


def montagne(seed: int = 7) -> Mesh:
	"""Cime di sfondo, oltre i versanti della valle (tra 1 e 2 km), su tre file.

	Ogni fila è una cresta spezzata (tre punti per segmento, con selle e spalle) e due
	fasce di versante: sotto, la spalla con prati e boschi scuri; sopra, roccia con canaloni
	di neve. La fila più lontana è più bassa e chiara: la nebbia la stacca dalle altre."""
	rng = random.Random(seed)
	m = Mesh()
	rows = [
		# (raggio, profondità, altezza min, max, segmenti, neve sopra, piede verde)
		(1200.0, 520.0, 300.0, 560.0, 20, 360.0, True),
		(1560.0, 640.0, 480.0, 800.0, 17, 470.0, False),
		(2000.0, 600.0, 420.0, 700.0, 14, 430.0, False),
	]
	for radius, depth, hmin, hmax, segs, snow, green_foot in rows:
		heights = [rng.uniform(hmin, hmax) for _ in range(segs)]
		# qualche valle più bassa, così le file dietro si vedono
		for i in range(0, segs, rng.randint(3, 5)):
			heights[i] *= 0.5
		sub = 6
		n = segs * sub
		ridge = []
		for k in range(n):
			i, f = divmod(k, sub)
			h0, h1 = heights[i], heights[(i + 1) % segs]
			# tra due cime la cresta scende morbida (coseno) e poi risale: massicci larghi,
			# non punte; i punti intermedi fanno spalle e piccole selle
			t = (1.0 - math.cos(math.pi * f / sub)) / 2.0
			h = h0 + (h1 - h0) * t
			if f:
				h *= rng.uniform(0.86, 1.04) - 0.12 * math.sin(math.pi * f / sub)
			ridge.append((math.tau * (k + rng.uniform(-0.2, 0.2)) / n, radius + rng.uniform(-depth / 10, depth / 10), h))

		def p(a, r, y):
			return (math.cos(a) * r, y, math.sin(a) * r)

		for k in range(n):
			j = (k + 1) % n
			a0, r0, h0 = ridge[k]
			a1, r1, h1 = ridge[j]
			if j == 0:
				a1 += math.tau  # ultimo segmento: chiude l'anello senza fare il giro al contrario
			# davanti: piede, spalla (a metà altezza, un po' irregolare), cresta
			s0 = 0.42 + 0.12 * math.sin(a0 * 7.0 + radius)
			s1 = 0.42 + 0.12 * math.sin(a1 * 7.0 + radius)
			fa0, fa1 = p(a0, radius - depth / 2, -10.0), p(a1, radius - depth / 2, -10.0)
			sa0, sa1 = p(a0, r0 - depth * 0.3, h0 * s0), p(a1, r1 - depth * 0.3, h1 * s1)
			ra0, ra1 = p(a0, r0, h0), p(a1, r1, h1)
			ba0, ba1 = p(a0, radius + depth / 2, -10.0), p(a1, radius + depth / 2, -10.0)
			band = [
				([fa0, fa1, sa0], "piede"), ([fa1, sa1, sa0], "piede"),
				([sa0, sa1, ra0], "cima"), ([sa1, ra1, ra0], "cima"),
				([ba0, ra0, ba1], "dietro"), ([ba1, ra0, ra1], "dietro"),
			]
			for tri, part in band:
				avg = sum(v[1] for v in tri) / 3
				top = max(v[1] for v in tri)
				gully = (k * 7 + (1 if part == "cima" else 0)) % 3 == 0
				if part == "piede" and green_foot and avg < 140.0:
					color = "abete" if rng.random() < 0.5 else "prato_monte"
				elif top > snow and (avg > snow * 0.8 or (gully and avg > snow * 0.55)):
					color = "neve"
				else:
					color = "roccia_monte" if rng.random() < 0.55 else "roccia_monte_scura"
				m.face(_facing_center(tri), color)
	return m


def _facing_center(tri):
	"""Gira il triangolo in modo che la faccia guardi verso l'alto (e quindi il paese)."""
	from lowpoly import newell

	n = newell(tri)
	return tri if n[1] >= 0 else list(reversed(tri))


# --- Arredo della piazza ----------------------------------------------------------
def panchina() -> tuple[Mesh, Mesh]:
	"""Panchina di pietra e legno: sedile a tre assi, schienale inclinato, braccioli."""
	m, c = Mesh(), Mesh()
	for x in (-0.75, 0.75):
		m.box((x - 0.07, 0, -0.24), (x + 0.07, 0.42, 0.24), "pietra")
		m.box((x - 0.09, 0.42, -0.26), (x + 0.09, 0.46, 0.26), "pietra")  # cappello del piedritto
		m.box((x - 0.05, 0.46, -0.2), (x + 0.05, 0.66, -0.14), "legno_scuro")  # bracciolo: montante
		m.box((x - 0.05, 0.66, -0.24), (x + 0.05, 0.7, 0.2), "legno_scuro")  # bracciolo: piano
	for i in range(3):
		z = -0.2 + i * 0.14
		m.box((-0.95, 0.46, z), (0.95, 0.5, z + 0.12), "legno")
	# schienale inclinato all'indietro, due assi sopra due montanti
	for i in range(2):
		y = 0.62 + i * 0.17
		dz = 0.24 + (y - 0.5) * 0.25
		m.box((-0.95, y, dz), (0.95, y + 0.13, dz + 0.04), "legno")
	for x in (-0.7, 0.7):
		m.obox((x, 0.74, 0.3), (1, 0, 0), (0, 1, 0.25), 0.07, 0.6, 0.05, "legno_scuro")
	c.box((-0.95, 0, -0.26), (0.95, 0.5, 0.34), "pietra")
	return m, c


def lampione() -> tuple[Mesh, Mesh]:
	"""Lampione di ferro: base a zoccolo, fusto con anello, braccio e lanterna a vetri con cappello."""
	m, c = Mesh(), Mesh()
	m.frustum((0, 0, 0), 0.16, 0.13, 0.0, 0.18, 8, "ferro")
	m.frustum((0, 0, 0), 0.13, 0.07, 0.18, 0.4, 8, "ferro")
	m.frustum((0, 0, 0), 0.05, 0.04, 0.4, 3.2, 6, "ferro")
	m.frustum((0, 0, 0), 0.09, 0.09, 1.4, 1.46, 6, "ferro")  # anello
	m.box((-0.03, 3.1, -0.03), (0.03, 3.16, 0.5), "ferro")  # braccio
	m.obox((0, 3.0, 0.1), (0, 0, 1), (0, 1, 0), 0.3, 0.22, 0.03, "ferro")  # mensola sotto il braccio
	m.frustum((0, 0, 0.5), 0.1, 0.11, 2.86, 2.9, 6, "ferro")  # piatto della lanterna
	m.frustum((0, 0, 0.5), 0.1, 0.13, 2.9, 3.08, 6, "giallo")  # vetri
	m.frustum((0, 0, 0.5), 0.15, 0.03, 3.08, 3.22, 6, "ferro")  # cappello
	c.box((-0.14, 0, -0.14), (0.14, 3.2, 0.14), "ferro")
	return m, c


def fioriera() -> tuple[Mesh, Mesh]:
	m, c = Mesh(), Mesh()
	m.frustum((0, 0, 0), 0.45, 0.55, 0.0, 0.5, 8, "pietra_chiara")
	m.frustum((0, 0, 0), 0.48, 0.48, 0.5, 0.52, 8, "terra")
	import random
	rng = random.Random(5)
	for _ in range(9):
		a, r = rng.random() * math.tau, rng.random() * 0.35
		x, z = math.cos(a) * r, math.sin(a) * r
		m.frustum((x, 0, z), 0.1, 0.05, 0.5, 0.7, 5, "edera")
		m.frustum((x, 0, z), 0.06, 0.0, 0.7, 0.8, 5, "geranio" if rng.random() < 0.6 else "giallo")
	c.box((-0.55, 0, -0.55), (0.55, 0.55, 0.55), "pietra")
	return m, c


def tiglio() -> tuple[Mesh, Mesh]:
	"""Il grande albero della piazza, con le foglie d'autunno."""
	m, c = Mesh(), Mesh()
	m.frustum((0, 0, 0), 0.35, 0.25, 0.0, 3.2, 7, "corteccia")
	for a in (0.3, 2.4, 4.4):
		m.obox((math.cos(a) * 0.6, 3.3, math.sin(a) * 0.6), (math.cos(a), 1.1, math.sin(a)), (-math.sin(a), 0, math.cos(a)), 1.6, 0.18, 0.18, "corteccia")
	crown = [((0, 5.2, 0), 2.8, "larice"), ((1.4, 4.6, 0.6), 1.8, "larice_scuro"), ((-1.3, 4.8, -0.5), 1.9, "giallo"), ((0.2, 6.4, -0.3), 1.8, "larice")]
	for (x, y, z), r, color in crown:
		m.lathe([(0.0, -r * 0.8), (r * 0.8, -r * 0.4), (r, 0.0), (r * 0.7, r * 0.5), (0.0, r * 0.8)], 7, color, center=(x, y, z), rot=x)
	# foglie cadute a terra
	for i in range(10):
		a = i * 2.4
		rr = 1.2 + (i % 4) * 0.7
		m.prism_y((math.cos(a) * rr, 0, math.sin(a) * rr), 0.35, 5, 0.0, 0.02, "larice_scuro" if i % 2 else "larice", rot=a)
	c.prism_y((0, 0, 0), 0.35, 7, 0.0, 3.4, "corteccia")
	return m, c


def bacheca() -> tuple[Mesh, Mesh]:
	"""Bacheca degli avvisi: qui finiranno i biglietti e gli annunci del paese."""
	m, c = Mesh(), Mesh()
	for x in (-0.65, 0.65):
		m.box((x - 0.05, 0, -0.05), (x + 0.05, 2.2, 0.05), "legno_scuro")
	m.box((-0.6, 0.9, -0.03), (0.6, 1.9, 0.03), "legno_chiaro")
	m.extrude([(-0.8, 2.05, -0.3), (0.8, 2.05, -0.3), (0.8, 2.25, 0.0), (-0.8, 2.25, 0.0)], (0, 0.04, 0), "piode_scura")
	m.extrude([(-0.8, 2.25, 0.0), (0.8, 2.25, 0.0), (0.8, 2.05, 0.3), (-0.8, 2.05, 0.3)], (0, 0.04, 0), "piode_scura")
	for (x, y, w, h, col) in [(-0.35, 1.5, 0.3, 0.35, "bianco"), (0.05, 1.6, 0.25, 0.2, "intonaco_ocra"), (0.3, 1.25, 0.3, 0.4, "bianco"), (-0.2, 1.1, 0.35, 0.25, "azzurro")]:
		m.box((x - w / 2, y - h / 2, 0.03), (x + w / 2, y + h / 2, 0.036), col)
	c.box((-0.7, 0, -0.06), (0.7, 2.2, 0.06), "legno")
	return m, c


def carretto() -> tuple[Mesh, Mesh]:
	m, c = Mesh(), Mesh()
	m.box((-0.6, 0.45, -0.9), (0.6, 0.52, 0.9), "legno")
	for sx in (-1, 1):
		m.box((sx * 0.6 - 0.04, 0.52, -0.9), (sx * 0.6 + 0.04, 0.85, 0.9), "legno_vecchio")
	for sz in (-1, 1):
		m.box((-0.6, 0.52, sz * 0.9 - 0.04), (0.6, 0.85, sz * 0.9 + 0.04), "legno_vecchio")
	for sx in (-1, 1):
		# ruota: cerchione di ferro, mozzo e otto raggi (invece di un disco pieno)
		tmp = Mesh()
		tmp.frustum((0, 0, 0), 0.45, 0.45, -0.05, 0.05, 10, "ferro")
		tmp.frustum((0, 0, 0), 0.43, 0.43, -0.03, 0.03, 10, "legno_scuro")
		for pts, name in tmp.faces:
			m.faces.append(([(sx * 0.7 + p[1], 0.45 + p[0], p[2]) for p in pts], name))
		for i in range(4):
			ang = i * math.pi / 4
			m.obox((sx * 0.7, 0.45, 0.0), (0, 0, 1), (0, math.cos(ang), math.sin(ang)), 0.05, 0.84, 0.04, "legno_scuro")
		m.box((sx * 0.7 - 0.07, 0.38, -0.07), (sx * 0.7 + 0.07, 0.52, 0.07), "ferro")
	for sx in (-0.3, 0.3):
		m.box((sx - 0.03, 0.4, 0.9), (sx + 0.03, 0.46, 2.0), "legno_vecchio")
	m.box((-0.55, 0.52, -0.85), (0.55, 0.75, 0.2), "fieno")
	c.box((-0.75, 0, -0.9), (0.75, 0.9, 0.9), "legno")
	return m, c


def botte() -> tuple[Mesh, Mesh]:
	m, c = Mesh(), Mesh()
	m.lathe([(0.24, 0.0), (0.31, 0.16), (0.35, 0.38), (0.31, 0.6), (0.24, 0.76)], 10, by_normal("legno_chiaro", "legno"))
	for y, r in ((0.1, 0.285), (0.3, 0.345), (0.46, 0.345), (0.66, 0.285)):
		m.frustum((0, 0, 0), r, r, y, y + 0.035, 10, "ferro")
	m.frustum((0, 0, 0), 0.24, 0.24, 0.76, 0.78, 10, "legno_scuro")
	c.prism_y((0, 0, 0), 0.34, 8, 0.0, 0.78, "legno")
	return m, c


def cartello() -> tuple[Mesh, Mesh]:
	"""Cartello d'ingresso del paese (il nome si scrive con un Label3D nella scena).

	I due pali stanno dietro la tavola (la tavola davanti, da z = -0.03 a 0.03), così
	non coprono la scritta; finiscono all'altezza del bordo di sopra.
	"""
	m, c = Mesh(), Mesh()
	for x in (-0.55, 0.55):
		m.box((x - 0.04, 0, -0.11), (x + 0.04, 2.1, -0.03), "ferro")
	m.box((-0.75, 1.5, -0.03), (0.75, 2.1, 0.0), "bianco")
	m.box((-0.72, 1.53, 0.0), (0.72, 2.07, 0.015), "nero")
	m.box((-0.7, 1.55, 0.015), (0.7, 2.05, 0.03), "bianco")
	c.box((-0.6, 0, -0.11), (0.6, 2.1, 0.03), "ferro")
	return m, c


def miniera(seed: int = 1974) -> tuple[Mesh, Mesh]:
	"""Ingresso della vecchia miniera: sperone di roccia, portale di travi, binari e un carrello.

	L'origine è sul pavimento del portale; la roccia scende sotto lo zero per
	appoggiarsi bene anche su un pendio.
	"""
	rng = random.Random(seed)
	m, c = Mesh(), Mesh()
	# sperone di roccia: due prismi irregolari dietro al portale
	for (cx, cz, r, h) in [(0.0, -4.2, 4.6, 6.5), (-3.2, -2.6, 2.6, 3.4), (3.4, -3.0, 2.8, 4.2)]:
		bot, top = [], []
		n = 7
		for i in range(n):
			a = math.tau * i / n
			rr = r * rng.uniform(0.8, 1.1)
			bot.append((cx + math.cos(a) * rr, -2.0, cz + math.sin(a) * rr))
			top.append((cx + math.cos(a) * rr * 0.55, h * rng.uniform(0.85, 1.1), cz + math.sin(a) * rr * 0.55))
		col = by_normal("pietra", "pietra_scura")
		center = (cx, (h - 2.0) / 2, cz)
		quads = [bot, top] + [[bot[i], bot[(i + 1) % n], top[(i + 1) % n], top[i]] for i in range(n)]
		for quad in quads:
			mid = [sum(p[k] for p in quad) / len(quad) for k in range(3)]
			out = [mid[k] - center[k] for k in range(3)]
			nrm = newell(quad)
			if sum(nrm[k] * out[k] for k in range(3)) < 0:
				quad = list(reversed(quad))
			m.face(quad, col)
		c.prism_y((cx, 0, cz), r * 0.8, 7, -2.0, h * 0.85, "pietra")
	# buio della galleria e portale di travi
	m.box((-1.0, 0.0, -1.2), (1.0, 2.3, -0.1), "nero")
	m.box((-1.4, -0.5, -0.4), (1.4, 0.02, 0.6), "terra")
	for x in (-1.15, 1.0):
		m.box((x, 0, -0.15), (x + 0.15, 2.45, 0.05), "trave")
	m.box((-1.35, 2.4, -0.2), (1.35, 2.62, 0.08), "trave")
	# assi inchiodate di traverso: la miniera è chiusa dal 1974
	for sign in (1, -1):
		ang = math.atan2(1.6, 2.0) * sign
		m.obox((0.0, 1.2, 0.1), (math.cos(ang), math.sin(ang), 0), (-math.sin(ang), math.cos(ang), 0), 2.3, 0.18, 0.04, "legno_vecchio")
	m.obox((0.0, 1.9, 0.12), (1, 0, 0), (0, 1, 0), 2.1, 0.2, 0.04, "legno_vecchio")
	c.box((-1.35, -0.5, -1.2), (1.35, 2.62, 0.1), "pietra")
	# binari che escono dalla galleria
	for z in [0.4 + i * 0.6 for i in range(8)]:
		m.box((-0.75, 0.0, z), (0.75, 0.08, z + 0.18), "legno_vecchio")
	for x in (-0.5, 0.45):
		m.box((x, 0.08, -0.5), (x + 0.05, 0.14, 5.2), "ruggine")
	# carrello rovesciato a metà, pieno di sassi
	cx, cz = 0.0, 3.4
	m.box((cx - 0.5, 0.3, cz - 0.7), (cx + 0.5, 0.95, cz + 0.7), by_normal("ruggine", "ferro"))
	m.box((cx - 0.42, 0.9, cz - 0.6), (cx + 0.42, 1.0, cz + 0.6), "pietra_scura")
	for sx in (-1, 1):
		for sz in (-1, 1):
			m.obox((cx + sx * 0.52, 0.2, cz + sz * 0.45), (0, 0, 1), (0, 1, 0), 0.34, 0.34, 0.06, "ferro")
	c.box((cx - 0.55, 0, cz - 0.7), (cx + 0.55, 1.0, cz + 0.7), "ferro")
	# cartello di pericolo
	m.box((1.7, 0, 0.4), (1.78, 1.5, 0.48), "legno_vecchio")
	m.box((1.45, 1.1, 0.48), (2.05, 1.5, 0.5), "giallo")
	m.box((1.7, 1.18, 0.5), (1.78, 1.42, 0.51), "nero")
	return m, c


def fermata() -> tuple[Mesh, Mesh]:
	"""Fermata della corriera: palo con il cartello tondo e una panchina di legno."""
	m, c = Mesh(), Mesh()
	m.box((-0.04, 0, -0.04), (0.04, 2.6, 0.04), "ferro")
	m.prism_y((0, 0, 0), 0.32, 10, 2.2, 2.22, "giallo")
	m.obox((0, 2.3, 0.05), (1, 0, 0), (0, 1, 0), 0.6, 0.6, 0.03, "giallo")
	m.obox((0, 2.3, 0.07), (1, 0, 0), (0, 1, 0), 0.46, 0.18, 0.02, "azzurro")
	m.box((-0.12, 1.3, 0.04), (0.12, 1.6, 0.08), "bianco")
	c.box((-0.06, 0, -0.06), (0.06, 2.6, 0.06), "ferro")
	# panchina con il tettuccio
	x0, x1, z0, z1 = 0.6, 2.4, -0.6, -0.2
	m.box((x0, 0.42, z0), (x1, 0.47, z1), "legno")
	m.box((x0, 0.47, z0 - 0.05), (x1, 0.9, z0), "legno")
	for x in (x0 + 0.05, x1 - 0.1):
		m.box((x, 0, z0), (x + 0.06, 0.42, z1), "legno_scuro")
	for x in (x0 - 0.05, x1 - 0.05):
		m.box((x, 0, z0 - 0.15), (x + 0.1, 2.2, z0 - 0.05), "legno_scuro")
	m.box((x0 - 0.2, 2.2, z0 - 0.3), (x1 + 0.2, 2.3, z1 + 0.35), by_normal("piode", "legno_scuro"))
	c.box((x0, 0, z0 - 0.15), (x1, 0.9, z1), "legno")
	# cassetta della posta gialla sul suo paletto, dall'altra parte del cartello
	# (la postazione "posta" è davanti, in genera_paese.py: FERMATA_POSTA)
	px = -0.7
	m.box((px - 0.03, 0, -0.03), (px + 0.03, 1.0, 0.03), "ferro")
	m.box((px - 0.2, 1.0, -0.1), (px + 0.2, 1.38, 0.12), "giallo")
	m.prism_y((px, 0, 0.01), 0.21, 8, 1.38, 1.42, "giallo")
	m.box((px - 0.13, 1.3, 0.12), (px + 0.13, 1.32, 0.13), "nero")
	m.box((px - 0.08, 1.12, 0.12), (px + 0.08, 1.2, 0.125), "azzurro")
	c.box((px - 0.2, 0, -0.1), (px + 0.2, 1.42, 0.12), "ferro")
	return m, c


def riparo() -> tuple[Mesh, Mesh]:
	"""Il riparo di Bill vicino alla fermata: una tettoia di lamiera su quattro pali storti,
	un bancale per parete, cartoni per terra e un sacco a pelo. L'apertura guarda +Z."""
	m, c = Mesh(), Mesh()
	# pali: dietro bassi, davanti alti (la lamiera pende all'indietro)
	for x in (-1.3, 1.3):
		m.box((x - 0.05, 0, -0.95), (x + 0.05, 1.5, -0.85), "legno_vecchio")
		m.box((x - 0.05, 0, 0.75), (x + 0.05, 1.95, 0.85), "legno_vecchio")
		c.box((x - 0.07, 0, -0.97), (x + 0.07, 1.5, -0.83), "legno")
		c.box((x - 0.07, 0, 0.73), (x + 0.07, 1.95, 0.87), "legno")
	# la lamiera, in due fogli di colore diverso, con un sasso sopra perché non voli
	m.extrude([(-1.5, 1.45, -1.15), (0.1, 1.45, -1.15), (0.1, 2.0, 1.05), (-1.5, 2.0, 1.05)], (0, 0.04, 0), "ruggine")
	m.extrude([(0.0, 1.47, -1.15), (1.5, 1.47, -1.15), (1.5, 2.02, 1.0), (0.0, 2.02, 1.0)], (0, 0.04, 0), "ferro")
	m.box((0.6, 1.78, -0.1), (0.9, 1.92, 0.15), "pietra")
	# parete di fondo: un bancale in piedi (assi con le fessure) e un telo
	for i in range(5):
		y = 0.08 + i * 0.26
		m.box((-1.25, y, -0.92), (0.2, y + 0.18, -0.88), "legno_chiaro" if i % 2 else "legno_vecchio")
	m.box((0.2, 0.0, -0.92), (1.25, 1.35, -0.9), "azzurro")
	c.box((-1.3, 0, -0.95), (1.3, 1.35, -0.85), "legno")
	# per terra: cartoni, il sacco a pelo arrotolato a metà, il cuscino
	m.box((-1.15, 0.0, -0.8), (0.35, 0.03, 0.6), "cartone")
	m.box((-1.05, 0.03, -0.7), (-0.35, 0.16, 0.5), "verde_scuri")
	m.box((-1.0, 0.16, -0.7), (-0.4, 0.2, -0.1), "verde_cavolo")
	m.box((-0.95, 0.03, -0.78), (-0.45, 0.2, -0.68), "intonaco_sporco")
	# una cassetta rovesciata per tavolo, una bottiglia, una lattina, il sacchetto
	m.box((0.55, 0.0, -0.7), (1.05, 0.38, -0.25), "legno")
	c.box((0.55, 0.0, -0.7), (1.05, 0.38, -0.25), "legno")
	m.prism_y((0.7, 0, -0.5), 0.045, 6, 0.38, 0.62, "abete")
	m.prism_y((0.7, 0, -0.5), 0.018, 6, 0.62, 0.72, "abete")
	m.prism_y((0.92, 0, -0.38), 0.04, 6, 0.38, 0.5, "acciaio")
	m.box((0.5, 0.0, 0.1), (0.85, 0.3, 0.4), "bianco")
	m.box((0.95, 0.0, 0.2), (1.2, 0.22, 0.45), "giallo")
	return m, c


def betulla(height: float, seed: int) -> Mesh:
	"""Betulla: tronco bianco con le macchie nere, chioma stretta e gialla d'autunno."""
	rng = random.Random(seed)
	m = Mesh()
	m.frustum((0, 0, 0), 0.14 * height / 10, 0.07 * height / 10, 0.0, height * 0.8, 6, "betulla_corteccia")
	for i in range(5):
		y = height * (0.12 + i * 0.13)
		m.obox((0.0, y, 0.0), (rng.uniform(-1, 1), 0, 1), (0, 1, 0), 0.12 * height / 10 + 0.06, 0.08, 0.3 * height / 10, "nero")
	for y, r, color in [(0.5, 0.17, "betulla"), (0.67, 0.15, "larice"), (0.82, 0.11, "betulla")]:
		zolla(m, (rng.uniform(-0.2, 0.2), y * height, rng.uniform(-0.2, 0.2)), r * height, r * height * 1.25, ("pioppo_chiaro", color, "larice_scuro"), rng, 6)
	return m


def zolla(m: Mesh, c: tuple, rx: float, ry: float, tones: tuple[str, str, str], rng: random.Random, sides: int = 6) -> None:
	"""Un grumo di foglie: solido di rotazione schiacciato e un po' storto, chiaro in cima e
	scuro sotto (tre toni: cima, fianco, sotto), così la chioma ha volume e non sembra una lanterna."""
	top, side, bottom = tones
	pick = by_normal(top, side, bottom)
	k = rng.uniform(0.85, 1.15)
	profile = [(0.0, -ry * 0.85), (rx * 0.92, -ry * 0.3), (rx * k, ry * 0.2), (rx * 0.5, ry * 0.75), (0.0, ry)]
	m.lathe(profile, sides, pick, center=c, rot=rng.uniform(0, 1))


def latifoglia(height: float, seed: int, trunk: str, tones: tuple[str, str, str, str], width: float, blobs: int, extra=None) -> Mesh:
	"""Albero a chioma tonda: tronco robusto che si biforca dentro la chioma e grumi di foglie
	sovrapposti, larghi e che scendono in basso. `tones` = (cima, fianco, fianco scuro, sotto)."""
	rng = random.Random(seed)
	m = Mesh()
	t = height / 10
	m.frustum((0, 0, 0), 0.36 * t, 0.2 * t, 0.0, height * 0.55, 7, trunk)
	for sx in (-1, 1):
		m.obox((sx * 0.45 * t, height * 0.52, 0.0), (sx * 0.75, 1, 0), (0, 0, 1), 0.2 * t + 0.08, height * 0.2, 0.2 * t + 0.08, trunk)
	for i in range(blobs):
		a = math.tau * i / blobs + rng.uniform(-0.3, 0.3)
		rr = width * rng.uniform(0.3, 0.5) if i else 0.0
		cx, cz = math.cos(a) * rr, math.sin(a) * rr
		cy = height * (rng.uniform(0.56, 0.7) if i else 0.74) - (0.0 if i else 0.0)
		rx = width * rng.uniform(0.5, 0.65)
		ry = rx * rng.uniform(0.7, 0.85)
		side = tones[1] if i % 2 == 0 else tones[2]
		zolla(m, (cx, cy, cz), rx, ry, (tones[0], side, tones[2]), rng)
	if extra:
		extra(m, rng, height, width)
	return m


def _ricci(m: Mesh, rng: random.Random, height: float, width: float) -> None:
	"""Ricci di castagne appesi sotto la chioma."""
	for _i in range(10):
		a = rng.uniform(0, math.tau)
		r = width * rng.uniform(0.5, 0.85)
		m.prism_y((math.cos(a) * r, 0, math.sin(a) * r), 0.12, 5, height * 0.45, height * 0.45 + 0.2, "riccio")


def faggio(height: float, seed: int) -> Mesh:
	return latifoglia(height, seed, "pietra", ("faggio_chiaro", "faggio", "faggio_scuro", "faggio_scuro"), height * 0.34, 4)


def castagno(height: float, seed: int) -> Mesh:
	return latifoglia(height, seed, "corteccia", ("castagno_chiaro", "castagno", "castagno_scuro", "castagno_scuro"), height * 0.44, 5)


def quercia(height: float, seed: int) -> Mesh:
	"""Quercia (rovere): tronco grosso e chioma larga e bassa, foglie brune d'autunno."""
	return latifoglia(height, seed, "corteccia", ("quercia_chiara", "quercia", "quercia_scura", "quercia_scura"), height * 0.52, 5)


def pioppo(height: float, seed: int) -> Mesh:
	"""Pioppo cipressino lungo il torrente: alto e stretto, giallo, a grumi sovrapposti."""
	rng = random.Random(seed)
	m = Mesh()
	m.frustum((0, 0, 0), 0.22 * height / 10, 0.1 * height / 10, 0.0, height * 0.45, 6, "pietra")
	for i in range(4):
		y = height * (0.34 + i * 0.17)
		r = height * 0.115 * (1.0 - i * 0.12)
		zolla(m, (rng.uniform(-0.12, 0.12), y, rng.uniform(-0.12, 0.12)), r, r * 1.5, ("pioppo_chiaro", "pioppo", "betulla"), rng, 6)
	return m


def mucca() -> tuple[Mesh, Mesh]:
	"""Mucca pezzata bianca e nera, ferma a pascolare (il muso verso +Z)."""
	m, c = Mesh(), Mesh()
	m.box((-0.35, 0.7, -0.9), (0.35, 1.35, 0.8), "mucca")
	for x0, z0, x1, z1 in [(-0.36, -0.5, -0.1, 0.0), (0.1, 0.2, 0.36, 0.6), (-0.2, -0.88, 0.2, -0.6)]:
		m.box((x0, 0.9, z0), (x1, 1.36, z1), "nero")
	m.box((-0.2, 0.75, 0.8), (0.2, 1.15, 1.25), "mucca")
	m.box((-0.17, 0.72, 1.2), (-0.0 + 0.17, 0.92, 1.38), "muso_rosa")
	for sx in (-1, 1):
		m.box((sx * 0.18 - 0.03, 1.12, 0.95), (sx * 0.18 + 0.03, 1.32, 1.0), "corno")
		m.box((sx * 0.2 - 0.06 + sx * 0.06, 1.0, 0.9), (sx * 0.2 + 0.06 + sx * 0.06, 1.08, 1.0), "mucca")
		for z in (-0.7, 0.6):
			m.box((sx * 0.22 - 0.07, 0.0, z - 0.07), (sx * 0.22 + 0.07, 0.72, z + 0.07), "mucca")
			m.box((sx * 0.22 - 0.07, 0.0, z - 0.07), (sx * 0.22 + 0.07, 0.08, z + 0.07), "nero")
	m.box((-0.1, 0.62, 0.1), (0.1, 0.72, 0.35), "muso_rosa")
	m.box((-0.03, 0.6, -0.95), (0.03, 1.3, -0.9), "nero")
	c.box((-0.4, 0, -0.95), (0.4, 1.35, 1.3), "mucca")
	return m, c


def capra() -> tuple[Mesh, Mesh]:
	"""Capra marrone con le corna all'indietro e la barbetta."""
	m, c = Mesh(), Mesh()
	m.box((-0.18, 0.45, -0.4), (0.18, 0.78, 0.35), "capra")
	m.box((-0.11, 0.65, 0.3), (0.11, 0.9, 0.62), "capra")
	m.box((-0.07, 0.58, 0.5), (0.07, 0.66, 0.58), "corteccia")
	for sx in (-1, 1):
		m.obox((sx * 0.06, 0.98, 0.38), (0, 0.5, -1), (1, 0, 0), 0.04, 0.25, 0.04, "corno")
		for z in (-0.3, 0.25):
			m.box((sx * 0.11 - 0.04, 0.0, z - 0.04), (sx * 0.11 + 0.04, 0.46, z + 0.04), "capra")
	m.box((-0.03, 0.72, -0.48), (0.03, 0.85, -0.4), "capra")
	c.box((-0.2, 0, -0.45), (0.2, 0.9, 0.62), "capra")
	return m, c


def cascina() -> tuple[Mesh, Mesh]:
	"""Cascina: stalla lunga in pietra con le arcate aperte, fienile di legno sopra, abbeveratoio e letamaio.

	Il davanti (arcate) guarda +Z; origine al centro del pavimento.
	"""
	m, c = Mesh(), Mesh()
	W, D, H, H2 = 14.0, 7.0, 3.0, 2.6
	t = 0.4
	# muri: retro e fianchi pieni, davanti a pilastri
	for mn, mx in [((-W / 2, 0, -D / 2), (W / 2, H, -D / 2 + t)), ((-W / 2, 0, -D / 2), (-W / 2 + t, H, D / 2)), ((W / 2 - t, 0, -D / 2), (W / 2, H, D / 2))]:
		m.box(mn, mx, "pietra")
		c.box(mn, mx, "pietra")
	n = 4
	for i in range(n + 1):
		x = -W / 2 + i * W / n
		x0, x1 = max(-W / 2, x - 0.35), min(W / 2, x + 0.35)
		m.box((x0, 0, D / 2 - t), (x1, H, D / 2), "pietra_chiara")
		c.box((x0, 0, D / 2 - t), (x1, H, D / 2), "pietra")
	m.box((-W / 2, H - 0.5, D / 2 - t), (W / 2, H, D / 2), "pietra_chiara")
	# pavimento e solaio del fienile (si entra nella stalla da sotto le arcate)
	m.box((-W / 2 + t, 0, -D / 2 + t), (W / 2 - t, 0.05, D / 2 - t), "paglia")
	c.box((-W / 2, -0.2, -D / 2), (W / 2, 0.05, D / 2), "pietra")
	m.box((-W / 2, H, -D / 2), (W / 2, H + 0.2, D / 2), by_normal("legno", "legno_scuro", "trave"))
	c.box((-W / 2, H, -D / 2), (W / 2, H + 0.2, D / 2), "pietra")
	# fienile: listelli di legno radi e fieno dentro
	y0 = H + 0.2
	for x in [-W / 2 + 0.1 + i * 0.5 for i in range(int(W / 0.5))]:
		for z in (-D / 2, D / 2 - 0.08):
			m.box((x, y0, z), (x + 0.3, y0 + H2, z + 0.08), "legno_vecchio")
	for z in [-D / 2 + i * 0.5 for i in range(int(D / 0.5) + 1)]:
		for x in (-W / 2, W / 2 - 0.08):
			m.box((x, y0, z), (x + 0.08, y0 + H2, z + 0.3), "legno_vecchio")
	m.box((-W / 2 + 0.3, y0, -D / 2 + 0.3), (W / 2 - 0.3, y0 + 1.6, D / 2 - 0.3), "fieno")
	# tetto a due falde in piode, colmo lungo X
	y_e = y0 + H2
	ov = 0.7
	for sz in (-1, 1):
		prof = [(-W / 2 - ov, y_e - 0.3, sz * (D / 2 + ov)), (-W / 2 - ov, y_e + 2.2, 0.0), (-W / 2 - ov, y_e + 2.4, 0.0), (-W / 2 - ov, y_e - 0.1, sz * (D / 2 + ov))]
		m.extrude(prof, (W + 2 * ov, 0, 0), by_normal("piode", "piode_scura", "legno_scuro"))
		c.extrude(prof, (W + 2 * ov, 0, 0), "pietra")
	for sx in (-1, 1):
		tri = [(sx * W / 2, y_e, -D / 2), (sx * W / 2, y_e, D / 2), (sx * W / 2, y_e + 2.2, 0.0)]
		m.extrude(tri, (-sx * 0.1, 0, 0), "legno_vecchio")
	# poste dentro: divisori e mangiatoia contro il muro di fondo
	for i in range(1, 8):
		x = -W / 2 + i * W / 8
		m.box((x - 0.05, 0, -D / 2 + t), (x + 0.05, 1.2, -D / 2 + 2.4), "legno_vecchio")
	m.box((-W / 2 + t, 0, -D / 2 + t), (W / 2 - t, 0.7, -D / 2 + t + 0.6), by_normal("fieno", "legno_vecchio"))
	c.box((-W / 2 + t, 0, -D / 2 + t), (W / 2 - t, 0.7, -D / 2 + t + 0.6), "pietra")
	# abbeveratoio di pietra davanti e letamaio sul fianco
	m.box((2.0, 0, D / 2 + 1.2), (4.4, 0.6, D / 2 + 1.9), "pietra")
	m.box((2.1, 0.45, D / 2 + 1.3), (4.3, 0.55, D / 2 + 1.8), "acqua")
	c.box((2.0, 0, D / 2 + 1.2), (4.4, 0.6, D / 2 + 1.9), "pietra")
	m.frustum((W / 2 + 2.6, 0, 1.0), 1.8, 0.6, 0.0, 1.1, 7, "letame")
	c.prism_y((W / 2 + 2.6, 0, 1.0), 1.4, 7, 0.0, 1.0, "pietra")
	# carriola e forca appoggiata
	m.box((W / 2 + 0.6, 0.3, 2.6), (W / 2 + 1.3, 0.6, 3.6), "ferro")
	m.obox((W / 2 + 0.15, 1.0, 2.0), (0, 1, 0.2), (1, 0, 0), 0.05, 1.9, 0.05, "legno")
	return m, c


def _open_where_paths_cross(a: tuple, b: tuple, gap: float, center: tuple) -> list:
	"""Il lato a-b dello steccato (coordinate locali) diviso in pezzi, senza i tratti
	dove passa un sentiero."""
	ax, az = a
	bx, bz = b
	length = math.hypot(bx - ax, bz - az)
	cuts = []
	for line in PATHS:
		for (px, pz), (qx, qz) in zip(line, line[1:]):
			px, pz, qx, qz = px - center[0], pz - center[1], qx - center[0], qz - center[1]
			den = (bx - ax) * (qz - pz) - (bz - az) * (qx - px)
			if abs(den) < 1e-9:
				continue
			t = ((px - ax) * (qz - pz) - (pz - az) * (qx - px)) / den
			u = ((px - ax) * (bz - az) - (pz - az) * (bx - ax)) / den
			if 0.0 <= t <= 1.0 and 0.0 <= u <= 1.0:
				cuts.append(t * length)
	pieces, start = [], 0.0
	for cut in sorted(cuts):
		end = cut - gap / 2
		if end - start > 0.5:
			pieces.append((start, end))
		start = max(start, cut + gap / 2)
	if length - start > 0.5:
		pieces.append((start, length))
	return [((ax + (bx - ax) * s0 / length, az + (bz - az) * s0 / length), (ax + (bx - ax) * s1 / length, az + (bz - az) * s1 / length))
		for s0, s1 in pieces]


def recinto_pascolo(w: float, d: float, gap: float = 3.0, center: tuple = (0.0, 0.0)) -> tuple[Mesh, Mesh]:
	"""Steccato rettangolare del pascolo, centrato nell'origine, con il cancello aperto a +Z.
	Dove un sentiero lo attraversa (`center` = dove sta nel mondo) lascia un varco largo
	`gap`: prima il sentiero che sale dal pascolo partiva contro lo steccato."""
	m, c = Mesh(), Mesh()
	corners = [((-w / 2, -d / 2), (w / 2, -d / 2)), ((-w / 2, -d / 2), (-w / 2, d / 2)), ((w / 2, -d / 2), (w / 2, d / 2)),
		((-w / 2, d / 2), (-gap / 2, d / 2)), ((gap / 2, d / 2), (w / 2, d / 2))]
	sides = []
	for a, b in corners:
		sides += _open_where_paths_cross(a, b, gap, center)
	for (ax, az), (bx, bz) in sides:
		length = math.hypot(bx - ax, bz - az)
		k = max(1, int(length / 2.0))
		for i in range(k + 1):
			px, pz = ax + (bx - ax) * i / k, az + (bz - az) * i / k
			m.box((px - 0.06, -0.3, pz - 0.06), (px + 0.06, 1.2, pz + 0.06), "legno_vecchio")
		for y in (0.5, 1.0):
			if az == bz:
				m.box((ax, y, az - 0.03), (bx, y + 0.1, az + 0.03), "legno_vecchio")
			else:
				m.box((ax - 0.03, y, az), (ax + 0.03, y + 0.1, bz), "legno_vecchio")
		if az == bz:
			c.box((ax, -0.3, az - 0.06), (bx, 1.2, az + 0.06), "legno")
		else:
			c.box((ax - 0.06, -0.3, az), (ax + 0.06, 1.2, bz), "legno")
	return m, c


# --- Arbusti del sottobosco (sparsi da tools/modelli/valle.py, piantati da world/sottobosco.gd) ---


def _cespo(m: Mesh, rng: random.Random, n: int, width: float, height: float, colors: tuple[str, ...], squash: float = 0.55) -> None:
	"""Cespuglio tondo: grumi a tronco di cono, uno al centro e gli altri attorno."""
	for i in range(n):
		a = math.tau * i / n + rng.uniform(-0.4, 0.4)
		rr = width * rng.uniform(0.25, 0.5) if i else 0.0
		cx, cz = math.cos(a) * rr, math.sin(a) * rr
		r = width * rng.uniform(0.35, 0.5) * (1.0 if i else 1.2)
		h = height * rng.uniform(0.7, 1.0) * (1.0 if i else 1.15)
		y0 = -0.05
		color = colors[i % len(colors)]
		m.frustum((cx, 0, cz), r * 0.75, r, y0, y0 + h * squash, 6, color, rot=rng.uniform(0, 1))
		m.frustum((cx, 0, cz), r, r * 0.3, y0 + h * squash, y0 + h, 6, color, rot=rng.uniform(0, 1))


def nocciolo(seed: int = 21) -> Mesh:
	"""Nocciolo: tanti polloni dritti dalla stessa ceppaia, chioma larga che ingiallisce."""
	rng = random.Random(seed)
	m = Mesh()
	for _i in range(5):
		a = rng.uniform(0, math.tau)
		top = (math.cos(a) * 0.6, 1.6, math.sin(a) * 0.6)
		# asse lungo = verso la cima (v), quello stretto di lato (u): prima i polloni erano
		# coricati per terra e la chioma restava sospesa sopra
		m.obox((top[0] / 2, 0.8, top[2] / 2), (-math.sin(a), 0, math.cos(a)), (top[0], 1.6, top[2]), 0.07, 1.75, 0.07, "corteccia")
	for i in range(5):
		a = math.tau * i / 5 + rng.uniform(-0.3, 0.3)
		rr = rng.uniform(0.4, 0.8) if i else 0.0
		cx, cz = math.cos(a) * rr, math.sin(a) * rr
		y0 = rng.uniform(0.55, 0.95)
		r = rng.uniform(0.6, 0.85)
		color = ("castagno", "erba_scura", "castagno_scuro")[i % 3]
		m.frustum((cx, 0, cz), r * 0.6, r, y0, y0 + 0.45, 6, color, rot=rng.uniform(0, 1))
		m.frustum((cx, 0, cz), r, r * 0.3, y0 + 0.45, y0 + 1.0, 6, color, rot=rng.uniform(0, 1))
	return m


def rovo(seed: int = 22) -> Mesh:
	"""Rovo: macchia bassa e larga, verde scuro, con qualche mora nera."""
	rng = random.Random(seed)
	m = Mesh()
	_cespo(m, rng, 6, 1.6, 0.9, ("edera", "erba_scura", "muschio"), squash=0.4)
	for _i in range(5):
		a = rng.uniform(0, math.tau)
		r = rng.uniform(0.6, 0.9)
		m.prism_y((math.cos(a) * r, 0, math.sin(a) * r), 0.05, 4, 0.62, 0.7, "nero")
	return m


def felce(seed: int = 23) -> Mesh:
	"""Felce aquilina: fronde piatte a raggiera, piegate verso fuori; d'autunno arrugginiscono."""
	rng = random.Random(seed)
	m = Mesh()
	n = 9
	for i in range(n):
		a = math.tau * i / n + rng.uniform(-0.2, 0.2)
		d = (math.cos(a), 0.0, math.sin(a))
		side = (-d[2], 0.0, d[0])
		length = rng.uniform(0.8, 1.1)
		lift = rng.uniform(0.55, 0.8)
		color = "muschio" if i % 3 else "faggio_scuro"
		# fronda: due triangoli piatti, base stretta al centro e punta che ricade
		mid = (d[0] * length * 0.55, lift, d[2] * length * 0.55)
		tip = (d[0] * length, lift * 0.55, d[2] * length)
		w = 0.22
		base = (d[0] * 0.08, 0.0, d[2] * 0.08)
		ml = (mid[0] - side[0] * w, mid[1], mid[2] - side[2] * w)
		mr = (mid[0] + side[0] * w, mid[1], mid[2] + side[2] * w)
		for tri in ([base, mr, ml], [ml, mr, tip]):
			m.face(tri, color)
			m.face(list(reversed(tri)), color)
	return m


def ginepro(seed: int = 24) -> Mesh:
	"""Ginepro: cuscino basso e spinoso, verde-azzurro, sui versanti alti e assolati."""
	rng = random.Random(seed)
	m = Mesh()
	_cespo(m, rng, 5, 1.3, 0.8, ("erba_scura", "abete"), squash=0.35)
	m.frustum((0.1, 0, -0.1), 0.35, 0.0, 0.3, 1.5, 6, "abete", rot=rng.uniform(0, 1))
	return m


def rododendro(seed: int = 25) -> Mesh:
	"""Rododendro ferrugineo: cuscini scuri d'alta quota con pochi fiori rosa rimasti."""
	rng = random.Random(seed)
	m = Mesh()
	_cespo(m, rng, 6, 1.1, 0.65, ("edera", "erba_scura"), squash=0.5)
	for _i in range(5):
		a = rng.uniform(0, math.tau)
		r = rng.uniform(0.2, 0.7)
		m.prism_y((math.cos(a) * r, 0, math.sin(a) * r), 0.09, 5, 0.55, 0.68, "rododendro")
	return m


def sambuco(seed: int = 26) -> Mesh:
	"""Sambuco: arbusto alto e rado vicino all'acqua e ai muri, con grappoli scuri."""
	rng = random.Random(seed)
	m = Mesh()
	chioma = Mesh()
	_cespo(chioma, rng, 4, 1.4, 1.1, ("erba", "muschio"))
	m.add_mesh(chioma, (0, 0.55, 0))
	# più fusti dalla stessa ceppaia, e la chioma che scende fin quasi a terra
	m.frustum((0, 0, 0), 0.09, 0.06, 0.0, 1.2, 5, "legno_vecchio")
	for k in range(3):
		a = k * math.tau / 3 + 0.4
		m.obox((math.cos(a) * 0.15, 0.35, math.sin(a) * 0.15), (-math.sin(a), 0, math.cos(a)), (math.cos(a) * 0.3, 0.7, math.sin(a) * 0.3), 0.05, 0.8, 0.05, "legno_vecchio")
	for _i in range(4):
		a = rng.uniform(0, math.tau)
		m.prism_y((math.cos(a) * 0.55, 0, math.sin(a) * 0.55), 0.1, 5, 0.8, 0.95, "uva")
	return m


def ciuffo(seed: int = 27) -> Mesh:
	"""Ciuffo d'erba alta e secca: lame sottili a ventaglio (si cammina attraverso)."""
	rng = random.Random(seed)
	m = Mesh()
	for i in range(7):
		a = math.tau * i / 7 + rng.uniform(-0.3, 0.3)
		d = (math.cos(a), 0.0, math.sin(a))
		side = (-d[2] * 0.06, 0.0, d[0] * 0.06)
		h = rng.uniform(0.35, 0.6)
		lean = rng.uniform(0.15, 0.3)
		tip = (d[0] * lean, h, d[2] * lean)
		tri = [(-side[0], 0.0, -side[2]), (side[0], 0.0, side[2]), tip]
		color = "fieno" if i % 3 == 0 else "prato_monte"
		m.face(tri, color)
		m.face(list(reversed(tri)), color)
	return m


SHRUBS = {
	"nocciolo": nocciolo, "rovo": rovo, "felce": felce, "ginepro": ginepro,
	"rododendro": rododendro, "sambuco": sambuco, "ciuffo": ciuffo,
}


def main() -> None:
	write_palette(Path(__file__).resolve().parents[2] / "assets" / "modelli" / "palette.png")
	OUT.mkdir(parents=True, exist_ok=True)
	trees = {
		"abete_alto": abete(14.0, 5, "abete", 1),
		"abete_medio": abete(10.0, 4, "abete_chiaro", 2),
		"abete_basso": abete(6.5, 3, "abete", 3),
		"larice": larice(11.0, 4),
		"betulla": betulla(11.0, 5),
		"faggio": faggio(13.0, 6),
		"castagno": castagno(12.0, 7),
		"quercia": quercia(12.0, 8),
		"pioppo": pioppo(16.0, 9),
	}
	for name, mesh in trees.items():
		save_glb(OUT / f"{name}.glb", [("Albero", mesh, True)], PALETTE_URI)
		print(f"{name}.glb: {mesh.triangle_count()} triangoli")
	for name, fn in SHRUBS.items():
		mesh = fn()
		save_glb(OUT / f"arbusto_{name}.glb", [("Arbusto", mesh, True)], PALETTE_URI)
		print(f"arbusto_{name}.glb: {mesh.triangle_count()} triangoli")
	mesh = montagne()
	save_glb(OUT / "montagne.glb", [("Montagne", mesh, True)], PALETTE_URI)
	print(f"montagne.glb: {mesh.triangle_count()} triangoli")
	arredo = {
		"panchina": panchina, "lampione": lampione, "fioriera": fioriera, "tiglio": tiglio,
		"bacheca": bacheca, "carretto": carretto, "botte": botte, "cartello": cartello,
		"miniera": miniera, "fermata": fermata, "riparo": riparo, "cascina": cascina, "mucca": mucca, "capra": capra,
		"recinto_pascolo": lambda: recinto_pascolo(26.0, 20.0, center=RECINTO),
	}
	for name, fn in arredo.items():
		vis, col = fn()
		save_glb(OUT / f"{name}.glb", [("Modello", vis, True), ("Collisione-colonly", col, False)], PALETTE_URI)
		print(f"{name}.glb: {vis.triangle_count()} triangoli")
	# Il suffisso "-col" crea anche la collisione con la forma esatta del terreno.
	terrain, roads, road_col = build_terrain()
	river = build_river()
	save_glb(OUT / "terreno.glb", [("Terreno-col", terrain, True), ("Strade", roads, True), ("StradeCollisione-colonly", road_col, False), ("Torrente", river, True)], PALETTE_URI)
	print(f"terreno.glb: {terrain.triangle_count() + roads.triangle_count()} triangoli")


if __name__ == "__main__":
	main()
