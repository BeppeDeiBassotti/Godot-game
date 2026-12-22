"""Strade, sentieri e piazza: la superficie che si vede e quella su cui si cammina.

Tutto nasce dalle linee centrali (`terreno.CORRIDORS`): spostando una strada o aggiungendo
un vialetto in `terreno.PATHS`, forma, bordi, incroci e attacco alla piazza seguono da soli.

Niente gradini: la sezione è una schiena d'asino bassa che ai bordi entra **sotto** il
terreno vero (i suoi triangoli, non la formula), quindi si sale da ogni lato camminando.
Anche in testa, in coda, dove due strisce si incrociano e contro la piazza la striscia
scende sotto quello che incontra. Lo controlla tests/soak/strada_senza_gradini.gd.
Niente strisce piatte appoggiate sopra: solchi, sassi, lastre ed erba sono volumi veri.
"""
from __future__ import annotations

import math
import random

import numpy as np

from lowpoly import Mesh, newell

STEP = 1.3  # un anello di vertici ogni tanti metri
SINK = 0.06  # quanto il bordo sta sotto il terreno
CLEAR = 0.03  # la striscia sta almeno così sopra il terreno, tra i due bordi
WALL_DROP = 1.2  # terreno più in basso di così sotto il bordo: muretto di sostegno
BANK_RUN = 1.7  # metri di scarpata per ogni metro di dislivello, sotto quella misura (30°)
WALL_DEEP = 0.5  # il muretto entra così nel terreno
END_FADE = 1.6  # in testa e in coda la striscia scende nel terreno in questi metri
PLAZA_R = 10.5
PLAZA_BASE = 0.02  # fondo di sabbia tra le lastre della piazza
PLAZA_TOP = 0.045
PAVED_R = 46.0  # fin qui (dal centro del paese) i solchi della strada sono lastricati
TUFT_R = 170.0  # oltre, niente ciuffi e ghiaia: non si vedono e pesano

# Profili: (posizione di traverso come parte della mezza larghezza, altezza sul terreno)
ROAD_PROFILE = [(-0.86, 0.05), (-0.62, 0.095), (-0.36, 0.05), (-0.14, 0.10), (0.14, 0.10), (0.36, 0.05), (0.62, 0.095), (0.86, 0.05)]
PATH_PROFILE = [(-0.72, 0.055), (-0.25, 0.04), (0.25, 0.045), (0.72, 0.055)]
ROAD_TONES = ("strada_a", "strada_b", "strada_c")
PATH_TONES = ("sentiero_a", "sentiero_b", "sentiero_c")
SLAB_TONES = ("lastra_a", "lastra_b", "lastra_c", "lastra_d")
STONE_TONES = ("lastra_b", "lastra_d", "pietra", "pietra_chiara")


def _smooth01(t: float) -> float:
	t = min(max(t, 0.0), 1.0)
	return t * t * (3 - 2 * t)


