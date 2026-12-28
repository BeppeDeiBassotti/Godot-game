"""Il "vestito" esterno delle case: tutto quello che si vede da fuori.

Il kit (`kit_casa.py`) fa la struttura: muri dritti, aperture, solai, scala, collisioni.
Qui si legge quella struttura (muri, aperture, `Style`) e ci si costruisce sopra la pelle:
pietre a secco una per una, intonaco mosso con i sassi che affiorano, tronchi e assi,
tetto di lose sovrapposte, cornici, scuri, balcone, camino, fiori. Non sposta muri né
aperture, quindi si adatta da solo a qualsiasi pianta.

Regole (docs/STILE.md): solo volumi chiusi, niente piani appoggiati; ogni pezzo è un
solido unico; le sporgenze dal muro restano sotto i 12 cm, dentro il margine del giocatore.

`Vestito(house, seme).costruisci()` restituisce una `Mesh`; `ombre()` calcola i colori dei
vertici (ombra negli angoli e sotto le gronde), che non costano niente mentre si gioca.
"""
from __future__ import annotations

import math
import random
from contextlib import contextmanager

from lowpoly import Mesh, add, mul, norm, sub, cross

UP = (0.0, 1.0, 0.0)

# Tavolozze: più toni dello stesso materiale, scelti a caso pezzo per pezzo
PIETRE = ["muro_a", "muro_a", "muro_b", "muro_b", "muro_c", "muro_d", "muro_e"]
CONCI = ["concio_a", "concio_b", "concio_c"]
LOSE = ["losa_a", "losa_a", "losa_a", "losa_a", "losa_b", "losa_b", "losa_c"]
LEGNI = {
	"legno": ["asse_miele_a", "asse_miele_b", "asse_miele_c"],
	"legno_chiaro": ["asse_miele_a", "asse_miele_c"],
	"legno_scuro": ["asse_scura_a", "asse_scura_b", "asse_scura_c"],
	"legno_vecchio": ["asse_grigia_a", "asse_grigia_b", "asse_grigia_c"],
}
INTONACI = {
	"intonaco_bianco": "calce_crema",
	"intonaco_rosa": "calce_rosa",
	"intonaco_ocra": "calce_ocra",
	"intonaco_sporco": "calce_grigia",
}
SCURI = {
	"verde_scuri": "scuro_verde",
	"rosso_scuri": "scuro_rosso",
	"azzurro": "scuro_azzurro",
	"legno": "asse_miele_b",
	"legno_vecchio": "asse_grigia_b",
}


FIORIERA_FONDO = -0.17  # il piano su cui poggiano i vasi, sotto il bordo della cassetta
FIORIERA_PROF = 0.22


def vasi_di_gerani(house) -> None:
	"""I vasi veri dentro le fioriere del vestito: oggetti da raccogliere, in punti["oggetti"]."""
	from arredo_interni import oggetto
	ogg = house.punti.setdefault("oggetti", [])
	for c, u, n, largo in Vestito(house, "").fioriere():
		k = max(2, round(largo / 0.3))
		for i in range(k):
			x, _y, z = add(c, add(mul(u, -largo / 2 + largo * (i + 0.5) / k), mul(n, FIORIERA_PROF / 2)))
			oggetto(ogg, "vaso_geranio", x, c[1] + FIORIERA_FONDO, z, 0.9 * i, None, True)


