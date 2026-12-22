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
HAIRPIN_R = 3.5  # raggio dei tornanti (più stretto = meno dislivello da fare nella curva)
# Strade e sentieri: il terreno sotto è spianato alla quota del centro (niente pendenza
# di traverso) per CORRIDOR_FLAT metri oltre il bordo, poi raccorda in CORRIDOR_BANK.
# CORRIDOR_FLAT >= CELL * 1.42: ogni triangolo del terreno che tocca la striscia ha
# tutti i vertici nella parte piana, quindi il terreno non buca mai la strada.
CORRIDOR_FLAT = CELL * 1.45
CORRIDOR_BANK = 4.0
ROAD_LIFT = 0.12  # spessore visibile della strada sopra il terreno
PATH_LIFT = 0.08  # spessore visibile del sentiero
SKIRT = 0.5  # i fianchi scendono almeno così sotto il terreno: nessuna fessura
# Pendenza massima lungo strade e sentieri: oltre, a piedi non si sale senza saltare
# (i tornanti seguivano il versante e arrivavano al 100%).
MAX_GRADE = 0.3
# Rampetta solo nella collisione, dal bordo della striscia al terreno: il gradino di
# ROAD_LIFT / PATH_LIFT non ferma più chi ci sale di traverso.
EDGE_RAMP = 0.6
# Spianate: (x, z, raggio). Cascina con i pascoli, piazzale sotto la miniera, radura della
# legna; quella dell'imbocco della miniera, in cima ai tornanti, la aggiunge mine_spot().
FLATS = [(-66.0, 44.0, 30.0), (-22.0, -72.0, 12.0), (-29.7, -26.8, 7.0)]
# A nord, oltre il bivio della miniera (scheda 20, H8): la vecchia armeria sulla strada e,
# un centinaio di metri più su, la cava infossata dove si chiama l'orda di zombie
# (world/arena_zombie.gd). Per spostarle basta cambiare questi numeri e rigenerare
# genera_paesaggio.py e genera_paese.py: spianate, scavo, sentiero e radure li seguono.
ARMERIA = (-24.0, -168.0)  # sul lato est della strada nord, la porta (−X) verso la strada
ARMERIA_FLAT = 9.0
# Centro della cava (x, z) e rotazione: il +Z dell'arena (dove sale la rampa) guarda la strada.
ARENA = (-95.0, -262.0, math.pi / 2)
# Misure come in world/arena_zombie.gd (HALF, DEPTH, RAMP_HALF, RAMP_LENGTH) e mezzo lato del
# bordo di terra che l'arena costruisce attorno alla fossa (ground_half nella scena).
ARENA_HALF = 15.0
ARENA_DEPTH = 3.2
ARENA_RAMP_HALF = 2.0
ARENA_RAMP_LENGTH = 12.0
ARENA_COLLAR = 30.0
# Sotto la fossa il terreno scende così sotto il fondo: il fondo dell'arena lo copre.
ARENA_DIG = 1.5
# Sentiero in cima al quale c'è l'imbocco della miniera (indice in PATHS: 1 = ovest,
# 3 = sud-ovest sopra la cascina, 4 = nord, dalla strada col cartello "Miniera · Passo").
MINE_PATH = 4
MINE_AHEAD = 4.5  # l'imbocco sta così oltre la fine del sentiero, dentro il versante
MINE_FLAT = 9.0  # raggio della spianata, centrata sulla fine del sentiero: ci si arriva in piano


def height(x, z):
	"""Quota del terreno: pianori, spianate, letto del torrente, e sotto strade e
	sentieri una fascia piana alla quota del loro centro."""
	base = _shaped_height(x, z) - river_carve(x, z)
	d, hc = corridor_query(x, z)
	m = 1.0 - _smooth(CORRIDOR_FLAT, CORRIDOR_FLAT + CORRIDOR_BANK, d)
	return np.minimum(base + (hc - base) * m, arena_cap(x, z))


