"""Il torrente: letto di ghiaia con le sponde, massi, salti d'acqua e pelo dell'acqua.

Il solco largo è scavato in `terreno.py` (`river_carve`); qui sopra nasce un letto più fitto
che gli dà forma: curve, pozze e raschi, spiaggette di ghiaia, bordi che entrano sotto i
triangoli veri del terreno (come in strade.py: niente gradini). La riva la disegna l'acqua
dove incontra il letto, quindi non è mai dritta. Il pelo dell'acqua va in
`data/terreno/torrente.json` e lo costruisce `world/nature/torrente.gd`, che lo fa scorrere.
"""
from __future__ import annotations

import json
import math
import random

import numpy as np

from lowpoly import Mesh
from strade import Ground, _quad, _stone, _tuft

STEP = 1.25  # una sezione ogni tanti metri
SINK = 0.06  # quanto il bordo del letto sta sotto il terreno
CLEAR = 0.04  # quanto sta sopra, tra i due bordi
DEPTH = 0.42  # profondità in mezzo alle pozze
FALL = 0.36  # altezza di un salto d'acqua
FALL_LENGTH = 1.3  # metri in cui l'acqua scende
VILLAGE_TILT = 0.007  # in paese il fondovalle è piatto: pendenza data all'acqua (m al metro)
VILLAGE_TILT_R = 50.0
MAX_REACH = 8.8  # il letto non va oltre, dal centro del solco
DETAIL_R = 230.0  # oltre questa distanza dal paese niente ciuffi e pochi sassi
FORD_REACH = 10.0  # fin qui dal sentiero l'acqua segue il terreno spianato
FORD = 1.6  # vicino a un sentiero (m dal bordo) il letto si abbassa e niente massi

DRY = ("greto_a", "greto_b", "greto_a", "greto_c")
WET = ("fondo_a", "fondo_b", "fondo_a")
ROCKS = ("masso_a", "masso_b", "masso_c")
COLS = 12  # vertici per sezione
BANK = (0, 1, COLS - 3, COLS - 2)  # le fasce della sezione che sono prato, non ghiaia


def _wave(s, *terms):
	return sum(a * np.sin(s * f + p) for a, f, p in terms)


def _levels(s, nominal, rng: random.Random):
	"""Quota dell'acqua a gradini: pozze quasi piane e salti di FALL metri, dove la valle
	scende di altrettanto. Restituisce (quote, schiuma 0–1, ascisse dei salti)."""
	k = int(30 / STEP)
	pad = np.pad(nominal, k, mode="edge")
	smooth = np.convolve(pad, np.ones(2 * k + 1) / (2 * k + 1), mode="valid")
	smooth = np.minimum.accumulate(smooth)  # l'acqua non risale mai
	level = np.zeros(len(s))
	foam = np.zeros(len(s))
	falls = []
	now = smooth[0] + FALL / 2
	next_drop = FALL * rng.uniform(0.85, 1.15)
	for i in range(len(s)):
		while now - smooth[i] > next_drop - FALL / 2 + 1e-6:
			falls.append((float(s[i]), next_drop))
			now -= next_drop
			next_drop = FALL * rng.uniform(0.8, 1.25)
		level[i] = now
	start = float(smooth[0] + FALL / 2)
	level[:] = start
	for at, drop in falls:
		t = np.clip((s - at) / FALL_LENGTH + 0.5, 0.0, 1.0)
		level -= drop * t
		# bianca sul salto, poi si spegne a valle
		after = s - at
		foam = np.maximum(foam, np.where(after < -FALL_LENGTH * 0.6, 0.0, np.clip(1.15 - np.maximum(after - 0.4, 0.0) / 3.2, 0.0, 1.0)))
	return level, foam, [a for a, _d in falls]