class Vestito:
	def __init__(self, house, seme: str) -> None:
		self.h = house
		self.st = house.st
		self.m = Mesh()
		self.rng = random.Random(seme)
		self.tinte: list[float] = []  # luminosità di ogni faccia, attorno a 1
		self._tinta = 1.0
		# i pezzi che cambiano con i lavori (Style.lavori): nome -> (modello, tinte, caso)
		self.pezzi: dict[str, tuple[Mesh, list[float], random.Random]] = {}

	@contextmanager
	def altrove(self, nome: str | None):
		"""Quello che si disegna qui dentro finisce nel pezzo `nome` e non nella pelle della casa
		(None = nella pelle, come sempre). Ha i suoi dadi: il resto della casa non cambia."""
		if nome is None:
			yield
			return
		self._segna()
		prima = (self.m, self.tinte, self.rng, self._tinta, self._tinta_prec)
		self.m, self.tinte, self.rng = self.pezzi.setdefault(nome, (Mesh(), [], random.Random(nome)))
		self._tinta = self._tinta_prec = 1.0
		yield
		self._segna()
		self._segna()
		self.m, self.tinte, self.rng, self._tinta, self._tinta_prec = prima

	# --- attrezzi ------------------------------------------------------------
	def _tono(self, ampiezza: float = 0.07) -> None:
		"""Una luminosità nuova per il prossimo pezzo: due sassi vicini non sono mai uguali."""
		self._tinta = 1.0 + self.rng.uniform(-ampiezza, ampiezza)
		self._segna()

	def _segna(self) -> None:
		while len(self.tinte) < len(self.m.faces):
			self.tinte.append(self._tinta_prec)
		self._tinta_prec = self._tinta

	_tinta_prec = 1.0

	def pezzo(self, punti, n, spessore: float, smusso: float, colore, da: float = 0.0) -> None:
		"""Solido pieno da un poligono convesso (punti nello spazio, su un piano di normale n):
		esce di `spessore` con lo spigolo davanti smussato. `da` lo stacca dal piano."""
		self._segna()
		k = len(punti)
		c = mul((sum(p[0] for p in punti), sum(p[1] for p in punti), sum(p[2] for p in punti)), 1.0 / k)
		# in senso antiorario visto da fuori
		area = (0.0, 0.0, 0.0)
		for i in range(k):
			area = add(area, cross(sub(punti[i], c), sub(punti[(i + 1) % k], c)))
		if area[0] * n[0] + area[1] * n[1] + area[2] * n[2] < 0:
			punti = list(reversed(punti))
		dietro = [add(p, mul(n, da)) for p in punti]
		fianco = [add(p, mul(n, da + spessore - smusso)) for p in punti]
		davanti = []
		for i in range(k):
			# spigolo rientrato: ogni vertice si sposta lungo la bisettrice dei due lati
			a = norm(sub(punti[i - 1], punti[i]))
			b = norm(sub(punti[(i + 1) % k], punti[i]))
			seno = max(0.35, math.sqrt(sum(x * x for x in cross(a, b))))
			davanti.append(add(add(punti[i], mul(add(a, b), smusso / seno)), mul(n, da + spessore)))
		m = self.m
		m.face(list(reversed(dietro)), colore)
		m.face(davanti, colore)
		for i in range(k):
			j = (i + 1) % k
			m.face([dietro[i], dietro[j], fianco[j], fianco[i]], colore)
			if smusso > 1e-4:
				m.face([fianco[i], fianco[j], davanti[j], davanti[i]], colore)

	def trave(self, a, b, lato, largo: float, alto: float, colore, smusso: float = 0.02) -> None:
		"""Trave da a a b: `lato` è la direzione della larghezza; spigoli lunghi smussati."""
		d = norm(sub(b, a))
		v = norm(cross(d, lato))
		u = norm(cross(v, d))
		w, h, s = largo / 2, alto / 2, smusso
		prof = [(-w + s, -h), (w - s, -h), (w, -h + s), (w, h - s), (w - s, h), (-w + s, h), (-w, h - s), (-w, -h + s)]
		self._segna()
		self.m.extrude([add(a, add(mul(u, x), mul(v, y))) for x, y in prof], sub(b, a), colore)

	def ciuffo(self, c, r: float, colore, schiaccia: float = 0.8) -> None:
		"""Una palla sfaccettata e irregolare (foglie, fiori, sassi sul tetto)."""
		self._segna()
		giro = self.rng.uniform(0, math.tau)
		anelli = [(0.0, -0.85), (0.8, -0.45), (1.0, 0.15), (0.62, 0.75), (0.0, 1.0)]
		lati = 6 if r > 0.09 else 5
		punti = []
		for raggio, y in anelli:
			anello = []
			for i in range(lati if raggio else 1):
				a = giro + math.tau * (i + 0.5 * (len(punti) % 2)) / lati
				q = r * raggio * self.rng.uniform(0.86, 1.12)
				anello.append((c[0] + math.cos(a) * q, c[1] + y * r * schiaccia, c[2] + math.sin(a) * q))
			punti.append(anello)
		for basso, alto in zip(punti, punti[1:]):
			for i in range(lati):
				j = (i + 1) % lati
				if len(basso) == 1:
					self.m.face([basso[0], alto[i], alto[j]], colore)
				elif len(alto) == 1:
					self.m.face([basso[j], basso[i], alto[0]], colore)
				else:
					self.m.face([basso[j], basso[i], alto[i]], colore)
					self.m.face([basso[j], alto[i], alto[j]], colore)

	# --- tutto ---------------------------------------------------------------
	def costruisci(self) -> Mesh:
		h, st = self.h, self.st
		for lato, muro in h.walls.items():
			t = st.wall_t
			# i muri di fianco partono dentro lo spessore di quelli davanti: qui si va fino allo spigolo
			s0, s1 = (0.0, muro.length) if lato in ("front", "back") else (-t, muro.length + t)
			ops = h.aperture.get(lato, [])
			if st.h_ground > 0.1:
				self._pelle(muro, s0, s1, 0.0, st.h_ground, ops, st.ground_mat)
			if h.h_eave > st.h_ground + 0.1:
				self._pelle(muro, s0, s1, st.h_ground, h.h_eave, ops, st.upper_mat)
				if st.upper_mat in LEGNI and st.ground_mat not in LEGNI and st.h_ground > 0.1:
					self._marcapiano(lato, muro, s0, s1)
			if lato in ("front", "back"):
				self._pelle(muro, s0, s1, h.h_eave, h.h_ridge, [], st.gable_mat, timpano=True)
			for o in ops:
				if o.kind in ("porta", "porta_balcone"):
					self._porta(muro, o, lato)
				else:
					self._finestra(muro, o, lato)
		for posto in self.fioriere():
			self._fioriera(*posto)
		self._spigoli()
		if st.ground_mat in INTONACI:
			self._zoccolo()
		self._tetto()
		for torre in h.torri:
			self._torre(*torre)
		if st.balcony:
			self._balcone()
		if st.chimney:
			self._camino()
		self._tinta = 1.0
		self._segna()
		self._segna()
		for casa, dove in h.annessi:
			altro = Vestito(casa, f"annesso{dove}")
			self.m.add_mesh(altro.costruisci(), dove)
			self.tinte += altro.tinte
		return self.m

	# --- pelle dei muri --------------------------------------------------------
	def _limiti(self, s0: float, s1: float, timpano: bool):
		if not timpano:
			return lambda y: (s0, s1)
		h = self.h
		return lambda y: (min(s0 + (y - h.h_eave) / h.tan, (s0 + s1) / 2), max(s1 - (y - h.h_eave) / h.tan, (s0 + s1) / 2))

	def _pelle(self, muro, s0, s1, y0, y1, ops, mat, timpano: bool = False) -> None:
		ops = [o for o in ops if o.y1 > y0 + 0.05 and o.y0 < y1 - 0.05]
		lim = self._limiti(s0, s1, timpano)
		if mat in INTONACI:
			self._intonaco(muro, lim, y0, y1, ops, INTONACI[mat], not timpano)
		elif mat in LEGNI:
			if timpano or not self.st.log_corners:
				self._assi(muro, s0, s1, y0, y1, ops, LEGNI[mat], timpano)
			else:
				self._tronchi(muro, s0, s1, y0, y1, ops, LEGNI[mat])
		else:
			self._pietre(muro, lim, y0, y1, ops, CONCI if mat == "pietra_chiara" else PIETRE)

	def _righe(self, y0: float, y1: float, ops, lo: float, hi: float) -> list[tuple[float, float]]:
		"""Corsi orizzontali di altezza irregolare che si fermano a filo delle aperture."""
		tagli = [y0]
		for y in sorted({o.y0 for o in ops} | {o.y1 for o in ops} | {y1}):
			if y0 + 0.12 < y <= y1 and y - tagli[-1] > 0.12:
				tagli.append(y)
		tagli[-1] = y1
		righe = []
		for a, b in zip(tagli, tagli[1:]):
			n = max(1, round((b - a) / self.rng.uniform(lo, hi)))
			pesi = [self.rng.uniform(0.8, 1.25) for _ in range(n)]
			y = a
			for p in pesi:
				yy = y + (b - a) * p / sum(pesi)
				righe.append((y, yy))
				y = yy
		return righe

	def _liberi(self, a: float, b: float, y0: float, y1: float, ops) -> list[tuple[float, float]]:
		"""I tratti di muro senza buchi tra a e b, alla quota di questa riga."""
		tratti = [(a, b)]
		for o in ops:
			if min(o.y1, y1) - max(o.y0, y0) < 0.04:
				continue
			nuovi = []
			for p, q in tratti:
				if o.s0 > p:
					nuovi.append((p, min(q, o.s0)))
				if o.s1 < q:
					nuovi.append((max(p, o.s1), q))
			tratti = [(p, q) for p, q in nuovi if q - p > 0.03]
		return tratti

	def _pietre(self, muro, lim, y0, y1, ops, colori) -> None:
		rng = self.rng
		for a, b in self._righe(y0, y1, ops, 0.24, 0.36):
			la, ra = lim(a)
			lb, rb = lim(b)
			for p, q in self._liberi(la, ra, a, b, ops):
				if q - p < 0.08:
					continue
				n = max(1, round((q - p) / rng.uniform(0.42, 0.62)))
				pesi = [rng.uniform(0.6, 1.5) for _ in range(n)]
				bordi = [p]
				for w in pesi:
					bordi.append(bordi[-1] + (q - p) * w / sum(pesi))
				inclina = [0.0] + [rng.uniform(-0.045, 0.045) for _ in range(n - 1)] + [0.0]
				g = 0.014  # metà della fuga tra due sassi
				for i in range(n):
					s_a, s_b = bordi[i] + g, bordi[i + 1] - g
					if s_b - s_a < 0.05:
						continue
					j = min(0.035, (b - a) * 0.12)
					forma = [
						(s_a - inclina[i], a + g + rng.uniform(0, j)), (s_b - inclina[i + 1], a + g + rng.uniform(0, j)),
						(s_b + inclina[i + 1], b - g - rng.uniform(0, j)), (s_a + inclina[i], b - g - rng.uniform(0, j)),
					]
					if s_b - s_a > 0.42 and rng.random() < 0.6:
						# un angolo mozzato: non sono mattoni
						x, y = forma[2]
						forma[2:3] = [(x, y - (b - a) * 0.3), (x - 0.11, y)]
					# nel timpano le pietre seguono la falda
					forma = [(min(max(s, lim(min(y, y1))[0] + 0.005), lim(min(y, y1))[1] - 0.005), y) for s, y in forma]
					if max(f[0] for f in forma) - min(f[0] for f in forma) < 0.06:
						continue
					self._tono(0.09)
					self.pezzo([muro.point(s, y) for s, y in forma], muro.n, rng.uniform(0.045, 0.085), 0.026, rng.choice(colori))

	def _intonaco(self, muro, lim, y0, y1, ops, colore: str, macchie: bool = True) -> None:
		"""Intonaco steso a mano: una pelle continua appena mossa, che prende la luce a facce."""
		self._tinta = 1.0
		self._segna()
		rng = self.rng
		ys = [y0]
		for y in sorted({o.y0 for o in ops} | {o.y1 for o in ops} | {y1}):
			if y > ys[-1] + 0.05 and y <= y1:
				a = ys[-1]
				n = max(1, math.ceil((y - a) / 0.75))
				ys += [a + (y - a) * (i + 1) / n for i in range(n)]
		s0, s1 = lim(y0)
		col = {s0, s1}
		for o in ops:
			col.update((max(s0, o.s0), min(s1, o.s1)))
		bordi = sorted(col)
		ss = [bordi[0]]
		for s in bordi[1:]:
			a = ss[-1]
			n = max(1, math.ceil((s - a) / 0.8))
			ss += [a + (s - a) * (i + 1) / n for i in range(n)]
		largo = s1 - s0
		griglia = []
		for y in ys:
			lo, hi = lim(y)
			fila = []
			for s in ss:
				q = lo + (s - s0) / largo * (hi - lo)
				fila.append(muro.point(q, y, rng.uniform(0.012, 0.04)))
			griglia.append(fila)
		for r in range(len(ys) - 1):
			for c in range(len(ss) - 1):
				cs, cy = (ss[c] + ss[c + 1]) / 2, (ys[r] + ys[r + 1]) / 2
				if any(o.s0 < cs < o.s1 and o.y0 < cy < o.y1 for o in ops):
					continue
				a, b, d, e = griglia[r][c], griglia[r][c + 1], griglia[r + 1][c + 1], griglia[r + 1][c]
				for tri in ([a, b, d], [a, d, e]) if (r + c) % 2 else ([a, b, e], [b, d, e]):
					self.m.face(tri, colore)
		# qualche macchia dove l'intonaco è caduto e si vede il muro: tre o quattro corsi
		# di pietre vicine, più larga in mezzo
		area = largo * (y1 - y0)
		davanti = muro.n[2] > 0.5  # lì in mezzo ci sono insegne, meridiana e rosone
		for _ in range(max(1, round(area / 13.0)) if macchie else 0):
			for _prova in range(12):
				cy = rng.uniform(y0 + 0.75, y1 - 0.45)
				lo, hi = lim(cy)
				if hi - lo < 2.4:
					continue
				cs = rng.uniform(lo + 1.1, hi - 1.1)
				if davanti and abs(cs - (lo + hi) / 2) < 2.0:
					continue
				if any(o.s0 - 1.25 < cs < o.s1 + 1.25 and o.y0 - 0.8 < cy < o.y1 + 0.75 for o in ops):
					continue
				righe = rng.randint(3, 4)
				for k in range(righe):
					alto = rng.uniform(0.15, 0.2)
					y = cy + (k - righe / 2) * 0.19
					mezza = (0.52 if 0 < k < righe - 1 else 0.3) * rng.uniform(0.8, 1.15)
					x = cs - mezza + rng.uniform(-0.1, 0.1)
					fine = x + 2 * mezza
					while x < fine - 0.1:
						e = min(fine, x + rng.uniform(0.24, 0.42))
						forma = [(x + 0.01, y + 0.02), (x + 0.04, y), (e - 0.03, y), (e - 0.01, y + 0.03), (e - 0.02, y + alto - 0.02), (e - 0.06, y + alto), (x + 0.03, y + alto)]
						self._tono(0.08)
						self.pezzo([muro.point(q, z) for q, z in forma], muro.n, rng.uniform(0.052, 0.07), 0.018, rng.choice(PIETRE))
						x = e
				break

	def _tronchi(self, muro, s0, s1, y0, y1, ops, colori) -> None:
		"""Parete a tronchi squadrati (blockbau): uno sopra l'altro, tondi verso fuori."""
		n = max(1, round((y1 - y0) / 0.27))
		passo = (y1 - y0) / n
		for i in range(n):
			a, b = y0 + i * passo, y0 + (i + 1) * passo
			c = colori[(i * 2 + self.rng.randint(0, 1)) % len(colori)]
			for p, q in self._liberi(s0, s1, a + 0.05, b - 0.05, ops):
				self._tono(0.08)
				self._segna()
				prof = [(-0.02, a), (0.03, a + 0.008), (0.085, a + passo * 0.28), (0.09, b - passo * 0.3), (0.035, b - 0.008), (-0.02, b)]
				self.m.extrude([muro.point(p, y, d) for d, y in prof], mul(muro.u, q - p), c)

	def _assi(self, muro, s0, s1, y0, y1, ops, colori, timpano: bool) -> None:
		"""Assi verticali di larghezza diversa; nel timpano scendono a punta sui tronchi."""
		rng = self.rng
		meta = (s0 + s1) / 2
		bordi = [s0]
		fine = {round(meta, 4), round(s1, 4)}
		for o in ops:
			fine.update((round(max(s0, o.s0), 4), round(min(s1, o.s1), 4)))
		for f in sorted(fine):
			a = bordi[-1]
			if f - a < 0.02:
				continue
			n = max(1, round((f - a) / 0.24))
			pesi = [rng.uniform(0.75, 1.3) for _ in range(n)]
			for p in pesi:
				bordi.append(bordi[-1] + (f - a) * p / sum(pesi))
		h = self.h
		for p, q in zip(bordi, bordi[1:]):
			g = 0.006
			p, q = p + g, q - g
			tratti = [(y0, y1)]
			for o in ops:
				if o.s0 < (p + q) / 2 < o.s1:
					tratti = [(a, b) for a, b in ((y0, o.y0), (o.y1, y1)) if b - a > 0.05]
			for a, b in tratti:
				self._tono(0.1)
				if timpano:
					ya, yb = h.h_eave + (min(p - s0, s1 - p)) * h.tan, h.h_eave + (min(q - s0, s1 - q)) * h.tan
					sotto = a - 0.16
					forma = [(p, sotto + 0.06), ((p + q) / 2 - 0.03, sotto), ((p + q) / 2 + 0.03, sotto), (q, sotto + 0.06), (q, yb), (p, ya)]
					da, sp = 0.055, rng.uniform(0.055, 0.075)
				else:
					forma = [(p, a), (q, a), (q, b), (p, b)]
					da, sp = 0.0, rng.uniform(0.045, 0.065)
				self.pezzo([muro.point(s, y) for s, y in forma], muro.n, sp, 0.012, rng.choice(colori), da)

	def _marcapiano(self, lato, muro, s0, s1) -> None:
		"""La trave grossa su cui poggia il piano di legno."""
		y = self.st.h_ground + 0.02
		if self.st.balcony and lato == "front":
			return
		self._tono(0.05)
		self.trave(muro.point(s0 - 0.13, y, 0.03), muro.point(s1 + 0.13, y, 0.03), muro.n, 0.2, 0.24, "asse_scura_a", 0.03)

	# --- spigoli e zoccolo -------------------------------------------------------
	def _spigoli(self) -> None:
		h, st, rng = self.h, self.st, self.rng
		W, D = st.width, st.depth
		legno_sopra = st.upper_mat in LEGNI
		cima = st.h_ground if legno_sopra else h.h_eave - 0.12
		cantone = ["muro_a", "muro_c", "concio_b"] if st.ground_mat == "pietra" else CONCI
		for sx in (-1, 1):
			for sz in (-1, 1):
				y, i = 0.0, (0 if sx * sz > 0 else 1)
				while y < cima - 0.1:
					a = min(rng.uniform(0.27, 0.36), cima - y)
					if cima - y - a < 0.14:
						a = cima - y
					lx, lz = (0.58, 0.3) if i % 2 else (0.3, 0.58)
					lx, lz = lx * rng.uniform(0.88, 1.12), lz * rng.uniform(0.88, 1.12)
					f = 0.075
					self._tono(0.07)
					self._concio(sx * (W / 2 + f), sz * (D / 2 + f), -sx * (lx + f), -sz * (lz + f), y + 0.008, y + a - 0.008, rng.choice(cantone))
					y += a
					i += 1
				if legno_sopra and st.log_corners:
					self._teste_tronchi(sx, sz)

	def _concio(self, x, z, dx, dz, y0, y1, colore) -> None:
		"""Pietra d'angolo: un blocco unico che gira lo spigolo della casa, smussato in fuori."""
		self._segna()
		s = 0.045
		ux, uz = math.copysign(s, dx), math.copysign(s, dz)
		pianta = [(x + ux, z), (x + dx, z), (x + dx, z + dz), (x, z + dz), (x, z + uz)]
		c = (x + dx / 2, z + dz / 2)
		k = 0.028
		anelli = []
		for y, r in ((y0, k), (y0 + k, 0.0), (y1 - k, 0.0), (y1, k)):
			anelli.append([(px + math.copysign(r, c[0] - px), y, pz + math.copysign(r, c[1] - pz)) for px, pz in pianta])
		orario = dx * dz > 0
		n = len(pianta)
		def faccia(pts):
			self.m.face(pts if orario else list(reversed(pts)), colore)
		faccia(anelli[0])
		faccia(list(reversed(anelli[-1])))
		for a, b in zip(anelli, anelli[1:]):
			for i in range(n):
				j = (i + 1) % n
				faccia([a[j], a[i], b[i], b[j]])

	def _teste_tronchi(self, sx: int, sz: int) -> None:
		"""Le teste dei tronchi che s'incrociano agli angoli, alternate sui due lati."""
		h, st = self.h, self.st
		W, D, t = st.width, st.depth, st.wall_t
		colori = LEGNI[st.upper_mat]
		n = max(1, round((h.h_eave - st.h_ground) / 0.27))
		passo = (h.h_eave - st.h_ground) / n
		r = passo * 0.47
		for i in range(n):
			y = st.h_ground + (i + 0.5) * passo
			lungo = 0.3 + self.rng.uniform(-0.03, 0.03)
			self._tono(0.1)
			if i % 2:
				c, d, u = (sx * (W / 2 - 0.05), y, sz * (D / 2 - r + 0.06)), (sx * lungo, 0, 0), (0, 0, 1)
			else:
				c, d, u = (sx * (W / 2 - r + 0.06), y, sz * (D / 2 - 0.05)), (0, 0, sz * lungo), (1, 0, 0)
			poly = [add(c, add(mul(u, math.cos(a) * r), (0, math.sin(a) * r, 0))) for a in (math.tau * (k + 0.5) / 8 for k in range(8))]
			dn = norm(d)
			self.pezzo(poly, dn, lungo + 0.05, 0.025, lambda nn, c1=colori[i % len(colori)], q=dn: "asse_testa" if nn[0] * q[0] + nn[2] * q[2] > 0.9 else c1)

	def _zoccolo(self) -> None:
		"""Le case intonacate poggiano su una fila di pietre grosse."""
		h, st, rng = self.h, self.st, self.rng
		for lato, muro in h.walls.items():
			t = st.wall_t
			s0, s1 = (0.35, muro.length - 0.35) if lato in ("front", "back") else (0.0, muro.length)
			ops = [o for o in h.aperture.get(lato, []) if o.y0 < 0.3]
			for p, q in self._liberi(s0, s1, 0.0, 0.4, ops):
				if ops:
					# spazio per gli stipiti della porta
					p = p + 0.2 if any(abs(p - o.s1) < 0.01 for o in ops) else p
					q = q - 0.2 if any(abs(q - o.s0) < 0.01 for o in ops) else q
				if q - p < 0.1:
					continue
				n = max(1, round((q - p) / 0.62))
				pesi = [rng.uniform(0.7, 1.35) for _ in range(n)]
				x = p
				for w in pesi:
					e = x + (q - p) * w / sum(pesi)
					alto = rng.uniform(0.34, 0.5)
					forma = [(x + 0.01, -0.05), (e - 0.01, -0.05), (e - 0.012, alto * 0.78), (e - 0.09, alto), (x + 0.08, alto * rng.uniform(0.92, 1.0)), (x + 0.012, alto * 0.7)]
					self._tono(0.09)
					self.pezzo([muro.point(s, y) for s, y in forma], muro.n, rng.uniform(0.085, 0.115), 0.035, rng.choice(PIETRE))
					x = e

	# --- finestre e porte --------------------------------------------------------
	def _su_legno(self, o) -> bool:
		mat = self.st.ground_mat if o.y0 < self.st.h_ground - 0.05 else self.st.upper_mat
		return mat in LEGNI

	def _finestra(self, muro, o, lato: str) -> None:
		st, rng = self.st, self.rng
		w, a = o.s1 - o.s0, o.y1 - o.y0
		cs = (o.s0 + o.s1) / 2
		legno = self._su_legno(o)
		P = muro.point
		self._tono(0.04)
		if legno:
			c = "calce_crema" if st.shutter_mat else "asse_miele_c"
			f, sp = self._sporgenza(o)
			for s0, s1 in ((o.s0 - f, o.s0), (o.s1, o.s1 + f)):
				self.pezzo([P(s0, o.y0), P(s1, o.y0), P(s1, o.y1), P(s0, o.y1)], muro.n, sp, 0.015, c)
			self.pezzo([P(o.s0 - f - 0.05, o.y1), P(o.s1 + f + 0.05, o.y1), P(o.s1 + f + 0.02, o.y1 + 0.13), P(cs, o.y1 + 0.18), P(o.s0 - f - 0.02, o.y1 + 0.13)], muro.n, sp + 0.02, 0.015, c)
			self.pezzo([P(o.s0 - f - 0.05, o.y0 - 0.09), P(o.s1 + f + 0.05, o.y0 - 0.09), P(o.s1 + f + 0.05, o.y0), P(o.s0 - f - 0.05, o.y0)], muro.n, sp + 0.05, 0.02, c)
		else:
			f, sp = self._sporgenza(o)
			for s0, s1 in ((o.s0 - f, o.s0), (o.s1, o.s1 + f)):
				self._tono(0.05)
				k = rng.uniform(-0.012, 0.012)
				fuori0, fuori1 = (s0 + k, s1) if s0 < o.s0 else (s0, s1 + k)
				self.pezzo([P(fuori0, o.y0), P(fuori1, o.y0), P(fuori1, o.y1), P(fuori0, o.y1)], muro.n, sp, 0.022, rng.choice(CONCI))
			# architrave: una trave di legno nelle case di pietra, un concio in quelle intonacate
			self._tono(0.05)
			c = "asse_scura_b" if st.ground_mat == "pietra" else rng.choice(CONCI)
			self.pezzo([P(o.s0 - f - 0.09, o.y1), P(o.s1 + f + 0.09, o.y1), P(o.s1 + f + 0.07, o.y1 + 0.17), P(cs, o.y1 + 0.205), P(o.s0 - f - 0.07, o.y1 + 0.17)], muro.n, sp + 0.02, 0.025, c)
			self._tono(0.05)
			self.pezzo([P(o.s0 - f - 0.08, o.y0 - 0.12), P(o.s1 + f + 0.08, o.y0 - 0.12), P(o.s1 + f + 0.08, o.y0), P(o.s0 - f - 0.08, o.y0)], muro.n, sp + 0.055, 0.025, rng.choice(CONCI))
		if st.ruined:
			with self.altrove("finestre_vetri_prima" if st.lavori else None):
				self._assi_inchiodate(muro, o)
			if st.shutter_mat:
				with self.altrove("finestre_scuri_prima" if st.lavori else None):
					self._scuro_storto(muro, o)
				if st.lavori:
					with self.altrove("finestre_scuri_dopo"):
						self._scuri(muro, o, f, sp)
			return
		if o.kind == "sbarre_cella":
			return
		if st.shutter_mat:
			self._scuri(muro, o, f, sp)
	def _scuri(self, muro, o, f: float, sp: float) -> None:
		"""Due ante di assi, aperte contro il muro ma non del tutto: stanno sul cardine."""
		rng = self.rng
		w, a = o.s1 - o.s0, o.y1 - o.y0
		c = SCURI.get(self.st.shutter_mat, self.st.shutter_mat)
		largo = w / 2 + 0.02
		vicine = [v for v in self.h.aperture[self.h._side_of(muro)] if v is not o and v.y0 < o.y1 and v.y1 > o.y0]
		for verso in (-1, 1):
			spazio = min([(o.s0 - v.s1 if verso < 0 else v.s0 - o.s1) for v in vicine if (v.s0 > o.s0) == (verso > 0)] or [9.0])
			if spazio < 2 * (f + largo) - 0.06 and (verso < 0 or spazio < f * 2 + largo):
				continue  # le due ante di mezzo si accavallerebbero: ne resta una sola
			ang = rng.uniform(0.1, 0.3)
			perno = muro.point(o.s0 - f + 0.02 if verso < 0 else o.s1 + f - 0.02, o.y0, sp + 0.005)
			d = add(mul(muro.u, verso * math.cos(ang)), mul(muro.n, math.sin(ang)))
			n = norm(add(mul(muro.n, math.cos(ang)), mul(muro.u, -verso * math.sin(ang))))
			q = lambda x, y: add(perno, add(mul(d, x), (0, y, 0)))
			self._tono(0.05)
			# l'anta è un solido unico, con la testa ad arco ribassato
			self.pezzo([q(0, 0), q(largo, 0), q(largo, a - 0.05), q(largo * 0.55, a), q(0, a)], n, 0.045, 0.01, c)
			# le due traverse e la saetta, che è un pezzo solo in diagonale
			self._tinta *= 0.8
			for y in (0.14, a - 0.26):
				self.pezzo([q(0.03, y), q(largo - 0.03, y), q(largo - 0.03, y + 0.1), q(0.03, y + 0.1)], n, 0.03, 0.01, c, 0.045)
			self.pezzo([q(0.04, 0.24), q(0.14, 0.24), q(largo - 0.04, a - 0.26), q(largo - 0.14, a - 0.26)], n, 0.024, 0.008, c, 0.045)

	def _assi_inchiodate(self, muro, o) -> None:
		w, a = o.s1 - o.s0, o.y1 - o.y0
		for y, storta in ((0.12, 0.07), (0.42, -0.09), (0.7, 0.05)):
			P = muro.point
			y0 = o.y0 + y * a
			self._tono(0.12)
			self.pezzo([P(o.s0 - 0.12, y0 - storta), P(o.s1 + 0.12, y0 + storta), P(o.s1 + 0.12, y0 + storta + 0.16), P(o.s0 - 0.12, y0 - storta + 0.16)], muro.n, 0.04, 0.01, self.rng.choice(LEGNI["legno_vecchio"]), 0.1)

	def _scuro_storto(self, muro, o) -> None:
		"""L'unico scuro rimasto, che pende da un cardine solo."""
		w, a = o.s1 - o.s0, o.y1 - o.y0
		c = SCURI.get(self.st.shutter_mat, self.st.shutter_mat)
		P = muro.point
		x, y, k = o.s1 + 0.16, o.y0 - 0.12, 0.09
		self.pezzo([P(x + k, y), P(x + k + w / 2, y + 0.05), P(x + w / 2, y + a + 0.05), P(x, y + a)], muro.n, 0.045, 0.01, c, 0.1)

	def _sporgenza(self, o) -> tuple[float, float]:
		"""Larghezza e sporgenza della cornice di una finestra."""
		return (0.1, 0.125) if self._su_legno(o) else (0.13, 0.1)

	def fioriere(self) -> list[tuple]:
		"""Dove stanno le cassette dei gerani: (centro in alto contro il muro, u, n, larghezza)."""
		h, st = self.h, self.st
		out = []
		if st.ruined:
			return out
		if st.shutter_mat not in ("legno", "legno_vecchio"):
			muro = h.walls["front"]
			for o in h.aperture.get("front", []):
				if o.kind == "finestra" and not (st.balcony and o.y0 > st.h_ground):
					out.append((muro.point((o.s0 + o.s1) / 2, o.y0 - 0.13, self._sporgenza(o)[1] + 0.04), muro.u, muro.n, o.s1 - o.s0 + 0.1))
		if st.balcony and st.balcony_mat != "legno_vecchio":
			bw = min(st.width - 0.4, 4.2)
			for cx in (-bw / 4, bw / 4):
				out.append(((cx, st.h_ground + 0.92, st.depth / 2 + 1.11), (1, 0, 0), (0, 0, 1), bw * 0.4))
		return out

	def _fioriera(self, c, u, n, largo: float) -> None:
		"""Cassetta di assi su due mensoline. È vuota: i vasi sono oggetti veri (vasi_di_gerani)."""
		v = lambda x, y, z: add(c, add(mul(u, x), add((0, y, 0), mul(n, z))))
		m = largo / 2
		self._tono(0.05)
		dentro = mul(n, -1.0)
		# fondo, sponda davanti, due fianchi
		self.pezzo([v(-m, FIORIERA_FONDO - 0.03, 0), v(m, FIORIERA_FONDO - 0.03, 0), v(m, FIORIERA_FONDO - 0.03, FIORIERA_PROF), v(-m, FIORIERA_FONDO - 0.03, FIORIERA_PROF)], UP, 0.03, 0.005, "asse_miele_b")
		self._tono(0.05)
		self.pezzo([v(-m - 0.03, FIORIERA_FONDO - 0.03, FIORIERA_PROF + 0.025), v(m + 0.03, FIORIERA_FONDO - 0.03, FIORIERA_PROF + 0.025), v(m + 0.03, FIORIERA_FONDO + 0.1, FIORIERA_PROF + 0.025), v(-m - 0.03, FIORIERA_FONDO + 0.1, FIORIERA_PROF + 0.025)], dentro, 0.025, 0.006, "asse_miele_b")
		for x in (-m - 0.025, m):
			self._segna()
			self.m.extrude([v(x, FIORIERA_FONDO - 0.03, 0), v(x, FIORIERA_FONDO - 0.03, FIORIERA_PROF), v(x, FIORIERA_FONDO + 0.095, FIORIERA_PROF), v(x, FIORIERA_FONDO + 0.095, 0)], mul(u, 0.025), "asse_miele_b")
		for x in (-m * 0.6, m * 0.6):
			self._segna()
			self.m.extrude([v(x - 0.03, FIORIERA_FONDO - 0.03, -0.08), v(x - 0.03, FIORIERA_FONDO - 0.03, 0.17), v(x - 0.03, FIORIERA_FONDO - 0.2, -0.08)], mul(u, 0.06), "asse_scura_b")

	def _porta(self, muro, o, lato: str) -> None:
		st, rng = self.st, self.rng
		cs, w = (o.s0 + o.s1) / 2, o.s1 - o.s0
		P = muro.point
		if o.kind == "porta_balcone" or self._su_legno(o):
			f = 0.12
			c = "asse_miele_c" if self._su_legno(o) else rng.choice(CONCI)
			for s0, s1 in ((o.s0 - f, o.s0), (o.s1, o.s1 + f)):
				self._tono(0.05)
				self.pezzo([P(s0, o.y0), P(s1, o.y0), P(s1, o.y1), P(s0, o.y1)], muro.n, 0.12, 0.02, c)
			self._tono(0.05)
			self.pezzo([P(o.s0 - f - 0.06, o.y1), P(o.s1 + f + 0.06, o.y1), P(o.s1 + f + 0.04, o.y1 + 0.14), P(o.s0 - f - 0.04, o.y1 + 0.14)], muro.n, 0.14, 0.02, c)
			return
		# stipiti di conci alternati, uno largo e uno stretto
		for verso, bordo in ((-1, o.s0), (1, o.s1)):
			n = max(3, round((o.y1 - o.y0) / 0.4))
			y = o.y0
			pesi = [rng.uniform(0.85, 1.2) for _ in range(n)]
			for i, p in enumerate(pesi):
				a = (o.y1 - o.y0) * p / sum(pesi)
				f = (0.3 if i % 2 == 0 else 0.19) + rng.uniform(-0.02, 0.02)
				self._tono(0.06)
				self.pezzo([P(bordo, y + 0.007), P(bordo + verso * f, y + 0.007), P(bordo + verso * f, y + a - 0.007), P(bordo, y + a - 0.007)], muro.n, rng.uniform(0.105, 0.125), 0.028, rng.choice(CONCI))
				y += a
		# architrave: arco ribassato di tre conci, o una trave squadrata nelle case di pietra
		if st.ground_mat == "pietra":
			self._tono(0.05)
			self.pezzo([P(o.s0 - 0.36, o.y1), P(o.s1 + 0.36, o.y1), P(o.s1 + 0.33, o.y1 + 0.24), P(cs, o.y1 + 0.28), P(o.s0 - 0.33, o.y1 + 0.24)], muro.n, 0.15, 0.03, "asse_scura_b")
		else:
			q = w / 2
			for a, b, fa, fb, ya, yb in ((-q - 0.3, -0.19, -q - 0.27, -0.24, 0.22, 0.31), (0.19, q + 0.3, 0.24, q + 0.27, 0.31, 0.22), (-0.18, 0.18, -0.23, 0.23, 0.38, 0.38)):
				self._tono(0.06)
				self.pezzo([P(cs + a, o.y1), P(cs + b, o.y1), P(cs + fb, o.y1 + yb), P(cs + fa, o.y1 + ya)], muro.n, 0.155 if abs(a) < 0.185 else 0.125, 0.028, rng.choice(CONCI))
		# due lastre di pietra davanti alla soglia, a filo del terreno
		if o.y0 < 0.1:
			for dz, largo in ((0.4, w * 0.72), (0.98, w * 0.5)):
				self._tono(0.06)
				k = rng.uniform(-0.12, 0.12)
				c = add(P(cs + k, 0.0, dz), (0, 0, 0))
				forma = [add(c, add(mul(muro.u, math.cos(a) * largo * rng.uniform(0.9, 1.1)), mul(muro.n, math.sin(a) * 0.3 * rng.uniform(0.85, 1.05)))) for a in (math.tau * i / 7 for i in range(7))]
				self.pezzo(forma, UP, 0.1, 0.02, rng.choice(["muro_a", "muro_b"]), -0.055)

	# --- tetto -------------------------------------------------------------------
	def _tetto(self) -> None:
		h, st, rng = self.h, self.st, self.rng
		W, D, ov = st.width, st.depth, st.overhang
		z0, z1 = -D / 2 - ov, D / 2 + ov
		pend = math.radians(st.pitch_deg)
		lungo = (W / 2 + ov) / math.cos(pend)
		base = 0.12  # sopra il tavolato del kit (roof_t del vestito)
		larghezza = z1 - z0
		def falda(sx: int, d: float, z: float, su: float):
			"""Punto della falda: d metri dalla gronda verso il colmo, alzato di `su`."""
			x = (W / 2 + ov) - d * math.cos(pend)
			y = h.h_eave - ov * h.tan + d * math.sin(pend)
			# il colmo cede appena in mezzo e le punte si alzano: i tetti di lose pesano
			k = (2 * z / larghezza) ** 2
			insella = (0.09 * k - 0.055) * (0.35 + 0.65 * d / lungo)
			su = su + insella
			return (sx * (x + su * math.sin(pend)), y + su * math.cos(pend), z)
		esp = 0.43
		righe = math.ceil((lungo + 0.02) / esp)
		esp = (lungo + 0.02) / righe
		buchi = []
		fase = {-1: rng.uniform(0, 6), 1: rng.uniform(0, 6)}
		if st.ruined:
			buchi = [(1, 2.0, -1.3, 1.0), (-1, 2.7, 1.6, 0.75)]
		for sx in (-1, 1):
			for r in range(righe):
				z = z0 - 0.07
				d0 = r * esp - 0.07
				while z < z1 + 0.05:
					w = rng.uniform(0.38, 0.8)
					if z1 + 0.07 - (z + w) < 0.3:
						w = z1 + 0.07 - z
					a, b = z + 0.008, z + w - 0.008
					z += w
					if any(sx == bx and math.hypot(d0 + 0.25 - bd, (a + b) / 2 - bz) < br for bx, bd, bz, br in buchi):
						if st.lavori:
							with self.altrove("tetto_piode_dopo"):
								self._losa(falda, sx, r, d0, a, b, w, base, esp, lungo, "losa_a")
						continue
					self._losa(falda, sx, r, d0, a, b, w, base, esp, lungo, None, fase[sx])
		# colmo: lose a capanna a cavallo delle due falde, un pezzo per volta
		z = z0 - 0.09
		while z < z1 + 0.05:
			w = rng.uniform(0.55, 0.8)
			if z1 + 0.09 - (z + w) < 0.35:
				w = z1 + 0.09 - z
			self._tono(0.05)
			self._segna()
			c = rng.choice(LOSE)
			su, sp, largo = base + 0.1 + rng.uniform(0, 0.02), 0.07, rng.uniform(0.27, 0.34)
			prof = lambda zz: [falda(-1, lungo - largo, zz, su), falda(1, lungo - largo, zz, su), falda(1, lungo - largo, zz, su + sp), add(falda(1, lungo, zz, su + sp), (-falda(1, lungo, zz, su + sp)[0], 0.02, 0)), falda(-1, lungo - largo, zz, su + sp)]
			a, b = prof(z + 0.006), prof(z + w - 0.006)
			self.m.face(a[::-1], c)
			self.m.face(b, c)
			for i in range(5):
				j = (i + 1) % 5
				self.m.face([a[i], a[j], b[j], b[i]], c)
			z += w
		# qualche sasso posato sulle lose contro il vento
		if not st.ruined and st.ground_mat not in INTONACI:
			for _ in range(5):
				sx, d, zz = rng.choice((-1, 1)), rng.choice((1, 1, 2)) * esp + 0.12, rng.uniform(z0 + 0.4, z1 - 0.4)
				self._tono(0.1)
				self.ciuffo(falda(sx, d, zz, base + 0.2), rng.uniform(0.12, 0.17), rng.choice(PIETRE), 0.7)
		self._gronde(falda, lungo, z0, z1, pend)

	def _losa(self, falda, sx: int, r: int, d0: float, a: float, b: float, w: float, base: float, esp: float, lungo: float, nuova: str | None, fase: float = 0.0) -> None:
		"""Una losa della fila `r`, da a a b lungo il tetto. `nuova` = il colore di una losa
		appena rimessa, senza muschio."""
		st, rng = self.st, self.rng
		j = rng.uniform(-0.045, 0.03)
		sp = rng.uniform(0.045, 0.075)
		testa = min(d0 + esp + 0.16, lungo + 0.04)
		# la losa si appoggia su quella sotto: alta in gronda, bassa in testa
		l0, l1 = base + 0.075 + rng.uniform(0, 0.018), base + 0.012
		taglio = rng.uniform(0.03, 0.09)
		giu = [(d0 + j + taglio, a), (d0 + j + rng.uniform(-0.01, 0.012), a + taglio * 1.3), (d0 + j + rng.uniform(-0.01, 0.012), b - taglio * 1.3), (d0 + j + taglio * rng.uniform(0.6, 1.2), b)]
		su = [(testa, b), (testa, a)]
		if w < 0.45:
			giu = [(d0 + j + 0.02, a), (d0 + j, b)]
		sotto = [falda(sx, d, zz, l0 if i < len(giu) else l1) for i, (d, zz) in enumerate(giu + su)]
		sopra = [falda(sx, d, zz, (l0 if i < len(giu) else l1) + sp) for i, (d, zz) in enumerate(giu + su)]
		c = nuova or rng.choice(LOSE)
		# il muschio cresce a chiazze, verso la gronda e di più sulla falda in ombra
		zm = (a + b) / 2
		chiazza = math.sin(zm * 1.1 + fase) + 0.6 * math.sin(zm * 2.7 + 2 * fase) - r * 0.42
		if not nuova and chiazza > (0.1 if st.ruined else 0.75) and rng.random() < 0.75:
			c = "losa_muschio"
		self._tono(0.05)
		self._segna()
		self._lastra(sotto, sopra, c, r == 0)

	def _lastra(self, sotto, sopra, colore, prima: bool) -> None:
		"""Losa chiusa: sopra, sotto e bordi."""
		c = mul((sum(p[0] for p in sopra), sum(p[1] for p in sopra), sum(p[2] for p in sopra)), 1.0 / len(sopra))
		area = (0.0, 0.0, 0.0)
		k = len(sopra)
		for i in range(k):
			area = add(area, cross(sub(sopra[i], c), sub(sopra[(i + 1) % k], c)))
		if area[1] < 0:
			sotto, sopra = sotto[::-1], sopra[::-1]
		self.m.face(sopra, colore)
		self.m.face(sotto[::-1], colore)
		for i in range(k):
			j = (i + 1) % k
			self.m.face([sotto[i], sotto[j], sopra[j], sopra[i]], colore)

	def _gronde(self, falda, lungo, z0, z1, pend) -> None:
		"""Il legno sotto il tetto: mantovane ai timpani, teste dei puntoni e degli arcarecci."""
		h, st, rng = self.h, self.st, self.rng
		legno = LEGNI["legno_vecchio"] if st.ruined or st.gable_mat == "legno_vecchio" else LEGNI["legno_scuro"]
		D, W, ov = st.depth, st.width, st.overhang
		# mantovana: un'asse alta per falda, tagliata a becco in gronda
		for z, verso in ((z0, -1), (z1, 1)):
			for sx in (-1, 1):
				n = (0, 0, verso)
				self._tono(0.05)
				alto, basso = 0.13, -0.2
				pt = lambda d, su: (falda(sx, d, 0.0, 0.0)[0] + sx * (su + 0.0) * math.sin(pend), h.h_eave - ov * h.tan + d * math.sin(pend) + su * math.cos(pend) + 0.02, z - verso * 0.02)
				cima = lungo
				q = [pt(-0.03, alto), pt(-0.03, basso + 0.12), pt(0.14, basso), pt(cima, basso), pt(cima, alto)]
				q[3] = (0.0, q[3][1] - 0.0, q[3][2])
				q[4] = (0.0, q[4][1] + 0.02, q[4][2])
				self.pezzo(q, n, 0.075, 0.014, legno[0])
		# puntoni che sporgono in gronda, lungo i due fianchi
		n = max(3, round(D / 0.85))
		for sx in (-1, 1):
			for i in range(n):
				z = -D / 2 + 0.25 + (D - 0.5) * i / (n - 1)
				self._tono(0.08)
				a = add(falda(sx, 0.09, 0.0, 0.0), (0, -0.045, z))
				b = add(falda(sx, (ov + 0.1) / math.cos(pend), 0.0, 0.0), (0, -0.045, z))
				self.trave(a, b, (0, 0, 1), 0.13, 0.15, legno[1], 0.025)
		# arcarecci: le travi lunghe che bucano i timpani, con la mensola sotto
		for x, k in ((0.0, 0), (W / 4, 1), (-W / 4, 1), (W / 2 - 0.12, 1), (-W / 2 + 0.12, 1)):
			y = h.h_ridge - abs(x) * h.tan - 0.17
			for verso in (-1, 1):
				self._tono(0.06)
				fine = verso * (D / 2 + ov - 0.08)
				self.trave((x, y, verso * (D / 2 - 0.05)), (x, y, fine), (1, 0, 0), 0.19, 0.22, legno[2], 0.03)
				if ov > 0.4 and abs(x) < W / 2 - 0.2:
					self._segna()
					zz = verso * D / 2
					self.m.extrude([(x - 0.07, y - 0.11, zz), (x - 0.07, y - 0.11, zz + verso * (ov - 0.24)), (x - 0.07, y - 0.24, zz + verso * (ov - 0.34)), (x - 0.07, y - 0.52, zz + verso * 0.1), (x - 0.07, y - 0.52, zz)], (0.14, 0, 0), legno[1])

	def _torre(self, cx: float, cz: float, a: float, y0: float, y1: float, g0: float, g1: float, fasce: tuple) -> None:
		"""Il campanile: fusto di pietre con gli spigoli grossi e la guglia di lose."""
		from kit_casa import Wall
		rng = self.rng
		tagli = [y0, *fasce, y1]
		for origine, u, n in (((cx - a, 0, cz + a), (1, 0, 0), (0, 0, 1)), ((cx + a, 0, cz - a), (-1, 0, 0), (0, 0, -1)), ((cx - a, 0, cz - a), (0, 0, 1), (-1, 0, 0)), ((cx + a, 0, cz + a), (0, 0, -1), (1, 0, 0))):
			muro = Wall(origine, u, n, 2 * a)
			for b, t in zip(tagli, tagli[1:]):
				self._pietre(muro, lambda y: (0.0, 2 * a), b, t, [], PIETRE)
		for sx in (-1, 1):
			for sz in (-1, 1):
				y, i = y0, (0 if sx * sz > 0 else 1)
				while y < y1 - 0.12:
					k = min(rng.uniform(0.3, 0.4), y1 - y)
					lx, lz = (0.6, 0.34) if i % 2 else (0.34, 0.6)
					self._tono(0.07)
					self._concio(cx + sx * (a + 0.08), cz + sz * (a + 0.08), -sx * lx, -sz * lz, y + 0.008, y + k - 0.008, rng.choice(["muro_c", "concio_b", "muro_a"]))
					y += k
					i += 1
		# guglia: quattro facce coperte di lose, a corsi che si stringono
		m = a + 0.42
		lungo = math.hypot(m, g1 - g0)
		righe = 9
		for k in range(4):
			ang = k * math.pi / 2
			fuori, u = (math.sin(ang), 0, math.cos(ang)), (math.cos(ang), 0, -math.sin(ang))
			n = norm(add(mul(fuori, g1 - g0), (0, m, 0)))
			su = norm(add(mul(fuori, -m), (0, g1 - g0, 0)))
			base = add((cx, g0, cz), mul(fuori, m))
			for r in range(righe):
				d0, d1 = lungo * r / righe, min(lungo, lungo * (r + 1) / righe + 0.1)
				w0, w1 = m * (1 - d0 / lungo) + 0.03, m * (1 - d1 / lungo) + 0.03
				q = max(1, round(2 * w0 / 0.5))
				pesi = [rng.uniform(0.75, 1.3) for _ in range(q)]
				x = 0.0
				for w in pesi:
					e = x + w / sum(pesi)
					j = rng.uniform(-0.03, 0.03)
					forma = [(-w0 + 2 * w0 * x, d0 + j), (-w0 + 2 * w0 * e, d0 + j), (-w1 + 2 * w1 * e, d1), (-w1 + 2 * w1 * x, d1)]
					self._tono(0.1)
					sotto = [add(base, add(mul(u, s), add(mul(su, d), mul(n, 0.075 if i < 2 else 0.01)))) for i, (s, d) in enumerate(forma)]
					self._segna()
					self._lastra(sotto, [add(p, mul(n, 0.055)) for p in sotto], rng.choice(LOSE), False)
					x = e

	# --- balcone e camino ----------------------------------------------------------
	def _balcone(self) -> None:
		st, rng = self.st, self.rng
		W, D = st.width, st.depth
		y, prof = st.h_ground, 1.1
		bw = min(W - 0.4, 4.2)
		x0, x1, z0, z1 = -bw / 2, bw / 2, D / 2, D / 2 + prof
		ferro = st.balcony_mat == "ferro"
		legno = LEGNI.get(st.balcony_mat, LEGNI["legno_scuro"])
		scuro = LEGNI["legno_vecchio" if st.balcony_mat == "legno_vecchio" else "legno_scuro"]
		# piano di assi (o lastra di pietra col balcone di ferro)
		if ferro:
			self._tono(0.03)
			self.pezzo([(x0 - 0.06, y - 0.14, z0), (x1 + 0.06, y - 0.14, z0), (x1 + 0.06, y - 0.14, z1 + 0.06), (x0 - 0.06, y - 0.14, z1 + 0.06)], UP, 0.15, 0.025, "concio_a")
		else:
			n = round(bw / 0.24)
			for i in range(n):
				a, b = x0 + bw * i / n, x0 + bw * (i + 1) / n
				self._tono(0.1)
				k = rng.uniform(0.0, 0.05)
				self.pezzo([(a + 0.005, y - 0.07, z0), (b - 0.005, y - 0.07, z0), (b - 0.005, y - 0.07, z1 + k), (a + 0.005, y - 0.07, z1 + k)], UP, 0.072, 0.008, rng.choice(legno))
		# mensole con la saetta
		for x in (x0 + 0.22, x1 - 0.22) if bw < 3 else (x0 + 0.22, 0.0, x1 - 0.22):
			self._tono(0.06)
			c = "concio_b" if ferro else scuro[1]
			sotto = y - (0.14 if ferro else 0.07)
			if ferro:
				self._segna()
				self.m.extrude([(x - 0.09, sotto, z0), (x - 0.09, sotto, z1 - 0.12), (x - 0.09, sotto - 0.12, z1 - 0.2), (x - 0.09, sotto - 0.42, z0 + 0.16), (x - 0.09, sotto - 0.42, z0)], (0.18, 0, 0), c)
			elif abs(x - (-W / 2 + st.door_s * W)) > 0.62:
				self.trave((x, sotto - 0.09, z0 - 0.02), (x, sotto - 0.09, z1 - 0.04), (1, 0, 0), 0.15, 0.18, c, 0.025)
				self.trave((x, sotto - 0.72, z0 + 0.03), (x, sotto - 0.14, z1 - 0.3), (1, 0, 0), 0.12, 0.12, c, 0.02)
			else:
				self.trave((x, sotto - 0.09, z0 - 0.02), (x, sotto - 0.09, z1 - 0.04), (1, 0, 0), 0.15, 0.18, c, 0.025)
		alto = 1.0
		lati = [((x0 + 0.05, z1 - 0.05), (x1 - 0.05, z1 - 0.05)), ((x0 + 0.05, z0 + 0.08), (x0 + 0.05, z1 - 0.05)), ((x1 - 0.05, z0 + 0.08), (x1 - 0.05, z1 - 0.05))]
		for k, ((ax, az), (bx, bz)) in enumerate(lati):
			lungo = math.hypot(bx - ax, bz - az)
			d = ((bx - ax) / lungo, 0, (bz - az) / lungo)
			lato = (d[2], 0, -d[0])
			fuori = 0.08 if k == 0 else 0.0
			self._tono(0.04)
			c = "ferro_caldo" if ferro else scuro[0]
			a, b = (ax - d[0] * fuori, y + alto, az), (bx + d[0] * fuori, y + alto, bz)
			self.trave(a, b, lato, 0.05 if ferro else 0.13, 0.05 if ferro else 0.09, c, 0.012 if ferro else 0.02)
			self.trave((ax, y + 0.12, az), (bx, y + 0.12, bz), lato, 0.04 if ferro else 0.08, 0.04 if ferro else 0.07, c, 0.01)
			n = round(lungo / (0.15 if ferro else 0.21))
			for i in range(1, n):
				px, pz = ax + d[0] * lungo * i / n, az + d[2] * lungo * i / n
				if ferro:
					self._segna()
					pancia = 0.05 if k == 0 else 0.0
					self.m.lathe([(0.013, 0.12), (0.013, 0.42), (0.03, 0.5), (0.013, 0.58), (0.013, alto)], 4, c, center=(px, y, pz))
				else:
					# colonnina di legno sagomata, un pezzo solo
					self._tono(0.1)
					self._segna()
					self.m.lathe([(0.035, 0.12), (0.035, 0.24), (0.062, 0.44), (0.03, 0.6), (0.055, 0.74), (0.035, 0.86), (0.035, alto - 0.03)], 4, rng.choice(legno), center=(px, y, pz), rot=math.pi / 4)
		for px in (x0 + 0.05, x1 - 0.05):
			self._tono(0.05)
			r = 0.045 if ferro else 0.085
			self._segna()
			self.m.lathe([(0.0, -0.1), (r, -0.1), (r, alto + 0.05), (r * 1.35, alto + 0.09), (r * 1.35, alto + 0.15), (0.0, alto + 0.24)], 4 if not ferro else 6, "ferro_caldo" if ferro else scuro[0], center=(px, y, z1 - 0.05), rot=math.pi / 4)

	def _camino(self) -> None:
		h, st, rng = self.h, self.st, self.rng
		cx, cz = st.width / 4, -st.depth / 4
		r = 0.36
		y0 = h.h_eave + (st.width / 2 - (cx + r)) * h.tan - 0.1
		cima = h.h_ridge + 0.75
		n = round((cima - y0) / 0.27)
		for i in range(n):
			a, b = y0 + (cima - y0) * i / n, y0 + (cima - y0) * (i + 1) / n
			k = 1.08 - 0.13 * i / n
			# corsi di quattro pietre che girano a pinza, come si costruisce davvero
			g = i % 2
			for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
				lx, lz = (r * 1.25, r * 0.75) if (sx * sz > 0) == bool(g) else (r * 0.75, r * 1.25)
				self._tono(0.09)
				self._concio(cx + sx * r * k, cz + sz * r * k, -sx * lx * k, -sz * lz * k, a + 0.006, b - 0.006, rng.choice(PIETRE))
		self._segna()
		self.m.box((cx - 0.26, y0, cz - 0.26), (cx + 0.26, cima, cz + 0.26), "fuliggine")
		# cappa: lastra, quattro sassi, due lose appoggiate a capanna
		self._tono(0.05)
		q = lambda p, y: [(cx - p, y, cz - p), (cx + p, y, cz - p), (cx + p, y, cz + p), (cx - p, y, cz + p)]
		self.pezzo(q(0.47, cima), UP, 0.08, 0.02, "losa_b")
		for sx in (-1, 1):
			for sz in (-1, 1):
				self._tono(0.08)
				self.pezzo([(cx + sx * 0.3 + a, cima + 0.08, cz + sz * 0.3 + b) for a, b in ((-0.08, -0.08), (0.08, -0.08), (0.08, 0.08), (-0.08, 0.08))], UP, 0.2, 0.02, rng.choice(PIETRE))
		for sx in (-1, 1):
			self._tono(0.08)
			self._segna()
			a, b = (cx + sx * 0.52, cima + 0.26), (cx - sx * 0.035, cima + 0.56)
			dx, dy = norm((a[0] - b[0], a[1] - b[1], 0))[:2]
			nn = (-dy, dx) if dx * 1 > 0 else (dy, -dx)
			prof = [(a[0], a[1], cz - 0.5), (b[0], b[1], cz - 0.5), (b[0] + nn[0] * 0.065, b[1] + nn[1] * 0.065, cz - 0.5), (a[0] + nn[0] * 0.065, a[1] + nn[1] * 0.065, cz - 0.5)]
			self.m.extrude(prof, (0, 0, 1.0), rng.choice(["losa_a", "losa_b"]))


