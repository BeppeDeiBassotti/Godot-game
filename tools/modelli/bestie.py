"""Gli animali generati dal codice, con lo scheletro: cinghiale, lepre, gatto, cane e capre.

Lo stile è quello dei modelli CC0 di Quaternius che il gioco usa per mucca, maiale,
pecora e cavallo (scelta dell'utente del 07/12/2026): sagome organiche a facce piane,
poche tinte unite. Ogni parte (tronco, collo, testa, zampa, coda, orecchio, corno) è un
solido chiuso unico, fatto di anelli uno dopo l'altro (`loft`).

Lo scheletro ha gli stessi nomi di quello di Quaternius (Body, Neck, Head, Tail1,
FrontUpLeg.R, FrontLowLeg.R…), così il passo (actors/animal/animal_gait.gd) e il
fantoccio (actors/animal/animal_ragdoll.gd) valgono per tutte le bestie.
Il modello guarda verso −Z, con le zampe a y = 0; `.R` sta a +X.
"""
from __future__ import annotations

import json
import math
import struct
from pathlib import Path

from lowpoly import GlbWriter, add, color_uv, cross, dot, mul, newell, norm, sub


class Bestia:
	"""Ossa e facce di un animale. Ogni vertice porta i suoi pesi (osso -> quanto)."""

	def __init__(self) -> None:
		self.bones: list[tuple[str, str, tuple]] = [("root", "", (0.0, 0.0, 0.0))]
		self.faces: list[tuple[list, list, str]] = []

	def bone(self, name: str, parent: str, pos) -> None:
		self.bones.append((name, parent, tuple(float(c) for c in pos)))

	def face(self, verts, color, inside) -> None:
		"""verts = [(punto, pesi)]; la faccia viene girata in fuori rispetto a `inside`."""
		pts = [v[0] for v in verts]
		n = newell(pts)
		if n == (0.0, 0.0, 0.0):
			return
		mid = mul((sum(p[0] for p in pts), sum(p[1] for p in pts), sum(p[2] for p in pts)), 1.0 / len(pts))
		if dot(n, sub(mid, inside)) < 0:
			verts = list(reversed(verts))
			n = mul(n, -1)
		name = color(n, mid) if callable(color) else color
		self.faces.append(([v[0] for v in verts], [v[1] for v in verts], name))

	def loft(self, rings, color, sides: int = 8, side=(1.0, 0.0, 0.0), cap0=None, cap1=None) -> None:
		"""Solido chiuso lungo una linea. `rings`: (centro, mezza larghezza, mezza altezza
		sopra, mezza altezza sotto, pesi). La larghezza va lungo `side`. `cap0`/`cap1`
		sono i colori dei due tappi (predefinito: quello del corpo)."""
		loops = []
		for i, (c, rx, up, down, w) in enumerate(rings):
			t = norm(sub(rings[min(i + 1, len(rings) - 1)][0], rings[max(i - 1, 0)][0]))
			u = norm(sub(side, mul(t, dot(side, t))))
			v = norm(cross(t, u))
			if v[1] < -1e-6 or (abs(v[1]) <= 1e-6 and v[2] > 0):
				v = mul(v, -1)  # "sopra" è in alto, o in avanti per le parti verticali
			loop = []
			for k in range(sides):
				a = math.tau * (k + 0.5) / sides
				x, y = math.cos(a), math.sin(a)
				# un po' più squadrato di un'ellisse: fianchi pieni, come i modelli CC0
				x = math.copysign(abs(x) ** 0.85, x)
				y = math.copysign(abs(y) ** 0.85, y)
				loop.append((add(add(c, mul(u, x * rx)), mul(v, y * (up if y > 0 else down))), w))
			loops.append(loop)
		for i in range(len(loops) - 1):
			inside = mul(add(rings[i][0], rings[i + 1][0]), 0.5)
			for k in range(sides):
				j = (k + 1) % sides
				quad = [loops[i][k], loops[i][j], loops[i + 1][j], loops[i + 1][k]]
				self.face([quad[0], quad[1], quad[2]], color, inside)
				self.face([quad[0], quad[2], quad[3]], color, inside)
		for end, cap, other in ((0, cap0, 1), (len(loops) - 1, cap1, len(loops) - 2)):
			self.face(loops[end], cap or color, rings[other][0])

	def gemma(self, c, r: float, w, color) -> None:
		"""Un ottaedro (occhi, nasi)."""
		p = [add(c, d) for d in ((r, 0, 0), (-r, 0, 0), (0, r, 0), (0, -r, 0), (0, 0, r), (0, 0, -r))]
		for x in (0, 1):
			for y in (2, 3):
				for z in (4, 5):
					self.face([(p[x], w), (p[y], w), (p[z], w)], color, c)

	def triangle_count(self) -> int:
		return sum(len(p) - 2 for p, _w, _n in self.faces)


