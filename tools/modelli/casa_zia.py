"""La casa della zia che cambia con i lavori del giocatore (scheda 21, passo C4).

casa_giocatore.glb tiene quello che non cambia mai. I pezzi che un lavoro trasforma stanno in
casa_giocatore_lavori.glb, un nodo per versione: "<id del lavoro>_prima" si vede finché il
lavoro non è finito, "<id del lavoro>_dopo" da quando lo è. Li accende e li spegne
world/aspetto_casa.gd leggendo i lavori fatti; gli id sono quelli di tools/build_renovation.gd.

Le finestre e il tetto li disegnano kit_casa.py e vestito_casa.py (Style.lavori), qui ci sono
i mobili: il letto, la stufa e l'acqua. Lo genera genera_case.py insieme alla casa.
"""
from __future__ import annotations

import math

from kit_casa import House
from lowpoly import Mesh, by_normal

STUFA = 0.3  # mezzo lato della stufa


def arreda(house: House, extra: Mesh, col: Mesh, parete: float, zk: float, tap_x: float) -> None:
	"""Letto, stufa e acqua dello stanzone, contro il tramezzo a zk. `parete` = la faccia
	interna del muro libero (a sinistra), `tap_x` = dove sta il lavandino."""
	x0, x1, z0, z1 = parete, parete + 0.95, zk + 0.1, zk + 2.0
	letto(house, col, x0, x1, z0, z1)
	house.mobili.append({"activity": "dormire", "name": "Materasso", "pos": ((x0 + x1) / 2, 0.0, (z0 + z1) / 2), "size": (0.95, 0.45, 1.9)})
	acqua(house, extra, col, tap_x, zk)
	house.mobili.append({"activity": "bere", "alt": "sciacquarsi", "name": "Rubinetto", "pos": (tap_x, 0.0, zk + 0.25), "size": (0.76, 1.3, 0.5)})
	sx, sz = (x1 + tap_x - 0.38) / 2, zk + 0.4
	stufa(house, col, sx, sz, house.st.h_ground - 0.2)
	house.stufa = (sx, sz)
	house.stufa_lavoro = "stufa_focolare"


# --- il letto -----------------------------------------------------------------
def letto(house: House, col: Mesh, x0: float, x1: float, z0: float, z1: float) -> None:
	"""Prima un materasso sfondato su due bancali; poi il telaio, poi il pagliericcio nuovo.
	Il piano del materasso sta sempre a 14 cm: i due lavori si combinano in ogni ordine."""
	m = house.pezzo("letto_telaio_prima")
	mid = (z0 + z1) / 2
	for a, b in ((z0, mid - 0.03), (mid + 0.03, z1)):
		for k in range(3):
			x = x0 + 0.02 + k * (x1 - x0 - 0.14) / 2
			m.box((x, 0, a), (x + 0.1, 0.09, b), "legno_vecchio")
		n = 5
		for k in range(n):
			if b == z1 and k == 2:
				continue  # l'asse spaccata
			z = a + k * (b - a - 0.13) / (n - 1)
			m.box((x0, 0.09, z), (x1, 0.13, z + 0.13), "legno_vecchio")
	m = house.pezzo("letto_telaio_dopo")
	for x in (x0, x1 - 0.07):
		m.box((x, 0, z0), (x + 0.07, 1.0, z0 + 0.07), "asse_miele_b")
		m.box((x, 0, z1 - 0.07), (x + 0.07, 0.55, z1), "asse_miele_b")
		m.box((x + 0.015, 0.1, z0 + 0.07), (x + 0.055, 0.28, z1 - 0.07), "asse_miele_a")
	for y0, y1 in ((0.36, 0.62), (0.68, 0.94)):
		m.box((x0 + 0.07, y0, z0 + 0.015), (x1 - 0.07, y1, z0 + 0.055), "asse_miele_a")
	m.box((x0 + 0.07, 0.1, z1 - 0.055), (x1 - 0.07, 0.48, z1 - 0.015), "asse_miele_a")
	for k in range(7):
		z = z0 + 0.12 + k * (z1 - z0 - 0.36) / 6
		m.box((x0 + 0.055, 0.09, z), (x1 - 0.055, 0.13, z + 0.12), "asse_miele_c")

	a0, a1, b0, b1 = x0 + 0.07, x1 - 0.07, z0 + 0.09, z1 - 0.09
	m = house.pezzo("letto_materasso_prima")
	m.box((a0, 0.14, b0), (a1, 0.3, b1), by_normal("faggio", "faggio_scuro"))
	for k, (fx, fz, r) in enumerate(((0.3, 0.25, 0.16), (0.7, 0.6, 0.22), (0.4, 0.8, 0.12))):
		m.prism_y((a0 + (a1 - a0) * fx, 0, b0 + (b1 - b0) * fz), r, 6, 0.3, 0.315, "macchia", rot=k)
	m.box((a0 + 0.1, 0.3, b1 - 0.7), (a1 - 0.05, 0.41, b1 - 0.15), "verde_oliva")
	m = house.pezzo("letto_materasso_dopo")
	m.box((a0, 0.14, b0), (a1, 0.38, b1), "crema")
	m.box((a0 - 0.015, 0.32, b0 + 0.55), (a1 + 0.015, 0.43, b1 + 0.01), "rosso_scuri")
	m.box((a0 - 0.02, 0.33, b0 + 0.45), (a1 + 0.02, 0.45, b0 + 0.62), "bianco")  # il risvolto del lenzuolo
	m.box((a0 + 0.1, 0.38, b0 + 0.04), (a1 - 0.1, 0.5, b0 + 0.38), "bianco")
	col.box((x0, 0, z0), (x1, 0.3, z1), "legno")


