"""Mini-libreria per costruire modelli low-poly e salvarli in .glb.

Niente dipendenze esterne a parte Pillow (per la palette PNG).
Ogni faccia ha un nome di colore della palette: le UV puntano al centro
della casella di quel colore in palette.png, così tutti i modelli
condividono una sola texture.
"""
from __future__ import annotations

import json
import math
import struct
from pathlib import Path

# --- Palette -----------------------------------------------------------------
# Toni freddi e saturi, autunno di montagna (vedi GDD, "Stile visivo").
# L'ordine conta: la posizione nella lista è la casella nella palette.
PALETTE: list[tuple[str, tuple[int, int, int]]] = [
	# pietre
	("pietra_chiara", (200, 188, 166)),
	("pietra", (156, 146, 130)),
	("pietra_scura", (110, 102, 92)),
	("piode", (98, 96, 106)),
	("piode_scura", (72, 68, 78)),
	("cotto", (198, 104, 66)),
	("terra", (92, 70, 52)),
	("ghiaia", (170, 160, 144)),
	# legni
	("legno_chiaro", (208, 150, 88)),
	("legno", (160, 98, 52)),
	("legno_scuro", (108, 66, 38)),
	("legno_vecchio", (146, 124, 100)),
	("ceppi", (196, 160, 112)),
	("trave", (88, 54, 32)),
	("paglia", (222, 190, 104)),
	("fieno", (160, 150, 84)),
	# intonaci e colori
	("intonaco_bianco", (242, 232, 208)),
	("intonaco_rosa", (238, 172, 150)),
	("intonaco_ocra", (240, 194, 104)),
	("intonaco_sporco", (212, 196, 164)),
	("verde_scuri", (56, 128, 88)),
	("rosso_scuri", (180, 60, 46)),
	("azzurro", (92, 164, 206)),
	("giallo", (226, 186, 70)),
	# natura
	("erba", (78, 108, 72)),
	("erba_scura", (52, 80, 60)),
	("edera", (44, 92, 52)),
	("geranio", (232, 52, 62)),
	("acqua", (64, 110, 128)),
	("neve", (236, 240, 244)),
	("cielo_notte", (30, 36, 52)),
	("muschio", (96, 112, 62)),
	# metalli e varie
	("ferro", (54, 54, 60)),
	("rame", (166, 96, 60)),
	("rame_verde", (88, 150, 128)),
	("nero", (20, 20, 22)),
	("pannello", (34, 52, 92)),
	("bianco", (245, 245, 240)),
	("ruggine", (130, 66, 40)),
	("ottone", (190, 156, 72)),
	# vegetazione e montagne (aggiunti in fondo per non spostare le caselle)
	("abete", (38, 70, 56)),
	("abete_chiaro", (56, 92, 66)),
	("larice", (200, 146, 52)),
	("larice_scuro", (164, 104, 40)),
	("corteccia", (84, 62, 50)),
	("roccia_monte", (104, 112, 128)),
	("roccia_monte_scura", (76, 84, 102)),
	("prato_monte", (74, 96, 76)),
	# oggetti
	("mela", (176, 36, 40)),
	("pera", (186, 176, 72)),
	("uva", (86, 40, 92)),
	("patata", (176, 140, 92)),
	("carota", (220, 110, 40)),
	("cipolla", (196, 150, 90)),
	("verde_foglia", (92, 150, 60)),
	("zucca", (222, 120, 30)),
	("pomodoro", (206, 48, 36)),
	("porcino", (120, 72, 40)),
	("crema", (230, 214, 176)),
	("acciaio", (150, 156, 164)),
	("acciaio_scuro", (90, 96, 104)),
	("brunito", (40, 42, 48)),
	("noce", (100, 58, 34)),
	("manico_rosso", (160, 40, 36)),
	("cartone", (170, 136, 90)),
	("verde_cavolo", (120, 160, 96)),
	# latifoglie, torrente, cascina e animali
	("betulla_corteccia", (226, 222, 210)),
	("betulla", (212, 182, 70)),
	("faggio", (180, 104, 46)),
	("faggio_scuro", (138, 78, 38)),
	("castagno", (118, 116, 50)),
	("castagno_scuro", (88, 86, 40)),
	("riccio", (156, 150, 72)),
	("letame", (70, 52, 36)),
	("acqua_torrente", (70, 120, 130)),
	("mucca", (236, 228, 214)),
	("muso_rosa", (206, 150, 140)),
	("capra", (150, 120, 86)),
	("corno", (210, 200, 170)),
	("quercia", (122, 104, 44)),
	("quercia_scura", (96, 80, 36)),
	("pioppo", (200, 176, 66)),
	("macchia", (74, 34, 30)),
	("vetro_lume", (236, 214, 150)),
	("ghiaia_strada", (98, 94, 86)),
	("erba_secca", (112, 112, 74)),
	("solco", (80, 70, 60)),
	# toni più chiari per la cima delle chiome (genera_paesaggio.py: zolla())
	("faggio_chiaro", (208, 134, 64)),
	("castagno_chiaro", (146, 142, 66)),
	("quercia_chiara", (150, 128, 58)),
	("pioppo_chiaro", (222, 200, 90)),
	# il vestito delle case (vestito_casa.py): più toni caldi per ogni materiale
	("muro_a", (166, 156, 140)),
	("muro_b", (142, 134, 124)),
	("muro_c", (188, 174, 148)),
	("muro_d", (122, 118, 116)),
	("muro_e", (168, 144, 114)),
	("malta", (84, 76, 68)),
	("concio_a", (202, 192, 172)),
	("concio_b", (186, 174, 154)),
	("concio_c", (214, 202, 178)),
	("losa_a", (104, 106, 114)),
	("losa_b", (88, 92, 102)),
	("losa_c", (126, 124, 124)),
	("losa_d", (116, 106, 98)),
	("losa_e", (74, 78, 90)),
	("losa_muschio", (112, 122, 70)),
	("asse_miele_a", (182, 116, 64)),
	("asse_miele_b", (160, 96, 50)),
	("asse_miele_c", (200, 136, 80)),
	("asse_scura_a", (104, 64, 40)),
	("asse_scura_b", (90, 54, 36)),
	("asse_scura_c", (124, 78, 48)),
	("asse_grigia_a", (150, 136, 116)),
	("asse_grigia_b", (130, 116, 98)),
	("asse_grigia_c", (168, 154, 132)),
	("asse_testa", (214, 166, 106)),
	("calce_crema", (242, 228, 198)),
	("calce_rosa", (230, 162, 134)),
	("calce_ocra", (236, 186, 100)),
	("calce_grigia", (206, 196, 174)),
	("scuro_verde", (54, 124, 84)),
	("scuro_rosso", (178, 62, 46)),
	("scuro_azzurro", (78, 146, 178)),
	("geranio_foglia", (84, 134, 56)),
	("geranio_rosa", (236, 112, 128)),
	("ferro_caldo", (52, 48, 50)),
	("fuliggine", (38, 34, 34)),
	("malta_chiara", (150, 138, 120)),
	("cotto_a", (190, 104, 72)),
	("cotto_b", (170, 90, 62)),
	("cotto_c", (206, 122, 86)),
	# strade, sentieri e piazza (strade.py): tinta sempre sotto 0,11, o lo shader del
	# terreno la prende per erba
	("strada_a", (166, 148, 122)),
	("strada_b", (153, 134, 108)),
	("strada_c", (134, 114, 90)),
	("sentiero_a", (144, 118, 90)),
	("sentiero_b", (130, 104, 78)),
	("sentiero_c", (114, 90, 68)),
	("lastra_a", (196, 182, 162)),
	("lastra_b", (178, 166, 150)),
	("lastra_c", (160, 152, 142)),
	("lastra_d", (140, 134, 130)),
	("sabbia_piazza", (138, 118, 94)),
	("piastrella_bianca_a", (244, 242, 236)),
	("piastrella_bianca_b", (232, 234, 232)),
	("piastrella_azzurra_a", (166, 208, 222)),
	("piastrella_azzurra_b", (152, 197, 214)),
	("piastrella_blu_a", (58, 104, 164)),
	("piastrella_blu_b", (50, 93, 150)),
	# torrente (fiume.py): tinte sotto 0,11 o quasi grigie, o lo shader del terreno le fa verdi
	("greto_a", (186, 176, 162)),
	("greto_b", (168, 158, 146)),
	("greto_c", (200, 188, 170)),
	("fondo_a", (132, 122, 108)),
	("fondo_b", (116, 108, 98)),
	("masso_a", (150, 150, 154)),
	("masso_b", (130, 132, 140)),
	("masso_c", (168, 164, 160)),
	# suolo.py: i verdi del prato attorno al paese e la terra nuda (sotto 0,12 di tinta: resta marrone)
	("suolo_a", (88, 116, 70)),
	("suolo_b", (68, 98, 64)),
	("suolo_c", (104, 120, 70)),
	("suolo_secco", (110, 106, 72)),
	("zolla_a", (122, 106, 84)),
	("zolla_b", (108, 92, 73)),
]
# Natura (funghi, fiori, animali): caselle riservate da NATURA_START in poi, così chi
# aggiunge colori in fondo a PALETTE non sposta questi (e viceversa).
NATURA_START = 192
PALETTE_NATURA: list[tuple[str, tuple[int, int, int]]] = [
	("porcino_chiaro", (176, 124, 72)),
	("porcino_scuro", (74, 46, 30)),
	("porcino_nero", (48, 34, 28)),
	("pori_gialli", (206, 190, 96)),
	("pori_rossi", (190, 60, 40)),
	("verde_oliva", (150, 150, 92)),
	("rosso_amanita", (214, 40, 30)),
	("arancio_ovolo", (236, 128, 24)),
	("tuorlo", (240, 196, 60)),
	("bianco_volva", (238, 234, 222)),
	("bruno_pantera", (120, 92, 64)),
	("bruno_psilo", (150, 118, 70)),
	("crema_steccherino", (232, 186, 120)),
	("giallo_gallinaccio", (236, 168, 40)),
	("baio", (110, 64, 36)),
	("grigio_leccino", (124, 108, 92)),
	("arancio_leccino", (210, 96, 40)),
	("ruggine_leccino", (168, 74, 40)),
	("squame_nere", (40, 36, 34)),
	("grigio_grifola", (130, 120, 108)),
	("giallo_laricino", (214, 150, 40)),
	("bruno_mazza", (120, 92, 70)),
	("grigio_satana", (206, 204, 190)),
	("miele", (190, 140, 60)),
	("zolfo", (206, 196, 70)),
	("nero_trombetta", (44, 40, 46)),
	("fulvo_cortinario", (176, 98, 46)),
	("rosa_tilopilo", (196, 160, 150)),
	("rosso_russula", (220, 30, 50)),
	("ocra_sclerodermo", (196, 164, 90)),
	("tartufo", (196, 178, 130)),
	("castagna", (112, 58, 30)),
	("riccio", (150, 160, 70)),
	("mirtillo", (52, 56, 110)),
	("fragola", (214, 36, 40)),
	("blu_genziana", (40, 70, 190)),
	("feltro", (220, 222, 210)),
	("arnica", (240, 170, 30)),
	("rododendro", (200, 50, 110)),
	("carne", (176, 64, 60)),
	("osso", (226, 214, 186)),
	("pelo_cinghiale", (70, 56, 46)),
	("pelo_lepre", (150, 124, 92)),
	("pelo_gatto", (200, 130, 60)),
	("pelo_cane", (60, 44, 34)),
	("rosa_maiale", (226, 160, 150)),
	("pezzato_mucca", (240, 236, 228)),
	("pelo_capra", (200, 190, 170)),
	("muso", (60, 50, 50)),
	("corno", (210, 200, 170)),
	("collare_rosso", (180, 30, 30)),
	# il Lungo (tools/modelli/genera_creatura.py)
	("pelle_lungo", (88, 84, 82)),
	("pelo_lungo", (30, 28, 32)),
	("palco_lungo", (78, 66, 56)),
	("orbita", (12, 10, 12)),
	("osso_lungo", (196, 188, 170)),
]
GRID = 16  # caselle per lato (fino a 256 colori)
CELL = 8  # pixel per casella
assert len(PALETTE) <= NATURA_START, "PALETTE ha raggiunto le caselle riservate alla natura"
assert NATURA_START + len(PALETTE_NATURA) <= GRID * GRID
_INDEX = {name: i for i, (name, _c) in enumerate(PALETTE)}
_INDEX.update({name: NATURA_START + i for i, (name, _c) in enumerate(PALETTE_NATURA)})