# --- ombre nei vertici -----------------------------------------------------------
def ombre(mesh: Mesh, tinte: list[float], ostacoli: Mesh, raggi: int = 40, portata: float = 1.6, forza: float = 1.0, liscia: bool = False) -> list[list[tuple[float, float, float]]]:
	"""Colore di ogni vertice: la tinta del pezzo per quanto cielo vede (ombra di contatto).
	Serve `numpy` ed `embreex` (pip install numpy embreex): solo per rigenerare i modelli."""
	import numpy as np
	from embreex import rtcore_scene as rtcs
	from embreex.mesh_construction import TriangleMesh

	def triangoli(m: Mesh):
		return [(p[0], p[i], p[i + 1]) for p, _c in m.faces for i in range(1, len(p) - 1)]

	tri = triangoli(mesh) + triangoli(ostacoli)
	g = 60.0
	tri += [((-g, 0, -g), (g, 0, g), (g, 0, -g)), ((-g, 0, -g), (-g, 0, g), (g, 0, g))]
	scena = rtcs.EmbreeScene()
	TriangleMesh(scena, np.array(tri, dtype=np.float32))
	punti, normali = [], []
	from lowpoly import newell
	for pts, _c in mesh.faces:
		n = newell(pts)
		c = mul((sum(p[0] for p in pts), sum(p[1] for p in pts), sum(p[2] for p in pts)), 1.0 / len(pts))
		for p in pts:
			q = add(p, mul(sub(c, p), 0.12))  # un filo dentro la faccia, per non nascere in uno spigolo
			punti.append(add(q, mul(n, 0.006)))
			normali.append(n)
	P, N = np.array(punti, dtype=np.float32), np.array(normali, dtype=np.float32)
	rng = np.random.default_rng(7)
	somma = np.zeros(len(P), dtype=np.float32)
	for _ in range(raggi):
		v = rng.normal(size=(len(P), 3)).astype(np.float32)
		v /= np.linalg.norm(v, axis=1, keepdims=True)
		d = N + v * 0.98
		d /= np.linalg.norm(d, axis=1, keepdims=True)
		dist = scena.run(P, d, query="DISTANCE")
		somma += np.clip(dist / portata, 0.0, 1.0) ** 0.7
	luce = somma / raggi
	if liscia:
		# lo stesso angolo visto da due facce vicine ha la stessa ombra: niente scacchi sui muri
		chiavi: dict[tuple, list[int]] = {}
		k = 0
		for pts, _c in mesh.faces:
			n = tuple(round(x, 2) for x in newell(pts))
			for p in pts:
				chiavi.setdefault((tuple(round(x, 2) for x in p), n), []).append(k)
				k += 1
		for gruppo in chiavi.values():
			luce[gruppo] = luce[gruppo].mean()
	luce = 0.34 + 0.66 * luce ** forza
	colori, i = [], 0
	for f, (pts, _c) in enumerate(mesh.faces):
		fila = []
		for _p in pts:
			k = float(luce[i])
			t = tinte[f] * 0.92
			# l'ombra tira al caldo: il rosso cala meno del blu
			fila.append((min(1.0, t * k ** 0.92), min(1.0, t * k), min(1.0, t * k ** 1.06)))
			i += 1
		colori.append(fila)
	return colori


