"""Genera le case del paese e la fontana in assets/modelli/.

Uso (dalla cartella del progetto):
    python3 tools/modelli/genera_case.py

Rigenera anche palette.png. Per cambiare una casa modifica il suo Style qui
sotto e rilancia lo script: Godot reimporta i .glb da solo.
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from arredo_interni import CONTENITORI, arreda_casa, bancone, fornello, latrina, letto, stufa, tavolata, tavolo_carte, vano_latrina  # noqa: E402
from edifici_paese import EDIFICI  # noqa: E402
from kit_casa import UP, House, Opening, Style, _slots  # noqa: E402
from lowpoly import GLASS, Mesh, by_normal, fix_coplanar, save_glb, write_palette  # noqa: E402
from stanze_paese import CASE, COMUNI  # noqa: E402
from vestito_casa import Interni, Vestito, ombre, suddividi  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets" / "modelli"


# --- Accessori ----------------------------------------------------------------
def legnaia(m: Mesh, col: Mesh, x: float, z: float, length: float, along_z: bool = True) -> None:
	"""Catasta di legna con tettoia, appoggiata a un muro."""
	d, h = 0.6, 1.6
	if along_z:
		mn, mx = (x - d, 0, z - length / 2), (x, h, z + length / 2)
	else:
		mn, mx = (x - length / 2, 0, z - d), (x + length / 2, h, z)
	ciocchi(m, mn, mx, along_z)
	m.box((mn[0] - 0.15, h + 0.15, mn[2] - 0.15), (mx[0] + 0.1, h + 0.22, mx[2] + 0.15), "piode_scura")
	for px, pz in [(mn[0] - 0.1, mn[2] - 0.1), (mn[0] - 0.1, mx[2] + 0.02)] if along_z else [(mn[0] - 0.1, mn[2] - 0.1), (mx[0] + 0.02, mn[2] - 0.1)]:
		m.box((px, 0, pz), (px + 0.08, h + 0.15, pz + 0.08), "trave")
	col.box(mn, mx, "pietra")


def ciocchi(m: Mesh, mn: tuple, mx: tuple, along_z: bool) -> None:
	"""I ciocchi impilati dentro la scatola mn–mx, senza la tettoia: roba sciolta, un
	giorno saranno oggetti da raccogliere."""
	x, z = (mx[0], (mn[2] + mx[2]) / 2) if along_z else ((mn[0] + mx[0]) / 2, mx[2])
	h = mx[1]
	d, length = (mx[0] - mn[0], mx[2] - mn[2]) if along_z else (mx[2] - mn[2], mx[0] - mn[0])
	# ciocchi veri: tondi e mezzi tondi impilati, con la testa chiara verso fuori
	rng = random.Random(round(x * 97 + z * 31))
	r = 0.088
	riga = 0
	yy = r
	while yy + r < h + 0.02:
		k = (r if riga % 2 == 0 else 2 * r)
		while k + r <= length + 0.01:
			rr = r * rng.uniform(0.82, 1.06)
			giro = rng.uniform(0, 1)
			spor = rng.uniform(-0.05, 0.03)
			lati = rng.choice((6, 7, 7, 8))
			if along_z:
				poly = [(mx[0], yy + math.sin(giro + math.tau * i / lati) * rr, mn[2] + k + math.cos(giro + math.tau * i / lati) * rr) for i in range(lati)]
				m.extrude(poly, (-(d + spor), 0, 0), lambda n: "ceppi" if abs(n[0]) > 0.9 else "corteccia")
			else:
				poly = [(mn[0] + k + math.cos(giro + math.tau * i / lati) * rr, yy + math.sin(giro + math.tau * i / lati) * rr, mx[2]) for i in range(lati)]
				m.extrude(poly, (0, 0, -(d + spor)), lambda n: "ceppi" if abs(n[2]) > 0.9 else "corteccia")
			k += 2 * r
		yy += r * 1.76
		riga += 1


def banco(m: Mesh, col: Mesh, x: float, z: float) -> tuple:
	"""Banco da intaglio con un ciocco, le statuine finite e le schegge per terra.
	Restituisce la postazione "intagliare" davanti al banco (si guarda verso −Z), sopra il
	ceppo-sgabello: l'animazione si fa da seduti (NpcSpot.SEATED)."""
	m.box((x - 0.8, 0.75, z - 0.3), (x + 0.8, 0.85, z + 0.3), "legno_chiaro")
	for dx in (-0.7, 0.62):
		for dz in (-0.22, 0.14):
			m.box((x + dx, 0, z + dz), (x + dx + 0.08, 0.75, z + dz + 0.08), "legno")
	# il ceppo che fa da sgabello, proprio dove si siede chi intaglia (la postazione)
	m.prism_y((x, 0, z + 0.7), 0.2, 7, 0.0, 0.45, by_normal("ceppi", "legno"))
	m.box((x - 0.3, 0.85, z - 0.05), (x - 0.05, 0.95, z + 0.05), "ceppi")
	# coltellino accanto al pezzo da intagliare
	m.box((x + 0.02, 0.85, z + 0.08), (x + 0.12, 0.87, z + 0.1), "manico_rosso")
	m.box((x + 0.12, 0.85, z + 0.085), (x + 0.2, 0.86, z + 0.095), "acciaio")
	# statuine finite in fila sul retro del banco: capre, un omino, un cane
	for k, (dx, hgt, tint) in enumerate([(-0.65, 0.16, "legno_chiaro"), (-0.5, 0.22, "legno"), (-0.36, 0.13, "legno_chiaro"), (0.35, 0.19, "noce"), (0.5, 0.14, "legno_chiaro"), (0.64, 0.24, "legno")]):
		cx, cz = x + dx, z - 0.2
		m.lathe([(0.0, 0.0), (0.04, 0.0), (0.035, hgt * 0.65), (0.0, hgt * 0.65)], 6, tint, center=(cx, 0.85, cz), rot=k)
		m.prism_y((cx, 0, cz), 0.028, 6, 0.85 + hgt * 0.65, 0.85 + hgt, tint, rot=k)
	# schegge e trucioli sotto il banco
	for k in range(7):
		a = k * 2.3
		px, pz = x - 0.4 + 0.12 * k, z + 0.1 + 0.15 * math.sin(a)
		m.obox((px, 0.01, pz), (math.cos(a), 0, math.sin(a)), (-math.sin(a), 0, math.cos(a)), 0.12, 0.03, 0.01, "legno_chiaro")
	col.box((x - 0.8, 0, z - 0.3), (x + 0.8, 0.85, z + 0.3), "pietra")
	return ("intagliare", x, 0.0, z + 0.7, 0.0)


def ceppo(oggetti: list, x: float, z: float, facing: tuple[float, float]) -> tuple:
	"""Ceppo per spaccare la legna con l'accetta sopra e i pezzi spaccati intorno.
	Non è più disegnato nel modello della casa: sono oggetti veri (`oggetti`, che
	genera_paese.py mette sotto Mobili): il ceppo si sposta afferrandolo, l'accetta e la
	legna si raccolgono. `facing` è la direzione (x, z) verso cui guarda chi spacca: la
	postazione sta dietro."""
	oggetti.append(("ceppo", x, 0.0, z, 0.0))
	# l'accetta posata di traverso sul ceppo
	oggetti.append(("accetta", x, 0.5, z, 0.6))
	# pezzi già spaccati per terra
	for dx, dz, a in [(0.6, 0.25, 0.3), (0.65, -0.3, 1.4), (-0.55, 0.5, 2.2), (0.45, 0.65, 0.9)]:
		oggetti.append(("legna", x + dx, 0.08, z + dz, a))
	fx, fz = facing
	n = math.hypot(fx, fz)
	fx, fz = fx / n, fz / n
	# yaw 0 = guarda verso −Z: direzione (−sin yaw, −cos yaw)
	return ("spaccare_legna", x - fx * 0.8, 0.0, z - fz * 0.8, math.atan2(-fx, -fz))


def portatile(m: Mesh, x: float, y: float, z: float, toward: tuple[float, float]) -> None:
	"""Portatile aperto sul tavolo; `toward` è la direzione (x, z) in cui guarda chi lo usa."""
	fx, fz = toward
	px, pz = -fz, fx  # di lato
	m.obox((x, y + 0.01, z), (px, 0, pz), (fx, 0, fz), 0.32, 0.22, 0.02, "acciaio_scuro")
	m.obox((x + fx * 0.11, y + 0.12, z + fz * 0.11), (px, 0, pz), (fx * 0.25, 1, fz * 0.25), 0.32, 0.22, 0.015, "acciaio_scuro")
	m.obox((x + fx * 0.1, y + 0.12, z + fz * 0.1), (px, 0, pz), (fx * 0.25, 1, fz * 0.25), 0.28, 0.18, 0.012, "pannello")


def macchina_fotografica(m: Mesh, x: float, y: float, z: float, toward: tuple[float, float]) -> None:
	"""Reflex nera con l'obiettivo puntato verso `toward` (x, z)."""
	fx, fz = toward
	px, pz = -fz, fx
	m.obox((x, y + 0.05, z), (px, 0, pz), (0, 1, 0), 0.14, 0.09, 0.07, "nero")
	m.obox((x - fx * 0.0, y + 0.11, z), (px, 0, pz), (0, 1, 0), 0.05, 0.03, 0.05, "nero")
	m.obox((x + fx * 0.06, y + 0.05, z + fz * 0.06), (px, 0, pz), (0, 1, 0), 0.06, 0.06, 0.06, "acciaio_scuro")