def arena_level() -> float:
	"""Quota del bordo della cava (la spianata attorno): l'origine del nodo dell'arena."""
	return float(_base_height(ARENA[0], ARENA[1]))


def arena_local(x, z):
	"""(x, z) nel riferimento dell'arena: +Z verso la rampa."""
	cx, cz, th = ARENA
	dx = np.asarray(x, dtype=float) - cx
	dz = np.asarray(z, dtype=float) - cz
	c, s = math.cos(th), math.sin(th)
	return dx * c - dz * s, dx * s + dz * c


def arena_cap(x, z):
	"""Quota massima del terreno nella cava: sotto la fossa e la rampa scende sotto il
	fondo, sotto il bordo di terra resta alla quota della spianata; fuori nessun limite.
	La fossa si allarga di una cella oltre i muri: i triangoli del terreno (4 m) non
	risalgono mai dentro."""
	lx, lz = arena_local(x, z)
	ax, az = np.abs(lx), np.abs(lz)
	level = arena_level()
	pit = (ax <= ARENA_HALF + CELL + 1.0) & (az <= ARENA_HALF + CELL + 1.0)
	ramp = (ax <= ARENA_RAMP_HALF + CELL) & (lz > 0) & (lz <= ARENA_HALF + ARENA_RAMP_LENGTH)
	collar = (ax <= ARENA_COLLAR + 1.0) & (az <= ARENA_COLLAR + 1.0)
	deep = level - ARENA_DEPTH - ARENA_DIG
	return np.where(pit | ramp, deep, np.where(collar, level, np.inf))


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
	return _flatten(x, z, raw + (_terrace(raw) - raw) * w)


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
			# tornante: mezzo giro attorno a un punto a monte, così i due tratti partono
			# già distanti (2 * HAIRPIN_R) e non si sovrappongono
			ux, uz = gx / g, gz / g
			cx, cz = -uz * side, ux * side
			ox, oz = x + ux * HAIRPIN_R, z + uz * HAIRPIN_R
			for k in range(1, 9):
				a = math.pi * k / 8
				x = ox + (-ux * math.cos(a) + cx * math.sin(a)) * HAIRPIN_R
				z = oz + (-uz * math.cos(a) + cz * math.sin(a)) * HAIRPIN_R
				pts.append((x, z))
			total += math.pi * HAIRPIN_R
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
	# il sentiero della miniera si stacca dalla strada nord (prima cominciava in mezzo al
	# prato, a 26 m dalla strada, e non si capiva da dove si saliva)
	paths[4].insert(0, (float(valley_x(-120.0)), -120.0))
	# dalla strada nord alla cima della rampa della cava (indice 5)
	paths.append(_arena_path())
	return [_join_at_first_meeting(p, paths[:i]) for i, p in enumerate(paths)]


def _arena_path() -> list:
	"""Dalla cima della rampa della cava, dritto fino alla strada nord."""
	cx, cz, th = ARENA
	reach = ARENA_COLLAR + 1.0
	sx, sz = cx + math.sin(th) * reach, cz + math.cos(th) * reach
	return [(sx, sz), (float(valley_x(sz)), sz)]


def _join_at_first_meeting(line: list, earlier: list, near: float = 5.0) -> list:
	"""Un sentiero che arriva addosso a uno già tracciato finisce lì e ci si innesta:
	prima due sentieri del versante ovest correvano affiancati per centinaia di metri,
	a quote diverse, con muretti e gradini tra l'uno e l'altro."""
	others = [pt for other in earlier for pt in other]
	if not others:
		return line
	ox = np.array([p[0] for p in others])
	oz = np.array([p[1] for p in others])
	for k, (x, z) in enumerate(line):
		if k < 3:
			continue  # l'attacco può partire vicino a un altro sentiero
		d = np.hypot(ox - x, oz - z)
		i = int(d.argmin())
		if d[i] < near:
			return line[:k] + [others[i]]
	return line