# --- dentro casa -------------------------------------------------------------------
PAVIMENTI = {
	"legno": ["asse_scura_c", "asse_miele_b", "asse_scura_c"],
	"legno_chiaro": ["asse_miele_a", "asse_miele_c", "asse_miele_b"],
	"legno_vecchio": ["asse_grigia_a", "asse_grigia_b", "asse_grigia_c"],
	"ceppi": ["asse_miele_c", "asse_miele_a", "asse_miele_c"],
	"cotto": ["cotto_a", "cotto_b", "cotto_c"],
	"pietra": ["muro_a", "muro_b", "muro_d"],
	"pietra_scura": ["muro_b", "muro_d", "muro_d"],
	"pietra_chiara": CONCI,
	# ogni bagno è di un colore solo, con le mattonelle appena diverse tra loro
	"piastrelle_bianche": ["piastrella_bianca_a", "piastrella_bianca_b"],
	"piastrelle_azzurre": ["piastrella_azzurra_a", "piastrella_azzurra_b"],
	"piastrelle_blu": ["piastrella_blu_a", "piastrella_blu_b"],
}
# il colore del bagno di ogni edificio (chi non c'è lo ha bianco)
BAGNI = {
	"casa_ernesto": "piastrelle_azzurre",
	"casa_rosa": "piastrelle_blu",
	"casa_giulia": "piastrelle_azzurre",
	"casa_ottavio": "piastrelle_blu",
	"casa_maestra": "piastrelle_azzurre",
	"negozio": "piastrelle_blu",
	"osteria": "piastrelle_azzurre",
}


