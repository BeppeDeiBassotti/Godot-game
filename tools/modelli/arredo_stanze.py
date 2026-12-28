"""L'arredo delle stanze di dietro delle sei case (scheda 20): dispense, tinello, studio,
camera oscura, guardaroba, ripostigli. Ogni stanza dice a cosa serve e di chi è.

I mobili qui sotto si disegnano con il dietro a z=0, centrati su x=0 e girati verso +Z;
Stanza.posa() li porta contro il muro giusto. Gli oggetti sparsi (punti["oggetti"]) sono
veri Pickup: niente soprammobili finti, sui ripiani va solo roba che si può prendere.
"""
from __future__ import annotations

import math

from arredo_interni import tavolo
from edifici_paese import pile_di_libri, ripiani, scaffale
from kit_casa import House
from lowpoly import Mesh, by_normal


def armadio(m: Mesh, col: Mesh, w: float = 1.2, h: float = 1.95, mat: str = "noce") -> None:
	"""Armadio a due ante con la cornice in cima e i piedi torniti."""
	d = 0.55
	m.box((-w / 2, 0.1, 0.0), (w / 2, h - 0.1, d), by_normal(mat, "legno_scuro"))
	m.box((-w / 2 - 0.05, h - 0.1, 0.0), (w / 2 + 0.05, h, d + 0.05), "legno_scuro")
	m.box((-w / 2 - 0.02, 0.1, 0.0), (w / 2 + 0.02, 0.2, d + 0.03), "legno_scuro")
	for sx in (-1, 1):
		for z in (0.07, d - 0.07):
			m.prism_y((sx * (w / 2 - 0.08), 0, z), 0.05, 6, 0.0, 0.1, "legno_scuro")
		x0, x1 = sorted((sx * 0.015, sx * (w / 2 - 0.04)))
		m.box((x0, 0.24, d), (x1, h - 0.15, d + 0.02), mat)
		for y0, y1 in ((0.32, h * 0.48), (h * 0.54, h - 0.24)):
			m.box((x0 + 0.07, y0, d + 0.02), (x1 - 0.07, y1, d + 0.035), "legno")
		m.box((sx * 0.05 - 0.012, h * 0.48, d + 0.02), (sx * 0.05 + 0.012, h * 0.54, d + 0.05), "ottone")
	col.box((-w / 2, 0.0, 0.0), (w / 2, h, d + 0.03), "legno")


def banco_lavoro(m: Mesh, col: Mesh, w: float = 1.8, d: float = 0.6, h: float = 0.86) -> None:
	"""Tavolo da lavoro contro il muro: piano spesso, gambe quadrate, ripiano basso."""
	m.box((-w / 2, h - 0.07, 0.0), (w / 2, h, d), "legno")
	for sx in (-1, 1):
		for z in (0.06, d - 0.06):
			m.box((sx * (w / 2 - 0.08) - 0.045, 0, z - 0.045), (sx * (w / 2 - 0.08) + 0.045, h - 0.07, z + 0.045), "legno_scuro")
	m.box((-w / 2 + 0.06, 0.2, 0.05), (w / 2 - 0.06, 0.24, d - 0.05), "legno_scuro")
	col.box((-w / 2, 0.0, 0.0), (w / 2, h, d), "legno")