def _road_line(direction: int, step: float = 5.0) -> list:
	"""Centro della strada in pianta: direction +1 verso sud (arriva), −1 verso nord."""
	pts = []
	z = 9.0
	while z < SIZE / 2 - 5:
		zz = direction * z
		pts.append((float(valley_x(zz)), zz))
		z += step
	return pts


def _densify(pts2d, step: float) -> list:
	out = []
	for (x0, z0), (x1, z1) in zip(pts2d, pts2d[1:]):
		n = max(1, int(math.hypot(x1 - x0, z1 - z0) / step))
		for k in range(n):
			t = k / n
			out.append((x0 + (x1 - x0) * t, z0 + (z1 - z0) * t))
	out.append(pts2d[-1])
	return out


def _corridors() -> list:
	"""(punti [(x, z, quota)], mezza larghezza, spessore, colore) per strade e sentieri.
	La quota del centro segue il pendio naturale (con le spianate, senza i gradini dei
	pianori: il sentiero taglia le scarpate), lisciata lungo la linea; dove un sentiero
	attraversa il torrente scende di poco: guado."""
	out = []
	lines = [(_road_line(d), ROAD_W / 2, ROAD_LIFT, "ghiaia_strada", True) for d in (1, -1)]
	lines += [(_densify(p, 2.0), PATH_W / 2, PATH_LIFT, "terra", False) for p in PATHS]
	for pts, half, lift, color, is_road in lines:
		xs = np.array([p[0] for p in pts])
		zs = np.array([p[1] for p in pts])
		raw = _shaped_height(xs, zs) if is_road else _flatten(xs, zs, _base_height(xs, zs))
		h = raw - 0.25 * river_carve(xs, zs)
		k = 3
		hp = np.pad(h, k, mode="edge")
		h = np.convolve(hp, np.ones(2 * k + 1) / (2 * k + 1), mode="valid")
		out.append((xs, h, zs, half, lift, color))
	heights = _limit_grade([(xs, zs, h) for xs, h, zs, *_ in out], MAX_GRADE)
	return [([(float(x), float(y), float(z)) for x, y, z in zip(xs, h, zs)], half, lift, color)
		for (xs, _h, zs, half, lift, color), h in zip(out, heights)]


def _limit_grade(lines: list, grade: float, tie: float = 2.0, rounds: int = 6000) -> list:
	"""Quote di strade e sentieri con pendenza al massimo `grade`: dove un tratto è
	troppo ripido (un tornante su un versante ripido) i due estremi si avvicinano di
	quota e l'eccesso si spalma sui tratti vicini, che di solito salgono piano. Dove
	due linee si incrociano o corrono vicine (meno di `tie` metri) le quote vengono
	tenute uguali, così all'incrocio non nasce un gradino. Ogni correzione sposta due
	punti di quantità opposte: in media la linea resta sul versante; il primo punto
	di ogni linea (attacco al paese o alla strada) non si muove.
	`lines`: [(xs, zs, quote)]; restituisce le quote nuove, nello stesso ordine."""
	hs = [np.array(h, dtype=float) for _xs, _zs, h in lines]
	caps = [np.maximum(np.hypot(np.diff(xs), np.diff(zs)), 1e-3) * grade for xs, zs, _h in lines]
	# coppie di punti di linee diverse che devono stare alla stessa quota
	ties = []
	for a in range(len(lines)):
		for b in range(a + 1, len(lines)):
			xa, za = lines[a][0], lines[a][1]
			xb, zb = lines[b][0], lines[b][1]
			d = np.hypot(xa[:, None] - xb[None, :], za[:, None] - zb[None, :])
			ia, ib = np.nonzero(d < tie)
			if len(ia):
				ties.append((a, b, ia, ib))
	for _ in range(rounds):
		worst = 0.0
		for h, cap in zip(hs, caps):
			if len(h) < 2:
				continue
			dh = np.diff(h)
			over = np.abs(dh) - cap
			worst = max(worst, float(over.max()))
			fix = np.where(over > 0.0, np.sign(dh) * over * 0.5, 0.0)
			h[:-1] += fix
			h[1:] -= fix
			h[0] -= fix[0]  # il primo punto resta fermo: tutta la correzione al secondo
			h[1] -= fix[0]
		for a, b, ia, ib in ties:
			gap = hs[a][ia] - hs[b][ib]
			worst = max(worst, float(np.abs(gap).max()) - 0.05)
			# un punto può avere più vicini: si muove della media delle correzioni
			for h, idx, sign in ((hs[a], ia, -1.0), (hs[b], ib, 1.0)):
				move = np.zeros(len(h))
				count = np.zeros(len(h))
				np.add.at(move, idx, sign * gap * 0.5)
				np.add.at(count, idx, 1.0)
				h += np.where(count > 0, move / np.maximum(count, 1.0), 0.0)
		if worst <= 1e-3:
			break
	return hs