def treppiede(m: Mesh, col: Mesh, x: float, z: float, toward: tuple[float, float]) -> tuple:
	"""Treppiede con la macchina fotografica puntata verso `toward`; postazione "fotografare" dietro."""
	fx, fz = toward
	n = math.hypot(fx, fz)
	fx, fz = fx / n, fz / n
	top = 1.35
	for k in range(3):
		a = k * math.tau / 3 + 0.4
		fxl, fzl = x + 0.32 * math.cos(a), z + 0.32 * math.sin(a)
		m.obox(((x + fxl) / 2, top / 2, (z + fzl) / 2), (fxl - x, -top, fzl - z), (-math.sin(a), 0, math.cos(a)), math.hypot(0.32, top), 0.025, 0.025, "acciaio_scuro")
	macchina_fotografica(m, x, top, z, (fx, fz))
	col.box((x - 0.15, 0, z - 0.15), (x + 0.15, top, z + 0.15), "legno")
	return ("fotografare", x - fx * 0.55, 0.0, z - fz * 0.55, math.atan2(-fx, -fz))


def libro(m: Mesh, x: float, y: float, z: float, rot: float, cover: str = "nero", w: float = 0.14, d: float = 0.2, h: float = 0.035, ribbon: bool = False) -> None:
	"""Libro chiuso appoggiato in piano (breviario se nero col segnalibro rosso)."""
	u = (math.cos(rot), 0, math.sin(rot))
	v = (-math.sin(rot), 0, math.cos(rot))
	m.obox((x, y + h / 2, z), u, (0, 1, 0), w, h, d, cover)
	m.obox((x + u[0] * 0.006, y + h / 2, z + u[2] * 0.006), u, (0, 1, 0), w - 0.006, h * 0.7, d + 0.002, "crema")
	if ribbon:
		m.obox((x + v[0] * (d / 2 + 0.03), y + 0.003, z + v[2] * (d / 2 + 0.03)), u, v, 0.012, 0.06, 0.004, "rosso_scuri")


def seat_front(seat: tuple, dist: float) -> tuple[float, float, tuple[float, float]]:
	"""Punto davanti a un posto a sedere (x, y, z, yaw) e la direzione in cui guarda."""
	sx, _sy, sz, yaw = seat
	fx, fz = -math.sin(yaw), -math.cos(yaw)
	return sx + fx * dist, sz + fz * dist, (fx, fz)


def zappa(m: Mesh, x: float, z: float, lean_x: float) -> None:
	"""Zappa appoggiata (il manico pende di lean_x verso +X o −X)."""
	top = (x + lean_x, 1.15, z)
	mid = ((x + top[0]) / 2, 0.6, z)
	length = math.hypot(lean_x, 1.15)
	m.obox(mid, (lean_x, 1.15, 0), (0, 0, 1), length, 0.04, 0.04, "legno_chiaro")
	m.obox((x, 0.08, z), (0, 1, 0), (0, 0, 1), 0.16, 0.2, 0.025, "ferro")


def innaffiatoio(m: Mesh, x: float, y: float, z: float) -> None:
	"""Annaffiatoio di latta col beccuccio lungo verso +X."""
	m.lathe([(0.0, 0.0), (0.12, 0.0), (0.11, 0.24), (0.0, 0.24)], 8, "acciaio", center=(x, y, z))
	m.obox((x + 0.2, y + 0.2, z), (1, 1.1, 0), (0, 0, 1), 0.3, 0.03, 0.03, "acciaio")
	m.prism_y((x + 0.31, 0, z), 0.04, 6, y + 0.3, y + 0.34, "acciaio_scuro")
	m.obox((x - 0.03, y + 0.3, z), (1, 0, 0), (0, 1, 0), 0.2, 0.08, 0.02, "acciaio_scuro")


def ortaggi(m: Mesh, x0: float, x1: float, z: float, y: float, kind: int) -> None:
	"""Una fila di ortaggi lungo X: 0 cavoli, 1 insalata, 2 pomodori sui tutori, 3 carote."""
	step = (0.42, 0.3, 0.5, 0.22)[kind]
	x = x0 + step / 2
	while x < x1 - step / 3:
		if kind == 0:
			m.prism_y((x, 0, z), 0.15, 6, y, y + 0.12, "verde_cavolo", rot=x)
			m.prism_y((x, 0, z), 0.09, 6, y + 0.12, y + 0.2, "verde_cavolo", rot=x + 0.5)
		elif kind == 1:
			m.prism_y((x, 0, z), 0.1, 5, y, y + 0.1, by_normal("verde_foglia", "erba"), rot=x)
		elif kind == 2:
			m.box((x - 0.015, y, z - 0.015), (x + 0.015, y + 0.9, z + 0.015), "legno_chiaro")
			m.prism_y((x, 0, z), 0.12, 5, y + 0.1, y + 0.7, "erba_scura", rot=x)
			for k, hy in enumerate((0.35, 0.55)):
				dx = 0.1 if k % 2 == 0 else -0.09
				m.prism_y((x + dx, 0, z + 0.06), 0.045, 6, y + hy, y + hy + 0.08, "pomodoro")
		else:
			m.prism_y((x, 0, z), 0.05, 4, y, y + 0.16, "verde_foglia", rot=x)
		x += step


def orto(m: Mesh, col: Mesh, x0: float, z0: float, x1: float, z1: float, gate: str = "x0") -> list:
	"""Orto recintato con aiuole rialzate lungo X e vialetti in mezzo; il cancelletto è
	sul lato `gate` ("x0" o "x1"), dove un vialetto di traverso porta a tutti gli altri.
	Restituisce le postazioni "zappare" (tipo, x, y, z, yaw): una per vialetto,
	davanti all'aiuola che sta verso −Z."""
	m.box((x0, 0, z0), (x1, 0.03, z1), "terra")
	cross = 0.8
	bx0, bx1 = (x0 + cross, x1 - 0.25) if gate == "x0" else (x0 + 0.25, x1 - cross)
	margin, path = 0.15, 0.7
	avail = (z1 - z0) - 2 * margin
	n = max(1, int((avail + path) / (0.9 + path)))
	bed = (avail - path * (n - 1)) / n
	stations = []
	for i in range(n):
		a = z0 + margin + i * (bed + path)
		b = a + bed
		# cornice di assi e terra smossa
		m.box((bx0, 0.03, a), (bx1, 0.24, b), by_normal("terra", "legno_vecchio"))
		col.box((bx0, 0, a), (bx1, 0.24, b), "pietra")
		for j in range(2 if bed > 0.7 else 1):
			zz = a + bed * (j + 1) / (3 if bed > 0.7 else 2)
			ortaggi(m, bx0 + 0.05, bx1 - 0.05, zz, 0.24, (i * 2 + j) % 4)
		if i > 0:
			stations.append(("zappare", (bx0 + bx1) / 2, 0.0, a - path / 2, 0.0))
	# steccato con il cancelletto (un varco) a metà del lato del cancello
	gx = x0 if gate == "x0" else x1
	gz0, gz1 = (z0 + z1) / 2 - 0.5, (z0 + z1) / 2 + 0.5
	sides = [(x0, z0, x1, z0), (x0, z1, x1, z1)]
	for sx in (x0, x1):
		if sx == gx:
			sides += [(sx, z0, sx, gz0), (sx, gz1, sx, z1)]
		else:
			sides.append((sx, z0, sx, z1))
	for (ax, az, bx, bz) in sides:
		length = math.hypot(bx - ax, bz - az)
		k = max(1, int(length / 0.5))
		for i in range(k + 1):
			px = ax + (bx - ax) * i / k
			pz = az + (bz - az) * i / k
			m.box((px - 0.03, 0, pz - 0.03), (px + 0.03, 0.8, pz + 0.03), "legno_vecchio")
		if az == bz:
			m.box((ax, 0.6, az - 0.02), (bx, 0.66, az + 0.02), "legno_vecchio")
			col.box((ax, 0, az - 0.03), (bx, 0.8, az + 0.03), "pietra")
		else:
			m.box((ax - 0.02, 0.6, az), (ax + 0.02, 0.66, bz), "legno_vecchio")
			col.box((ax - 0.03, 0, az), (ax + 0.03, 0.8, bz), "pietra")
	# cancelletto spalancato, ripiegato contro lo steccato dalla parte di fuori
	inward = 1 if gate == "x0" else -1
	ox = gx - inward * 0.06
	m.box((min(ox, ox - inward * 0.03), 0.1, gz0 - 0.95), (max(ox, ox - inward * 0.03), 0.75, gz0 - 0.05), "legno_vecchio")
	# attrezzi: zappa contro lo steccato in fondo, annaffiatoio vicino al cancello
	far = x1 if gate == "x0" else x0
	zappa(m, far - inward * 0.18, z0 + 0.6, inward * 0.12)
	innaffiatoio(m, gx + inward * 0.4, 0.03, z0 + margin + 0.25)
	return stations


def cassetta_posta(m: Mesh, x: float, y: float, z: float) -> None:
	m.box((x - 0.18, y, z), (x + 0.18, y + 0.3, z + 0.14), "giallo")
	m.box((x - 0.12, y + 0.24, z + 0.14), (x + 0.12, y + 0.26, z + 0.15), "nero")