# --- la stufa -----------------------------------------------------------------
def stufa(house: House, col: Mesh, cx: float, cz: float, soffitto: float) -> None:
	"""La stufa della zia: il focolare sbriciolato con lo sportello che pende e la canna
	staccata dal soffitto; poi rifatti, uguali a quelli delle altre case."""
	r, corpo = STUFA, STUFA - 0.04
	m = house.pezzo("stufa_focolare_prima")
	m.box((cx - r, 0, cz - r), (cx + r, 0.12, cz + r), "pietra_scura")
	# il corpo è aperto davanti: fondo, fianchi, cielo e la bocca nera
	m.box((cx - corpo, 0.12, cz - corpo), (cx + corpo, 0.85, cz + corpo - 0.18), "ruggine")
	for a, b in ((-corpo, -0.16), (0.16, corpo)):
		m.box((cx + a, 0.12, cz + corpo - 0.18), (cx + b, 0.85, cz + corpo), "ruggine")
	m.box((cx - 0.16, 0.12, cz + corpo - 0.18), (cx + 0.16, 0.28, cz + corpo), "ruggine")
	m.box((cx - 0.16, 0.52, cz + corpo - 0.18), (cx + 0.16, 0.85, cz + corpo), "ruggine")
	m.box((cx - 0.155, 0.28, cz + corpo - 0.18), (cx + 0.155, 0.515, cz + corpo - 0.165), "fuliggine")
	# lo sportello pende da un cardine solo
	m.obox((cx + 0.2, 0.3, cz + corpo + 0.08), (0.45, -0.75, 0.5), (0.75, 0.6, 0.0), 0.28, 0.22, 0.02, "ferro")
	# i mattoni del focolare, per terra davanti
	for dx, dz, giro in ((-0.2, 0.42, 0.3), (0.02, 0.5, 1.2), (-0.08, 0.36, 2.1)):
		m.obox((cx + dx, 0.07, cz + dz), (math.cos(giro), 0, math.sin(giro)), (0, 1, 0), 0.2, 0.06, 0.1, "ruggine")
	m = house.pezzo("stufa_focolare_dopo")
	m.box((cx - r, 0, cz - r), (cx + r, 0.12, cz + r), "pietra_scura")
	m.box((cx - corpo, 0.12, cz - corpo), (cx + corpo, 0.81, cz + corpo), by_normal("ferro", "brunito"))
	m.box((cx - r + 0.01, 0.81, cz - r + 0.01), (cx + r - 0.01, 0.85, cz + r - 0.01), "ferro")
	m.box((cx - 0.18, 0.27, cz + corpo), (cx + 0.18, 0.53, cz + corpo + 0.012), "brunito")
	m.box((cx - 0.15, 0.3, cz + corpo + 0.012), (cx + 0.15, 0.5, cz + corpo + 0.024), "ruggine")
	m.box((cx + 0.155, 0.36, cz + corpo + 0.012), (cx + 0.175, 0.46, cz + corpo + 0.05), "ottone")

	cz -= 0.08
	m = house.pezzo("stufa_canna_prima")
	m.prism_y((cx, 0, cz), 0.07, 6, 0.85, 1.3, "ruggine")
	# il pezzo di mezzo si è staccato e pende di lato, quello di sopra è rimasto al soffitto
	m.obox((cx + 0.13, 1.55, cz), (0.42, 1.0, 0.0), (0.0, 0.0, 1.0), 0.6, 0.12, 0.12, "ruggine")
	m.prism_y((cx, 0, cz), 0.07, 6, soffitto - 0.45, soffitto, "ruggine")
	m = house.pezzo("stufa_canna_dopo")
	m.prism_y((cx, 0, cz), 0.07, 6, 0.85, soffitto, "brunito")
	for y in (1.45, 2.05):
		m.prism_y((cx, 0, cz), 0.082, 6, y, y + 0.05, "ferro")  # gli innesti dei tubi
	m.prism_y((cx, 0, cz), 0.14, 6, soffitto - 0.03, soffitto, "ferro")
	col.box((cx - r, 0, cz + 0.08 - r), (cx + r, 0.85, cz + 0.08 + r), "pietra")