# cosa va per terra e sulle pareti, in base all'uso della stanza (i "kind" di
# stanze_paese.py): pavimento, rivestimento basso e la sua altezza. None = quello della casa
USI = {
	"cucina": ("cotto", None, 0.0),
	"dispensa": ("pietra", None, 0.0),
	"cantina": ("pietra", None, 0.0),
	"bagno": ("piastrelle", "piastrelle", 1.35),
	"camera": (None, "perline", 0.95),
	"tinello": (None, "perline", 0.95),
	"studio": (None, "perline", 1.25),
	"stalla": ("paglia", None, 0.0),
	# il municipio
	"atrio": ("pietra_chiara", None, 0.0),
	"ufficio": (None, "perline", 1.25),
	"sala": (None, "perline", 1.25),
	"aula": (None, "perline", 0.95),
	"biblioteca": (None, "perline", 0.95),
	"archivio": ("pietra", None, 0.0),
	"bagno_pubblico": ("piastrelle", "piastrelle", 1.35),
	"salotto": (None, "perline", 0.95),
	"corridoio": ("pietra_chiara", None, 0.0),
	# gli altri edifici
	"attesa": (None, "perline", 0.95),
	"retrobottega": ("pietra", None, 0.0),
	"casera": ("pietra", None, 0.0),
	"sacrestia": (None, "perline", 1.25),
}