def poltrona(m: Mesh, col: Mesh, w: float = 0.8, mat: str = "rosso_scuri") -> None:
	"""Poltrona imbottita (o divano, se è larga)."""
	d = 0.8
	for sx in (-1, 1):
		x0, x1 = sorted((sx * w / 2, sx * (w / 2 - 0.15)))
		m.box((x0, 0.08, 0.06), (x1, 0.62, d), mat)
		m.box((x0 - 0.01, 0.62, 0.06), (x1 + 0.01, 0.66, d + 0.01), "legno_scuro")
		for z in (0.12, d - 0.08):
			m.box((sx * (w / 2 - 0.07) - 0.03, 0, z - 0.03), (sx * (w / 2 - 0.07) + 0.03, 0.08, z + 0.03), "legno_scuro")
	m.box((-w / 2 + 0.15, 0.08, 0.06), (w / 2 - 0.15, 0.32, d - 0.02), mat)
	seats = max(1, round((w - 0.3) / 0.6))
	step = (w - 0.3) / seats
	for k in range(seats):
		x = -w / 2 + 0.15 + k * step
		m.box((x + 0.01, 0.32, 0.22), (x + step - 0.01, 0.45, d), "crema")
	# lo schienale, un po' inclinato
	m.extrude([(-w / 2, 0.08, 0.0), (-w / 2, 0.08, 0.16), (-w / 2, 0.45, 0.24), (-w / 2, 1.0, 0.14), (-w / 2, 1.0, 0.0)], (w, 0, 0), mat)
	col.box((-w / 2, 0.0, 0.0), (w / 2, 0.45, d), "legno")
	col.box((-w / 2, 0.45, 0.0), (w / 2, 1.0, 0.2), "legno")


def inginocchiatoio(m: Mesh, col: Mesh) -> None:
	"""L'inginocchiatoio della canonica, con il crocifisso appeso sopra."""
	w = 0.6
	m.box((-w / 2, 0.0, 0.2), (w / 2, 0.16, 0.72), "legno_scuro")
	m.box((-w / 2 + 0.04, 0.16, 0.42), (w / 2 - 0.04, 0.22, 0.7), "rosso_scuri")
	for sx in (-1, 1):
		x0, x1 = sorted((sx * w / 2, sx * (w / 2 - 0.05)))
		m.box((x0, 0.0, 0.08), (x1, 0.85, 0.24), "noce")
	m.box((-w / 2 + 0.05, 0.16, 0.1), (w / 2 - 0.05, 0.85, 0.14), "noce")
	m.box((-w / 2 - 0.03, 0.85, 0.03), (w / 2 + 0.03, 0.89, 0.33), "noce")
	m.box((-0.025, 1.45, 0.0), (0.025, 1.95, 0.04), "legno_scuro")
	m.box((-0.15, 1.74, 0.0), (0.15, 1.79, 0.04), "legno_scuro")
	col.box((-w / 2, 0.0, 0.0), (w / 2, 0.89, 0.72), "legno")


def ingranditore(m: Mesh, h: float = 0.86) -> None:
	"""L'ingranditore per stampare le foto, avvitato al banco (a quota h)."""
	m.box((-0.2, h, 0.1), (0.2, h + 0.03, 0.52), "crema")
	m.prism_y((0.0, 0, 0.17), 0.022, 6, h + 0.03, h + 0.72, "acciaio")
	m.box((-0.03, h + 0.5, 0.15), (0.03, h + 0.56, 0.34), "nero")
	m.prism_y((0.0, 0, 0.36), 0.09, 8, h + 0.46, h + 0.72, "nero")
	m.prism_y((0.0, 0, 0.36), 0.045, 8, h + 0.34, h + 0.46, "acciaio_scuro")


def vasca_sviluppo(m: Mesh, col: Mesh, w: float = 1.3) -> None:
	"""La vasca di zinco per lavare le stampe, con il rubinetto."""
	d, h = 0.6, 0.82
	m.box((-w / 2, h - 0.24, 0.0), (w / 2, h - 0.2, d), "acciaio")
	for sx in (-1, 1):
		x0, x1 = sorted((sx * w / 2, sx * (w / 2 - 0.04)))
		m.box((x0, h - 0.2, 0.0), (x1, h, d), "acciaio")
		for z in (0.05, d - 0.05):
			m.box((sx * (w / 2 - 0.05) - 0.03, 0, z - 0.03), (sx * (w / 2 - 0.05) + 0.03, h - 0.24, z + 0.03), "legno_scuro")
	m.box((-w / 2 + 0.04, h - 0.2, 0.0), (w / 2 - 0.04, h, 0.04), "acciaio")
	m.box((-w / 2 + 0.04, h - 0.2, d - 0.04), (w / 2 - 0.04, h, d), "acciaio")
	m.box((-w / 2 + 0.04, h - 0.2, 0.04), (w / 2 - 0.04, h - 0.12, d - 0.04), "acqua")
	m.box((-0.03, h, 0.0), (0.03, h + 0.24, 0.05), "ottone")
	m.box((-0.02, h + 0.2, 0.05), (0.02, h + 0.24, 0.2), "ottone")
	col.box((-w / 2, 0.0, 0.0), (w / 2, h, d), "legno")