def meridiana(m: Mesh, x: float, y: float, z: float) -> None:
	"""Meridiana in facciata: la lastra ocra con la cornice, le ore in rilievo e lo gnomone."""
	m.box((x - 0.62, y - 0.55, z), (x + 0.62, y + 0.55, z + 0.075), "concio_a")
	m.box((x - 0.56, y - 0.49, z), (x + 0.56, y + 0.49, z + 0.095), "calce_ocra")
	for i in range(7):
		a = math.radians(-60 + i * 20)
		m.obox((x + math.sin(a) * 0.44, y + 0.3 - math.cos(a) * 0.44, z + 0.1), (math.sin(a), -math.cos(a), 0), (math.cos(a), math.sin(a), 0), 0.3, 0.035, 0.03, "scuro_rosso")
	m.obox((x, y + 0.2, z + 0.2), (0, -0.5, 0.5), (1, 0, 0), 0.4, 0.03, 0.03, "ferro")


def pannello_solare(m: Mesh, house: House) -> None:
	st = house.st
	tan = house.tan
	x0, x1 = st.width * 0.12, st.width * 0.4
	for z0 in (-1.2, 0.2):
		z1 = z0 + 1.0
		y0 = house.h_ridge - x1 * tan + st.roof_t + 0.06
		y1 = house.h_ridge - x0 * tan + st.roof_t + 0.06
		prof = [(x1, y0, z0), (x0, y1, z0), (x0, y1 + 0.05, z0), (x1, y0 + 0.05, z0)]
		m.extrude(prof, (0, 0, z1 - z0), by_normal("pannello", "ferro"))


def antenna(m: Mesh, house: House) -> None:
	y = house.h_ridge + house.st.roof_t
	z = house.st.depth / 2 - 0.5
	m.box((-0.03, y, z - 0.03), (0.03, y + 1.4, z + 0.03), "ferro")
	for i, w in enumerate((0.9, 0.7, 0.5)):
		m.box((-w / 2, y + 0.9 + i * 0.18, z - 0.015), (w / 2, y + 0.93 + i * 0.18, z + 0.015), "ferro")


def rastrelliere_fieno(m: Mesh, house: House) -> None:
	"""Pertiche orizzontali sotto la gronda, dove i walser seccavano il fieno."""
	st = house.st
	for sx in (-1, 1):
		x = sx * (st.width / 2 + 0.35)
		for i in range(3):
			y = st.h_ground + 0.5 + i * 0.6
			m.box((x - 0.04, y, -st.depth / 2), (x + 0.04, y + 0.08, st.depth / 2), "legno_chiaro")
		for z in (-st.depth / 2 + 0.3, 0.0, st.depth / 2 - 0.3):
			m.box((x - 0.05 - sx * 0.15, st.h_ground + 0.3, z - 0.05), (x + 0.05, st.h_ground + 0.38, z + 0.05), "trave")
		if sx > 0:
			m.box((x - 0.12, st.h_ground + 1.2, -1.5), (x + 0.12, st.h_ground + 1.6, 1.0), "fieno")


def rascard(house: House, m: Mesh, col: Mesh, cx: float, cz: float) -> None:
	"""Granaio valdostano su 'funghi' di pietra: pilastrini con una lastra in cima."""
	w, d = 3.0, 3.4
	for sx in (-1, 1):
		for sz in (-1, 1):
			x, z = cx + sx * (w / 2 - 0.3), cz + sz * (d / 2 - 0.3)
			m.prism_y((x, 0, z), 0.16, 6, 0.0, 0.8, "pietra")
			m.prism_y((x, 0, z), 0.42, 8, 0.8, 0.9, "pietra_chiara", rot=0.2)
	y0 = 0.9
	m.box((cx - w / 2, y0, cz - d / 2), (cx + w / 2, y0 + 2.0, cz + d / 2), "asse_scura_b")
	m.box((cx - 0.4, y0 + 0.1, cz + d / 2), (cx + 0.4, y0 + 1.6, cz + d / 2 + 0.13), "asse_grigia_a")
	ridge = y0 + 2.0 + 0.9
	# tronchi, timpani e tetto di lose sono quelli delle case, in piccolo (vestito_casa.py)
	st = Style(width=w, depth=d, h_ground=0.0, h_upper=2.0, pitch_deg=31, overhang=0.45, upper_mat="legno_scuro", gable_mat="legno_scuro", balcony=False, chimney=False)
	house.annessi.append((House(st), (cx, y0, cz)))
	col.box((cx - w / 2, 0, cz - d / 2), (cx + w / 2, ridge, cz + d / 2), "pietra")


def recinto(m: Mesh, col: Mesh, x0: float, z0: float, x1: float, z1: float, gap: tuple | None = None) -> None:
	"""Staccionata a due traversi (per le capre)."""
	sides = [((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))]
	for (ax, az), (bx, bz) in sides:
		length = math.hypot(bx - ax, bz - az)
		n = max(1, int(length / 1.5))
		for i in range(n + 1):
			px, pz = ax + (bx - ax) * i / n, az + (bz - az) * i / n
			if gap and gap[0] <= px <= gap[1] and abs(pz - z1) < 1e-3:
				continue
			m.box((px - 0.06, 0, pz - 0.06), (px + 0.06, 1.1, pz + 0.06), "legno_vecchio")
		segs = [((ax, az), (bx, bz))]
		if gap and az == bz == z1:
			lo, hi = sorted((ax, bx))
			segs = [((lo, az), (gap[0], az)), ((gap[1], az), (hi, az))]
		for (sx0, sz0), (sx1, sz1) in segs:
			for y in (0.45, 0.9):
				if sz0 == sz1:
					lo, hi = sorted((sx0, sx1))
					m.box((lo, y, sz0 - 0.03), (hi, y + 0.08, sz0 + 0.03), "legno_vecchio")
				else:
					lo, hi = sorted((sz0, sz1))
					m.box((sx0 - 0.03, y, lo), (sx0 + 0.03, y + 0.08, hi), "legno_vecchio")
			if sz0 == sz1:
				lo, hi = sorted((sx0, sx1))
				col.box((lo, 0, sz0 - 0.05), (hi, 1.1, sz0 + 0.05), "pietra")
			else:
				lo, hi = sorted((sz0, sz1))
				col.box((sx0 - 0.05, 0, lo), (sx0 + 0.05, 1.1, hi), "pietra")


def edera(m: Mesh, house: House, seed: int = 3) -> None:
	"""Chiazze d'edera sui muri della casa abbandonata."""
	import random

	rng = random.Random(seed)
	st = house.st
	for side in ("left", "back", "front"):
		wall = house.walls[side]
		for _i in range(4):
			s = rng.uniform(0.3, wall.length - 0.6)
			y = rng.uniform(0.0, 2.2)
			w, h = rng.uniform(0.4, 1.0), rng.uniform(0.6, 1.8)
			color = "edera" if rng.random() < 0.7 else "muschio"
			m.obox(wall.point(s + w / 2, y + h / 2, 0.04), wall.u, (0, 1, 0), w, h, 0.05, color)


def sacco(m: Mesh, col: Mesh, x: float, z: float, h: float = 0.55, r: float = 0.24, rot: float = 0.0) -> None:
	"""Sacco di juta pieno di qualcosa, legato in cima."""
	m.prism_y((x, 0, z), r, 7, 0.0, h * 0.75, by_normal("cartone", "fieno"), rot=rot)
	m.prism_y((x, 0, z), r * 0.8, 7, h * 0.75, h * 0.92, "cartone", rot=rot)
	m.prism_y((x, 0, z), r * 0.25, 5, h * 0.92, h, "cartone", rot=rot)
	m.prism_y((x, 0, z), r * 0.27, 5, h * 0.9, h * 0.94, "legno_scuro", rot=rot)
	col.box((x - r, 0, z - r), (x + r, h * 0.8, z + r), "pietra")


def macchia(m: Mesh, x: float, z: float, r: float, seed: int, y: float = 0.045, color: str = "macchia") -> None:
	"""Macchia scura sul pavimento: qualche poligono schiacciato e sovrapposto."""
	import random
	rng = random.Random(seed)
	for k in range(4):
		dx, dz = rng.uniform(-r, r) * 0.6, rng.uniform(-r, r) * 0.6
		m.prism_y((x + dx, 0, z + dz), r * rng.uniform(0.35, 0.7), 6, y + k * 0.001, y + k * 0.001 + 0.004, color, rot=rng.uniform(0, 3))