# Colori che non usano la palette ma un materiale a parte.
GLASS = "vetro"


def color_uv(name: str) -> tuple[float, float]:
	i = _INDEX[name]
	col, row = i % GRID, i // GRID
	return ((col + 0.5) / GRID, (row + 0.5) / GRID)


def write_palette(path: Path) -> None:
	from PIL import Image, ImageDraw

	size = GRID * CELL
	img = Image.new("RGB", (size, size), (255, 0, 255))
	draw = ImageDraw.Draw(img)
	cells = list(enumerate(PALETTE)) + [(NATURA_START + i, c) for i, c in enumerate(PALETTE_NATURA)]
	for i, (_name, rgb) in cells:
		x, y = (i % GRID) * CELL, (i // GRID) * CELL
		draw.rectangle([x, y, x + CELL - 1, y + CELL - 1], fill=rgb)
	img.save(path)


# --- Vettori -----------------------------------------------------------------
def add(a, b):
	return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a, b):
	return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def mul(a, s: float):
	return (a[0] * s, a[1] * s, a[2] * s)


def dot(a, b) -> float:
	return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
	return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(a):
	length = math.sqrt(dot(a, a))
	return (0.0, 0.0, 0.0) if length == 0 else mul(a, 1.0 / length)


def newell(pts):
	n = [0.0, 0.0, 0.0]
	for i, p in enumerate(pts):
		q = pts[(i + 1) % len(pts)]
		n[0] += (p[1] - q[1]) * (p[2] + q[2])
		n[1] += (p[2] - q[2]) * (p[0] + q[0])
		n[2] += (p[0] - q[0]) * (p[1] + q[1])
	return norm(tuple(n))