def specchiera(m: Mesh, col: Mesh) -> None:
	"""Lo specchio lungo in piedi, nella sua cornice."""
	m.box((-0.3, 0.1, 0.1), (0.3, 1.75, 0.15), "noce")
	m.box((-0.25, 0.16, 0.15), (0.25, 1.69, 0.16), "acciaio")
	for sx in (-1, 1):
		x0, x1 = sorted((sx * 0.3, sx * 0.35))
		m.box((x0, 0.0, 0.0), (x1, 1.0, 0.08), "legno_scuro")
		m.box((x0, 0.0, 0.0), (x1, 0.06, 0.45), "legno_scuro")
		m.box((x0, 0.92, 0.0), (x1, 1.0, 0.15), "legno_scuro")
	col.box((-0.35, 0.0, 0.0), (0.35, 1.75, 0.3), "legno")


def tappeto(m: Mesh, w: float, d: float, mat: str = "rosso_scuri") -> None:
	"""Tappeto di lana spesso, con il bordo più scuro (il pavimento sta a 4 cm)."""
	m.box((-w / 2, 0.0, 0.0), (w / 2, 0.055, d), "noce")
	m.box((-w / 2 + 0.1, 0.055, 0.1), (w / 2 - 0.1, 0.065, d - 0.1), mat)


class Stanza:
	"""Una stanza di House.vani dove posare i mobili. `s` è il verso (±X) del muro libero,
	quello lontano dalla scala: le case specchiate si arredano con le stesse parole."""

	def __init__(self, house: House, extra: Mesh, col: Mesh, name: str) -> None:
		v = house.vani[name]
		self.house, self.m, self.col = house, extra, col
		self.x0, self.x1, self.z0, self.z1, self.y = v["x0"], v["x1"], v["z0"], v["z1"], v["y0"]
		self.s = -house.st.stair_side
		self.oggetti = house.punti.setdefault("oggetti", [])

	def libero(self, d: float = 0.0) -> float:
		"""x a distanza `d` dal muro libero, verso l'interno."""
		return (self.x1 if self.s > 0 else self.x0) - self.s * d

	def chiuso(self, d: float = 0.0) -> float:
		"""x a distanza `d` dal muro opposto, verso l'interno."""
		return (self.x0 if self.s > 0 else self.x1) + self.s * d

	def posa(self, fn, x: float, z: float, giro: float, *args, **kw):
		"""Disegna un mobile con il dietro in (x, z), girato di `giro` gradi (0 = guarda +Z,
		90 = +X). Restituisce la funzione che porta i suoi punti locali nella casa."""
		vm, cm = Mesh(), Mesh()
		if "col" in fn.__code__.co_varnames[:fn.__code__.co_argcount]:
			fn(vm, cm, *args, **kw)
		else:
			fn(vm, *args, **kw)
		c, n = round(math.cos(math.radians(giro))), round(math.sin(math.radians(giro)))
		move = (lambda p: (x + p[0] * c + p[2] * n, self.y + p[1], z - p[0] * n + p[2] * c))
		self.m.faces += vm.transformed(move).faces
		self.col.faces += cm.transformed(move).faces
		return move

	def al_fondo(self, fn, x: float, *args, **kw):
		return self.posa(fn, x, self.z0, 0, *args, **kw)

	def al_libero(self, fn, z: float, *args, **kw):
		return self.posa(fn, self.libero(), z, -90 * self.s, *args, **kw)

	def al_chiuso(self, fn, z: float, *args, **kw):
		return self.posa(fn, self.chiuso(), z, 90 * self.s, *args, **kw)

	def al_tramezzo(self, fn, x: float, *args, **kw):
		return self.posa(fn, x, self.z1, 180, *args, **kw)

	def oggetto(self, move, kind: str, x: float, y: float, z: float, yaw: float = 0.0) -> None:
		"""Un oggetto vero su un mobile già posato (coordinate del mobile)."""
		px, py, pz = move((x, y, z))
		self.oggetti.append((kind, px, py, pz, yaw))

	def a_terra(self, kind: str, x: float, z: float, yaw: float = 0.0) -> None:
		self.oggetti.append((kind, x, self.y + 0.04, z, yaw))

	def libri(self, move, w: float, h: float = 1.9, kinds: tuple = ("libro", "libro_vecchio")) -> None:
		"""Pile di libri veri sui ripiani di uno scaffale largo w già posato."""
		n = int((w - 0.3) / 0.38)
		o, f = move((0.0, 0.0, 0.0)), move((0.0, 0.0, 1.0))
		yaw = math.atan2(f[0] - o[0], f[2] - o[2])
		for j, sy in enumerate(ripiani(h)):
			for i in range(n):
				if (i * 3 + j * 2) % 5 == 0:
					continue
				px, py, pz = move((-w / 2 + 0.25 + i * (w - 0.5) / max(1, n - 1), sy, 0.19))
				pile_di_libri(self.oggetti, px, py, pz, yaw, 1 + (i + j) % 3, i + j, None, kinds)

	def riempi(self, move, w: float, piani: dict, h: float = 1.9, passo: float = 0.3) -> None:
		"""Mette in fila gli oggetti sui ripiani di uno scaffale largo w: piani = {ripiano: [tipi]}."""
		alt = ripiani(h)
		for k, kinds in piani.items():
			n = len(kinds)
			for i, kind in enumerate(kinds):
				self.oggetto(move, kind, (i - (n - 1) / 2) * min(passo, (w - 0.3) / max(1, n)), alt[k], 0.2)