def cantina_ernesto(h: House, m: Mesh, col: Mesh) -> None:
	"""La cantina nel sottoscala di Ernesto: sacchi, attrezzi, macchie e una botola."""
	ex0, ez0, ex1, ez1 = h.cellar["inside"]
	wall_x = ex0 if h.st.stair_side < 0 else ex1  # muro esterno della casa
	inward = 1 if h.st.stair_side < 0 else -1
	cx = (ex0 + ex1) / 2
	# pavimento di terra battuta (copre la pietra della casa)
	m.box((ex0, 0.04, ez0), (ex1, 0.045, ez1), "terra")
	# sacchi verso il fondo, ma solo dove sotto la scala c'è posto: più vicino al piede
	# la rampa è più bassa del sacco, che spuntava dai gradini e fermava chi saliva
	sacco(m, col, cx, ez1 - 1.3, 0.5, 0.24, 0.3)
	sacco(m, col, cx + 0.05, ez1 - 1.8, 0.6, 0.26, 1.1)
	sacco(m, col, cx - 0.12, ez1 - 2.3, 0.55, 0.22, 2.0)
	# un sacco aperto con la calce che esce
	m.prism_y((cx + 0.1, 0, ez1 - 0.95), 0.18, 7, 0.0, 0.2, by_normal("cartone", "fieno"))
	m.prism_y((cx + 0.15, 0, ez1 - 0.75), 0.2, 6, 0.045, 0.06, "intonaco_bianco")
	# attrezzi appesi al muro esterno: pala, piccone, una sega, un rotolo di corda
	wx = wall_x + inward * 0.05
	z = ez0 + 0.45
	m.box((wx - 0.02, 0.4, z - 0.02), (wx + 0.02, 1.7, z + 0.02), "legno")
	m.box((wx - 0.02, 0.15, z - 0.12), (wx + 0.02, 0.45, z + 0.12), "acciaio_scuro")
	z = ez0 + 0.8
	m.box((wx - 0.02, 0.5, z - 0.02), (wx + 0.02, 1.6, z + 0.02), "legno")
	m.box((wx - 0.03, 1.55, z - 0.3), (wx + 0.03, 1.62, z + 0.3), "ruggine")
	m.box((wx - 0.01, 1.2, ez0 + 1.15), (wx + 0.01, 1.32, ez0 + 1.55), "acciaio")
	m.prism_y((wx + inward * 0.08, 0, ez0 + 1.25), 0.12, 8, 0.9, 0.98, "fieno")
	m.box((wx - 0.02, 1.75, ez0 + 0.3), (wx + 0.04, 1.78, ez0 + 1.4), "legno_scuro")  # mensola
	# un lume a petrolio sulla mensola
	m.prism_y((wx + inward * 0.06, 0, ez0 + 0.6), 0.05, 6, 1.78, 1.92, "ottone")
	m.prism_y((wx + inward * 0.06, 0, ez0 + 0.6), 0.035, 6, 1.92, 2.0, "vetro_lume")
	# macchie sospette: a terra, sotto i sacchi e vicino alla botola; un'impronta di mano sulle assi
	macchia(m, cx, ez0 + 0.55, 0.3, 1)
	macchia(m, cx - 0.1, ez1 - 1.2, 0.35, 2)
	macchia(m, cx + 0.15, ez0 + 1.95, 0.25, 3)
	room_x = ex1 if h.st.stair_side < 0 else ex0
	m.box((room_x - inward * 0.005 - 0.003, 0.7, ez0 + 0.95), (room_x - inward * 0.005 + 0.003, 0.95, ez0 + 1.05), "macchia")
	# telaio di ferro della botola, con l'anello e una catena col lucchetto
	td = h.cellar["trapdoor"]
	tx0, tz = td["hinge"][0], td["hinge"][2]
	m.box((tx0 - 0.05, 0.04, tz - 0.75), (tx0 + 0.75, 0.05, tz + 0.05), "ferro")