def rot_y(p, angle: float):
	c, s = math.cos(angle), math.sin(angle)
	return (p[0] * c + p[2] * s, p[1], -p[0] * s + p[2] * c)


# --- Mesh --------------------------------------------------------------------
class Mesh:
	"""Elenco di facce piane convesse, ognuna con un colore."""

	def __init__(self) -> None:
		self.faces: list[tuple[list, str]] = []
		# colore di ogni vertice, faccia per faccia (facoltativo): moltiplica la palette
		self.colori: list | None = None
		# una pelle sola, come il terreno: nessuna faccia sta sopra un'altra, quindi save_glb
		# salta la ricerca delle facce complanari (che su un prato piano dura minuti)
		self.pelle = False

	def face(self, pts, color) -> None:
		n = newell(pts)
		if n == (0.0, 0.0, 0.0):
			return
		name = color(n) if callable(color) else color
		self.faces.append((list(pts), name))

	def extrude(self, poly, d, color) -> None:
		"""Estrude un poligono convesso lungo il vettore d (crea un prisma chiuso)."""
		if dot(newell(poly), d) < 0:
			poly = list(reversed(poly))
		top = [add(p, d) for p in poly]
		self.face(list(reversed(poly)), color)
		self.face(top, color)
		for i in range(len(poly)):
			a, b = poly[i], poly[(i + 1) % len(poly)]
			self.face([a, b, add(b, d), add(a, d)], color)

	def box(self, mn, mx, color) -> None:
		if mx[0] - mn[0] <= 1e-4 or mx[1] - mn[1] <= 1e-4 or mx[2] - mn[2] <= 1e-4:
			return
		rect = [(mn[0], mn[1], mn[2]), (mx[0], mn[1], mn[2]), (mx[0], mn[1], mx[2]), (mn[0], mn[1], mx[2])]
		self.extrude(rect, (0, mx[1] - mn[1], 0), color)

	def obox(self, c, u, v, w: float, h: float, t: float, color) -> None:
		"""Box orientato: centro c, assi u (larghezza w) e v (altezza h), spessore t lungo u x v."""
		u, v = norm(u), norm(v)
		n = norm(cross(u, v))
		hw, hh = mul(u, w / 2), mul(v, h / 2)
		base = sub(c, mul(n, t / 2))
		rect = [sub(sub(base, hw), hh), sub(add(base, hw), hh), add(add(base, hw), hh), add(sub(base, hw), hh)]
		self.extrude(rect, mul(n, t), color)

	def prism_y(self, center, radius: float, sides: int, y0: float, y1: float, color, rot: float = 0.0) -> None:
		poly = []
		for i in range(sides):
			a = rot + math.tau * i / sides
			poly.append((center[0] + math.cos(a) * radius, y0, center[2] + math.sin(a) * radius))
		self.extrude(poly, (0, y1 - y0, 0), color)

	def frustum(self, center, r0: float, r1: float, y0: float, y1: float, sides: int, color, rot: float = 0.0) -> None:
		"""Tronco di cono (r1 = 0 per un cono) attorno all'asse Y."""
		bot, top = [], []
		for i in range(sides):
			a = rot + math.tau * i / sides
			c, s = math.cos(a), math.sin(a)
			bot.append((center[0] + c * r0, y0, center[2] + s * r0))
			top.append((center[0] + c * r1, y1, center[2] + s * r1))
		self.face(list(reversed(bot)) if newell(bot)[1] > 0 else bot, color)
		if r1 > 1e-4:
			self.face(top if newell(top)[1] > 0 else list(reversed(top)), color)
		for i in range(sides):
			j = (i + 1) % sides
			if r1 > 1e-4:
				quad = [bot[i], bot[j], top[j], top[i]]
			else:
				quad = [bot[i], bot[j], (center[0], y1, center[2])]
			# orienta verso l'esterno
			mid = mul(add(bot[i], bot[j]), 0.5)
			out = (mid[0] - center[0], 0.0, mid[2] - center[2])
			if dot(newell(quad), out) < 0:
				quad = list(reversed(quad))
			self.face(quad, color)

	def lathe(self, profile, sides: int, color, center=(0, 0, 0), rot: float = 0.0) -> None:
		"""Solido di rotazione attorno all'asse Y: profile è una lista di (raggio, y) dal basso in alto."""
		for (r0, y0), (r1, y1) in zip(profile, profile[1:]):
			if r0 < 1e-4 and r1 < 1e-4:
				continue
			if r0 < 1e-4:
				# cono rovesciato: lo costruisco al contrario e lo capovolgo
				tmp = Mesh()
				tmp.frustum((0, 0, 0), r1, 0.0, -y1, -y0, sides, color, rot)
				for pts, name in tmp.faces:
					self.faces.append(([(center[0] + p[0], center[1] - p[1], center[2] + p[2]) for p in reversed(pts)], name))
				continue
			self.frustum((center[0], 0, center[2]), r0, r1, center[1] + y0, center[1] + y1, sides, color, rot)

	def transformed(self, fn) -> "Mesh":
		"""Nuova mesh con ogni vertice passato per fn(p) -> p."""
		out = Mesh()
		for pts, name in self.faces:
			new = [fn(p) for p in pts]
			# se la trasformazione specchia, l'ordine dei vertici va invertito
			out.faces.append((new, name))
		return out

	def bounds(self):
		pts = [p for f, _n in self.faces for p in f]
		mn = tuple(min(p[i] for p in pts) for i in range(3))
		mx = tuple(max(p[i] for p in pts) for i in range(3))
		return mn, mx

	def add_mesh(self, other: "Mesh", offset=(0, 0, 0), angle: float = 0.0) -> None:
		for pts, name in other.faces:
			self.faces.append(([add(rot_y(p, angle), offset) for p in pts], name))

	def triangle_count(self) -> int:
		return sum(len(p) - 2 for p, _n in self.faces)


