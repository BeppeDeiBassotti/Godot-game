"""Gli edifici arrivati con i nuovi abitanti (release 0.7, scheda 14 sezione 2).

Municipio con la scuoletta, negozio della Pina, caserma con la cella, casa del medico con
l'ambulatorio, casa della maestra e baita del margaro. Stesso kit delle altre case
(`kit_casa.py`): ogni edificio è visitabile, ha il bagno e almeno un ingresso alternativo
(la finestra che si apre). Le botteghe hanno l'appartamento al piano di sopra
(`arreda_sopra`), così il piano terra resta libero per il mestiere.

Li chiama `genera_case.py` (modelli) e `genera_paese.py` (posizioni, porte, luoghi).
Convenzioni come nel kit: davanti = +Z, yaw 0 = chi sta lì guarda verso −Z.
"""
from __future__ import annotations

import math

from arredo_interni import catino, fornello, gabinetto, latrina, vano_latrina, lavello, giacigli, letto, oggetto, ostacolo, panca, stufa, tavolata, tavolo
from kit_casa import FLOOR_T, PT, UP, House, Opening, Style, _slots
from lowpoly import Mesh, by_normal

# I colori della bandiera, piccoli come vuole la regola dei caldi (docs/STILE.md)
TRICOLORE = ("verde_scuri", "bianco", "geranio")


# --- Pezzi comuni ---------------------------------------------------------------
def _sopra(fn, house: House, extra: Mesh, col: Mesh, *args):
	"""Disegna un mobile pensato per il piano terra e lo alza al piano di sopra.
	Restituisce quello che restituisce il mobile."""
	vm, cm = Mesh(), Mesh()
	out = fn(vm, cm, *args)
	y = house.st.h_ground
	extra.add_mesh(vm, (0.0, y, 0.0))
	col.add_mesh(cm, (0.0, y, 0.0))
	return out


## Segnaposto del luogo per postazioni e sedili dell'appartamento di sopra (arreda_sopra):
## genera_paese.py lo cambia nella casa di chi ci abita (casa_pina, casa_aldo...), o nella
## bottega stessa se lì non abita ancora nessuno.
CASA_SOPRA = "@casa"


def arreda_sopra(house: House, extra: Mesh, col: Mesh) -> dict:
	"""L'appartamento al piano di sopra di una bottega: letto, lavabo e gabinetto come nelle
	altre case, più la cucina con il lavello e un tavolino. Il piano terra lo arreda chi
	chiama (aula, negozio, ufficio, ambulatorio). Restituisce i punti come arreda_casa()."""
	st = house.st
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	y = st.h_ground
	a = st.stair_side  # lato della scala
	s = -a  # lato libero
	sx0, sx1 = house.stair_x()
	sz0, sz1 = house.stair_range()
	door_x = -W / 2 + st.door_s * W
	punti: dict = {
		"ingresso": (door_x, 0.0, D / 2 + 1.2),
		"dentro": (door_x, 0.0, zi - 1.2),
		"sedili": [],
		"postazioni": [],
	}
	# letto contro il muro di fondo, dal lato libero (come nelle case dei cinque)
	bx1 = s * xi
	bx0 = bx1 - s * 1.0
	lo, hi = sorted((bx0, bx1))
	punti["postazioni"].extend(letto(extra, col, lo, hi, -zi + 0.06, -zi + 2.0, y))
	punti["letto"] = ((lo + hi) / 2 - s * 0.9, y, -zi + 1.0)
	house.contenitori.append({"kind": "baule", "pos": ((lo + hi) / 2, y, -zi + 2.45), "rot": 0.0})
	house.contenitori.append({"kind": "comodino", "pos": (s * (xi - 1.32), y, -zi + 0.22), "rot": 0.0})
	# lavabo e gabinetto contro il muro laterale libero
	wash_z = min(1.1, zi - 0.8)
	ogg = punti.setdefault("oggetti", [])
	punti["postazioni"].append(catino(extra, col, s * xi, y, wash_z, -s, ogg))
	wc = gabinetto(extra, col, s * xi, y, wash_z + 0.95, -s, ogg)
	punti["postazioni"].append(wc)
	punti["luce_bagno"] = (s * xi - s * 0.45, y + 1.75, wash_z + 0.95 - 0.32)
	house.mobili.append({"activity": "gabinetto", "name": "Gabinetto", "pos": (wc[1], wc[2], wc[3]), "size": (0.42, 0.45, 0.42)})
	# cucina contro il muro di fondo dal lato della scala, oltre la colonna della scala:
	# chi arriva in cima (davanti alla scala, verso il fondo) ha un corridoio libero
	inner = sx1 if a < 0 else sx0  # bordo della colonna della scala verso la stanza
	sink_x = inner + s * 0.6
	sotto: list = []  # gli oggetti dei mobili disegnati al piano terra e alzati da _sopra
	_sopra(lavello, house, extra, col, sink_x, -zi, 1, sotto)
	punti["acqua"] = (sink_x, y, -zi + 1.0)
	f0, f1 = sorted((inner + s * 1.15, inner + s * 2.15))
	cucina = _sopra(fornello, house, extra, col, f0, f1, -zi, sotto)
	ogg.extend((k, ox, oy + y, oz, *rest) for k, ox, oy, oz, *rest in sotto)
	punti["postazioni"].append(("cucina", cucina[0], y, cucina[2], cucina[3]))
	fx = inner + s * 2.55
	house.contenitori.append({"kind": "frigo", "pos": (fx, y, -zi + 0.32), "rot": 0.0})
	# tavolino con due panche in mezzo alla stanza, verso il davanti
	mid = (inner + s * xi) / 2
	seats = _sopra(tavolata, house, extra, col, mid, min(0.9, sz1 - 1.6), 0.5)
	punti["sedili"] = [(sx, y, sz, yaw) for sx, _sy, sz, yaw in seats]
	# credenza contro il muro davanti, accanto al buco della scala
	house.contenitori.append({"kind": "credenza", "pos": (inner + s * 0.8, y, zi - 0.24), "rot": math.pi})
	# piede e cima della scala, per i NavigationLink3D degli NPC
	punti["scala_giu"] = ((sx0 + sx1) / 2, 0.0, sz1 + 0.4)
	punti["scala_su"] = ((sx0 + sx1) / 2, y, sz0 - 0.4)
	# tutto quello che sta di sopra è della casa di chi ci abita, non della bottega: il luogo
	# lo sceglie genera_paese.py (casa_di), qui solo il segnaposto
	punti["postazioni"] = [(*p, CASA_SOPRA) for p in punti["postazioni"]]
	punti["sedili"] = [(*p, CASA_SOPRA) for p in punti["sedili"]]
	return punti


def arreda_appartamento(house: House, extra: Mesh, col: Mesh) -> dict:
	"""Come arreda_sopra(), per le botteghe e gli uffici con la pianta a stanze: di sopra la
	stanza grande davanti è cucina e soggiorno, quella dietro la camera, il bagno ha la sua
	porta. La scala è chiusa (Style.scala_chiusa): sotto è di tutti, sopra è casa."""
	st = house.st
	W, D, t, y = st.width, st.depth, st.wall_t, st.h_ground
	xi, zi = W / 2 - t, D / 2 - t
	s = -st.stair_side  # verso il muro libero
	free = s * xi
	sx0, sx1 = house.stair_x()
	sz0, sz1 = house.stair_range()
	xs = sx1 if s > 0 else sx0
	door_x = -W / 2 + st.door_s * W
	v = house.vani
	ogg: list = []
	post: list = []
	punti: dict = {
		"ingresso": (door_x, 0.0, D / 2 + 1.2), "dentro": (door_x, 0.0, zi - 1.2), "oggetti": ogg,
		"scala_giu": ((sx0 + sx1) / 2, 0.0, sz1 + 0.4), "scala_su": ((sx0 + sx1) / 2, y, sz0 - 0.5),
	}
	# la camera, dietro: il letto contro il muro libero, il comodino, il baule verso la porta
	r = v["retro"]
	lo, hi = sorted((free, free - s * 1.0))
	post.extend(letto(extra, col, lo, hi, -zi + 0.06, -zi + 2.0, y))
	punti["letto"] = ((lo + hi) / 2 - s * 0.9, y, -zi + 1.0)
	house.contenitori.append({"kind": "baule", "pos": (free - s * 2.6, y, -zi + 0.28), "rot": 0.0})
	house.contenitori.append({"kind": "comodino", "pos": (free - s * 1.32, y, -zi + 0.22), "rot": 0.0})
	# il bagno: catino in fondo, gabinetto verso la porta
	b = v["bagno"]
	post.append(catino(extra, col, -free, y, b["z0"] + 0.6, s, ogg))
	wc = gabinetto(extra, col, -free, y, b["z1"] - 0.65, s, ogg)
	post.append(wc)
	punti["luce_bagno"] = (-free + s * 0.45, y + 1.75, b["z1"] - 0.97)
	house.mobili.append({"activity": "gabinetto", "name": "Gabinetto", "pos": wc[1:4], "size": (0.42, 0.45, 0.42)})
	# la cucina in fila contro il tramezzo, dal muro libero verso la porta: frigo, fuochi, lavello
	zk = v["camera"]["z0"]
	sotto: list = []  # gli oggetti dei mobili disegnati al piano terra e alzati da _sopra
	house.contenitori.append({"kind": "frigo", "pos": (free - s * 0.4, y, zk + 0.32), "rot": 0.0})
	f0, f1 = sorted((free - s * 0.85, free - s * 1.85))
	c = _sopra(fornello, house, extra, col, f0, f1, zk, sotto)
	post.append(("cucina", c[0], y, c[2], c[3]))
	sink_x = free - s * 2.45
	_sopra(lavello, house, extra, col, sink_x, zk, 1, sotto)
	punti["acqua"] = (sink_x, y, zk + 1.0)
	ogg.extend((k, ox, oy + y, oz, *rest) for k, ox, oy, oz, *rest in sotto)
	seats = _sopra(tavolata, house, extra, col, (xs + free) / 2 + s * 0.3, 2.3, 0.6)
	house.contenitori.append({"kind": "credenza", "pos": (xs + s * 1.2, y, zi - 0.24), "rot": math.pi})
	punti["postazioni"] = [(*p, CASA_SOPRA) for p in post]
	punti["sedili"] = [(sx, y, sz, yaw, CASA_SOPRA) for sx, _y, sz, yaw in seats]
	return punti