# --- Le case ------------------------------------------------------------------
def casa_ernesto() -> tuple[House, Mesh, Mesh]:
	"""Baita in pietra a secco, bassa e chiusa come il suo padrone."""
	st = Style(
		width=7.6, depth=9.3, h_ground=2.7, h_upper=2.2, pitch_deg=30, piante=True,
		upper_mat="pietra", gable_mat="pietra", upper_inner_mat="intonaco_sporco",
		inner_mat="intonaco_sporco", floor_mat="ceppi",
		shutter_mat="legno", frame_mat="pietra_chiara", log_corners=False, balcony=False,
		windows={"front": 1, "back": 1, "left": 1, "right": 1},
		upper_windows={"front": 1, "back": 1},
		door_s=0.66, cellar=True,
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_casa(h, extra, col, "casa", double_bed=True)  # Ernesto e Ines
	# Michele dorme di sopra, nella stanzetta dietro, sulla brandina contro il muro di fondo
	# (scheda 14; la camera di Michele, scheda 20)
	r = h.vani["retro"]
	s = -st.stair_side
	free = s * (st.width / 2 - st.wall_t)
	lo, hi = sorted((free, free - s * 0.95))
	h.punti.setdefault("postazioni", []).extend(letto(extra, col, lo, hi, r["z0"] + 0.06, r["z0"] + 1.86, st.h_ground))
	h.punti.setdefault("letti_extra", {})["michele"] = ((lo + hi) / 2 - s * 0.9, st.h_ground, r["z0"] + 0.95)
	h.punti["letto_michele"] = ((lo + hi) / 2, st.h_ground + 0.5, r["z0"] + 1.0)
	cantina_ernesto(h, extra, col)
	ex0, ez0, ex1, ez1 = h.cellar["inside"]
	h.punti["cantina"] = ((ex0 + ex1) / 2, 0.3, (ez0 + ez1) / 2)
	legnaia(extra, col, -st.width / 2, -0.3, 3.0)
	post = h.punti.setdefault("postazioni", [])
	# il ceppo davanti alla catasta: si spacca guardando verso la legnaia (+X)
	post.append(ceppo(h.punti.setdefault("oggetti", []), -st.width / 2 - 1.6, -0.3, (1.0, 0.0)))
	post.append(banco(extra, col, -1.0, st.depth / 2 + 1.6))
	post += orto(extra, col, st.width / 2 + 1.0, -2.8, st.width / 2 + 4.2, 1.6)
	return h, extra, col


def casa_rosa() -> tuple[House, Mesh, Mesh]:
	"""Casa intonacata color rosa antico, balcone in ferro con i gerani."""
	st = Style(
		width=8.2, depth=9.6, h_ground=2.9, h_upper=2.5, pitch_deg=28, piante=True,
		ground_mat="intonaco_rosa", upper_mat="intonaco_rosa", gable_mat="intonaco_rosa",
		upper_inner_mat="intonaco_bianco", floor_mat="ceppi", upper_floor_mat="legno_chiaro",
		shutter_mat="verde_scuri", frame_mat="intonaco_bianco", log_corners=False, quoins=True,
		balcony=True, balcony_mat="ferro", stair_side=1, door_s=0.3,
		windows={"front": 1, "back": 2, "left": 2, "right": 1},
		upper_windows={"front": 2, "back": 2, "left": 1, "right": 1},
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_casa(h, extra, col, "casa", double_bed=True)  # Rosa e Gigi
	ds = -st.width / 2 + st.door_s * st.width
	cassetta_posta(extra, ds + 0.95, 1.2, st.depth / 2)
	return h, extra, col


def casa_don_livio() -> tuple[House, Mesh, Mesh]:
	"""Canonica bianca e simmetrica, con la meridiana in facciata."""
	st = Style(
		width=8.4, depth=9.6, h_ground=2.9, h_upper=2.6, pitch_deg=26, piante=True,
		ground_mat="intonaco_bianco", upper_mat="intonaco_bianco", gable_mat="intonaco_bianco",
		inner_mat="intonaco_ocra", upper_inner_mat="intonaco_bianco",
		floor_mat="ceppi", upper_floor_mat="legno",
		shutter_mat="verde_scuri", frame_mat="pietra_chiara", log_corners=False, quoins=True,
		balcony=False, door_s=0.5, stair_side=-1,
		windows={"front": 2, "back": 2, "left": 1, "right": 1},
		upper_windows={"front": 2, "back": 2, "left": 1, "right": 1},
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_casa(h, extra, col, "casa")
	meridiana(extra, 0.0, st.h_ground + 1.3, st.depth / 2)
	# panchina di pietra accanto alla porta
	extra.box((1.0, 0, st.depth / 2 + 0.1), (2.4, 0.45, st.depth / 2 + 0.5), "pietra_chiara")
	col.box((1.0, 0, st.depth / 2 + 0.1), (2.4, 0.45, st.depth / 2 + 0.5), "pietra")
	post = h.punti.setdefault("postazioni", [])
	# il breviario sulla panchina: don Livio legge seduto al sole, guardando la piazza
	libro(extra, 2.15, 0.45, st.depth / 2 + 0.3, 0.2, "nero", ribbon=True)
	post.append(("leggere", 1.6, 0.0, st.depth / 2 + 0.3, math.pi))
	# e in casa, a tavola: breviario aperto davanti al primo posto e una pila di libri
	seat = h.punti["sedili"][0]
	bx, bz, d = seat_front(seat, 0.45)
	libro(extra, bx, 0.78, bz, 0.0, "rosso_scuri", w=0.2, d=0.28, h=0.03)
	for k, cover in enumerate(("legno_scuro", "verde_scuri", "nero")):
		libro(extra, bx + d[0] * 0.15 - d[1] * 0.42, 0.78 + k * 0.04, bz + d[1] * 0.15 + d[0] * 0.42, 0.15 * k, cover, w=0.16, d=0.23, h=0.04)
	post.append(("leggere", *seat))
	# l'orto della canonica, dietro casa (il cancelletto verso la finestra sul retro)
	post += orto(extra, col, -st.width / 2 + 0.3, -st.depth / 2 - 4.4, 0.6, -st.depth / 2 - 1.2, gate="x1")
	return h, extra, col


def casa_giulia() -> tuple[House, Mesh, Mesh]:
	"""Casa walser del nonno: base in pietra, tronchi scuri, mezza ristrutturata."""
	st = Style(
		width=7.8, depth=9.4, h_ground=2.7, h_upper=2.5, pitch_deg=34, overhang=0.8, piante=True,
		ground_mat="pietra", upper_mat="legno_scuro", gable_mat="legno_scuro",
		upper_inner_mat="legno", floor_mat="legno_chiaro", upper_floor_mat="legno_chiaro",
		shutter_mat=None, frame_mat="legno_chiaro", log_corners=True, balcony=True,
		balcony_mat="legno", stair_side=-1, door_s=0.68,
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_casa(h, extra, col, "casa")
	rastrelliere_fieno(extra, h)
	pannello_solare(extra, h)
	antenna(extra, h)
	post = h.punti.setdefault("postazioni", [])
	# a tavola: il portatile davanti al primo posto, la macchina fotografica accanto
	seat = h.punti["sedili"][0]
	lx, lz, d = seat_front(seat, 0.42)
	portatile(extra, lx, 0.78, lz, d)
	macchina_fotografica(extra, lx - d[1] * 0.32, 0.78, lz + d[0] * 0.32, d)
	libro(extra, lx + d[1] * 0.3, 0.78, lz - d[0] * 0.3, 0.3, "azzurro", w=0.12, d=0.17, h=0.015)
	post.append(("scrivere", *seat))
	# dietro casa il treppiede puntato verso le montagne (−Z)
	post.append(treppiede(extra, col, -1.8, -st.depth / 2 - 2.6, (0.0, -1.0)))
	return h, extra, col


def casa_ottavio() -> tuple[House, Mesh, Mesh]:
	"""Stalla in pietra con l'abitazione sopra, il rascard e il recinto delle capre."""
	st = Style(
		width=8.4, depth=9.4, h_ground=2.8, h_upper=2.3, pitch_deg=30, overhang=0.7, piante=True,
		ground_mat="pietra", upper_mat="legno_vecchio", gable_mat="legno_vecchio",
		inner_mat="pietra", upper_inner_mat="legno_vecchio", floor_mat="paglia",
		upper_floor_mat="legno", shutter_mat="rosso_scuri", frame_mat="legno_vecchio",
		log_corners=True, balcony=True, balcony_mat="legno_vecchio", door_s=0.6,
		windows={"front": 1, "back": 0, "left": 1, "right": 1},
		upper_windows={"back": 1, "left": 1},
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_casa(h, extra, col, "stalla")
	rascard(h, extra, col, st.width / 2 + 3.2, -1.5)
	recinto(extra, col, -st.width / 2 - 6.5, -3.5, -st.width / 2 - 1.0, 3.5, gap=(-st.width / 2 - 4.5, -st.width / 2 - 3.0))
	# mangiatoia e balle di fieno
	extra.box((-st.width / 2 - 4.0, 0, -3.0), (-st.width / 2 - 2.2, 0.6, -2.4), by_normal("fieno", "legno_vecchio"))
	# sgabello da mungitura a tre piedi e secchio del latte, vicino alla mangiatoia
	mx, mz = -st.width / 2 - 3.1, -1.5
	extra.prism_y((mx, 0, mz), 0.15, 8, 0.3, 0.35, "legno")
	for k in range(3):
		a = k * math.tau / 3
		extra.obox((mx + 0.09 * math.cos(a), 0.15, mz + 0.09 * math.sin(a)), (0, 1, 0), (1, 0, 0), 0.035, 0.3, 0.035, "legno_scuro")
	extra.lathe([(0.0, 0.0), (0.12, 0.0), (0.15, 0.28), (0.0, 0.28)], 8, "acciaio", center=(mx + 0.45, 0.0, mz - 0.1))
	# (tipo, x, y, z, yaw, luogo): si munge seduti sullo sgabello, verso la mangiatoia
	h.punti.setdefault("postazioni", []).append(("mungere", mx, 0.0, mz, 0.0, "stalla"))
	# la latrina di assi accanto alla stalla, per chi lavora fuori tutto il giorno
	wc = latrina(extra, col, -st.width / 2 - 1.5, st.depth / 2 + 1.6, doors=h.doors)
	h.vani["latrina"] = vano_latrina(wc)
	h.punti["postazioni"].append((*wc, "stalla"))
	h.mobili.append({"activity": "gabinetto", "name": "Latrina", "pos": wc[1:4], "size": (1.3, 0.45, 0.5)})
	for i in range(3):
		x = st.width / 2 + 1.0 + i * 1.1
		extra.box((x, 0, 2.2), (x + 1.0, 0.5, 2.8), "fieno")
	extra.box((st.width / 2 + 1.5, 0.5, 2.2), (st.width / 2 + 2.5, 1.0, 2.8), "fieno")
	col.box((st.width / 2 + 1.0, 0, 2.2), (st.width / 2 + 4.3, 1.0, 2.8), "pietra")
	return h, extra, col


def casa_giocatore() -> tuple[House, Mesh, Mesh]:
	"""La casa della zia: stessa struttura, ma in rovina. Da ristrutturare."""
	# TODO(milestone 5): varianti "ristrutturate" di tetto, scuri e vetri, legate ai lavori del giocatore.
	st = Style(
		width=7.6, depth=9.4, ground_mat="pietra", upper_mat="legno_vecchio", piante=True,
		gable_mat="legno_vecchio", inner_mat="intonaco_sporco", upper_inner_mat="legno_vecchio",
		floor_mat="pietra", upper_floor_mat="legno_vecchio", shutter_mat="verde_scuri",
		frame_mat="intonaco_sporco", balcony=True, balcony_mat="legno_vecchio",
		ruined=True, glass=False, door_s=0.35, stair_side=1,
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	h.punti = arreda_casa(h, extra, col, "rovina")
	edera(extra, h)
	# piode cadute a terra
	hw, hd = st.width / 2, st.depth / 2
	for x, z, a in ([(hw - 0.6, hd + 0.5, 0.3), (hw + 0.6, hd - 1.2, 1.1), (-hw - 0.6, -2.0, 2.0), (hw + 0.6, -1.0, 0.7)]):
		extra.prism_y((x, 0, z), 0.35, 5, 0.0, 0.07, "piode_scura", rot=a)
	return h, extra, col


def osteria() -> tuple[House, Mesh, Mesh]:
	"""Osteria "Al Cervo": grande, intonaco ocra, insegna con le corna sopra la porta."""
	st = Style(
		width=9.0, depth=8.0, h_ground=3.0, h_upper=2.4, pitch_deg=26,
		ground_mat="intonaco_ocra", upper_mat="intonaco_ocra", gable_mat="intonaco_ocra",
		inner_mat="intonaco_bianco", upper_inner_mat="intonaco_bianco",
		floor_mat="ceppi", upper_floor_mat="legno",
		shutter_mat="rosso_scuri", frame_mat="intonaco_bianco", log_corners=False, quoins=True,
		balcony=False, stair_side=-1, door_s=0.5, open_window=False,
		windows={"front": 2, "back": 1, "left": 1, "right": 2},
		upper_windows={"front": 3, "back": 2, "left": 1, "right": 1},
	)
	h = House(st).build()
	extra, col = Mesh(), Mesh()
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	# bancone sul fondo a destra, tavolate nella sala, stufa nell'angolo
	bancone(extra, col, 0.7, xi - 0.05, -zi + 1.5, -zi)
	sedili = tavolata(extra, col, -1.8, -0.7)
	sedili += tavolata(extra, col, -1.8, 1.8)
	carte = tavolata(extra, col, 3.0, 1.5, half_z=0.6)
	sedili += carte
	# il tavolo del giovedì: partita a carte già iniziata
	tavolo_carte(extra, 3.0, 1.5)
	# cucina sul fondo, a sinistra del bancone
	cucina = fornello(extra, col, -1.2, -0.1, -zi)  # tra fornello e bancone si passa (0,8 m)
	stufa(extra, col, -xi + 0.4, -zi + 0.4, st.h_ground - 0.2)
	h.stufa = (-xi + 0.4, -zi + 0.4)
	# la dispensa di Rosa: contro il muro di destra, subito davanti al bancone. Quello
	# che vende sta qui (WorldState.stock_of): chi lo prende senza pagare ruba.
	h.contenitori.append({"kind": "credenza", "pos": (xi - 0.24, 0.0, -zi + 2.35), "rot": -math.pi / 2, "name": "Dispensa dell'osteria"})
	# insegna sopra la porta, con le corna del cervo
	y = 2.62
	extra.box((-1.2, y - 0.25, D / 2), (1.2, y + 0.25, D / 2 + 0.15), "asse_scura_a")
	extra.box((-1.25, y - 0.3, D / 2), (1.25, y - 0.25, D / 2 + 0.17), "asse_miele_b")
	for sx in (-1, 1):
		base = (sx * 0.3, y + 0.25, D / 2 + 0.1)
		extra.obox((base[0] + sx * 0.12, base[1] + 0.2, base[2]), (sx * 0.5, 1, 0), (0, 0, 1), 0.06, 0.45, 0.06, "crema")
		extra.obox((base[0] + sx * 0.32, base[1] + 0.3, base[2]), (sx, 0.2, 0), (0, 0, 1), 0.3, 0.05, 0.05, "crema")
		extra.obox((base[0] + sx * 0.2, base[1] + 0.48, base[2]), (sx * 0.3, 1, 0), (0, 0, 1), 0.05, 0.25, 0.05, "crema")
	# la latrina dei clienti, fuori sul fianco destro
	wc = latrina(extra, col, W / 2 + 1.4, -D / 2 + 1.6, doors=h.doors)
	h.vani["latrina"] = vano_latrina(wc)
	h.mobili.append({"activity": "gabinetto", "name": "Latrina", "pos": wc[1:4], "size": (1.3, 0.45, 0.5)})
	# panca e tavolino fuori, contro la facciata
	extra.box((2.0, 0, D / 2 + 0.1), (3.8, 0.45, D / 2 + 0.5), "legno")
	col.box((2.0, 0, D / 2 + 0.1), (3.8, 0.45, D / 2 + 0.5), "legno")
	h.punti = {
		"ingresso": (0.0, 0.0, D / 2 + 1.2),
		"dentro": (0.0, 0.0, zi - 1.2),
		"bancone": (2.4, 0.0, -zi + 2.3),
		"insegna": (0.0, y, D / 2 + 0.16),
		"sedili": sedili,
		# postazioni (tipo, x, y, z, yaw): yaw 0 = chi ci sta guarda verso −Z
		"postazioni": [("dietro_banco", (0.7 + xi) / 2 - 0.3, 0.0, -zi + 0.5, math.pi), ("cucina", *cucina)]
		+ [("carte", *p) for p in carte] + [wc],
	}
	return h, extra, col


class Chiesa(House):
	"""Navata unica alta, senza piano di sopra: porta grande e finestre lunghe."""

	def build(self) -> "Chiesa":
		st = self.st
		W, D, t = st.width, st.depth, st.wall_t
		ops: dict[str, list[Opening]] = {k: [] for k in self.walls}
		ops["front"].append(Opening(W / 2 - 0.75, W / 2 + 0.75, 0.0, 2.8, "porta"))
		for side in ("left", "right"):
			for s in _slots(self.walls[side].length, 3):
				ops[side].append(Opening(s - 0.3, s + 0.3, 2.4, 4.4))
		for side, wall in self.walls.items():
			self.wall_segment(wall, 0.0, st.h_ground, ops[side], st.ground_mat, st.inner_mat)
			for o in ops[side]:
				(self.door if o.kind == "porta" else self.window)(wall, o)
		self.gables()
		xi, zi = W / 2 - t, D / 2 - t
		self.vis.box((-xi, 0, -zi), (xi, 0.036, zi), "fuliggine")
		self.pavimenti.append((-xi, -zi, xi, zi, 0.04, st.floor_mat))
		self.col.box((-xi - t, -0.2, -zi - t), (xi + t, 0.04, zi + t), "pietra")
		self.roof()
		return self


# Il campanile: la cella è vuota dentro (pavimento a CELL0 + 0.1) e ci si sale con la
# corda della campana (world/corda_campana.gd). Le misure le legge anche chiesa().
CAMPANILE_A = 1.2
CELL0, CELL1 = 9.5, 11.9
CELL_PILLAR = 0.35  # pilastri sottili: aperture di 1,7 m per 2,3 m, ci passa una persona


def campanile(m: Mesh, col: Mesh, cx: float, cz: float) -> None:
	"""Torre campanaria in pietra con la cella aperta, la campana e il tetto a punta."""
	a = CAMPANILE_A
	cell0, cell1, p = CELL0, CELL1, CELL_PILLAR
	m.box((cx - a, 0, cz - a), (cx + a, cell0, cz + a), "malta")
	# collisione: la torre piena fino al pavimento della cella, i quattro pilastri, il tetto
	col.box((cx - a, 0, cz - a), (cx + a, cell0 + 0.1, cz + a), "pietra")
	col.box((cx - a, cell1, cz - a), (cx + a, cell1 + 0.6, cz + a), "pietra")
	# cornici
	for y in (4.0, cell0 - 0.2):
		m.box((cx - a - 0.12, y, cz - a - 0.12), (cx + a + 0.12, y + 0.2, cz + a + 0.12), "concio_a")
	# cella: quattro pilastri, campana e architrave
	for sx in (-1, 1):
		for sz in (-1, 1):
			lo = (cx + sx * a - (p if sx > 0 else 0), cell0, cz + sz * a - (p if sz > 0 else 0))
			hi = (cx + sx * a + (p if sx < 0 else 0), cell1, cz + sz * a + (p if sz < 0 else 0))
			m.box(lo, hi, "muro_a")
			col.box(lo, hi, "pietra")
	m.box((cx - a, cell0 - 0.05, cz - a), (cx + a, cell0 + 0.1, cz + a), "pietra_scura")
	m.lathe([(0.0, cell1 - 0.25), (0.12, cell1 - 0.3), (0.35, cell1 - 0.9), (0.5, cell1 - 1.3), (0.0, cell1 - 1.3)], 10, "rame", center=(cx, 0, cz))
	m.box((cx - 0.6, cell1 - 0.3, cz - 0.05), (cx + 0.6, cell1 - 0.2, cz + 0.05), "trave")
	m.box((cx - a - 0.1, cell1, cz - a - 0.1), (cx + a + 0.1, cell1 + 0.5, cz + a + 0.1), "concio_a")
	m.frustum((cx, 0, cz), (a + 0.3) * 1.414, 0.0, cell1 + 0.5, cell1 + 3.4, 4, "losa_e", rot=math.pi / 4)
	m.box((cx - 0.03, cell1 + 3.3, cz - 0.03), (cx + 0.03, cell1 + 4.2, cz + 0.03), "ferro")
	m.box((cx - 0.25, cell1 + 3.85, cz - 0.03), (cx + 0.25, cell1 + 3.91, cz + 0.03), "ferro")
	# orologio sulla faccia davanti
	tondo = lambda r: [(cx + math.cos(math.tau * k / 16) * r, 7.0 + math.sin(math.tau * k / 16) * r, cz + a) for k in range(16)]
	m.extrude(tondo(0.72), (0, 0, 0.13), "concio_a")
	m.extrude(tondo(0.6), (0, 0, 0.16), "bianco")
	for k in range(12):
		an = math.tau * k / 12
		m.obox((cx + math.cos(an) * 0.5, 7.0 + math.sin(an) * 0.5, cz + a + 0.17), (math.cos(an), math.sin(an), 0), (-math.sin(an), math.cos(an), 0), 0.1, 0.035, 0.03, "nero")
	m.obox((cx, 7.17, cz + a + 0.185), (1, 0, 0), UP, 0.05, 0.42, 0.03, "nero")
	m.obox((cx + 0.12, 7.0, cz + a + 0.185), (1, 0, 0), UP, 0.3, 0.06, 0.03, "nero")
	# porticina
	m.obox((cx, 1.0, cz + a + 0.05), (1, 0, 0), UP, 0.8, 2.0, 0.12, "asse_scura_a")
	m.obox((cx, 2.1, cz + a + 0.06), (1, 0, 0), UP, 1.2, 0.22, 0.16, "concio_a")


def rosone(m: Mesh, y: float, z: float) -> None:
	"""Finestra tonda: la ghiera di dodici conci, il vetro azzurro e la raggiera di pietra."""
	n = 12
	for k in range(n):
		a0, a1 = math.tau * (k + 0.03) / n, math.tau * (k + 0.97) / n
		m.extrude([(math.cos(a) * r, y + math.sin(a) * r, z) for r, a in ((0.6, a0), (0.86, a0), (0.86, a1), (0.6, a1))], (0, 0, 0.13), ("concio_a", "concio_b", "concio_c")[k % 3])
	m.extrude([(math.cos(math.tau * k / n) * 0.62, y + math.sin(math.tau * k / n) * 0.62, z) for k in range(n)], (0, 0, 0.05), "scuro_azzurro")
	for k in range(6):
		a = math.tau * k / 6
		m.obox((math.cos(a) * 0.36, y + math.sin(a) * 0.36, z + 0.06), (math.cos(a), math.sin(a), 0), (-math.sin(a), math.cos(a), 0), 0.5, 0.055, 0.07, "concio_a")
	m.extrude([(math.cos(math.tau * k / 8) * 0.15, y + math.sin(math.tau * k / 8) * 0.15, z) for k in range(8)], (0, 0, 0.12), "concio_a")


def chiesa() -> tuple[House, Mesh, Mesh]:
	"""Chiesetta bianca a navata unica con il campanile di pietra."""
	st = Style(
		width=7.0, depth=12.0, h_ground=6.0, h_upper=0.0, pitch_deg=32, overhang=0.5,
		ground_mat="intonaco_bianco", upper_mat="intonaco_bianco", gable_mat="intonaco_bianco",
		inner_mat="intonaco_bianco", upper_inner_mat="intonaco_bianco", floor_mat="ceppi",
		shutter_mat=None, frame_mat="pietra_chiara", log_corners=False, quoins=True,
		balcony=False, chimney=False, door_s=0.5, open_window=False,
	)
	h = Chiesa(st).build()
	extra, col = Mesh(), Mesh()
	W, D, t = st.width, st.depth, st.wall_t
	xi, zi = W / 2 - t, D / 2 - t
	# rosone sopra la porta
	rosone(extra, 4.45, D / 2 + 0.01)
	# presbiterio: gradino, altare, candele e croce
	extra.box((-xi, 0, -zi), (xi, 0.2, -zi + 2.2), "pietra")
	col.box((-xi, 0, -zi), (xi, 0.2, -zi + 2.2), "pietra")
	# altare staccato dal muro: dietro deve passarci il prete (1 m)
	extra.box((-0.9, 0.2, -zi + 1.0), (0.9, 1.15, -zi + 1.7), by_normal("bianco", "pietra_chiara"))
	col.box((-0.9, 0.2, -zi + 1.0), (0.9, 1.15, -zi + 1.7), "pietra")
	for x in (-0.6, 0.6):
		extra.prism_y((x, 0, -zi + 1.35), 0.04, 6, 1.15, 1.45, "crema")
	extra.box((-0.06, 2.0, -zi), (0.06, 3.8, -zi + 0.06), "legno_scuro")
	extra.box((-0.5, 3.1, -zi), (0.5, 3.22, -zi + 0.06), "legno_scuro")
	# banchi ai due lati della navata, con i posti a sedere rivolti all'altare (−Z)
	sedili = []
	z = -zi + 3.0
	while z < zi - 1.6:
		for sx in (-1, 1):
			x0, x1 = sorted((sx * 0.65, sx * (xi - 0.25)))
			extra.box((x0, 0.42, z), (x1, 0.48, z + 0.4), "legno")
			extra.box((x0, 0.48, z + 0.38), (x1, 0.95, z + 0.45), "legno")
			for x in (x0 + 0.05, x1 - 0.1):
				extra.box((x, 0, z), (x + 0.05, 0.42, z + 0.4), "legno")
			col.box((x0, 0, z), (x1, 0.95, z + 0.45), "legno")
			n = max(1, int((x1 - x0 - 0.2) / 0.6))
			for i in range(n):
				sedili.append((x0 + 0.1 + (i + 0.5) * (x1 - x0 - 0.2) / n, 0.0, z + 0.2, 0.0))
		z += 1.05
	bx, bz = W / 2 + 1.5, -D / 2 + 1.5
	campanile(extra, col, bx, bz)
	h.torri.append((bx, bz, CAMPANILE_A, 0.0, CELL0, CELL1 + 0.5, CELL1 + 3.4, (4.0, 4.2)))
	# corda della campana: scende lungo il fianco libero della torre (+X), staccata dalle
	# cornici, fino a una maniglia di legno all'altezza delle mani. In alto pende da una
	# trave che esce dall'apertura della cella, sopra la testa di chi ci passa.
	rx, ry = bx + CAMPANILE_A + 0.15, 1.05
	top = CELL1 - 0.15
	extra.box((rx - 0.02, ry, bz - 0.02), (rx + 0.02, top, bz + 0.02), "paglia")
	extra.box((rx - 0.05, ry - 0.22, bz - 0.05), (rx + 0.05, ry, bz + 0.05), "legno_scuro")
	extra.box((bx + 0.5, top, bz - 0.05), (rx + 0.1, top + 0.12, bz + 0.05), "trave")
	h.punti_corda = {
		"base": (rx, 0.0, bz),            # piede della corda (il nodo world/corda_campana.gd)
		"cima": CELL0 + 0.1,              # quota del pavimento della cella
		"campana": (bx, CELL1 - 0.8, bz),  # centro della campana
		"dentro": bx + 0.7 - rx,          # dove si posa chi arriva su (x rispetto alla corda)
	}
	h.punti = {
		"ingresso": (0.0, 0.0, D / 2 + 1.2),
		"dentro": (0.0, 0.0, 0.5),
		"sedili": sedili,
		"postazioni": [
			("altare", 0.0, 0.2, -zi + 0.5, math.pi),  # dietro l'altare, rivolto ai banchi
			("campana", rx + 0.45, 0.0, bz, math.pi / 2),  # davanti alla corda, rivolto alla torre
		],
	}
	return h, extra, col


# --- Fontana ------------------------------------------------------------------
def anello(m: Mesh, r_out: float, r_in: float, y0: float, y1: float, sides: int, color, rot: float = 0.0) -> None:
	for i in range(sides):
		a0 = rot + math.tau * i / sides
		a1 = rot + math.tau * (i + 1) / sides
		quad = [
			(math.cos(a0) * r_in, y0, math.sin(a0) * r_in),
			(math.cos(a0) * r_out, y0, math.sin(a0) * r_out),
			(math.cos(a1) * r_out, y0, math.sin(a1) * r_out),
			(math.cos(a1) * r_in, y0, math.sin(a1) * r_in),
		]
		m.extrude(quad, (0, y1 - y0, 0), color)


def fontana() -> list[tuple[str, Mesh, bool]]:
	"""Fontana ottagonale della piazzetta: vasca, colonna con catino e quattro cannelle."""
	m, water, col = Mesh(), Mesh(), Mesh()
	rot = math.pi / 8
	# gradino attorno
	anello(m, 2.05, 1.55, 0.0, 0.12, 8, by_normal("pietra_scura", "pietra_scura"), rot)
	# vasca: fondo, pareti e bordo largo dove ci si siede
	m.prism_y((0, 0, 0), 1.55, 8, 0.0, 0.1, "pietra_scura", rot)
	anello(m, 1.55, 1.35, 0.0, 0.55, 8, "pietra", rot)
	anello(m, 1.62, 1.3, 0.55, 0.65, 8, by_normal("pietra_chiara", "pietra_chiara"), rot)
	water.prism_y((0, 0, 0), 1.36, 8, 0.1, 0.46, by_normal("acqua", "acqua"), rot)
	# colonna centrale
	m.prism_y((0, 0, 0), 0.28, 8, 0.1, 1.25, "pietra_chiara", rot)
	m.prism_y((0, 0, 0), 0.36, 8, 0.75, 0.85, "pietra", rot)
	# catino in alto, con l'acqua dentro
	m.prism_y((0, 0, 0), 0.3, 8, 1.25, 1.32, "pietra", rot)
	anello(m, 0.62, 0.5, 1.32, 1.5, 8, "pietra_chiara", rot)
	m.prism_y((0, 0, 0), 0.5, 8, 1.32, 1.34, "pietra", rot)
	water.prism_y((0, 0, 0), 0.5, 8, 1.34, 1.44, by_normal("acqua", "acqua"), rot)
	# pigna in cima
	m.prism_y((0, 0, 0), 0.12, 6, 1.44, 1.75, "pietra_chiara")
	m.prism_y((0, 0, 0), 0.07, 6, 1.75, 1.9, "pietra_chiara")
	# muschio alla base (arredo piazza)
	m.frustum((0, 0, 0), 1.58, 1.58, 0.0, 0.07, 8, "muschio", rot)
	# cannelle di rame e getti d'acqua
	for i in range(4):
		a = i * math.pi / 2
		dx, dz = math.cos(a), math.sin(a)
		m.obox((dx * 0.45, 0.98, dz * 0.45), (dx, 0, dz), (0, 1, 0), 0.36, 0.06, 0.06, "rame_verde")
		m.prism_y((dx * 0.36, 0, dz * 0.36), 0.12, 6, 0.9, 1.08, "pietra_chiara")  # testa di pietra
		# l'acqua che cade sono i cubetti di world/getti_fontana.gd
	col.prism_y((0, 0, 0), 1.62, 8, 0.0, 0.65, "pietra", rot)
	col.prism_y((0, 0, 0), 0.36, 8, 0.65, 1.9, "pietra", rot)
	# TODO(milestone 2): punto d'acqua per il bisogno "sete" (place_id "fontana"), da registrare nella scena.
	return [("Fontana", m, True), ("Acqua", water, True), ("Collisione-colonly", col, False)]


def collega_importatore(path: Path) -> None:
	"""Dice a Godot di passare la casa da tools/importa_casa.gd quando la importa."""
	if path.exists():
		testo = path.read_text()
		path.write_text(testo.replace('import_script/path=""', 'import_script/path="res://tools/importa_casa.gd"'))


def usi(name: str) -> dict[str, str]:
	"""A cosa serve ogni vano della casa (vano -> kind), come in stanze.json."""
	nomi = {**COMUNI, **(CASE[name][1] if name in CASE else {})}
	return {vano: what[0] for vano, what in nomi.items()}


def save_house(name: str, built: tuple[House, Mesh, Mesh]) -> int:
	house, extra, extra_col = built
	vis = Mesh()
	vis.add_mesh(house.vis)
	vis.add_mesh(extra)
	col = Mesh()
	col.add_mesh(house.col)
	col.add_mesh(extra_col)
	# la pelle esterna in un nodo a parte, con le ombre nei vertici
	vestito = Vestito(house, name)
	fuori = vestito.costruisci()
	fuori.colori = ombre(fuori, vestito.tinte, vis)
	# dentro: pavimenti, perline, battiscopa e cornici; le stesse ombre anche su muri e mobili
	pelle = Interni(house, name + "_dentro", usi(name))
	dentro = pelle.costruisci()
	dentro.colori = ombre(dentro, pelle.tinte, vis, portata=1.2, forza=1.5)
	vis.faces = fix_coplanar(vis.faces)
	casa = suddividi(vis)
	# (senza la pelle tra gli ostacoli: il muro nascosto dietro le perline sporcherebbe quello sopra)
	casa.colori = ombre(casa, [1.06] * len(casa.faces), Mesh(), raggi=80, portata=1.2, forza=1.5, liscia=True)
	# i vetri in un nodo a parte: di notte world/luci_casa.gd li accende
	save_glb(OUT / f"{name}.glb", [("Casa", casa, True), ("Interni", dentro, True), ("Vestito", fuori, True), ("Vetri", house.glass, True), ("Collisione-colonly", col, False)])
	collega_importatore(OUT / f"{name}.glb.import")
	for k, d in enumerate(house.doors):
		leaf = anta_sbarre(d["width"], d["height"]) if d.get("kind") == "sbarre" else anta(d["width"], d["height"], d["mat"])
		save_glb(OUT / "porte" / f"{name}_{k}.glb", [("Anta", leaf, True)], "../palette.png")
	for k, d in enumerate(house.windows):
		save_glb(OUT / "porte" / f"{name}_finestra_{k}.glb", [("Anta", anta_finestra(d["width"], d["height"]), True)], "../palette.png")
	if house.cellar:
		c = house.cellar
		save_glb(OUT / "porte" / f"{name}_cantina.glb", [("Anta", anta(c["door"]["width"], c["door"]["height"], c["door"]["mat"], rustic=True), True)], "../palette.png")
		t = c["trapdoor"]
		save_glb(OUT / "porte" / f"{name}_botola.glb", [("Anta", botola(t["width"], t["height"]), True)], "../palette.png")
	return casa.triangle_count() + dentro.triangle_count() + fuori.triangle_count()


# i toni delle assi di una porta, dal colore dell'anta
ASSI_PORTA = {"legno_scuro": ["asse_scura_b", "asse_scura_a", "asse_scura_c"]}


def anta(w: float, h: float, mat: str, rustic: bool = False) -> Mesh:
	"""Anta di una porta: il cardine è nell'origine, l'anta va verso +X, alta lungo +Y,
	spessa 5 cm attorno a z = 0. Maniglia da tutte e due le parti."""
	m = Mesh()
	t = 0.025
	tinte = ASSI_PORTA.get(mat, [mat, "legno_scuro"])
	m.box((0, 0, -t), (w, h, t), by_normal(mat, "legno_scuro") if rustic else tinte[0])
	# specchiature (o assi inchiodate, per le porte rustiche)
	for side in (-1, 1):
		zf = side * t
		if rustic:
			for y in (0.25, h - 0.3):
				m.box((0.04, y, min(zf, zf + side * 0.02)), (w - 0.04, y + 0.12, max(zf, zf + side * 0.02)), "legno_scuro")
		else:
			# assi verticali accostate, ognuna del suo tono, e due fasce di ferro
			n = 5
			for i in range(n):
				x0, x1 = 0.012 + (w - 0.024) * i / n + 0.004, 0.012 + (w - 0.024) * (i + 1) / n - 0.004
				m.box((x0, 0.012, min(zf, zf + side * 0.014)), (x1, h - 0.012, max(zf, zf + side * 0.014)), tinte[(i * 2 + 1) % len(tinte)])
			for y in (0.3, h - 0.42):
				m.box((0.03, y, min(zf, zf + side * 0.022)), (w * 0.8, y + 0.07, max(zf, zf + side * 0.022)), "ferro_caldo")
		# maniglia e bocchetta della serratura
		m.box((w - 0.12, 0.98, min(zf, zf + side * 0.05)), (w - 0.09, 1.02, max(zf, zf + side * 0.05)), "ottone")
		m.box((w - 0.2, 1.0, min(zf + side * 0.04, zf + side * 0.06)), (w - 0.09, 1.025, max(zf + side * 0.04, zf + side * 0.06)), "ottone")
		m.box((w - 0.125, 0.86, min(zf, zf + side * 0.008)), (w - 0.095, 0.93, max(zf, zf + side * 0.008)), "nero")
	# cardini
	for y in (0.25, h - 0.3):
		m.box((-0.01, y, -t - 0.01), (0.12, y + 0.05, t + 0.01), "ferro")
	return m


def anta_sbarre(w: float, h: float) -> Mesh:
	"""Porta a sbarre della cella (stesse convenzioni dell'anta): telaio di ferro, sbarre
	ogni 12 cm, due traversi e la serratura grossa a metà."""
	m = Mesh()
	t = 0.02
	for (x0, y0, x1, y1) in ((0, 0, w, 0.05), (0, h - 0.05, w, h), (0, 0, 0.05, h), (w - 0.05, 0, w, h), (0, h * 0.45, w, h * 0.45 + 0.04)):
		m.box((x0, y0, -t), (x1, y1, t), "ferro")
	x = 0.15
	while x < w - 0.08:
		m.box((x - 0.012, 0.05, -0.012), (x + 0.012, h - 0.05, 0.012), "ferro")
		x += 0.12
	m.box((w - 0.2, h * 0.45 - 0.08, -0.05), (w - 0.04, h * 0.45 + 0.12, 0.05), "brunito")
	m.box((w - 0.14, h * 0.45 - 0.02, -0.06), (w - 0.1, h * 0.45 + 0.06, 0.06), "ottone")
	for y in (0.25, h - 0.3):
		m.box((-0.02, y, -t - 0.01), (0.08, y + 0.06, t + 0.01), "brunito")
	return m


def anta_finestra(w: float, h: float) -> Mesh:
	"""Anta di una finestra apribile: telaio a croce con il vetro, cardine nell'origine,
	verso +X e alta lungo +Y (stesse convenzioni dell'anta della porta)."""
	m = Mesh()
	t = 0.03
	f = 0.05
	for (x0, y0, x1, y1) in ((0, 0, w, f), (0, h - f, w, h), (0, 0, f, h), (w - f, 0, w, h),
			(w / 2 - 0.025, 0, w / 2 + 0.025, h), (0, h * 0.6 - 0.025, w, h * 0.6 + 0.025)):
		m.box((x0, y0, -t), (x1, y1, t), "legno_scuro")
	m.box((f, f, -0.01), (w - f, h - f, 0.01), GLASS)
	# maniglia a nottolino, dalle due parti
	for side in (-1, 1):
		m.box((w - 0.09, h * 0.5, min(side * t, side * (t + 0.04))), (w - 0.06, h * 0.5 + 0.1, max(side * t, side * (t + 0.04))), "ottone")
	return m


def botola(w: float, h: float) -> Mesh:
	"""Botola di assi con le fasce di ferro, l'anello e la catena con il lucchetto.
	Stesse convenzioni dell'anta: cardine nell'origine, verso +X, larga lungo +Y."""
	m = Mesh()
	t = 0.025
	m.box((0, 0, -t), (w, h, t), by_normal("legno_vecchio", "legno_scuro"))
	for x in (0.12, w - 0.12):
		m.box((x - 0.04, -0.01, -t - 0.01), (x + 0.04, h + 0.01, t + 0.01), "ferro")
	for x in (0.3, 0.5):
		m.box((x - 0.006, 0.02, -t - 0.012), (x + 0.006, h - 0.02, -t), "legno_scuro")
	# anello (sopra la botola chiusa: −Z locale è verso l'alto)
	cxr, cyr = w - 0.15, h / 2
	m.box((cxr - 0.06, cyr - 0.01, -t - 0.02), (cxr + 0.06, cyr + 0.01, -t), "ferro")
	m.box((cxr - 0.06, cyr - 0.01, -t - 0.02), (cxr - 0.04, cyr + 0.1, -t), "ferro")
	# catena verso il telaio e lucchetto
	for k in range(5):
		m.box((cxr + 0.02 + k * 0.035, cyr - 0.015, -t - 0.03), (cxr + 0.045 + k * 0.035, cyr + 0.015, -t - 0.01), "ruggine" if k % 2 else "ferro")
	m.box((w - 0.02, cyr - 0.05, -t - 0.06), (w + 0.06, cyr + 0.05, -t - 0.005), "ottone")
	# graffi sul legno
	for k in range(4):
		m.box((0.2 + k * 0.05, 0.15 + k * 0.04, -t - 0.003), (0.21 + k * 0.05, 0.45 + k * 0.03, -t - 0.001), "legno_chiaro")
	return m


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	(OUT / "porte").mkdir(exist_ok=True)
	(OUT / "arredo").mkdir(exist_ok=True)
	for kind, fn in CONTENITORI.items():
		mesh, _size = fn()
		save_glb(OUT / "arredo" / f"{kind}.glb", [("Modello", mesh, True)], "../palette.png")
	write_palette(OUT / "palette.png")
	solo = sys.argv[1:]  # nomi di edifici: rigenera solo quelli
	houses = {
		"casa_ernesto": casa_ernesto,
		"casa_rosa": casa_rosa,
		"casa_don_livio": casa_don_livio,
		"casa_giulia": casa_giulia,
		"casa_ottavio": casa_ottavio,
		"casa_giocatore": casa_giocatore,
		"osteria": osteria,
		"chiesa": chiesa,
		**EDIFICI,
	}
	for name, fn in houses.items():
		if solo and name not in solo:
			continue
		tris = save_house(name, fn())
		print(f"{name}.glb: {tris} triangoli")
	nodes = fontana()
	save_glb(OUT / "fontana.glb", nodes)
	print(f"fontana.glb: {sum(m.triangle_count() for _n, m, v in nodes if v)} triangoli")


if __name__ == "__main__":
	main()
