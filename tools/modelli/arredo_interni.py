"""Mobili per l'interno delle case: tavolo, panche, stufa, lavello, letto, bancone.

Ogni funzione disegna il mobile in `m` (visibile) e la sua collisione in `col`.
`arreda_casa()` mette i mobili in una casa del kit e restituisce i punti utili
agli NPC (ingresso, centro della stanza, lavello, letto) in coordinate del modello:
il generatore della scena del paese li usa per piazzare i Marker3D dei luoghi.
"""
from __future__ import annotations

import math

from kit_casa import UP, House
from lowpoly import Mesh, by_normal


def tavolo(m: Mesh, col: Mesh, cx: float, cz: float, half_x: float = 0.4, half_z: float = 0.7, h: float = 0.78) -> None:
	"""Tavolo di legno con quattro gambe, lungo l'asse Z."""
	m.box((cx - half_x, h - 0.06, cz - half_z), (cx + half_x, h, cz + half_z), by_normal("legno_chiaro", "legno"))
	for sx in (-1, 1):
		for sz in (-1, 1):
			x = cx + sx * (half_x - 0.08)
			z = cz + sz * (half_z - 0.08)
			m.box((x - 0.04, 0, z - 0.04), (x + 0.04, h - 0.06, z + 0.04), "legno")
	col.box((cx - half_x, 0, cz - half_z), (cx + half_x, h, cz + half_z), "legno")


def panca(m: Mesh, col: Mesh, cx: float, cz: float, half_z: float = 0.65, along_z: bool = True) -> None:
	"""Panca bassa senza schienale."""
	hx, hz = (0.15, half_z) if along_z else (half_z, 0.15)
	m.box((cx - hx, 0.4, cz - hz), (cx + hx, 0.46, cz + hz), "legno")
	for s in (-1, 1):
		if along_z:
			m.box((cx - hx + 0.03, 0, cz + s * (hz - 0.1) - 0.04), (cx + hx - 0.03, 0.4, cz + s * (hz - 0.1) + 0.04), "legno_scuro")
		else:
			m.box((cx + s * (hx - 0.1) - 0.04, 0, cz - hz + 0.03), (cx + s * (hx - 0.1) + 0.04, 0.4, cz + hz - 0.03), "legno_scuro")
	col.box((cx - hx, 0, cz - hz), (cx + hx, 0.46, cz + hz), "legno")


def tavolata(m: Mesh, col: Mesh, cx: float, cz: float, half_z: float = 0.7) -> list[tuple[float, float, float, float]]:
	"""Tavolo con una panca per lato. Restituisce i posti a sedere (x, y, z, yaw):
	yaw = rotazione attorno a Y di chi siede (0 = guarda verso −Z), rivolti al tavolo."""
	tavolo(m, col, cx, cz, half_z=half_z)
	posti = []
	for s in (-1, 1):
		panca(m, col, cx + s * 0.65, cz, half_z=half_z - 0.05)
		for dz in (-0.3, 0.3):
			posti.append((cx + s * 0.65, 0.0, cz + dz, s * math.pi / 2))
	return posti


def stufa(m: Mesh, col: Mesh, cx: float, cz: float, h_ceiling: float) -> None:
	"""Stufa di ghisa con il tubo che sale fino al soffitto."""
	m.box((cx - 0.3, 0, cz - 0.3), (cx + 0.3, 0.12, cz + 0.3), "pietra_scura")
	m.box((cx - 0.26, 0.12, cz - 0.26), (cx + 0.26, 0.85, cz + 0.26), by_normal("ferro", "brunito"))
	m.box((cx - 0.15, 0.3, cz + 0.26), (cx + 0.15, 0.5, cz + 0.27), "ruggine")
	m.prism_y((cx, 0, cz - 0.08), 0.07, 6, 0.85, h_ceiling, "brunito")
	col.box((cx - 0.3, 0, cz - 0.3), (cx + 0.3, 0.85, cz + 0.3), "pietra")


def oggetto(lista: list, kind: str, x: float, y: float, z: float, yaw: float = 0.0, owner: str | None = None, freeze: bool | None = None, solid: bool = False, steso: bool = False) -> None:
	"""Mette un oggetto vero (un Pickup di genera_oggetti.py) dove prima c'era un pezzo di
	modello: tipo, posizione del fondo dell'oggetto (coordinate del modello) e giro. owner:
	None = il padrone dell'edificio, "" = di nessuno. freeze: None = fermo se sta in alto
	(su un tavolo, un ripiano), True/False per deciderlo. solid: finché nessuno lo tocca
	ferma chi cammina (botti, balle, cataste: Pickup.solid); per gli abitanti ci vuole anche
	un ostacolo() sotto. steso: coricato sul fianco (un coltello sul banco).
	genera_paese.oggetti_sparsi lo monta."""
	lista.append((kind, x, y, z, yaw, owner, freeze, solid, steso))


def ostacolo(punti: dict, x0: float, z0: float, x1: float, z1: float, h: float = 1.0) -> None:
	"""Un rettangolo a terra in cui la navmesh non passa: sotto gli oggetti `solid`, che non
	sono parte dei muri e la navmesh da sola non li vede (coordinate del modello)."""
	punti.setdefault("ostacoli", []).append((min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1), h))


def fornello(m: Mesh, col: Mesh, x0: float, x1: float, z_wall: float, ogg: list) -> tuple[float, float, float, float]:
	"""Cucina economica a legna contro il muro (davanti = +Z), con due pentole (oggetti veri, in ogg).
	Restituisce la postazione "cucina" (x, y, z, yaw) davanti ai fuochi."""
	z0, z1 = z_wall, z_wall + 0.62
	m.box((x0, 0, z0), (x1, 0.85, z1), by_normal("ferro", "brunito"))
	m.box((x0 - 0.02, 0.85, z0), (x1 + 0.02, 0.89, z1 + 0.02), "acciaio_scuro")
	m.box((x0 + 0.1, 0.25, z1), (x0 + 0.45, 0.55, z1 + 0.02), "ruggine")  # sportello del forno
	m.box((x1 - 0.4, 0.12, z1), (x1 - 0.1, 0.32, z1 + 0.02), "ruggine")  # sportello del fuoco
	m.box((x0, 0.89, z0), (x1, 1.4, z0 + 0.04), "cotto")  # alzatina di piastrelle
	oggetto(ogg, "pentola", x0 + 0.3, 0.89, z0 + 0.32)
	oggetto(ogg, "pentola", x1 - 0.3, 0.89, z0 + 0.32, 0.7)
	col.box((x0, 0, z0), (x1, 0.89, z1), "pietra")
	return ((x0 + x1) / 2, 0.0, z1 + 0.45, 0.0)