def scaffale_vuoto(m: Mesh, col: Mesh, w: float = 1.6, h: float = 1.9) -> None:
	scaffale(m, col, -w / 2, w / 2, 0.0, 1, h=h)


# Una stanza per funzione --------------------------------------------------------------

def dispensa_ernesto(r: Stanza) -> None:
	"""La dispensa di Ines e Ernesto: scaffali per la roba dell'orto, il banco dei salumi."""
	a = r.al_fondo(scaffale_vuoto, r.libero(1.3), 1.9)
	r.riempi(a, 1.9, {0: ["zucca", "zucca", "cavolo"], 1: ["patata", "patata", "cipolla", "cipolla"], 2: ["formaggio", "formaggio", "pane"], 3: ["vino", "vino"]}, passo=0.4)
	b = r.al_fondo(scaffale_vuoto, r.chiuso(1.3), 1.9)
	r.riempi(b, 1.9, {0: ["secchio"], 1: ["carota", "carota", "patata"], 2: ["mela", "mela", "castagna", "castagna"]}, passo=0.4)
	t = r.al_libero(banco_lavoro, (r.z0 + r.z1) / 2 + 0.35, 1.7)
	r.oggetto(t, "salame", -0.35, 0.86, 0.3)
	r.oggetto(t, "coltello", 0.2, 0.86, 0.3, 20)
	r.oggetto(t, "corda", 0.6, 0.86, 0.3)
	r.a_terra("damigiana", r.chiuso(0.45), r.z1 - 0.9)
	r.a_terra("cassa", r.chiuso(0.5), r.z1 - 1.75, 90)