class Ground:
	"""Quota dei triangoli veri del terreno (griglia tremolante di `build_terrain`)."""

	def __init__(self, X, Z, H, size: float, cell: float) -> None:
		self.X, self.Z, self.H, self.size, self.cell = X, Z, H, size, cell
		self.n = X.shape[0] - 1

	def __call__(self, x, z):
		x = np.atleast_1d(np.asarray(x, dtype=float))
		z = np.atleast_1d(np.asarray(z, dtype=float))
		out = np.full(x.shape, np.nan)
		gi = np.floor((x + self.size / 2) / self.cell).astype(int)
		gj = np.floor((z + self.size / 2) / self.cell).astype(int)
		for di in (0, -1, 1):
			for dj in (0, -1, 1):
				i = np.clip(gi + di, 0, self.n - 1)
				j = np.clip(gj + dj, 0, self.n - 1)
				a, b, c, d = (i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)
				even = (i + j) % 2 == 0
				for t in range(2):
					# le stesse due diagonali alternate di build_terrain
					p = [np.where(even, u, v) for u, v in zip((a, d, c) if t == 0 else (a, c, b), (a, d, b) if t == 0 else (d, c, b))]
					self._fill(out, x, z, [(self.X[q[0], q[1]], self.Z[q[0], q[1]], self.H[q[0], q[1]]) for q in p])
		return out

	@staticmethod
	def _fill(out, x, z, tri) -> None:
		(x0, z0, h0), (x1, z1, h1), (x2, z2, h2) = tri
		det = (z1 - z2) * (x0 - x2) + (x2 - x1) * (z0 - z2)
		det = np.where(np.abs(det) < 1e-9, 1e-9, det)
		u = ((z1 - z2) * (x - x2) + (x2 - x1) * (z - z2)) / det
		v = ((z2 - z0) * (x - x2) + (x0 - x2) * (z - z2)) / det
		w = 1.0 - u - v
		inside = np.isnan(out) & (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6)
		out[inside] = (u * h0 + v * h1 + w * h2)[inside]


class Line:
	"""Linea centrale infittita e smussata, con le normali."""

	def __init__(self, pts, half: float) -> None:
		p = np.array(pts, dtype=float)
		s = np.concatenate([[0.0], np.cumsum(np.maximum(np.hypot(np.diff(p[:, 0]), np.diff(p[:, 2])), 1e-6))])
		k = max(2, int(round(s[-1] / STEP)) + 1)
		q = np.stack([np.interp(np.linspace(0, s[-1], k), s, p[:, c]) for c in range(3)], axis=1)
		for _ in range(4):  # spigoli della linea arrotondati: la striscia non si accavalla
			q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
		t = np.gradient(q[:, [0, 2]], axis=0)
		t /= np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-9)[:, None]
		self.p, self.half = q, half
		self.side = np.stack([-t[:, 1], t[:, 0]], axis=1)
		self.arc = np.linspace(0, s[-1], k)
		self.length = s[-1]

	def nearest(self, x, z):
		"""(distanza dal bordo, quota del centro) per ogni punto."""
		px, pz = self.p[:, 0], self.p[:, 2]
		d = np.hypot(x[:, None] - px[None], z[:, None] - pz[None])
		i = d.argmin(axis=1)
		off = np.abs((x - px[i]) * self.side[i, 0] + (z - pz[i]) * self.side[i, 1])
		# oltre un capo conta la distanza vera
		along = np.sqrt(np.maximum(d[np.arange(len(i)), i] ** 2 - off ** 2, 0.0))
		return np.where(along > STEP, d[np.arange(len(i)), i], off) - self.half, self.p[i, 1]


def build(corridors: list, ground: Ground, road_w: float) -> tuple[Mesh, Mesh, Mesh]:
	"""(superficie, sassi e ciuffi, quello su cui si cammina)."""
	vis, det, col = Mesh(), Mesh(), Mesh()
	rng = random.Random(1974)
	lines = [Line(pts, half) for pts, half, _lift, _c in corridors]
	for k, line in enumerate(lines):
		is_road = line.half >= road_w / 2 - 1e-6
		_strip(vis, det, col, line, lines[:k], ground, is_road, rng)
	_plaza(vis, rng)
	return vis, det, col