def tavolo_carte(ogg: list, cx: float, cz: float, h: float = 0.78) -> None:
	"""Partita a carte sul tavolo: il mazzo, i bicchieri e una bottiglia, tutti oggetti veri."""
	oggetto(ogg, "mazzo_carte", cx, h, cz, 0.3)
	for dx, dz in ((-0.28, -0.4), (0.28, 0.42), (-0.28, 0.4), (0.27, -0.42)):
		oggetto(ogg, "bicchiere", cx + dx, h, cz + dz)
	oggetto(ogg, "vino", cx + 0.02, h, cz - 0.45)


def lavello(m: Mesh, col: Mesh, cx: float, z_wall: float, facing: int = 1, ogg: list | None = None) -> None:
	"""Lavello di pietra contro il muro, con il rubinetto di rame. facing: verso dove guarda (+1 = +Z)."""
	z0, z1 = sorted((z_wall, z_wall + facing * 0.55))
	m.box((cx - 0.45, 0, z0), (cx + 0.45, 0.85, z1), by_normal("pietra_chiara", "pietra"))
	m.box((cx - 0.35, 0.7, z0 + 0.08), (cx + 0.35, 0.86, z1 - 0.08), "acqua")
	zt = z_wall + facing * 0.08
	m.box((cx - 0.03, 0.85, zt - 0.03), (cx + 0.03, 1.15, zt + 0.03), "rame")
	m.box((cx - 0.03, 1.1, min(zt, zt + facing * 0.2)), (cx + 0.03, 1.15, max(zt, zt + facing * 0.2)), "rame")
	# mensola con le stoviglie
	m.box((cx - 0.5, 1.5, min(z_wall, z_wall + facing * 0.25)), (cx + 0.5, 1.55, max(z_wall, z_wall + facing * 0.25)), "legno")
	col.box((cx - 0.5, 1.5, min(z_wall, z_wall + facing * 0.25)), (cx + 0.5, 1.55, max(z_wall, z_wall + facing * 0.25)), "legno")
	for i in range(3):
		if ogg is not None:
			oggetto(ogg, "scodella", cx - 0.3 + i * 0.3, 1.55, z_wall + facing * 0.12)
	col.box((cx - 0.45, 0, z0), (cx + 0.45, 0.85, z1), "pietra")


def catino(m: Mesh, col: Mesh, x_wall: float, y: float, cz: float, facing: int, ogg: list | None = None) -> tuple:
	"""Lavabo all'antica contro un muro laterale: mobiletto, catino e brocca smaltati,
	specchio e asciugamano. facing: verso dove guarda il mobile (+1 = +X).
	Restituisce la postazione "lavarsi" davanti (tipo, x, y, z, yaw)."""
	x0, x1 = sorted((x_wall, x_wall + facing * 0.42))
	m.box((x0, y, cz - 0.3), (x1, y + 0.78, cz + 0.3), by_normal("legno_chiaro", "legno"))
	m.box((x0 - 0.01, y + 0.78, cz - 0.32), (x1 + 0.01, y + 0.81, cz + 0.32), "pietra_chiara")
	cx = (x0 + x1) / 2
	m.lathe([(0.08, 0.0), (0.17, 0.08), (0.17, 0.1), (0.15, 0.1), (0.07, 0.02), (0.0, 0.02)], 10, "bianco", center=(cx, y + 0.81, cz - 0.05))
	if ogg is not None:
		oggetto(ogg, "brocca", cx, y + 0.81, cz + 0.22, facing * math.pi / 2)
		# lo specchio sul muro e l'asciugamano appeso di lato
		oggetto(ogg, "specchio", x_wall + facing * 0.02, y + 1.05, cz, facing * math.pi / 2, None, True)
		oggetto(ogg, "asciugamano", x_wall + facing * 0.02, y + 0.45, cz + 0.42, facing * math.pi / 2, None, True)
	col.box((x0, y, cz - 0.3), (x1, y + 0.81, cz + 0.3), "legno")
	# chi si lava sta davanti al mobile e guarda verso il muro (yaw 0 = −Z)
	return ("lavarsi", x_wall + facing * 0.85, y, cz, facing * math.pi / 2)