def camera_michele(r: Stanza) -> None:
	"""La stanzetta di Michele: il banchetto sotto la finestra e lo scaffale basso dei tesori."""
	t = r.al_fondo(banco_lavoro, r.libero(3.35), 1.0, 0.5, 0.7)
	r.oggetto(t, "zanna_di_cinghiale", -0.3, 0.7, 0.2)
	r.oggetto(t, "castagna", 0.0, 0.7, 0.2)
	s = r.al_tramezzo(scaffale_vuoto, r.libero(1.0), 1.2, 1.1)
	r.riempi(s, 1.2, {0: ["libro"], 1: ["castagna", "castagna"], 2: ["quaderno", "campanaccio"]}, h=1.1)


def tinello_rosa(r: Stanza) -> None:
	"""Il tinello buono di Rosa: divano, poltrona, la tavola da ricamo, la vetrina."""
	mid = (r.z0 + r.z1) / 2
	r.posa(tappeto, r.libero(3.0), mid - 0.95, 0, 3.0, 1.9)
	r.al_fondo(poltrona, r.libero(3.75), 1.7)
	r.al_libero(poltrona, mid + 1.0, 0.8)
	tavolo(r.m, r.col, r.libero(3.0), mid + 0.05, 0.5, 0.35, 0.45)
	r.al_chiuso(armadio, mid - 0.4, 1.3, 1.9)
	r.oggetti.append(("vaso_lavanda", r.libero(3.0), 0.45, mid + 0.05, 0.0))
	r.oggetti.append(("libro", r.libero(2.7), 0.45, mid + 0.05, 0.3))
	r.al_tramezzo(armadio, r.libero(3.0), 0.9, 1.3)


def guardaroba_rosa(r: Stanza) -> None:
	"""Il guardaroba: due armadi, lo specchio, il tavolo da cucito sotto la finestra."""
	mid = (r.z0 + r.z1) / 2
	r.al_libero(armadio, mid - 0.3, 1.5, 2.0)
	t = r.al_fondo(banco_lavoro, r.libero(2.2), 1.2, 0.55, 0.78)
	r.a_terra("sgabello", r.libero(2.2), r.z0 + 0.9)
	r.oggetto(t, "vaso_lavanda", 0.4, 0.78, 0.15)
	r.oggetto(t, "candela", -0.4, 0.78, 0.15)
	r.al_fondo(armadio, r.libero(3.65), 1.2, 2.0)
	r.al_tramezzo(specchiera, r.libero(1.3))


def studio_livio(r: Stanza) -> None:
	"""Lo studio del parroco: scrivania, due librerie, l'inginocchiatoio col crocifisso."""
	mid = (r.z0 + r.z1) / 2
	r.posa(tappeto, r.libero(2.0), mid - 0.6, 0, 1.8, 1.6, "verde_scuri")
	t = r.al_libero(banco_lavoro, mid + 0.1, 1.6, 0.75, 0.78)
	r.a_terra("sedia", r.libero(1.15), mid + 0.1, 90)
	r.oggetto(t, "breviario", 0.0, 0.78, 0.42)
	r.oggetto(t, "fogli", 0.4, 0.78, 0.4)
	r.oggetto(t, "calamaio", -0.35, 0.78, 0.2)
	r.oggetto(t, "candela", -0.6, 0.78, 0.25)
	r.libri(r.al_fondo(scaffale_vuoto, r.libero(3.85), 1.9), 1.9, kinds=("libro_vecchio", "libro_vecchio", "libro"))
	r.libri(r.al_chiuso(scaffale_vuoto, mid - 0.2, 1.9), 1.9, kinds=("libro_vecchio", "libro"))
	r.al_tramezzo(inginocchiatoio, r.libero(2.6))
	r.al_tramezzo(armadio, r.libero(0.9), 1.1, 1.9)


def ripostiglio_livio(r: Stanza) -> None:
	"""Il ripostiglio della canonica: paramenti nell'armadio, vino da messa sullo scaffale."""
	mid = (r.z0 + r.z1) / 2
	r.al_libero(armadio, mid, 1.4, 2.0)
	s = r.al_fondo(scaffale_vuoto, r.chiuso(1.7), 1.4)
	r.riempi(s, 1.4, {1: ["vino", "vino", "vino"], 2: ["lanterna"]})
	r.a_terra("cassa", r.libero(1.7), r.z0 + 0.4)