def _strip(vis: Mesh, det: Mesh, col: Mesh, line: Line, earlier: list, ground: Ground, is_road: bool, rng: random.Random) -> None:
	profile = ROAD_PROFILE if is_road else PATH_PROFILE
	n = len(line.p)
	# bordo mosso, ma piano: onde lente più un tremolio
	wob = []
	for _side in range(2):
		a, b, c = rng.random() * 9, rng.random() * 9, 0.13 if is_road else 0.1
		wob.append([c * math.sin(s * 0.45 + a) + c * math.sin(s * 1.13 + b) + rng.uniform(-0.05, 0.05) for s in line.arc])
	offs = np.zeros((n, len(profile) + 2))
	for k in range(n):
		offs[k, 0] = -(line.half + 0.18 + wob[0][k])
		offs[k, -1] = line.half + 0.18 + wob[1][k]
		for c, (f, _h) in enumerate(profile):
			jit = rng.uniform(-0.13, 0.13) if 0 < c < len(profile) - 1 else 0.0
			offs[k, c + 1] = f * line.half + jit + (0.6 * wob[0][k] * -1 if c == 0 else 0.6 * wob[1][k] if c == len(profile) - 1 else 0.0)
	# dove il terreno accanto è un po' più basso il bordo si allarga in una scarpata che si
	# sale a piedi; il muretto resta solo dove è alto davvero
	side_drop = np.zeros((n, 2))
	for _ in range(3):
		wide = offs.copy()
		wide[:, 0] -= side_drop[:, 0] * BANK_RUN
		wide[:, -1] += side_drop[:, 1] * BANK_RUN
		x = line.p[:, 0][:, None] + line.side[:, 0][:, None] * wide
		z = line.p[:, 2][:, None] + line.side[:, 1][:, None] * wide
		g = ground(x.ravel(), z.ravel()).reshape(x.shape)
		drop = np.nan_to_num(line.p[:, 1][:, None] - g[:, [0, -1]])
		side_drop = np.where((drop > 0.15) & (drop < WALL_DROP), np.maximum(side_drop, drop), side_drop)
	offs = wide
	base = np.repeat(line.p[:, 1][:, None], x.shape[1], axis=1)
	g = np.where(np.isnan(g), base, g)
	lift = np.array([0.0] + [h for _f, h in profile] + [0.0])[None, :]
	lift = lift + np.array([[rng.uniform(-0.012, 0.012) for _ in range(x.shape[1])] for _ in range(n)])
	y = np.maximum(base + lift, g + CLEAR)
	wall = np.zeros((n, 2), dtype=bool)
	for s, c in ((0, 0), (1, -1)):
		wall[:, s] = base[:, c] - g[:, c] > WALL_DROP
		y[:, c] = np.where(wall[:, s], base[:, c] + 0.03, g[:, c] - SINK)
	# in testa e in coda scende sotto il terreno
	low = g - SINK
	flush = np.maximum(base, g) + CLEAR * 0.7  # a filo di quello che incontra
	fade = np.array([_smooth01(min(s, line.length - s) / END_FADE) for s in line.arc])[:, None]
	# contro la piazza e le strisce già fatte si infila sotto
	r = np.hypot(x, z)
	y = low + (y - low) * fade
	y = np.minimum(y, flush + (y - flush) * np.vectorize(_smooth01)((r - PLAZA_R) / END_FADE))
	# sotto il giro esterno continua ancora un metro, appena sotto la sabbia tra le lastre
	y = np.where(r < PLAZA_R, np.minimum(y, base + PLAZA_BASE - 0.01), y)
	y = low + (y - low) * np.vectorize(_smooth01)((r - PLAZA_R + 2.6) / 1.0)
	hidden = r < PLAZA_R - 2.0
	for other in earlier:
		d, h = other.nearest(x.ravel(), z.ravel())
		d, h = d.reshape(x.shape), h.reshape(x.shape)
		near = (d < 0.1) & (np.abs(h - base) < 0.6)  # non un altro giro, più alto o più basso
		w = np.vectorize(_smooth01)((d + 0.6) / 0.7)
		y = np.where(near, low + (y - low) * w, y)
		hidden |= near & (d < -0.6)
		wall &= ~np.stack([near[:, 0], near[:, -1]], axis=1)
	tones = ROAD_TONES if is_road else PATH_TONES
	last = x.shape[1] - 1
	P = lambda k, c: (float(x[k, c]), float(y[k, c]), float(z[k, c]))
	# la collisione usa solo bordo, spalla, spalla, bordo: un piano liscio sotto i piedi
	walk = [0, 1, last - 1, last]
	for k in range(n - 1):
		for c in range(last):
			if hidden[k, c] and hidden[k + 1, c] and hidden[k, c + 1] and hidden[k + 1, c + 1]:
				continue
			_quad(vis, P(k, c), P(k, c + 1), P(k + 1, c + 1), P(k + 1, c), lambda c=c, k=k: _tone(tones, c, last, k, is_road, line, rng), rng.random() < 0.5)
		if hidden[k].all() and hidden[k + 1].all():
			continue
		mid = [lift_mean(y, k + i) for i in (0, 1)]
		for c0, c1 in zip(walk, walk[1:]):
			q = [list(P(k, c0)), list(P(k, c1)), list(P(k + 1, c1)), list(P(k + 1, c0))]
			for v, (kk, c) in zip(q, ((0, c0), (0, c1), (1, c1), (1, c0))):
				if 0 < c < last:
					v[1] = max(v[1], mid[kk])
			_quad(col, *[tuple(v) for v in q], "sentiero_a", k % 2)
		for s, c in ((0, 0), (1, last)):
			if wall[k, s] or wall[k + 1, s]:
				_wall(vis, col, P(k, c), P(k + 1, c), g[k, c], g[k + 1, c], line.side[k] * (-1 if s == 0 else 1), rng)
	_details(det, vis, line, x, y, z, hidden, wall, is_road, rng)