def gabinetto(m: Mesh, col: Mesh, x_wall: float, y: float, cz: float, facing: int, ogg: list | None = None) -> tuple:
	"""Gabinetto di sopra, contro un muro laterale: tazza smaltata con l'asse di legno,
	il tubo che scende nel pavimento, la carta di giornale infilata in un chiodo e un
	paravento di assi verso il catino. facing: verso dove guarda chi ci sta (+1 = +X).
	Restituisce la postazione "gabinetto" (tipo, x, y, z, yaw): ci si siede sopra."""
	cx = x_wall + facing * 0.36
	m.lathe([(0.0, 0.0), (0.13, 0.0), (0.12, 0.2), (0.2, 0.36), (0.2, 0.4), (0.0, 0.4)], 10, "bianco", center=(cx, y, cz))
	m.prism_y((cx, 0, cz), 0.21, 10, y + 0.4, y + 0.44, "legno")
	# coperchio alzato, appoggiato al muro
	xl = x_wall + facing * 0.05
	m.box((min(xl, xl + facing * 0.04), y + 0.44, cz - 0.2), (max(xl, xl + facing * 0.04), y + 0.86, cz + 0.2), "legno")
	# tubo di scarico e catenella della cassetta (la cassetta è in alto sul muro)
	xp = x_wall + facing * 0.08
	m.box((min(xp, xp + facing * 0.06), y, cz - 0.03), (max(xp, xp + facing * 0.06), y + 1.8, cz + 0.03), "ferro")
	m.box((min(x_wall, x_wall + facing * 0.2), y + 1.8, cz - 0.22), (max(x_wall, x_wall + facing * 0.2), y + 2.05, cz + 0.22), "bianco")
	m.box((x_wall + facing * 0.17 - 0.005, y + 1.2, cz + 0.15), (x_wall + facing * 0.17 + 0.005, y + 1.8, cz + 0.16), "ottone")
	# fogli di giornale infilzati su un chiodo
	if ogg is not None:
		oggetto(ogg, "giornale", x_wall + facing * 0.02, y + 0.75, cz + 0.38, facing * math.pi / 2, None, True)
	# paravento di assi tra il gabinetto e il catino
	zs = cz - 0.5
	x0, x1 = sorted((x_wall, x_wall + facing * 0.62))
	m.box((x0, y, zs - 0.03), (x1, y + 1.6, zs + 0.03), by_normal("legno_vecchio", "legno"))
	col.box((x0, y, zs - 0.03), (x1, y + 1.6, zs + 0.03), "legno")
	col.box((cx - 0.2, y, cz - 0.2), (cx + 0.2, y + 0.42, cz + 0.2), "legno")
	# lampada a muro tra la tazza e il paravento: braccio d'ottone e lampadina nuda
	# (la luce vera la mette genera_paese.py da punti["luce_bagno"])
	zl = cz - 0.32
	xb = x_wall + facing * 0.02
	m.box((min(x_wall, xb), y + 1.66, zl - 0.06), (max(x_wall, xb), y + 1.8, zl + 0.06), "ottone")
	xa = x_wall + facing * 0.14
	m.box((min(xb, xa), y + 1.71, zl - 0.015), (max(xb, xa), y + 1.74, zl + 0.015), "ottone")
	m.lathe([(0.0, 0.0), (0.035, 0.01), (0.045, 0.06), (0.025, 0.1), (0.0, 0.1)], 8, "vetro_lume", center=(xa, y + 1.62, zl))
	return ("gabinetto", cx, y, cz, -facing * math.pi / 2)


def latrina(m: Mesh, col: Mesh, cx: float, cz: float, y: float = 0.0, doors: list | None = None) -> tuple:
	"""Casotto di assi con la latrina: quattro pareti, il tetto a una falda, la panca col
	buco sul fondo e il cuore intagliato nella parete. La porta guarda verso +Z e si apre
	in fuori; è un nodo a parte (world/porta.gd): se c'è `doors` ci si annota il cardine,
	come per le porte interne delle case (scheda 20: le latrine hanno muri e porta).
	Restituisce la postazione "gabinetto" (tipo, x, y, z, yaw): seduti sulla panca."""
	w, d, h, t = 0.75, 0.7, 2.2, 0.05
	x0, x1, z0, z1 = cx - w, cx + w, cz - d, cz + d
	for a, b in (((x0, y, z0), (x1, y + h, z0 + t)), ((x0, y, z0), (x0 + t, y + h - 0.1, z1)), ((x1 - t, y, z0), (x1, y + h - 0.1, z1))):
		m.box(a, b, by_normal("legno_vecchio", "legno"))
		col.box(a, b, "legno")
	# stipiti dell'apertura, che resta senza porta
	for sx in (x0 + t, x1 - t - 0.25):
		m.box((sx, y, z1 - t), (sx + 0.25, y + h - 0.15, z1), "legno_vecchio")
		col.box((sx, y, z1 - t), (sx + 0.25, y + h - 0.15, z1), "legno")
	m.box((x0, y + h - 0.3, z1 - t), (x1, y + h - 0.1, z1), "legno_vecchio")
	col.box((x0, y + h - 0.3, z1 - t), (x1, y + h - 0.1, z1), "legno")
	if doors is not None:
		# l'anta tra i due stipiti, che si apre verso fuori (+Z)
		s0, s1 = x0 + t + 0.25, x1 - t - 0.25
		doors.append({
			"hinge": (s0 + 0.02, y, z1 + 0.03), "u": (1.0, 0.0, 0.0), "n": (0.0, 0.0, -1.0),
			"width": s1 - s0 - 0.04, "height": h - 0.32, "mat": "legno_vecchio",
			"node": "porta_latrina", "interna": True,
		})
	# tetto a una falda, più alto davanti
	m.obox((cx, y + h + 0.02, cz), (1, 0, 0), (0, 0.12, 1), 2 * w + 0.2, 2 * d + 0.3, 0.05, "legno_scuro")
	# il cuore: due rombi scuri sulla parete di sinistra
	for dz in (-0.06, 0.06):
		m.obox((x0 - 0.02, y + 1.56, cz + dz), (0, 1, 1), (0, 1, -1), 0.1, 0.1, 0.012, "nero")
	m.obox((x0 - 0.02, y + 1.49, cz), (0, 1, 1), (0, 1, -1), 0.13, 0.13, 0.012, "nero")
	# la panca col buco sul fondo
	m.box((x0 + t, y, z0 + t), (x1 - t, y + 0.42, z0 + 0.55), "legno")
	m.prism_y((cx, 0, z0 + 0.3), 0.12, 8, y + 0.42, y + 0.425, "nero")
	col.box((x0 + t, y, z0 + t), (x1 - t, y + 0.42, z0 + 0.55), "legno")
	return ("gabinetto", cx, y, z0 + 0.3, math.pi)


def vano_latrina(wc: tuple) -> dict:
	"""Il vano della latrina (per stanze.json) dalla postazione che latrina() restituisce."""
	_k, cx, y, pz, _yaw = wc
	cz = pz - 0.3 + 0.7  # la panca sta 0,3 m davanti al fondo, il casotto è profondo 1,4 m
	return {"x0": cx - 0.75, "x1": cx + 0.75, "z0": cz - 0.7, "z1": cz + 0.7, "y0": y, "y1": y + 2.2, "piano": 0}