def camera_oscura(r: Stanza) -> None:
	"""La camera oscura di Giulia: ingranditore e vasca di lavaggio, tenda pesante a lato."""
	mid = (r.z0 + r.z1) / 2
	t = r.al_libero(banco_lavoro, mid - 0.2, 2.0)
	r.posa(ingranditore, r.libero(), mid - 0.6, -90 * r.s)
	r.al_fondo(vasca_sviluppo, r.libero(2.1))
	s = r.al_fondo(scaffale_vuoto, r.chiuso(1.3), 1.8)
	r.riempi(s, 1.8, {0: ["secchio"], 2: ["torcia"]})
	r.a_terra("sgabello", r.libero(1.05), mid - 0.2)
	r.oggetto(t, "fogli", -0.6, 0.86, 0.3)
	c = r.al_chiuso(banco_lavoro, mid + 0.5, 1.3)
	r.oggetto(c, "libro", -0.3, 0.86, 0.3)
	r.oggetto(c, "scodella", 0.2, 0.86, 0.3)


def ripostiglio_giulia(r: Stanza) -> None:
	"""Il ripostiglio di Giulia: attrezzi da montagna e quelli del cantiere del nonno."""
	s = r.al_libero(scaffale_vuoto, r.z1 - 0.85, 1.6)
	r.riempi(s, 1.6, {0: ["secchio"], 1: ["borraccia", "torcia"], 2: ["corda"]}, passo=0.45)
	r.al_fondo(armadio, r.libero(1.25), 1.1, 1.95, "legno_chiaro")


def dispensa_ottavio(r: Stanza) -> None:
	"""La stanza delle tome: scaffali per la stagionatura e il banco dove si lavora il latte."""
	mid = (r.z0 + r.z1) / 2
	for x in (r.libero(1.3), r.libero(3.5)):
		a = r.al_fondo(scaffale_vuoto, x, 2.0)
		r.riempi(a, 2.0, {0: ["formaggio"] * 3, 1: ["formaggio"] * 4, 2: ["formaggio"] * 3}, passo=0.42)
	t = r.al_libero(banco_lavoro, mid + 0.35, 1.6)
	r.oggetto(t, "latte", -0.4, 0.86, 0.3)
	r.oggetto(t, "latte", -0.2, 0.86, 0.3)
	r.oggetto(t, "formaggio", 0.3, 0.86, 0.3)
	r.a_terra("secchio", r.chiuso(0.4), r.z0 + 0.5)
	r.a_terra("sacco", r.chiuso(0.5), r.z1 - 1.2, 90)


def ripostiglio_ottavio(r: Stanza) -> None:
	s = r.al_libero(scaffale_vuoto, r.z1 - 0.85, 1.6)
	r.riempi(s, 1.6, {0: ["secchio"], 1: ["lanterna", "borraccia"], 2: ["corda", "campanaccio"]}, passo=0.5)
	r.al_fondo(armadio, r.libero(1.5), 1.2, 1.9, "legno_vecchio")


def cucina_rotta(r: Stanza) -> None:
	"""La cucina che la zia non usava più: un banco storto, l'armadio con l'anta mangiata."""
	t = r.al_libero(banco_lavoro, (r.z0 + r.z1) / 2, 1.8)
	r.oggetto(t, "pentola", -0.5, 0.86, 0.3)
	r.oggetto(t, "scodella", 0.3, 0.86, 0.3)
	r.oggetto(t, "piatto", 0.6, 0.86, 0.3)
	r.al_fondo(armadio, r.chiuso(1.2), 1.2, 1.85, "legno_vecchio")
	r.al_fondo(scaffale_vuoto, r.libero(1.6), 1.6, 1.6)


def soffitta_zia(r: Stanza) -> None:
	r.al_libero(armadio, r.z1 - 0.8, 1.3, 1.8, "legno_vecchio")
	r.al_fondo(scaffale_vuoto, r.libero(1.8), 1.2, 1.3)