def scrivania(m: Mesh, col: Mesh, cx: float, cz: float, half_x: float = 0.35, half_z: float = 0.6, y: float = 0.0) -> None:
	"""Scrivania d'ufficio con i cassetti da un lato e il piano scuro."""
	h = 0.78
	m.box((cx - half_x, y + h - 0.05, cz - half_z), (cx + half_x, y + h, cz + half_z), by_normal("noce", "legno_scuro"))
	m.box((cx - half_x + 0.03, y, cz - half_z + 0.03), (cx + half_x - 0.03, y + h - 0.05, cz - half_z + 0.45), "legno_scuro")
	for k in range(3):
		yy = y + 0.12 + k * 0.2
		m.box((cx - half_x + 0.05, yy, cz - half_z + 0.45), (cx + half_x - 0.05, yy + 0.16, cz - half_z + 0.46), "noce")
	for sx in (-1, 1):
		m.box((cx + sx * (half_x - 0.05) - 0.03, y, cz + half_z - 0.08), (cx + sx * (half_x - 0.05) + 0.03, y + h - 0.05, cz + half_z - 0.02), "legno_scuro")
	col.box((cx - half_x, y, cz - half_z), (cx + half_x, y + h, cz + half_z), "legno")


def sedia(m: Mesh, col: Mesh, cx: float, cz: float, facing: tuple[float, float], y: float = 0.0) -> None:
	"""Sedia di legno con lo schienale; facing = verso dove guarda chi siede."""
	fx, fz = facing
	m.box((cx - 0.2, y + 0.42, cz - 0.2), (cx + 0.2, y + 0.46, cz + 0.2), "legno")
	for sx in (-1, 1):
		for sz in (-1, 1):
			m.box((cx + sx * 0.16 - 0.02, y, cz + sz * 0.16 - 0.02), (cx + sx * 0.16 + 0.02, y + 0.42, cz + sz * 0.16 + 0.02), "legno_scuro")
	bx, bz = cx - fx * 0.19, cz - fz * 0.19
	w = 0.2
	m.box((bx - (w if fz else 0.02), y + 0.46, bz - (w if fx else 0.02)), (bx + (w if fz else 0.02), y + 0.95, bz + (w if fx else 0.02)), "legno")
	col.box((cx - 0.2, y, cz - 0.2), (cx + 0.2, y + 0.46, cz + 0.2), "legno")