def materasso_lercio(m: Mesh, col: Mesh, x0: float, x1: float, z0: float, z1: float, y: float = 0.0) -> None:
	"""Il letto del giocatore: un materasso sfondato buttato per terra su due bancali,
	pieno di macchie, con una coperta militare appallottolata."""
	m.box((x0, y, z0), (x1, y + 0.12, z1), "legno_vecchio")
	m.box((x0 + 0.04, y + 0.12, z0 + 0.04), (x1 - 0.04, y + 0.3, z1 - 0.04), by_normal("faggio", "faggio_scuro"))
	for k, (fx, fz, r) in enumerate(((0.3, 0.25, 0.16), (0.7, 0.6, 0.22), (0.4, 0.8, 0.12))):
		mx, mz = x0 + (x1 - x0) * fx, z0 + (z1 - z0) * fz
		m.prism_y((mx, 0, mz), r, 6, y + 0.3, y + 0.32, "macchia", rot=k)
	m.box((x0 + 0.15, y + 0.3, z1 - 0.75), (x1 - 0.1, y + 0.42, z1 - 0.2), "verde_oliva")
	col.box((x0, y, z0), (x1, y + 0.3, z1), "legno")


def rubinetto_arrugginito(m: Mesh, col: Mesh, cx: float, z_wall: float, facing: int = 1) -> tuple:
	"""Un vecchio lavandino di pietra, a 85 cm, con un tubo che esce dal muro e
	un rubinetto di metallo chiaro macchiato di ruggine (si legge da lontano sul muro
	sporco). facing: verso dove guarda (+1 = +Z). Restituisce dove si sta (x, z) e lo
	yaw di chi beve (verso il muro)."""
	z0, z1 = sorted((z_wall, z_wall + facing * 0.5))
	m.box((cx - 0.38, 0, z0), (cx + 0.38, 0.85, z1), by_normal("pietra", "pietra"))
	m.box((cx - 0.3, 0.7, z0 + 0.06), (cx + 0.3, 0.86, z1 - 0.06), "acqua")
	zt = z_wall + facing * 0.05
	m.box((cx - 0.03, 0.86, min(zt, zt + facing * 0.03)), (cx + 0.03, 1.25, max(zt, zt + facing * 0.03)), "acciaio")
	m.box((cx - 0.03, 1.2, min(zt, zt + facing * 0.24)), (cx + 0.03, 1.25, max(zt, zt + facing * 0.24)), "acciaio")
	m.box((cx - 0.08, 1.25, zt + facing * 0.1 - 0.02), (cx + 0.08, 1.29, zt + facing * 0.1 + 0.02), "acciaio")
	# ruggine sul rubinetto e una colatura sul muro (a 2 cm dal muro)
	m.box((cx - 0.035, 1.05, min(zt, zt + facing * 0.035) - 0.002), (cx + 0.035, 1.12, max(zt, zt + facing * 0.035) + 0.002), "ruggine")
	zr = z_wall + facing * 0.02
	m.box((cx - 0.1, 0.9, min(zr, zr + facing * 0.01)), (cx + 0.02, 1.15, max(zr, zr + facing * 0.01)), "ruggine")
	col.box((cx - 0.38, 0, z0), (cx + 0.38, 0.85, z1), "pietra")
	return (cx, z_wall + facing * 0.9, 0.0 if facing > 0 else math.pi)


def secchio_bisogni(m: Mesh, col: Mesh, cx: float, cz: float) -> None:
	"""Il secchio per... ci siamo capiti: latta ammaccata con un'asse di traverso,
	dietro un lenzuolo appeso a una corda."""
	m.lathe([(0.0, 0.0), (0.15, 0.0), (0.19, 0.36), (0.18, 0.36), (0.0, 0.02)], 8, "acciaio_scuro", center=(cx, 0.0, cz))
	m.lathe([(0.17, 0.0), (0.19, 0.0), (0.19, 0.04), (0.17, 0.04)], 8, "ruggine", center=(cx, 0.3, cz))
	m.box((cx - 0.24, 0.36, cz - 0.05), (cx + 0.24, 0.39, cz + 0.05), "legno_vecchio")
	col.box((cx - 0.19, 0, cz - 0.19), (cx + 0.19, 0.36, cz + 0.19), "ferro")


def giacigli(x0: float, x1: float, z0: float, z1: float, y: float, head_at_z0: bool = True) -> list:
	"""Le postazioni "letto" (world/postazione.gd) di un letto da x0 a x1 e da z0 a z1 col
	piano del materasso a quota `y`: chi dorme ci si sdraia sopra con la testa sul cuscino
	(l'animazione dormire ha la testa verso +Z locale, quindi la postazione guarda dai piedi
	alla testata). Un letto largo ne ha due, uno per parte."""
	width = abs(x1 - x0)
	n = 2 if width >= 1.4 else 1
	lo = min(x0, x1)
	hz = z0 + 0.85 if head_at_z0 else z1 - 0.85
	yaw = math.pi if head_at_z0 else 0.0
	return [("letto", lo + width * (i + 0.5) / n, y, hz, yaw) for i in range(n)]


def letto(m: Mesh, col: Mesh, x0: float, x1: float, z0: float, z1: float, y: float) -> list:
	"""Letto di legno con materasso, coperta e cuscino (la testata è verso z0). Restituisce
	le postazioni dove ci si sdraia (giacigli)."""
	m.box((x0, y, z0), (x1, y + 0.35, z1), "legno_scuro")
	m.box((x0 + 0.05, y + 0.35, z0 + 0.05), (x1 - 0.05, y + 0.5, z1 - 0.05), "crema")
	m.box((x0 + 0.03, y + 0.45, z0 + 0.55), (x1 - 0.03, y + 0.55, z1 - 0.03), "rosso_scuri")
	m.box((x0 + 0.15, y + 0.5, z0 + 0.1), (x1 - 0.15, y + 0.62, z0 + 0.45), "bianco")
	m.box((x0, y, z0 - 0.06), (x1, y + 1.0, z0), "legno_scuro")
	col.box((x0, y, z0 - 0.06), (x1, y + 0.55, z1), "legno")
	return giacigli(x0, x1, z0, z1, y + 0.45)