def sacrestia(house: House, extra: Mesh, col: Mesh) -> None:
	"""La sacrestia dietro l'altare: l'armadio dei paramenti, il banco con il vino da messa e
	le candele di scorta, i registri dei battesimi."""
	r = Stanza(house, extra, col, "sacrestia")
	r.posa(armadio, r.x0, (r.z0 + r.z1) / 2, 90, 1.6, 2.0)
	t = r.al_fondo(banco_lavoro, -0.6, 1.8, 0.6, 0.9)
	for k in range(3):
		r.oggetto(t, "candela", -0.7 + k * 0.2, 0.9, 0.2)
	r.oggetto(t, "vino", 0.1, 0.9, 0.2)
	r.oggetto(t, "vino", 0.25, 0.9, 0.2)
	r.oggetto(t, "breviario", 0.6, 0.9, 0.35)
	s = r.al_fondo(scaffale_vuoto, 1.6, 1.5)
	r.libri(s, 1.5, kinds=("libro_vecchio",))
	# il cassetto tra il banco e i registri: dentro c'è la pistola (HomeGuns)
	house.contenitori.append({"kind": "comodino", "pos": (0.58, r.y, r.z0 + 0.22), "rot": 0.0, "name": "Cassetto della sacrestia", "owner": "don_livio"})
	# davanti al banco, in piedi, girato verso il muro di fondo: qui Don Livio pesa le bustine
	# il lunedì notte (postazione "bustine"; prima lo faceva in mezzo alla navata)
	house.punti.setdefault("postazioni", []).append(("bustine", -0.6, r.y, r.z0 + 1.05, 0.0))


def studio_maestra(r: Stanza) -> None:
	"""Lo studio di Chiara: la scrivania sotto la finestra e libri fino al soffitto."""
	mid = (r.z0 + r.z1) / 2
	t = r.al_fondo(banco_lavoro, r.libero(3.35), 1.5, 0.65, 0.78)
	r.a_terra("sedia", r.libero(3.35), r.z0 + 1.0, math.pi)
	r.oggetto(t, "quaderno", 0.3, 0.78, 0.35)
	r.oggetto(t, "fogli", -0.3, 0.78, 0.35)
	r.oggetto(t, "candela", 0.6, 0.78, 0.2)
	r.libri(r.al_libero(scaffale_vuoto, mid - 0.2, 2.2), 2.2)
	r.libri(r.al_fondo(scaffale_vuoto, r.chiuso(1.3), 1.8), 1.8)
	r.posa(poltrona, r.libero(1.2), r.z1, 180, 0.8, "azzurro")


def ripostiglio_maestra(r: Stanza) -> None:
	r.al_libero(armadio, r.z1 - 0.9, 1.3, 1.9, "legno_chiaro")
	t = r.al_fondo(banco_lavoro, r.libero(3.2), 1.2, 0.5, 0.78)
	r.oggetto(t, "vaso_lavanda", 0.3, 0.78, 0.2)
	r.oggetto(t, "libro", -0.2, 0.78, 0.25)


STANZE = {
	"casa_maestra": {"dietro": studio_maestra, "retro": ripostiglio_maestra},
	"casa_ernesto": {"dietro": dispensa_ernesto, "retro": camera_michele},
	"casa_rosa": {"dietro": tinello_rosa, "retro": guardaroba_rosa},
	"casa_don_livio": {"dietro": studio_livio, "retro": ripostiglio_livio},
	"casa_giulia": {"dietro": camera_oscura, "retro": ripostiglio_giulia},
	"casa_ottavio": {"dietro": dispensa_ottavio, "retro": ripostiglio_ottavio},
	"casa_giocatore": {"dietro": cucina_rotta, "retro": soffitta_zia},
}


def arreda_dietro(name: str, house: House, extra: Mesh, col: Mesh) -> None:
	"""Arreda le stanze di dietro della casa `name` (dopo arreda_casa, che crea house.punti)."""
	for vano, fn in STANZE[name].items():
		fn(Stanza(house, extra, col, vano))