class Interni(Vestito):
	"""La pelle di dentro, stanza per stanza: pavimenti, battiscopa, rivestimenti, cornici
	e davanzali. Legge i vani della casa (`House.vani`), le aperture e i tramezzi; una casa
	senza vani è una stanza sola per piano. `usi` dice a cosa serve ogni vano."""

	def __init__(self, house, seme: str, usi: dict[str, str] | None = None, bagno: str = "piastrelle_bianche") -> None:
		super().__init__(house, seme)
		self.bagno = bagno
		self.usi = usi or {}

	def costruisci(self) -> Mesh:
		h, st = self.h, self.st
		interni = [n for n in h.vani if n not in ("cantina", "latrina")]
		if st.piante and interni:
			for nome in interni:
				self._stanza(nome, h.vani[nome])
			self._vano_scala()
		else:
			for x0, z0, x1, z1, y, mat in h.pavimenti:
				self._pavimento(x0, z0, x1, z1, y, mat)
			self._muri_interi()
		self._tinta = 1.0
		self._segna()
		self._segna()
		return self.m

	def _pavimento(self, x0, z0, x1, z1, y, mat) -> None:
		if mat in PAVIMENTI:
			(self._assito if "legno" in mat or mat == "ceppi" else self._lastricato)(x0, z0, x1, z1, y, PAVIMENTI[mat])

	def _muri_interi(self) -> None:
		h, st = self.h, self.st
		piani = [(0.04, st.h_ground - 0.2, st.inner_mat)]
		if h.h_eave > st.h_ground + 0.5:
			piani.append((st.h_ground, h.h_eave, st.upper_inner_mat))
		t = st.wall_t
		for lato, muro in h.walls.items():
			s0, s1 = (t, muro.length - t) if lato in ("front", "back") else (0.0, muro.length)
			for y0, y1, mat in piani:
				ops = [o for o in h.aperture.get(lato, []) if o.y1 > y0 + 0.05 and o.y0 < y1]
				self._parete(muro, s0, s1, y0, y1, ops, mat, -t)

	# --- le stanze -------------------------------------------------------------
	def _stanza(self, nome: str, v: dict) -> None:
		h, st = self.h, self.st
		alto = v["piano"] == 1
		terra, fascia, quota = USI.get(self.usi.get(nome, ""), (None, None, 0.0))
		if terra == "piastrelle":
			terra = fascia = self.bagno
		if st.ruined:
			terra, fascia = None, None  # la casa della zia aspetta i lavori
		stalla = not alto and st.floor_mat == "paglia"
		if stalla:
			terra, fascia = None, None
		y0 = v["y0"] if alto else 0.04
		for x0, z0, x1, z1, y, mat in h.pavimenti:
			if (y > st.h_ground - 0.01) != alto:
				continue
			# mezzo tramezzo in più per parte: nei passaggi i due pavimenti si toccano
			a, b = max(x0, v["x0"] - 0.06), max(z0, v["z0"] - 0.06)
			c, d = min(x1, v["x1"] + 0.06), min(z1, v["z1"] + 0.06)
			if c - a > 0.08 and d - b > 0.08:
				self._pavimento(a, b, c, d, y, terra or mat)
		mat = st.upper_inner_mat if alto else st.inner_mat
		for lato in self._lati(v):
			# piastrelle dietro la stufa e il lavello, che stanno contro il tramezzo di fondo
			cucina = self.usi.get(nome) in ("cucina", "soggiorno") and lato[2][2] < -0.5 and not st.ruined and not stalla
			fondo = "maiolica" if cucina else fascia
			self._lato(lato, y0, alto, mat, fondo, 1.5 if cucina else quota)

	def _vano_scala(self) -> None:
		"""Di sopra, accanto al buco della scala: il pavimento che resta e i muri attorno."""
		h, st = self.h, self.st
		sx0, sx1 = h.stair_x()
		sz0, sz1 = h.stair_range()
		zi = st.depth / 2 - st.wall_t
		y = st.h_ground
		self._pavimento(sx0, sz1, sx1, zi, y, st.upper_floor_mat)
		v = {"x0": sx0, "x1": sx1, "z0": sz0, "z1": zi, "y0": y, "piano": 1}
		for lato in self._lati(v):
			self._lato(lato, y, True, st.upper_inner_mat, None, 0.0, battiscopa=False)

	def _lati(self, v: dict) -> list[tuple]:
		"""I quattro lati di un vano come (origine, u, n verso fuori, lunghezza), con u e n
		come nei muri della casa."""
		x0, x1, z0, z1 = v["x0"], v["x1"], v["z0"], v["z1"]
		return [
			((x0, 0.0, z1), (1, 0, 0), (0, 0, 1), x1 - x0, v),
			((x1, 0.0, z0), (-1, 0, 0), (0, 0, -1), x1 - x0, v),
			((x1, 0.0, z1), (0, 0, -1), (1, 0, 0), z1 - z0, v),
			((x0, 0.0, z0), (0, 0, 1), (-1, 0, 0), z1 - z0, v),
		]

	def _lato(self, lato, y0, alto, mat, fascia, quota, battiscopa: bool = True) -> None:
		from kit_casa import DOOR_H, Opening, Wall
		h, st = self.h, self.st
		origine, u, n, lungo, _v = lato
		muro = Wall(origine, u, n, lungo)
		su_x = abs(u[0]) > 0.5  # il lato corre lungo X
		asse = 2 if su_x else 0
		piano = origine[asse]
		lungo_u = lambda p: (p[0] - origine[0]) * u[0] + (p[2] - origine[2]) * u[2]
		bordo = (st.depth if su_x else st.width) / 2 - st.wall_t
		tratti, ops = [], []
		if abs(abs(piano) - bordo) < 0.02:
			# muro esterno: le aperture della casa viste da qui
			tratti = [(0.0, lungo)]
			for w in h.walls.values():
				if w.n[0] * n[0] + w.n[2] * n[2] < 0.9:
					continue
				nome = next(k for k, q in h.walls.items() if q is w)
				for o in h.aperture[nome]:
					a, b = sorted((lungo_u(w.point(o.s0, 0)), lungo_u(w.point(o.s1, 0))))
					ops.append(Opening(a, b, o.y0, o.y1, o.kind))
		else:
			# tramezzo: i pezzi pieni in fila, e i passaggi sono i vuoti tra uno e l'altro
			pezzi = []
			for x0, z0, x1, z1, ya, _yb in h.tramezzi:
				if (ya > 0.1) != alto or (x1 - x0 > z1 - z0) != su_x:
					continue
				facce = (z0, z1) if su_x else (x0, x1)
				if min(abs(f - piano) for f in facce) > 0.02:
					continue
				pezzi.append(tuple(sorted((lungo_u((x0, 0, z0)), lungo_u((x1, 0, z1))))))
			pezzi.sort()
			if not pezzi:
				return
			tratti = [(max(0.0, pezzi[0][0]), min(lungo, pezzi[-1][1]))]
			base = st.h_ground if alto else 0.0
			for (_a, b), (c, _d) in zip(pezzi, pezzi[1:]):
				if c - b > 0.3:
					ops.append(Opening(b, c, base, base + DOOR_H, "passaggio"))
		cima = None
		tetto = st.h_ground - 0.2
		if alto:
			tetto = h.h_ridge
			cima = lambda s: h.h_eave + (st.width / 2 - abs(muro.point(s, 0)[0])) * h.tan - 0.04
		for s0, s1 in tratti:
			qui = [o for o in ops if o.s1 > s0 + 0.02 and o.s0 < s1 - 0.02 and o.y1 > y0 + 0.05 and o.y0 < tetto]
			if s1 - s0 > 0.1:
				self._parete(muro, s0, s1, y0, tetto, qui, mat, 0.0, cima, battiscopa and not _piastrelle(fascia))
				if fascia and mat not in LEGNI:
					self._fascia(muro, s0, s1, y0, y0 + quota, qui, fascia)

	def _fascia(self, muro, s0, s1, y0, y1, ops, tipo: str) -> None:
		"""Il rivestimento basso di una stanza: piastrelle o perline, con il listello sopra."""
		rng = self.rng
		dentro = mul(muro.n, -1.0)
		P = lambda s, y: muro.point(s, y, 0.0)
		piastrelle = _piastrelle(tipo)
		cornice = 0.09
		buchi = [type(o)(o.s0 - cornice, o.s1 + cornice, o.y0 - (0.07 if o.y0 > y0 + 0.3 else 0.0), o.y1 + 0.1, o.kind) for o in ops]
		if piastrelle:
			passo = 0.27
			righe = max(1, round((y1 - y0) / passo))
			fila = [(y0 + (y1 - y0) * i / righe, y0 + (y1 - y0) * (i + 1) / righe) for i in range(righe)]
		else:
			passo = 0.2
			fila = [(y0 + 0.12, y1)]
		pezzi = [(i, a, b, p, q) for i, (a, b) in enumerate(fila) for p, q in self._liberi(s0, s1, a, b, buchi)]
		if not piastrelle:
			# le perline corte sotto i davanzali
			for o in buchi:
				if fila[0][0] + 0.1 < o.y0 < y1 and o.s0 >= s0 and o.s1 <= s1:
					pezzi.append((0, fila[0][0], o.y0, o.s0, o.s1))
		for i, a, b, p, q in pezzi:
			if not piastrelle and q - p > 0.03:
				# una tavola scura dietro: nelle fughe tra le perline non si vede il muro chiaro
				self.pezzo([P(p + 0.006, a + 0.006), P(q - 0.006, a + 0.006), P(q - 0.006, b - 0.006), P(p + 0.006, b - 0.006)], dentro, 0.009, 0.001, "asse_scura_c")
			k = max(1, round((q - p) / passo))
			for j in range(k):
				c, d = p + (q - p) * j / k + 0.004, p + (q - p) * (j + 1) / k - 0.004
				if d - c < 0.02:
					continue
				self._tono(0.045 if piastrelle else 0.07)
				if tipo == "maiolica":  # in cucina: bianca, con la fila in alto azzurra
					colore = "scuro_azzurro" if i == len(fila) - 1 else "calce_crema"
				else:
					colore = rng.choice(PAVIMENTI[tipo] if piastrelle else LEGNI["legno"])
				self.pezzo([P(c, a + 0.004), P(d, a + 0.004), P(d, b - 0.004), P(c, b - 0.004)], dentro, 0.018, 0.005, colore)
		for p, q in self._liberi(s0, s1, y1, y1 + 0.05, buchi):
			self._tono(0.03)
			self.pezzo([P(p, y1), P(q, y1), P(q, y1 + 0.05), P(p, y1 + 0.05)], dentro, 0.034, 0.01, "concio_c" if piastrelle else "asse_scura_c")

	def _parete(self, muro, s0, s1, y0, y1, ops, mat, fondo: float, cima=None, battiscopa: bool = True) -> None:
		rng = self.rng
		dentro = mul(muro.n, -1.0)
		P = lambda s, y: muro.point(s, y, fondo)
		legno = mat in LEGNI
		zocc = [o for o in ops if o.y0 < y0 + 0.3]
		if legno:
			# perline verticali, tagliate attorno alle aperture
			bordi = sorted({s0, s1} | {min(max(o.s0, s0), s1) for o in ops} | {min(max(o.s1, s0), s1) for o in ops})
			for a, b in zip(bordi, bordi[1:]):
				if b - a < 0.02:
					continue
				n = max(1, round((b - a) / 0.2))
				for i in range(n):
					p, q = a + (b - a) * i / n + 0.004, a + (b - a) * (i + 1) / n - 0.004
					tratti = [(y0, y1)]
					for o in ops:
						if o.s0 < (p + q) / 2 < o.s1:
							tratti = [(c, d) for c, d in ((y0, o.y0), (o.y1, y1)) if d - c > 0.04]
					for c, d in tratti:
						# sotto il tetto ogni perlina finisce in pendenza
						dp, dq = (min(d, cima(p)), min(d, cima(q))) if cima else (d, d)
						if min(dp, dq) - c < 0.04:
							continue
						self._tono(0.07)
						self.pezzo([P(p, c), P(q, c), P(q, dq), P(p, dp)], dentro, 0.022, 0.007, rng.choice(LEGNI[mat]))
		for p, q in self._liberi(s0, s1, y0, y0 + 0.14, zocc) if battiscopa else []:
			p = p + 0.09 if any(abs(p - o.s1) < 0.01 for o in zocc) else p
			q = q - 0.09 if any(abs(q - o.s0) < 0.01 for o in zocc) else q
			if q - p > 0.08:
				self._tono(0.04)
				self.pezzo([P(p, y0), P(q, y0), P(q, y0 + 0.13), P(p, y0 + 0.13)], dentro, 0.035, 0.012, "asse_scura_c" if not legno else "asse_scura_a")
		for o in ops:
			if o.s0 < s0 - 0.02 or o.s1 > s1 + 0.02:
				continue  # aperta a cavallo di due stanze: la cornice non ci sta
			c = "asse_miele_b" if not legno else "asse_scura_c"
			f = 0.085
			self._tono(0.04)
			for a, b in ((o.s0 - f, o.s0), (o.s1, o.s1 + f)):
				self.pezzo([P(a, o.y0), P(b, o.y0), P(b, o.y1), P(a, o.y1)], dentro, 0.045, 0.012, c)
			self.pezzo([P(o.s0 - f - 0.03, o.y1), P(o.s1 + f + 0.03, o.y1), P(o.s1 + f + 0.03, o.y1 + 0.1), P(o.s0 - f - 0.03, o.y1 + 0.1)], dentro, 0.055, 0.012, c)
			if o.y0 > y0 + 0.3:
				self.pezzo([P(o.s0 - f - 0.05, o.y0 - 0.06), P(o.s1 + f + 0.05, o.y0 - 0.06), P(o.s1 + f + 0.05, o.y0), P(o.s0 - f - 0.05, o.y0)], dentro, 0.12, 0.015, c)

	def _assito(self, x0, z0, x1, z1, y, colori) -> None:
		"""Assi per il lato lungo, con le teste sfalsate."""
		rng = self.rng
		lungo_x = x1 - x0 > z1 - z0
		a0, a1, b0, b1 = (x0, x1, z0, z1) if lungo_x else (z0, z1, x0, x1)
		n = max(1, round((b1 - b0) / 0.21))
		for i in range(n):
			p, q = b0 + (b1 - b0) * i / n + 0.004, b0 + (b1 - b0) * (i + 1) / n - 0.004
			a = a0 - rng.uniform(0, 1.6)
			while a < a1:
				e = a + rng.uniform(1.5, 2.6)
				u, v = max(a, a0) + 0.004, min(e, a1) - 0.004
				a = e
				if v - u < 0.03:
					continue
				self._tono(0.09)
				giro = [(u, p), (v, p), (v, q), (u, q)]
				self.pezzo([(s, y - 0.012, w) if lungo_x else (w, y - 0.012, s) for s, w in giro], UP, 0.02, 0.005, rng.choice(colori))

	def _lastricato(self, x0, z0, x1, z1, y, colori) -> None:
		"""Mattonelle o lastre a corsi sfalsati."""
		rng = self.rng
		cotto = colori[0].startswith(("cotto", "piastrella"))
		passo = 0.3 if cotto else 0.52
		n = max(1, round((z1 - z0) / passo))
		if colori[0].startswith("piastrella"):
			# la malta sotto: nelle fughe non si vede il solaio di legno
			self._tono(0.0)
			self.pezzo([(x0, y - 0.012, z0), (x1, y - 0.012, z0), (x1, y - 0.012, z1), (x0, y - 0.012, z1)], UP, 0.014, 0.001, "malta_chiara")
		for i in range(n):
			p, q = z0 + (z1 - z0) * i / n + 0.006, z0 + (z1 - z0) * (i + 1) / n - 0.006
			x = x0 - (passo / 2 if i % 2 else 0.0)
			while x < x1:
				e = x + (passo if cotto else passo * rng.uniform(0.8, 1.7))
				u, v = max(x, x0) + 0.006, min(e, x1) - 0.006
				x = e
				if v - u > 0.04:
					self._tono(0.05 if colori[0].startswith("piastrella") else 0.08)
					self.pezzo([(u, y - 0.012, p), (v, y - 0.012, p), (v, y - 0.012, q), (u, y - 0.012, q)], UP, 0.02, 0.006, rng.choice(colori))