def corridor_query(x, z):
	"""(distanza dal bordo della strada o del sentiero più vicino, quota da dare al terreno).

	La quota è quella del centro del tratto più vicino; se però un altro tratto (un'altra
	strada o un altro giro di tornante) passa abbastanza vicino da volere il terreno piano
	anche lì, vince il più basso dei due: il terreno non buca mai una striscia, al massimo
	quella più alta resta sopra un muretto (i suoi fianchi scendono fino a terra)."""
	x = np.asarray(x, dtype=float)
	z = np.asarray(z, dtype=float)
	shape = np.broadcast(x, z).shape
	px = np.broadcast_to(x, shape).reshape(-1)
	pz = np.broadcast_to(z, shape).reshape(-1)
	best = np.full(px.shape, np.inf)
	hbest = np.zeros(px.shape)
	if px.size:
		reach = CORRIDOR_FLAT + CORRIDOR_BANK + ROAD_W
		lo_x, hi_x, lo_z, hi_z = px.min() - reach, px.max() + reach, pz.min() - reach, pz.max() + reach
		S = _CSEGS[(np.maximum(_CSEGS[:, 0], _CSEGS[:, 2]) >= lo_x) & (np.minimum(_CSEGS[:, 0], _CSEGS[:, 2]) <= hi_x)
			& (np.maximum(_CSEGS[:, 1], _CSEGS[:, 3]) >= lo_z) & (np.minimum(_CSEGS[:, 1], _CSEGS[:, 3]) <= hi_z)]
		if len(S):
			ax, az, bx, bz, ha, hb, half, cid, s0, s1, curved = (S[:, i] for i in range(11))
			vx, vz = bx - ax, bz - az
			vv = np.maximum(vx * vx + vz * vz, 1e-9)
			same_window = CORRIDOR_FLAT + ROAD_W
			chunk = max(1, 4_000_000 // len(S))
			for start in range(0, px.size, chunk):
				qx, qz = px[start:start + chunk, None], pz[start:start + chunk, None]
				t = np.clip(((qx - ax) * vx + (qz - az) * vz) / vv, 0.0, 1.0)
				d = np.hypot(qx - (ax + t * vx), qz - (az + t * vz)) - half
				h = ha + t * (hb - ha)
				arc = s0 + t * (s1 - s0)
				i = d.argmin(axis=1)
				rows = np.arange(len(i))
				d_near, h_near = d[rows, i], h[rows, i]
				# altri tratti che vogliono il terreno piano qui (non i vicini lungo la stessa linea)
				# (in curva la superficie non è un piano e i triangoli del terreno la bucherebbero:
				# lì contano anche i vicini lungo la stessa linea)
				near_self = (cid == cid[i][:, None]) & (np.abs(arc - arc[rows, i][:, None]) < same_window)
				other = (d < CORRIDOR_FLAT) & (~near_self | ((curved > 0) & (curved[i] > 0)[:, None]))
				h_other = np.where(other, h, np.inf).min(axis=1)
				best[start:start + chunk] = d_near
				hbest[start:start + chunk] = np.where(d_near < CORRIDOR_FLAT, np.minimum(h_near, h_other), h_near)
	if not shape:
		return float(best[0]), float(hbest[0])
	return best.reshape(shape), hbest.reshape(shape)


def path_distance(x, z):
	"""Distanza (m) dal bordo della strada o del sentiero più vicino."""
	return corridor_query(x, z)[0]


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


def road_points(direction: int) -> list:
	"""Centro della strada [(x, quota, z)]: direction +1 verso sud, −1 verso nord."""
	pts, _half, _lift, _color = CORRIDORS[0 if direction == 1 else 1]
	return [(x, y, z) for x, y, z in pts]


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
	# seconda macchia, più fine: chiazze d'erba secca e di muschio tra i prati
	fine_noise = NOISE(X / 9.0 + 700.0, Z / 9.0)
	# bordo di strade e sentieri: erba calpestata e più scura
	verge = path_distance(X, Z)
	terrain = Mesh()
	for i in range(n):
		for j in range(n):
			a = (X[i, j], H[i, j], Z[i, j])
			b = (X[i + 1, j], H[i + 1, j], Z[i + 1, j])
			c = (X[i + 1, j + 1], H[i + 1, j + 1], Z[i + 1, j + 1])
			d = (X[i, j + 1], H[i, j + 1], Z[i, j + 1])
			cn = color_noise[i, j]
			fn = fine_noise[i, j]
			near_path = min(verge[i, j], verge[i + 1, j + 1]) < VERGE_W
			for tri in ((a, d, c), (a, c, b)) if (i + j) % 2 == 0 else ((a, d, b), (d, c, b)):
				nrm = newell(tri)
				if nrm[1] < 0:
					tri = tuple(reversed(tri))
					nrm = newell(tri)
				terrain.faces.append((list(tri), _terrain_color(tri, nrm, cn, fn, near_path)))
	roads, road_col = Mesh(), Mesh()
	for pts, half, lift, color in CORRIDORS:
		_strip(roads, road_col, pts, half, lift, color)
		if half == ROAD_W / 2:
			_road_marks(roads, pts, lift)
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
	"""Gira verso l'alto le facce orizzontali (i fianchi verticali restano come sono)."""
	out = []
	for pts, name in m.faces:
		n = newell(pts)
		if n[1] < 0 and abs(n[1]) > 0.3 * math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2):
			pts = list(reversed(pts))
		out.append((pts, name))
	m.faces = out