def lift_mean(y, k: int) -> float:
	"""Quota media del piano di un anello, senza i bordi."""
	return float(np.mean(y[k, 1:-1]))


def _tone(tones, c: int, last: int, k: int, is_road: bool, line: Line, rng: random.Random) -> str:
	r = math.hypot(line.p[k, 0], line.p[k, 2])
	if is_road:
		if c == last // 2 and r > PAVED_R and math.sin(line.arc[k] * 0.33) + rng.uniform(-0.5, 0.5) > -0.35:
			return "erba"  # la schiena d'erba tra i due solchi
		if c in (2, 3, last - 4, last - 3):  # i solchi, di terra più scura
			return tones[2] if rng.random() < 0.75 else tones[1]
	if c in (0, last - 1):
		return tones[1] if rng.random() < 0.7 else tones[2]
	patch = math.sin(line.arc[k] * 0.21 + c * 0.7) * 0.25
	return tones[0] if rng.random() < 0.68 + patch else tones[1]


def _up(pts) -> list:
	return pts if newell(pts)[1] >= 0 else list(reversed(pts))


def _quad(m: Mesh, a, b, c, d, color, flip: int) -> None:
	"""Due triangoli (i quattro vertici non stanno mai su un piano solo); `color` è un
	nome o una funzione chiamata per ogni triangolo."""
	for tri in (([a, b, c], [a, c, d]) if flip else ([a, b, d], [b, c, d])):
		if newell(tri) != (0.0, 0.0, 0.0):
			m.faces.append((_up(tri), color() if callable(color) else color))


def _wall(vis: Mesh, col: Mesh, a, b, ga: float, gb: float, out, rng: random.Random) -> None:
	"""Muretto di sostegno a corsi di pietra sotto il bordo."""
	la, lb = min(float(ga), a[1]) - WALL_DEEP, min(float(gb), b[1]) - WALL_DEEP
	rows = max(1, int(round((a[1] - la) / 0.4)))
	for i in range(rows):
		t0, t1 = i / rows, (i + 1) / rows
		q = [(a[0], a[1] + (la - a[1]) * t0, a[2]), (b[0], b[1] + (lb - b[1]) * t0, b[2]), (b[0], b[1] + (lb - b[1]) * t1, b[2]), (a[0], a[1] + (la - a[1]) * t1, a[2])]
		nrm = newell(q)
		if nrm[0] * out[0] + nrm[2] * out[1] < 0:
			q.reverse()
		vis.faces.append((q, rng.choice(STONE_TONES)))
	q = [a, b, (b[0], lb, b[2]), (a[0], la, a[2])]
	nrm = newell(q)
	if nrm[0] * out[0] + nrm[2] * out[1] < 0:
		q.reverse()
	col.faces.append((q, "pietra"))