def _piastrelle(tipo: str | None) -> bool:
	return tipo == "maiolica" or (tipo or "").startswith("piastrelle")


def suddividi(mesh: Mesh, passo: float = 0.5) -> Mesh:
	"""Taglia a griglia le facce grandi: senza vertici in mezzo l'ombra degli angoli non
	avrebbe dove posarsi. Vale per qualsiasi poligono convesso (anche i timpani)."""
	from lowpoly import newell

	def taglia(pts, asse, da, a):
		"""La parte del poligono con la coordinata lungo `asse` tra da e a."""
		for limite, segno in ((da, 1.0), (a, -1.0)):
			fuori = []
			for i, p in enumerate(pts):
				q = pts[(i + 1) % len(pts)]
				dp = segno * (sum(x * y for x, y in zip(p, asse)) - limite)
				dq = segno * (sum(x * y for x, y in zip(q, asse)) - limite)
				if dp >= -1e-6:
					fuori.append(p)
				if (dp > 1e-6 and dq < -1e-6) or (dp < -1e-6 and dq > 1e-6):
					fuori.append(add(p, mul(sub(q, p), dp / (dp - dq))))
			pts = fuori
			if len(pts) < 3:
				return []
		return pts

	out = Mesh()
	for pts, c in mesh.faces:
		n = newell(pts)
		u = norm(cross(UP, n)) if abs(n[1]) < 0.9 else (1.0, 0.0, 0.0)
		v = cross(n, u)
		misure = []
		for asse in (u, v):
			q = [sum(x * y for x, y in zip(p, asse)) for p in pts]
			misure.append((min(q), max(q)))
		lu, lv = misure[0][1] - misure[0][0], misure[1][1] - misure[1][0]
		if min(lu, lv) < 0.3 or max(lu, lv) < passo * 1.4:
			out.faces.append((pts, c))
			continue
		nu, nv = min(20, math.ceil(lu / passo)), min(20, math.ceil(lv / passo))
		for i in range(nu):
			striscia = taglia(pts, u, misure[0][0] + lu * i / nu, misure[0][0] + lu * (i + 1) / nu)
			if not striscia:
				continue
			for j in range(nv):
				pezzo = taglia(striscia, v, misure[1][0] + lv * j / nv, misure[1][0] + lv * (j + 1) / nv)
				if pezzo:
					out.faces.append((pezzo, c))
	return out