def by_normal(top: str, side: str, bottom: str | None = None):
	"""Colore scelto in base all'orientamento della faccia."""
	bottom = bottom or side

	def pick(n) -> str:
		if n[1] > 0.5:
			return top
		if n[1] < -0.5:
			return bottom
		return side

	return pick


# --- Esportazione glTF binario -----------------------------------------------
class GlbWriter:
	def __init__(self) -> None:
		self.bin = bytearray()
		self.views: list[dict] = []
		self.accessors: list[dict] = []

	def _push(self, data: bytes, target: int) -> int:
		while len(self.bin) % 4:
			self.bin.append(0)
		self.views.append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data), "target": target})
		self.bin.extend(data)
		return len(self.views) - 1

	def colori(self, values) -> int:
		"""Colori dei vertici in RGBA a 8 bit, come li tiene Godot: un quarto dello spazio
		dei float. L'alfa sempre piena serve solo ad allineare a 4 byte."""
		data = bytearray()
		for v in values:
			data += bytes(min(255, max(0, round(c * 255))) for c in v) + b"\xff"
		view = self._push(bytes(data), 34962)
		self.accessors.append({"bufferView": view, "componentType": 5121, "normalized": True, "count": len(values), "type": "VEC4"})
		return len(self.accessors) - 1

	def accessor(self, values, kind: str) -> int:
		if kind == "SCALAR":
			data = struct.pack(f"<{len(values)}I", *values)
			view = self._push(data, 34963)
			acc = {"bufferView": view, "componentType": 5125, "count": len(values), "type": "SCALAR"}
		else:
			comps = {"VEC2": 2, "VEC3": 3}[kind]
			flat = [c for v in values for c in v]
			data = struct.pack(f"<{len(flat)}f", *flat)
			view = self._push(data, 34962)
			acc = {"bufferView": view, "componentType": 5126, "count": len(values), "type": kind}
			if kind == "VEC3":
				acc["min"] = [min(v[i] for v in values) for i in range(3)]
				acc["max"] = [max(v[i] for v in values) for i in range(3)]
		self.accessors.append(acc)
		return len(self.accessors) - 1