def _facing(pts, want) -> list:
	n = newell(pts)
	return pts if n[0] * want[0] + n[1] * want[1] + n[2] * want[2] >= 0 else list(reversed(pts))


def _terrain_color(tri, nrm, cn: float, fn: float = 0.5, near_path: bool = False) -> str:
	y = sum(p[1] for p in tri) / 3
	slope = 1.0 - nrm[1]
	if y > 215 + cn * 50 and slope < 0.5:
		return "neve"
	if slope > 0.38 or y > 250:
		return "roccia_monte" if cn > 0.45 else "roccia_monte_scura"
	if near_path and y < 150:
		return "erba_scura" if fn > 0.3 else "terra"
	if y > 150 + cn * 40:
		return "erba_secca" if fn > 0.72 else "prato_monte"
	if fn > 0.78:
		return "erba_secca"
	if fn < 0.16 and slope < 0.2:
		return "muschio"
	if cn > 0.62:
		return "erba_scura"
	if cn < 0.3:
		return "prato_monte"
	return "erba"


_RING = [(0.0, 0.0)] + [(r * math.cos(a), r * math.sin(a)) for r in (CELL * 0.75, CELL * 1.5) for a in np.linspace(0, math.tau, 8, endpoint=False)]


def _lowest_around(x: float, z: float) -> float:
	return float(np.min(height(np.array([x + dx for dx, _ in _RING]), np.array([z + dz for _, dz in _RING]))))