# --- Volumi: sassi, lastre, ciuffi --------------------------------------------

def _stone(m: Mesh, x: float, y: float, z: float, r: float, h: float, color: str, rng: random.Random, sides: int = 6) -> None:
	"""Sasso mezzo interrato: base larga, spalla e cima inclinata (chiuso di sopra)."""
	a0 = rng.random() * math.tau
	sx, sz = rng.uniform(0.75, 1.2), rng.uniform(0.75, 1.2)
	tilt = rng.uniform(-0.3, 0.3)
	low, top = [], []
	for i in range(sides):
		a = a0 + math.tau * i / sides
		k = r * rng.uniform(0.88, 1.1)
		cx, cz = math.cos(a) * sx, math.sin(a) * sz
		low.append((x + cx * k, y - 0.05, z + cz * k))
		top.append((x + cx * k * 0.66, y + h * (1.0 + tilt * cx), z + cz * k * 0.66))
	_cap(m, low, top, color)


def _cap(m: Mesh, low, top, color: str) -> None:
	cx = sum(p[0] for p in low) / len(low)
	cz = sum(p[2] for p in low) / len(low)
	for i in range(len(low)):
		j = (i + 1) % len(low)
		q = [low[i], low[j], top[j], top[i]]
		nrm = newell(q)
		if nrm[0] * (low[i][0] + low[j][0] - 2 * cx) + nrm[2] * (low[i][2] + low[j][2] - 2 * cz) < 0:
			q.reverse()
		m.faces.append((q, color))
	m.faces.append((_up(top), color))


def _slab(m: Mesh, corners, top_y, color: str, rng: random.Random, gap: float = 0.03, deep: float = 0.06) -> None:
	"""Lastra di pietra: contorno stretto di `gap`, bordo smussato, cima appena storta.
	`corners` in pianta, `top_y(x, z)` la quota della cima."""
	cx = sum(p[0] for p in corners) / len(corners)
	cz = sum(p[1] for p in corners) / len(corners)
	low, top = [], []
	dy = rng.uniform(-0.006, 0.006)
	for px, pz in corners:
		d = max(math.hypot(px - cx, pz - cz), 1e-3)
		k0, k1 = 1 - gap / d, 1 - (gap + 0.035) / d
		x0, z0, x1, z1 = cx + (px - cx) * k0, cz + (pz - cz) * k0, cx + (px - cx) * k1, cz + (pz - cz) * k1
		low.append((x0, top_y(x0, z0) - deep, z0))
		top.append((x1, top_y(x1, z1) + dy + rng.uniform(-0.004, 0.004), z1))
	_cap(m, low, top, color)


def _tuft(m: Mesh, x: float, y: float, z: float, h: float, rng: random.Random) -> None:
	"""Ciuffo: quattro o cinque lame a tre facce, piegate in fuori."""
	n = rng.randint(4, 5)
	a0 = rng.random() * math.tau
	for i in range(n):
		a = a0 + math.tau * i / n + rng.uniform(-0.4, 0.4)
		hh, lean, w = h * rng.uniform(0.65, 1.1), h * rng.uniform(0.35, 0.8), 0.028
		bx, bz = x + math.cos(a) * 0.05, z + math.sin(a) * 0.05
		tip = (bx + math.cos(a) * lean, y + hh, bz + math.sin(a) * lean)
		ring = [(bx + math.cos(a + k) * w, y - 0.03, bz + math.sin(a + k) * w) for k in (0.0, 2.1, 4.2)]
		for p, q in ((0, 1), (1, 2), (2, 0)):
			f = [ring[p], ring[q], tip]
			nrm = newell(f)
			mx, mz = (ring[p][0] + ring[q][0]) / 2 - bx, (ring[p][2] + ring[q][2]) / 2 - bz
			if nrm[0] * mx + nrm[2] * mz < 0:
				f.reverse()
			m.faces.append((f, "erba" if i else "erba_secca"))