def _primitive(writer: GlbWriter, faces, material: int | None, with_uv: bool, colori=None, decimali: int | None = None) -> dict:
	pos, nrm, uv, idx = [], [], [], []
	for pts, name in faces:
		n = newell(pts)
		t = color_uv(name) if with_uv and name != GLASS else (0.5, 0.5)
		base = len(pos)
		for p in pts:
			pos.append(p)
			nrm.append(n)
			uv.append(t)
		for i in range(1, len(pts) - 1):
			idx += [base, base + i, base + i + 1]
	if decimali is not None:
		pos = [tuple(round(c, decimali) for c in p) for p in pos]
		nrm = [tuple(round(c, decimali) for c in n) for n in nrm]
	if colori is not None:
		# le case pesano: al decimo di millimetro non si vede, e il file si comprime molto meglio
		pos = [tuple(round(c, 4) for c in p) for p in pos]
		nrm = [tuple(round(c, 4) for c in n) for n in nrm]
	attrs = {"POSITION": writer.accessor(pos, "VEC3"), "NORMAL": writer.accessor(nrm, "VEC3")}
	if with_uv:
		attrs["TEXCOORD_0"] = writer.accessor(uv, "VEC2")
	if colori is not None:
		attrs["COLOR_0"] = writer.colori([c for fila in colori for c in fila])
	prim = {"attributes": attrs, "indices": writer.accessor(idx, "SCALAR")}
	if material is not None:
		prim["material"] = material
	return prim