def cassapanca(m: Mesh, col: Mesh, cx: float, cz: float, y: float = 0.0) -> None:
	m.box((cx - 0.5, y, cz - 0.25), (cx + 0.5, y + 0.5, cz + 0.25), by_normal("legno", "legno_scuro"))
	m.box((cx - 0.08, y + 0.3, cz + 0.25), (cx + 0.08, y + 0.42, cz + 0.26), "ottone")
	col.box((cx - 0.5, y, cz - 0.25), (cx + 0.5, y + 0.5, cz + 0.25), "legno")


def bottiglie(ogg: list, x0: float, x1: float, y: float, z: float) -> None:
	"""Una fila di bottiglie vere su una mensola."""
	x = x0
	i = 0
	while x < x1:
		oggetto(ogg, "vino", x, y, z, 0.4 * i)
		x += 0.14
		i += 1


def bancone(m: Mesh, col: Mesh, x0: float, x1: float, z_front: float, z_back_wall: float, ogg: list) -> None:
	"""Bancone dell'osteria con le mensole delle bottiglie sul muro dietro."""
	z0, z1 = z_front - 0.6, z_front
	m.box((x0, 0, z0), (x1, 1.0, z1), by_normal("legno_scuro", "legno"))
	m.box((x0 - 0.05, 1.0, z0 - 0.05), (x1 + 0.05, 1.08, z1 + 0.08), "legno_chiaro")
	# poggiapiedi d'ottone
	m.box((x0, 0.15, z1 + 0.1), (x1, 0.2, z1 + 0.15), "ottone")
	# spina della birra e un paio di bicchieri
	m.box((x1 - 0.8, 1.08, z0 + 0.2), (x1 - 0.7, 1.45, z0 + 0.3), "ottone")
	for i in range(3):
		oggetto(ogg, "bicchiere", x0 + 0.5 + i * 0.25, 1.08, z0 + 0.35)
	col.box((x0, 0, z0), (x1, 1.08, z1), "legno")
	# mensole sul muro di fondo
	for y in (1.3, 1.75):
		m.box((x0, y, z_back_wall), (x1, y + 0.04, z_back_wall + 0.25), "legno")
		# (senza collisione: chiuderebbe la navmesh a chi serve dietro il banco; le bottiglie stanno ferme)
		bottiglie(ogg, x0 + 0.1, x1 - 0.1, y + 0.04, z_back_wall + 0.12)
	# la botte del vino all'estremità, in piedi
	oggetto(ogg, "botte", x1 - 0.4, 0.0, z_back_wall + 0.4, 0.0, None, True)