def build(T, ground: Ground) -> tuple[Mesh, Mesh, Mesh, Mesh, dict]:
	"""(letto, massi e ciuffi, collisione del letto, collisione delle sponde a prato, dati del
	pelo dell'acqua). `T` è il modulo terreno."""
	rng = random.Random(48)
	bed, det, col, meadow = Mesh(), Mesh(), Mesh(), Mesh()
	# il torrente scende verso sud (+Z)
	z = np.arange(-T.SIZE / 2 + 10, T.SIZE / 2 - 10, STEP)
	x = np.asarray(T.river_x(z), dtype=float)
	n = len(z)
	s = np.concatenate([[0.0], np.cumsum(np.hypot(np.diff(x), np.diff(z)))])
	tx, tz = np.gradient(x), np.gradient(z)
	ln = np.hypot(tx, tz)
	side = np.stack([tz / ln, -tx / ln], axis=1)  # verso est (la riva opposta al paese)
	nominal = np.asarray(T.river_level(z), dtype=float) - VILLAGE_TILT * np.clip(z, -VILLAGE_TILT_R, VILLAGE_TILT_R)
	level, foam, falls = _levels(s, nominal, rng)
	# curve del filo d'acqua e larghezza che cambia, riva per riva
	bend = _wave(s, (0.75, 0.115, 0.4), (0.4, 0.23, 2.1))
	left = 2.35 + _wave(s, (0.45, 0.17, 1.0), (0.3, 0.41, 0.3), (0.16, 0.97, 2.0))
	right = 2.35 + _wave(s, (0.45, 0.15, 3.0), (0.3, 0.37, 1.3), (0.16, 1.07, 0.5))
	deep = DEPTH * (1.0 + 0.35 * np.sin(s * 0.31 + 1.0))
	path_d, path_h = T.corridor_query(x, z)
	ford = np.clip(1.0 - (path_d - 0.3) / FORD, 0.0, 1.0)

	def reach(sign: int, shore):
		"""Fin dove arriva la ghiaia: dove il terreno torna sopra l'acqua di un palmo."""
		out = np.full(n, MAX_REACH)
		want = 0.28 + 0.16 * np.sin(s * 0.5 + sign) + 0.1 * np.sin(s * 1.37 + 2 * sign)
		for d in np.arange(MAX_REACH, 2.0, -0.3):
			g = ground(x + side[:, 0] * d * sign, z + side[:, 1] * d * sign)
			out = np.where(g >= level + want, d, out)
		return np.maximum(out + 0.35, shore + 1.1)

	lo, hi = -left + bend, right + bend
	# attorno a un sentiero il terreno è spianato alla sua quota: l'acqua ci passa sopra con
	# un velo (il guado) e scende dopo, invece di sparire sotto terra
	need = np.full(n, -np.inf)
	for k01 in (0.1, 0.3, 0.5, 0.7, 0.9):
		d = lo + (hi - lo) * k01
		need = np.fmax(need, ground(x + side[:, 0] * d, z + side[:, 1] * d) + 0.13)
	need = np.where(path_d < FORD_REACH, need, -np.inf)
	need = np.where(path_d < FORD, np.fmin(need, path_h + 0.11), need)
	raised = np.maximum(level, np.maximum.accumulate(need[::-1])[::-1])
	raised = np.minimum.accumulate(np.where(path_d < FORD_REACH + 4.0, raised, level))
	steep = np.clip(-np.gradient(raised) / 0.16, 0.0, 1.0)
	foam = np.where(raised > level + 0.01, steep * 0.9, foam)
	level = raised
	e_lo, e_hi = -reach(-1, -lo), reach(1, hi)
	# la ghiaia è una striscia stretta che ogni tanto si allarga in una spiaggetta, da una
	# parte o dall'altra; poi comincia la sponda a prato
	bar_lo = 0.45 + 1.5 * np.clip(_wave(s, (0.8, 0.115, 0.4), (0.4, 0.31, 1.0)), 0.0, 1.0)
	bar_hi = 0.45 + 1.5 * np.clip(-_wave(s, (0.8, 0.115, 0.4), (0.4, 0.29, 2.0)), 0.0, 1.0)
	g_lo, g_hi = np.maximum(lo - bar_lo, e_lo + 0.5), np.minimum(hi + bar_hi, e_hi - 0.5)
	# sezione: bordo, mezza sponda, fine della ghiaia, battigia, sott'acqua, fondo, e poi
	# lo stesso dall'altra parte
	offs = np.stack([
		e_lo, (e_lo + g_lo) / 2, g_lo, lo - 0.2, lo + 0.35, bend - left * 0.45,
		bend + right * 0.45, hi - 0.35, hi + 0.2, g_hi, (e_hi + g_hi) / 2, e_hi], axis=1)
	jit = np.array([[rng.uniform(-0.12, 0.12) for _ in range(COLS)] for _ in range(n)])
	jit[:, [0, -1]] *= 2.0
	offs = offs + jit
	bump = np.array([[rng.uniform(-0.05, 0.05) for _ in range(COLS)] for _ in range(n)])
	px = x[:, None] + side[:, 0][:, None] * offs
	pz = z[:, None] + side[:, 1][:, None] * offs
	g = ground(px.ravel(), pz.ravel()).reshape(px.shape)
	g = np.where(np.isnan(g), level[:, None] + 1.0, g)
	zero = np.zeros(n)
	top_lo, top_hi = 0.13 + 0.09 * bar_lo, 0.13 + 0.09 * bar_hi  # quota della ghiaia dove finisce
	rise = np.stack([zero, (top_lo + g[:, 0] - level) / 2 + 0.05, top_lo, zero + 0.07, zero - 0.12, -deep,
		-deep * 0.95, zero - 0.12, zero + 0.07, top_hi, (top_hi + g[:, -1] - level) / 2 + 0.05, zero], axis=1)
	py = np.maximum(level[:, None] + rise + bump, g + CLEAR)
	py[:, 0] = g[:, 0] - SINK
	py[:, -1] = g[:, -1] - SINK
	# dove passa un sentiero il letto si infila sotto
	py = py + (np.minimum(py, np.minimum(g, path_h[:, None]) - SINK) - py) * ford[:, None]
	P = lambda k, c: (float(px[k, c]), float(py[k, c]), float(pz[k, c]))

	def tone(k: int, c: int):
		def pick() -> str:
			if c in BANK:
				return "erba"
			mid = (py[k, c] + py[k, c + 1]) / 2 - level[k]
			return rng.choice(DRY if mid > 0.03 else WET)
		return pick

	for k in range(n - 1):
		for c in range(COLS - 1):
			flip = rng.random() < 0.5
			q = (P(k, c), P(k, c + 1), P(k + 1, c + 1), P(k + 1, c))
			_quad(bed, *q, tone(k, c), flip)
			_quad(meadow if c in BANK else col, *q, "greto_a", flip)

	def surface(k: int, d: float):
		"""Punto del letto alla sezione k, `d` metri di lato dal centro del solco."""
		return float(x[k] + side[k, 0] * d), float(np.interp(d, offs[k], py[k])), float(z[k] + side[k, 1] * d)

	def boulder(k: int, d: float, r: float, h: float) -> None:
		bx, by, bz = surface(k, d)
		bx += rng.uniform(-0.4, 0.4)
		bz += rng.uniform(-0.4, 0.4)
		first = len(det.faces)
		_boulder(det, bx, by, bz, r, h, rng.choice(ROCKS), rng)
		if h > 0.3:
			col.faces.extend(det.faces[first:])

	near = np.hypot(x, z) < DETAIL_R
	fall_rows = {int(np.searchsorted(s, a)) for a in falls}
	for k in range(2, n - 2):
		if ford[max(k - 2, 0):k + 3].max() > 0.0:
			continue
		if k in fall_rows:
			# la soglia del salto: massi di traverso, con dei varchi per l'acqua
			d = lo[k] - 0.2
			while d < hi[k] + 0.3:
				if rng.random() < 0.7:
					r = rng.uniform(0.3, 0.62)
					boulder(k, d, r, r * rng.uniform(0.75, 1.05) + deep[k] * 0.45)
				d += rng.uniform(0.7, 1.15)
			continue
		if rng.random() < (0.34 if near[k] else 0.16):  # massi sparsi, più sulle rive
			sign = rng.choice((-1, 1))
			edge = lo[k] if sign < 0 else hi[k]
			r = rng.choice((0.25, 0.35, 0.5, 0.8)) * rng.uniform(0.85, 1.2)
			boulder(k, edge + sign * rng.uniform(-0.9, 1.0), r, r * rng.uniform(0.6, 0.95))
		if not near[k]:
			continue
		for _ in range(rng.choice((2, 3, 4, 6))):  # ciottoli
			sign = rng.choice((-1, 1))
			edge = lo[k] if sign < 0 else hi[k]
			cx, cy, cz = surface(k, edge + sign * rng.uniform(-0.6, 0.3 + (bar_lo if sign < 0 else bar_hi)[k]))
			r = rng.uniform(0.06, 0.17)
			_stone(det, cx + rng.uniform(-0.5, 0.5), cy, cz + rng.uniform(-0.5, 0.5), r, r * 0.55, rng.choice(ROCKS + DRY), rng, 5)
		for sign, edge in ((-1, g_lo[k]), (1, g_hi[k])):  # erba alta dove finisce la ghiaia
			for _ in range(rng.choice((1, 1, 2, 3))):
				cx, cy, cz = surface(k, edge + sign * rng.uniform(-0.15, 0.7))
				_tuft(det, cx, cy, cz + rng.uniform(-0.6, 0.6), rng.uniform(0.25, 0.6), rng)

	# pelo dell'acqua: largo fin sotto la ghiaia, la riva la fa il letto
	rows = []
	for k in range(n):
		a, b = lo[k] - 1.0, hi[k] + 1.0
		rows.append([round(float(v), 2) for v in (x[k] + side[k, 0] * a, z[k] + side[k, 1] * a, x[k] + side[k, 0] * b, z[k] + side[k, 1] * b)] + [round(float(level[k]), 3), round(float(foam[k]), 2)])
	data = {
		"descrizione": "Pelo dell'acqua del torrente, da nord a sud. Generato da tools/modelli/fiume.py: non modificare a mano.",
		"righe": rows,  # [x e z della riva ovest, x e z della riva est, quota, schiuma]
	}
	return bed, det, col, meadow, data