def fix_coplanar(faces: list, tol: float = 0.004, gap: float = 0.005, passes: int = 4) -> list:
	"""Toglie lo sfarfallio (z-fighting): due facce rivolte dallo stesso lato, sullo stesso
	piano (entro `tol`) e sovrapposte si disegnano a caso una sopra l'altra. Qui la più
	piccola viene spostata in avanti di `gap` lungo la sua normale, così vince sempre lei
	(es. un'asse appoggiata su un'altra, una scritta su un cartello). Si ripete qualche
	volta: una faccia spostata può finire sul piano di una terza."""
	for _ in range(passes):
		faces, moved = _fix_coplanar_pass(faces, tol, gap)
		if not moved:
			break
	return faces


def _fix_coplanar_pass(faces: list, tol: float, gap: float) -> tuple:
	info = []
	for i, (pts, _c) in enumerate(faces):
		n = newell(pts)
		ln = math.sqrt(dot(n, n))
		if ln < 1e-9:
			continue
		n = mul(n, 1.0 / ln)
		# newell() è già normalizzata: l'area va calcolata a parte, altrimenti tutte le
		# facce sembrano grandi uguali e a volte si sposta la più grande (il piano del
		# banco di Ernesto finiva 2 cm sopra i suoi bordi, con le fessure ai lati)
		info.append([i, n, dot(n, pts[0]), _area(pts, n)])
	buckets: dict = {}
	for f in info:
		n = f[1]
		buckets.setdefault((round(n[0], 2), round(n[1], 2), round(n[2], 2)), []).append(f)
	shift: dict = {}
	for fs in buckets.values():
		fs.sort(key=lambda f: f[2])
		for a in range(len(fs)):
			for b in range(a + 1, len(fs)):
				fa, fb = fs[a], fs[b]
				if fb[2] - fa[2] > tol:
					break
				if not _overlap_2d(faces[fa[0]][0], faces[fb[0]][0], fa[1]):
					continue
				small, big = (fa, fb) if fa[3] <= fb[3] else (fb, fa)
				target = max(fa[2], fb[2]) + gap
				shift[small[0]] = max(shift.get(small[0], 0.0), target - small[2])
	out = []
	for i, (pts, c) in enumerate(faces):
		if i in shift:
			n = norm(newell(pts))
			pts = [add(p, mul(n, shift[i])) for p in pts]
		out.append((pts, c))
	return out, len(shift)