def strip_sections(pts, half: float, lift: float) -> list:
	"""Per ogni punto della linea: (cima sinistra, cima destra, fondo sinistro, fondo destro).
	Agli angoli la sezione è a squadra sulla bisettrice, così i pezzi combaciano; i fianchi
	scendono fino sotto il terreno: dove la striscia passa sopra un tornante più basso
	diventano un muretto."""
	n = len(pts)
	sides = []
	for k in range(n):
		x, y, z = pts[k]
		a = pts[max(k - 1, 0)]
		b = pts[min(k + 1, n - 1)]
		dx, dz = b[0] - a[0], b[2] - a[2]
		ln = math.hypot(dx, dz) or 1.0
		px, pz = -dz / ln * half, dx / ln * half
		top = y + lift
		# un triangolo del terreno non scende sotto il più basso dei suoi vertici, che
		# stanno entro CELL * 1.42 dal bordo: il fianco arriva sotto il più basso di loro
		low_l = min(y, _lowest_around(x - px, z - pz)) - SKIRT
		low_r = min(y, _lowest_around(x + px, z + pz)) - SKIRT
		sides.append(((x - px, top, z - pz), (x + px, top, z + pz), (x - px, low_l, z - pz), (x + px, low_r, z + pz)))
	return sides


def _strip(m: Mesh, col, pts, half: float, lift: float, color: str) -> None:
	"""Striscia con spessore: piano in cima `lift` sopra il terreno spianato e due fianchi
	di pietra che entrano nel terreno (niente fessure, niente bordi sospesi)."""
	sides = strip_sections(pts, half, lift)
	for s0, s1 in zip(sides, sides[1:]):
		quad = _facing([s0[0], s0[1], s1[1], s1[0]], (0.0, 1.0, 0.0))
		m.faces.append((quad, color))
		if col is not None:
			col.faces.append((quad, color))
		out_l = (s0[0][0] - s0[1][0], 0.0, s0[0][2] - s0[1][2])  # verso il fianco sinistro
		m.faces.append((_facing([s0[2], s0[0], s1[0], s1[2]], out_l), "pietra"))
		m.faces.append((_facing([s0[1], s0[3], s1[3], s1[1]], (-out_l[0], 0.0, -out_l[2])), "pietra"))
		if col is not None:
			for ramp in _edge_ramps(s0, s1, lift):
				col.faces.append((ramp, color))


def _edge_ramps(s0, s1, lift: float) -> list:
	"""Le due rampette (sinistra e destra) di un pezzo di striscia, solo dove il terreno
	accanto è alla quota della striscia: sopra un muretto non c'è niente da salire."""
	out = []
	for top, other in ((0, 1), (1, 0)):
		a, b = s0[top], s1[top]
		dx, dz = s0[top][0] - s0[other][0], s0[top][2] - s0[other][2]
		ln = math.hypot(dx, dz) or 1.0
		ox, oz = dx / ln * EDGE_RAMP, dz / ln * EDGE_RAMP
		fa = (a[0] + ox, a[2] + oz)
		fb = (b[0] + ox, b[2] + oz)
		ga, gb = (float(v) for v in height(np.array([fa[0], fb[0]]), np.array([fa[1], fb[1]])))
		if a[1] - ga > lift + 0.15 or b[1] - gb > lift + 0.15 or ga > a[1] or gb > b[1]:
			continue
		# appena sotto il terreno in fondo, così il piede ci passa sopra senza scalino
		quad = [a, b, (fb[0], gb - 0.02, fb[1]), (fa[0], ga - 0.02, fa[1])]
		out.append(_facing(quad, (0.0, 1.0, 0.0)))
	return out


VERGE_W = 1.2  # fascia d'erba calpestata ai lati di strade e sentieri (m dal bordo)
RUTS = ((-0.7, 0.14, "solco"), (0.7, 0.14, "solco"), (0.0, 0.12, "erba_scura"))  # (scostamento, mezza larghezza, colore)
MARK_LIFT = 0.025  # i solchi stanno 2,5 cm sopra la strada: niente sfarfallio (docs/STILE.md)