def arreda_casa(house: House, extra: Mesh, col: Mesh, kind: str = "casa", double_bed: bool = False) -> dict:
	"""Arreda il piano terra (e il letto di sopra) di una casa del kit.

	kind: "casa" (completa), "stalla" (stufa e credenza, niente frigo), "rovina" (solo un tavolo).
	double_bed: letto matrimoniale (1,5 m) per le case di una coppia (scheda 14).
	Restituisce i punti per i luoghi, in coordinate del modello (x, y, z).
	"""
	if house.st.piante:
		return arreda_stanze(house, extra, col, kind, double_bed)
	st = house.st
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	s = -st.stair_side  # lato della stanza libero dalla scala
	sx0, sx1 = house.stair_x()
	# striscia libera dalla scala, in x
	fx0, fx1 = (sx1, xi) if st.stair_side < 0 else (-xi, sx0)
	mid = (fx0 + fx1) / 2
	door_x = -W / 2 + st.door_s * W
	punti = {
		"ingresso": (door_x, 0.0, D / 2 + 1.2),
		"dentro": (door_x, 0.0, zi - 1.2),
		"sedili": [],
	}
	if kind == "rovina":
		tavolo(extra, col, mid + s * 0.3, -0.4)
		panca(extra, col, mid + s * 0.95, -0.4)
		# la vecchia credenza della zia, ancora in piedi
		house.contenitori.append({"kind": "credenza", "pos": (s * (xi - 0.24), 0.0, zi - 1.15), "rot": -s * math.pi / 2})
		# per tirare avanti: un materasso lercio nell'angolo in fondo, il rubinetto
		# arrugginito sul muro di fondo e il secchio dietro un lenzuolo (world/mobile_uso.gd)
		mx1 = s * xi
		mx0 = mx1 - s * 0.95
		lo, hi = sorted((mx0, mx1))
		materasso_lercio(extra, col, lo, hi, -zi + 0.1, -zi + 2.0)
		house.mobili.append({"activity": "dormire", "name": "Materasso", "pos": ((lo + hi) / 2, 0.0, -zi + 1.05), "size": (0.95, 0.45, 1.9)})
		tap_x = mid - s * 0.6
		rubinetto_arrugginito(extra, col, tap_x, -zi, facing=1)
		house.mobili.append({"activity": "bere", "alt": "sciacquarsi", "name": "Rubinetto", "pos": (tap_x, 0.0, -zi + 0.25), "size": (0.76, 1.3, 0.5)})
		bx, bz = s * (xi - 0.35), 0.6
		secchio_bisogni(extra, col, bx, bz)
		# il lenzuolo sulla corda, tra il secchio e il resto della stanza
		extra.box((s * xi - s * 0.8 - 0.01, 0.25, bz - 0.55), (s * xi - s * 0.8 + 0.01, 1.75, bz + 0.55), "crema")
		extra.box((s * xi - s * 0.8 - 0.005, 1.75, bz - 0.6), (s * xi - s * 0.8 + 0.005, 1.77, bz + 0.6), "corteccia")
		house.mobili.append({"activity": "gabinetto", "name": "Secchio", "pos": (bx, 0.0, bz), "size": (0.45, 0.6, 0.45)})
		return punti
	sedili = tavolata(extra, col, mid + s * 0.4, -0.3)
	if True:  # anche il pastore si scalda e si fa da mangiare
		stufa(extra, col, s * (xi - 0.4), -zi + 0.4, st.h_ground - 0.2)
		house.stufa = (s * (xi - 0.4), -zi + 0.4)
		# si cucina sulla stufa: una pentola sopra e la postazione davanti
		oggetto(punti.setdefault("oggetti", []), "pentola", s * (xi - 0.4), 0.85, -zi + 0.52)
		punti.setdefault("postazioni", []).append(("cucina", s * (xi - 0.4), 0.0, -zi + 1.15, 0.0))
	sink_x = mid - s * 0.5
	lavello(extra, col, sink_x, -zi, facing=1, ogg=punti.setdefault("oggetti", []))
	punti["acqua"] = (sink_x, 0.0, -zi + 1.0)
	punti["sedili"] = sedili
	# letto e cassapanca al piano di sopra, contro il muro di fondo
	bed_w = 1.5 if double_bed else 1.0
	bx1 = s * xi
	bx0 = bx1 - s * bed_w
	lo, hi = sorted((bx0, bx1))
	punti.setdefault("postazioni", []).extend(letto(extra, col, lo, hi, -zi + 0.06, -zi + 2.0, st.h_ground))
	punti["letto"] = ((lo + hi) / 2 - s * (bed_w / 2 + 0.4), st.h_ground, -zi + 1.0)
	# di sopra, contro il muro laterale dalla parte del letto: il catino per lavarsi
	wash_z = min(1.1, zi - 0.8)
	punti.setdefault("postazioni", []).append(catino(extra, col, s * xi, st.h_ground, wash_z, -s, punti.setdefault("oggetti", [])))
	# accanto al catino, dietro un paravento, il gabinetto
	wc = gabinetto(extra, col, s * xi, st.h_ground, wash_z + 0.95, -s, punti["oggetti"])
	punti["postazioni"].append(wc)
	punti["luce_bagno"] = (s * xi - s * 0.45, st.h_ground + 1.75, wash_z + 0.95 - 0.32)
	house.mobili.append({"activity": "gabinetto", "name": "Gabinetto", "pos": (wc[1], wc[2], wc[3]), "size": (0.42, 0.45, 0.42)})
	# contenitori apribili (nodi a parte, world/contenitore.gd): baule ai piedi del letto,
	# comodino accanto alla testata, credenza e frigo giù in cucina
	house.contenitori.append({"kind": "baule", "pos": ((lo + hi) / 2, st.h_ground, -zi + 2.45), "rot": 0.0})
	house.contenitori.append({"kind": "comodino", "pos": (s * (xi - bed_w - 0.32), st.h_ground, -zi + 0.22), "rot": 0.0})
	if kind == "casa":
		# con la cantina nel sottoscala il frigo va dall'altra parte del lavello: tra la scala
		# e il muro di fondo c'è il corridoio per la porta della cantina, che il frigo chiudeva
		# accostato al lavello (2 cm): tra i due non deve restare una fessura stretta in cui un
		# abitante resta incastrato (Gigi, in casa di Rosa, ogni mattina: revisione C3)
		gap = 0.45 + 0.31 + 0.02  # mezzo lavello + mezzo frigo + 2 cm
		frigo_x = sink_x + s * gap if st.cellar else sink_x - s * gap
		house.contenitori.append({"kind": "frigo", "pos": (frigo_x, 0.0, -zi + 0.32), "rot": 0.0})
	if kind in ("casa", "stalla"):
		house.contenitori.append({"kind": "credenza", "pos": (s * (xi - 0.24), 0.0, zi - 1.15), "rot": -s * math.pi / 2})
	# piede e cima della scala (si sale verso il retro, −Z): per i NavigationLink3D degli NPC
	sz0, sz1 = house.stair_range()
	punti["scala_giu"] = ((sx0 + sx1) / 2, 0.0, sz1 + 0.4)
	punti["scala_su"] = ((sx0 + sx1) / 2, st.h_ground, sz0 - 0.4)
	return punti


