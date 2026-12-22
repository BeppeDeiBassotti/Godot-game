"""Kit di pezzi per le case alpine visitabili.

Convenzioni (in metri, asse Y in alto):
- la pianta va da x = -W/2 a W/2 e da z = -D/2 a D/2;
- la facciata con la porta guarda verso +Z (il "davanti" dei modelli in Godot);
- il pavimento del piano terra è a y = 0.
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field

from lowpoly import GLASS, Mesh, add, by_normal, cross, mul, norm, sub

UP = (0.0, 1.0, 0.0)
FLOOR_T = 0.2  # spessore del solaio tra i piani
STEP_RISE = 0.18
PT = 0.12  # spessore dei tramezzi
PASSAGGIO = 0.95  # larghezza dei passaggi e delle porte interne
DOOR_H = 2.05  # altezza dei passaggi interni


@dataclass
class Opening:
	"""Apertura in un muro, in coordinate del muro (s lungo il muro, y in altezza)."""

	s0: float
	s1: float
	y0: float
	y1: float
	kind: str = "finestra"  # finestra | porta | porta_balcone


@dataclass
class Style:
	"""Tutti i parametri di una casa. Ogni NPC ha il suo Style."""

	width: float = 6.0
	depth: float = 7.0
	wall_t: float = 0.35
	h_ground: float = 2.8  # altezza del piano terra (pavimento → pavimento sopra)
	h_upper: float = 2.3  # altezza del piano alto fino alla gronda
	pitch_deg: float = 32.0
	overhang: float = 0.6
	roof_t: float = 0.22
	ground_mat: str = "pietra"  # muri del piano terra
	upper_mat: str = "legno"  # muri del piano alto
	inner_mat: str = "intonaco_bianco"
	upper_inner_mat: str = "legno_chiaro"
	gable_mat: str = "legno"
	roof_mat: str = "piode"
	floor_mat: str = "cotto"
	upper_floor_mat: str = "legno"
	shutter_mat: str | None = "verde_scuri"
	frame_mat: str = "intonaco_bianco"
	door_mat: str = "legno_scuro"
	log_corners: bool = True  # incastri dei tronchi agli angoli (stile blockbau)
	quoins: bool = False  # cantonali in pietra (per le case intonacate)
	balcony: bool = True
	balcony_mat: str = "legno"
	stair_side: int = -1  # -1: scala lungo il muro sinistro, +1: destro
	door_s: float = 0.65  # posizione della porta lungo la facciata (0..1)
	chimney: bool = True
	ruined: bool = False
	cellar: bool = False  # cantina chiusa nel sottoscala (scala vuota sotto, con la porta)
	glass: bool = True
	open_window: bool = True  # una finestra del piano terra apribile (ingresso alternativo)
	windows: dict = field(default_factory=lambda: {"front": 2, "back": 1, "left": 1, "right": 1})
	upper_windows: dict = field(default_factory=lambda: {"back": 1, "left": 1, "right": 1})
	# aperture in più al piano terra, in coordinate del muro: (lato, s0, s1, y0, y1, tipo).
	# "sbarre_cella": il buco con la cornice, senza vetro né scuri; le sbarre sono un nodo
	# a parte che si rompe (world/sbarre_cella.gd, la finestra della cella della caserma)
	extra_openings: list = field(default_factory=list)
	# lo stesso per il piano alto, con le quote dal pavimento di sopra
	extra_upper: list = field(default_factory=list)
	scala_davanti: float = 0.9  # spazio tra il piede della scala e il muro davanti
	# Pianta a stanze (scheda 20): tramezzi e porte interne. Di sopra il pianerottolo in
	# cima alla scala, la camera davanti e due stanze dietro (il bagno dalla parte della
	# scala); di sotto la stanza davanti con la scala e quella dietro. Senza, la casa è
	# come prima: un vano per piano.
	piante: bool = False
	pianerottolo: float = 1.1  # profondità del pianerottolo di sopra
	bagno_w: float = 2.2  # larghezza del bagno di sopra, dal muro della scala
	# i vani che hanno una porta vera (world/porta.gd) e non solo il passaggio
	porte_interne: tuple = ("bagno",)
	# la scala chiusa da un tramezzo con la sua porta ("porta_scala"): sotto c'è un locale
	# di tutti, di sopra abita qualcuno (botteghe e uffici)
	scala_chiusa: bool = False


@dataclass
class Wall:
	origin: tuple
	u: tuple
	n: tuple  # normale verso l'esterno
	length: float

	def point(self, s: float, y: float, depth: float = 0.0):
		"""Punto sul muro: depth > 0 verso l'esterno, < 0 verso l'interno."""
		return add(add(add(self.origin, mul(self.u, s)), (0, y, 0)), mul(self.n, depth))


class House:
	def __init__(self, st: Style) -> None:
		self.st = st
		self.vis = Mesh()
		self.col = Mesh()
		self.glass = Mesh()  # vetri a parte, così il materiale trasparente resta separato
		# porte d'ingresso apribili: cardine, assi del muro, misure e colore dell'anta
		self.doors: list[dict] = []
		# finestre che si aprono e si scavalcano (world/finestra.gd): ingresso alternativo
		self.windows: list[dict] = []
		self.cellar: dict = {}
		# contenitori apribili: {"kind", "pos" (x, y, z), "rot" (radianti attorno a Y)}
		self.contenitori: list[dict] = []
		# mobili che si usano col tasto E (world/mobile_uso.gd): {"activity", "alt"?,
		# "name", "pos" (x, y, z), "size" (larghezza, altezza, profondità)}
		self.mobili: list[dict] = []
		# stufa a legna (x, z) da accendere (world/stufa.gd), se c'è
		self.stufa: tuple | None = None
		# tutte le aperture dei muri esterni, per lato, in quote assolute (piano terra e
		# piano alto insieme): le legge chi disegna l'aspetto di fuori
		self.aperture: dict[str, list[Opening]] = {}
		# funzioni chiamate con la casa alla fine di build() (es. il "vestito" esterno)
		self.dopo_build: list = []
		# i vani della pianta a stanze (Style.piante): nome -> {"x0", "x1", "z0", "z1",
		# "y0", "y1", "piano"}, in coordinate del modello. Nomi: "davanti", "dietro",
		# "cantina" di sotto; "camera", "pianerottolo", "bagno", "retro" di sopra
		self.vani: dict[str, dict] = {}
		# i tramezzi: (x0, z0, x1, z1, y0, y1) della parte piena più bassa, per le prove
		self.tramezzi: list[tuple] = []
		W, D, t = st.width, st.depth, st.wall_t
		self.walls = {
			"front": Wall((-W / 2, 0, D / 2), (1, 0, 0), (0, 0, 1), W),
			"back": Wall((W / 2, 0, -D / 2), (-1, 0, 0), (0, 0, -1), W),
			"left": Wall((-W / 2, 0, -D / 2 + t), (0, 0, 1), (-1, 0, 0), D - 2 * t),
			"right": Wall((W / 2, 0, D / 2 - t), (0, 0, -1), (1, 0, 0), D - 2 * t),
		}
		self.h_eave = st.h_ground + st.h_upper
		self.tan = math.tan(math.radians(st.pitch_deg))
		self.h_ridge = self.h_eave + (W / 2) * self.tan

	# --- muri con aperture -------------------------------------------------
	def wall_segment(self, wall: Wall, y0: float, y1: float, openings: list[Opening], out_mat: str, in_mat: str, collide: bool = True) -> None:
		t = self.st.wall_t
		cuts = {0.0, wall.length}
		for o in openings:
			cuts.update((max(0.0, o.s0), min(wall.length, o.s1)))
		cuts = sorted(cuts)
		color = self._wall_color(wall, out_mat, in_mat)
		for a, b in zip(cuts, cuts[1:]):
			holes = sorted((o.y0, o.y1) for o in openings if o.s0 <= a + 1e-6 and o.s1 >= b - 1e-6)
			y = y0
			spans = []
			for h0, h1 in holes:
				if h0 > y:
					spans.append((y, h0))
				y = max(y, h1)
			if y < y1:
				spans.append((y, y1))
			for s_y0, s_y1 in spans:
				self._wall_box(wall, a, b, s_y0, s_y1, color, collide)

	def _wall_color(self, wall: Wall, out_mat: str, in_mat: str):
		n = wall.n

		def pick(fn) -> str:
			d = fn[0] * n[0] + fn[1] * n[1] + fn[2] * n[2]
			return in_mat if d < -0.5 else out_mat

		return pick

	def _wall_box(self, wall: Wall, s0: float, s1: float, y0: float, y1: float, color, collide: bool) -> None:
		t = self.st.wall_t
		p0 = wall.point(s0, y0)
		p1 = wall.point(s1, y0)
		inner = mul(wall.n, -t)
		rect = [p0, p1, add(p1, inner), add(p0, inner)]
		self.vis.extrude(rect, (0, y1 - y0, 0), color)
		if collide:
			self.col.extrude(rect, (0, y1 - y0, 0), "pietra")

	# --- dettagli di porte e finestre --------------------------------------
	def window(self, wall: Wall, o: Opening) -> None:
		st = self.st
		t = st.wall_t
		w, h = o.s1 - o.s0, o.y1 - o.y0
		cs = (o.s0 + o.s1) / 2
		cy = (o.y0 + o.y1) / 2
		fw = 0.1
		# cornice sporgente
		for (s, y, bw, bh) in [
			(cs, o.y1 + fw / 2, w + 2 * fw, fw),
			(cs, o.y0 - fw / 2, w + 2 * fw + 0.1, fw),
			(o.s0 - fw / 2, cy, fw, h),
			(o.s1 + fw / 2, cy, fw, h),
		]:
			self.vis.obox(wall.point(s, y, 0.03), wall.u, UP, bw, bh, 0.06, st.frame_mat)
		# davanzale
		self.vis.obox(wall.point(cs, o.y0 - 0.04, 0.08), wall.u, UP, w + 0.3, 0.08, 0.16, "pietra_chiara")
		mid = -t / 2
		if st.ruined:
			# assi inchiodate di traverso
			ang = math.atan2(h, w)
			diag = math.hypot(w, h)
			for sign in (1, -1):
				u = add(mul(wall.u, math.cos(ang)), (0, sign * math.sin(ang), 0))
				self.vis.obox(wall.point(cs, cy, 0.05), u, _perp(u, wall.n), diag, 0.14, 0.03, "legno_vecchio")
			if st.shutter_mat:
				# un'anta storta, l'altra mancante
				u = add(mul(wall.u, math.cos(0.5)), (0, -math.sin(0.5), 0))
				self.vis.obox(wall.point(o.s1 + w / 2 + 0.1, cy - 0.15, 0.06), u, _perp(u, wall.n), w / 2, h, 0.04, st.shutter_mat)
			return
		if o.kind == "sbarre_cella":
			return  # niente vetro né scuri: le sbarre le mette world/sbarre_cella.gd
		if o.kind == "finestra_apribile":
			# l'anta (vetro e telaio) è un nodo a parte che si apre verso l'interno:
			# qui si annota solo il cardine, come per la porta
			self.windows.append({
				"hinge": wall.point(o.s0 + 0.02, o.y0 + 0.01, -t / 2 - 0.03),
				"u": wall.u, "n": wall.n,
				"width": w - 0.04, "height": h - 0.02, "mat": "legno_scuro",
			})
		else:
			self._glazing(wall, o, cs, cy, mid, w, h)
		# scuri aperti contro il muro
		if st.shutter_mat:
			for s in (o.s0 - fw - w / 4, o.s1 + fw + w / 4):
				self.vis.obox(wall.point(s, cy, 0.05), wall.u, UP, w / 2, h, 0.04, st.shutter_mat)
				self.vis.obox(wall.point(s, cy, 0.08), wall.u, UP, w / 2 - 0.08, 0.04, 0.02, "legno_scuro")

	def _glazing(self, wall: Wall, o: Opening, cs: float, cy: float, mid: float, w: float, h: float) -> None:
		# vetro e telaio a croce
		if self.st.glass:
			self.glass.obox(wall.point(cs, cy, mid), wall.u, UP, w, h, 0.02, GLASS)
		self.vis.obox(wall.point(cs, cy, mid), wall.u, UP, 0.05, h, 0.06, "legno_scuro")
		self.vis.obox(wall.point(cs, cy + h * 0.1, mid), wall.u, UP, w, 0.05, 0.06, "legno_scuro")

	def door(self, wall: Wall, o: Opening, leaf_mat: str | None = None) -> None:
		st = self.st
		t = st.wall_t
		w, h = o.s1 - o.s0, o.y1 - o.y0
		cs = (o.s0 + o.s1) / 2
		fw = 0.14
		frame = "pietra_chiara" if o.kind == "porta" else st.frame_mat
		self.vis.obox(wall.point(cs, o.y1 + fw / 2, 0.03), wall.u, UP, w + 2 * fw, fw, 0.06, frame)
		for s in (o.s0 - fw / 2, o.s1 + fw / 2):
			self.vis.obox(wall.point(s, o.y0 + h / 2, 0.03), wall.u, UP, fw, h, 0.06, frame)
		if o.kind == "porta":
			# soglia
			self.vis.obox(wall.point(cs, 0.02, -t / 2), wall.u, UP, w, 0.04, t + 0.1, "pietra_chiara")
		leaf = leaf_mat or st.door_mat
		if st.ruined and o.kind == "porta":
			leaf = "legno_vecchio"
		if o.kind == "porta":
			# la porta d'ingresso è un nodo a parte (world/porta.gd) che si apre e si chiude:
			# qui si annota solo dove sta il cardine. L'anta chiusa sta a filo del muro interno
			# e si apre ruotando verso l'interno.
			self.doors.append({
				"hinge": wall.point(o.s0 + 0.03, o.y0, -t + 0.04),
				"u": wall.u, "n": wall.n,
				"width": w - 0.06, "height": h - 0.02, "mat": leaf,
			})
			return
		# porta del balcone: anta aperta verso l'interno, ruotata di 90° sul cardine
		hinge = wall.point(o.s0 + 0.03, o.y0 + h / 2, -t)
		c = add(hinge, mul(wall.n, -(w - 0.06) / 2))
		self.vis.obox(add(c, mul(wall.u, 0.03)), wall.n, UP, w - 0.06, h - 0.02, 0.05, leaf)
		self.vis.obox(add(add(c, mul(wall.n, -(w - 0.06) / 2 + 0.1)), mul(wall.u, 0.07)), wall.n, UP, 0.04, 0.04, 0.04, "ottone")

	# --- costruzione completa ----------------------------------------------
	def build(self) -> "House":
		st = self.st
		W, D, t = st.width, st.depth, st.wall_t
		hg, hu = st.h_ground, st.h_upper
		y_up = hg  # quota del pavimento del piano alto (sopra il solaio)

		# aperture del piano terra
		ground_ops: dict[str, list[Opening]] = {k: [] for k in self.walls}
		front = self.walls["front"]
		ds = st.door_s * W
		ground_ops["front"].append(Opening(ds - 0.5, ds + 0.5, 0.0, 2.1, "porta"))
		for side, count in st.windows.items():
			wall = self.walls[side]
			slots = _slots(wall.length, count, avoid=(ds - 0.9, ds + 0.9) if side == "front" else None)
			for s in slots:
				ground_ops[side].append(Opening(s - 0.4, s + 0.4, 1.0, 2.0))
		for side, s0, s1, y0, y1, kind in st.extra_openings:
			ground_ops[side].append(Opening(s0, s1, y0, y1, kind))
		# aperture del piano alto
		upper_ops: dict[str, list[Opening]] = {k: [] for k in self.walls}
		if st.balcony:
			upper_ops["front"].append(Opening(W / 2 - 0.45, W / 2 + 0.45, 0.0, 2.0, "porta_balcone"))
		for side, count in st.upper_windows.items():
			wall = self.walls[side]
			avoid = (W / 2 - 0.9, W / 2 + 0.9) if side == "front" and st.balcony else None
			for s in _slots(wall.length, count, avoid=avoid):
				upper_ops[side].append(Opening(s - 0.35, s + 0.35, 0.8, 1.7))
		for side, s0, s1, y0, y1, kind in st.extra_upper:
			upper_ops[side].append(Opening(s0, s1, y0, y1, kind))
		# la scala non deve finire contro una finestra laterale
		stair_wall = "left" if st.stair_side < 0 else "right"
		ground_ops[stair_wall] = [o for o in ground_ops[stair_wall] if not self._under_stair(stair_wall, o)]
		# una finestra del piano terra si apre e si scavalca: l'ingresso alternativo
		# (prima sul retro, poi sui fianchi; mai la casa in rovina, che ha le assi inchiodate)
		if st.open_window and not st.ruined:
			for side in ("back", "left", "right"):
				ops = [o for o in ground_ops[side] if o.kind == "finestra"]
				if ops:
					o = ops[0]
					ground_ops[side][ground_ops[side].index(o)] = Opening(o.s0, o.s1, o.y0, o.y1, "finestra_apribile")
					break

		# muri
		for side in self.walls:
			self.aperture[side] = list(ground_ops[side]) + [Opening(o.s0, o.s1, o.y0 + hg, o.y1 + hg, o.kind) for o in upper_ops[side]]
		for side, wall in self.walls.items():
			self.wall_segment(wall, 0.0, hg, ground_ops[side], st.ground_mat, st.inner_mat)
			upper = [Opening(o.s0, o.s1, o.y0 + hg, o.y1 + hg, o.kind) for o in upper_ops[side]]
			self.wall_segment(wall, hg, self.h_eave, upper, st.upper_mat, st.upper_inner_mat)
			for o in ground_ops[side]:
				(self.door if o.kind == "porta" else self.window)(wall, o)
			for o in upper:
				(self.door if o.kind == "porta_balcone" else self.window)(wall, o)
		self.gables()
		self.floors()
		self.stairs()
		if st.piante:
			self.interni()
		self.roof()
		if st.log_corners:
			self.log_corner_ends()
		if st.quoins:
			self.quoin_stones()
		if st.balcony:
			self.balcony_front()
		if st.chimney:
			self.chimney()
		# zoccolo in pietra attorno alla base
		self.vis.box((-W / 2 - 0.06, 0, -D / 2 - 0.06), (W / 2 + 0.06, 0.3, -D / 2 + 0.01), "pietra_scura")
		self.vis.box((-W / 2 - 0.06, 0, -D / 2 - 0.06), (-W / 2 + 0.01, 0.3, D / 2 + 0.06), "pietra_scura")
		self.vis.box((W / 2 - 0.01, 0, -D / 2 - 0.06), (W / 2 + 0.06, 0.3, D / 2 + 0.06), "pietra_scura")
		# davanti si interrompe a ogni porta (il municipio ne ha due)
		x = -W / 2 - 0.06
		for o in sorted((o for o in ground_ops["front"] if o.kind == "porta"), key=lambda o: o.s0):
			self.vis.box((x, 0, D / 2 - 0.01), (-W / 2 + o.s0 - 0.14, 0.3, D / 2 + 0.06), "pietra_scura")
			x = -W / 2 + o.s1 + 0.14
		self.vis.box((x, 0, D / 2 - 0.01), (W / 2 + 0.06, 0.3, D / 2 + 0.06), "pietra_scura")
		for f in self.dopo_build:
			f(self)
		return self

	def _under_stair(self, side: str, o: Opening) -> bool:
		z0, z1 = self.stair_range()
		wall = self.walls[side]
		a = wall.point(o.s0 - 0.2, 0)[2]
		b = wall.point(o.s1 + 0.2, 0)[2]
		lo, hi = min(a, b), max(a, b)
		return hi > z0 and lo < z1

	def stair_range(self) -> tuple[float, float]:
		st = self.st
		run = (st.h_ground / STEP_RISE) * 0.27
		z_hi = st.depth / 2 - st.wall_t - st.scala_davanti  # parte vicino alla porta
		return (z_hi - run, z_hi)

	def stair_x(self) -> tuple[float, float]:
		st = self.st
		inner = st.width / 2 - st.wall_t
		if st.stair_side < 0:
			return (-inner, -inner + 0.9)
		return (inner - 0.9, inner)

	def gables(self) -> None:
		st = self.st
		W, D, t = st.width, st.depth, st.wall_t
		for z, sign in ((D / 2, 1), (-D / 2, -1)):
			tri = [(-W / 2, self.h_eave, z), (W / 2, self.h_eave, z), (0.0, self.h_ridge, z)]
			self.vis.extrude(tri, (0, 0, -sign * t), _gable_color(st, sign))
			self.col.extrude(tri, (0, 0, -sign * t), "pietra")
		# finestrella tonda (ottagonale) nel timpano posteriore: solo decorazione
		self.vis.obox((0, self.h_eave + (self.h_ridge - self.h_eave) * 0.4, -D / 2 - 0.03), (1, 0, 0), UP, 0.5, 0.35, 0.05, "nero")

	def floors(self) -> None:
		st = self.st
		W, D, t = st.width, st.depth, st.wall_t
		xi, zi = W / 2 - t, D / 2 - t
		# pavimento del piano terra
		self.vis.box((-xi, 0, -zi), (xi, 0.04, zi), st.floor_mat)
		self.col.box((-xi - t, -0.2, -zi - t), (xi + t, 0.04, zi + t), "pietra")
		# solaio con il buco della scala
		y0, y1 = st.h_ground - FLOOR_T, st.h_ground
		sx0, sx1 = self.stair_x()
		sz0, sz1 = self.stair_range()
		color = by_normal(st.upper_floor_mat, "legno_scuro", "legno_scuro")
		for mn, mx in _rect_minus((-xi, -zi, xi, zi), (sx0, sz0, sx1, sz1)):
			self.vis.box((mn[0], y0, mn[1]), (mx[0], y1, mx[1]), color)
			self.col.box((mn[0], y0, mn[1]), (mx[0], y1, mx[1]), "pietra")
		# travi a vista sotto il solaio
		n = max(2, int(D / 1.2))
		for i in range(n):
			z = -zi + (i + 0.5) * (2 * zi / n)
			if sz0 - 0.1 < z < sz1 + 0.1:
				continue
			self.vis.box((-xi, y0 - 0.16, z - 0.08), (xi, y0, z + 0.08), "trave")
		# ringhiera attorno al buco della scala, sul lato verso la stanza (con la pianta a
		# stanze lì c'è il tramezzo della camera)
		rail_x = sx1 if st.stair_side < 0 else sx0
		if st.piante:
			self.vis.box((sx0, y1 + 0.9, sz1 - 0.04), (sx1, y1 + 0.97, sz1 + 0.04), "legno_scuro")
			self.col.box((sx0, y1, sz1 - 0.04), (sx1, y1 + 1.0, sz1 + 0.04), "pietra")
			return
		self.vis.box((rail_x - 0.03, y1, sz0), (rail_x + 0.03, y1 + 0.95, sz0 + 0.06), "legno_scuro")
		self.vis.box((rail_x - 0.03, y1, sz1 - 0.06), (rail_x + 0.03, y1 + 0.95, sz1), "legno_scuro")
		self.vis.box((rail_x - 0.04, y1 + 0.9, sz0), (rail_x + 0.04, y1 + 0.97, sz1), "legno_scuro")
		self.col.box((rail_x - 0.04, y1, sz0 + 1.0), (rail_x + 0.04, y1 + 1.0, sz1), "pietra")
		# lato del buco senza scala (in alto): ringhiera trasversale
		self.vis.box((sx0, y1 + 0.9, sz1 - 0.04), (sx1, y1 + 0.97, sz1 + 0.04), "legno_scuro")
		self.col.box((sx0, y1, sz1 - 0.04), (sx1, y1 + 1.0, sz1 + 0.04), "pietra")

	def stairs(self) -> None:
		st = self.st
		sx0, sx1 = self.stair_x()
		sz0, sz1 = self.stair_range()
		n = round(st.h_ground / STEP_RISE)
		rise = st.h_ground / n
		run = (sz1 - sz0) / n
		if st.cellar:
			self.sottoscala(n, rise, run)
			return
		# gradini pieni: si sale andando verso il retro (−Z)
		for i in range(n):
			z_front = sz1 - i * run
			self.vis.box((sx0, 0, z_front - run), (sx1, (i + 1) * rise, z_front), by_normal("legno", "legno_scuro"))
		# collisione a rampa: il giocatore sale senza incastrarsi nei gradini
		ramp = [(sx0, 0.0, sz1 + 0.05), (sx0, 0.0, sz0), (sx0, st.h_ground, sz0)]
		self.col.extrude(ramp, (sx1 - sx0, 0, 0), "pietra")

	def sottoscala(self, n: int, rise: float, run: float) -> None:
		"""Scala vuota sotto, chiusa da assi: dentro c'è una cantina con la porta sul lato
		della stanza. Annota in self.cellar la porta, la botola e lo spazio interno."""
		st = self.st
		sx0, sx1 = self.stair_x()
		sz0, sz1 = self.stair_range()
		h = st.h_ground
		# gradini a dente di sega: da sotto si vede la scala vera
		for i in range(n):
			z_front = sz1 - i * run
			self.vis.box((sx0, max(0.0, (i - 1) * rise), z_front - run), (sx1, (i + 1) * rise, z_front), by_normal("legno", "legno_scuro"))
		# collisione: una rampa spessa 25 cm, così sotto resta lo spazio della cantina
		slab = [(sx0, 0.0, sz1 + 0.05), (sx0, h, sz0), (sx0, h - 0.25, sz0), (sx0, -0.25, sz1 + 0.05)]
		self.col.extrude(slab, (sx1 - sx0, 0, 0), "pietra")
		# lato verso la stanza: assi di legno fino alla scala
		room = sx1 if st.stair_side < 0 else sx0
		side = 1 if st.stair_side < 0 else -1  # verso la stanza, in x
		x0, x1 = sorted((room, room + side * 0.08))
		tri = [(x0, 0.0, sz1), (x0, 0.0, sz0), (x0, h - rise, sz0)]
		self.vis.extrude(tri, (x1 - x0, 0, 0), by_normal("legno_vecchio", "legno_scuro"))
		self.col.extrude(tri, (x1 - x0, 0, 0), "pietra")
		for k in range(1, 7):
			z = sz1 - k * (sz1 - sz0) / 7
			top = (h - rise) * (sz1 - z) / (sz1 - sz0)
			self.vis.box((x0 - 0.01, 0.0, z - 0.015), (x1 + 0.01, top, z + 0.015), "legno_scuro")
		# testata verso il retro, con il vano della porta (largo 0.78, alto 1.9: con 0.7
		# il giocatore, largo 0.6, non passava tra l'anta aperta e lo stipite)
		ex0, ex1 = sorted((sx0 if st.stair_side < 0 else sx1, x1 if st.stair_side < 0 else x0))
		ze0, ze1 = sz0 - 0.08, sz0
		top = h - FLOOR_T
		dx0 = (ex0 + ex1) / 2 - 0.39
		dx1 = dx0 + 0.78
		for a, b in ((ex0, dx0), (dx1, ex1)):
			self.vis.box((a, 0.0, ze0), (b, top, ze1), by_normal("legno_vecchio", "legno_scuro"))
			self.col.box((a, 0.0, ze0), (b, top, ze1), "pietra")
		self.vis.box((dx0, 1.9, ze0), (dx1, top, ze1), by_normal("legno_vecchio", "legno_scuro"))
		self.col.box((dx0, 1.9, ze0), (dx1, top, ze1), "pietra")
		self.vis.box((dx0 - 0.06, 1.9, ze0 - 0.02), (dx1 + 0.06, 1.98, ze1 + 0.02), "trave")
		# porta: cardine sul lato del muro esterno, si apre verso la cantina (+Z): aperta verso
		# la stanza spazzava il corridoio stretto tra la scala e il muro di fondo e spingeva via
		# chi ci stava davanti
		hinge_x = dx0 if st.stair_side < 0 else dx1
		u = (1, 0, 0) if st.stair_side < 0 else (-1, 0, 0)
		cx = (ex0 + ex1) / 2
		self.cellar = {
			"door": {"hinge": (hinge_x + u[0] * 0.01, 0.0, ze0 + 0.02), "u": u, "open": (0, 0, 1), "width": 0.76, "height": 1.88, "mat": "legno_vecchio"},
			# botola nel pavimento, a metà: ci si arriva chinati
			"trapdoor": {"hinge": (cx - 0.35, 0.05, sz0 + 1.6), "u": (0, 0, -1), "axis": (1, 0, 0), "width": 0.7, "height": 0.7},
			"inside": (ex0, sz0, ex1, sz1),
		}

	# --- pianta a stanze (scheda 20) ---------------------------------------
	def roof_under(self, x: float) -> float:
		"""Quota del sotto del tetto sopra il punto x (il colmo corre lungo Z)."""
		return self.h_eave + (self.st.width / 2 - abs(x)) * self.tan

	def interni(self) -> None:
		"""Tramezzi e porte interne. Di sotto: la stanza davanti (con la scala) e quella
		dietro, divise dietro la cima della scala. Di sopra: il pianerottolo in cima alla
		scala, la camera davanti (sopra la stanza grande), il bagno e il retro dietro.
		I passaggi sono larghi PASSAGGIO; i vani in Style.porte_interne hanno la porta vera
		(annotata in self.doors con "interna", come quella d'ingresso)."""
		st = self.st
		W, D, t = st.width, st.depth, st.wall_t
		xi, zi = W / 2 - t, D / 2 - t
		hg, top = st.h_ground, self.h_ridge
		s = -st.stair_side  # verso la parte libera dalla scala
		sx0, sx1 = self.stair_x()
		sz0, sz1 = self.stair_range()
		xs = sx1 if st.stair_side < 0 else sx0  # bordo della scala verso la stanza
		wall_side = -s * xi  # il muro lungo cui corre la scala
		free = s * xi
		inner, upper = st.inner_mat, st.upper_inner_mat
		ceil = hg - FLOOR_T
		zl = sz0 - st.pianerottolo  # fronte del muro tra pianerottolo e stanze dietro
		xb = wall_side + s * st.bagno_w  # tramezzo tra bagno e retro

		def lo_hi(a: float, b: float) -> tuple[float, float]:
			return (a, b) if a <= b else (b, a)

		fx0, fx1 = lo_hi(xs, free)
		# di sotto: tramezzo dietro la scala, sulla parte libera; il passaggio vicino alla scala
		door_a = xs + s * 0.8
		self.tramezzo_x(fx0, fx1, sz0 - PT, sz0, 0.0, ceil, [door_a], inner, "dietro" in st.porte_interne, "dietro")
		self.vani["davanti"] = {"x0": -xi, "x1": xi, "z0": sz0, "z1": zi, "y0": 0.0, "y1": hg, "piano": 0}
		self.vani["dietro"] = {"x0": -xi, "x1": xi, "z0": -zi, "z1": sz0 - PT, "y0": 0.0, "y1": hg, "piano": 0}
		if st.scala_chiusa:
			wx0, wx1 = lo_hi(xs, xs + s * PT)
			# la porta è ai piedi della scala e si apre verso la stanza, così non ingombra i gradini
			self.tramezzo_z_porta(wx0, wx1, sz0, zi, zi - PASSAGGIO / 2 - 0.06, inner, "scala", int(s))
			a, b = lo_hi(xs + s * PT, free)
			self.vani["davanti"].update({"x0": a, "x1": b})
			a, b = lo_hi(wall_side, xs)
			self.vani["scala"] = {"x0": a, "x1": b, "z0": sz0, "z1": zi, "y0": 0.0, "y1": hg, "piano": 0}
		if st.cellar and self.cellar:
			ex0, ez0, ex1, ez1 = self.cellar["inside"]
			self.vani["cantina"] = {"x0": ex0, "x1": ex1, "z0": ez0, "z1": ez1, "y0": 0.0, "y1": hg - FLOOR_T, "piano": 0}
		# di sopra: la camera davanti, chiusa dal lato della scala e dal pianerottolo
		cx0, cx1 = lo_hi(xs, xs + s * PT)
		self.tramezzo_z(cx0, cx1, sz0, zi, hg, upper)
		door_c = xs + s * 0.85
		self.tramezzo_x(fx0, fx1, sz0, sz0 + PT, hg, top, [door_c], upper, "camera" in st.porte_interne, "camera", tetto=True, verso=1)
		# il muro tra il pianerottolo e le stanze dietro, da muro a muro
		door_b = xb - s * 0.65  # lontano dal muro: l'anta non spazza catino e gabinetto
		door_r = xb + s * 0.85
		doors = [door_b, door_r]
		leaves = ["bagno" in st.porte_interne, "retro" in st.porte_interne]
		self.tramezzo_x(-xi, xi, zl - PT, zl, hg, top, doors, upper, leaves, ["bagno", "retro"], tetto=True)
		bx0, bx1 = lo_hi(xb, xb + s * PT)
		self.tramezzo_z(bx0, bx1, -zi, zl - PT, hg, upper)
		self.vani["camera"] = {"x0": min(fx0, fx1) + (PT if s > 0 else 0.0), "x1": max(fx0, fx1) - (0.0 if s > 0 else PT), "z0": sz0 + PT, "z1": zi, "y0": hg, "y1": top, "piano": 1}
		self.vani["pianerottolo"] = {"x0": -xi, "x1": xi, "z0": zl, "z1": sz0, "y0": hg, "y1": top, "piano": 1}
		b0, b1 = lo_hi(wall_side, xb)
		r0, r1 = lo_hi(xb + s * PT, free)
		self.vani["bagno"] = {"x0": b0, "x1": b1, "z0": -zi, "z1": zl - PT, "y0": hg, "y1": top, "piano": 1}
		self.vani["retro"] = {"x0": r0, "x1": r1, "z0": -zi, "z1": zl - PT, "y0": hg, "y1": top, "piano": 1}

	def tramezzo_x(self, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, doors: list[float], mat: str, leaves, names, tetto: bool = False, verso: int = -1) -> None:
		"""Tramezzo lungo X (da x0 a x1, spesso da z0 a z1), con un passaggio largo
		PASSAGGIO centrato su ogni x di `doors`. `leaves` dice per ogni passaggio se ha
		la porta vera (bool o lista), `names` come si chiama la stanza oltre (str o lista).
		Con `tetto` la parte alta segue il sotto del tetto fino al colmo. `verso` è dove sta
		la stanza oltre (−1 = verso −Z): le porte si aprono da quella parte."""
		if not isinstance(leaves, list):
			leaves = [leaves] * len(doors)
		if not isinstance(names, list):
			names = [names] * len(doors)
		holes = sorted((d - PASSAGGIO / 2, d + PASSAGGIO / 2) for d in doors)
		cuts = [x0]
		for a, b in holes:
			cuts += [a, b]
		cuts.append(x1)

		def piece(a: float, b: float, ya: float) -> None:
			"""Un pezzo pieno da a a b, da quota ya in su: fino a y1, o al sotto del tetto."""
			if b - a <= 1e-3:
				return
			if not tetto:
				self.vis.box((a, ya, z0), (b, y1, z1), mat)
				self.col.box((a, ya, z0), (b, y1, z1), "pietra")
				return
			pts = [(a, ya, z0), (b, ya, z0), (b, self.roof_under(b) - 0.03, z0)]
			if a < 0.0 < b:
				pts.append((0.0, self.roof_under(0.0) - 0.03, z0))
			pts.append((a, self.roof_under(a) - 0.03, z0))
			self.vis.extrude(pts, (0, 0, z1 - z0), mat)
			self.col.extrude(pts, (0, 0, z1 - z0), "pietra")

		for i in range(0, len(cuts), 2):
			piece(cuts[i], cuts[i + 1], y0)
			if cuts[i + 1] - cuts[i] > 1e-3:
				self.tramezzi.append((cuts[i], z0, cuts[i + 1], z1, y0, y0 + DOOR_H))
		for a, b in holes:
			# architrave sopra il passaggio, con la trave a vista
			piece(a, b, y0 + DOOR_H)
			self.vis.box((a - 0.06, y0 + DOOR_H, z0 - 0.02), (b + 0.06, y0 + DOOR_H + 0.08, z1 + 0.02), "trave")
		for d, leaf, name in zip(doors, leaves, names):
			if not leaf:
				continue
			# la porta si apre verso la stanza oltre, con l'anta a filo del lato di là
			self.doors.append({
				"hinge": (d - PASSAGGIO / 2 + 0.03, y0, z0 + 0.03 if verso < 0 else z1 - 0.03),
				"u": (1.0, 0.0, 0.0), "n": (0.0, 0.0, float(-verso)),
				"width": PASSAGGIO - 0.06, "height": DOOR_H - 0.02, "mat": self.st.door_mat,
				"node": "porta_" + name, "interna": True,
			})

	def tramezzo_z(self, x0: float, x1: float, z0: float, z1: float, y0: float, mat: str) -> None:
		"""Tramezzo pieno lungo Z, alto fino al sotto del tetto (al piano alto) o al solaio."""
		y1 = min(self.roof_under(x0), self.roof_under(x1)) - 0.03 if y0 > 0.0 else self.st.h_ground - FLOOR_T
		self.vis.box((x0, y0, z0), (x1, y1, z1), mat)
		self.col.box((x0, y0, z0), (x1, y1, z1), "pietra")
		self.tramezzi.append((x0, z0, x1, z1, y0, y1))

	def tramezzo_z_porta(self, x0: float, x1: float, z0: float, z1: float, door: float, mat: str, name: str, verso: int = 1, y1: float | None = None) -> None:
		"""Tramezzo lungo Z al piano terra con un passaggio centrato su z = `door` e la sua
		porta. `verso` = da che parte sta la stanza oltre (+1 = verso +X): si apre di là."""
		if y1 is None:
			y1 = self.st.h_ground - FLOOR_T
		a, b = door - PASSAGGIO / 2, door + PASSAGGIO / 2
		for lo, hi, ya in ((z0, a, 0.0), (b, z1, 0.0), (a, b, DOOR_H)):
			if hi - lo > 1e-3:
				self.vis.box((x0, ya, lo), (x1, y1, hi), mat)
				self.col.box((x0, ya, lo), (x1, y1, hi), "pietra")
				if ya == 0.0:
					self.tramezzi.append((x0, lo, x1, hi, 0.0, DOOR_H))
		self.vis.box((x0 - 0.02, DOOR_H, a - 0.06), (x1 + 0.02, DOOR_H + 0.08, b + 0.06), "trave")
		self.doors.append({
			"hinge": (x1 - 0.03 if verso > 0 else x0 + 0.03, 0.0, a + 0.03),
			"u": (0.0, 0.0, 1.0), "n": (float(-verso), 0.0, 0.0),
			"width": PASSAGGIO - 0.06, "height": DOOR_H - 0.02, "mat": self.st.door_mat,
			"node": "porta_" + name, "interna": True,
		})

	def roof(self) -> None:
		st = self.st
		W, D = st.width, st.depth
		ov, rt = st.overhang, st.roof_t
		x_e = W / 2 + ov
		y_low = self.h_eave - ov * self.tan
		z0, z1 = -D / 2 - ov, D / 2 + ov
		color = by_normal(st.roof_mat, "piode_scura", "legno_scuro")
		segments = [(z0, z1)]
		if st.ruined:
			# tetto bucato: mancano alcune file di piode
			step = (z1 - z0) / 6
			segments = [(z0 + i * step, z0 + (i + 1) * step) for i in range(6) if i not in (2, 4)]
		for sign in (-1, 1):
			for a, b in segments:
				if st.ruined and sign > 0 and a > 0:
					continue
				prof = [(sign * x_e, y_low, a), (0.0, self.h_ridge, a), (0.0, self.h_ridge + rt, a), (sign * x_e, y_low + rt, a)]
				self.vis.extrude(prof, (0, 0, b - a), color)
			prof = [(sign * x_e, y_low, z0), (0.0, self.h_ridge, z0), (0.0, self.h_ridge + rt, z0), (sign * x_e, y_low + rt, z0)]
			self.col.extrude(prof, (0, 0, z1 - z0), "pietra")
		# colmo
		self.vis.box((-0.15, self.h_ridge + rt - 0.05, z0), (0.15, self.h_ridge + rt + 0.08, z1), "piode_scura")
		# travi (puntoni) sotto le piode, visibili da dentro e dai buchi
		for i in range(5):
			z = z0 + 0.3 + i * (z1 - z0 - 0.6) / 4
			for sign in (-1, 1):
				a = (sign * (W / 2 + ov * 0.9), y_low - 0.12 + ov * 0.1 * self.tan, z)
				b = (0.0, self.h_ridge - 0.02, z)
				mid = mul(add(a, b), 0.5)
				dirv = norm(sub(b, a))
				length = math.dist(a, b)
				self.vis.obox(mid, dirv, (0, 0, 1), length, 0.12, 0.12, "trave")

	def log_corner_ends(self) -> None:
		st = self.st
		W, D = st.width, st.depth
		y = st.h_ground + 0.15
		while y < self.h_eave - 0.1:
			for sx in (-1, 1):
				for sz in (-1, 1):
					self.vis.box((sx * W / 2 - 0.12, y, sz * D / 2 - 0.12), (sx * W / 2 + 0.12, y + 0.16, sz * D / 2 + 0.12), "legno_scuro")
			y += 0.32

	def quoin_stones(self) -> None:
		st = self.st
		W, D = st.width, st.depth
		y = 0.3
		i = 0
		while y < self.h_eave - 0.2:
			long = 0.45 if i % 2 == 0 else 0.28
			for sx in (-1, 1):
				for sz in (-1, 1):
					x0, x1 = sorted((sx * W / 2, sx * (W / 2 - long)))
					self.vis.box((x0, y, sz * D / 2 - 0.03), (x1, y + 0.3, sz * D / 2 + 0.03), "pietra_chiara")
			y += 0.34
			i += 1

	def balcony_front(self) -> None:
		st = self.st
		W, D = st.width, st.depth
		y = st.h_ground
		depth = 1.1
		bw = min(W - 0.4, 4.2)
		x0, x1 = -bw / 2, bw / 2
		z0, z1 = D / 2, D / 2 + depth
		mat = st.balcony_mat
		self.vis.box((x0, y - 0.12, z0), (x1, y, z1), by_normal(mat, "legno_scuro", "legno_scuro"))
		self.col.box((x0, y - 0.12, z0), (x1, y, z1), "pietra")
		# mensole
		for x in (x0 + 0.2, 0.0, x1 - 0.2):
			self.vis.box((x - 0.06, y - 0.35, z0), (x + 0.06, y - 0.12, z1 - 0.1), "trave")
		# ringhiera
		h = 1.0
		if mat == "ferro":
			self.vis.box((x0, y + h - 0.05, z1 - 0.05), (x1, y + h, z1), "ferro")
			for x in _frange(x0 + 0.05, x1, 0.14):
				self.vis.box((x - 0.012, y, z1 - 0.04), (x + 0.012, y + h, z1 - 0.01), "ferro")
			for z in _frange(z0 + 0.12, z1, 0.14):
				for x in (x0 + 0.02, x1 - 0.02):
					self.vis.box((x - 0.012, y, z - 0.012), (x + 0.012, y + h, z + 0.012), "ferro")
			for x in (x0, x1 - 0.05):
				self.vis.box((x, y + h - 0.05, z0), (x + 0.05, y + h, z1), "ferro")
		else:
			self.vis.box((x0, y + h - 0.08, z1 - 0.08), (x1, y + h, z1), "legno_scuro")
			for x in _frange(x0 + 0.05, x1, 0.2):
				self.vis.box((x - 0.04, y, z1 - 0.06), (x + 0.04, y + h - 0.08, z1 - 0.02), mat)
			for x in (x0, x1 - 0.08):
				self.vis.box((x, y + h - 0.08, z0), (x + 0.08, y + h, z1), "legno_scuro")
				for z in _frange(z0 + 0.15, z1, 0.2):
					self.vis.box((x + 0.02, y, z - 0.04), (x + 0.06, y + h - 0.08, z + 0.04), mat)
		self.col.box((x0, y, z1 - 0.06), (x1, y + h, z1), "pietra")
		self.col.box((x0, y, z0), (x0 + 0.06, y + h, z1), "pietra")
		self.col.box((x1 - 0.06, y, z0), (x1, y + h, z1), "pietra")

	def chimney(self) -> None:
		st = self.st
		W, D = st.width, st.depth
		cx, cz = W / 4, -D / 4
		top = self.h_ridge + 0.9
		x0, x1 = cx - 0.3, cx + 0.3
		z0, z1 = cz - 0.3, cz + 0.3
		y0 = self.h_eave + (W / 2 - (cx + 0.3)) * self.tan - 0.2
		self.vis.box((x0, y0, z0), (x1, top, z1), "pietra")
		self.col.box((x0, y0, z0), (x1, top, z1), "pietra")
		# cappello di piode
		self.vis.box((x0 - 0.12, top + 0.25, z0 - 0.12), (x1 + 0.12, top + 0.33, z1 + 0.12), "piode_scura")
		for px in (x0 + 0.05, x1 - 0.13):
			for pz in (z0 + 0.05, z1 - 0.13):
				self.vis.box((px, top, pz), (px + 0.08, top + 0.25, pz + 0.08), "pietra_scura")
		self.vis.box((x0 + 0.1, top - 0.01, z0 + 0.1), (x1 - 0.1, top + 0.01, z1 - 0.1), "nero")


def _gable_color(st: Style, sign: int):
	def pick(n) -> str:
		if n[2] * sign < -0.5:
			return st.upper_inner_mat
		return st.gable_mat

	return pick


def _perp(u, n):
	"""Asse "v" per un obox appoggiato su un muro con normale n e asse u."""
	return norm(cross(norm(n), norm(u)))


def _frange(a: float, b: float, step: float):
	x = a
	while x < b - 1e-6:
		yield x
		x += step


def _slots(length: float, count: int, avoid=None) -> list[float]:
	"""Posizioni delle finestre lungo un muro, lontane dagli angoli e da 'avoid'."""
	if count <= 0:
		return []
	margin = 1.0
	free = [(margin, length - margin)]
	if avoid:
		free = [(a, min(b, avoid[0])) for a, b in free] + [(max(a, avoid[1]), b) for a, b in free]
		free = [(a, b) for a, b in free if b - a > 0.8]
	total = sum(b - a for a, b in free)
	slots = []
	for i in range(count):
		pos = total * (i + 0.5) / count
		for a, b in free:
			if pos <= b - a:
				slots.append(a + pos)
				break
			pos -= b - a
	return slots


def _rect_minus(outer, hole):
	"""Rettangolo (x0,z0,x1,z1) meno un buco: restituisce fino a 4 rettangoli."""
	x0, z0, x1, z1 = outer
	hx0, hz0, hx1, hz1 = hole
	out = []
	if hz0 > z0:
		out.append(((x0, z0), (x1, hz0)))
	if hz1 < z1:
		out.append(((x0, hz1), (x1, z1)))
	if hx0 > x0:
		out.append(((x0, hz0), (hx0, hz1)))
	if hx1 < x1:
		out.append(((hx1, hz0), (x1, hz1)))
	return out
