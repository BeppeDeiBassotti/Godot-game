"""Terreno della valle di Pianvecchio: heightmap low-poly con strade e piazza.

La valle corre da sud (+Z) a nord (−Z). Il paese sta in una conca piatta al centro;
una strada arriva da sud e una riparte verso nord, seguendo il fondovalle.

Attorno al paese i versanti sono a pianori (terrazze larghe con una scarpata ripida
in mezzo), come i terrazzamenti di montagna; sentieri a tornanti salgono dal paese
fino al bosco alto tagliando le scarpate. Più lontano i versanti tornano naturali.
"""
from __future__ import annotations

import math

import numpy as np

from lowpoly import Mesh, newell

SIZE = 1000.0  # lato del terreno in metri
CELL = 4.0  # 4 m: abbastanza fitto per le scarpate dei pianori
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


# --- Pianori e sentieri -------------------------------------------------------
TERRACE_STEP = 5.0  # dislivello tra un pianoro e il successivo
TERRACE_BANK = 0.3  # parte del dislivello occupata dalla scarpata (il resto è piano)
TERRACE_FADE = (190.0, 290.0)  # oltre questa distanza dal paese i versanti tornano naturali
PATH_W = 2.4  # larghezza dei sentieri
PATH_GRADE = 0.13  # pendenza dei sentieri (13%: si sale camminando)
# Spianate: (x, z, raggio). Cascina con i pascoli, imbocco della miniera, radura della legna.
FLATS = [(-66.0, 44.0, 30.0), (-22.0, -72.0, 12.0), (-29.7, -26.8, 7.0)]


def height(x, z):
	"""Quota del terreno: pianori, spianate, sentieri e letto del torrente."""
	# dove un sentiero attraversa il torrente il letto è basso: si passa a guado
	return _shaped_height(x, z) - river_carve(x, z) * (1.0 - 0.75 * path_mask(x, z))


def _terrace(h):
	k = np.floor(h / TERRACE_STEP)
	f = h / TERRACE_STEP - k
	return (k + _smooth(1.0 - TERRACE_BANK, 1.0, f)) * TERRACE_STEP


def _flatten(x, z, h):
	for fx, fz, fr in FLATS:
		level = float(_base_height(fx, fz))
		w = 1.0 - _smooth(fr, fr + 12.0, np.hypot(x - fx, z - fz))
		h = h + (level - h) * w
	return h


def _shaped_height(x, z):
	x = np.asarray(x, dtype=float)
	z = np.asarray(z, dtype=float)
	raw = _base_height(x, z)
	d_axis = np.abs(x - valley_x(z))
	d_river = np.abs(x - river_x(z))
	r = np.hypot(x, z)
	w = (1.0 - _smooth(*TERRACE_FADE, r)) * _smooth(30.0, 46.0, d_axis) * _smooth(9.0, 18.0, d_river)
	terr = _flatten(x, z, raw + (_terrace(raw) - raw) * w)
	# i sentieri seguono il pendio naturale (con le spianate): tagliano le scarpate
	m = path_mask(x, z)
	return terr + (_flatten(x, z, raw) - terr) * m


def _trace_path(start, target_alt: float, first_side: int, switch_len: float = 38.0, step: float = 2.0, max_len: float = 900.0) -> list:
	"""Sentiero a tornanti: sale dal punto `start` con pendenza PATH_GRADE, tagliando
	il versante di traverso e girando ogni `switch_len` metri."""
	pts = [start]
	x, z = start
	side, run, total = first_side, 0.0, 0.0
	e = 1.0
	while total < max_len:
		h = float(_base_height(x, z))
		if h >= target_alt or abs(x) > SIZE / 2 - 20 or abs(z) > SIZE / 2 - 20:
			break
		gx = float(_base_height(x + e, z) - _base_height(x - e, z)) / (2 * e)
		gz = float(_base_height(x, z + e) - _base_height(x, z - e)) / (2 * e)
		g = math.hypot(gx, gz)
		if g < 1e-4:
			dx, dz = x / max(math.hypot(x, z), 1e-3), z / max(math.hypot(x, z), 1e-3)  # piano: si va verso l'esterno
		else:
			ux, uz = gx / g, gz / g  # in salita
			cx, cz = -uz * side, ux * side  # di traverso
			sa = min(1.0, PATH_GRADE / g)
			ca = math.sqrt(1.0 - sa * sa)
			dx, dz = cx * ca + ux * sa, cz * ca + uz * sa
		x, z = x + dx * step, z + dz * step
		pts.append((x, z))
		run += step
		total += step
		if run >= switch_len and g > PATH_GRADE * 1.5:
			side, run = -side, 0.0
	return pts