def arreda_stanze(house: House, extra: Mesh, col: Mesh, kind: str, double_bed: bool) -> dict:
	"""Come arreda_casa(), per le case con la pianta a stanze (Style.piante, scheda 20):
	la cucina contro il tramezzo della stanza davanti, il letto nella camera di sopra,
	catino e gabinetto nel bagno con la sua porta. Stessi punti e stesse postazioni di
	prima, solo in posti nuovi: le routine non cambiano."""
	st = house.st
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	hg = st.h_ground
	s = -st.stair_side  # verso la parte libera dalla scala
	sx0, sx1 = house.stair_x()
	sz0, sz1 = house.stair_range()
	xs = sx1 if st.stair_side < 0 else sx0
	free = s * xi
	mid = (xs + free) / 2
	door_x = -W / 2 + st.door_s * W
	v = house.vani
	zk = v["davanti"]["z0"]  # il tramezzo dietro la cucina
	punti = {
		"ingresso": (door_x, 0.0, D / 2 + 1.2),
		"dentro": (door_x, 0.0, zi - 1.2),
		"sedili": [],
	}
	post = punti.setdefault("postazioni", [])
	ogg = punti.setdefault("oggetti", [])
	cam = v["camera"]
	cz0 = cam["z0"]
	if kind == "rovina":
		# lo stanzone: il tavolo e la credenza della zia, il materasso lercio in un angolo
		tavolo(extra, col, mid + s * 0.3, (zk + zi) / 2)
		panca(extra, col, mid + s * 0.95, (zk + zi) / 2)
		house.contenitori.append({"kind": "credenza", "pos": (s * (xi - 0.24), 0.0, zi - 1.15), "rot": -s * math.pi / 2})
		lo, hi = sorted((free, free - s * 0.95))
		materasso_lercio(extra, col, lo, hi, zk + 0.1, zk + 2.0)
		house.mobili.append({"activity": "dormire", "name": "Materasso", "pos": ((lo + hi) / 2, 0.0, zk + 1.05), "size": (0.95, 0.45, 1.9)})
		# il rubinetto arrugginito sul tramezzo, il secchio dietro un lenzuolo nell'altro angolo
		tap_x = mid - s * 0.3
		rubinetto_arrugginito(extra, col, tap_x, zk, facing=1)
		house.mobili.append({"activity": "bere", "alt": "sciacquarsi", "name": "Rubinetto", "pos": (tap_x, 0.0, zk + 0.25), "size": (0.76, 1.3, 0.5)})
		bx, bz = s * (xi - 0.35), zi - 2.6
		secchio_bisogni(extra, col, bx, bz)
		extra.box((s * xi - s * 0.8 - 0.01, 0.25, bz - 0.55), (s * xi - s * 0.8 + 0.01, 1.75, bz + 0.55), "crema")
		extra.box((s * xi - s * 0.8 - 0.005, 1.75, bz - 0.6), (s * xi - s * 0.8 + 0.005, 1.77, bz + 0.6), "corteccia")
		house.mobili.append({"activity": "gabinetto", "name": "Secchio", "pos": (bx, 0.0, bz), "size": (0.45, 0.6, 0.45)})
		_punti_scala(house, punti)
		return punti
	punti["sedili"] = tavolata(extra, col, mid + s * 0.2, (zk + zi) / 2 - 0.2)
	punti["tavola"] = (mid + s * 0.2, 0.0, (zk + zi) / 2 - 0.2)
	# l'angolo dell'ingresso accanto alla porta, dalla parte libera (l'attaccapanni)
	punti["attaccapanni"] = (max(-xi + 0.3, min(xi - 0.3, door_x + s * 0.9)), 0.0, zi - 0.35)
	# la cucina contro il tramezzo: stufa nell'angolo, lavello a metà, frigo in mezzo
	stufa(extra, col, s * (xi - 0.4), zk + 0.4, hg - 0.2)
	house.stufa = (s * (xi - 0.4), zk + 0.4)
	oggetto(ogg, "pentola", s * (xi - 0.4), 0.85, zk + 0.52)
	post.append(("cucina", s * (xi - 0.4), 0.0, zk + 1.15, 0.0))
	sink_x = mid - s * 0.3
	lavello(extra, col, sink_x, zk, facing=1, ogg=ogg)
	punti["acqua"] = (sink_x, 0.0, zk + 1.0)
	if kind == "casa":
		house.contenitori.append({"kind": "frigo", "pos": (sink_x + s * (0.45 + 0.31 + 0.02), 0.0, zk + 0.32), "rot": 0.0})
	house.contenitori.append({"kind": "credenza", "pos": (s * (xi - 0.24), 0.0, zi - 1.15), "rot": -s * math.pi / 2})
	# la camera davanti, di sopra: il letto con la testata contro il tramezzo, dalla parte
	# del muro libero (la porta è dalla parte della scala)
	bed_w = 1.5 if double_bed else 1.0
	lo, hi = sorted((free, free - s * bed_w))
	post.extend(letto(extra, col, lo, hi, cz0 + 0.06, cz0 + 2.0, hg))
	punti["letto"] = ((lo + hi) / 2 - s * (bed_w / 2 + 0.4), hg, cz0 + 1.0)
	house.contenitori.append({"kind": "baule", "pos": ((lo + hi) / 2, hg, cz0 + 2.45), "rot": 0.0})
	house.contenitori.append({"kind": "comodino", "pos": (free - s * (bed_w + 0.32), hg, cz0 + 0.22), "rot": 0.0})
	# il bagno, con la sua porta: catino in fondo, gabinetto verso la porta, paravento in mezzo
	bagno = v["bagno"]
	wall = -s * xi
	post.append(catino(extra, col, wall, hg, bagno["z0"] + 0.6, s, ogg))
	wc = gabinetto(extra, col, wall, hg, bagno["z1"] - 0.65, s, ogg)
	post.append(wc)
	punti["luce_bagno"] = (wall + s * 0.45, hg + 1.75, bagno["z1"] - 0.65 - 0.32)
	house.mobili.append({"activity": "gabinetto", "name": "Gabinetto", "pos": (wc[1], wc[2], wc[3]), "size": (0.42, 0.45, 0.42)})
	_punti_scala(house, punti)
	return punti


def _punti_scala(house: House, punti: dict) -> None:
	"""Piede e cima della scala (si sale verso il retro, −Z): per i NavigationLink3D."""
	sx0, sx1 = house.stair_x()
	sz0, sz1 = house.stair_range()
	punti["scala_giu"] = ((sx0 + sx1) / 2, 0.0, sz1 + 0.4)
	punti["scala_su"] = ((sx0 + sx1) / 2, house.st.h_ground, sz0 - 0.4)


# --- Contenitori apribili ------------------------------------------------------
# Ogni modello ha l'origine alla base, al centro, e il davanti verso +Z.
# Restituiscono la mesh visibile e le misure (larghezza, altezza, profondità) della collisione.

def comodino() -> tuple[Mesh, tuple]:
	m = Mesh()
	w, h, d = 0.45, 0.55, 0.38
	m.box((-w / 2, 0.06, -d / 2), (w / 2, h - 0.03, d / 2), by_normal("noce", "legno_scuro"))
	m.box((-w / 2 - 0.02, h - 0.03, -d / 2 - 0.01), (w / 2 + 0.02, h, d / 2 + 0.02), "legno_scuro")
	for sx in (-1, 1):
		for sz in (-1, 1):
			m.box((sx * (w / 2 - 0.04) - 0.025, 0, sz * (d / 2 - 0.04) - 0.025), (sx * (w / 2 - 0.04) + 0.025, 0.06, sz * (d / 2 - 0.04) + 0.025), "legno_scuro")
	# cassetto e anta
	m.box((-w / 2 + 0.03, h - 0.17, d / 2), (w / 2 - 0.03, h - 0.06, d / 2 + 0.015), "legno")
	m.box((-w / 2 + 0.03, 0.1, d / 2), (w / 2 - 0.03, h - 0.2, d / 2 + 0.015), "legno")
	m.box((-0.02, h - 0.13, d / 2 + 0.015), (0.02, h - 0.1, d / 2 + 0.035), "ottone")
	m.box((w / 2 - 0.08, 0.28, d / 2 + 0.015), (w / 2 - 0.06, 0.34, d / 2 + 0.035), "ottone")
	# la candela sul piano è un oggetto vero (SOPRA_CONTENITORI)
	return m, (w + 0.04, h, d + 0.04)