def _boulder(m: Mesh, x: float, y: float, z: float, r: float, h: float, color: str, rng: random.Random) -> None:
	"""Masso di fiume tondeggiante: base interrata, pancia, spalla e cima, tutto un pezzo."""
	from lowpoly import newell

	sides = 7
	a0 = rng.random() * math.tau
	sx, sz = rng.uniform(0.8, 1.25), rng.uniform(0.8, 1.25)
	lean = (rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15))
	wob = [rng.uniform(0.88, 1.1) for _ in range(sides)]
	rings = []
	for hh, k in ((-0.25, 0.95), (h * 0.35, 1.0), (h * 0.8, 0.72)):
		rings.append([(x + (math.cos(a0 + math.tau * i / sides) * wob[i] * k * sx + lean[0] * hh) * r,
			y + hh * rng.uniform(0.9, 1.1), z + (math.sin(a0 + math.tau * i / sides) * wob[i] * k * sz + lean[1] * hh) * r) for i in range(sides)])
	top = (x + lean[0] * r, y + h, z + lean[1] * r)
	for lower, upper in zip(rings, rings[1:]):
		for i in range(sides):
			j = (i + 1) % sides
			for tri in ([lower[i], lower[j], upper[j]], [lower[i], upper[j], upper[i]]):
				nrm = newell(tri)
				if nrm[0] * (tri[0][0] - x) + nrm[2] * (tri[0][2] - z) < 0:
					tri.reverse()
				m.faces.append((tri, color))
	for i in range(sides):
		tri = [rings[-1][i], rings[-1][(i + 1) % sides], top]
		if newell(tri)[1] < 0:
			tri.reverse()
		m.faces.append((tri, color))


def write_water(path, data: dict) -> None:
	path.write_text(json.dumps(data, separators=(",", ":"), ensure_ascii=False))