# Sentieri: dal paese alla cascina (dritto) e tre a tornanti sul versante ovest,
# più uno sul versante est oltre il torrente, dalla strada che sale a nord.
def _paths() -> list:
	paths = [[(-36.0, 26.0), (-48.0, 33.0), (-60.0, 40.0)]]
	for (sx, sz), side, alt in (((-50.0, -8.0), 1, 95.0), ((-44.0, -40.0), -1, 80.0), ((-48.0, 70.0), 1, 70.0), ((2.0, -120.0), 1, 70.0)):
		paths.append(_trace_path((sx, sz), alt, side))
	# primo tratto in piano dal bordo del paese all'inizio del sentiero
	paths[1].insert(0, (-34.0, -6.0))
	paths[2].insert(0, (-26.0, -26.0))
	return paths




def path_distance(x, z):
	"""Distanza (m) dal sentiero più vicino."""
	x = np.asarray(x, dtype=float)
	z = np.asarray(z, dtype=float)
	shape = np.broadcast(x, z).shape
	px = np.broadcast_to(x, shape).reshape(-1)
	pz = np.broadcast_to(z, shape).reshape(-1)
	best = np.full(px.shape, np.inf)
	# solo i segmenti vicini al riquadro dei punti (i sentieri stanno vicino al paese)
	if px.size:
		lo_x, hi_x, lo_z, hi_z = px.min() - 10, px.max() + 10, pz.min() - 10, pz.max() + 10
		segs = _SEGS[(np.maximum(_SEGS[:, 0], _SEGS[:, 2]) >= lo_x) & (np.minimum(_SEGS[:, 0], _SEGS[:, 2]) <= hi_x)
			& (np.maximum(_SEGS[:, 1], _SEGS[:, 3]) >= lo_z) & (np.minimum(_SEGS[:, 1], _SEGS[:, 3]) <= hi_z)]
		for start in range(0, px.size, 20000):
			qx, qz = px[start:start + 20000, None], pz[start:start + 20000, None]
			ax, az, bx, bz = segs[:, 0], segs[:, 1], segs[:, 2], segs[:, 3]
			vx, vz = bx - ax, bz - az
			t = np.clip(((qx - ax) * vx + (qz - az) * vz) / np.maximum(vx * vx + vz * vz, 1e-9), 0.0, 1.0)
			d = np.hypot(qx - (ax + t * vx), qz - (az + t * vz))
			if d.size:
				best[start:start + 20000] = d.min(axis=1)
	return best.reshape(shape) if shape else float(best[0])


def path_mask(x, z):
	"""1 sul sentiero, 0 lontano: la fascia larga il doppio del sentiero raccorda le scarpate."""
	return 1.0 - _smooth(PATH_W * 0.6, PATH_W * 2.2, path_distance(x, z))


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
	for p in PATHS:
		_path_strip(roads, p)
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


def _path_strip(m: Mesh, pts2d, step: float = 2.0) -> None:
	"""Sentiero di terra battuta appoggiato al terreno (senza collisione propria)."""
	pts = []
	for (x0, z0), (x1, z1) in zip(pts2d, pts2d[1:]):
		n = max(1, int(math.hypot(x1 - x0, z1 - z0) / step))
		for k in range(n):
			t = k / n
			pts.append((x0 + (x1 - x0) * t, z0 + (z1 - z0) * t))
	pts.append(pts2d[-1])
	hs = height(np.array([p[0] for p in pts]), np.array([p[1] for p in pts]))
	half = PATH_W / 2
	for k in range(len(pts) - 1):
		(x0, z0), (x1, z1) = pts[k], pts[k + 1]
		y0, y1 = float(hs[k]) + 0.05, float(hs[k + 1]) + 0.05
		length = math.hypot(x1 - x0, z1 - z0)
		if length < 1e-3:
			continue
		px, pz = -(z1 - z0) / length * half, (x1 - x0) / length * half
		m.faces.append(([(x0 - px, y0, z0 - pz), (x0 + px, y0, z0 + pz), (x1 + px, y1, z1 + pz), (x1 - px, y1, z1 - pz)], "terra"))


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


# calcolati qui in fondo: servono le funzioni del versante naturale
PATHS = _paths()
_SEGS = np.array([(a[0], a[1], b[0], b[1]) for p in PATHS for a, b in zip(p, p[1:])], dtype=float)