# --- La forma di un quadrupede -------------------------------------------------------------
def quadrupede(e: dict) -> Bestia:
	"""`e` descrive l'animale, in metri. Le chiavi:
	tronco: [(y, z, mezza larghezza, sopra, sotto)] dal sedere al petto
	collo:  [(y, z, mezza larghezza, mezza altezza)] dal petto alla nuca
	testa:  [(y, z, mezza larghezza, sopra, sotto)] dalla nuca alla punta del muso
	zampa_davanti / zampa_dietro: [(y, z, rx, rz)] dall'alto allo zoccolo; il secondo
	ginocchio è `gomito` / `garretto` (indice dell'anello dove piega)
	coda: [(y, z, raggio)]; orecchio, corno: [(x, y, z, larghezza, spessore)]"""
	m = Bestia()
	pelo = e["pelo"]
	pancia = e.get("pancia", pelo)
	extra = e.get("macchia")  # funzione (punto) -> colore o None

	def manto(n, p) -> str:
		if extra is not None:
			c = extra(p)
			if c is not None:
				return c
		return pancia if n[1] < -0.55 else pelo

	tronco, collo, testa = e["tronco"], e["collo"], e["testa"]
	mid = tronco[len(tronco) // 2]
	body = (0.0, mid[0], mid[1])
	m.bone("Body", "root", body)
	neck = (0.0, collo[0][0], collo[0][1])
	head = (0.0, collo[-1][0], collo[-1][1])
	m.bone("Neck", "Body", neck)
	m.bone("Head", "Neck", head)

	m.loft([((0, y, z), rx, up, down, {"Body": 1.0}) for y, z, rx, up, down in tronco], manto)
	neck_rings = []
	for i, (y, z, rx, ry) in enumerate(collo):
		t = i / (len(collo) - 1)
		w = {"Body": 1.0} if t == 0 else ({"Neck": 0.5, "Head": 0.5} if t == 1 else {"Neck": 1.0})
		neck_rings.append(((0, y, z), rx, ry, ry, w))
	m.loft(neck_rings, manto)

	muso = e.get("muso", pelo)
	dal_muso = e.get("muso_da", len(testa) - 2)
	zmuso = testa[dal_muso][1]

	def faccia(n, p) -> str:
		if p[2] < zmuso:
			return muso
		return manto(n, p)

	m.loft([((0, y, z), rx, up, down, {"Head": 1.0}) for y, z, rx, up, down in testa], faccia, cap1=e.get("naso", "orbita"))
	ex, ey, ez, er = e["occhio"]
	for s in (-1, 1):
		m.gemma((s * ex, ey, ez), er, {"Head": 1.0}, "orbita")

	# zampe
	for front, key, knee_key, prefix in ((True, "zampa_davanti", "gomito", "Front"), (False, "zampa_dietro", "garretto", "Back")):
		rings = e[key]
		k = e[knee_key]
		x = e["passo_davanti" if front else "passo_dietro"]
		for s, lato in ((1, "R"), (-1, "L")):
			up_name, low_name = f"{prefix}UpLeg.{lato}", f"{prefix}LowLeg.{lato}"
			m.bone(up_name, "Body", (s * x, rings[0][0], rings[0][1]))
			m.bone(low_name, up_name, (s * x, rings[k][0], rings[k][1]))
			loft = []
			for i, (y, z, rx, rz) in enumerate(rings):
				if i == 0:
					w = {"Body": 0.6, up_name: 0.4}
				elif i < k:
					w = {up_name: 1.0}
				elif i == k:
					w = {up_name: 0.5, low_name: 0.5}
				else:
					w = {low_name: 1.0}
				# più in alto la zampa sta dentro il fianco
				xi = x * (0.82 if i == 0 else 1.0)
				loft.append(((s * xi, y, z), rx, rz, rz, w))
			zy = rings[-2][0] + 0.001
			col_z, zampa = e.get("zoccolo", "muso"), e.get("zampe", pelo)
			m.loft(loft, lambda n, p, zy=zy, col_z=col_z, zampa=zampa: col_z if p[1] < zy else zampa, sides=6)

	# coda
	coda = e["coda"]
	m.bone("Tail1", "Body", (0, coda[0][0], coda[0][1]))
	half = max(1, len(coda) // 2)
	m.bone("Tail2", "Tail1", (0, coda[half][0], coda[half][1]))
	loft = []
	for i, (y, z, r) in enumerate(coda):
		w = {"Body": 1.0} if i == 0 else ({"Tail1": 1.0} if i < half else ({"Tail1": 0.5, "Tail2": 0.5} if i == half else {"Tail2": 1.0}))
		loft.append(((0, y, z), r, r, r, w))
	cc = e.get("colore_coda", pelo)
	m.loft(loft, cc, sides=6, cap1=e.get("punta_coda", cc))

	# orecchie e corna: coni schiacciati ma pieni
	for key, col, n_sides in (("orecchio", e.get("colore_orecchie", pelo), 6), ("corno", "corno", 5), ("zanna", "osso", 5), ("barba", e.get("colore_barba", pelo), 6)):
		if key not in e:
			continue
		for s in ((-1, 1) if key != "barba" else (1,)):
			loft = [((s * x, y, z), rx, rz, rz, {"Head": 1.0}) for x, y, z, rx, rz in e[key]]
			m.loft(loft, col, sides=n_sides)

	if "cresta" in e:  # le setole del cinghiale
		m.loft([((0, y, z), rx, up, 0.02, {"Body": 1.0}) for y, z, rx, up in e["cresta"]], e.get("colore_cresta", pelo), sides=6)
	if "collare" in e:
		y, z, rx, ry = e["collare"]
		a = (0, collo[0][0], collo[0][1])
		b = (0, collo[-1][0], collo[-1][1])
		t = norm(sub(b, a))
		c = (0, y, z)
		m.loft([(sub(c, mul(t, 0.022)), rx, ry, ry, {"Neck": 1.0}), (add(c, mul(t, 0.022)), rx, ry, ry, {"Neck": 1.0})], "collare_rosso")
		m.gemma((0, y - ry * 1.05, z), 0.022, {"Neck": 1.0}, "giallo")
	return m


# --- Le specie -----------------------------------------------------------------------------
def _cinghiale() -> dict:
	return {
		"pelo": "pelo_cinghiale", "pancia": "pelo_cane", "zampe": "pelo_cane", "muso": "pelo_cane", "naso": "muso_rosa",
		"tronco": [(0.54, 0.56, 0.07, 0.08, 0.08), (0.53, 0.48, 0.17, 0.16, 0.19), (0.54, 0.24, 0.21, 0.19, 0.22),
			(0.55, -0.02, 0.23, 0.23, 0.24), (0.57, -0.26, 0.23, 0.25, 0.25), (0.55, -0.40, 0.17, 0.20, 0.20)],
		"collo": [(0.56, -0.28, 0.19, 0.20), (0.55, -0.46, 0.15, 0.17), (0.53, -0.57, 0.125, 0.14)],
		"testa": [(0.54, -0.52, 0.09, 0.09, 0.09), (0.55, -0.60, 0.14, 0.13, 0.13), (0.50, -0.72, 0.11, 0.09, 0.11),
			(0.43, -0.84, 0.06, 0.055, 0.06), (0.41, -0.93, 0.065, 0.06, 0.055)],
		"muso_da": 3,
		"occhio": (0.108, 0.57, -0.70, 0.022),
		"passo_davanti": 0.14, "passo_dietro": 0.14,
		"zampa_davanti": [(0.52, -0.28, 0.09, 0.13), (0.34, -0.27, 0.065, 0.075), (0.21, -0.28, 0.045, 0.05), (0.07, -0.29, 0.033, 0.037), (0.0, -0.30, 0.042, 0.052)],
		"gomito": 2,
		"zampa_dietro": [(0.52, 0.30, 0.10, 0.15), (0.34, 0.26, 0.07, 0.09), (0.22, 0.38, 0.04, 0.05), (0.07, 0.35, 0.033, 0.037), (0.0, 0.34, 0.042, 0.052)],
		"garretto": 2,
		"coda": [(0.64, 0.50, 0.035), (0.54, 0.60, 0.022), (0.42, 0.64, 0.014), (0.36, 0.65, 0.028)],
		"punta_coda": "muso",
		"orecchio": [(0.09, 0.64, -0.58, 0.05, 0.022), (0.13, 0.72, -0.56, 0.04, 0.016), (0.15, 0.78, -0.55, 0.006, 0.006)],
		"zanna": [(0.055, 0.40, -0.84, 0.018, 0.018), (0.09, 0.43, -0.86, 0.013, 0.013), (0.10, 0.50, -0.85, 0.002, 0.002)],
		"cresta": [(0.72, -0.56, 0.012, 0.02), (0.80, -0.36, 0.035, 0.07), (0.79, -0.10, 0.03, 0.05), (0.73, 0.22, 0.02, 0.035), (0.66, 0.42, 0.008, 0.012)],
		"colore_cresta": "nero_trombetta",
	}


def _lepre() -> dict:
	return {
		"pelo": "pelo_lepre", "pancia": "crema", "naso": "muso_rosa",
		"tronco": [(0.165, 0.23, 0.03, 0.03, 0.03), (0.17, 0.19, 0.085, 0.085, 0.08), (0.17, 0.09, 0.095, 0.095, 0.085),
			(0.16, -0.03, 0.07, 0.07, 0.07), (0.165, -0.11, 0.065, 0.065, 0.07)],
		"collo": [(0.17, -0.08, 0.06, 0.06), (0.22, -0.14, 0.045, 0.045), (0.26, -0.17, 0.042, 0.042)],
		"testa": [(0.265, -0.12, 0.03, 0.03, 0.03), (0.275, -0.17, 0.058, 0.052, 0.05), (0.255, -0.23, 0.04, 0.032, 0.035), (0.245, -0.27, 0.018, 0.015, 0.018)],
		"occhio": (0.048, 0.29, -0.20, 0.012),
		"passo_davanti": 0.048, "passo_dietro": 0.075,
		"zampa_davanti": [(0.17, -0.09, 0.03, 0.04), (0.10, -0.085, 0.022, 0.025), (0.06, -0.09, 0.016, 0.018), (0.022, -0.10, 0.014, 0.016), (0.0, -0.115, 0.02, 0.032)],
		"gomito": 2,
		"zampa_dietro": [(0.18, 0.12, 0.038, 0.085), (0.11, 0.07, 0.032, 0.055), (0.065, 0.17, 0.018, 0.022), (0.022, 0.11, 0.016, 0.02), (0.0, 0.07, 0.022, 0.06)],
		"garretto": 2,
		"coda": [(0.20, 0.21, 0.025), (0.23, 0.25, 0.038), (0.25, 0.27, 0.012)],
		"colore_coda": "bianco",
		"orecchio": [(0.028, 0.31, -0.155, 0.018, 0.012), (0.045, 0.40, -0.12, 0.028, 0.01), (0.055, 0.48, -0.095, 0.022, 0.008), (0.06, 0.53, -0.08, 0.003, 0.003)],
	}


def _gatto() -> dict:
	def pezzato(p):
		x, y, z = p
		# pettorina e calzini bianchi, strisce scure sul dorso
		if (z < -0.08 and y < 0.20) or y < 0.035:
			return "bianco"
		if y > 0.235 and z > -0.08 and int((z + 1.0) / 0.038) % 2 == 0:
			return "ruggine"
		return None

	return {
		"pelo": "pelo_gatto", "pancia": "crema", "naso": "muso_rosa", "macchia": pezzato, "zampe": "pelo_gatto", "zoccolo": "bianco",
		"tronco": [(0.20, 0.19, 0.025, 0.025, 0.025), (0.20, 0.16, 0.058, 0.06, 0.055), (0.19, 0.07, 0.066, 0.065, 0.065),
			(0.19, -0.03, 0.060, 0.062, 0.062), (0.195, -0.11, 0.058, 0.062, 0.065), (0.20, -0.15, 0.035, 0.04, 0.045)],
		"collo": [(0.21, -0.11, 0.045, 0.048), (0.26, -0.16, 0.036, 0.038), (0.29, -0.18, 0.036, 0.038)],
		"testa": [(0.295, -0.135, 0.03, 0.03, 0.03), (0.305, -0.175, 0.066, 0.055, 0.052), (0.295, -0.22, 0.06, 0.042, 0.048),
			(0.28, -0.25, 0.028, 0.018, 0.024), (0.28, -0.262, 0.01, 0.008, 0.01)],
		"muso_da": 3, "muso": "bianco",
		"occhio": (0.033, 0.318, -0.227, 0.0115),
		"passo_davanti": 0.042, "passo_dietro": 0.046,
		"zampa_davanti": [(0.20, -0.10, 0.028, 0.038), (0.13, -0.095, 0.021, 0.024), (0.085, -0.10, 0.017, 0.019), (0.022, -0.105, 0.015, 0.016), (0.0, -0.115, 0.021, 0.028)],
		"gomito": 2,
		"zampa_dietro": [(0.20, 0.12, 0.033, 0.058), (0.135, 0.09, 0.026, 0.036), (0.075, 0.155, 0.015, 0.02), (0.022, 0.135, 0.014, 0.017), (0.0, 0.12, 0.021, 0.028)],
		"garretto": 2,
		"coda": [(0.225, 0.17, 0.022), (0.27, 0.24, 0.020), (0.35, 0.275, 0.019), (0.43, 0.27, 0.019), (0.48, 0.235, 0.014)],
		"punta_coda": "bianco",
		"orecchio": [(0.04, 0.345, -0.175, 0.026, 0.014), (0.052, 0.385, -0.172, 0.016, 0.008), (0.06, 0.415, -0.17, 0.002, 0.002)],
	}


def _cane() -> dict:
	def focato(p):
		x, y, z = p
		# come un segugio delle valli: pettorina chiara e zampe focate
		if z < -0.22 and y < 0.42 and y > 0.2:
			return "crema"
		if y < 0.17:
			return "bruno_mazza"
		return None

	return {
		"pelo": "pelo_cane", "pancia": "bruno_mazza", "macchia": focato, "zampe": "pelo_cane", "zoccolo": "bruno_mazza", "muso": "bruno_mazza",
		"tronco": [(0.42, 0.33, 0.04, 0.045, 0.045), (0.42, 0.28, 0.10, 0.11, 0.09), (0.40, 0.12, 0.105, 0.11, 0.10),
			(0.40, -0.06, 0.12, 0.13, 0.14), (0.41, -0.21, 0.12, 0.135, 0.15), (0.41, -0.29, 0.075, 0.09, 0.10)],
		"collo": [(0.44, -0.21, 0.09, 0.10), (0.54, -0.31, 0.068, 0.075), (0.61, -0.36, 0.062, 0.068)],
		"testa": [(0.625, -0.30, 0.055, 0.055, 0.055), (0.64, -0.37, 0.095, 0.085, 0.082), (0.615, -0.45, 0.07, 0.055, 0.075),
			(0.59, -0.53, 0.047, 0.037, 0.05), (0.588, -0.58, 0.04, 0.032, 0.038)],
		"occhio": (0.064, 0.67, -0.435, 0.016),
		"passo_davanti": 0.08, "passo_dietro": 0.082,
		"zampa_davanti": [(0.42, -0.20, 0.052, 0.072), (0.28, -0.19, 0.035, 0.042), (0.18, -0.195, 0.028, 0.032), (0.045, -0.205, 0.024, 0.027), (0.0, -0.225, 0.034, 0.048)],
		"gomito": 2,
		"zampa_dietro": [(0.42, 0.22, 0.06, 0.105), (0.28, 0.17, 0.045, 0.062), (0.165, 0.28, 0.025, 0.033), (0.045, 0.25, 0.023, 0.027), (0.0, 0.23, 0.033, 0.047)],
		"garretto": 2,
		"coda": [(0.48, 0.29, 0.035), (0.53, 0.37, 0.028), (0.62, 0.42, 0.022), (0.70, 0.43, 0.012)],
		"punta_coda": "crema",
		"orecchio": [(0.078, 0.70, -0.36, 0.02, 0.038), (0.118, 0.66, -0.36, 0.016, 0.048), (0.128, 0.57, -0.375, 0.012, 0.03), (0.128, 0.545, -0.38, 0.003, 0.006)],
		"collare": (0.525, -0.295, 0.084, 0.092),
	}


def _capra(pelo: str, pancia: str, collare: bool, corna: float) -> dict:
	e = {
		"pelo": pelo, "pancia": pancia, "naso": "muso_rosa", "zampe": pelo,
		"tronco": [(0.55, 0.36, 0.04, 0.05, 0.05), (0.54, 0.30, 0.12, 0.12, 0.12), (0.52, 0.13, 0.155, 0.14, 0.17),
			(0.52, -0.07, 0.16, 0.145, 0.175), (0.54, -0.23, 0.13, 0.15, 0.16), (0.54, -0.32, 0.08, 0.10, 0.11)],
		"collo": [(0.56, -0.23, 0.095, 0.11), (0.69, -0.34, 0.062, 0.078), (0.77, -0.40, 0.052, 0.062)],
		"testa": [(0.79, -0.35, 0.045, 0.045, 0.045), (0.80, -0.41, 0.078, 0.07, 0.068), (0.755, -0.49, 0.055, 0.05, 0.06),
			(0.70, -0.56, 0.038, 0.032, 0.042), (0.685, -0.59, 0.03, 0.025, 0.028)],
		"occhio": (0.063, 0.82, -0.445, 0.016),
		"passo_davanti": 0.095, "passo_dietro": 0.095,
		"zampa_davanti": [(0.52, -0.21, 0.055, 0.075), (0.35, -0.21, 0.038, 0.046), (0.23, -0.215, 0.031, 0.036), (0.065, -0.22, 0.022, 0.025), (0.0, -0.23, 0.031, 0.042)],
		"gomito": 2,
		"zampa_dietro": [(0.52, 0.23, 0.065, 0.11), (0.35, 0.19, 0.047, 0.065), (0.23, 0.29, 0.027, 0.036), (0.065, 0.265, 0.022, 0.025), (0.0, 0.255, 0.031, 0.042)],
		"garretto": 2,
		"coda": [(0.62, 0.30, 0.032), (0.68, 0.37, 0.03), (0.74, 0.40, 0.008)],
		"orecchio": [(0.062, 0.815, -0.39, 0.018, 0.024), (0.135, 0.795, -0.38, 0.014, 0.038), (0.20, 0.755, -0.375, 0.003, 0.006)],
		"corno": [(0.035, 0.85, -0.405, 0.022, 0.026), (0.052, 0.85 + corna * 0.7, -0.375, 0.017, 0.02),
			(0.075, 0.85 + corna, -0.30, 0.012, 0.013), (0.09, 0.85 + corna * 0.8, -0.23, 0.002, 0.002)],
		"barba": [(0.0, 0.70, -0.51, 0.022, 0.018), (0.0, 0.62, -0.505, 0.016, 0.012), (0.0, 0.565, -0.495, 0.002, 0.002)],
		"colore_barba": pancia,
	}
	if collare:
		e["collare"] = (0.66, -0.318, 0.075, 0.09)
	return e


SPECIE = {
	"cinghiale": _cinghiale,
	"lepre": _lepre,
	"gatto": _gatto,
	"cane_ottavio": _cane,
	"capra": lambda: _capra("capra", "crema", False, 0.14),
	"bianchina": lambda: _capra("intonaco_bianco", "bianco", True, 0.11),
}


# --- Il file .glb con la pelle ---------------------------------------------------------------
def save_skinned_glb(path: Path, m: Bestia, palette_uri: str = "../palette.png") -> None:
	w = GlbWriter()
	index = {name: i for i, (name, _p, _pos) in enumerate(m.bones)}
	pos, nrm, uv, joints, weights, idx = [], [], [], bytearray(), [], []
	for pts, ws, name in m.faces:
		n = newell(pts)
		base = len(pos)
		for p, wd in zip(pts, ws):
			pos.append(tuple(p))
			nrm.append(n)
			uv.append(color_uv(name))
			top = sorted(wd.items(), key=lambda kv: -kv[1])[:4]
			top += [("root", 0.0)] * (4 - len(top))
			total = sum(v for _k, v in top)
			joints += bytes(index[k] for k, _v in top)
			weights.append(tuple(v / total for _k, v in top))
		for i in range(1, len(pts) - 1):
			idx += [base, base + i, base + i + 1]

	def raw(data: bytes, component: int, count: int, kind: str, target: int = 34962) -> int:
		view = w._push(data, target)
		w.accessors.append({"bufferView": view, "componentType": component, "count": count, "type": kind})
		return len(w.accessors) - 1

	attrs = {
		"POSITION": w.accessor(pos, "VEC3"), "NORMAL": w.accessor(nrm, "VEC3"), "TEXCOORD_0": w.accessor(uv, "VEC2"),
		"JOINTS_0": raw(bytes(joints), 5121, len(pos), "VEC4"),
		"WEIGHTS_0": raw(struct.pack(f"<{len(weights) * 4}f", *[c for v in weights for c in v]), 5126, len(pos), "VEC4"),
	}
	prim = {"attributes": attrs, "indices": w.accessor(idx, "SCALAR"), "material": 0}
	# posa di riposo: solo spostamenti, nessuna rotazione
	inverse = bytearray()
	for _name, _parent, p in m.bones:
		inverse += struct.pack("<16f", 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1)
	view = w._push(bytes(inverse), 34962)
	del w.views[view]["target"]
	w.accessors.append({"bufferView": view, "componentType": 5126, "count": len(m.bones), "type": "MAT4"})
	bind = len(w.accessors) - 1

	nodes = []
	for name, parent, p in m.bones:
		at = m.bones[index[parent]][2] if parent else (0.0, 0.0, 0.0)
		node = {"name": name, "translation": list(sub(p, at))}
		kids = [index[n] for n, par, _q in m.bones if par == name]
		if kids:
			node["children"] = kids
		nodes.append(node)
	mesh_node = len(nodes)
	nodes.append({"name": "Modello", "mesh": 0, "skin": 0})
	nodes.append({"name": "Armature", "children": [0, mesh_node]})
	gltf = {
		"asset": {"version": "2.0", "generator": "Pianvecchio tools/modelli/bestie.py"},
		"scene": 0,
		"scenes": [{"nodes": [len(nodes) - 1]}],
		"nodes": nodes,
		"meshes": [{"name": "Modello", "primitives": [prim]}],
		"skins": [{"joints": list(range(len(m.bones))), "inverseBindMatrices": bind, "skeleton": 0}],
		"materials": [{"name": "palette", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 1.0}}],
		"textures": [{"sampler": 0, "source": 0}],
		"samplers": [{"magFilter": 9728, "minFilter": 9728, "wrapS": 33071, "wrapT": 33071}],
		"images": [{"uri": palette_uri}],
		"accessors": w.accessors,
		"bufferViews": w.views,
		"buffers": [{"byteLength": len(w.bin)}],
	}
	while len(w.bin) % 4:
		w.bin.append(0)
	gltf["buffers"][0]["byteLength"] = len(w.bin)
	js = json.dumps(gltf, separators=(",", ":")).encode()
	js += b" " * ((4 - len(js) % 4) % 4)
	out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(w.bin))
	out += struct.pack("<II", len(js), 0x4E4F534A) + js
	out += struct.pack("<II", len(w.bin), 0x004E4942) + bytes(w.bin)
	path.write_bytes(out)
