"""Terreno della valle di Pianvecchio: heightmap low-poly con strade e piazza.

La valle corre da sud (+Z) a nord (−Z). Il paese sta in una conca piatta al centro;
una strada arriva da sud e una riparte verso nord, seguendo il fondovalle.
"""
from __future__ import annotations

import math

import numpy as np

from lowpoly import Mesh, newell

SIZE = 1000.0  # lato del terreno in metri
CELL = 8.0
FLAT_R = 45.0  # raggio della conca piatta del paese
ROAD_W = 4.0
SEED = 1974
RIVER_OFF = 48.0  # il torrente scorre sul fondovalle, 48 m a est della strada
RIVER_DEPTH = 1.8
RIVER_W = 5.0  # larghezza dell'acqua


def _smooth(e0: float, e1: float, x):
	t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3 - 2 * t)


class Noise:
	"""Value noise 2D con interpolazione morbida, deterministico."""

	def __init__(self, seed: int, size: int = 256) -> None:
		rng = np.random.default_rng(seed)
		self.grid = rng.random((size, size))
		self.size = size

	def __call__(self, x, z):
		x = np.asarray(x, dtype=float)
		z = np.asarray(z, dtype=float)
		x0 = np.floor(x).astype(int)
		z0 = np.floor(z).astype(int)
		fx, fz = x - x0, z - z0
		fx = fx * fx * (3 - 2 * fx)
		fz = fz * fz * (3 - 2 * fz)
		s = self.size
		g = self.grid
		a = g[x0 % s, z0 % s]
		b = g[(x0 + 1) % s, z0 % s]
		c = g[x0 % s, (z0 + 1) % s]
		d = g[(x0 + 1) % s, (z0 + 1) % s]
		return (a * (1 - fx) + b * fx) * (1 - fz) + (c * (1 - fx) + d * fx) * fz

	def fbm(self, x, z, octaves: int = 4):
		total, amp, freq, norm = 0.0, 1.0, 1.0, 0.0
		for _ in range(octaves):
			total = total + self(x * freq, z * freq) * amp
			norm += amp
			amp *= 0.5
			freq *= 2.0
		return total / norm


NOISE = Noise(SEED)


def valley_x(z):
	"""Asse della valle: serpeggia, ma passa dritto per il paese."""
	z = np.asarray(z, dtype=float)
	return 45.0 * np.sin(z / 170.0) * _smooth(25.0, 140.0, np.abs(z))


def floor_y(z):
	"""Fondovalle: sale verso nord (−Z), scende verso sud (+Z)."""
	z = np.asarray(z, dtype=float)
	return np.where(z < 0, -z * 0.06, -z * 0.03) * _smooth(30.0, 120.0, np.abs(z))


def river_x(z):
	"""Centro del torrente: segue l'asse della valle, spostato a est."""
	return valley_x(z) + RIVER_OFF


def height(x, z):
	"""Quota del terreno, con il letto del torrente scavato."""
	return _base_height(x, z) - river_carve(x, z)


def river_carve(x, z):
	d = np.abs(np.asarray(x, dtype=float) - river_x(z))
	return RIVER_DEPTH * (1.0 - _smooth(4.0, 9.0, d))


def river_level(z):
	"""Quota dell'acqua del torrente."""
	z = np.asarray(z, dtype=float)
	return _base_height(river_x(z), z) - 1.1


def _base_height(x, z):
	x = np.asarray(x, dtype=float)
	z = np.asarray(z, dtype=float)
	d = np.abs(x - valley_x(z))
	r = np.hypot(x, z)
	# versanti: ripidi e vicini, con creste irregolari
	ridge = NOISE.fbm(x / 90.0 + 11.0, z / 90.0 + 7.0, 5)
	side = _smooth(35.0, 330.0, d) ** 1.25 * (200.0 + 140.0 * ridge)
	bumps = (NOISE.fbm(x / 40.0, z / 40.0, 3) - 0.5) * 30.0 * _smooth(40.0, 160.0, d)
	small = (NOISE(x / 12.0 + 50.0, z / 12.0) - 0.5) * 2.0 * _smooth(55.0, 90.0, d)
	h = floor_y(z) + side + bumps + small
	# conca piatta del paese
	return h * _smooth(FLAT_R, FLAT_R + 45.0, r)


def road_points(direction: int, step: float = 5.0):
	"""Centro della strada: direction +1 verso sud (arriva), −1 verso nord (riparte)."""
	pts = []
	z = 9.0
	while z < SIZE / 2 - 5:
		zz = direction * z
		x = float(valley_x(zz))
		pts.append((x, float(height(x, zz)), zz))
		z += step
	return pts