def _road_marks(m: Mesh, pts, lift: float) -> None:
	"""Solchi delle ruote e la striscia d'erba in mezzo alla strada sterrata (solo vista,
	nessuna collisione): spezzano la striscia uniforme di ghiaia."""
	n = len(pts)
	for off, hw, color in RUTS:
		prev = None
		for k in range(n):
			x, y, z = pts[k]
			a, b = pts[max(k - 1, 0)], pts[min(k + 1, n - 1)]
			dx, dz = b[0] - a[0], b[2] - a[2]
			ln = math.hypot(dx, dz) or 1.0
			px, pz = -dz / ln, dx / ln
			top = y + lift + MARK_LIFT
			cx, cz = x + px * off, z + pz * off
			cur = ((cx - px * hw, top, cz - pz * hw), (cx + px * hw, top, cz + pz * hw))
			# la striscia d'erba si interrompe a tratti, i solchi no
			if prev is not None and (color != "erba_scura" or (k // 3) % 3 != 0):
				m.faces.append((_facing([prev[0], prev[1], cur[1], cur[0]], (0.0, 1.0, 0.0)), color))
			prev = cur


def mine_spot(paths: list) -> tuple[float, float, float, float, float]:
	"""(x, z, rotazione, x e z della fine del sentiero) dell'imbocco della miniera: poco
	oltre la fine del sentiero MINE_PATH, nella direzione in cui si arriva, girato con
	l'ingresso (+Z del modello, dove escono i binari) verso chi sale."""
	line = paths[MINE_PATH]
	(x0, z0), (x1, z1) = line[-4], line[-1]
	d = max(math.hypot(x1 - x0, z1 - z0), 1e-3)
	ex, ez = (x1 - x0) / d, (z1 - z0) / d
	return x1 + ex * MINE_AHEAD, z1 + ez * MINE_AHEAD, math.atan2(-ex, -ez), x1, z1


# calcolati qui in fondo: servono le funzioni del versante naturale
PATHS = _paths()
MINE = mine_spot(PATHS)
FLATS.append((MINE[3], MINE[4], MINE_FLAT))
FLATS.append((ARMERIA[0], ARMERIA[1], ARMERIA_FLAT))
# la cava: la spianata copre tutto il bordo di terra, angoli compresi
FLATS.append((ARENA[0], ARENA[1], ARENA_COLLAR * 1.45))
_CSEGS = np.zeros((0, 11))
CORRIDORS = _corridors()


def _segments() -> np.ndarray:
	"""Un segmento per riga: estremi, quote, mezza larghezza, linea, ascissa, e 1 se è
	in curva (tornanti: lì il terreno si abbassa alla quota più bassa della curva)."""
	rows = []
	for ci, (pts, half, _l, _c) in enumerate(CORRIDORS):
		n = len(pts)
		turn = [0.0] * n
		for k in range(1, n - 1):
			a1 = math.atan2(pts[k][2] - pts[k - 1][2], pts[k][0] - pts[k - 1][0])
			a2 = math.atan2(pts[k + 1][2] - pts[k][2], pts[k + 1][0] - pts[k][0])
			turn[k] = abs((a2 - a1 + math.pi) % math.tau - math.pi)
			# anche un cambio di pendenza conta come curva (in verticale)
			l1 = math.hypot(pts[k][0] - pts[k - 1][0], pts[k][2] - pts[k - 1][2]) or 1.0
			l2 = math.hypot(pts[k + 1][0] - pts[k][0], pts[k + 1][2] - pts[k][2]) or 1.0
			dg = abs((pts[k + 1][1] - pts[k][1]) / l2 - (pts[k][1] - pts[k - 1][1]) / l1)
			turn[k] = max(turn[k], dg * 3.0)
		arc = 0.0
		for k, (a, b) in enumerate(zip(pts, pts[1:])):
			ln = math.hypot(b[0] - a[0], b[2] - a[2])
			curved = 1.0 if max(turn[max(0, k - 4):k + 6]) > math.radians(8) else 0.0
			rows.append((a[0], a[2], b[0], b[2], a[1], b[1], half, ci, arc, arc + ln, curved))
			arc += ln
	return np.array(rows, dtype=float)


_CSEGS = _segments()