def taglia_coplanari(faces: list, tol: float = 1e-4) -> list:
	"""Come fix_coplanar() toglie lo sfarfallio, ma senza muovere niente: dove due facce
	rivolte dallo stesso lato stanno sullo stesso piano e si coprono, la più grande viene
	ritagliata attorno alla più piccola. È la via per gli oggetti che si guardano da vicino
	(armi in mano): lì una faccia spostata di 5 mm è una lastra che vola accanto al pezzo."""
	info = []
	for i, (pts, c) in enumerate(faces):
		n = newell(pts)
		if n != (0.0, 0.0, 0.0) and c != GLASS:
			info.append((i, n, dot(n, pts[0]), _area(pts, n)))
	pezzi = {i: [f[0]] for i, f in enumerate(faces)}
	for a in range(len(info)):
		for b in range(a + 1, len(info)):
			fa, fb = info[a], info[b]
			if abs(fa[2] - fb[2]) > tol or dot(fa[1], fb[1]) < 0.99999:
				continue
			if not _overlap_2d(faces[fa[0]][0], faces[fb[0]][0], fa[1], 5e-5):
				continue
			# a parità di misura vince il pezzo aggiunto dopo (il dettaglio sopra la base)
			small, big = (fa, fb) if fa[3] < fb[3] - 1e-10 else (fb, fa)
			taglio = faces[small[0]][0]
			pezzi[big[0]] = [q for p in pezzi[big[0]] for q in _sottrai(p, taglio, small[1])]
	return [(p, c) for i, (_pts, c) in enumerate(faces) for p in pezzi[i]]


def _sottrai(poly: list, taglio: list, n) -> list:
	"""Il poligono convesso `poly` senza la parte coperta da `taglio` (convesso, stesso piano,
	normale n): da zero a tanti pezzi convessi quanti sono i lati di `taglio`."""
	fuori, resto = [], list(poly)
	for i, a in enumerate(taglio):
		b = taglio[(i + 1) % len(taglio)]
		verso = norm(cross(sub(b, a), n))  # punta fuori dal taglio
		if verso == (0.0, 0.0, 0.0):
			continue
		dentro, esterno = [], []
		for k, p in enumerate(resto):
			q = resto[(k + 1) % len(resto)]
			dp, dq = dot(sub(p, a), verso), dot(sub(q, a), verso)
			if dp >= -1e-7:
				esterno.append(p)
			if dp <= 1e-7:
				dentro.append(p)
			if (dp > 1e-7 and dq < -1e-7) or (dp < -1e-7 and dq > 1e-7):
				x = add(p, mul(sub(q, p), dp / (dp - dq)))
				esterno.append(x)
				dentro.append(x)
		if len(esterno) >= 3 and _area(esterno, n) > 1e-10:
			fuori.append(esterno)
		if len(dentro) < 3 or _area(dentro, n) <= 1e-10:
			return fuori if len(fuori) else []
		resto = dentro
	return fuori


def _area(pts, n) -> float:
	"""Area di un poligono piano con normale (unitaria) n."""
	acc = (0.0, 0.0, 0.0)
	for k in range(len(pts)):
		acc = add(acc, cross(pts[k], pts[(k + 1) % len(pts)]))
	return abs(dot(acc, n)) / 2.0


def _overlap_2d(pa, pb, n, minimo: float = 0.002) -> bool:
	"""Le due facce (sullo stesso piano, normale n) si coprono per più di `minimo` metri?
	Assi separatori sui lati dei due poligoni (convessi): due triangoli dello stesso
	quadrato si toccano solo sul lato comune e non contano."""
	ax = (1.0, 0.0, 0.0) if abs(n[0]) < 0.9 else (0.0, 1.0, 0.0)
	u = norm(cross(n, ax))
	v = cross(n, u)
	a2 = [(dot(p, u), dot(p, v)) for p in pa]
	b2 = [(dot(p, u), dot(p, v)) for p in pb]
	if min(max(p[0] for p in a2), max(p[0] for p in b2)) - max(min(p[0] for p in a2), min(p[0] for p in b2)) <= minimo:
		return False
	if min(max(p[1] for p in a2), max(p[1] for p in b2)) - max(min(p[1] for p in a2), min(p[1] for p in b2)) <= minimo:
		return False
	for poly in (a2, b2):
		for k in range(len(poly)):
			x0, y0 = poly[k]
			x1, y1 = poly[(k + 1) % len(poly)]
			ex, ey = -(y1 - y0), x1 - x0
			le = math.hypot(ex, ey)
			if le < 1e-9:
				continue
			ex, ey = ex / le, ey / le
			pa_ = [x * ex + y * ey for x, y in a2]
			pb_ = [x * ex + y * ey for x, y in b2]
			if min(max(pa_), max(pb_)) - max(min(pa_), min(pb_)) <= minimo:
				return False
	return True