def _details(m: Mesh, vis: Mesh, line: Line, x, y, z, hidden, wall, is_road: bool, rng: random.Random) -> None:
	n, last = x.shape[0], x.shape[1] - 1

	def at(k: int, t: float, u: float):
		"""Punto sulla superficie: anello k + t, u da 0 (bordo sinistro) a 1."""
		c = min(max(int(u * last), 0), last - 1)
		f = u * last - c
		out = []
		for arr in (x, y, z):
			p = arr[k, c] + (arr[k, c + 1] - arr[k, c]) * f
			q = arr[k + 1, c] + (arr[k + 1, c + 1] - arr[k + 1, c]) * f
			out.append(float(p + (q - p) * t))
		return out

	for k in range(n - 1):
		if hidden[k].any() or hidden[k + 1].any():
			continue
		r = math.hypot(line.p[k, 0], line.p[k, 2])
		# in testa e in coda la striscia sta sotto terra
		if min(line.arc[k], line.length - line.arc[k + 1]) < END_FADE or r < PLAZA_R + END_FADE:
			continue
		# sassi mezzi interrati lungo i bordi, a gruppetti
		for u, s in ((0.6 / last, 0), (1 - 0.6 / last, 1)):
			if wall[k, s] or wall[k + 1, s]:
				continue
			if rng.random() < (0.42 if r < TUFT_R else 0.2):
				for _ in range(rng.choice((1, 1, 2, 3))):
					px, py, pz = at(k, rng.random(), min(max(u + rng.uniform(-0.05, 0.05), 0.02), 0.98))
					size = rng.uniform(0.08, 0.2)
					_stone(m, px, py + 0.02, pz, size, size * rng.uniform(0.3, 0.5), rng.choice(STONE_TONES), rng)
			if r < TUFT_R:
				for _ in range(rng.choice((1, 1, 2, 3))):
					t = rng.uniform(-0.25, 0.5) / last
					px, py, pz = at(k, rng.random(), t if s == 0 else 1 - t)
					_tuft(m, px, py + 0.04, pz, rng.uniform(0.18, 0.4), rng)
		if r > TUFT_R:
			continue
		# ghiaia sparsa sul piano
		for _ in range(rng.choice((0, 1, 2)) if is_road else rng.choice((0, 0, 1))):
			px, py, pz = at(k, rng.random(), rng.uniform(0.2, 0.8))
			size = rng.uniform(0.035, 0.075)
			_stone(m, px, py, pz, size, size * 0.45, rng.choice(STONE_TONES), rng, 5)
		if is_road and r > PAVED_R and rng.random() < 0.45:
			px, py, pz = at(k, rng.random(), rng.uniform(0.46, 0.54))
			_tuft(m, px, py, pz, rng.uniform(0.1, 0.18), rng)
	if is_road:
		_wheel_slabs(vis, line, rng)