def build_terrain() -> tuple[Mesh, Mesh, Mesh]:
	"""Restituisce (terreno, strade e piazza, collisione delle strade)."""
	n = int(SIZE / CELL)
	xs = np.linspace(-SIZE / 2, SIZE / 2, n + 1)
	X, Z = np.meshgrid(xs, xs, indexing="ij")
	rng = np.random.default_rng(SEED)
	# leggero tremolio dei vertici: niente griglia troppo regolare (non nella conca)
	jit = _smooth(FLAT_R + 20, FLAT_R + 60, np.hypot(X, Z)) * CELL * 0.3
	X = X + (rng.random(X.shape) - 0.5) * jit
	Z = Z + (rng.random(Z.shape) - 0.5) * jit
	H = height(X, Z)
	color_noise = NOISE(X / 25.0 + 100.0, Z / 25.0)
	terrain = Mesh()
	for i in range(n):
		for j in range(n):
			a = (X[i, j], H[i, j], Z[i, j])
			b = (X[i + 1, j], H[i + 1, j], Z[i + 1, j])
			c = (X[i + 1, j + 1], H[i + 1, j + 1], Z[i + 1, j + 1])
			d = (X[i, j + 1], H[i, j + 1], Z[i, j + 1])
			cn = color_noise[i, j]
			for tri in ((a, d, c), (a, c, b)) if (i + j) % 2 == 0 else ((a, d, b), (d, c, b)):
				nrm = newell(tri)
				if nrm[1] < 0:
					tri = tuple(reversed(tri))
					nrm = newell(tri)
				terrain.faces.append((list(tri), _terrain_color(tri, nrm, cn)))
	roads, road_col = Mesh(), Mesh()
	for direction in (1, -1):
		_road_strip(roads, road_col, road_points(direction))
	# piazza lastricata: anelli concentrici di pietra, il bordo più scuro
	rings = [0.0, 2.6, 5.5, 8.0, 9.6, 10.5]
	colors = ["pietra_chiara", "pietra", "pietra_chiara", "pietra", "pietra_scura"]
	for (r0, r1), color in zip(zip(rings, rings[1:]), colors):
		for i in range(24):
			a0, a1 = math.tau * i / 24, math.tau * (i + 1) / 24
			pts = [(math.cos(a0) * r0, 0.03, math.sin(a0) * r0), (math.cos(a0) * r1, 0.03, math.sin(a0) * r1), (math.cos(a1) * r1, 0.03, math.sin(a1) * r1)]
			if r0 > 0:
				pts.append((math.cos(a1) * r0, 0.03, math.sin(a1) * r0))
			roads.faces.append((pts, color))
	_fix_up(roads)
	return terrain, roads, road_col


def build_river(step: float = 6.0) -> Mesh:
	"""Superficie dell'acqua del torrente: una striscia che segue il fondovalle."""
	water = Mesh()
	half = RIVER_W / 2
	zs = np.arange(-SIZE / 2 + 10, SIZE / 2 - 10, step)
	pts = [(float(river_x(z)), float(river_level(z)), float(z)) for z in zs]
	for (x0, y0, z0), (x1, y1, z1) in zip(pts, pts[1:]):
		dx, dz = x1 - x0, z1 - z0
		length = math.hypot(dx, dz)
		px, pz = -dz / length * half, dx / length * half
		water.faces.append(([(x0 - px, y0, z0 - pz), (x0 + px, y0, z0 + pz), (x1 + px, y1, z1 + pz), (x1 - px, y1, z1 - pz)], "acqua_torrente"))
	_fix_up(water)
	return water


def _fix_up(m: Mesh) -> None:
	m.faces = [(pts if newell(pts)[1] >= 0 else list(reversed(pts)), name) for pts, name in m.faces]


def _terrain_color(tri, nrm, cn: float) -> str:
	y = sum(p[1] for p in tri) / 3
	slope = 1.0 - nrm[1]
	if y > 215 + cn * 50 and slope < 0.5:
		return "neve"
	if slope > 0.38 or y > 250:
		return "roccia_monte" if cn > 0.45 else "roccia_monte_scura"
	if y > 150 + cn * 40:
		return "prato_monte"
	if cn > 0.62:
		return "erba_scura"
	if cn < 0.3:
		return "prato_monte"
	return "erba"


def _road_strip(m: Mesh, col: Mesh, pts) -> None:
	half = ROAD_W / 2
	for (x0, y0, z0), (x1, y1, z1) in zip(pts, pts[1:]):
		dx, dz = x1 - x0, z1 - z0
		length = math.hypot(dx, dz)
		px, pz = -dz / length * half, dx / length * half
		quad = [(x0 - px, y0 + 0.06, z0 - pz), (x0 + px, y0 + 0.06, z0 + pz), (x1 + px, y1 + 0.06, z1 + pz), (x1 - px, y1 + 0.06, z1 - pz)]
		m.faces.append((quad, "ghiaia"))
		col.faces.append((quad, "ghiaia"))
		# bordi d'erba più scura, così la strada si legge da lontano
		for s in (-1, 1):
			e0 = (x0 + s * px, y0 + 0.05, z0 + s * pz)
			e1 = (x1 + s * px, y1 + 0.05, z1 + s * pz)
			o0 = (x0 + s * px * 1.35, y0 + 0.03, z0 + s * pz * 1.35)
			o1 = (x1 + s * px * 1.35, y1 + 0.03, z1 + s * pz * 1.35)
			m.faces.append(([e0, o0, o1, e1], "terra"))
	_fix_up(m)
	_fix_up(col)
