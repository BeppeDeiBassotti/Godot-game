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

from lowpoly import Mesh, save_glb  # noqa: E402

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
	"""Corona di montagne attorno al paese, tra 300 e 600 m di distanza.

	Tre file: colline boscose vicine, montagne di roccia, cime innevate lontane.
	"""
	rng = random.Random(seed)
	m = Mesh()
	rows = [
		# (raggio, profondità, altezza min, max, segmenti, neve sopra)
		(320.0, 60.0, 40.0, 90.0, 60, 999.0),
		(420.0, 90.0, 90.0, 180.0, 48, 150.0),
		(560.0, 120.0, 160.0, 300.0, 36, 190.0),
	]
	for radius, depth, hmin, hmax, segs, snow in rows:
		heights = [rng.uniform(hmin, hmax) for _ in range(segs)]
		# qualche valle più bassa, così le file dietro si vedono
		for i in range(0, segs, rng.randint(5, 8)):
			heights[i] *= 0.45
		jit = [rng.uniform(-0.3, 0.3) for _ in range(segs)]
		for i in range(segs):
			j = (i + 1) % segs
			a0 = math.tau * (i + jit[i]) / segs
			a1 = math.tau * (j + jit[j]) / segs
			if j == 0:
				a1 += math.tau  # ultimo segmento: chiude l'anello senza fare il giro al contrario
			# cresta a metà tra il bordo davanti e quello dietro
			def p(a, r, y):
				return (math.cos(a) * r, y, math.sin(a) * r)

			fa0, fa1 = p(a0, radius - depth / 2, -10.0), p(a1, radius - depth / 2, -10.0)
			ra0, ra1 = p(a0, radius, heights[i]), p(a1, radius, heights[j])
			ba0, ba1 = p(a0, radius + depth / 2, -10.0), p(a1, radius + depth / 2, -10.0)
			# picco intermedio per spezzare la cresta
			am = (a0 + a1) / 2
			hm = (heights[i] + heights[j]) / 2 * rng.uniform(0.8, 1.25)
			rm = p(am, radius + rng.uniform(-depth / 6, depth / 6), hm)
			fm = p(am, radius - depth / 2, -10.0)
			bm = p(am, radius + depth / 2, -10.0)
			for tri in ([fa0, fm, ra0], [fm, rm, ra0], [fm, fa1, rm], [fa1, ra1, rm],
						[ba0, ra0, bm], [bm, ra0, rm], [bm, rm, ba1], [ba1, rm, ra1]):
				top = max(v[1] for v in tri)
				avg = sum(v[1] for v in tri) / 3
				if top > snow and avg > snow * 0.55:
					color = "neve"
				elif radius < 350:
					color = "abete" if rng.random() < 0.6 else "prato_monte"
				else:
					color = "roccia_monte" if rng.random() < 0.6 else "roccia_monte_scura"
				m.face(_facing_center(tri), color)
	return m


def _facing_center(tri):
	"""Gira il triangolo in modo che la faccia guardi verso l'alto (e quindi il paese)."""
	from lowpoly import newell

	n = newell(tri)
	return tri if n[1] >= 0 else list(reversed(tri))


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	trees = {
		"abete_alto": abete(14.0, 5, "abete", 1),
		"abete_medio": abete(10.0, 4, "abete_chiaro", 2),
		"abete_basso": abete(6.5, 3, "abete", 3),
		"larice": larice(11.0, 4),
	}
	for name, mesh in trees.items():
		save_glb(OUT / f"{name}.glb", [("Albero", mesh, True)], PALETTE_URI)
		print(f"{name}.glb: {mesh.triangle_count()} triangoli")
	mesh = montagne()
	save_glb(OUT / "montagne.glb", [("Montagne", mesh, True)], PALETTE_URI)
	print(f"montagne.glb: {mesh.triangle_count()} triangoli")


if __name__ == "__main__":
	main()