def _wheel_slabs(m: Mesh, line: Line, rng: random.Random) -> None:
	"""Dentro il paese le ruote corrono su due file di lastre ("trottatoie"), come nelle
	strade vecchie di montagna; verso la campagna si diradano."""
	for sgn in (-1, 1):
		s = PLAZA_R - 9.0 + 0.4
		while s < line.length - 2.0:
			step = rng.uniform(0.75, 1.15)
			mid = np.array([np.interp(s + step / 2, line.arc, line.p[:, c]) for c in range(3)])
			r = math.hypot(mid[0], mid[2])
			if r > PAVED_R + 14.0:
				break
			keep = rng.random() > max(0.04, (r - PAVED_R + 6.0) / 20.0)
			if keep and r > PLAZA_R + 0.4:
				k = min(int(np.searchsorted(line.arc, s)), len(line.p) - 1)
				sx, sz = line.side[k]
				tx, tz = sz, -sx
				o, w = sgn * 0.74 + rng.uniform(-0.03, 0.03), rng.uniform(0.27, 0.33)
				corners = []
				for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
					l = a * step / 2 + rng.uniform(-0.03, 0.03)
					q = o + b * w
					corners.append((mid[0] + tx * l + sx * q, mid[2] + tz * l + sz * q))
				lift = 0.10 * _smooth01((r - PLAZA_R) / END_FADE)
				ys = lambda px, pz: float(np.interp(s + step / 2 + (px - mid[0]) * tx + (pz - mid[2]) * tz, line.arc, line.p[:, 1])) + max(lift, 0.035)
				_slab(m, corners, ys, rng.choice(SLAB_TONES), rng, deep=0.09)
			s += step


def _plaza(m: Mesh, rng: random.Random) -> None:
	"""Piazza lastricata: anelli di lastre irregolari su un fondo di sabbia, con il giro
	esterno di pietre più lunghe che fa da bordo."""
	seg = 48
	for i in range(seg):
		a0, a1 = math.tau * i / seg, math.tau * (i + 1) / seg
		rim = [(math.cos(a) * PLAZA_R, PLAZA_BASE, math.sin(a) * PLAZA_R) for a in (a0, a1)]
		m.faces.append((_up([(0.0, PLAZA_BASE, 0.0), rim[0], rim[1]]), "sabbia_piazza"))
		out = [(math.cos(a) * (PLAZA_R + 0.35), -0.05, math.sin(a) * (PLAZA_R + 0.35)) for a in (a0, a1)]
		m.faces.append((_up([rim[0], rim[1], out[1], out[0]]), "sabbia_piazza"))
	rings = [1.2]
	while rings[-1] < PLAZA_R - 1.5:
		rings.append(rings[-1] + rng.uniform(0.72, 0.98))
	k = (PLAZA_R - 0.62 - rings[0]) / (rings[-1] - rings[0])
	rings = [rings[0] + (r - rings[0]) * k for r in rings] + [PLAZA_R]
	top = lambda _x, _z: PLAZA_TOP
	for i, (r0, r1) in enumerate(zip(rings, rings[1:])):
		border = i == len(rings) - 2
		dark = border or i % 4 == 1
		count = max(6, int(math.tau * (r0 + r1) / 2 / (1.25 if border else 0.95)))
		cuts = [math.tau * (c + (0.0 if border else rng.uniform(-0.2, 0.2))) / count + i * 0.37 for c in range(count)]
		cuts.append(cuts[0] + math.tau)
		for a0, a1 in zip(cuts, cuts[1:]):
			am = (a0 + a1) / 2
			corners = [(math.cos(a) * r, math.sin(a) * r) for a, r in ((a0, r0), (am, r0), (a1, r0), (a1, r1), (am, r1), (a0, r1))]
			tone = rng.choice(("lastra_c", "lastra_d")) if dark else rng.choice(("lastra_a", "lastra_a", "lastra_b", "lastra_c"))
			_slab(m, corners, top, tone, rng, gap=0.025, deep=0.05)


def chunks(m: Mesh, side: float = 125.0) -> list:
	"""La stessa mesh a quadrati di `side` metri: quelli fuori vista non si disegnano."""
	cells: dict = {}
	for pts, color in m.faces:
		key = (math.floor(pts[0][0] / side + 0.5), math.floor(pts[0][2] / side + 0.5))
		cells.setdefault(key, Mesh()).faces.append((pts, color))
	return [cells[k] for k in sorted(cells)]