def carte(ogg: list, cx: float, y: float, cz: float, n: int = 3, seed: int = 0) -> None:
	"""Pila di fogli e cartelline su un piano: oggetti veri, uno sopra l'altro."""
	for k in range(max(1, n // 2)):
		oggetto(ogg, "fogli", cx + 0.02 * k, y + k * 0.032, cz - 0.015 * k, 0.2 * math.sin(seed + k * 1.7))


# I libri veri (genera_oggetti.py) e quanto è alto ognuno, per impilarli senza buchi.
LIBRI = {"libro": 0.04, "libro_vecchio": 0.05, "quaderno": 0.012, "breviario": 0.035}


def pile_di_libri(ogg: list, x: float, y: float, z: float, yaw: float, n: int, seed: int = 0, owner: str | None = None, kinds: tuple = ("libro", "libro_vecchio", "libro", "quaderno")) -> None:
	"""Una pila di n libri veri (fermi finché qualcuno non li prende), un po' storti."""
	for j in range(n):
		kind = kinds[(seed + j) % len(kinds)]
		oggetto(ogg, kind, x, y, z, yaw + 0.12 * ((seed * 3 + j) % 3 - 1), owner, True)
		y += LIBRI[kind] + 0.002


def scaffale(m: Mesh, col: Mesh, x0: float, x1: float, z_wall: float, facing: int, h: float = 1.9, y: float = 0.0) -> None:
	"""Scaffale a ripiani contro un muro di fondo o davanti (lungo X). facing: verso dove
	guarda (+1 = +Z). I ripiani sono vuoti, con la collisione solo su fianchi e ripiani:
	sopra ci vanno oggetti veri (oggetto(), alle altezze di ripiani())."""
	d = 0.38
	z0, z1 = sorted((z_wall, z_wall + facing * d))
	for x in (x0, x1 - 0.04):
		m.box((x, y, z0), (x + 0.04, y + h, z1), "legno_scuro")
		col.box((x, y, z0), (x + 0.04, y + h, z1), "legno")
	for k in range(5):
		sy = y + 0.08 + k * (h - 0.12) / 4
		m.box((x0, sy - 0.03, z0), (x1, sy, z1), "legno")
		col.box((x0, sy - 0.03, z0), (x1, sy, z1), "legno")


def ripiani(h: float = 1.9, y: float = 0.0) -> list[float]:
	"""Le altezze dei ripiani di scaffale() su cui si posa qualcosa (non quello in cima)."""
	return [y + 0.08 + k * (h - 0.12) / 4 for k in range(4)]


# La merce esposta sugli scaffali del negozio della Pina (oggetti veri, suoi, rubabili):
# un po' di tutto quello che vende, ripetuto finché i ripiani sono pieni.
MERCE_NEGOZIO = ["pane", "formaggio", "salame", "latte", "mela", "pera", "pomodoro", "uva", "patata", "carota",
	"cipolla", "vino", "torcia", "fiaccola", "mazzo_carte", "dama", "tombola", "borraccia"]


def scaffale_lato(m: Mesh, col: Mesh, x_wall: float, z0: float, z1: float, facing: int, **kw) -> None:
	"""Come scaffale(), ma contro un muro laterale (lungo Z). facing: +1 = guarda verso +X."""
	vm, cm = Mesh(), Mesh()
	scaffale(vm, cm, z0, z1, 0.0, 1, **kw)
	# lo scaffale disegnato lungo X a z=0 che guarda +Z diventa lungo Z a x=x_wall che guarda facing·X
	fn = (lambda p: (x_wall + facing * p[2], p[1], p[0]))
	for src, dst in ((vm, m), (cm, col)):
		for pts, name in src.transformed(fn).faces:
			# lo scambio di assi specchia: si inverte l'ordine dei vertici
			dst.faces.append((list(reversed(pts)) if facing > 0 else pts, name))


def libri_di_lato(ogg: list, x_wall: float, z0: float, z1: float, facing: int, h: float = 1.9, y: float = 0.0, owner: str | None = None) -> None:
	"""Pile di libri veri sui ripiani di scaffale_lato() (stessi estremi, muro e verso)."""
	n = max(1, int((z1 - z0 - 0.3) / 0.42))
	for j, sy in enumerate(ripiani(h, y)):
		for i in range(n):
			if (i * 3 + j * 2) % 5 == 0:
				continue  # qualche posto vuoto: libri in prestito da anni
			z = z0 + 0.3 + i * (z1 - z0 - 0.6) / max(1, n - 1)
			pile_di_libri(ogg, x_wall + facing * 0.19, sy, z, facing * math.pi / 2, 1 + (i + j) % 3, i + j, owner, ("libro", "libro_vecchio"))


def faldoni_di_lato(ogg: list, x_wall: float, z0: float, z1: float, facing: int) -> None:
	"""I faldoni dell'archivio: cartelline e registri veri sui ripiani di scaffale_lato()."""
	n = int((z1 - z0 - 0.3) / 0.5)
	for j, sy in enumerate(ripiani()):
		for i in range(n):
			z = z0 + 0.3 + i * (z1 - z0 - 0.6) / (n - 1)
			if (i + j) % 3 == 0:
				pile_di_libri(ogg, x_wall + facing * 0.19, sy, z, facing * math.pi / 2, 2, j, None, ("libro_vecchio",))
			elif (i + 2 * j) % 4:
				carte(ogg, x_wall + facing * 0.19, sy, z, 4, i)


def bandiera(m: Mesh, base: tuple, wall_n: tuple[float, float], length: float = 1.6) -> None:
	"""Asta inclinata che esce dal muro con il tricolore appeso."""
	bx, by, bz = base
	nx, nz = wall_n
	tip = (bx + nx * length * 0.75, by + length * 0.65, bz + nz * length * 0.75)
	mid = ((bx + tip[0]) / 2, (by + tip[1]) / 2, (bz + tip[2]) / 2)
	d = (tip[0] - bx, tip[1] - by, tip[2] - bz)
	ln = math.sqrt(sum(c * c for c in d))
	u = (d[0] / ln, d[1] / ln, d[2] / ln)
	side = (-nz, 0.0, nx)
	m.obox(mid, u, side, ln, 0.04, 0.04, "legno_scuro")
	m.box((bx - 0.08, by - 0.08, bz - 0.08), (bx + 0.08, by + 0.08, bz + 0.08), "ferro")
	# il drappo pende dalla punta, tre strisce in fila lungo l'asta
	for k, c in enumerate(TRICOLORE):
		f = 0.55 + 0.15 * k
		px, py, pz = bx + d[0] * f, by + d[1] * f - 0.35, bz + d[2] * f
		m.obox((px, py, pz), (nx, 0, nz), UP, 0.22, 0.7, 0.02, c)


def campanella(m: Mesh, col: Mesh, x: float, y: float, z: float) -> None:
	"""Campaniletto a vela sul colmo: due pilastrini, l'arco e la campanella."""
	for sx in (-1, 1):
		m.box((x + sx * 0.35 - 0.1, y, z - 0.12), (x + sx * 0.35 + 0.1, y + 0.9, z + 0.12), "pietra_chiara")
	m.box((x - 0.5, y + 0.9, z - 0.15), (x + 0.5, y + 1.05, z + 0.15), "pietra_chiara")
	m.frustum((x, 0, z), 0.42, 0.0, y + 1.05, y + 1.4, 4, "piode_scura", rot=math.pi / 4)
	m.lathe([(0.0, 0.0), (0.06, -0.02), (0.14, -0.2), (0.18, -0.32), (0.0, -0.32)], 8, "rame", center=(x, y + 0.85, z))
	col.box((x - 0.45, y, z - 0.12), (x + 0.45, y + 1.05, z + 0.12), "pietra")


def orologio(m: Mesh, x: float, y: float, z: float, r: float = 0.42) -> None:
	"""Quadrante dell'orologio sul timpano (guarda verso +Z): cornice, numeri e lancette."""
	m.obox((x, y, z + 0.02), (1, 0, 0), UP, 2 * r + 0.12, 2 * r + 0.12, 0.04, "pietra_chiara")
	m.obox((x, y, z + 0.045), (1, 0, 0), UP, 2 * r, 2 * r, 0.02, "bianco")
	m.obox((x, y, z + 0.045), (1, 1, 0), (-1, 1, 0), 1.41 * r, 1.41 * r, 0.02, "bianco")
	for k in range(12):
		ang = k * math.tau / 12
		m.obox((x + math.sin(ang) * r * 0.82, y + math.cos(ang) * r * 0.82, z + 0.06), (1, 0, 0), UP, 0.035, 0.035, 0.01, "nero")
	# le cinque meno dieci: ferme da anni
	m.obox((x - 0.03, y + r * 0.3, z + 0.07), (math.cos(1.4), math.sin(1.4), 0), (-math.sin(1.4), math.cos(1.4), 0), r * 0.7, 0.035, 0.01, "nero")
	m.obox((x + r * 0.2, y - r * 0.1, z + 0.075), (math.cos(-0.5), math.sin(-0.5), 0), (-math.sin(-0.5), math.cos(-0.5), 0), r * 0.45, 0.045, 0.01, "nero")


def targa(m: Mesh, x: float, y: float, z: float, w: float, h: float, board: str = "legno_scuro", rim: str = "legno") -> None:
	"""Tavola per un'insegna sulla facciata (+Z): il testo è un Label3D in genera_paese.py."""
	m.box((x - w / 2 - 0.04, y - h / 2 - 0.04, z), (x + w / 2 + 0.04, y + h / 2 + 0.04, z + 0.04), rim)
	m.box((x - w / 2, y - h / 2, z + 0.04), (x + w / 2, y + h / 2, z + 0.07), board)


def inferriata(m: Mesh, house: House) -> None:
	"""Sbarre di ferro davanti alle finestre del piano terra (non a quella che si apre)."""
	st = house.st
	hinges = [w["hinge"] for w in house.windows]
	stair_wall = "left" if st.stair_side < 0 else "right"
	for side, wall in house.walls.items():
		count = st.windows.get(side, 0)
		ds = st.door_s * st.width
		for s in _slots(wall.length, count, avoid=(ds - 0.9, ds + 0.9) if side == "front" else None):
			if side == stair_wall and house._under_stair(side, Opening(s - 0.4, s + 0.4, 1.0, 2.0)):
				continue  # lì la finestra non c'è: la toglie il kit per far posto alla scala
			mid = wall.point(s, 1.5, 0.12)
			if any(math.hypot(mid[0] - hx, mid[2] - hz) < 0.8 for hx, _hy, hz in hinges):
				continue  # la finestra che si apre resta libera: è l'ingresso alternativo
			for k in range(5):
				o = -0.32 + k * 0.16
				p = (mid[0] + wall.u[0] * o, 1.5, mid[2] + wall.u[2] * o)
				m.obox(p, UP, wall.u, 1.05, 0.03, 0.03, "ferro")
			for yy in (1.1, 1.9):
				m.obox((mid[0], yy, mid[2]), wall.u, UP, 0.8, 0.03, 0.03, "ferro")


# --- Gli edifici ---------------------------------------------------------------
# Punti del municipio usati anche dagli indizi (indizi_paese.py), in coordinate dell'edificio
AULA_X = 2.05  # il centro della lavagna e del banco di mezzo
BANCHI_Z = -2.75  # la fila dei banchi
SCRIVANIA_SINDACO = (-5.15, 2.6)


class Municipio(House):
	"""La pianta del Comune (16×12 m). Di sotto: atrio al centro, corridoio, ufficio del
	sindaco e sala del consiglio davanti; archivio, biblioteca, aula e bagno dietro. La scala
	per la casa del sindaco sta in un vano chiuso a sinistra, con la sua porta sulla facciata
	e una porta verso l'ufficio. Di sopra: cucina, salotto e studio davanti; bagno, camera,
	camera degli ospiti e guardaroba dietro."""

	def interni(self) -> None:
		st = self.st
		xi, zi = st.width / 2 - st.wall_t, st.depth / 2 - st.wall_t
		hg, top, ceil = st.h_ground, self.h_ridge, st.h_ground - FLOOR_T
		sz0, sz1 = self.stair_range()
		mat, upper = st.inner_mat, st.upper_inner_mat
		p = PT

		def vano(name: str, x0: float, x1: float, z0: float, z1: float, piano: int = 0) -> None:
			self.vani[name] = {"x0": x0, "x1": x1, "z0": z0, "z1": z1, "y0": hg * piano, "y1": top if piano else hg, "piano": piano}

		# --- piano terra: le stanze davanti (z > cf) e quelle dietro (z < cb), in mezzo il corridoio
		cf, cb = 0.7, -0.9
		vs = -xi + 1.05  # il muro del vano scala
		ux, ax = -2.6, 2.48  # i muri tra ufficio e atrio, tra atrio e sala
		self.tramezzo_z_porta(vs, vs + p, cb, zi, zi - 0.75, mat, "scala", 1)
		self.tramezzo_x(vs + p, ux + p, cf, cf + p, 0.0, ceil, [-3.6], mat, True, "ufficio", verso=1)
		self.tramezzo_x(ax, xi, cf, cf + p, 0.0, ceil, [3.6], mat, True, "sala", verso=1)
		self.tramezzo_z(ux, ux + p, cf + p, zi, 0.0, mat)
		self.tramezzo_z(ax, ax + p, cf + p, zi, 0.0, mat)
		b1, b2, b3 = -5.1, -1.3, 5.3  # i muri tra archivio, biblioteca, aula e bagno
		self.tramezzo_x(-xi, xi, cb - p, cb, 0.0, ceil, [-5.8, -3.14, -0.5, 6.1], mat, True, ["archivio", "biblioteca", "aula", "bagno_pubblico"])
		for bx in (b1, b2, b3):
			self.tramezzo_z(bx, bx + p, -zi, cb - p, 0.0, mat)
		vano("scala", -xi, vs, sz0, zi)
		vano("corridoio", vs + p, xi, cb, cf)
		vano("atrio", ux + p, ax, cf, zi)
		vano("ufficio", vs + p, ux, cf + p, zi)
		vano("sala", ax + p, xi, cf + p, zi)
		vano("archivio", -xi, b1, -zi, cb - p)
		vano("biblioteca", b1 + p, b2, -zi, cb - p)
		vano("aula", b2 + p, b3, -zi, cb - p)
		vano("bagno_pubblico", b3 + p, xi, -zi, cb - p)
		# --- di sopra: il corridoio davanti alla cima della scala, poi le stanze
		ux0 = self.stair_x()[1]
		uf, ub = sz0, sz0 - 1.35
		self.tramezzo_z(ux0, ux0 + p, uf, zi, hg, upper)
		self.tramezzo_x(ux0, xi, uf - p, uf, hg, top, [-5.8, -0.8, 4.6], upper, [False, True, True], ["cucina", "salotto", "studio"], tetto=True, verso=1)
		self.tramezzo_x(-xi, xi, ub - p, ub, hg, top, [-5.8, -4.1, 1.3, 5.5], upper, True, ["bagno", "camera", "ospiti", "guardaroba"], tetto=True)
		f1, f2 = -1.7, 3.6
		g1, g2, g3 = -5.1, 0.4, 4.6
		for wx in (f1, f2):
			self.tramezzo_z(wx, wx + p, uf, zi, hg, upper)
		for wx in (g1, g2, g3):
			self.tramezzo_z(wx, wx + p, -zi, ub - p, hg, upper)
		vano("pianerottolo", -xi, xi, ub, uf - p, 1)
		vano("cucina", ux0 + p, f1, uf, zi, 1)
		vano("salotto", f1 + p, f2, uf, zi, 1)
		vano("studio", f2 + p, xi, uf, zi, 1)
		vano("bagno", -xi, g1, -zi, ub - p, 1)
		vano("camera", g1 + p, g2, -zi, ub - p, 1)
		vano("ospiti", g2 + p, g3, -zi, ub - p, 1)
		vano("guardaroba", g3 + p, xi, -zi, ub - p, 1)


def _casa_del_sindaco(h: House, extra: Mesh, col: Mesh) -> dict:
	"""L'appartamento di Aldo sopra il Comune. Restituisce i punti come arreda_sopra()."""
	st, y = h.st, h.st.h_ground
	zi = st.depth / 2 - st.wall_t
	v = h.vani
	sx0, sx1 = h.stair_x()
	sz0, sz1 = h.stair_range()
	punti: dict = {
		"ingresso": (0.0, 0.0, st.depth / 2 + 1.2), "dentro": (0.0, 0.0, zi - 1.2),
		"scala_giu": ((sx0 + sx1) / 2, 0.0, sz1 + 0.4), "scala_su": ((sx0 + sx1) / 2, y, sz0 - 0.5),
	}
	post = []
	ogg = punti["oggetti"] = []
	# camera: il letto contro il muro in fondo, comodino e baule
	bx1 = v["camera"]["x1"] - 0.15
	post.extend(letto(extra, col, bx1 - 1.0, bx1, -zi + 0.06, -zi + 2.0, y))
	punti["letto"] = (bx1 - 1.4, y, -zi + 1.0)
	h.contenitori.append({"kind": "baule", "pos": (v["camera"]["x0"] + 0.6, y, -zi + 0.4), "rot": 0.0})
	h.contenitori.append({"kind": "comodino", "pos": (bx1 - 1.32, y, -zi + 0.22), "rot": 0.0})
	# il letto degli ospiti, che nessuno usa da anni
	letto(extra, col, v["ospiti"]["x1"] - 1.15, v["ospiti"]["x1"] - 0.15, -zi + 0.06, -zi + 2.0, y)
	# guardaroba: scaffali lungo il muro in fondo
	g = v["guardaroba"]
	scaffale(extra, col, g["x0"] + 0.1, g["x1"] - 0.1, -zi, 1, y=y)
	# bagno
	bx = v["bagno"]["x0"]
	post.append(catino(extra, col, bx, y, -zi + 0.6, 1, ogg))
	wc = gabinetto(extra, col, bx, y, -zi + 1.75, 1, ogg)
	post.append(wc)
	punti["luce_bagno"] = (bx + 0.5, y + 1.75, -zi + 1.4)
	h.mobili.append({"activity": "gabinetto", "name": "Gabinetto", "pos": wc[1:4], "size": (0.42, 0.45, 0.42)})
	# cucina: lavello, fornello e frigo in fila sul muro verso il corridoio
	k = v["cucina"]
	sink = k["x0"] + 1.9
	sotto: list = []  # gli oggetti dei mobili disegnati al piano terra e alzati da _sopra
	_sopra(lavello, h, extra, col, sink, k["z0"], 1, sotto)
	punti["acqua"] = (sink, y, k["z0"] + 1.0)
	c = _sopra(fornello, h, extra, col, sink + 0.5, sink + 1.5, k["z0"], sotto)
	ogg.extend((kind, ox, oy + y, oz, *rest) for kind, ox, oy, oz, *rest in sotto)
	post.append(("cucina", c[0], y, c[2], c[3]))
	h.contenitori.append({"kind": "frigo", "pos": (sink + 1.95, y, k["z0"] + 0.32), "rot": 0.0})
	h.contenitori.append({"kind": "credenza", "pos": (k["x1"] - 0.7, y, zi - 0.24), "rot": math.pi})
	seats = _sopra(tavolata, h, extra, col, (k["x0"] + k["x1"]) / 2, 3.0, 0.7)
	sedili = [(sx, y, sz, yaw) for sx, _sy, sz, yaw in seats]
	# salotto: due panche con il tavolo basso, libri al muro; il balcone dei discorsi
	s = v["salotto"]
	scaffale_lato(extra, col, s["x1"], 1.2, 3.4, -1, y=y, h=1.6)
	libri_di_lato(ogg, s["x1"], 1.2, 3.4, -1, h=1.6, y=y)
	_sopra(panca, h, extra, col, s["x0"] + 0.35, 2.2, 0.9)
	for dz in (-0.45, 0.45):
		sedili.append((s["x0"] + 0.35, y, 2.2 + dz, -math.pi / 2))
	# studio: la scrivania dove Aldo prova i discorsi
	d = v["studio"]
	scrivania(extra, col, 5.9, 3.0, half_x=0.4, half_z=0.7, y=y)
	sedia(extra, col, 6.6, 3.0, (-1.0, 0.0), y=y)
	scaffale_lato(extra, col, d["x0"], 1.6, 4.2, 1, y=y)
	libri_di_lato(ogg, d["x0"], 1.6, 4.2, 1, y=y)
	carte(ogg, 5.85, y + 0.78, 2.8, 4, 1)
	oggetto(ogg, "calamaio", 5.75, y + 0.78, 3.35)
	punti["postazioni"] = [(*p, CASA_SOPRA) for p in post]
	punti["sedili"] = [(*p, CASA_SOPRA) for p in sedili]
	return punti


def municipio() -> tuple[House, Mesh, Mesh]:
	"""Il Comune, l'edificio più grande del paese (16×12 m): atrio, ufficio del sindaco,
	sala del consiglio, scuoletta, biblioteca, archivio e bagno; sopra, l'appartamento del
	sindaco con la sua porta. Il balcone di ferro per i discorsi, il tricolore, l'orologio
	fermo sul timpano e il campaniletto a vela sul colmo. La pianta è in Municipio."""
	W, D = 16.0, 12.0

	def front(x: float, half: float = 0.4) -> tuple[float, float]:
		return (x + W / 2 - half, x + W / 2 + half)

	def back(x: float, half: float = 0.4) -> tuple[float, float]:
		return (W / 2 - x - half, W / 2 - x + half)

	st = Style(
		width=W, depth=D, h_ground=3.2, h_upper=2.5, pitch_deg=24, overhang=0.6,
		ground_mat="pietra_chiara", upper_mat="intonaco_bianco", gable_mat="intonaco_bianco",
		inner_mat="intonaco_bianco", upper_inner_mat="intonaco_bianco",
		floor_mat="ceppi", upper_floor_mat="legno", roof_mat="piode",
		shutter_mat="verde_scuri", frame_mat="pietra_chiara", log_corners=False, quoins=True,
		balcony=True, balcony_mat="ferro", stair_side=-1, door_s=0.5, scala_davanti=1.5,
		piante=True, windows={}, upper_windows={},
		extra_openings=[
			("front", *front(-7.12, 0.45), 0.0, 2.1, "porta"),  # la porta di casa del sindaco
			*[("front", *front(x), 1.0, 2.0, "finestra") for x in (-4.5, 4.0, 6.2)],
			# in biblioteca la finestra che si apre: l'ingresso alternativo
			*[("back", *back(x), 1.0, 2.0, "finestra") for x in (-3.14, -0.3, 4.6, 6.5)],
			*[("right", s - 0.4, s + 0.4, 1.0, 2.0, "finestra") for s in (2.4, 5.75)],
		],
		extra_upper=[
			*[("front", *front(x, 0.35), 0.8, 1.7, "finestra") for x in (-4.2, 5.6)],
			*[("back", *back(x, 0.35), 0.8, 1.7, "finestra") for x in (-6.4, -2.4, 2.0)],
			("right", 2.3, 3.0, 0.8, 1.7, "finestra"),
		],
	)
	h = Municipio(st).build()
	# le stanze di tutti restano spalancate, quella di Aldo ha il suo nome
	for d in h.doors:
		if d.get("node") in ("porta_aula", "porta_biblioteca", "porta_sala"):
			d["aperta"] = True
	h.doors[1].update({"node": "porta_casa_aldo", "interna": True})
	extra, col = Mesh(), Mesh()
	h.punti = _casa_del_sindaco(h, extra, col)
	t = st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	v = h.vani
	post = h.punti["postazioni"]
	sedili = []
	ogg = h.punti["oggetti"]
	# --- la scuoletta: lavagna, cattedra e tre banchi
	lx = AULA_X
	extra.box((lx - 1.25, 0.85, -zi), (lx + 1.25, 2.1, -zi + 0.04), "legno")
	extra.box((lx - 1.18, 0.92, -zi + 0.04), (lx + 1.18, 2.03, -zi + 0.06), "erba_scura")
	extra.box((lx - 1.2, 0.85, -zi + 0.04), (lx + 1.2, 0.89, -zi + 0.14), "legno_scuro")
	oggetto(ogg, "gesso", lx - 0.55, 0.89, -zi + 0.095)
	# due righe scritte col gesso: i conti di ieri
	for k, w in enumerate((1.2, 0.8)):
		extra.box((lx - 0.95, 1.75 - k * 0.22, -zi + 0.065), (lx - 0.95 + w, 1.78 - k * 0.22, -zi + 0.075), "bianco")
	post.append(("insegnare", lx, 0.0, -zi + 0.85, math.pi))  # alla lavagna, rivolta ai banchi
	# cattedra sulla pedana, di lato
	cx, cz = lx + 2.35, -zi + 1.15
	extra.box((cx - 0.75, 0, cz - 0.9), (cx + 0.75, 0.12, cz + 0.6), "legno")
	col.box((cx - 0.75, 0, cz - 0.9), (cx + 0.75, 0.12, cz + 0.6), "legno")
	scrivania(extra, col, cx, cz - 0.25, half_x=0.6, half_z=0.3, y=0.12)
	carte(ogg, cx - 0.2, 0.9, cz - 0.25, 2, 1)
	oggetto(ogg, "mela", cx + 0.35, 0.9, cz - 0.2)  # la mela sulla cattedra
	sedia(extra, col, cx, cz + 0.3, (0.0, -1.0), y=0.12)
	for k in (-1, 0, 1):
		bx, bz = lx + k * 1.5, BANCHI_Z
		# banco di legno a due posti con il piano inclinato
		extra.box((bx - 0.55, 0.62, bz - 0.22), (bx + 0.55, 0.68, bz + 0.22), by_normal("legno_chiaro", "legno"))
		extra.box((bx - 0.5, 0.0, bz - 0.2), (bx - 0.44, 0.62, bz + 0.2), "ferro")
		extra.box((bx + 0.44, 0.0, bz - 0.2), (bx + 0.5, 0.62, bz + 0.2), "ferro")
		oggetto(ogg, "calamaio", bx + 0.49, 0.68, bz - 0.16)
		col.box((bx - 0.55, 0, bz - 0.22), (bx + 0.55, 0.68, bz + 0.22), "legno")
		panca(extra, col, bx, bz + 0.5, half_z=0.55, along_z=False)
		for dx in (-0.27, 0.27):
			sedili.append((bx + dx, 0.0, bz + 0.5, 0.0))
			if k == 0:
				# il banco di mezzo, davanti alla maestra: i posti degli scolari (Michele e Nino),
				# rivolti alla lavagna (−Z). Coincidono con i posti a sedere.
				post.append(("banco_scuola", bx + dx, 0.0, bz + 0.5, 0.0))
	# carta geografica d'Italia appesa al muro della biblioteca
	oggetto(ogg, "carta_geografica", v["aula"]["x0"] + 0.025, 1.1, -4.05, math.pi / 2, "", True)
	# --- l'ufficio del sindaco: scrivania verso la porta, ritratto alle spalle, schedario
	ox, oz = SCRIVANIA_SINDACO
	wx = v["ufficio"]["x0"]
	scrivania(extra, col, ox, oz, half_x=0.4, half_z=0.7)
	sedia(extra, col, ox - 0.65, oz, (1.0, 0.0))
	post.append(("timbrare", ox - 0.65, 0.0, oz, -math.pi / 2))  # seduto, rivolto alla stanza (+X)
	oggetto(ogg, "ritratto", wx + 0.025, 1.55, oz, math.pi / 2, None, True)
	carte(ogg, ox + 0.1, 0.78, oz - 0.25, 4, 2)
	oggetto(ogg, "timbro", ox + 0.1, 0.78, oz + 0.3)
	oggetto(ogg, "tampone", ox + 0.08, 0.78, oz + 0.48, math.pi / 2)
	oggetto(ogg, "bandierina", ox - 0.26, 0.78, oz + 0.54)
	ex = v["ufficio"]["x1"]
	extra.box((ex - 0.5, 0, 2.3), (ex, 1.3, 2.9), by_normal("acciaio_scuro", "acciaio"))
	col.box((ex - 0.5, 0, 2.3), (ex, 1.3, 2.9), "ferro")
	for k in range(3):
		extra.box((ex - 0.52, 0.2 + k * 0.38, 2.45), (ex - 0.5, 0.25 + k * 0.38, 2.75), "acciaio")
	# --- la sala del consiglio: il tavolo lungo con le panche, la sedia del sindaco a capotavola
	sx = (v["sala"]["x0"] + xi) / 2
	sedili.extend(tavolata(extra, col, sx, 3.4, 1.3))
	sedia(extra, col, sx, 5.1, (0.0, -1.0))
	sedili.append((sx, 0.0, 5.1, 0.0))
	for k, z in enumerate((2.5, 3.3, 4.2)):  # i verbali davanti a chi siede
		oggetto(ogg, "fogli", sx + 0.18 * (1 if k % 2 else -1), 0.78, z, math.pi / 2 + 0.1 * k)
	# --- la biblioteca: libri sui due muri e il tavolo per leggere. Sullo scaffale basso la
	# guida ai funghi (senza padrone: è di tutti, si prende in prestito) che serve per la
	# missione dei porcini di Tóni (MushroomLore)
	b = v["biblioteca"]
	scaffale_lato(extra, col, b["x0"], -5.2, -1.9, 1)
	libri_di_lato(ogg, b["x0"], -5.2, -1.9, 1, owner="")
	scaffale_lato(extra, col, b["x1"], -4.9, -1.9, -1, h=1.35)
	libri_di_lato(ogg, b["x1"], -4.9, -1.9, -1, h=1.35, owner="")
	ogg.append(("guida_funghi", b["x1"] - 0.2, 1.4, -3.4, math.pi / 2, ""))
	lib_x = (b["x0"] + b["x1"]) / 2
	tavolo(extra, col, lib_x, -3.3)
	for side in (-1, 1):
		oggetto(ogg, "sgabello", lib_x + side * 0.62, 0.03, -3.3, 0.0, "")
	# --- l'archivio comunale: faldoni al muro e la credenza chiusa in fondo
	a = v["archivio"]
	scaffale_lato(extra, col, a["x0"], -4.9, -1.5, 1)
	faldoni_di_lato(ogg, a["x0"], -4.9, -1.5, 1)
	h.contenitori.append({"kind": "credenza", "pos": (a["x1"] - 0.75, 0.0, -zi + 0.24), "rot": 0.0, "name": "Archivio comunale"})
	# --- il bagno di tutti, in fondo al corridoio
	catino(extra, col, xi, 0.0, -2.4, -1, ogg)
	wc = gabinetto(extra, col, xi, 0.0, -4.3, -1, ogg)
	h.mobili.append({"activity": "gabinetto", "name": "Gabinetto", "pos": wc[1:4], "size": (0.42, 0.45, 0.42)})
	# --- l'atrio: la panca di chi aspetta il sindaco
	panca(extra, col, v["atrio"]["x1"] - 0.3, 3.0, half_z=0.9)
	for dz in (-0.5, 0.5):
		sedili.append((v["atrio"]["x1"] - 0.3, 0.0, 3.0 + dz, math.pi / 2))
	h.punti["sedili"] = sedili + h.punti["sedili"]
	# --- fuori: insegna, bandiera, orologio, campaniletto, lapide
	h.punti["insegna"] = (0.0, 2.55, D / 2 + 0.07)
	targa(extra, 0.0, 2.55, D / 2, 2.2, 0.32, "pietra_chiara", "pietra")
	bandiera(extra, (-1.5, st.h_ground + 0.6, D / 2 + 0.05), (0.0, 1.0))
	gy = h.h_eave + (h.h_ridge - h.h_eave) * 0.42
	orologio(extra, 0.0, gy, D / 2)
	campanella(extra, col, 0.0, h.h_ridge + st.roof_t - 0.1, D / 2 - 0.4)
	# la lapide dei caduti accanto alla porta
	extra.box((-3.4, 0.9, D / 2), (-2.4, 1.8, D / 2 + 0.06), "pietra_scura")
	extra.box((-3.3, 1.0, D / 2 + 0.06), (-2.5, 1.7, D / 2 + 0.08), "pietra_chiara")
	for k in range(4):
		extra.box((-3.2, 1.55 - k * 0.14, D / 2 + 0.08), (-2.6 - 0.1 * (k % 2), 1.58 - k * 0.14, D / 2 + 0.09), "nero")
	return h, extra, col


def negozio() -> tuple[House, Mesh, Mesh]:
	"""L'alimentari della Pina: pietra sotto e legno sopra, la tenda a strisce sopra la
	porta e le cassette di frutta fuori. Dentro il banco con la bilancia, gli scaffali
	pieni e il retro; sopra la casa della Pina e di Nino."""
	st = Style(
		width=8.4, depth=9.4, h_ground=2.9, h_upper=2.3, pitch_deg=30, overhang=0.7,
		ground_mat="pietra", upper_mat="legno", gable_mat="legno",
		inner_mat="intonaco_bianco", upper_inner_mat="legno_chiaro",
		floor_mat="ceppi", upper_floor_mat="legno_chiaro",
		shutter_mat="verde_scuri", frame_mat="legno_chiaro", log_corners=True, balcony=False,
		stair_side=1, door_s=0.36, piante=True, scala_chiusa=True, porte_interne=("bagno", "dietro"),
		windows={"front": 2, "back": 1, "left": 0, "right": 0},
		upper_windows={"front": 2, "back": 1, "left": 1, "right": 1},
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_appartamento(h, extra, col)
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	# la brandina di Nino, di sopra, nell'angolo della stanza grande (scheda 14, N4)
	# (come letto(), ma con la testata contro il muro davanti, z alto)
	y, x0, x1, z0, z1 = st.h_ground, -xi + 0.05, -xi + 0.95, zi - 1.5, zi - 0.1
	extra.box((x0, y, z0), (x1, y + 0.35, z1), "legno_scuro")
	extra.box((x0 + 0.05, y + 0.35, z0 + 0.05), (x1 - 0.05, y + 0.5, z1 - 0.05), "crema")
	extra.box((x0 + 0.03, y + 0.45, z0 + 0.03), (x1 - 0.03, y + 0.55, z1 - 0.55), "rosso_scuri")
	extra.box((x0 + 0.15, y + 0.5, z1 - 0.45), (x1 - 0.15, y + 0.62, z1 - 0.1), "bianco")
	extra.box((x0, y, z1), (x1, y + 0.8, z1 + 0.06), "legno_scuro")
	col.box((x0, y, z0), (x1, y + 0.55, z1 + 0.06), "legno")
	h.punti.setdefault("letti_extra", {})["nino"] = (x1 + 0.45, st.h_ground, (z0 + z1) / 2)
	h.punti.setdefault("postazioni", []).extend(giacigli(x0, x1, z0, z1, y + 0.45, head_at_z0=False))
	# il banco di traverso, dal muro di sinistra; dietro, contro il tramezzo, gli scaffali e
	# la porta del retro (a 2 m dal tramezzo: dietro ci passano in due)
	zk = h.vani["davanti"]["z0"]
	z_front = zk + 2.0
	b0, b1 = -xi + 0.05, 1.2
	extra.box((b0, 0, z_front - 0.6), (b1, 1.0, z_front), by_normal("legno_chiaro", "legno"))
	extra.box((b0 - 0.03, 1.0, z_front - 0.63), (b1 + 0.03, 1.05, z_front + 0.04), "legno_scuro")
	col.box((b0, 0, z_front - 0.6), (b1, 1.05, z_front), "legno")
	# bilancia, cassa e un vaso di caramelle sul banco: oggetti veri della Pina
	ogg = h.punti.setdefault("oggetti", [])
	oggetto(ogg, "bilancia", b1 - 0.45, 1.05, z_front - 0.3)
	oggetto(ogg, "registratore_cassa", b0 + 0.68, 1.05, z_front - 0.35)
	oggetto(ogg, "vaso_caramelle", b0 + 1.3, 1.05, z_front - 0.3)
	h.punti["postazioni"].append(("dietro_banco", (b0 + b1) / 2, 0.0, z_front - 1.05, math.pi))
	# scaffali: sul tramezzo dietro il banco e lungo il muro di sinistra
	# (sopra c'è la merce vera, MERCE_NEGOZIO, che si prende e si ruba)
	scaffale(extra, col, b0 + 0.05, b1 + 0.2, zk, 1)
	scaffale_lato(extra, col, -xi, z_front + 0.35, zi - 1.3, 1)
	k = 0
	oggetti = ogg
	for sy in ripiani():
		# dietro il banco, contro il tramezzo
		x = b0 + 0.25
		while x < b1 - 0.05:
			oggetti.append((MERCE_NEGOZIO[k % len(MERCE_NEGOZIO)], x, sy + 0.02, zk + 0.19, 0.0))
			k += 1
			x += 0.32
		# dalla parte dei clienti, lungo il muro di sinistra
		z = z_front + 0.55
		while z < zi - 1.45:
			oggetti.append((MERCE_NEGOZIO[k % len(MERCE_NEGOZIO)], -xi + 0.19, sy + 0.02, z, math.pi / 2))
			k += 1
			z += 0.32
	# la merce che si vende sta nella dispensa del retro (come quella dell'osteria)
	h.contenitori.append({"kind": "credenza", "pos": (2.6, 0.0, -zi + 0.3), "rot": 0.0, "name": "Dispensa del negozio"})
	# il retrobottega: scaffali con le scorte, sacchi di farina e cassette vuote
	scaffale(extra, col, -xi + 0.3, -0.6, -zi, 1)
	for j, sy in enumerate(ripiani()):
		for i in range(5):
			if (i + j) % 4:
				oggetto(ogg, ("pane", "formaggio", "vino", "patata", "cipolla", "candela")[(i + 2 * j) % 6], -xi + 0.65 + i * 0.6, sy, -zi + 0.19)
	for k in range(2):
		oggetto(ogg, "sacco", -xi + 0.5, 0.04, zk - 0.6 - k * 0.6, 0.6 * k)
	oggetto(ogg, "cassetta", -xi + 1.4, 0.04, zk - 0.5)
	oggetto(ogg, "cassetta", -xi + 2.1, 0.04, zk - 0.5)
	# --- fuori: tenda a strisce, insegna, cassette di frutta e verdura
	door_x = -W / 2 + st.door_s * W
	y0 = 2.35
	for k in range(9):
		x0 = door_x - 1.35 + k * 0.3
		c = "rosso_scuri" if k % 2 == 0 else "crema"
		extra.obox((x0 + 0.15, y0 + 0.18, D / 2 + 0.45), (1, 0, 0), (0, 0.45, 1), 0.3, 1.0, 0.03, c)
	for x in (door_x - 1.35, door_x + 1.35):
		extra.box((x - 0.02, y0 - 0.05, D / 2), (x + 0.02, y0 + 0.4, D / 2 + 0.9), "ferro")
	h.punti["insegna"] = (1.9, 2.55, D / 2 + 0.07)
	targa(extra, 1.9, 2.55, D / 2, 2.2, 0.3)
	# tre cassette vere con sopra la frutta e la verdura vera, della Pina
	ox = door_x + 1.2
	for k, frutto in enumerate(("mela", "patata", "carota")):
		cx = ox + k * 0.65
		oggetto(ogg, "cassetta", cx, 0.0, D / 2 + 0.45, 0.0, None, True, True)
		for j in range(3):
			for r in (-0.08, 0.08):
				oggetto(ogg, frutto, cx - 0.15 + j * 0.15, 0.175, D / 2 + 0.45 + r, 0.9 * j, None, True)
	# la navmesh gira attorno alle cassette (gli abitanti ci sbattevano)
	ostacolo(h.punti, ox - 0.28, D / 2 + 0.23, ox + 1.58, D / 2 + 0.67, 0.6)
	return h, extra, col


# La finestrella della cella sul muro di fondo: s0, s1 (lungo il muro), y0, y1.
CELLA_FINESTRA = (1.2, 2.0, 1.0, 1.85)


def caserma() -> tuple[House, Mesh, Mesh]:
	"""La stazione dei carabinieri: intonaco grigio, le inferriate al piano terra, la
	tabella blu sopra la porta e la bandiera. Dentro l'ufficio dell'appuntato e la cella
	con la porta a sbarre (mai usata, fino all'appuntato: scheda 15); sopra la sua stanza."""
	st = Style(
		width=8.4, depth=9.4, h_ground=2.9, h_upper=2.3, pitch_deg=26, overhang=0.5,
		ground_mat="intonaco_sporco", upper_mat="intonaco_sporco", gable_mat="intonaco_sporco",
		inner_mat="intonaco_bianco", upper_inner_mat="intonaco_bianco",
		floor_mat="pietra_chiara", upper_floor_mat="legno", roof_mat="piode",
		shutter_mat="verde_scuri", frame_mat="pietra_chiara", log_corners=False, quoins=True,
		balcony=False, stair_side=-1, door_s=0.6, piante=True, scala_chiusa=True, porte_interne=("bagno", "dietro"),
		windows={"front": 1, "back": 1, "left": 1, "right": 1},
		upper_windows={"front": 2, "back": 1, "left": 1, "right": 1},
		# la finestrella della cella sul retro, accanto alla branda (s lungo il muro di
		# fondo, che va da x = +W/2 verso -W/2): centro a x = 2,6
		extra_openings=[("back", CELLA_FINESTRA[0], CELLA_FINESTRA[1], CELLA_FINESTRA[2], CELLA_FINESTRA[3], "sbarre_cella")],
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_appartamento(h, extra, col)
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	inferriata(extra, h)
	# le sbarre della finestrella: un nodo che si forza fino a romperle (world/sbarre_cella.gd)
	s0, s1, y0, y1 = CELLA_FINESTRA
	h.mobili.append({"script": "res://world/sbarre_cella.gd", "name": "Sbarre",
		"pos": (W / 2 - (s0 + s1) / 2, y0, -D / 2 + t / 2), "size": (s1 - s0, y1 - y0, t)})
	# --- la stanza di dietro: l'archivio dei reperti e la cella, chiusa da una parete di
	# sbarre da muro a muro con la porta a sbarre
	zk = h.vani["davanti"]["z0"]
	zb = h.vani["dietro"]["z1"]
	cx0 = 1.0
	gap0, gap1 = -2.3, -1.5  # vano della porta, lungo Z
	for a, b in ((-zi, gap0), (gap1, zb)):
		_sbarre_z(extra, col, cx0, a, b, st.h_ground - 0.2)
	extra.box((cx0 - 0.04, 2.05, gap0), (cx0 + 0.04, st.h_ground - 0.2, gap1), "ferro")
	col.box((cx0 - 0.04, 2.05, gap0), (cx0 + 0.04, st.h_ground - 0.2, gap1), "ferro")
	h.doors.append({
		"hinge": (cx0, 0.0, gap0 + 0.02), "u": (0, 0, 1), "n": (-1, 0, 0), "open": (1, 0, 0),
		"width": gap1 - gap0 - 0.04, "height": 2.03, "mat": "ferro", "kind": "sbarre", "node": "cella",
	})
	# il luogo della cella (scheda 15): dove l'appuntato mette chi arresta
	h.punti["cella"] = ((cx0 + xi) / 2 - 0.2, 0.0, (zb - zi) / 2)
	# branda, coperta e secchio dentro la cella
	extra.box((xi - 0.75, 0.0, -zi + 0.2), (xi - 0.05, 0.45, -zi + 2.1), by_normal("verde_oliva", "ferro"))
	col.box((xi - 0.75, 0.0, -zi + 0.2), (xi - 0.05, 0.45, -zi + 2.1), "ferro")
	extra.box((xi - 0.7, 0.45, -zi + 0.25), (xi - 0.1, 0.55, -zi + 0.6), "crema")
	oggetto(h.punti.setdefault("oggetti", []), "secchio", cx0 + 0.4, 0.04, -zi + 0.35)
	# la branda si usa per dormire (world/mobile_uso.gd) e il muro sopra il secchio per
	# incidere le tacche dei giorni (sul muro di fondo, accanto alla finestrella), il passatempo del carcerato (world/tacche_cella.gd)
	h.mobili.append({"activity": "dormire", "name": "Branda", "pos": (xi - 0.4, 0.0, -zi + 1.15), "size": (0.7, 0.5, 1.9)})
	h.mobili.append({"script": "res://world/tacche_cella.gd", "name": "Tacche",
		"pos": (1.65, 0.9, -zi + 0.04), "size": (0.8, 0.7, 0.08)})
	# --- l'ufficio: scrivania con la macchina da scrivere, rivolta alla porta
	ox, oz = 2.3, 1.3
	scrivania(extra, col, ox, oz, half_x=0.6, half_z=0.35)
	ogg = h.punti.setdefault("oggetti", [])
	oggetto(ogg, "macchina_scrivere", ox, 0.78, oz)
	carte(ogg, ox + 0.4, 0.78, oz, 3, 3)
	sedia(extra, col, ox, oz - 0.6, (0.0, 1.0))
	h.punti["postazioni"].append(("scrivere", ox, 0.0, oz - 0.6, math.pi))
	# la sedia per chi viene a denunciare, davanti alla scrivania
	sedia(extra, col, ox, oz + 0.65, (0.0, -1.0))
	h.punti["sedili"] = [(ox, 0.0, oz + 0.65, 0.0)] + h.punti["sedili"]
	# armadio dei reperti contro il muro di sinistra, verso il fondo (oltre la scala)
	h.contenitori.append({"kind": "credenza", "pos": (-xi + 1.0, 0.0, -zi + 0.3), "rot": 0.0, "name": "Armadio dei reperti"})
	scaffale_lato(extra, col, -xi, -3.1, zb - 0.2, 1)
	faldoni_di_lato(ogg, -xi, -3.1, zb - 0.2, 1)
	# il ritratto del presidente alle spalle della scrivania e la bacheca dei ricercati, sul
	# tramezzo della scala; lo schedario di ferro nell'angolo
	oggetto(ogg, "ritratto", ox, 1.55, zk + 0.025, 0.0, None, True)
	bx = h.vani["davanti"]["x0"]
	extra.box((bx, 1.2, 0.6), (bx + 0.03, 1.9, 1.7), "cartone")
	extra.box((xi - 0.5, 0.0, zk), (xi, 1.3, zk + 0.6), by_normal("acciaio_scuro", "acciaio"))
	col.box((xi - 0.5, 0.0, zk), (xi, 1.3, zk + 0.6), "ferro")
	for k in range(3):
		extra.box((xi - 0.51, 0.2 + k * 0.38, zk + 0.15), (xi - 0.5, 0.25 + k * 0.38, zk + 0.45), "acciaio")
	# la panca di chi aspetta il suo turno, contro il muro davanti
	panca(extra, col, 2.5, zi - 0.3, half_z=0.8, along_z=False)
	# --- fuori: la tabella blu e la bandiera
	h.punti["insegna"] = (0.6, 2.5, D / 2 + 0.07)
	targa(extra, 0.6, 2.5, D / 2, 2.4, 0.3, "pannello", "bianco")
	bandiera(extra, (2.6, st.h_ground + 0.5, D / 2 + 0.05), (0.0, 1.0))
	# lampione con la scritta, accanto alla porta
	extra.box((2.15, 1.9, D / 2), (2.25, 2.0, D / 2 + 0.3), "ferro")
	extra.box((2.08, 1.65, D / 2 + 0.22), (2.32, 1.92, D / 2 + 0.42), "pannello")
	return h, extra, col


def _sbarre_x(m: Mesh, col: Mesh, x0: float, x1: float, z: float, top: float) -> None:
	"""Parete di sbarre lungo X, a quota z, dal pavimento al soffitto."""
	x = x0 + 0.06
	while x < x1 - 0.03:
		m.box((x - 0.015, 0.0, z - 0.015), (x + 0.015, top, z + 0.015), "ferro")
		x += 0.14
	for y in (0.05, 1.0, top - 0.05):
		m.box((x0, y - 0.03, z - 0.03), (x1, y + 0.03, z + 0.03), "ferro")
	col.box((x0, 0.0, z - 0.03), (x1, top, z + 0.03), "ferro")


def _sbarre_z(m: Mesh, col: Mesh, x: float, z0: float, z1: float, top: float) -> None:
	z = z0 + 0.06
	while z < z1 - 0.03:
		m.box((x - 0.015, 0.0, z - 0.015), (x + 0.015, top, z + 0.015), "ferro")
		z += 0.14
	for y in (0.05, 1.0, top - 0.05):
		m.box((x - 0.03, y - 0.03, z0), (x + 0.03, y + 0.03, z1), "ferro")
	col.box((x - 0.03, 0.0, z0), (x + 0.03, top, z1), "ferro")


def ambulatorio() -> tuple[House, Mesh, Mesh]:
	"""La casa del dottor Benvenuti: intonaco ocra, la targa d'ottone accanto alla porta
	e la lanterna con la croce rossa. Il piano terra è l'ambulatorio (lettino, paravento,
	scrivania, armadietto dei farmaci, sedie d'attesa); sopra la casa del medico."""
	st = Style(
		width=8.2, depth=9.4, h_ground=2.8, h_upper=2.3, pitch_deg=30, overhang=0.6,
		ground_mat="intonaco_ocra", upper_mat="intonaco_ocra", gable_mat="intonaco_ocra",
		inner_mat="intonaco_bianco", upper_inner_mat="intonaco_bianco",
		floor_mat="ceppi", upper_floor_mat="legno", roof_mat="piode",
		shutter_mat="verde_scuri", frame_mat="intonaco_bianco", log_corners=False, quoins=True,
		balcony=False, stair_side=1, door_s=0.4, piante=True, scala_chiusa=True, porte_interne=("bagno", "dietro"),
		windows={"front": 1, "back": 1, "left": 2, "right": 0},
		upper_windows={"front": 2, "back": 1, "left": 1, "right": 1},
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_appartamento(h, extra, col)
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	# --- la stanza di dietro: lo studio del medico
	zb = h.vani["dietro"]["z1"]
	# lettino contro il muro di sinistra, con il rotolo di carta
	lx0, lx1, lz0, lz1 = -xi + 0.05, -xi + 0.75, -zi + 1.0, -zi + 2.9
	extra.box((lx0, 0.0, lz0), (lx1, 0.62, lz1), by_normal("bianco", "acciaio"))
	extra.box((lx0 + 0.03, 0.62, lz0 + 0.03), (lx1 - 0.03, 0.72, lz1 - 0.03), "rame_verde")
	extra.box((lx0 + 0.05, 0.72, lz0 + 0.05), (lx1 - 0.05, 0.73, lz0 + 0.9), "bianco")
	extra.obox(((lx0 + lx1) / 2, 0.8, lz0 + 0.2), (1, 0, 0), (0, 1, 0.6), 0.6, 0.2, 0.12, "rame_verde")  # testata alzata
	col.box((lx0, 0.0, lz0), (lx1, 0.73, lz1), "legno")
	h.punti["postazioni"].append(("visitare", lx1 + 0.45, 0.0, (lz0 + lz1) / 2, math.pi / 2))  # accanto, rivolto al lettino
	# ci si sdraia col tasto E per farsi curare, quando c'è il medico (world/lettino.gd)
	h.mobili.append({"script": "res://world/lettino.gd", "name": "Lettino", "pos": ((lx0 + lx1) / 2, 0.0, (lz0 + lz1) / 2), "size": (lx1 - lx0, 0.75, lz1 - lz0)})
	# paravento a tre ante ai piedi del lettino, verso la porta
	px, pz = lx1 + 0.5, zb - 0.35
	for k in range(3):
		x = px + k * 0.5
		dz = (k % 2) * 0.12
		extra.box((x, 0.0, pz + dz), (x + 0.48, 1.7, pz + 0.04 + dz), "crema")
		extra.box((x, 0.0, pz - 0.02 + dz), (x + 0.48, 0.09, pz + 0.06 + dz), "acciaio")
	col.box((px, 0.0, pz), (px + 1.5, 1.7, pz + 0.16), "legno")
	# scrivania sul fondo, con lo stetoscopio e il ricettario
	ox, oz = 0.9, -zi + 0.7
	scrivania(extra, col, ox, oz, half_x=0.6, half_z=0.35)
	ogg = h.punti.setdefault("oggetti", [])
	carte(ogg, ox - 0.3, 0.78, oz, 2, 4)
	oggetto(ogg, "ricettario", ox + 0.25, 0.78, oz + 0.02)
	oggetto(ogg, "stetoscopio", ox + 0.45, 0.78, oz + 0.15)
	sedia(extra, col, ox, oz + 0.6, (0.0, -1.0))
	h.punti["postazioni"].append(("scrivere", ox, 0.0, oz + 0.6, 0.0))
	# l'armadietto dei farmaci: contro il muro di fondo, a sinistra
	h.contenitori.append({"kind": "credenza", "pos": (-xi + 0.75, 0.0, -zi + 0.3), "rot": 0.0, "name": "Armadietto dei farmaci"})
	extra.box((-xi + 0.45, 1.3, -zi), (-xi + 1.05, 1.9, -zi + 0.25), by_normal("bianco", "bianco"))
	extra.box((-xi + 0.68, 1.5, -zi + 0.25), (-xi + 0.82, 1.7, -zi + 0.26), "geranio")
	extra.box((-xi + 0.6, 1.57, -zi + 0.25), (-xi + 0.9, 1.63, -zi + 0.26), "geranio")
	# la tabella per la vista sul muro e la bilancia pesapersone
	oggetto(ogg, "tabella_vista", 2.0, 1.3, -zi + 0.02, 0.0, None, True)
	extra.box((3.1, 0.0, -zi + 0.3), (3.5, 0.08, -zi + 0.7), "bianco")
	extra.box((3.27, 0.08, -zi + 0.32), (3.33, 1.35, -zi + 0.38), "acciaio")
	extra.box((3.2, 1.35, -zi + 0.3), (3.4, 1.5, -zi + 0.4), "bianco")
	col.box((3.1, 0.0, -zi + 0.3), (3.5, 1.5, -zi + 0.7), "ferro")
	# --- la sala d'attesa, davanti: sedie lungo il muro libero, il tavolino con i giornali e
	# lo scaffale dei libri di medicina contro il tramezzo
	zk = h.vani["davanti"]["z0"]
	sedili = []
	for k in range(4):
		sz = zk + 1.3 + k * 0.75
		sedia(extra, col, -xi + 0.3, sz, (1.0, 0.0))
		sedili.append((-xi + 0.3, 0.0, sz, -math.pi / 2))
	tavolo(extra, col, -0.6, zk + 1.6, 0.4, 0.4, 0.45)
	pile_di_libri(ogg, -0.7, 0.45, zk + 1.6, 0.2, 2, 1, kinds=("libro", "quaderno"))
	oggetto(ogg, "vaso_lavanda", -0.4, 0.45, zk + 1.5)
	scaffale(extra, col, -2.6, -0.2, zk, 1, h=1.35)
	for j, sy in enumerate(ripiani(h=1.35)):
		for i in range(5):
			if (i * 2 + j) % 4:
				pile_di_libri(ogg, -2.3 + i * 0.45, sy, zk + 0.19, 0.0, 1 + (i + j) % 2, i + j, kinds=("libro_vecchio", "libro"))
	h.punti["sedili"] = sedili + h.punti["sedili"]
	# --- fuori: targa d'ottone e lanterna con la croce
	door_x = -W / 2 + st.door_s * W
	tx = door_x + 0.85
	extra.box((tx - 0.18, 1.3, D / 2), (tx + 0.18, 1.55, D / 2 + 0.03), "ottone")
	extra.box((tx - 0.12, 1.4, D / 2 + 0.03), (tx + 0.12, 1.42, D / 2 + 0.035), "nero")
	extra.box((tx - 0.12, 1.45, D / 2 + 0.03), (tx + 0.08, 1.47, D / 2 + 0.035), "nero")
	ly = 2.35
	extra.box((door_x - 0.05, ly + 0.25, D / 2), (door_x + 0.05, ly + 0.32, D / 2 + 0.35), "ferro")
	extra.box((door_x - 0.17, ly - 0.05, D / 2 + 0.2), (door_x + 0.17, ly + 0.25, D / 2 + 0.5), "bianco")
	extra.box((door_x - 0.04, ly + 0.01, D / 2 + 0.5), (door_x + 0.04, ly + 0.19, D / 2 + 0.52), "geranio")
	extra.box((door_x - 0.1, ly + 0.07, D / 2 + 0.5), (door_x + 0.1, ly + 0.13, D / 2 + 0.52), "geranio")
	h.punti["insegna"] = (0.0, 2.5, D / 2 + 0.07)
	return h, extra, col


def casa_maestra() -> tuple[House, Mesh, Mesh]:
	"""La casetta in affitto della maestra: piccola, di legno su una base di pietra, con gli
	scuri azzurri, la bicicletta col cestino appoggiata al muro e libri dappertutto."""
	st = Style(
		width=7.4, depth=9.0, h_ground=2.6, h_upper=2.0, pitch_deg=34, overhang=0.6,
		ground_mat="pietra", upper_mat="legno", gable_mat="legno",
		inner_mat="intonaco_bianco", upper_inner_mat="legno_chiaro",
		floor_mat="legno_chiaro", upper_floor_mat="legno_chiaro",
		shutter_mat="azzurro", frame_mat="legno_chiaro", log_corners=True, balcony=False,
		stair_side=1, door_s=0.3, piante=True,
		windows={"front": 1, "back": 1, "left": 1, "right": 1},
		upper_windows={"front": 1, "back": 1, "left": 1},
	)
	from arredo_interni import arreda_casa
	from arredo_stanze import arreda_dietro
	from genera_case import seat_front
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_casa(h, extra, col, "casa")
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	s = -st.stair_side
	post = h.punti.setdefault("postazioni", [])
	# a tavola: una pila di quaderni da correggere, la penna rossa, un romanzo aperto
	seat = h.punti["sedili"][0]
	bx, bz, d = seat_front(seat, 0.42)
	ogg = h.punti.setdefault("oggetti", [])
	pile_di_libri(ogg, bx - d[1] * 0.25, 0.78, bz + d[0] * 0.25, 0.0, 4, kinds=("quaderno",))
	oggetto(ogg, "penna", bx + d[1] * 0.1, 0.78, bz)
	oggetto(ogg, "libro", bx + d[1] * 0.3, 0.78, bz - d[0] * 0.3, -0.2)
	post.append(("scrivere", *seat))
	seat2 = h.punti["sedili"][-1]
	post.append(("leggere", *seat2))
	# la libreria lungo il muro davanti, dal lato libero, e pile di libri per terra
	door_x = -W / 2 + st.door_s * W
	l0, l1 = sorted((door_x + s * 0.75, s * (xi - 0.05)))
	scaffale(extra, col, l0, l1, zi, -1, h=1.0)
	for j, sy in enumerate(ripiani(h=1.0)):
		x = l0 + 0.2
		while x < l1 - 0.15:
			pile_di_libri(ogg, x, sy, zi - 0.19, 0.0, 2 + (j + int(x * 10)) % 2, j + int(x * 7))
			x += 0.26
	# di sopra, accanto al letto, un'altra pila
	pile_di_libri(ogg, s * (xi - 1.75), st.h_ground, h.vani["camera"]["z0"] + 0.35, 0.2, 4, 2)
	arreda_dietro("casa_maestra", h, extra, col)
	# --- fuori: la bicicletta col cestino contro il muro davanti, i vasi di lavanda.
	# La bici sta dall'altra parte rispetto alla porta (prima la sbarrava: non si entrava)
	# e i vasi tra la porta e lo spigolo.
	bike_x = door_x - s * 1.75
	oggetto(ogg, "bicicletta", bike_x, 0.0, D / 2 + 0.3, 0.0, None, True, True)
	ostacolo(h.punti, bike_x - 0.9, D / 2, bike_x + 0.9, D / 2 + 0.55, 0.9)
	oggetto(ogg, "libro", bike_x + 0.55, 0.98, D / 2 + 0.3, 0.3)  # nel cestino
	for k in range(3):
		x = s * (W / 2 - 0.3) - s * k * 0.3
		oggetto(ogg, "vaso_lavanda", x, 0.0, D / 2 + 0.25, 0.7 * k)
	return h, extra, col


class Baita(House):
	"""Baita a un piano solo, bassa e larga: la stanza e la casera, il tetto fino quasi a terra."""

	def build(self) -> "Baita":
		st = self.st
		W, D, t = st.width, st.depth, st.wall_t
		ops: dict[str, list[Opening]] = {k: [] for k in self.walls}
		ds = st.door_s * W
		ops["front"].append(Opening(ds - 0.5, ds + 0.5, 0.0, 2.0, "porta"))
		for k in (0.46, 0.8):  # una finestra per stanza
			ops["front"].append(Opening(W * k - 0.35, W * k + 0.35, 1.0, 1.7))
		s = self.walls["right"].length / 2
		ops["right"].append(Opening(s - 0.35, s + 0.35, 0.95, 1.65, "finestra_apribile"))
		s = self.walls["back"].length / 2
		ops["back"].append(Opening(s - 0.3, s + 0.3, 1.1, 1.6))
		for side, wall in self.walls.items():
			self.wall_segment(wall, 0.0, st.h_ground, ops[side], st.ground_mat, st.inner_mat)
			for o in ops[side]:
				(self.door if o.kind == "porta" else self.window)(wall, o)
		self.gables()
		xi, zi = W / 2 - t, D / 2 - t
		self.vis.box((-xi, 0, -zi), (xi, 0.04, zi), st.floor_mat)
		self.col.box((-xi - t, -0.2, -zi - t), (xi + t, 0.04, zi + t), "pietra")
		# travi del tetto a vista e il solaio del fienile sopra metà stanza
		self.roof()
		self.chimney()
		# zoccolo di pietra scura: solo il bordo esterno (se coprisse tutta la pianta nasconderebbe il pavimento)
		self.vis.box((-W / 2 - 0.06, 0, -D / 2 - 0.06), (W / 2 + 0.06, 0.3, -D / 2 + 0.01), "pietra_scura")
		self.vis.box((-W / 2 - 0.06, 0, D / 2 - 0.01), (W / 2 + 0.06, 0.3, D / 2 + 0.06), "pietra_scura")
		self.vis.box((-W / 2 - 0.06, 0, -D / 2 - 0.06), (-W / 2 + 0.01, 0.3, D / 2 + 0.06), "pietra_scura")
		self.vis.box((W / 2 - 0.01, 0, -D / 2 - 0.06), (W / 2 + 0.06, 0.3, D / 2 + 0.06), "pietra_scura")
		return self


def baita_margaro() -> tuple[House, Mesh, Mesh]:
	"""La baita di Tóni: pietra a secco e legno grigio, tetto di piode scure che scende
	basso, la caldaia di rame per il formaggio sul fuoco, le forme sulla mensola.
	Di là dal tramezzo la casera, dove si fa e si stagiona la toma.
	Fuori l'abbeveratoio, la latrina, la legnaia e il recinto della capra."""
	st = Style(
		width=9.0, depth=5.4, h_ground=2.3, h_upper=0.0, pitch_deg=36, overhang=0.8,
		ground_mat="pietra", upper_mat="pietra", gable_mat="legno_vecchio",
		inner_mat="pietra", upper_inner_mat="pietra", floor_mat="pietra_scura",
		roof_mat="piode_scura", shutter_mat="legno_vecchio", frame_mat="legno_vecchio",
		log_corners=False, balcony=False, chimney=True, door_s=0.21,
	)
	from genera_case import legnaia, recinto
	h = Baita(st).build()
	extra, col = Mesh(), Mesh()
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	# il tramezzo tra la stanza (a sinistra) e la casera
	xr = 1.4
	h.tramezzo_z_porta(xr, xr + PT, -zi, zi, 0.9, "pietra", "casera", 1, st.h_ground + 0.5)
	h.vani["stanza"] = {"x0": -xi, "x1": xr, "z0": -zi, "z1": zi, "y0": 0.0, "y1": st.h_ground, "piano": 0}
	h.vani["casera"] = {"x0": xr + PT, "x1": xi, "z0": -zi, "z1": zi, "y0": 0.0, "y1": st.h_ground, "piano": 0}
	door_x = -W / 2 + st.door_s * W
	punti: dict = {
		"ingresso": (door_x, 0.0, D / 2 + 1.2),
		"dentro": (door_x, 0.0, zi - 1.0),
		"sedili": [],
		"postazioni": [],
	}
	# letto nell'angolo di fondo a sinistra
	punti["postazioni"].extend(letto(extra, col, -xi + 0.05, -xi + 1.0, -zi + 0.06, -zi + 2.0, 0.0))
	punti["letto"] = (-xi + 1.45, 0.0, -zi + 1.0)
	h.contenitori.append({"kind": "baule", "pos": (-xi + 0.52, 0.0, -zi + 2.4), "rot": 0.0})
	# la stufa nell'angolo di fondo a destra, con la pentola
	stufa(extra, col, xr - 0.4, -zi + 0.4, st.h_ground)
	h.stufa = (xr - 0.4, -zi + 0.4)
	ogg = punti.setdefault("oggetti", [])
	oggetto(ogg, "pentola", xr - 0.4, 0.85, -zi + 0.52)
	punti["postazioni"].append(("cucina", xr - 0.4, 0.0, -zi + 1.15, 0.0))
	# --- la casera: la caldaia di rame sul focolare, contro il muro di destra: qui si fa la toma
	cx, cz = xi - 0.55, -1.1
	extra.box((cx - 0.5, 0.0, cz - 0.5), (cx + 0.5, 0.25, cz + 0.5), "pietra_scura")
	extra.box((cx - 0.3, 0.25, cz - 0.3), (cx + 0.3, 0.3, cz + 0.3), "nero")
	extra.lathe([(0.0, 0.25), (0.3, 0.3), (0.42, 0.55), (0.44, 0.85), (0.4, 0.85), (0.0, 0.85)], 10, "rame", center=(cx, 0.0, cz))
	extra.box((xi - 0.06, 0.2, cz - 0.04), (xi - 0.02, 1.8, cz + 0.04), "ferro")
	extra.box((cx - 0.02, 1.4, cz - 0.04), (xi - 0.02, 1.46, cz + 0.04), "ferro")
	col.box((cx - 0.5, 0.0, cz - 0.5), (cx + 0.5, 0.85, cz + 0.5), "pietra")
	punti["postazioni"].append(("caseificare", cx - 0.95, 0.0, cz, -math.pi / 2))  # rivolto alla caldaia (+X)
	# la mensola delle forme di toma, sul muro di fondo
	for my in (0.75, 1.35):
		extra.box((xr + 0.2, my, -zi), (xr + 1.5, my + 0.05, -zi + 0.35), "legno_vecchio")
		col.box((xr + 0.2, my, -zi), (xr + 1.5, my + 0.05, -zi + 0.35), "legno")
		for k in range(3):
			oggetto(ogg, "toma_margaro", xr + 0.45 + k * 0.42, my + 0.05, -zi + 0.18, 0.8 * k)
	# il banco dove si preme la toma, sotto la finestra davanti, e i secchi del latte
	scaffale(extra, col, xr + 0.9, xi - 0.1, zi, -1, h=1.0)
	for k in range(3):
		oggetto(ogg, "latte", xr + 1.2 + k * 0.3, ripiani(h=1.0)[2], zi - 0.19)
	oggetto(ogg, "toma_margaro", xr + 1.3, 0.96, zi - 0.19)
	oggetto(ogg, "secchio", xi - 0.35, 0.04, 0.9)
	# tavolo con la panca e la credenza
	sedili = tavolata(extra, col, -0.75, 0.9, half_z=0.55)
	punti["sedili"] = sedili
	h.contenitori.append({"kind": "credenza", "pos": (-xi + 0.24, 0.0, zi - 1.2), "rot": math.pi / 2})
	# un bastone e il campanaccio appesi accanto alla porta
	# (fermi al muro finché qualcuno non li stacca)
	oggetto(ogg, "randello", door_x + 0.67, 0.0, zi - 0.1, 0.0, None, True)
	oggetto(ogg, "campanaccio", door_x + 0.95, 1.46, zi - 0.1, 0.0, None, True)
	# --- fuori: abbeveratoio (l'acqua di Tóni), latrina, legnaia, recinto della capra
	ax, az = -W / 2 - 1.4, 1.0
	extra.box((ax - 0.4, 0.0, az - 1.0), (ax + 0.4, 0.6, az + 1.0), by_normal("legno_vecchio", "legno_scuro"))
	extra.box((ax - 0.32, 0.45, az - 0.92), (ax + 0.32, 0.58, az + 0.92), "acqua")
	extra.box((ax - 0.04, 0.0, az - 1.2), (ax + 0.04, 1.1, az - 1.1), "legno_vecchio")
	extra.box((ax - 0.03, 1.0, az - 1.15), (ax + 0.03, 1.05, az - 0.85), "rame")
	col.box((ax - 0.4, 0.0, az - 1.2), (ax + 0.4, 0.6, az + 1.0), "legno")
	# dalla parte di fuori: tra l'abbeveratoio e il muro non si passa. Tóni si lava lì, all'aperto
	punti["acqua"] = (ax - 0.9, 0.0, az)
	punti["casa"] = punti["dentro"]  # il luogo di casa sta dentro la baita, non all'abbeveratoio
	punti["postazioni"].append(("lavarsi", ax - 0.9, 0.0, az + 0.5, -math.pi / 2))
	h.mobili.append({"activity": "bere", "alt": "sciacquarsi", "name": "Abbeveratoio", "pos": (ax, 0.0, az), "size": (0.8, 0.6, 2.0)})
	wc = latrina(extra, col, W / 2 + 1.6, D / 2 - 0.3, doors=h.doors)
	h.vani["latrina"] = vano_latrina(wc)
	punti["postazioni"].append(wc)
	h.mobili.append({"activity": "gabinetto", "name": "Latrina", "pos": wc[1:4], "size": (1.3, 0.45, 0.5)})
	legnaia(extra, col, -W / 2, -1.2, 2.0, punti)
	# il recinto di Bianchina dietro la baita, con il cancelletto verso la porta di casa
	r0x, r1x, r0z, r1z = -2.5, 2.5, -D / 2 - 5.2, -D / 2 - 1.0
	recinto(extra, col, r0x, r0z, r1x, r1z, gap=(-2.2, -1.2))
	# la tettoia per la capra, nell'angolo del recinto
	extra.box((r1x - 1.4, 0.0, r0z + 0.1), (r1x - 1.35, 1.2, r0z + 1.3), "legno_vecchio")
	extra.obox((r1x - 0.75, 1.3, r0z + 0.7), (1, 0.25, 0), (0, 0, 1), 1.5, 1.4, 0.05, "legno_scuro")
	oggetto(ogg, "balla_fieno", r1x - 0.7, 0.0, r0z + 0.6, 0.0, None, True, True)
	ostacolo(punti, r1x - 1.2, r0z + 0.3, r1x - 0.2, r0z + 0.9, 0.5)
	punti["recinto"] = ((r0x + r1x) / 2, 0.0, (r0z + r1z) / 2)
	h.punti = punti
	return h, extra, col


# Nome del modello → costruttore (genera_case.py li salva, genera_paese.py li monta)
EDIFICI = {
	"municipio": municipio,
	"negozio": negozio,
	"caserma": caserma,
	"ambulatorio": ambulatorio,
	"casa_maestra": casa_maestra,
	"baita_margaro": baita_margaro,
}