def baule() -> tuple[Mesh, tuple]:
	m = Mesh()
	w, h, d = 0.95, 0.52, 0.5
	m.box((-w / 2, 0, -d / 2), (w / 2, h - 0.14, d / 2), by_normal("legno", "legno_scuro"))
	# coperchio bombato: un prisma a sei lati schiacciato
	m.box((-w / 2 - 0.01, h - 0.14, -d / 2 - 0.01), (w / 2 + 0.01, h - 0.06, d / 2 + 0.01), "legno_scuro")
	m.box((-w / 2 - 0.01, h - 0.06, -d / 2 + 0.06), (w / 2 + 0.01, h, d / 2 - 0.06), "legno_scuro")
	# fasce di ferro e serratura
	for x in (-w / 2 + 0.12, w / 2 - 0.12):
		m.box((x - 0.03, -0.005, -d / 2 - 0.015), (x + 0.03, h + 0.005, d / 2 + 0.015), "ferro")
	m.box((-0.06, h - 0.24, d / 2 + 0.01), (0.06, h - 0.1, d / 2 + 0.03), "ottone")
	m.box((-0.012, h - 0.2, d / 2 + 0.03), (0.012, h - 0.15, d / 2 + 0.035), "nero")
	return m, (w + 0.03, h, d + 0.04)


def credenza() -> tuple[Mesh, tuple]:
	m = Mesh()
	w, h, d = 1.2, 0.92, 0.45
	m.box((-w / 2, 0.08, -d / 2), (w / 2, h - 0.04, d / 2), by_normal("noce", "legno_scuro"))
	m.box((-w / 2 - 0.03, h - 0.04, -d / 2 - 0.01), (w / 2 + 0.03, h, d / 2 + 0.03), "legno_scuro")
	m.box((-w / 2, 0, -d / 2 + 0.02), (w / 2, 0.08, d / 2 - 0.02), "legno_scuro")
	# due ante e due cassetti
	for sx in (-1, 1):
		x0, x1 = sorted((sx * 0.02, sx * (w / 2 - 0.03)))
		m.box((x0, 0.12, d / 2), (x1, h - 0.24, d / 2 + 0.015), "legno")
		m.box((x0, h - 0.21, d / 2), (x1, h - 0.08, d / 2 + 0.015), "legno")
		m.box((sx * 0.08 - 0.012, 0.38, d / 2 + 0.015), (sx * 0.08 + 0.012, 0.5, d / 2 + 0.03), "ottone")
		m.box((sx * w / 4 - 0.03, h - 0.16, d / 2 + 0.015), (sx * w / 4 + 0.03, h - 0.13, d / 2 + 0.03), "ottone")
	# i piatti e la bottiglia sul piano sono oggetti veri (SOPRA_CONTENITORI)
	return m, (w + 0.06, h, d + 0.04)


def frigo() -> tuple[Mesh, tuple]:
	"""Frigorifero smaltato di una volta, con la maniglia cromata e lo spigolo arrotondato."""
	m = Mesh()
	w, h, d = 0.62, 1.42, 0.6
	m.box((-w / 2, 0.06, -d / 2), (w / 2, h - 0.08, d / 2), by_normal("crema", "bianco"))
	# cima arrotondata: due gradini smussati
	m.box((-w / 2 + 0.03, h - 0.08, -d / 2 + 0.03), (w / 2 - 0.03, h - 0.03, d / 2 - 0.03), "crema")
	m.box((-w / 2 + 0.07, h - 0.03, -d / 2 + 0.07), (w / 2 - 0.07, h, d / 2 - 0.07), "crema")
	for sx in (-1, 1):
		for sz in (-1, 1):
			m.box((sx * (w / 2 - 0.06) - 0.025, 0, sz * (d / 2 - 0.06) - 0.025), (sx * (w / 2 - 0.06) + 0.025, 0.06, sz * (d / 2 - 0.06) + 0.025), "acciaio_scuro")
	# sportello con la riga del freezer, maniglia, marchio
	m.box((-w / 2 + 0.02, 0.1, d / 2), (w / 2 - 0.02, h - 0.12, d / 2 + 0.02), "bianco")
	m.box((-w / 2 + 0.02, h - 0.46, d / 2 + 0.02), (w / 2 - 0.02, h - 0.445, d / 2 + 0.025), "acciaio_scuro")
	m.box((w / 2 - 0.09, h - 0.75, d / 2 + 0.02), (w / 2 - 0.05, h - 0.5, d / 2 + 0.07), "acciaio")
	m.box((-0.08, h - 0.2, d / 2 + 0.02), (0.08, h - 0.17, d / 2 + 0.025), "rosso_scuri")
	return m, (w, h, d + 0.04)


CONTENITORI = {"comodino": comodino, "baule": baule, "credenza": credenza, "frigo": frigo}

# Gli oggetti veri appoggiati sopra un contenitore, in coordinate del contenitore (origine alla
# base, davanti +Z): tipo, x, y, z, giro. genera_paese.py li mette sopra ogni contenitore di
# casa (non sugli archivi e le dispense con un nome: lì il piano resta sgombro).
SOPRA_CONTENITORI = {
	"comodino": [("candela", 0.1, 0.55, -0.05, 0.0), ("fiammiferi", -0.04, 0.55, 0.06, 0.4)],
	"credenza": [("piatto", -0.35, 0.92, -0.08, 0.0), ("piatto", -0.32, 0.94, -0.07, 0.0), ("piatto", -0.29, 0.96, -0.06, 0.0), ("vino", 0.35, 0.92, -0.05, 0.0)],
}