def save_glb(path: Path, nodes: list[tuple[str, Mesh, bool]], palette_uri: str = "palette.png", a_filo: bool = False) -> None:
	"""nodes: (nome nodo, mesh, è_visibile[, posizione]). I nodi non visibili sono collisioni.
	La posizione facoltativa (x, y, z) sposta il nodo: la mesh resta attorno alla sua
	origine, che diventa il perno (serve per girare testa e braccia da codice).

	`a_filo`: le facce sullo stesso piano si ritagliano invece di spostarsi in fuori
	(taglia_coplanari); per tutto quello che si tiene in mano.

	Godot riconosce il suffisso "-colonly" nel nome e crea un corpo statico
	con la forma della mesh, senza disegnarla.
	"""
	w = GlbWriter()
	gltf_nodes, meshes = [], []
	for entry in nodes:
		name, mesh, visible = entry[0], entry[1], entry[2]
		if not mesh.faces:
			continue
		prims = []
		if visible and mesh.colori is not None:
			prims.append(_primitive(w, mesh.faces, 2, True, mesh.colori))
		elif visible and mesh.pelle:
			prims.append(_primitive(w, mesh.faces, 0, True, None, 3))
		elif visible:
			faces = taglia_coplanari(mesh.faces) if a_filo else fix_coplanar(mesh.faces)
			solid = [f for f in faces if f[1] != GLASS]
			glass = [f for f in faces if f[1] == GLASS]
			if solid:
				prims.append(_primitive(w, solid, 0, True))
			if glass:
				prims.append(_primitive(w, glass, 1, True))
		else:
			prims.append(_primitive(w, mesh.faces, None, False))
		meshes.append({"name": name, "primitives": prims})
		node = {"name": name, "mesh": len(meshes) - 1}
		if len(entry) > 3:
			node["translation"] = [float(v) for v in entry[3]]
		gltf_nodes.append(node)
	gltf = {
		"asset": {"version": "2.0", "generator": "Pianvecchio tools/modelli"},
		"scene": 0,
		"scenes": [{"nodes": list(range(len(gltf_nodes)))}],
		"nodes": gltf_nodes,
		"meshes": meshes,
		"materials": [
			{
				"name": "palette",
				"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 1.0},
			},
			{
				"name": "vetro",
				"alphaMode": "BLEND",
				"doubleSided": True,
				"pbrMetallicRoughness": {"baseColorFactor": [0.62, 0.74, 0.82, 0.3], "metallicFactor": 0.0, "roughnessFactor": 0.15},
			},
			{
				"name": "palette_ombre",
				"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 1.0},
			},
		],
		"textures": [{"sampler": 0, "source": 0}],
		"samplers": [{"magFilter": 9728, "minFilter": 9728, "wrapS": 33071, "wrapT": 33071}],
		"images": [{"uri": palette_uri}],
		"accessors": w.accessors,
		"bufferViews": w.views,
		"buffers": [{"byteLength": len(w.bin)}],
	}
	if not any(entry[1].colori is not None for entry in nodes):
		gltf["materials"].pop()  # il materiale con le ombre nei vertici ce l'hanno solo le case
	while len(w.bin) % 4:
		w.bin.append(0)
	js = json.dumps(gltf, separators=(",", ":")).encode()
	js += b" " * ((4 - len(js) % 4) % 4)
	total = 12 + 8 + len(js) + 8 + len(w.bin)
	out = struct.pack("<III", 0x46546C67, 2, total)
	out += struct.pack("<II", len(js), 0x4E4F534A) + js
	out += struct.pack("<II", len(w.bin), 0x004E4942) + bytes(w.bin)
	path.write_bytes(out)