# --- l'acqua ------------------------------------------------------------------
def acqua(house: House, extra: Mesh, col: Mesh, cx: float, zw: float) -> None:
	"""Il lavandino di pietra contro il muro a zw: la vasca resta, cambiano i tubi (con
	l'acqua che ne esce) e il rubinetto."""
	m = extra
	z1 = zw + 0.5
	# la vasca: fondo e quattro sponde, così dentro si vede l'acqua
	m.box((cx - 0.38, 0, zw), (cx + 0.38, 0.68, z1), "pietra")
	for a, b, c, d in ((-0.38, -0.3, zw, z1), (0.3, 0.38, zw, z1), (-0.3, 0.3, zw, zw + 0.08), (-0.3, 0.3, z1 - 0.08, z1)):
		m.box((cx + a, 0.68, c), (cx + b, 0.85, d), "pietra")

	def tubi(m: Mesh, colore: str, liquido: str, larghezza: float) -> None:
		m.box((cx - 0.3, 0.68, zw + 0.08), (cx + 0.3, 0.76, z1 - 0.08), liquido)
		# dal pavimento, accanto alla vasca, su per il muro e fin sopra il rubinetto
		w = larghezza / 2
		x = cx + 0.46
		m.box((x - w, 0, zw + 0.02), (x + w, 1.18 + w, zw + 0.02 + larghezza), colore)
		m.box((cx - w, 1.18 - w, zw + 0.02), (x - w, 1.18 + w, zw + 0.02 + larghezza), colore)

	prima = house.pezzo("acqua_tubi_prima")
	tubi(prima, "ruggine", "ruggine", 0.05)
	# la perdita: il tubo fasciato di stracci e la pozza per terra
	prima.box((cx + 0.415, 0.42, zw + 0.002), (cx + 0.505, 0.56, zw + 0.092), "verde_oliva")
	for k, (dx, dz, r) in enumerate(((0.5, 0.28, 0.2), (0.62, 0.4, 0.14), (0.42, 0.56, 0.13))):
		prima.prism_y((cx + dx, 0, zw + dz), r, 7, 0.04, 0.05 + k * 0.002, "ruggine", rot=k)
	dopo = house.pezzo("acqua_tubi_dopo")
	tubi(dopo, "rame", "acqua", 0.04)
	for y in (0.3, 0.85):
		dopo.box((cx + 0.425, y, zw), (cx + 0.495, y + 0.04, zw + 0.075), "ottone")

	def rubinetto(m: Mesh, colore: str, manopola: str) -> None:
		m.box((cx - 0.05, 1.12, zw + 0.055), (cx + 0.05, 1.24, zw + 0.085), colore)
		m.box((cx - 0.026, 1.155, zw + 0.085), (cx + 0.026, 1.205, zw + 0.27), colore)
		m.box((cx - 0.026, 1.07, zw + 0.22), (cx + 0.026, 1.155, zw + 0.27), colore)
		m.box((cx - 0.012, 1.205, zw + 0.14), (cx + 0.012, 1.25, zw + 0.165), colore)
		m.box((cx - 0.075, 1.25, zw + 0.135), (cx + 0.075, 1.275, zw + 0.17), manopola)

	rubinetto(house.pezzo("acqua_rubinetto_prima"), "ruggine", "ruggine")
	rubinetto(house.pezzo("acqua_rubinetto_dopo"), "ottone", "bianco")
	col.box((cx - 0.38, 0, zw), (cx + 0.38, 0.85, z1), "pietra")
