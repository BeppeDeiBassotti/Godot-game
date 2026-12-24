"""Genera gli oggetti raccoglibili e impugnabili.

Uso (dalla cartella del progetto):
    python3 tools/modelli/genera_oggetti.py

I funghi (compreso il porcino), i fiori e i frutti del bosco li genera genera_natura.py.

Per ogni oggetto crea:
- assets/modelli/oggetti/<id>.glb  il modello;
- data/items/<id>.tres              il tipo di oggetto (ItemDefinition: nome, peso, scena, tags);
- assets/oggetti/<id>.tscn         la scena da mettere nel mondo (Pickup: RigidBody3D + collisione + modello);
- data/armi/<id>.tres              i numeri dell'arma (solo per armi e attrezzi che colpiscono).

Genera anche gli oggetti di scena delle attività (portatile, zappa, carte...), solo come
modello in assets/modelli/attivita/<id>.glb: li tiene in mano chi fa un'attività.

Convenzioni dei modelli (metri, Y in alto):
- cibo: origine al centro dell'oggetto;
- attrezzi e armi bianche: origine nel punto in cui la mano impugna, manico verso -Y,
  la parte che lavora o colpisce verso +Y;
- armi da fuoco: origine sull'impugnatura, canna verso -Z (il davanti della camera in Godot).
"""
from __future__ import annotations

import math
import sys
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from lowpoly import Mesh, add, by_normal, cross, dot, mul, newell, save_glb, sub, write_palette  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT_GLB = ROOT / "assets" / "modelli" / "oggetti"
OUT_SCN = ROOT / "assets" / "oggetti"
OUT_ARMI = ROOT / "data" / "armi"
OUT_ITEMS = ROOT / "data" / "items"


def sfera(m: Mesh, c, r: float, color, sides: int = 8, squash: float = 1.0) -> None:
	prof = []
	n = 4
	for i in range(n + 1):
		a = -math.pi / 2 + math.pi * i / n
		prof.append((max(0.0, math.cos(a) * r), math.sin(a) * r * squash))
	m.lathe(prof, sides, color, center=c)


def cil_y(m: Mesh, c, r: float, y0: float, y1: float, color, sides: int = 6) -> None:
	m.frustum((c[0], 0, c[2]), r, r, y0, y1, sides, color)


def cil_z(m: Mesh, c, r: float, z0: float, z1: float, color, sides: int = 8, r1: float = -1.0) -> None:
	"""Cilindro lungo l'asse Z (canne, manici orizzontali); con r1 un tronco di cono
	(raggio r a z0, r1 a z1; r1 = 0 è una punta)."""
	tmp = Mesh()
	tmp.frustum((0, 0, 0), r, r if r1 < 0 else r1, z0, z1, sides, color)
	for pts, name in tmp.faces:
		# (x, y, z) -> (x, -z, y): rotazione di 90° attorno a X, Y diventa Z
		m.faces.append(([(c[0] + p[0], c[1] - p[2], c[2] + p[1]) for p in pts], name))


# --- Frutta e verdura -------------------------------------------------------------
def mela() -> Mesh:
	m = Mesh()
	m.lathe([(0.0, -0.035), (0.03, -0.03), (0.042, -0.005), (0.04, 0.02), (0.02, 0.035), (0.008, 0.03)], 8, "mela")
	cil_y(m, (0, 0, 0), 0.004, 0.03, 0.05, "legno", 4)
	m.obox((0.012, 0.045, 0), (1, 0.3, 0), (0, 0, 1), 0.025, 0.012, 0.003, "verde_foglia")
	return m


def pera() -> Mesh:
	m = Mesh()
	m.lathe([(0.0, -0.045), (0.032, -0.04), (0.04, -0.015), (0.028, 0.01), (0.018, 0.035), (0.008, 0.05)], 8, "pera")
	cil_y(m, (0, 0, 0), 0.004, 0.05, 0.068, "legno", 4)
	return m


def uva() -> Mesh:
	m = Mesh()
	acini = [(0, 0.04, 0), (-0.02, 0.035, 0.012), (0.02, 0.035, -0.01), (0.01, 0.035, 0.02), (-0.012, 0.03, -0.018),
			(0, 0.015, 0.01), (-0.016, 0.012, -0.004), (0.015, 0.012, 0.004), (0.003, -0.008, -0.006), (-0.006, -0.03, 0.004), (0.008, -0.012, 0.014)]
	for c in acini:
		sfera(m, c, 0.012, "uva", 6)
	cil_y(m, (0, 0, 0), 0.003, 0.045, 0.07, "legno", 4)
	return m


def patata() -> Mesh:
	m = Mesh()
	sfera(m, (0, 0, 0), 0.04, "patata", 7)
	return m.transformed(lambda p: (p[0] * 1.3, p[1] * 0.7, p[2] * 0.9))


def carota() -> Mesh:
	m = Mesh()
	m.lathe([(0.0, -0.09), (0.014, 0.0), (0.016, 0.04), (0.01, 0.05)], 6, "carota")
	for a in (0.0, 2.1, 4.2):
		m.obox((math.cos(a) * 0.01, 0.075, math.sin(a) * 0.01), (math.cos(a) * 0.3, 1, math.sin(a) * 0.3), (-math.sin(a), 0, math.cos(a)), 0.06, 0.012, 0.004, "verde_foglia")
	return m


def cipolla() -> Mesh:
	m = Mesh()
	m.lathe([(0.0, -0.032), (0.03, -0.025), (0.038, 0.0), (0.025, 0.025), (0.006, 0.045), (0.0, 0.055)], 7, "cipolla")
	return m


def cavolo() -> Mesh:
	m = Mesh()
	sfera(m, (0, 0, 0), 0.08, "verde_cavolo", 8, 0.9)
	for a in range(5):
		ang = a * math.tau / 5
		m.obox((math.cos(ang) * 0.07, -0.01, math.sin(ang) * 0.07), (-math.sin(ang), 0, math.cos(ang)), (math.cos(ang) * 0.4, 1, math.sin(ang) * 0.4), 0.09, 0.1, 0.006, "verde_foglia")
	return m


def zucca() -> Mesh:
	m = Mesh()
	m.lathe([(0.0, -0.09), (0.11, -0.08), (0.15, -0.03), (0.15, 0.02), (0.11, 0.07), (0.03, 0.085)], 10, "zucca")
	cil_y(m, (0, 0, 0), 0.015, 0.08, 0.12, "legno_scuro", 5)
	return m


def pomodoro() -> Mesh:
	m = Mesh()
	m.lathe([(0.0, -0.028), (0.03, -0.022), (0.036, 0.0), (0.03, 0.02), (0.012, 0.028)], 8, "pomodoro")
	for a in range(5):
		ang = a * math.tau / 5
		m.obox((math.cos(ang) * 0.01, 0.03, math.sin(ang) * 0.01), (math.cos(ang), 0, math.sin(ang)), (-math.sin(ang), 0, math.cos(ang)), 0.02, 0.006, 0.002, "verde_foglia")
	return m


# --- Cibo pronto e da bere (revisione dopo la 0.6) -----------------------------------
def pane() -> Mesh:
	m = Mesh()
	m.lathe([(0.0, -0.045), (0.085, -0.04), (0.11, -0.01), (0.095, 0.03), (0.05, 0.055), (0.0, 0.06)], 8, "crema")
	# i tagli sulla crosta
	for dx in (-0.035, 0.0, 0.035):
		m.obox((dx, 0.052, 0), (0.3, 0, 1), (1, 0, -0.3), 0.07, 0.012, 0.008, "legno_chiaro")
	return m


def formaggio() -> Mesh:
	m = Mesh()
	# uno spicchio di toma: crosta scura, pasta chiara
	m.extrude([(-0.07, -0.03, -0.05), (0.08, -0.03, 0.0), (-0.07, -0.03, 0.05)], (0, 0.06, 0), by_normal("paglia", "legno_chiaro"))
	return m


def toma_intera() -> Mesh:
	"""Una forma intera di toma: il cilindro basso con la crosta grigio-paglia e lo
	scalzo leggermente bombato, uno spicchio già tagliato che mostra la pasta chiara."""
	m = Mesh()
	m.prism_y((0, 0, 0), 0.13, 10, 0.0, 0.085, by_normal("paglia", "legno_chiaro"))
	m.prism_y((0, 0, 0), 0.11, 10, 0.085, 0.095, "paglia")
	# lo spicchio tagliato: un cuneo di pasta chiara appoggiato accanto
	m.extrude([(0.15, 0.0, -0.03), (0.24, 0.0, 0.0), (0.15, 0.0, 0.03)], (0, 0.07, 0), by_normal("crema", "paglia"))
	return m


def salame() -> Mesh:
	m = Mesh()
	cil_z(m, (0, 0, 0), 0.028, -0.1, 0.1, "rosso_scuri", 7)
	cil_z(m, (0, 0, 0), 0.012, 0.1, 0.125, "crema", 5)
	cil_z(m, (0, 0, 0), 0.012, -0.125, -0.1, "crema", 5)
	return m


def minestra() -> Mesh:
	m = Mesh()
	# la scodella, con la minestra dentro
	m.lathe([(0.0, -0.03), (0.05, -0.03), (0.095, 0.03), (0.085, 0.03), (0.0, 0.0)], 8, "bianco")
	m.prism_y((0, 0, 0), 0.082, 8, 0.012, 0.02, "zucca")
	return m


def bottiglia_piena(color: str, tappo: str) -> Mesh:
	m = Mesh()
	m.frustum((0, 0, 0), 0.038, 0.038, -0.12, 0.05, 7, color)
	m.frustum((0, 0, 0), 0.038, 0.014, 0.05, 0.1, 7, color)
	m.frustum((0, 0, 0), 0.014, 0.014, 0.1, 0.16, 6, color)
	m.frustum((0, 0, 0), 0.016, 0.016, 0.16, 0.18, 6, tappo)
	return m


def vino() -> Mesh:
	m = bottiglia_piena("edera", "legno_chiaro")
	m.frustum((0, 0, 0), 0.039, 0.039, -0.07, 0.0, 7, "crema")  # l'etichetta
	return m


def latte() -> Mesh:
	return bottiglia_piena("bianco", "azzurro")


def borraccia() -> Mesh:
	m = Mesh()
	m.frustum((0, 0, 0), 0.05, 0.05, -0.1, 0.06, 8, "acciaio")
	m.frustum((0, 0, 0), 0.05, 0.02, 0.06, 0.09, 8, "acciaio")
	m.frustum((0, 0, 0), 0.022, 0.022, 0.09, 0.12, 6, "acciaio_scuro")
	m.frustum((0, 0, 0), 0.052, 0.052, -0.06, 0.02, 8, "verde_scuri")  # la fodera di panno
	return m


# --- Sostanze (scheda 16): alcol, tabacco, canapa, polveri ----------------------------
def grappa() -> Mesh:
	"""Bottiglietta di grappa senza etichetta, col tappo di sughero: roba di cantina."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.03, 0.03, -0.09, 0.03, 7, "vetro_lume")
	m.frustum((0, 0, 0), 0.03, 0.011, 0.03, 0.07, 7, "vetro_lume")
	m.frustum((0, 0, 0), 0.011, 0.011, 0.07, 0.11, 6, "vetro_lume")
	m.frustum((0, 0, 0), 0.012, 0.012, 0.105, 0.125, 6, "legno_chiaro")
	m.box((-0.031, -0.04, -0.005), (0.031, -0.01, 0.005), "crema")  # un nastro di carta scritto a mano
	return m


def sigaretta() -> Mesh:
	m = Mesh()
	cil_z(m, (0, 0, 0), 0.0045, -0.03, 0.035, "bianco", 6)
	cil_z(m, (0, 0, 0), 0.0046, 0.035, 0.05, "zucca", 6)  # il filtro
	cil_z(m, (0, 0, 0), 0.0044, -0.034, -0.03, "grigio_satana", 6)  # la cenere
	return m


def bende() -> Mesh:
	"""Un rotolo di bende di garza, bianco."""
	m = Mesh()
	cil_z(m, (0, 0, 0), 0.026, -0.03, 0.03, "bianco", 10)
	return m


def stecca() -> Mesh:
	"""Due assicelle di legno tenute insieme da due fasce: per tenere ferma una gamba rotta."""
	m = Mesh()
	m.box((-0.035, -0.008, -0.18), (-0.008, 0.008, 0.18), "legno_chiaro")
	m.box((0.008, -0.008, -0.18), (0.035, 0.008, 0.18), "legno_chiaro")
	m.box((-0.04, -0.012, -0.12), (0.04, 0.012, -0.09), "bianco")  # le fasce, un blocco solo per parte
	m.box((-0.04, -0.012, 0.09), (0.04, 0.012, 0.12), "bianco")
	return m


def trinciato() -> Mesh:
	"""La busta del trinciato forte, piegata."""
	m = Mesh()
	m.box((-0.045, -0.012, -0.06), (0.045, 0.012, 0.06), "cotto")
	m.box((-0.046, 0.0, -0.06), (0.046, 0.013, -0.02), "legno_scuro")  # la patta
	m.box((-0.025, 0.0125, 0.0), (0.025, 0.0135, 0.04), "crema")  # l'etichetta
	return m


def pipa() -> Mesh:
	m = Mesh()
	m.frustum((0, 0, 0), 0.016, 0.019, -0.02, 0.025, 8, "legno_scuro")  # il fornello
	cil_z(m, (0, -0.012, 0), 0.005, 0.015, 0.1, "legno_scuro", 6)  # la cannuccia
	cil_z(m, (0, -0.012, 0), 0.0052, 0.1, 0.125, "acciaio_scuro", 6)  # il bocchino
	return m


def canna() -> Mesh:
	"""Una canna già rollata, a cono, con la punta attorcigliata."""
	m = Mesh()
	cil_z(m, (0, 0, 0), 0.007, -0.045, 0.04, "bianco", 6, r1=0.004)
	cil_z(m, (0, 0, 0), 0.0042, 0.04, 0.052, "crema", 6)  # il cartoncino
	cil_z(m, (0, 0, 0), 0.0035, -0.058, -0.045, "bianco", 4, r1=0.007)  # la punta
	return m


def cime_canapa() -> Mesh:
	"""Un mazzetto di cime di canapa, seccate: verde scuro e qualche pistillo."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.004, -0.06, 0.02, "verde_scuri", 5)
	for k, (x, y, z, r) in enumerate([(0, 0.03, 0, 0.022), (0.014, 0.0, 0.006, 0.017), (-0.013, -0.015, -0.004, 0.016), (0.0, 0.055, 0.004, 0.014)]):
		sfera(m, (x, y, z), r, "edera" if k % 2 else "verde_scuri", 6, squash=1.3)
	sfera(m, (0.006, 0.04, 0.012), 0.004, "zucca", 4)
	return m


def bustina(color: str) -> Mesh:
	"""Una bustina di plastica chiusa con la polvere dentro."""
	m = Mesh()
	m.box((-0.022, -0.003, -0.03), (0.022, 0.003, 0.03), "vetro_lume")
	m.box((-0.018, -0.002, -0.026), (0.018, 0.005, 0.016), color)
	m.box((-0.022, -0.0032, 0.024), (0.022, 0.0032, 0.03), "rosso_scuri")  # la chiusura
	return m


def cocaina() -> Mesh:
	return bustina("bianco")


def metanfetamina() -> Mesh:
	m = bustina("azzurro")
	for x, z in [(-0.01, -0.012), (0.008, -0.004), (0.002, 0.008)]:
		m.box((x - 0.004, 0.004, z - 0.004), (x + 0.004, 0.009, z + 0.004), "azzurro")  # i cristalli
	return m


def pianta_canapa() -> Mesh:
	"""Una pianta di canapa nel vaso, alta un metro e mezzo: non si raccoglie, fa crescere le cime
	(world/nature/pianta_canapa.tscn)."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.16, 0.2, 0.0, 0.28, 8, "cotto")
	m.frustum((0, 0, 0), 0.19, 0.19, 0.26, 0.29, 8, "legno_scuro")  # la terra
	cil_y(m, (0, 0, 0), 0.018, 0.28, 1.5, "verde_scuri", 5)
	for k in range(7):
		y = 0.5 + k * 0.15
		reach = 0.38 - k * 0.04
		for j in range(5):
			a = math.radians(j * 72 + k * 31)
			tip = (math.cos(a) * reach, y + 0.08, math.sin(a) * reach)
			u = (math.cos(a), 0.25, math.sin(a))
			v = (-math.sin(a), 0.0, math.cos(a))
			c = (tip[0] * 0.55, y + 0.04, tip[2] * 0.55)
			m.obox(c, u, v, reach, 0.07, 0.008, "edera" if (j + k) % 2 else "verde_scuri")
	sfera(m, (0, 1.55, 0), 0.07, "verde_scuri", 6, squash=1.6)
	return m


# --- Attrezzi --------------------------------------------------------------------
def martello() -> Mesh:
	m = Mesh()
	m.frustum((0, 0, 0), 0.015, 0.012, -0.08, 0.22, 6, "legno_chiaro")
	m.frustum((0, 0, 0), 0.017, 0.015, -0.09, -0.08, 6, "legno")
	# testa: occhio, collo e bocca tonda da battere
	m.box((-0.018, 0.215, -0.025), (0.018, 0.265, 0.025), "acciaio_scuro")
	cil_z(m, (0, 0.24, 0), 0.017, -0.085, -0.025, "acciaio_scuro", 8)
	cil_z(m, (0, 0.24, 0), 0.02, -0.1, -0.085, "acciaio", 8)
	# granchio ricurvo per i chiodi, in due pezzi
	m.obox((0, 0.243, 0.042), (0, 0.1, 1), (1, 0, 0), 0.036, 0.016, 0.024, "acciaio_scuro")
	m.obox((0, 0.229, 0.072), (0, -0.6, 1), (1, 0, 0), 0.032, 0.013, 0.02, "acciaio_scuro")
	return m


def sega() -> Mesh:
	"""Saracco da falegname: lama che si stringe verso la punta con i denti sotto, manico chiuso."""
	m = Mesh()
	# manico corto e largo, un blocco quadrato; la lama entra nella parte alta
	# manico col buco per la mano in mezzo (passa da lato a lato), con gli spigoli di sotto smussati
	prof_x(m, [(0.0, -0.03), (0.045, -0.03), (0.06, -0.012), (0.06, -0.01), (-0.02, -0.01), (-0.02, -0.012)], -0.011, 0.011, "legno")  # sotto
	prof_x(m, [(-0.02, 0.04), (0.06, 0.04), (0.06, 0.06), (-0.02, 0.06)], -0.011, 0.011, "legno")  # sopra
	prof_x(m, [(-0.02, -0.01), (0.0, -0.01), (0.0, 0.04), (-0.02, 0.04)], -0.011, 0.011, "legno")  # davanti
	prof_x(m, [(0.04, -0.01), (0.06, -0.01), (0.06, 0.04), (0.04, 0.04)], -0.011, 0.011, "legno")  # dietro
	# lama: larga al manico, finisce a punta sul lato dei denti; il tallone è arretrato nella parte alta
	dz = 0.045
	# colori: lama scura, una fascia un po' più chiara lungo i denti, i denti chiari
	F, A = (0.05, -0.065 + dz), (0.05, -0.051 + dz)
	B, C = (0.05, 0.02 + dz), (0.5, -0.025 + dz)
	E, G = (0.5, -0.0411 + dz), (0.535, -0.0543 + dz)
	for pts, col in (([A, B, C, E], "acciaio_scuro"), ([E, C, G], "acciaio_scuro"), ([F, A, E, G], "acciaio")):
		m.extrude([(-0.003, y_, z_) for y_, z_ in pts], (0.006, 0, 0), col)
	y = 0.07
	while y < 0.51:
		k = (y - 0.05) * 0.022 + dz
		m.extrude([(-0.003, y, -0.065 + k), (-0.003, y + 0.028, -0.065 + k), (-0.003, y + 0.006, -0.08 + k)], (0.006, 0, 0), "bianco")
		y += 0.03
	return m


def pala() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.018, -0.33, 0.72, "legno_chiaro")
	# impugnatura a D in fondo al manico
	for sx in (-1, 1):
		m.obox((sx * 0.03, -0.37, 0), (1, sx * 0.65, 0), (-sx * 0.65, 1, 0), 0.016, 0.1, 0.02, "legno")
	m.box((-0.06, -0.43, -0.012), (0.06, -0.405, 0.012), "legno")
	# gorbia di ferro che stringe il manico
	m.frustum((0, 0, 0), 0.021, 0.03, 0.66, 0.78, 6, "acciaio_scuro")
	# lama appena incavata: centro più indietro, fianchi piegati in avanti
	m.extrude([(-0.045, 0.76, 0.0), (0.045, 0.76, 0.0), (0.05, 1.04, 0.0), (0.0, 1.08, 0.0), (-0.05, 1.04, 0.0)], (0, 0, 0.01), "acciaio_scuro")
	for sx in (-1, 1):
		m.extrude([(sx * 0.045, 0.76, 0.0), (sx * 0.12, 0.77, 0.02), (sx * 0.11, 1.0, 0.02), (sx * 0.05, 1.04, 0.0)], (0, 0, 0.01), "acciaio_scuro")
	# bordo in alto dove si spinge col piede
	m.box((-0.12, 0.765, -0.004), (0.12, 0.78, 0.035), "ferro")
	return m


def rastrello() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.016, -0.35, 0.95, "legno_chiaro")
	m.box((-0.22, 0.93, -0.02), (0.22, 0.97, 0.02), "legno")
	# due sostegni in diagonale tra il manico e la traversa
	for sx in (-1, 1):
		m.obox((sx * 0.06, 0.885, 0), (0, 0, 1), (sx * 1, 0.85, 0), 0.012, 0.14, 0.012, "legno")
	for i in range(11):
		x = -0.2 + i * 0.04
		m.frustum((x, 0, 0), 0.006, 0.004, 0.97, 1.05, 4, "legno_scuro")
	return m


def forcone() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.016, -0.35, 0.92, "legno_chiaro")
	m.frustum((0, 0, 0), 0.019, 0.024, 0.88, 0.96, 6, "acciaio_scuro")  # gorbia
	m.box((-0.1, 0.95, -0.012), (0.1, 0.975, 0.012), "acciaio_scuro")
	# quattro rebbi che salgono e si piegano appena in avanti (−Z)
	for x in (-0.09, -0.03, 0.03, 0.09):
		pts = [(0.975, 0.0, 0.007), (1.08, -0.004, 0.006), (1.18, -0.018, 0.004), (1.27, -0.04, 0.0015)]
		for (y0, z0, r0), (y1, z1, r1) in zip(pts, pts[1:]):
			seg = Mesh()
			seg.frustum((0, 0, 0), r0, r1, 0.0, y1 - y0, 4, "acciaio_scuro")
			k = (z1 - z0) / (y1 - y0)
			m.add_mesh(seg.transformed(lambda p, k=k: (p[0], p[1], p[2] + p[1] * k)), (x, y0, z0))
	return m


def cacciavite() -> Mesh:
	m = Mesh()
	m.frustum((0, 0, 0), 0.014, 0.017, -0.06, -0.05, 6, "manico_rosso")
	m.frustum((0, 0, 0), 0.017, 0.017, -0.05, 0.04, 6, "manico_rosso")
	m.frustum((0, 0, 0), 0.017, 0.008, 0.04, 0.065, 6, "manico_rosso")
	cil_y(m, (0, 0, 0), 0.007, 0.065, 0.075, "acciaio_scuro", 6)
	cil_y(m, (0, 0, 0), 0.0035, 0.075, 0.19, "acciaio", 6)
	m.extrude([(-0.0035, 0.19, -0.0015), (0.0035, 0.19, -0.0015), (0.005, 0.2, -0.0015), (-0.005, 0.2, -0.0015)], (0, 0, 0.003), "acciaio")
	return m


def chiave_inglese() -> Mesh:
	"""Chiave regolabile: manico piatto con il foro, testa con la ganascia fissa e quella mobile."""
	m = Mesh()
	m.extrude([(-0.012, -0.1, -0.005), (0.012, -0.1, -0.005), (0.015, 0.08, -0.005), (-0.015, 0.08, -0.005)], (0, 0, 0.01), "acciaio")
	cil_z(m, (0, -0.1, 0), 0.012, -0.005, 0.005, "acciaio", 8)
	cil_z(m, (0, -0.1, 0), 0.005, -0.0055, 0.0055, "nero", 6)  # il foro
	# testa: corpo, ganascia fissa in alto, ganascia mobile sotto, vite senza fine
	m.extrude([(-0.02, 0.08, -0.006), (0.02, 0.08, -0.006), (0.028, 0.12, -0.006), (-0.022, 0.13, -0.006)], (0, 0, 0.012), "acciaio")
	m.extrude([(-0.022, 0.13, -0.006), (0.004, 0.126, -0.006), (0.004, 0.17, -0.006), (-0.016, 0.172, -0.006)], (0, 0, 0.012), "acciaio")
	m.box((0.018, 0.13, -0.005), (0.034, 0.165, 0.005), "acciaio_scuro")
	m.box((0.008, 0.115, -0.005), (0.034, 0.13, 0.005), "acciaio_scuro")
	cil_y(m, (0.022, 0, 0), 0.006, 0.09, 0.112, "ottone", 6)
	return m


def secchio() -> Mesh:
	m = Mesh()
	# origine sul manico: il secchio pende sotto la mano
	m.frustum((0, 0, 0), 0.11, 0.14, -0.34, -0.06, 10, by_normal("ferro", "acciaio_scuro"))
	m.frustum((0, 0, 0), 0.125, 0.125, -0.075, -0.06, 10, "acciaio")
	for sx in (-1, 1):
		m.obox((sx * 0.07, -0.02, 0), (sx * 0.14, 0.1, 0), (0, 0, 1), 0.006, 0.16, 0.006, "ferro")
	m.box((-0.06, -0.006, -0.006), (0.06, 0.006, 0.006), "legno")
	return m


# --- Armi bianche ---------------------------------------------------------------------
def coltello() -> Mesh:
	m = Mesh()
	m.box((-0.012, -0.065, -0.009), (0.012, 0.048, 0.009), "legno_scuro")
	m.box((-0.013, -0.07, -0.01), (0.013, -0.062, 0.01), "ottone")  # tallone
	m.box((-0.017, 0.048, -0.011), (0.017, 0.058, 0.011), "ottone")
	# lama a punta calante, con il dorso più scuro
	m.extrude([(-0.008, 0.058, -0.002), (0.014, 0.058, -0.002), (0.012, 0.15, -0.002), (0.0, 0.2, -0.002), (-0.008, 0.169, -0.002)], (0, 0, 0.004), "acciaio")
	m.extrude([(-0.012, 0.058, -0.002), (-0.008, 0.058, -0.002), (-0.008, 0.169, -0.002), (-0.012, 0.17, -0.002)], (0, 0, 0.004), "acciaio_scuro")
	return m


def accetta() -> Mesh:
	m = Mesh()
	# manico appena curvo, più grosso in fondo
	m.frustum((0, 0, 0), 0.019, 0.016, -0.13, 0.08, 6, "legno_chiaro")
	m.frustum((0, 0, 0), 0.016, 0.015, 0.08, 0.31, 6, "legno_chiaro")
	m.frustum((0, 0, 0), 0.021, 0.019, -0.14, -0.13, 6, "legno")
	# occhio e tallone
	m.box((-0.028, 0.24, -0.017), (0.028, 0.305, 0.017), "acciaio_scuro")
	m.box((-0.04, 0.25, -0.014), (-0.028, 0.295, 0.014), "acciaio_scuro")
	# lama con la barba che scende: due pezzi convessi, il filo più chiaro
	m.extrude([(0.028, 0.245, -0.009), (0.075, 0.225, -0.009), (0.09, 0.315, -0.009), (0.028, 0.302, -0.009)], (0, 0, 0.018), "acciaio_scuro")
	m.extrude([(0.075, 0.225, -0.006), (0.115, 0.19, -0.006), (0.125, 0.33, -0.006), (0.09, 0.315, -0.006)], (0, 0, 0.012), "acciaio_scuro")
	m.extrude([(0.115, 0.19, -0.003), (0.128, 0.19, -0.003), (0.137, 0.335, -0.003), (0.125, 0.33, -0.003)], (0, 0, 0.006), "acciaio")
	return m


def roncola() -> Mesh:
	"""Il pennato di montagna: lama larga con il becco ricurvo."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.017, -0.07, 0.07, "legno")
	m.frustum((0, 0, 0), 0.019, 0.019, 0.07, 0.085, 6, "ottone")
	m.extrude([(-0.02, 0.085, -0.002), (0.025, 0.085, -0.002), (0.03, 0.25, -0.002), (-0.02, 0.24, -0.002)], (0, 0, 0.004), "acciaio")
	m.extrude([(-0.02, 0.24, -0.002), (0.03, 0.25, -0.002), (0.0, 0.33, -0.002), (-0.03, 0.29, -0.002)], (0, 0, 0.004), "acciaio")
	m.extrude([(-0.03, 0.29, -0.002), (0.0, 0.33, -0.002), (-0.05, 0.31, -0.002)], (0, 0, 0.004), "acciaio")
	return m


def randello() -> Mesh:
	m = Mesh()
	m.frustum((0, 0, 0), 0.022, 0.04, -0.1, 0.5, 6, "legno")
	m.frustum((0, 0, 0), 0.04, 0.03, 0.5, 0.56, 6, "legno")
	for y, a in ((0.2, 0.4), (0.35, 2.3), (0.45, 4.0)):
		m.obox((math.cos(a) * 0.035, y, math.sin(a) * 0.035), (math.cos(a), 0.6, math.sin(a)), (-math.sin(a), 0, math.cos(a)), 0.04, 0.02, 0.02, "legno_scuro")
	return m


def piccone() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.018, -0.2, 0.55, "legno_chiaro")
	m.box((-0.03, 0.5, -0.03), (0.03, 0.58, 0.03), "ferro")
	m.extrude([(0.03, 0.51, -0.015), (0.3, 0.47, -0.015), (0.03, 0.57, -0.015)], (0, 0, 0.03), "ferro")
	m.extrude([(-0.03, 0.51, -0.015), (-0.03, 0.57, -0.015), (-0.3, 0.47, -0.015)], (0, 0, 0.03), "ferro")
	return m


def falcetto() -> Mesh:
	"""Falcetto: manico corto, codolo dritto e una lama a mezzaluna che finisce a punta."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.016, -0.07, 0.07, "legno")
	cil_y(m, (0, 0, 0), 0.0185, -0.075, -0.07, "legno_scuro")
	cx, cy, R = 0.095, 0.17, 0.11
	# codolo: dal manico al punto dove comincia la lama, con la stessa bandiera a due colori
	k = 0.68  # dove finisce il dorso scuro e comincia il filo chiaro
	tx = (cx - R, cx - R + 0.026 * k, cx - R + 0.026)
	bx = (-0.009, -0.009 + 0.018 * k, 0.009)
	m.extrude([(tx[0], cy, -0.0025), (tx[1], cy, -0.0025), (bx[1], 0.07, -0.0025), (bx[0], 0.07, -0.0025)], (0, 0, 0.005), "acciaio_scuro")
	m.extrude([(tx[1], cy, -0.0025), (tx[2], cy, -0.0025), (bx[2], 0.07, -0.0025), (bx[1], 0.07, -0.0025)], (0, 0, 0.005), "acciaio")
	n = 12
	for i in range(n):
		pts = []
		for t in (i / n, (i + 1) / n):
			a = math.radians(180 - 175 * t)
			w = 0.026 * (1 - t) ** 0.7
			pts.append(tuple((cx + math.cos(a) * (R - w * f), cy + math.sin(a) * (R - w * f)) for f in (0.0, 0.68, 1.0)))
		(o0, c0, i0), (o1, c1, i1) = pts
		# bandiera a due colori: dorso (fuori) più scuro, filo (dentro) più chiaro
		m.extrude([(o0[0], o0[1], -0.0025), (o1[0], o1[1], -0.0025), (c1[0], c1[1], -0.0025), (c0[0], c0[1], -0.0025)], (0, 0, 0.005), "acciaio_scuro")
		m.extrude([(c0[0], c0[1], -0.0025), (c1[0], c1[1], -0.0025), (i1[0], i1[1], -0.0025), (i0[0], i0[1], -0.0025)], (0, 0, 0.005), "acciaio")
	# girato di 90° attorno al manico: la curva della lama guarda in avanti (-Z), come lo si impugna
	return m.transformed(lambda p: (p[2], p[1], -p[0]))


def machete() -> Mesh:
	"""Lama larga e lunga, dritta, con la punta che si allarga; manico nero a guance."""
	m = Mesh()
	m.box((-0.016, -0.12, -0.012), (0.016, 0.0, 0.012), "nero")
	m.box((-0.02, 0.0, -0.008), (0.02, 0.012, 0.008), "acciaio_scuro")
	m.extrude([(-0.02, 0.012, -0.0025), (0.016, 0.012, -0.0025), (0.028, 0.42, -0.0025), (-0.006, 0.47, -0.0025), (-0.022, 0.4, -0.0025)], (0, 0, 0.005), "acciaio")
	# filo più chiaro, nello stesso spessore della lama
	m.extrude([(0.016, 0.012, -0.0025), (0.022, 0.012, -0.0025), (0.034, 0.42, -0.0025), (0.028, 0.42, -0.0025)], (0, 0, 0.005), "bianco")
	return m


def katana() -> Mesh:
	"""Lama lunga e appena curva con la tempra chiara sul filo, tsuba tonda, impugnatura fasciata."""
	m = Mesh()
	# impugnatura: segmenti pieni sovrapposti, neri e bianchi alternati, tutti dello stesso diametro
	for i in range(10):
		cil_y(m, (0, 0, 0), 0.016, -0.26 + i * 0.026, -0.26 + (i + 1) * 0.026, "bianco" if i % 2 else "nero", 6)
	m.frustum((0, 0, 0), 0.017, 0.017, -0.275, -0.26, 6, "ottone")
	m.frustum((0, 0, 0), 0.046, 0.046, 0.0, 0.008, 8, "nero")
	m.frustum((0, 0, 0), 0.04, 0.04, -0.0005, 0.0085, 8, "ottone")
	m.box((-0.014, 0.008, -0.006), (0.014, 0.03, 0.006), "ottone")
	# lama curva: segmenti contigui lungo un arco, dorso scuro e filo chiaro nello stesso spessore
	n, y0 = 14, 0.03
	step = 0.052
	def cx(k: int) -> float:
		return -0.1 * (k * step) ** 2  # la lama si curva verso il dorso: il filo sta dentro la curva
	for k in range(n):
		ya, yb = y0 + k * step, y0 + (k + 1) * step
		ca, cb = cx(k), cx(k + 1)
		if k < n - 1:
			for x0, x1, col in ((-0.013, -0.002, "acciaio_scuro"), (-0.002, 0.006, "acciaio"), (0.006, 0.012, "bianco")):  # dorso, fascia, filo
				m.extrude([(ca + x0, ya, -0.003), (ca + x1, ya, -0.003), (cb + x1, yb, -0.003), (cb + x0, yb, -0.003)], (0, 0, 0.006), col)
		else:
			t = (cb - 0.004, yb + 0.03)  # la punta: le tre fasce arrivano fino a lì
			s0, s1, s2, s3 = ca - 0.013, ca - 0.002, ca + 0.006, ca + 0.012
			for poly, col in (([(s0, ya), (s1, ya), t, (cb - 0.013, yb)], "acciaio_scuro"), ([(s1, ya), (s2, ya), t], "acciaio"), ([(s2, ya), (s3, ya), t], "bianco")):
				m.extrude([(x_, y_, -0.003) for x_, y_ in poly], (0, 0, 0.006), col)
	return m


def spada() -> Mesh:
	"""Spada a una mano: lama dritta a due fili, elsa a croce, pomo."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.015, -0.14, 0.0, "legno_scuro", 6)
	m.lathe([(0.0, -0.18), (0.022, -0.17), (0.024, -0.155), (0.012, -0.14)], 6, "ottone")
	m.box((-0.1, 0.0, -0.013), (0.1, 0.022, 0.013), "acciaio_scuro")
	m.box((-0.11, -0.006, -0.01), (-0.1, 0.028, 0.01), "acciaio_scuro")
	m.box((0.1, -0.006, -0.01), (0.11, 0.028, 0.01), "acciaio_scuro")
	m.extrude([(-0.024, 0.022, -0.003), (0.024, 0.022, -0.003), (0.016, 0.7, -0.003), (0.0, 0.78, -0.003), (-0.016, 0.7, -0.003)], (0, 0, 0.006), "acciaio")
	return m


# --- Armi da fuoco ----------------------------------------------------------------------
def prof_x(m: Mesh, pts, x0: float, x1: float, color) -> None:
	"""Profilo laterale (coppie (z, y), convesso) steso in larghezza da x0 a x1."""
	m.extrude([(x0, y, z) for z, y in pts], (x1 - x0, 0, 0), color)


# Regola dell'utente (dicembre 2026): niente lastre, strisce o righe appoggiate sopra i pezzi.
# Ogni parte di un'arma è UN solido chiuso, con uno spessore vero: si disegna la sagoma
# intera (anche concava) e la si stende in larghezza, con gli spigoli smussati.
def _triangoli(pts: list) -> list:
	"""Divide in triangoli un poligono 2D anche concavo (senso antiorario): indici dei vertici."""
	def area(a, b, c) -> float:
		return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
	idx, out = list(range(len(pts))), []
	while len(idx) > 3:
		for k in range(len(idx)):
			i, j, l = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
			a, b, c = pts[i], pts[j], pts[l]
			if area(a, b, c) <= 1e-12:
				continue
			altri = [pts[o] for o in idx if pts[o] not in (a, b, c)]
			if any(area(a, b, p) >= 0 and area(b, c, p) >= 0 and area(c, a, p) >= 0 for p in altri):
				continue
			out.append((i, j, l))
			idx.pop(k)
			break
		else:
			raise ValueError("sagoma che si incrocia da sola")
	return out + [tuple(idx)]


def _solido(m: Mesh, facce: list, color) -> None:
	"""Aggiunge un solido chiuso girando le facce verso l'esterno (volume positivo)."""
	vol = sum(dot(p[0], cross(p[i], p[i + 1])) for p, _c in facce for i in range(1, len(p) - 1))
	for p, c in facce:
		m.face(p if vol > 0 else list(reversed(p)), c or color)


def sagoma(m: Mesh, pts, w0: float, w1: float, color, smusso: float = 0.0, asse: str = "x") -> None:
	"""Un solido solo da una sagoma, anche concava. asse "x": pts sono coppie (z, y) viste di
	fianco e il pezzo va da x = w0 a w1; asse "z": coppie (x, y) viste da dietro, da z = w0 a w1.
	`smusso` toglie gli spigoli lungo tutto il contorno. Un buco si fa percorrendo il
	contorno esterno, poi lo stesso lato di ponte avanti e indietro attorno al buco."""
	pts = [tuple(p) for p in pts]
	n = len(pts)
	if sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n)) < 0:
		pts.reverse()
	dentro = []  # la sagoma rientrata dello smusso
	for i in range(n):
		(ax, ay), (bx, by), (cx, cy) = pts[i - 1], pts[i], pts[(i + 1) % n]
		l1, l2 = math.hypot(bx - ax, by - ay), math.hypot(cx - bx, cy - by)
		n1, n2 = (-(by - ay) / l1, (bx - ax) / l1), (-(cy - by) / l2, (cx - bx) / l2)
		k = smusso / max(1 + n1[0] * n2[0] + n1[1] * n2[1], 0.35)
		dentro.append((bx + (n1[0] + n2[0]) * k, by + (n1[1] + n2[1]) * k))
	def p3(p, w):
		return (w, p[1], p[0]) if asse == "x" else (p[0], p[1], w)
	facce = []
	for tri in _triangoli(dentro):
		facce.append(([p3(dentro[i], w1) for i in tri], None))
		facce.append(([p3(dentro[i], w0) for i in reversed(tri)], None))
	lati = {(pts[i], pts[(i + 1) % n]) for i in range(n)}
	for i in range(n):
		j = (i + 1) % n
		if (pts[j], pts[i]) in lati:
			continue  # il ponte verso un buco: non è un bordo
		fasce = [(pts[i], pts[j], w0 + smusso, pts[i], pts[j], w1 - smusso)]
		if smusso > 0:
			fasce += [(dentro[i], dentro[j], w0, pts[i], pts[j], w0 + smusso), (pts[i], pts[j], w1 - smusso, dentro[i], dentro[j], w1)]
		for a, b, wa, c, d, wb in fasce:
			q = [p3(a, wa), p3(b, wa), p3(d, wb), p3(c, wb)]
			nq = newell(q)
			if max(abs(dot(nq, sub(p, q[0]))) for p in q) < 1e-7:
				facce.append((q, None))
			else:
				facce += [(q[:3], None), ([q[0], q[2], q[3]], None)]
	_solido(m, facce, color)


def _con_foro(esterno: list, foro: list) -> list:
	"""Contorno per sagoma() di un pezzo bucato: esterno antiorario, foro orario, uniti da un
	ponte tra i loro primi punti."""
	return esterno + [esterno[0]] + foro + [foro[0]]


def nastro(m: Mesh, path, spessore: float, w: float, color, smusso: float = 0.0, x: float = 0.0) -> None:
	"""Una barretta piegata lungo un percorso (z, y): ponticelli e grilletti in un pezzo solo."""
	sopra, sotto = [], []
	for i, (z, y) in enumerate(path):
		(z0, y0), (z1, y1) = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
		n = math.hypot(z1 - z0, y1 - y0)
		nz, ny = -(y1 - y0) / n * spessore / 2, (z1 - z0) / n * spessore / 2
		sopra.append((z + nz, y + ny))
		sotto.append((z - nz, y - ny))
	sagoma(m, sopra + sotto[::-1], x - w, x + w, color, smusso)


def tornito(m: Mesh, c, profilo, color, sides: int = 10) -> None:
	"""Un solido tornito attorno all'asse Z (canne, tubi, cannocchiale): profilo = (z, raggio[,
	colore della fascia che arriva lì]) percorso dal fondo alla bocca; rientrando con il
	raggio e tornando indietro con z si scava un foro vero. Le facce restano piatte."""
	def anello(z, r):
		return [(c[0] + math.cos(math.tau * (i + 0.5) / sides) * r, c[1] + math.sin(math.tau * (i + 0.5) / sides) * r, z) for i in range(sides)]
	facce = []
	fasce = [(*p, None)[:3] for p in profilo]
	prima = anello(*fasce[0][:2])
	facce.append((prima, fasce[0][2]))
	for z, r, col in fasce[1:]:
		dopo = anello(z, r)
		facce += [([dopo[i], dopo[(i + 1) % sides], prima[(i + 1) % sides], prima[i]], col) for i in range(sides)]
		prima = dopo
	facce.append((prima[::-1], fasce[-1][2]))
	_solido(m, facce, color)


def pistola() -> Mesh:
	"""Semiautomatica: fusto e impugnatura in un pezzo solo, carrello smussato, guancette in noce."""
	m = Mesh()
	# fusto: guida sotto il carrello, codolo sopra la mano, impugnatura inclinata indietro
	sagoma(m, [(-0.162, 0.002), (0.032, 0.002), (0.045, 0.005), (0.046, -0.002), (0.03, -0.018), (0.029, -0.04), (0.051, -0.104),
		(0.008, -0.114), (-0.016, -0.034), (-0.018, -0.017), (-0.15, -0.017), (-0.162, -0.009)], -0.0128, 0.0128, "brunito", 0.003)
	sagoma(m, [(-0.0065, -0.028), (0.021, -0.024), (0.022, -0.042), (0.0405, -0.096), (0.014, -0.102)], -0.0162, 0.0162, "noce", 0.002)
	sagoma(m, [(0.004, -0.107), (0.052, -0.0965), (0.055, -0.108), (0.004, -0.1205)], -0.0145, 0.0145, "nero", 0.002)  # fondello
	# carrello, con la finestra d'espulsione che sporge sulla destra
	sagoma(m, [(-0.174, 0.001), (0.036, 0.001), (0.036, 0.034), (0.031, 0.04), (-0.166, 0.04), (-0.174, 0.031)], -0.0142, 0.0142, "acciaio_scuro", 0.0035)
	m.box((0.002, 0.021, -0.088), (0.0152, 0.0412, -0.05), "acciaio")
	tornito(m, (0, 0.019, 0), [(-0.16, 0.0085), (-0.182, 0.0085), (-0.182, 0.0055), (-0.17, 0.0055, "nero")], "acciaio", 8)
	nastro(m, [(0.03, 0.012), (0.04, 0.022), (0.043, 0.034)], 0.008, 0.004, "brunito", 0.001)  # cane
	# mirino davanti e tacca di mira dietro, ognuno un solido solo: la linea di mira passa
	# a y = 0.05 e non va toccata (TACCHE)
	sagoma(m, [(-0.166, 0.038), (-0.149, 0.038), (-0.152, 0.05), (-0.159, 0.05)], -0.0016, 0.0016, "brunito")
	m.box((-0.001, 0.0455, -0.156), (0.001, 0.0485, -0.1497), "bianco")
	sagoma(m, [(-0.008, 0.038), (0.008, 0.038), (0.008, 0.0505), (0.0025, 0.0505), (0.0025, 0.044), (-0.0025, 0.044), (-0.0025, 0.0505), (-0.008, 0.0505)],
		0.012, 0.023, "brunito", asse="z")
	for x in (-0.0052, 0.0052):
		m.box((x - 0.001, 0.0462, 0.019), (x + 0.001, 0.0482, 0.0238), "bianco")
	nastro(m, [(-0.078, -0.012), (-0.081, -0.03), (-0.072, -0.043), (-0.035, -0.044), (-0.012, -0.036)], 0.006, 0.0045, "brunito", 0.0012)
	nastro(m, [(-0.043, -0.012), (-0.047, -0.022), (-0.053, -0.034)], 0.006, 0.0032, "acciaio", 0.0008)
	return m


def fucile() -> Mesh:
	"""Doppietta da caccia: due canne forate, bindella col pallino, bascula, astina e calcio in noce."""
	m = Mesh()
	for x in (-0.0112, 0.0112):
		tornito(m, (x, 0.02, 0), [(-0.08, 0.0122), (-0.3, 0.0122), (-0.72, 0.0108), (-0.72, 0.0078), (-0.68, 0.0078, "nero")], "brunito", 10)
	# bindella: un listello pieno tra le canne, fino al pallino
	sagoma(m, [(-0.716, 0.018), (-0.716, 0.0335), (-0.05, 0.0345), (-0.05, 0.018)], -0.005, 0.005, "brunito", 0.001)
	sfera(m, (0, 0.0375, -0.708), 0.0045, "ottone", 8)  # il mirino a pallino: la cima resta a y = 0.042
	# bascula smussata, chiave d'apertura bassa (non copre la mira) e cani esterni ai lati
	sagoma(m, [(-0.125, 0.034), (-0.006, 0.034), (0.014, 0.025), (0.014, -0.022), (-0.1, -0.022), (-0.125, -0.012)], -0.0235, 0.0235, "acciaio", 0.0045)
	sagoma(m, [(-0.026, 0.026), (-0.022, 0.0358), (0.004, 0.0358), (0.02, 0.0285), (0.02, 0.016), (-0.01, 0.016)], -0.0045, 0.0045, "brunito", 0.0012)
	for x in (-0.0205, 0.0205):
		sagoma(m, [(-0.03, 0.006), (-0.006, 0.006), (0.0, 0.026), (0.012, 0.0335), (0.005, 0.0385), (-0.01, 0.035), (-0.02, 0.02)], x - 0.005, x + 0.005, "brunito", 0.0012)
	# astina sotto le canne
	sagoma(m, [(-0.4, 0.014), (-0.392, -0.002), (-0.36, -0.015), (-0.27, -0.0215), (-0.14, -0.0215), (-0.12, -0.014), (-0.12, 0.014)], -0.0215, 0.0215, "noce", 0.006)
	# calcio in un pezzo solo: collo con l'impugnatura e pala. Il dorso scende verso la spalla:
	# mirando l'occhio sta sopra, e il calcio non copre la vista
	sagoma(m, [(0.002, 0.024), (0.05, 0.014), (0.12, 0.004), (0.332, -0.014), (0.336, -0.134), (0.3, -0.132), (0.15, -0.074), (0.095, -0.055),
		(0.068, -0.076), (0.04, -0.076), (0.022, -0.04), (0.002, -0.021)], -0.0195, 0.0195, "noce", 0.006)
	sagoma(m, [(0.33, -0.012), (0.35, -0.013), (0.354, -0.137), (0.334, -0.137)], -0.0205, 0.0205, "nero", 0.004)  # calciolo
	# ponticello e i due grilletti
	nastro(m, [(-0.096, -0.018), (-0.098, -0.044), (-0.084, -0.056), (-0.03, -0.056), (-0.004, -0.044), (0.02, -0.032)], 0.006, 0.0048, "brunito", 0.0012)
	for z in (-0.064, -0.038):
		nastro(m, [(z, -0.018), (z - 0.003, -0.032), (z - 0.009, -0.045)], 0.0055, 0.003, "acciaio", 0.0008)
	return m


def fucile_cecchino() -> Mesh:
	"""Fucile a otturatore: calciatura verde in un pezzo solo, cannocchiale con le lenti, bipiede chiuso."""
	m = Mesh()
	# canna con il freno di bocca: le feritoie sono gole vere nel tornito
	tornito(m, (0, 0.03, 0), [(-0.2, 0.0135), (-0.42, 0.0125), (-0.94, 0.0098), (-0.94, 0.0165, "nero"), (-0.954, 0.0165, "nero"), (-0.954, 0.011, "nero"),
		(-0.96, 0.011, "nero"), (-0.96, 0.0165, "nero"), (-0.972, 0.0165, "nero"), (-0.972, 0.011, "nero"), (-0.978, 0.011, "nero"), (-0.978, 0.0165, "nero"),
		(-0.99, 0.0165, "nero"), (-0.99, 0.0065, "nero"), (-0.95, 0.0065, "nero")], "brunito", 10)
	# castello e otturatore con la leva piegata
	sagoma(m, [(-0.021, 0.0), (0.021, 0.0), (0.021, 0.042), (0.013, 0.056), (-0.013, 0.056), (-0.021, 0.042)], -0.25, 0.045, "brunito", 0.002, "z")
	tornito(m, (0, 0.038, 0), [(0.075, 0.009), (0.02, 0.0125)], "acciaio", 8)
	sagoma(m, [(0.012, 0.034), (0.034, 0.028), (0.052, 0.016), (0.056, 0.024), (0.038, 0.038), (0.012, 0.045)], -0.03, -0.018, "acciaio", 0.002, "z")
	sfera(m, (0.057, 0.018, -0.024), 0.0115, "acciaio_scuro", 8)
	# cannocchiale: un tornito solo, con le due lenti in fondo a una svasatura vera
	tornito(m, (0, 0.1, 0), [(0.038, 0.019, "azzurro"), (0.05, 0.02), (0.05, 0.0245), (0.012, 0.0245), (-0.004, 0.0165), (-0.195, 0.0165), (-0.225, 0.027),
		(-0.285, 0.027), (-0.285, 0.0225), (-0.27, 0.021), (-0.2701, 0.0205, "azzurro")], "nero", 12)
	tornito(m, (0, 0.1, 0), [(-0.082, 0.02), (-0.118, 0.02)], "acciaio_scuro", 12)  # sella delle torrette
	cil_y(m, (0, 0, -0.1), 0.0105, 0.115, 0.134, "acciaio_scuro", 8)
	sagoma(m, [(-0.1 + math.cos(a * math.tau / 8) * 0.0105, 0.1 + math.sin(a * math.tau / 8) * 0.0105) for a in range(8)], 0.015, 0.034, "acciaio_scuro")
	for z in (-0.17, -0.032):  # attacchi: piede e anello insieme
		sagoma(m, [(-0.013, 0.052), (0.013, 0.052), (0.011, 0.075), (0.0205, 0.088), (0.0205, 0.112), (0.01, 0.1225), (-0.01, 0.1225), (-0.0205, 0.112), (-0.0205, 0.088), (-0.011, 0.075)],
			z - 0.009, z + 0.009, "acciaio_scuro", 0.0015, "z")
	# calciatura: astina, impugnatura, poggiaguancia e pala tutti in una sagoma
	sagoma(m, [(-0.64, 0.014), (-0.64, -0.008), (-0.6, -0.022), (-0.27, -0.032), (-0.08, -0.026), (-0.028, -0.024), (-0.012, -0.05), (0.002, -0.106), (0.038, -0.11),
		(0.05, -0.07), (0.075, -0.05), (0.18, -0.075), (0.3, -0.13), (0.382, -0.138), (0.382, 0.044), (0.35, 0.066), (0.17, 0.066), (0.14, 0.04), (0.062, 0.03), (0.045, 0.012)],
		-0.0235, 0.0235, "verde_scuri", 0.006)
	sagoma(m, [(0.376, 0.046), (0.4, 0.046), (0.402, -0.142), (0.376, -0.14)], -0.0245, 0.0245, "nero", 0.004)
	# caricatore, ponticello e grilletto
	sagoma(m, [(-0.205, -0.01), (-0.125, -0.01), (-0.121, -0.066), (-0.201, -0.072)], -0.0145, 0.0145, "brunito", 0.003)
	nastro(m, [(-0.118, -0.02), (-0.112, -0.052), (-0.095, -0.06), (-0.045, -0.06), (-0.014, -0.046)], 0.006, 0.0048, "brunito", 0.0012)
	nastro(m, [(-0.055, -0.022), (-0.059, -0.036), (-0.066, -0.05)], 0.006, 0.003, "acciaio", 0.0008)
	# bipiede chiuso sotto l'astina: attacco e due gambe con il piedino
	m.box((-0.018, -0.036, -0.6), (0.018, -0.012, -0.572), "brunito")
	for x in (-0.0125, 0.0125):
		sagoma(m, [(-0.594, -0.032), (-0.574, -0.032), (-0.4, -0.036), (-0.385, -0.032), (-0.378, -0.044), (-0.4, -0.05), (-0.594, -0.046)], x - 0.005, x + 0.005, "nero", 0.0015)
	return m


def ak47() -> Mesh:
	"""Fucile d'assalto: legno chiaro, castello stampato, caricatore a banana, tacca di mira e mirino veri."""
	m = Mesh()
	# canna e freno di bocca in un tornito solo, con il foro
	tornito(m, (0, 0.03, 0), [(-0.2, 0.0085), (-0.618, 0.0085), (-0.618, 0.0115, "nero"), (-0.665, 0.0115, "nero"), (-0.665, 0.006, "nero"), (-0.63, 0.006, "nero")], "brunito", 8)
	# mirino: base, orecchie e lama al centro tutte in un pezzo (cima della lama a y = 0.066, TACCHE)
	sagoma(m, [(-0.009, 0.02), (0.009, 0.02), (0.0095, 0.07), (0.006, 0.07), (0.0055, 0.047), (0.0015, 0.047), (0.0015, 0.066), (-0.0015, 0.066),
		(-0.0015, 0.047), (-0.0055, 0.047), (-0.006, 0.07), (-0.0095, 0.07)], -0.614, -0.598, "brunito", asse="z")
	tornito(m, (0, 0.0155, 0), [(-0.38, 0.0035), (-0.6, 0.0035)], "acciaio", 6)  # bacchetta, infilata sotto il mirino
	# presa del gas e tubo, sotto la linea di mira
	sagoma(m, [(-0.5, 0.012), (-0.452, 0.012), (-0.452, 0.06), (-0.468, 0.06), (-0.5, 0.044)], -0.0095, 0.0095, "brunito", 0.002)
	tornito(m, (0, 0.05, 0), [(-0.2, 0.008), (-0.46, 0.008)], "brunito", 8)
	# paramano: sotto con la pancia per la mano, sopra a coprire il tubo
	sagoma(m, [(-0.42, 0.044), (-0.42, 0.006), (-0.395, -0.004), (-0.33, -0.009), (-0.25, -0.004), (-0.212, 0.002), (-0.212, 0.044)], -0.0225, 0.0225, "legno_chiaro", 0.006)
	sagoma(m, [(-0.017, 0.042), (0.017, 0.042), (0.017, 0.051), (0.009, 0.0605), (-0.009, 0.0605), (-0.017, 0.051)], -0.405, -0.225, "legno_chiaro", 0.0015, "z")
	sagoma(m, [(-0.434, 0.046), (-0.434, 0.004), (-0.418, 0.002), (-0.418, 0.046)], -0.0205, 0.0205, "brunito", 0.003)
	# castello, coperchio bombato, leva d'armamento e selettore a destra
	sagoma(m, [(-0.222, 0.05), (0.046, 0.05), (0.054, 0.04), (0.054, -0.004), (-0.05, -0.004), (-0.222, 0.0)], -0.0215, 0.0215, "brunito", 0.003)
	sagoma(m, [(-0.0195, 0.044), (0.0195, 0.044), (0.0195, 0.051), (0.012, 0.0585), (-0.012, 0.0585), (-0.0195, 0.051)], -0.166, 0.042, "acciaio_scuro", 0.002, "z")
	sagoma(m, [(-0.13, 0.033), (-0.116, 0.033), (-0.112, 0.038), (-0.116, 0.043), (-0.13, 0.043), (-0.134, 0.038)], 0.015, 0.042, "acciaio", 0.0015)
	sagoma(m, [(-0.115, 0.018), (-0.03, 0.026), (-0.02, 0.022), (-0.024, 0.012), (-0.11, 0.01)], 0.018, 0.0262, "acciaio_scuro", 0.0015)
	# tacca di mira: alzo sul castello e dente con la U, sotto la linea di mira
	sagoma(m, [(-0.226, 0.046), (-0.168, 0.046), (-0.172, 0.056), (-0.184, 0.0615), (-0.2, 0.0615), (-0.226, 0.057)], -0.012, 0.012, "brunito", 0.0015)
	sagoma(m, [(-0.011, 0.056), (0.011, 0.056), (0.011, 0.0685), (0.0025, 0.0685), (0.0025, 0.0635), (-0.0025, 0.0635), (-0.0025, 0.0685), (-0.011, 0.0685)],
		-0.194, -0.185, "brunito", asse="z")
	# caricatore a banana: un solo corpo che si curva in avanti
	nastro(m, [(-0.09, 0.008), (-0.091, -0.02), (-0.096, -0.05), (-0.106, -0.08), (-0.121, -0.108), (-0.14, -0.132)], 0.038, 0.0135, "brunito", 0.003)
	# impugnatura inclinata indietro, ponticello, grilletto
	sagoma(m, [(0.0, 0.002), (0.034, 0.002), (0.038, -0.03), (0.068, -0.096), (0.062, -0.106), (0.036, -0.106), (0.014, -0.05)], -0.0145, 0.0145, "legno", 0.004)
	nastro(m, [(-0.072, 0.0), (-0.07, -0.036), (-0.058, -0.045), (-0.016, -0.045), (0.012, -0.034)], 0.006, 0.0048, "brunito", 0.0012)
	nastro(m, [(-0.026, 0.0), (-0.029, -0.016), (-0.036, -0.032)], 0.006, 0.003, "acciaio", 0.0008)
	# calcio e calciolo
	sagoma(m, [(0.048, 0.036), (0.1, 0.026), (0.322, 0.004), (0.324, -0.104), (0.296, -0.104), (0.15, -0.048), (0.048, -0.002)], -0.0185, 0.0185, "legno_chiaro", 0.0055)
	sagoma(m, [(0.318, 0.006), (0.332, 0.005), (0.334, -0.107), (0.32, -0.107)], -0.0195, 0.0195, "brunito", 0.003)
	return m


def lanciamissili() -> Mesh:
	"""Tubo lanciarazzi a spalla, con il razzo che spunta davanti e le tacche di mira a sinistra."""
	m = Mesh()
	# il tubo è un tornito solo, svasato e cavo dietro; le fasce cambiano colore, non sporgono come lastre
	tornito(m, (0, 0.05, 0), [(0.5, 0.034, "nero"), (0.6, 0.048, "nero"), (0.6, 0.056, "nero"), (0.54, 0.053, "nero"), (0.52, 0.045, "nero"), (0.36, 0.045),
		(0.355, 0.051, "nero"), (0.2, 0.051, "nero"), (0.195, 0.045, "nero"), (0.12, 0.045), (0.09, 0.045, "giallo"), (-0.45, 0.045),
		(-0.455, 0.052, "nero"), (-0.5, 0.052, "nero"), (-0.5, 0.045, "nero")], "verde_scuri", 10)
	tornito(m, (0, 0.05, 0), [(-0.48, 0.038), (-0.53, 0.044), (-0.575, 0.04), (-0.62, 0.02), (-0.62, 0.012, "ottone"), (-0.64, 0.012, "ottone")], "verde_scuri", 10)
	# impugnature, ponticello e grilletto
	sagoma(m, [(-0.02, 0.012), (0.016, 0.012), (0.02, -0.03), (0.036, -0.1), (0.004, -0.104), (-0.014, -0.04)], -0.0145, 0.0145, "nero", 0.004)
	sagoma(m, [(-0.3, 0.012), (-0.264, 0.012), (-0.262, -0.03), (-0.252, -0.09), (-0.284, -0.093), (-0.296, -0.04)], -0.0145, 0.0145, "nero", 0.004)
	nastro(m, [(-0.078, 0.01), (-0.078, -0.036), (-0.066, -0.046), (-0.03, -0.046), (-0.002, -0.036)], 0.006, 0.0048, "nero", 0.0012)
	nastro(m, [(-0.04, 0.01), (-0.043, -0.016), (-0.05, -0.032)], 0.006, 0.003, "acciaio", 0.0008)
	# tacche di mira ribaltabili sul fianco sinistro, ognuna col braccio fino al tubo: telaio davanti
	# con la punta gialla al centro, diottra dietro; la linea di mira passa per (cx, h) (TACCHE)
	cx, h = -0.07, 0.11
	def telaio(z0: float, z1: float, r: float, foro: float, y0: float, y1: float, cima: float) -> None:
		est = [(cx - r, cima), (cx - r, 0.056), (-0.036, 0.056), (-0.036, 0.07), (cx + r, 0.07), (cx + r, cima)]
		buco = [(cx - foro, y1), (cx + foro, y1), (cx + foro, y0), (cx - foro, y0)]
		sagoma(m, _con_foro(est, buco), z0, z1, "nero", asse="z")
	telaio(-0.306, -0.294, 0.0115, 0.0075, 0.074, h + 0.012, h + 0.016)
	telaio(0.014, 0.026, 0.0055, 0.002, h - 0.01, h + 0.01, h + 0.0145)
	m.box((cx - 0.0015, 0.068, -0.303), (cx + 0.0015, h, -0.297), "giallo")  # punta del mirino
	return m


def granata() -> Mesh:
	"""Granata a frammentazione: corpo a fasce, leva piegata e anello della sicura."""
	m = Mesh()
	m.lathe([(0.0, -0.045), (0.022, -0.043), (0.031, -0.026), (0.028, -0.022), (0.028, -0.018), (0.034, -0.014), (0.034, 0.004), (0.029, 0.008),
		(0.029, 0.012), (0.031, 0.016), (0.022, 0.034), (0.012, 0.042), (0.012, 0.066)], 8, "verde_scuri")
	nastro(m, [(0.0, 0.066), (0.02, 0.066), (0.034, 0.048), (0.038, 0.01)], 0.006, 0.006, "acciaio", 0.0012)
	est = [(-0.022 + math.cos(a * math.tau / 8) * 0.013, 0.056 + math.sin(a * math.tau / 8) * 0.013) for a in range(8)]
	buco = [(-0.022 + math.cos(a * math.tau / 8) * 0.008, 0.056 + math.sin(a * math.tau / 8) * 0.008) for a in range(8)]
	sagoma(m, _con_foro(est, buco[::-1]), -0.002, 0.002, "acciaio", asse="z")
	return m


def scatola_proiettili() -> Mesh:
	m = Mesh()
	m.box((-0.05, -0.02, -0.035), (0.05, 0.02, 0.035), by_normal("giallo", "cartone"))
	m.box((-0.051, -0.005, -0.036), (0.051, 0.005, 0.036), "nero")
	return m


def scatola_cartucce() -> Mesh:
	m = Mesh()
	m.box((-0.06, -0.035, -0.045), (0.06, 0.035, 0.045), by_normal("cartone", "rosso_scuri"))
	for x in (-0.04, -0.01, 0.02):
		cil_y(m, (x, 0, 0.0), 0.009, 0.035, 0.045, "ottone", 6)
	return m


def scatola_7_62() -> Mesh:
	"""Due caricatori curvi legati con il nastro."""
	m = Mesh()
	for x in (-0.014, 0.014):
		m.extrude([(x - 0.012, 0.06, -0.03), (x - 0.012, 0.06, 0.03), (x - 0.012, -0.06, 0.05), (x - 0.012, -0.06, -0.01)], (0.024, 0, 0), "brunito")
	m.box((-0.03, -0.005, -0.03), (0.03, 0.015, 0.045), "verde_scuri")
	return m


def scatola_cecchino() -> Mesh:
	m = Mesh()
	m.box((-0.045, -0.02, -0.03), (0.045, 0.02, 0.03), by_normal("verde_scuri", "nero"))
	for x in (-0.03, -0.01, 0.01, 0.03):
		cil_y(m, (x, 0, 0.0), 0.005, 0.02, 0.035, "ottone", 6)
	return m


def razzo() -> Mesh:
	"""Un razzo di scorta, coricato lungo X."""
	m = Mesh()
	tmp = Mesh()
	cil_z(tmp, (0, 0, 0), 0.04, -0.2, 0.25, "verde_scuri", 8)
	cil_z(tmp, (0, 0, 0), 0.04, -0.3, -0.2, "verde_scuri", 8, 0.012)
	cil_z(tmp, (0, 0, 0), 0.012, -0.34, -0.3, "ottone", 6, 0.0)
	for a in range(4):
		ang = a * math.pi / 2
		tmp.obox((math.cos(ang) * 0.05, math.sin(ang) * 0.05, 0.22), (math.cos(ang), math.sin(ang), 0), (0, 0, 1), 0.04, 0.07, 0.004, "nero")
	m.faces.extend(tmp.transformed(lambda p: (p[2], p[1], -p[0])).faces)
	return m


# --- Carte e ricordi (oggetti che raccontano chi abita una casa) ------------------------------
# Origine al centro, appoggiati in piano.

def lettera() -> Mesh:
	m = Mesh()
	m.box((-0.08, -0.002, -0.055), (0.08, 0.002, 0.055), "crema")
	# lembo della busta e francobollo
	m.extrude([(-0.08, 0.002, -0.055), (0.08, 0.002, -0.055), (0.0, 0.002, 0.01)], (0, 0.001, 0), "bianco")
	m.box((0.05, 0.002, 0.02), (0.07, 0.004, 0.045), "rosso_scuri")
	return m


def fotografia() -> Mesh:
	"""Fotografia in una cornicetta, appoggiata sul retro."""
	m = Mesh()
	m.box((-0.065, -0.006, -0.05), (0.065, 0.006, 0.05), by_normal("legno_scuro", "noce"))
	m.box((-0.05, 0.006, -0.037), (0.05, 0.008, 0.037), "pietra")
	m.box((-0.02, 0.008, -0.025), (0.0, 0.009, 0.015), "pietra_scura")
	m.box((0.01, 0.008, -0.02), (0.03, 0.009, 0.02), "pietra_scura")
	return m


def diario() -> Mesh:
	m = Mesh()
	m.box((-0.07, -0.012, -0.1), (0.07, 0.012, 0.1), by_normal("rosso_scuri", "crema"))
	m.box((-0.072, -0.013, -0.1), (-0.06, 0.013, 0.1), "nero")
	m.box((0.0, 0.012, 0.06), (0.06, 0.014, 0.075), "crema")  # nastrino
	return m


def banconote() -> Mesh:
	"""Un rotolo di banconote legato con un elastico."""
	m = Mesh()
	cil_z(m, (0, 0, 0), 0.022, -0.065, 0.065, "verde_cavolo", 8)
	cil_z(m, (0, 0, 0), 0.024, -0.01, 0.01, "rosso_scuri", 8)
	return m


def barattolo() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.05, -0.06, 0.05, "acqua", 8)
	cil_y(m, (0, 0, 0), 0.04, -0.055, 0.0, "ottone", 8)  # le monete dentro
	cil_y(m, (0, 0, 0), 0.052, 0.05, 0.065, "ruggine", 8)
	return m


# --- Oggetti di scena delle attività ---------------------------------------------------
# Non si raccolgono: li tiene in mano (o in grembo) chi fa un'attività, mentre la fa
# (sim/activity_props.gd sceglie quale, actors/character/prop_models.gd dove si aggancia).
# Escono solo come modello: assets/modelli/attivita/<id>.glb.
# Origine dove li tiene la mano (o, per il portatile, al centro della base); il davanti è −Z.
def portatile() -> Mesh:
	"""Portatile aperto: base in piano, schermo in fondo (−Z) girato verso chi lo usa."""
	m = Mesh()
	m.box((-0.16, 0.0, -0.11), (0.16, 0.02, 0.11), "acciaio_scuro")
	m.box((-0.13, 0.02, -0.08), (0.13, 0.024, 0.02), "nero")  # tastiera
	# schermo a trapezio, inclinato all'indietro di ~15°: cerniera sul bordo lontano
	t = math.radians(15)
	up = (0.0, math.cos(t), -math.sin(t))
	c = (0.0, 0.02 + up[1] * 0.11, -0.11 + up[2] * 0.11)
	m.obox(c, (1, 0, 0), up, 0.32, 0.22, 0.016, "acciaio_scuro")
	# lo schermo acceso, appena davanti alla scocca (verso chi guarda: +Z)
	m.obox((c[0], c[1], c[2] + 0.012), (1, 0, 0), up, 0.28, 0.18, 0.008, "pannello")
	return m


def macchina_fotografica() -> Mesh:
	"""Reflex nera, obiettivo verso −Z."""
	m = Mesh()
	m.box((-0.07, -0.045, -0.035), (0.07, 0.045, 0.035), "nero")
	m.box((-0.025, 0.045, -0.025), (0.025, 0.07, 0.02), "nero")  # mirino
	cil_z(m, (0, 0, 0), 0.032, -0.1, -0.035, "acciaio_scuro", 8)
	cil_z(m, (0, 0, 0), 0.024, -0.104, -0.1, "vetro_lume", 8)
	return m


def breviario() -> Mesh:
	"""Breviario aperto: copertina nera sotto, due pagine a V, segnalibro rosso."""
	m = Mesh()
	for sx in (-1, 1):
		t = math.radians(12)
		u = (sx * math.cos(t), math.sin(t), 0.0)
		c = (sx * math.cos(t) * 0.06, math.sin(t) * 0.06, 0.0)
		m.obox((c[0], c[1] - 0.008, c[2]), u, (0, 0, 1), 0.125, 0.18, 0.006, "nero")
		m.obox((c[0], c[1] + 0.002, c[2]), u, (0, 0, 1), 0.115, 0.17, 0.012, "crema")
	m.box((-0.006, -0.002, 0.08), (0.006, 0.004, 0.13), "rosso_scuri")
	return m


def esaedro(m: Mesh, base, cima, color) -> None:
	"""Un solido a sei facce da due quadrilateri (base e cima, stessi versi): serve per
	lame e teste che si assottigliano, tutte d'un pezzo."""
	q0, q1 = list(base), list(cima)
	c = mul(add(add(q0[0], q0[2]), add(q1[0], q1[2])), 0.25)
	quads = [q0, list(reversed(q1))]
	for i in range(4):
		j = (i + 1) % 4
		quads.append([q0[j], q0[i], q1[i], q1[j]])
	for q in quads:
		mid = mul(add(q[0], q[2]), 0.5)
		if dot(newell(q), sub(mid, c)) < 0:
			q = list(reversed(q))
		m.face(q, color)


def _lama(m: Mesh, top_y: float, dz: float, dy: float, w0: float, t0: float, w1: float, t1: float, color) -> None:
	"""Lama che parte dall'occhio (in cima al manico, a quota top_y) e va verso −Z
	piegata di dy: larga w0 e spessa t0 all'occhio, larga w1 e sottile t1 al filo."""
	base = [(-w0 / 2, top_y - t0 / 2, 0.0), (w0 / 2, top_y - t0 / 2, 0.0), (w0 / 2, top_y + t0 / 2, 0.0), (-w0 / 2, top_y + t0 / 2, 0.0)]
	y1 = top_y + dy
	cima = [(-w1 / 2, y1 - t1 / 2, -dz), (w1 / 2, y1 - t1 / 2, -dz), (w1 / 2, y1 + t1 / 2, -dz), (-w1 / 2, y1 + t1 / 2, -dz)]
	esaedro(m, base, cima, color)


def zappa() -> Mesh:
	"""Zappa: manico lungo verso +Y, occhio di ferro in cima, lama larga e spessa che
	va verso +X piegata indietro verso il manico (si legge da ogni lato). La lama sta
	su +X perché in mano (PropModels) +X è il lato verso cui si cala il colpo."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.021, 0.018, -0.17, 0.9, 7, "legno_chiaro")
	m.frustum((0, 0, 0), 0.024, 0.021, -0.2, -0.17, 7, "legno")  # pomo in fondo
	m.frustum((0, 0, 0), 0.032, 0.03, 0.86, 0.97, 7, "ferro")  # occhio
	lama = Mesh()
	_lama(lama, 0.93, 0.24, -0.09, 0.075, 0.045, 0.2, 0.012, "acciaio_scuro")
	m.add_mesh(lama, angle=-math.pi / 2)  # da −Z a +X
	return m


def scure() -> Mesh:
	"""La scure da spacco a manico lungo (spaccalegna): manico verso +Y, testa pesante
	in cima con il filo verso +X (il lato del colpo, come la zappa) e il tallone piatto
	dietro, tutta d'un pezzo."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.02, 0.017, -0.18, 0.62, 7, "legno_chiaro")
	m.frustum((0, 0, 0), 0.024, 0.02, -0.22, -0.18, 7, "legno")  # pomo in fondo
	# testa: dal tallone (+Z, quadrato e grosso) al filo (−Z, alto e sottile)
	h0, h1 = 0.045, 0.075
	base = [(-0.03, 0.6 - h0, 0.05), (0.03, 0.6 - h0, 0.05), (0.03, 0.6 + h0, 0.05), (-0.03, 0.6 + h0, 0.05)]
	cima = [(-0.004, 0.6 - h1, -0.15), (0.004, 0.6 - h1, -0.15), (0.004, 0.6 + h1, -0.15), (-0.004, 0.6 + h1, -0.15)]
	testa = Mesh()
	esaedro(testa, base, cima, "acciaio_scuro")
	m.add_mesh(testa, angle=-math.pi / 2)  # da −Z a +X
	return m


def ciocco() -> Mesh:
	"""Il pezzo di legno da intagliare, in mano."""
	m = Mesh()
	m.prism_y((0, 0, 0), 0.035, 6, -0.06, 0.06, by_normal("legno_chiaro", "ceppi"))
	return m


def mestolo() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.009, -0.06, 0.28, "legno")
	m.frustum((0, 0, -0.035), 0.045, 0.03, 0.27, 0.31, 7, "legno_chiaro")
	return m


def bottiglia() -> Mesh:
	"""Bottiglia di vino tenuta per il corpo: collo verso +Y."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.036, -0.12, 0.08, "verde_scuri", 8)
	m.frustum((0, 0, 0), 0.036, 0.014, 0.08, 0.12, 8, "verde_scuri")
	cil_y(m, (0, 0, 0), 0.014, 0.12, 0.18, "verde_scuri", 6)
	cil_y(m, (0, 0, 0), 0.015, 0.165, 0.185, "ottone", 6)
	m.box((-0.03, -0.06, 0.03), (0.03, 0.02, 0.038), "crema")  # etichetta
	return m


def bicchiere() -> Mesh:
	"""Bicchiere da osteria col vino rosso: origine sul fondo."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.028, 0.034, 0.0, 0.1, 8, "vetro_lume")
	m.frustum((0, 0, 0), 0.026, 0.03, 0.01, 0.065, 8, "rosso_scuri")
	return m


def carte() -> Mesh:
	"""Carte da gioco aperte a ventaglio, tenute per il fondo."""
	m = Mesh()
	for k in range(5):
		a = math.radians(-24 + k * 12)
		u = (math.cos(a), math.sin(a), 0.0)
		v = (-math.sin(a), math.cos(a), 0.0)
		c = (v[0] * 0.04, v[1] * 0.04, -0.003 * k)
		m.obox(c, u, v, 0.055, 0.09, 0.003, "bianco" if k % 2 else "crema")
	m.box((-0.012, 0.02, -0.018), (0.012, 0.05, -0.015), "rosso_scuri")
	return m


def forchetta() -> Mesh:
	m = Mesh()
	m.box((-0.006, -0.07, -0.002), (0.006, 0.06, 0.002), "acciaio")
	m.box((-0.014, 0.06, -0.002), (0.014, 0.075, 0.002), "acciaio")
	for x in (-0.012, -0.004, 0.004, 0.012):
		m.box((x - 0.002, 0.075, -0.002), (x + 0.002, 0.11, 0.002), "acciaio")
	return m


def panino() -> Mesh:
	"""Mezza pagnotta con il formaggio dentro."""
	m = Mesh()
	sfera(m, (0, 0.0, 0), 0.06, "cotto", 7, squash=0.6)
	m.box((-0.055, -0.006, -0.03), (0.055, 0.006, 0.03), "crema")
	return m


# --- Mobili e cose ingombranti: non stanno in tasca, si spostano afferrandole (E tenuto) --------
# Origine a terra sotto il centro; chi siede guarda verso −Z (lo schienale sta a +Z).
def sedia() -> Mesh:
	"""Sedia di legno impagliata con lo schienale."""
	m = Mesh()
	m.box((-0.2, 0.42, -0.2), (0.2, 0.46, 0.2), "paglia")
	for sx in (-1, 1):
		for sz in (-1, 1):
			top = 0.95 if sz > 0 else 0.42
			m.box((sx * 0.17 - 0.02, 0.0, sz * 0.17 - 0.02), (sx * 0.17 + 0.02, top, sz * 0.17 + 0.02), "legno_scuro")
	for y in (0.62, 0.78, 0.92):
		m.box((-0.17, y, 0.16), (0.17, y + 0.05, 0.19), "legno")
	m.box((-0.17, 0.16, -0.17), (0.17, 0.19, -0.15), "legno_scuro")  # traversa davanti
	return m


def sgabello() -> Mesh:
	"""Sgabello rotondo a tre gambe, da mungitura o da cucina."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.17, 0.17, 0.4, 0.45, 8, "legno")
	for k in range(3):
		a = math.tau * k / 3
		x, z = math.cos(a) * 0.11, math.sin(a) * 0.11
		m.box((x - 0.02, 0.0, z - 0.02), (x + 0.02, 0.4, z + 0.02), "legno_scuro")
	return m


def ceppo() -> Mesh:
	"""Il ceppo per spaccare la legna: un tronco basso e largo, con la corteccia ai lati.
	Pesa troppo per la tasca: si sposta afferrandolo (ingombrante)."""
	m = Mesh()
	m.prism_y((0, 0, 0), 0.3, 8, 0.0, 0.45, by_normal("ceppi", "corteccia"))
	return m


def torcia() -> Mesh:
	"""Torcia elettrica: corpo rosso, testa più larga con il vetro davanti (verso −Z, come
	le canne delle armi). Accesa fa luce da tutte e due le mani (actors/player/hands.gd)."""
	m = Mesh()
	cil_z(m, (0, 0, 0), 0.016, -0.03, 0.12, "manico_rosso", 8)
	cil_z(m, (0, 0, 0), 0.016, -0.06, -0.03, "acciaio_scuro", 8, r1=0.026)
	cil_z(m, (0, 0, 0), 0.026, -0.09, -0.06, "acciaio_scuro", 8)
	cil_z(m, (0, 0, 0), 0.022, -0.093, -0.089, "vetro_lume", 8)
	m.box((-0.006, 0.014, 0.0), (0.006, 0.022, 0.03), "nero")  # il pulsante
	return m


def fiaccola() -> Mesh:
	"""Fiaccola: un bastone di legno dritto (verso +Y) con la testa di stracci incatramati,
	più larga, in cima. Solo due volumi chiusi, ognuno un pezzo unico. La fiamma si aggiunge
	in gioco quando è accesa (actors/player/hands_light.gd)."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.02, 0.016, -0.18, 0.22, 7, "legno")
	m.frustum((0, 0, 0), 0.026, 0.04, 0.2, 0.3, 7, "nero")
	return m


def lanterna() -> Mesh:
	"""Lanterna a olio: base e cappello di ferro, vetro al centro (un solo tronco di cono
	pieno), maniglia a cuneo sopra. Solo volumi chiusi. Origine sul fondo."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.05, 0.05, 0.0, 0.03, 8, "acciaio_scuro")
	m.frustum((0, 0, 0), 0.04, 0.034, 0.03, 0.19, 8, "vetro_lume")
	m.frustum((0, 0, 0), 0.05, 0.02, 0.19, 0.23, 8, "acciaio_scuro")
	m.box((-0.012, 0.23, -0.012), (0.012, 0.27, 0.012), "acciaio_scuro")
	return m


def cassa() -> Mesh:
	"""Cassa di legno a doghe, per le mele o la legna minuta."""
	m = Mesh()
	w, h, d = 0.6, 0.42, 0.4
	m.box((-w / 2, 0.0, -d / 2), (w / 2, 0.03, d / 2), "legno_scuro")
	for k in range(3):
		y0 = 0.04 + k * 0.13
		m.box((-w / 2, y0, -d / 2), (w / 2, y0 + 0.1, -d / 2 + 0.02), "legno_chiaro")
		m.box((-w / 2, y0, d / 2 - 0.02), (w / 2, y0 + 0.1, d / 2), "legno_chiaro")
		m.box((-w / 2, y0, -d / 2), (-w / 2 + 0.02, y0 + 0.1, d / 2), "legno_chiaro")
		m.box((w / 2 - 0.02, y0, -d / 2), (w / 2, y0 + 0.1, d / 2), "legno_chiaro")
	for sx in (-1, 1):
		for sz in (-1, 1):
			m.box((sx * (w / 2 - 0.03) - 0.025, 0.0, sz * (d / 2 - 0.03) - 0.025), (sx * (w / 2 - 0.03) + 0.025, h, sz * (d / 2 - 0.03) + 0.025), "legno")
	return m


def damigiana() -> Mesh:
	"""Damigiana di vetro verde nella sua veste di paglia, con il collo e il tappo."""
	m = Mesh()
	prof = [(0.0, 0.0), (0.19, 0.02), (0.24, 0.16), (0.23, 0.32), (0.14, 0.44), (0.05, 0.5), (0.05, 0.6), (0.0, 0.6)]
	m.lathe(prof, 10, "verde_scuri")
	m.frustum((0, 0, 0), 0.245, 0.24, 0.02, 0.26, 10, "paglia")
	m.frustum((0, 0, 0), 0.055, 0.055, 0.58, 0.63, 6, "cotto")
	for k in range(2):
		a = math.pi * k
		m.box((math.cos(a) * 0.23 - 0.02, 0.26, -0.02), (math.cos(a) * 0.23 + 0.02, 0.44, 0.02), "paglia")
	return m


def sella() -> Mesh:
	"""Sella da cavallo, appoggiata sull'arcione: coperta rossa sotto, seduta di cuoio con pomo
	davanti (verso -Z) e dietro alto, due falde spesse ai lati e il sottopancia. Solo volumi
	chiusi, ognuno un pezzo unico. Origine sul fondo, al centro."""
	m = Mesh()
	m.box((-0.2, 0.0, -0.3), (0.2, 0.03, 0.3), "rosso_scuri")  # la coperta sotto
	m.box((-0.13, 0.03, -0.26), (0.13, 0.1, 0.26), "legno_scuro")  # l'arcione, imbottito
	m.box((-0.12, 0.1, -0.2), (0.12, 0.125, 0.22), "legno")  # la seduta
	m.frustum((0, 0, 0), 0.05, 0.035, 0.1, 0.2, 8, "legno", rot=0.0)  # pomo davanti...
	m.box((-0.12, 0.1, 0.18), (0.12, 0.18, 0.24), "legno")  # ...e il dietro più alto
	for sx in (-1, 1):
		m.box((min(sx * 0.13, sx * 0.17), -0.08, -0.17), (max(sx * 0.13, sx * 0.17), 0.1, 0.17), "legno_chiaro")  # la falda
		m.box((min(sx * 0.17, sx * 0.19), -0.2, -0.02), (max(sx * 0.17, sx * 0.19), 0.1, 0.03), "legno_scuro")  # il fondino per la staffa
	m.box((-0.2, -0.03, -0.015), (0.2, 0.0, 0.015), "legno_scuro")  # il sottopancia che pende
	return m


def sacco_piccolo() -> Mesh:
	"""Un sacchetto di juta che si porta in spalla: le lettere di Tóni, la roba della miniera."""
	return sacco().transformed(lambda p: (p[0] * 0.5, p[1] * 0.5, p[2] * 0.5))


def sacco() -> Mesh:
	"""Sacco di juta pieno (farina, patate), legato in cima."""
	m = Mesh()
	prof = [(0.0, 0.0), (0.2, 0.02), (0.24, 0.18), (0.22, 0.4), (0.1, 0.56), (0.05, 0.6), (0.09, 0.68), (0.0, 0.7)]
	m.lathe(prof, 7, "fieno")
	m.frustum((0, 0, 0), 0.06, 0.06, 0.56, 0.6, 6, "legno_scuro")  # lo spago
	return m



# --- Giochi (Interests): si trovano, si comprano e si regalano; non si giocano davvero ---

def mazzo_carte() -> Mesh:
	"""Un mazzo di carte piacentine nella sua scatolina, con due carte che sporgono."""
	m = Mesh()
	m.box((-0.032, 0.0, -0.05), (0.032, 0.02, 0.05), "rosso_scuri")
	m.box((-0.028, 0.0201, -0.044), (0.028, 0.021, 0.0), "crema")  # l'etichetta
	m.box((-0.03, 0.004, 0.05), (0.03, 0.017, 0.056), "bianco")  # le carte che spuntano
	m.box((-0.012, 0.0211, -0.03), (0.012, 0.022, -0.012), "giallo")  # il denaro disegnato
	return m


def _scacchi(m: Mesh, half: float, dark: str, light: str, h: float) -> None:
	"""Il piano a scacchi 8x8: una tavola chiara e le caselle scure sopra."""
	m.box((-half - 0.012, 0.0, -half - 0.012), (half + 0.012, h, half + 0.012), "legno_scuro")
	m.box((-half, h, -half), (half, h + 0.002, half), light)
	cell = 2 * half / 8
	for i in range(8):
		for j in range(8):
			if (i + j) % 2 == 0:
				x0, z0 = -half + i * cell, -half + j * cell
				m.box((x0, h + 0.002, z0), (x0 + cell, h + 0.004, z0 + cell), dark)


def scacchiera() -> Mesh:
	"""Scacchiera di legno con qualche pezzo ancora in piedi: re, regina, torri, pedoni."""
	m = Mesh()
	_scacchi(m, 0.14, "legno_scuro", "legno_chiaro", 0.018)
	top = 0.022
	cell = 0.28 / 8
	for k, (i, j, kind) in enumerate([(4, 0, "re"), (3, 0, "regina"), (0, 0, "torre"), (2, 1, "pedone"), (5, 1, "pedone"),
			(4, 7, "re"), (7, 7, "torre"), (3, 6, "pedone"), (4, 4, "pedone")]):
		x, z = -0.14 + (i + 0.5) * cell, -0.14 + (j + 0.5) * cell
		col = "bianco" if j < 4 else "nero"
		hgt = {"re": 0.06, "regina": 0.055, "torre": 0.04, "pedone": 0.03}[kind]
		m.frustum((x, 0, z), 0.012, 0.007, top, top + hgt * 0.8, 6, col)
		sfera(m, (x, top + hgt * 0.85, z), 0.008, col, 6)
	return m


def dama() -> Mesh:
	"""Damiera con le pedine rosse e nere, tonde e piatte."""
	m = Mesh()
	_scacchi(m, 0.14, "nero", "crema", 0.018)
	top = 0.022
	cell = 0.28 / 8
	for i in range(8):
		for j in list(range(2)) + list(range(6, 8)):
			if (i + j) % 2 == 0:
				x, z = -0.14 + (i + 0.5) * cell, -0.14 + (j + 0.5) * cell
				m.frustum((x, 0, z), 0.014, 0.014, top, top + 0.008, 8, "rosso_scuri" if j < 4 else "nero")
	return m


def bocce() -> Mesh:
	"""Una cassetta di legno con quattro bocce e il pallino."""
	m = Mesh()
	m.box((-0.2, 0.0, -0.12), (0.2, 0.012, 0.12), "legno")
	for x0, z0, x1, z1 in [(-0.2, -0.12, 0.2, -0.108), (-0.2, 0.108, 0.2, 0.12), (-0.2, -0.12, -0.188, 0.12), (0.188, -0.12, 0.2, 0.12)]:
		m.box((x0, 0.0, z0), (x1, 0.06, z1), "legno")
	for k, (x, z) in enumerate([(-0.12, -0.05), (-0.03, -0.05), (-0.12, 0.05), (-0.03, 0.05)]):
		sfera(m, (x, 0.055, z), 0.045, "rosso_scuri" if k < 2 else "verde_scuri", 8)
	sfera(m, (0.1, 0.03, 0.0), 0.018, "giallo", 6)
	return m


def tombola() -> Mesh:
	"""La tombola: il cartellone, qualche cartella e il sacchetto dei numeri."""
	m = Mesh()
	m.box((-0.15, 0.0, -0.1), (0.15, 0.006, 0.1), "crema")  # il cartellone
	for i in range(6):
		for j in range(3):
			x, z = -0.13 + i * 0.05, -0.07 + j * 0.06
			m.box((x, 0.006, z), (x + 0.035, 0.008, z + 0.04), "rosso_scuri" if (i + j) % 3 == 0 else "bianco")
	prof = [(0.0, 0.0), (0.045, 0.01), (0.055, 0.05), (0.04, 0.09), (0.015, 0.1), (0.025, 0.12), (0.0, 0.12)]
	m.lathe(prof, 7, "paglia", center=(0.19, 0.0, 0.0))  # il sacchetto
	return m

# --- Materiali per i lavori della casa (scheda 21, tools/build_renovation.gd) ------------
def asse() -> Mesh:
	"""Un'asse di larice segata, lunga un metro."""
	m = Mesh()
	m.box((-0.06, 0.0, -0.5), (0.06, 0.025, 0.5), by_normal("legno_chiaro", "legno"))
	return m


def chiodi() -> Mesh:
	"""Scatola di cartone piena di chiodi, con due chiodi appoggiati sopra."""
	m = Mesh()
	m.box((-0.045, 0.0, -0.03), (0.045, 0.045, 0.03), "cartone")
	m.box((-0.03, 0.045, -0.012), (0.03, 0.05, -0.006), "acciaio")
	m.box((-0.02, 0.045, 0.006), (0.035, 0.05, 0.012), "acciaio")
	return m


def pioda() -> Mesh:
	"""Una pioda: lastra di pietra grigia spaccata a mano, per il tetto."""
	m = Mesh()
	m.prism_y((0, 0, 0), 0.22, 5, 0.0, 0.03, by_normal("piode", "piode_scura"), rot=0.4)
	return m


def vetro() -> Mesh:
	"""Lastra di vetro da finestra, con un filo di carta sui bordi."""
	m = Mesh()
	m.box((-0.2, 0.0, -0.004), (0.2, 0.5, 0.004), "azzurro")
	m.box((-0.2, 0.0, -0.006), (0.2, 0.02, 0.006), "cartone")
	m.box((-0.2, 0.48, -0.006), (0.2, 0.5, 0.006), "cartone")
	return m


def mastice() -> Mesh:
	"""Barattolo di stucco da vetraio, col coperchio a pressione."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.04, 0.0, 0.07, "crema", 8)
	cil_y(m, (0, 0, 0), 0.043, 0.07, 0.08, "acciaio", 8)
	return m


def cardine() -> Mesh:
	"""Cardine di ferro battuto: la bandella e il perno."""
	m = Mesh()
	m.box((-0.015, 0.0, -0.003), (0.015, 0.11, 0.003), "ferro")
	cil_y(m, (0.02, 0, 0), 0.007, 0.0, 0.05, "acciaio_scuro", 5)
	return m


def tubo_stufa() -> Mesh:
	"""Un pezzo di canna fumaria di lamiera, con il collare a un capo."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.06, 0.0, 0.6, "brunito", 8)
	cil_y(m, (0, 0, 0), 0.066, 0.54, 0.6, "acciaio_scuro", 8)
	return m


def mattone() -> Mesh:
	"""Mattone refrattario, chiaro, per il focolare."""
	m = Mesh()
	m.box((-0.11, 0.0, -0.055), (0.11, 0.06, 0.055), by_normal("intonaco_ocra", "cotto"))
	return m


def calce() -> Mesh:
	"""Sacchetto di calce, di carta, legato in cima."""
	m = Mesh()
	prof = [(0.0, 0.0), (0.085, 0.01), (0.1, 0.09), (0.09, 0.19), (0.04, 0.25), (0.025, 0.27), (0.04, 0.3), (0.0, 0.31)]
	m.lathe(prof, 6, "intonaco_bianco")
	m.frustum((0, 0, 0), 0.03, 0.03, 0.25, 0.27, 6, "legno_scuro")
	return m


def tubo() -> Mesh:
	"""Tubo zincato dell'acqua, filettato ai capi."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.015, 0.0, 0.9, "acciaio", 6)
	cil_y(m, (0, 0, 0), 0.019, 0.0, 0.04, "acciaio_scuro", 6)
	cil_y(m, (0, 0, 0), 0.019, 0.86, 0.9, "acciaio_scuro", 6)
	return m


def guarnizione() -> Mesh:
	"""Guarnizione di gomma: un anello nero."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.022, 0.0, 0.006, "nero", 8)
	cil_y(m, (0, 0, 0), 0.01, 0.006, 0.007, "acciaio_scuro", 6)
	return m


def rubinetto() -> Mesh:
	"""Rubinetto d'ottone a muro: corpo, becco in giù e manopola a croce."""
	m = Mesh()
	cil_z(m, (0, 0, 0), 0.016, -0.02, 0.09, "ottone", 6)
	cil_y(m, (0, 0, 0.075), 0.012, -0.06, 0.0, "ottone", 6)
	cil_y(m, (0, 0, 0.03), 0.008, 0.0, 0.04, "ottone", 5)
	m.box((-0.035, 0.04, 0.024), (0.035, 0.05, 0.036), "rame")
	m.box((-0.006, 0.04, -0.005), (0.006, 0.05, 0.065), "rame")
	return m


def paglia() -> Mesh:
	"""Un fascio di paglia legato con lo spago."""
	m = Mesh()
	cil_z(m, (0, 0.1, 0), 0.1, -0.22, 0.22, by_normal("paglia", "fieno"), 7)
	cil_z(m, (0, 0.1, 0), 0.105, -0.02, 0.02, "legno_scuro", 7)
	return m


def tela() -> Mesh:
	"""Telo di sacco piegato in quattro."""
	m = Mesh()
	m.box((-0.15, 0.0, -0.1), (0.15, 0.02, 0.1), "fieno")
	m.box((-0.15, 0.02, -0.1), (0.15, 0.04, 0.095), "erba_secca")
	return m


def ritratto() -> Mesh:
	"""Il ritratto del presidente nella cornice dorata (davanti = +Z), da appendere."""
	m = Mesh()
	m.box((-0.3, 0.0, -0.02), (0.3, 0.6, 0.01), "ottone")
	m.box((-0.25, 0.05, 0.01), (0.25, 0.55, 0.02), "pietra")
	m.box((-0.15, 0.05, 0.02), (0.15, 0.22, 0.032), "nero")  # la giacca
	m.obox((0.0, 0.33, 0.024), (1, 0, 0), (0, 1, 0), 0.15, 0.2, 0.02, "crema")  # la faccia
	m.box((-0.08, 0.41, 0.02), (0.08, 0.45, 0.038), "acciaio")  # i capelli bianchi
	return m


def carta_geografica() -> Mesh:
	"""La carta d'Italia della scuola, su una tavola con la cornice chiara (davanti = +Z)."""
	m = Mesh()
	m.box((-0.35, 0.0, -0.02), (0.35, 0.9, 0.005), "crema")
	m.box((-0.3, 0.1, 0.005), (0.3, 0.8, 0.015), "azzurro")
	m.obox((0.0, 0.45, 0.018), (0.4, -0.9, 0), (0.9, 0.4, 0), 0.55, 0.12, 0.014, "erba")
	return m


def tabella_vista() -> Mesh:
	"""La tabella del medico per la vista: righe sempre più corte (davanti = +Z)."""
	m = Mesh()
	m.box((-0.25, 0.0, -0.015), (0.25, 0.7, 0.005), "bianco")
	for k in range(5):
		w = 0.36 - k * 0.06
		m.box((-w / 2, 0.55 - k * 0.12, 0.005), (w / 2, 0.58 - k * 0.12, 0.013), "nero")
	return m


def specchio() -> Mesh:
	"""Specchio da bagno con la cornice di legno (davanti = +Z)."""
	m = Mesh()
	m.box((-0.24, 0.0, -0.015), (0.24, 0.55, 0.005), "legno_scuro")
	m.box((-0.2, 0.04, 0.005), (0.2, 0.51, 0.012), "acciaio")
	return m


def asciugamano() -> Mesh:
	"""Un asciugamano appeso, con la riga rossa in fondo."""
	m = Mesh()
	m.box((-0.09, 0.0, -0.015), (0.09, 0.3, 0.015), "crema")
	m.box((-0.092, 0.05, -0.017), (0.092, 0.08, 0.017), "rosso_scuri")
	return m


def giornale() -> Mesh:
	"""Fogli di giornale tagliati, da tenere su un chiodo."""
	m = Mesh()
	m.box((-0.08, 0.0, -0.01), (0.08, 0.23, 0.01), "crema")
	for k in range(4):
		m.box((-0.06, 0.04 + k * 0.045, 0.01), (0.06, 0.055 + k * 0.045, 0.013), "acciaio_scuro")
	return m


def statuina_omino() -> Mesh:
	"""Un omino di legno intagliato, con il cappello."""
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.035, 0.0), (0.04, 0.05), (0.022, 0.12), (0.028, 0.15), (0.045, 0.16), (0.028, 0.17), (0.0, 0.21)], 7, by_normal("legno_chiaro", "legno"))
	return m


def statuina_capra() -> Mesh:
	"""Una capretta di legno intagliata: il corpo, il collo con la testa, le corna."""
	m = Mesh()
	for x in (-0.05, 0.035):
		for z in (-0.022, 0.008):
			m.box((x, 0.0, z), (x + 0.015, 0.06, z + 0.014), "legno")
	m.box((-0.055, 0.055, -0.025), (0.055, 0.105, 0.025), "legno_chiaro")
	m.obox((0.06, 0.12, 0.0), (0.4, 1, 0), (0, 0, 1), 0.07, 0.03, 0.03, "legno_chiaro")
	m.obox((0.088, 0.145, 0.0), (1, -0.3, 0), (0, 0, 1), 0.055, 0.03, 0.03, "legno_chiaro")
	for z in (-0.012, 0.012):
		m.obox((0.06, 0.17, z), (-0.5, 1, 0), (0, 0, 1), 0.04, 0.009, 0.009, "noce")
	return m


def vaso_geranio() -> Mesh:
	"""Vasetto di coccio con un geranio rosso."""
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.07, 0.0), (0.095, 0.14), (0.0, 0.14)], 7, "cotto")
	m.lathe([(0.0, 0.13), (0.1, 0.17), (0.11, 0.24), (0.0, 0.29)], 6, "edera")
	for a in (0.3, 2.4, 4.5):
		m.lathe([(0.0, 0.0), (0.045, 0.02), (0.035, 0.06), (0.0, 0.075)], 6, "geranio", center=(math.cos(a) * 0.055, 0.25, math.sin(a) * 0.055))
	return m


def botte() -> Mesh:
	"""La botte di vino (la stessa dell'arredo della piazza)."""
	import arredo_piazza
	return arredo_piazza.botte()[0]


def balla_fieno() -> Mesh:
	"""Balla di fieno pressata, legata con due giri di spago."""
	m = Mesh()
	m.box((-0.5, 0.0, -0.3), (0.5, 0.5, 0.3), by_normal("fieno", "paglia"))
	for x in (-0.22, 0.2):
		m.box((x, -0.0, -0.306), (x + 0.025, 0.506, 0.306), "legno_scuro")
	return m


def treppiede() -> Mesh:
	"""Treppiede da fotografo aperto: tre gambe e la testa su cui sta la macchina."""
	m = Mesh()
	top = 1.35
	for k in range(3):
		a = k * math.tau / 3 + 0.4
		fx, fz = 0.32 * math.cos(a), 0.32 * math.sin(a)
		m.obox((fx / 2, top / 2, fz / 2), (fx, -top, fz), (-math.sin(a), 0, math.cos(a)), math.hypot(0.32, top) - 0.03, 0.025, 0.025, "acciaio_scuro")
	m.prism_y((0, 0, 0), 0.045, 8, top - 0.06, top, "nero")
	return m


def bicicletta() -> Mesh:
	"""Bicicletta da donna col cestino davanti (il davanti è +X), in piedi sulle ruote."""
	m = Mesh()
	side = (0.0, 0.0, 1.0)

	def tubo_tra(a: tuple[float, float], b: tuple[float, float], w: float = 0.035, color: str = "azzurro", z: float = 0.0) -> None:
		dx, dy = b[0] - a[0], b[1] - a[1]
		m.obox(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z), (dx, dy, 0), side, math.hypot(dx, dy) + w * 0.5, w, w, color)

	hub_y, r = 0.33, 0.31
	for hx in (-0.52, 0.52):
		# il copertone è un anello solo; quattro raggi e il mozzo
		ring = [(hx + math.cos(k * math.tau / 14) * r, hub_y + math.sin(k * math.tau / 14) * r) for k in range(14)]
		for k in range(14):
			tubo_tra(ring[k], ring[(k + 1) % 14], 0.034, "nero")
		for k in range(4):
			a = k * math.pi / 4
			dx, dy = math.cos(a) * r, math.sin(a) * r
			tubo_tra((hx - dx, hub_y - dy), (hx + dx, hub_y + dy), 0.008, "acciaio")
		m.box((hx - 0.025, hub_y - 0.025, -0.05), (hx + 0.025, hub_y + 0.025, 0.05), "acciaio_scuro")
	pedals, seat, head = (-0.08, 0.29), (-0.2, 0.8), (0.38, 0.8)
	tubo_tra(pedals, seat)
	tubo_tra(pedals, (0.4, 0.68))
	tubo_tra((-0.13, 0.5), (0.39, 0.76))  # la canna bassa da donna
	tubo_tra(pedals, (-0.52, hub_y), 0.025)
	tubo_tra((-0.17, 0.66), (-0.52, hub_y), 0.025)
	tubo_tra((0.52, hub_y), (0.36, 0.95), 0.03)  # forcella e piantone
	tubo_tra(seat, (-0.215, 0.87), 0.025, "acciaio")
	m.box((-0.34, 0.87, -0.075), (-0.1, 0.92, 0.075), "nero")  # sella
	m.box((0.33, 0.94, -0.26), (0.37, 0.975, 0.26), "acciaio")  # manubrio
	for z0, z1 in ((-0.28, -0.17), (0.17, 0.28)):
		m.box((0.325, 0.935, z0), (0.375, 0.98, z1), "nero")
	m.box((pedals[0] - 0.05, pedals[1] - 0.05, -0.03), (pedals[0] + 0.05, pedals[1] + 0.05, 0.03), "acciaio_scuro")
	for z0, z1, dx in ((-0.16, -0.03, 0.1), (0.03, 0.16, -0.1)):
		m.box((pedals[0] + dx - 0.04, pedals[1] - 0.015, z0), (pedals[0] + dx + 0.04, pedals[1] + 0.015, z1), "nero")
	m.box((0.4, 0.76, -0.14), (0.7, 0.97, 0.14), by_normal("paglia", "legno_chiaro"))  # il cestino
	return m


ATTIVITA = {
	"portatile": portatile, "macchina_fotografica": macchina_fotografica, "breviario": breviario,
	"zappa": zappa, "scure": scure, "ciocco": ciocco, "mestolo": mestolo, "bottiglia": bottiglia,
	"bicchiere": bicchiere, "carte": carte, "forchetta": forchetta, "panino": panino,
	"sigaretta": sigaretta, "pipa": pipa, "canna": canna, "pianta_canapa": pianta_canapa,
}
OUT_ATTIVITA = ROOT / "assets" / "modelli" / "attivita"


# --- Le cose di casa e di bottega (prima erano disegnate dentro i modelli delle case) ----------
# Ogni cosa che si vede su un tavolo, uno scaffale o un banco è un oggetto vero, che si prende
# (regola dell'utente, 05/12 e 22/12/2026). Origine sul fondo, al centro, dove non detto.

def pentola() -> Mesh:
	"""Pentola di rame con il coperchio e i due manici."""
	m = Mesh()
	r, h = 0.13, 0.17
	m.prism_y((0, 0, 0), r, 8, 0.0, h, "rame")
	m.prism_y((0, 0, 0), r * 1.04, 8, h, h + 0.025, "brunito")
	m.box((-0.02, h + 0.025, -0.02), (0.02, h + 0.06, 0.02), "brunito")
	for sx in (-1, 1):
		x0, x1 = sorted((sx * (r - 0.01), sx * (r + 0.05)))
		m.box((x0, h - 0.06, -0.02), (x1, h - 0.03, 0.02), "brunito")
	return m


def piatto() -> Mesh:
	"""Piatto di ceramica bianca, col bordo rialzato."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.07, 0.11, 0.0, 0.018, 10, "bianco")
	return m


def scodella() -> Mesh:
	"""Scodella di terracotta smaltata, vuota."""
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.05, 0.0), (0.08, 0.06), (0.085, 0.09), (0.0, 0.09)], 8, "crema")
	return m


def brocca() -> Mesh:
	"""Brocca smaltata del lavabo, col beccuccio."""
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.06, 0.0), (0.07, 0.12), (0.04, 0.2), (0.05, 0.24), (0.0, 0.24)], 8, "bianco")
	m.box((0.035, 0.08, -0.012), (0.09, 0.2, 0.012), "bianco")  # il manico
	return m


def _libro(cover: str, w: float = 0.16, d: float = 0.23, h: float = 0.04, ribbon: bool = False) -> Mesh:
	"""Libro chiuso in piano: la copertina e il blocco delle pagine chiaro."""
	m = Mesh()
	m.box((-w / 2, 0.0, -d / 2), (w / 2, h, d / 2), cover)
	m.box((-w / 2 + 0.008, h * 0.15, -d / 2 - 0.002), (w / 2 + 0.002, h * 0.85, d / 2 + 0.002), "crema")
	if ribbon:
		m.box((-0.006, 0.0, d / 2), (0.006, 0.004, d / 2 + 0.05), "rosso_scuri")
	return m


def libro() -> Mesh:
	return _libro("rosso_scuri")


def libro_vecchio() -> Mesh:
	return _libro("legno_scuro", h=0.05)


def quaderno() -> Mesh:
	return _libro("azzurro", w=0.17, d=0.23, h=0.012)


def breviario_chiuso() -> Mesh:
	return _libro("nero", w=0.14, d=0.2, h=0.035, ribbon=True)


def fogli() -> Mesh:
	"""Una pila di fogli e una cartellina."""
	m = Mesh()
	m.box((-0.11, 0.0, -0.15), (0.11, 0.012, 0.15), "cartone")
	m.box((-0.1, 0.012, -0.14), (0.1, 0.03, 0.14), "crema")
	return m


def candela() -> Mesh:
	"""Candela di cera sul suo piattino d'ottone."""
	m = Mesh()
	m.prism_y((0, 0, 0), 0.045, 8, 0.0, 0.015, "ottone")
	m.prism_y((0, 0, 0), 0.016, 6, 0.015, 0.16, "crema")
	m.prism_y((0, 0, 0), 0.004, 4, 0.16, 0.175, "nero")  # lo stoppino
	return m


def accendino() -> Mesh:
	"""Accendino a benzina: il corpo d'ottone e il cappuccio d'acciaio, in piedi."""
	m = Mesh()
	m.box((-0.018, 0.0, -0.007), (0.018, 0.036, 0.007), "ottone")
	m.box((-0.018, 0.036, -0.007), (0.018, 0.056, 0.007), "acciaio")
	return m


def fiammiferi() -> Mesh:
	"""Scatola di fiammiferi: il cassettino di cartone che sporge dalla fascia rossa."""
	m = Mesh()
	m.box((-0.032, 0.002, -0.019), (0.032, 0.015, 0.019), "cartone")
	m.box((-0.026, 0.0, -0.021), (0.022, 0.017, 0.021), "rosso_scuri")
	return m


def pietra_focaia() -> Mesh:
	"""Pietra focaia: una scheggia di selce scura e l'acciarino di ferro accanto."""
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.022, 0.003), (0.026, 0.012), (0.012, 0.026), (0.0, 0.028)], 5, "piode_scura", center=(-0.02, 0, 0))
	m.box((0.018, 0.0, -0.03), (0.03, 0.009, 0.03), "ferro")
	return m


def vaso_caramelle() -> Mesh:
	"""Il vaso di vetro delle caramelle col coperchio rosso."""
	m = Mesh()
	m.prism_y((0, 0, 0), 0.09, 8, 0.0, 0.2, "vetro_lume")
	m.prism_y((0, 0, 0), 0.075, 8, 0.01, 0.14, "geranio")  # le caramelle
	m.prism_y((0, 0, 0), 0.095, 8, 0.2, 0.24, "rosso_scuri")
	return m


def bilancia() -> Mesh:
	"""Bilancia da banco: la base, il piatto e il quadrante."""
	m = Mesh()
	m.box((-0.18, 0.0, -0.12), (0.18, 0.07, 0.13), "acciaio")
	m.prism_y((0, 0, 0.0), 0.16, 8, 0.07, 0.09, "acciaio")
	m.box((-0.08, 0.07, -0.13), (0.08, 0.33, -0.07), "bianco")
	return m


def registratore_cassa() -> Mesh:
	"""Registratore di cassa d'ottone, coi tasti e il cassetto."""
	m = Mesh()
	m.box((-0.175, 0.0, -0.15), (0.175, 0.2, 0.15), by_normal("ottone", "rame"))
	m.box((-0.15, 0.2, -0.13), (0.15, 0.27, 0.0), "rame")
	m.box((-0.12, 0.05, 0.15), (0.12, 0.12, 0.17), "ottone")  # il cassetto
	return m


def macchina_scrivere() -> Mesh:
	"""Macchina da scrivere nera col foglio infilato."""
	m = Mesh()
	m.box((-0.2, 0.0, -0.15), (0.2, 0.12, 0.15), "nero")
	m.box((-0.15, 0.12, -0.12), (0.15, 0.27, -0.1), "crema")  # il foglio
	m.box((-0.22, 0.1, -0.15), (0.22, 0.14, -0.09), "acciaio_scuro")  # il rullo
	return m


def timbro() -> Mesh:
	"""Il timbro del comune: manico di legno e base."""
	m = Mesh()
	m.box((-0.035, 0.0, -0.025), (0.035, 0.02, 0.025), "nero")
	m.prism_y((0, 0, 0), 0.015, 6, 0.02, 0.07, "legno_scuro")
	m.prism_y((0, 0, 0), 0.022, 6, 0.07, 0.09, "legno_scuro")
	return m


def tampone() -> Mesh:
	"""Il tampone d'inchiostro per i timbri."""
	m = Mesh()
	m.box((-0.1, 0.0, -0.065), (0.1, 0.02, 0.065), "nero")
	return m


def stetoscopio() -> Mesh:
	"""Lo stetoscopio arrotolato: un anello di gomma e la campana d'acciaio."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.07, 0.07, 0.0, 0.015, 8, "nero")
	m.prism_y((0.0, 0, 0.0), 0.05, 8, 0.0, 0.016, "nero")
	m.prism_y((0.09, 0, 0.0), 0.025, 8, 0.0, 0.02, "acciaio")
	return m


def ricettario() -> Mesh:
	"""Il ricettario del medico: un blocchetto nero."""
	return _libro("nero", w=0.12, d=0.2, h=0.02)


def gesso() -> Mesh:
	m = Mesh()
	m.box((-0.05, 0.0, -0.012), (0.05, 0.022, 0.012), "bianco")
	return m


def penna() -> Mesh:
	"""La penna rossa della maestra."""
	m = Mesh()
	m.box((-0.006, 0.0, -0.07), (0.006, 0.012, 0.07), "geranio")
	return m


def annaffiatoio() -> Mesh:
	"""Annaffiatoio di latta col beccuccio lungo verso +X."""
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.12, 0.0), (0.11, 0.24), (0.0, 0.24)], 8, "acciaio")
	m.obox((0.2, 0.2, 0.0), (1, 1.1, 0), (0, 0, 1), 0.3, 0.03, 0.03, "acciaio")
	m.prism_y((0.31, 0, 0.0), 0.04, 6, 0.3, 0.34, "acciaio_scuro")
	m.obox((-0.03, 0.3, 0.0), (1, 0, 0), (0, 1, 0), 0.2, 0.08, 0.02, "acciaio_scuro")
	return m


def cassetta() -> Mesh:
	"""Cassetta bassa della frutta, con la paglia fino quasi al bordo: la frutta ci sta sopra."""
	m = Mesh()
	w, h, d = 0.55, 0.22, 0.4
	m.box((-w / 2 + 0.02, 0.0, -d / 2 + 0.02), (w / 2 - 0.02, 0.17, d / 2 - 0.02), by_normal("paglia", "legno_scuro"))
	for y0 in (0.0, 0.12):
		for s in (-1, 1):
			z0, z1 = sorted((s * d / 2, s * (d / 2 - 0.02)))
			m.box((-w / 2, y0, z0), (w / 2, y0 + 0.1, z1), "legno_chiaro")
			x0, x1 = sorted((s * w / 2, s * (w / 2 - 0.02)))
			m.box((x0, y0, -d / 2 + 0.02), (x1, y0 + 0.1, d / 2 - 0.02), "legno_chiaro")
	return m


def lattina() -> Mesh:
	m = Mesh()
	m.prism_y((0, 0, 0), 0.035, 8, 0.0, 0.12, "acciaio")
	return m


def borsa_spesa() -> Mesh:
	"""Un sacchetto pieno di roba, annodato in cima."""
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.14, 0.0), (0.17, 0.12), (0.06, 0.26), (0.08, 0.32), (0.0, 0.32)], 6, "bianco")
	return m


def calamaio() -> Mesh:
	m = Mesh()
	m.prism_y((0, 0, 0), 0.028, 6, 0.0, 0.045, "nero")
	return m


def bandierina() -> Mesh:
	"""La bandierina tricolore da scrivania, col suo piedino."""
	m = Mesh()
	m.prism_y((0, 0, 0), 0.045, 8, 0.0, 0.015, "legno_scuro")
	m.prism_y((0, 0, 0), 0.008, 6, 0.015, 0.33, "ottone")
	for k, c in enumerate(("verde_scuri", "bianco", "geranio")):
		m.box((-0.005, 0.18, 0.006 + k * 0.06), (0.005, 0.31, 0.066 + k * 0.06), c)
	return m


def vaso_lavanda() -> Mesh:
	"""Vaso di terracotta con la lavanda."""
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.12, 0.0), (0.15, 0.25), (0.0, 0.25)], 6, "cotto")
	m.prism_y((0, 0, 0), 0.12, 5, 0.25, 0.45, "uva")
	return m


def cassa_munizioni() -> Mesh:
	"""Cassa militare verde con la fascia gialla."""
	m = Mesh()
	s = 0.6
	m.box((-s / 2, 0.0, -0.27), (s / 2, 0.57, 0.27), "verde_scuri")
	m.box((-s / 2 - 0.01, 0.24, -0.28), (s / 2 + 0.01, 0.3, 0.28), "giallo")
	return m


def bidone() -> Mesh:
	"""Bidone di lamiera rosso con il cerchio di ferro."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.3, 0.3, 0.0, 0.9, 8, "rosso_scuri")
	m.frustum((0, 0, 0), 0.31, 0.31, 0.3, 0.34, 8, "ferro")
	return m


def carriola() -> Mesh:
	"""Carriola: la vasca di ferro, la ruota davanti (−Z), i due manici e le gambe."""
	m = Mesh()
	base = [(-0.2, 0.28, -0.3), (0.2, 0.28, -0.3), (0.2, 0.28, 0.25), (-0.2, 0.28, 0.25)]
	cima = [(-0.32, 0.55, -0.48), (0.32, 0.55, -0.48), (0.32, 0.55, 0.35), (-0.32, 0.55, 0.35)]
	esaedro(m, base, cima, by_normal("acciaio_scuro", "ferro"))
	ruota = Mesh()
	ruota.frustum((0, 0, 0), 0.17, 0.17, -0.03, 0.03, 10, "nero")
	for pts, name in ruota.faces:
		m.faces.append(([(p[1], 0.17 + p[0], -0.5 + p[2]) for p in pts], name))
	for sx in (-1, 1):
		m.box((sx * 0.22 - 0.02, 0.24, -0.45), (sx * 0.22 + 0.02, 0.28, 0.75), "legno")
		m.box((sx * 0.22 - 0.02, 0.0, 0.2), (sx * 0.22 + 0.02, 0.24, 0.24), "ferro")
	return m


def corda() -> Mesh:
	"""Un rotolo di corda di canapa."""
	m = Mesh()
	m.frustum((0, 0, 0), 0.12, 0.12, 0.0, 0.08, 8, "fieno")
	m.prism_y((0, 0, 0), 0.05, 6, 0.0, 0.082, "legno_scuro")
	return m


def campanaccio() -> Mesh:
	"""Il campanaccio di ottone con la cinghia (origine in cima, dove si appende)."""
	m = Mesh()
	m.lathe([(0.0, -0.14), (0.08, -0.14), (0.06, 0.0), (0.0, 0.0)], 6, "ottone")
	m.box((-0.012, 0.0, -0.03), (0.012, 0.04, 0.03), "legno_scuro")
	return m


# --- Catalogo -------------------------------------------------------------------------------
@dataclass
class Item:
	id: str
	name: str
	category: str  # cibo | mobile | attrezzo | arma_bianca | arma_da_fuoco | esplosivo | munizioni | sostanza
	weight: float
	model: object
	weapon: dict = field(default_factory=dict)
	glb: str = ""  # modello condiviso (es. tutte le lettere usano "lettera"); vuoto = id
	carry: str = ""  # "ingombrante" = non entra in tasca, si sposta afferrandolo (GrabRules)
	seat: bool = False  # ci si siede sopra (un Seat figlio, per gli abitanti)


# Hanno il filo o la punta: un colpo può uccidere (CombatRules.is_lethal); il resto lascia a terra.
# Quanto para ognuna tenendola davanti (BlockRules); le altre 0,6.
PARATA = {"coltello": 0.45, "cacciavite": 0.25, "secchio": 0.4, "rastrello": 0.5, "sega": 0.4, "falcetto": 0.45,
	"martello": 0.5, "chiave_inglese": 0.5, "accetta": 0.65, "roncola": 0.6, "randello": 0.75, "pala": 0.75, "forcone": 0.7,
	"piccone": 0.65, "machete": 0.72, "katana": 0.85, "spada": 0.9}
# servono due mani: con un braccio ferito non si tengono (modalità Survival)
DUE_MANI = {"ak47", "fucile", "fucile_cecchino", "lanciamissili", "forcone", "pala", "piccone", "rastrello", "spada", "katana"}
LAME = {"sega", "forcone", "cacciavite", "coltello", "accetta", "roncola", "piccone", "falcetto", "machete", "katana", "spada"}


# Tacche di mira delle armi senza cannocchiale: il punto della tacca dietro (coordinate del
# modello; la linea di mira va dritta verso −Z, parallela alla canna) e a che distanza
# dall'occhio sta mirando (PlayerHands la porta al centro della vista).
TACCHE = {
	"pistola": ((0.0, 0.05, 0.017), 0.26),
	"ak47": ((0.0, 0.066, -0.189), 0.3),
	"fucile": ((0.0, 0.042, -0.03), 0.2),
	"lanciamissili": ((-0.07, 0.11, 0.02), 0.16),
}


def melee(damage: float, reach: float, interval: float, impulse: float = 4.0, sweep: float = 0.0, windup: float = 0.12, head: float = 2.0) -> dict:
	return {"kind": "corpo_a_corpo", "damage": damage, "reach": reach, "fire_interval": interval, "impulse": impulse,
		"sweep_deg": sweep, "windup": windup, "head_factor": head}


CATALOGO = [
	Item("mela", "Mela", "cibo", 0.2, mela),
	Item("pera", "Pera", "cibo", 0.2, pera),
	Item("uva", "Grappolo d'uva", "cibo", 0.3, uva),
	Item("patata", "Patata", "cibo", 0.2, patata),
	Item("carota", "Carota", "cibo", 0.1, carota),
	Item("cipolla", "Cipolla", "cibo", 0.15, cipolla),
	Item("cavolo", "Cavolo", "cibo", 1.0, cavolo),
	Item("zucca", "Zucca", "cibo", 4.0, zucca),
	Item("pomodoro", "Pomodoro", "cibo", 0.12, pomodoro),
	Item("pane", "Pagnotta", "cibo", 0.4, pane),
	Item("formaggio", "Toma", "cibo", 0.3, formaggio),
	# la ricompensa della missione dei porcini (data/missioni/porcini_toni.tres)
	Item("toma_margaro", "Toma del margaro", "cibo", 1.8, toma_intera),
	Item("salame", "Salame", "cibo", 0.3, salame),
	Item("minestra", "Scodella di minestra", "cibo", 0.5, minestra),
	Item("vino", "Bottiglia di vino", "cibo", 1.0, vino),
	Item("latte", "Bottiglia di latte", "cibo", 1.0, latte),
	Item("borraccia", "Borraccia d'acqua", "cibo", 0.8, borraccia),
	# Sostanze (scheda 16): cosa fanno lo dice sim/substances/substance_rules.gd
	Item("grappa", "Grappa clandestina", "sostanza", 0.5, grappa),
	Item("sigaretta", "Sigaretta", "sostanza", 0.01, sigaretta),
	Item("trinciato", "Busta di trinciato", "sostanza", 0.05, trinciato),
	Item("pipa", "Pipa", "attrezzo", 0.08, pipa),
	# Medicine (sim/health/first_aid.gd): si usano su di sé col clic
	Item("bende", "Bende", "medicina", 0.1, bende),
	Item("stecca", "Stecca", "medicina", 0.4, stecca),
	Item("torcia", "Torcia elettrica", "attrezzo", 0.35, torcia),
	Item("fiaccola", "Fiaccola", "attrezzo", 0.5, fiaccola),
	Item("lanterna", "Lanterna a olio", "attrezzo", 0.8, lanterna),
	Item("sella", "Sella", "attrezzo", 7.0, sella),
	Item("canna", "Canna", "sostanza", 0.01, canna),
	Item("cime_canapa", "Cime di canapa", "sostanza", 0.03, cime_canapa),
	Item("cocaina", "Bustina di cocaina", "sostanza", 0.01, cocaina),
	Item("metanfetamina", "Bustina di metanfetamina", "sostanza", 0.01, metanfetamina),
	Item("martello", "Martello", "attrezzo", 0.6, martello, melee(15, 1.6, 0.6)),
	Item("sega", "Sega", "attrezzo", 0.7, sega, melee(8, 1.7, 0.7)),
	Item("pala", "Pala", "attrezzo", 2.0, pala, melee(14, 2.2, 0.9, 7)),
	Item("rastrello", "Rastrello", "attrezzo", 1.2, rastrello, melee(6, 2.3, 0.8)),
	Item("forcone", "Forcone", "attrezzo", 1.6, forcone, melee(18, 2.4, 0.9)),
	Item("cacciavite", "Cacciavite", "attrezzo", 0.15, cacciavite, melee(6, 1.4, 0.4)),
	Item("chiave_inglese", "Chiave inglese", "attrezzo", 0.5, chiave_inglese, melee(12, 1.5, 0.55)),
	Item("secchio", "Secchio", "attrezzo", 1.0, secchio, melee(5, 1.5, 0.8)),
	Item("coltello", "Coltello", "arma_bianca", 0.2, coltello, melee(20, 1.5, 0.4, 2)),
	Item("accetta", "Accetta", "arma_bianca", 0.9, accetta, melee(30, 1.7, 0.75, 5)),
	Item("roncola", "Roncola", "arma_bianca", 0.7, roncola, melee(26, 1.7, 0.6, 4)),
	Item("randello", "Randello", "arma_bianca", 1.0, randello, melee(18, 1.9, 0.7, 8)),
	Item("piccone", "Piccone", "arma_bianca", 2.5, piccone, melee(35, 2.0, 1.1, 9)),
	Item("falcetto", "Falcetto", "arma_bianca", 0.4, falcetto, melee(22, 1.6, 0.5, 2)),
	Item("machete", "Machete", "arma_bianca", 0.8, machete, melee(32, 1.9, 0.6, 5, sweep=25, windup=0.14)),
	Item("katana", "Katana", "arma_bianca", 1.1, katana, melee(45, 2.2, 0.55, 4, sweep=40, windup=0.12, head=2.5)),
	Item("spada", "Spada", "arma_bianca", 1.4, spada, melee(50, 2.3, 0.85, 8, sweep=35, windup=0.22)),
	# Armi da fuoco: ognuna ha un suo carattere (vedi docs/schede/02_ostilita_combattimento.md).
	Item("pistola", "Pistola", "arma_da_fuoco", 0.9, pistola, {
		"kind": "fuoco", "damage": 34, "fire_interval": 0.22, "magazine_size": 8, "reload_time": 1.4,
		"pellets": 1, "spread_deg": 1.6, "range_m": 60, "impulse": 6, "ammo_id": "scatola_proiettili",
		"start_reserve": 16, "recoil_deg": 4.0, "aim_fov": 60, "aim_spread_factor": 0.4, "move_spread_deg": 1.5,
		"noise_radius": 70,
	}),
	Item("fucile", "Fucile da caccia", "arma_da_fuoco", 3.2, fucile, {
		"kind": "fuoco", "damage": 12, "fire_interval": 0.35, "magazine_size": 2, "reload_time": 2.2,
		"pellets": 9, "spread_deg": 3.5, "range_m": 45, "impulse": 3, "ammo_id": "scatola_cartucce",
		"start_reserve": 10, "recoil_deg": 9.0, "aim_fov": 62, "aim_spread_factor": 0.75, "move_spread_deg": 1.0,
		"noise_radius": 90, "head_factor": 1.5,
	}),
	Item("fucile_cecchino", "Fucile da cecchino", "arma_da_fuoco", 6.0, fucile_cecchino, {
		"kind": "fuoco", "damage": 95, "fire_interval": 1.3, "magazine_size": 5, "reload_time": 2.8,
		"pellets": 1, "spread_deg": 7.0, "range_m": 400, "impulse": 10, "ammo_id": "scatola_cecchino",
		"start_reserve": 10, "recoil_deg": 11.0, "aim_fov": 14, "aim_spread_factor": 0.0, "move_spread_deg": 6.0,
		"scope": True, "noise_radius": 160, "head_factor": 4.0,
	}),
	Item("ak47", "AK-47", "arma_da_fuoco", 3.9, ak47, {
		"kind": "fuoco", "damage": 24, "fire_interval": 0.1, "magazine_size": 30, "reload_time": 2.3,
		"pellets": 1, "spread_deg": 3.0, "range_m": 150, "impulse": 4, "ammo_id": "scatola_7_62",
		"start_reserve": 60, "recoil_deg": 1.8, "aim_fov": 55, "aim_spread_factor": 0.35, "move_spread_deg": 3.0,
		"automatic": True, "noise_radius": 110,
	}),
	Item("lanciamissili", "Lanciamissili", "arma_da_fuoco", 7.0, lanciamissili, {
		"kind": "fuoco", "damage": 0, "fire_interval": 1.0, "magazine_size": 1, "reload_time": 3.2,
		"pellets": 1, "spread_deg": 1.5, "range_m": 300, "impulse": 0, "ammo_id": "razzo",
		"start_reserve": 2, "recoil_deg": 7.0, "aim_fov": 50, "aim_spread_factor": 0.3, "move_spread_deg": 3.0,
		"projectile": "razzo", "projectile_speed": 38, "blast_radius": 6.5, "blast_damage": 170, "noise_radius": 250,
	}),
	Item("granata", "Granata", "esplosivo", 0.4, granata, {
		"kind": "lancio", "damage": 0, "fire_interval": 0.9, "impulse": 0, "projectile": "granata",
		"projectile_speed": 15, "blast_radius": 7.0, "blast_damage": 140, "fuse": 2.8, "noise_radius": 220,
	}),
	# giochi (Interests): il tag del tema li lega a chi ha quel gioco tra i gusti
	Item("mazzo_carte", "Mazzo di carte", "gioco", 0.1, mazzo_carte),
	Item("scacchiera", "Scacchiera", "gioco", 1.2, scacchiera),
	Item("dama", "Dama", "gioco", 1.0, dama),
	Item("bocce", "Bocce", "gioco", 4.0, bocce),
	Item("tombola", "Tombola", "gioco", 0.6, tombola),
	# mobili e cose ingombranti: si spostano tenendo premuto E, non si mettono in tasca
	Item("sedia", "Sedia", "mobile", 4.0, sedia, carry="ingombrante", seat=True),
	Item("sgabello", "Sgabello", "mobile", 2.0, sgabello, carry="ingombrante", seat=True),
	Item("cassa", "Cassa di legno", "mobile", 6.0, cassa, carry="ingombrante"),
	Item("ceppo", "Ceppo", "mobile", 30.0, ceppo, carry="ingombrante"),
	Item("damigiana", "Damigiana", "mobile", 18.0, damigiana, carry="ingombrante"),
	Item("sacco", "Sacco di farina", "mobile", 25.0, sacco, carry="ingombrante"),
	Item("sacco_lettere", "Sacco di lettere", "ricordo", 1.5, sacco_piccolo),
	Item("sacco_miniera", "Sacco della miniera", "ricordo", 1.5, sacco_piccolo),
	Item("scatola_proiettili", "Scatola di proiettili", "munizioni", 0.3, scatola_proiettili),
	Item("scatola_cartucce", "Scatola di cartucce", "munizioni", 0.5, scatola_cartucce),
	Item("scatola_7_62", "Caricatori 7,62", "munizioni", 0.9, scatola_7_62),
	Item("scatola_cecchino", "Cartucce da cecchino", "munizioni", 0.4, scatola_cecchino),
	Item("razzo", "Razzo", "munizioni", 2.2, razzo),
	# Materiali per i lavori della casa della zia (scheda 21): si consumano nei lavori
	Item("asse", "Asse di legno", "materiale", 2.0, asse),
	Item("chiodi", "Scatola di chiodi", "materiale", 0.3, chiodi),
	Item("pioda", "Pioda", "materiale", 4.0, pioda),
	Item("vetro", "Lastra di vetro", "materiale", 1.0, vetro),
	Item("mastice", "Barattolo di mastice", "materiale", 0.4, mastice),
	Item("cardine", "Cardine", "materiale", 0.2, cardine),
	Item("tubo_stufa", "Tubo da stufa", "materiale", 1.5, tubo_stufa),
	Item("mattone", "Mattone refrattario", "materiale", 2.0, mattone),
	Item("calce", "Sacchetto di calce", "materiale", 2.0, calce),
	Item("tubo", "Tubo dell'acqua", "materiale", 1.5, tubo),
	Item("guarnizione", "Guarnizione", "materiale", 0.05, guarnizione),
	Item("rubinetto", "Rubinetto d'ottone", "materiale", 0.5, rubinetto),
	Item("paglia", "Fascio di paglia", "materiale", 1.0, paglia),
	Item("tela", "Telo di sacco", "materiale", 0.5, tela),
	# Le cose di casa e di bottega: prima erano disegnate nei modelli delle case, ora si prendono
	Item("pentola", "Pentola di rame", "casalingo", 1.5, pentola),
	Item("piatto", "Piatto", "casalingo", 0.3, piatto),
	Item("scodella", "Scodella", "casalingo", 0.3, scodella),
	Item("bicchiere", "Bicchiere di vino", "casalingo", 0.2, bicchiere),
	Item("brocca", "Brocca", "casalingo", 0.6, brocca),
	Item("candela", "Candela", "casalingo", 0.15, candela),
	Item("accendino", "Accendino", "casalingo", 0.05, accendino),
	Item("fiammiferi", "Scatola di fiammiferi", "casalingo", 0.02, fiammiferi),
	Item("pietra_focaia", "Pietra focaia", "casalingo", 0.12, pietra_focaia),
	Item("vaso_caramelle", "Vaso di caramelle", "casalingo", 0.9, vaso_caramelle),
	Item("libro", "Libro", "libro", 0.4, libro),
	Item("libro_vecchio", "Libro vecchio", "libro", 0.5, libro_vecchio),
	Item("quaderno", "Quaderno", "libro", 0.1, quaderno),
	Item("breviario", "Breviario", "libro", 0.3, breviario_chiuso),
	Item("ricettario", "Ricettario", "libro", 0.1, ricettario),
	Item("fogli", "Fogli e pratiche", "libro", 0.2, fogli),
	Item("bilancia", "Bilancia da banco", "attrezzo", 4.0, bilancia),
	Item("registratore_cassa", "Registratore di cassa", "attrezzo", 12.0, registratore_cassa),
	Item("macchina_scrivere", "Macchina da scrivere", "attrezzo", 6.0, macchina_scrivere),
	Item("timbro", "Timbro del comune", "attrezzo", 0.2, timbro),
	Item("tampone", "Tampone per timbri", "attrezzo", 0.15, tampone),
	Item("stetoscopio", "Stetoscopio", "attrezzo", 0.2, stetoscopio),
	Item("gesso", "Gesso", "attrezzo", 0.02, gesso),
	Item("penna", "Penna rossa", "attrezzo", 0.02, penna),
	Item("annaffiatoio", "Annaffiatoio", "attrezzo", 1.0, annaffiatoio),
	Item("zappa", "Zappa", "attrezzo", 1.4, zappa),
	Item("corda", "Rotolo di corda", "attrezzo", 1.0, corda),
	Item("campanaccio", "Campanaccio", "attrezzo", 0.6, campanaccio),
	Item("cassetta", "Cassetta della frutta", "mobile", 3.0, cassetta, carry="ingombrante"),
	Item("lattina", "Lattina", "casalingo", 0.3, lattina),
	Item("borsa_spesa", "Sacchetto di Bill", "casalingo", 1.0, borsa_spesa),
	Item("calamaio", "Calamaio", "casalingo", 0.1, calamaio),
	Item("bandierina", "Bandierina", "casalingo", 0.2, bandierina),
	Item("vaso_lavanda", "Vaso di lavanda", "casalingo", 2.5, vaso_lavanda),
	Item("cassa_munizioni", "Cassa militare", "mobile", 22.0, cassa_munizioni, carry="ingombrante"),
	Item("bidone", "Bidone", "mobile", 18.0, bidone, carry="ingombrante"),
	Item("carriola", "Carriola", "mobile", 14.0, carriola, carry="ingombrante"),
	Item("portatile", "Computer portatile", "oggetto", 2.0, portatile),
	Item("macchina_fotografica", "Macchina fotografica", "oggetto", 0.8, macchina_fotografica),
	Item("treppiede", "Treppiede", "attrezzo", 2.0, treppiede),
	Item("ritratto", "Ritratto del presidente", "casalingo", 2.0, ritratto),
	Item("carta_geografica", "Carta d'Italia", "casalingo", 1.5, carta_geografica),
	Item("tabella_vista", "Tabella per la vista", "casalingo", 0.8, tabella_vista),
	Item("specchio", "Specchio", "casalingo", 2.0, specchio),
	Item("asciugamano", "Asciugamano", "casalingo", 0.3, asciugamano),
	Item("giornale", "Fogli di giornale", "casalingo", 0.1, giornale),
	Item("statuina_omino", "Omino di legno", "casalingo", 0.2, statuina_omino),
	Item("statuina_capra", "Capretta di legno", "casalingo", 0.2, statuina_capra),
	Item("vaso_geranio", "Vaso di gerani", "casalingo", 1.2, vaso_geranio),
	Item("botte", "Botte di vino", "mobile", 38.0, botte, carry="ingombrante"),
	Item("balla_fieno", "Balla di fieno", "mobile", 16.0, balla_fieno, carry="ingombrante"),
	Item("bicicletta", "Bicicletta", "mobile", 14.0, bicicletta, carry="ingombrante"),
]
# Carte e ricordi chiusi nei contenitori delle case (vedi CONTENUTI in genera_paese.py).
RICORDI = [
	# Ernesto
	("lettera_ines", "Lettera mai spedita", "lettera", "Datata novembre 1974: \"Cara Ines, non posso dirti cosa è successo laggiù. Ho fatto quello che dovevo.\" Il resto è cancellato a penna, con forza."),
	("foto_squadra_1974", "Fotografia della squadra", "fotografia", "Sei minatori davanti all'imbocco, estate 1974. Uno dei volti è stato grattato via con un'unghia."),
	("rotolo_banconote", "Rotolo di banconote", "banconote", "Banconote vecchie strette da un elastico. Troppi soldi per una pensione da minatore."),
	# Rosa
	("lettere_altrui", "Lettere degli altri", "lettera", "Lettere indirizzate a mezzo paese, aperte col vapore e richiuse con cura."),
	("offerta_societa", "Lettera della società", "lettera", "Carta intestata Alpi Turismo S.r.l.: un'offerta per l'osteria \"e per i terreni dell'ex miniera\". Firmata, ma non ancora spedita."),
	("cassa_osteria", "Cassa dell'osteria", "banconote", "Pochi spiccioli e un biglietto: \"debiti: vino, luce, Ottavio (formaggio)\"."),
	# Don Livio
	("diario_parroco", "Diario del parroco", "diario", "\"Ho pregato anche stanotte. Nessuno ha risposto. La campana invece ha suonato alle tre, e io ero qui, sveglio.\""),
	("foto_seminario", "Fotografia del seminario", "fotografia", "Seminaristi in fila, 1978. Un giovane Don Livio è l'unico che non sorride."),
	("busta_offerte", "Busta delle offerte", "lettera", "Le offerte di tre domeniche. Ne manca una parte, e c'è un biglietto: \"restituirò\"."),
	# Giulia
	("taccuino_giulia", "Taccuino di Giulia", "diario", "Appunti fitti: i nomi dei minatori del 1974, orari, e una riga sottolineata due volte: \"chi era il caposquadra?\""),
	("foto_nonno", "Fotografia del nonno", "fotografia", "Un minatore giovane con il casco in mano. Dietro, a matita: \"Papà, 1973\"."),
	("lettera_licenziamento", "Lettera da Milano", "lettera", "\"Siamo spiacenti di comunicarle la cessazione del rapporto di lavoro.\" Spiegazzata e poi stirata con la mano."),
	# le scene scritte a mano (docs/storia/scene.md): nascono quando qualcuno te le dà
	("poesia_michele", "Poesia di Michele", "lettera", "A matita, piccola e diritta: \"Sei arrivato con la corriera delle sei / che non porta mai nessuno. / La zia aveva le tende gialle. / Le hai lasciate. / Hai fatto bene.\""),
	("lettera_don_livio", "Foglio piegato in quattro", "lettera", "\"Cara Giuseppina, oggi ha pesato le mele con una cura che io non metto neanche nell'Eucaristia...\" Non è firmato. Profuma di incenso."),
	("diploma_onorario", "Diploma di cittadino onorario", "lettera", "\"Il Comune di Pianvecchio conferisce la cittadinanza onoraria.\" Firma del sindaco, e un timbro tondo che sa un po' di patata."),
	# il Comune (scheda 17): lo fa il sindaco in municipio, non sta in nessun contenitore
	("patentino_funghi", "Patentino per i funghi", "lettera", "Comune di Pianvecchio. Autorizzazione alla raccolta dei funghi epigei, valida un anno. Timbro, firma e una macchia di caffè."),
	# la biblioteca del municipio: senza, il giocatore non riconosce i funghi (MushroomLore)
	("guida_funghi", "Guida ai funghi", "diario", "\"Funghi delle Alpi occidentali\", edizione 1983, col timbro della Biblioteca comunale. Disegni a colori, e un teschietto a matita accanto a quelli velenosi. A sfogliarla, i funghi hanno un nome."),
	# Ottavio
	("foto_ginevra", "Fotografia di Ginevra", "fotografia", "Una capra in posa, con un fiocco rosso. Dietro: \"Ginevra, che sa le cose\"."),
	("barattolo_monete", "Barattolo di monete", "barattolo", "Pieno di monete. Sul coperchio: \"per il veterinario di Ginevra\"."),
	# la casa della zia (il giocatore)
	("lettera_zia", "Lettera della zia", "lettera", "\"Se leggi questa lettera la casa è tua. Aggiustala piano piano, e non dare retta a quello che dicono della miniera.\""),
]

# Descrizione e tag in più (oltre alla categoria) di ogni oggetto, per data/items/<id>.tres.
DESCRIZIONI = {
	"asse": ("Un'asse di larice segata dritta, lunga un metro. Profuma ancora di resina.", ("legno",)),
	"chiodi": ("Una scatola di chiodi da carpentiere. Qualcuno è già storto.", ("ferramenta",)),
	"pioda": ("Una lastra di pietra grigia per il tetto. Pesa, e taglia le dita.", ("pietra",)),
	"vetro": ("Una lastra di vetro da finestra. Meglio non correre.", ("ferramenta",)),
	"mastice": ("Stucco da vetraio in barattolo: tiene il vetro nel telaio e il vento fuori.", ("ferramenta",)),
	"cardine": ("Un cardine di ferro battuto, per scuri e porte.", ("ferramenta",)),
	"tubo_stufa": ("Un pezzo di canna fumaria di lamiera. Dentro è nero di fuliggine.", ("ferramenta",)),
	"mattone": ("Un mattone refrattario, di quelli che reggono il fuoco.", ("pietra",)),
	"calce": ("Un sacchetto di calce. Si impasta con l'acqua e tiene insieme mezza valle.", ("pietra",)),
	"tubo": ("Un tubo zincato per l'acqua, filettato ai due capi.", ("ferramenta",)),
	"guarnizione": ("Un anello di gomma. Costa niente e senza gocciola tutto.", ("ferramenta",)),
	"rubinetto": ("Un rubinetto d'ottone nuovo, che si apre con due dita.", ("ferramenta",)),
	"paglia": ("Un fascio di paglia asciutta, legato con lo spago.", ("fieno",)),
	"tela": ("Un telo di sacco robusto, piegato in quattro.", ("stoffa",)),
	"bende": ("Un rotolo di garza pulita. Ferma il sangue di una ferita.", ()),
	"stecca": ("Due assicelle e due fasce: tengono ferma una gamba o un braccio rotti, quanto basta per tornare in piedi.", ()),
	"mela": ("Una mela rossa, un po' acerba.", ("frutta",)),
	"pera": ("Una pera gialla, dolce e un po' farinosa.", ("frutta",)),
	"uva": ("Un grappolo d'uva nera, dell'ultima vendemmia.", ("frutta",)),
	"patata": ("Una patata di montagna, ancora sporca di terra.", ("verdura",)),
	"carota": ("Una carota dell'orto, con il ciuffo.", ("verdura",)),
	"cipolla": ("Una cipolla dorata. Fa piangere.", ("verdura",)),
	"cavolo": ("Un cavolo verza, pesante e fresco.", ("verdura",)),
	"zucca": ("Una zucca arancione. Pesa parecchio.", ("verdura",)),
	"pomodoro": ("Un pomodoro maturo, l'ultimo della stagione.", ("verdura",)),
	"pane": ("Una pagnotta di segale, con la crosta dura. Dura una settimana.", ("pane",)),
	"formaggio": ("Uno spicchio di toma d'alpeggio. Sa di stalla, nel senso buono.", ("formaggio",)),
	"toma_margaro": ("Una forma intera di toma, quaranta giorni nella cantina della baita di Tóni. Crosta grigia, pasta che sa di erba alta e di capra.", ("formaggio",)),
	"salame": ("Un salame stagionato in cantina.", ("salume",)),
	"minestra": ("Minestra di verdure e orzo, ancora tiepida.", ("piatto",)),
	"vino": ("Rosso della casa. L'etichetta è scritta a mano.", ("bevanda", "vino")),
	"latte": ("Latte di capra munto stamattina.", ("bevanda", "latte")),
	"borraccia": ("Una borraccia militare piena d'acqua della fontana.", ("bevanda", "acqua_da_bere")),
	"grappa": ("Senza etichetta, tappo di sughero. Odora di cantina e di guai. Alla seconda il mondo si capovolge.", ("bevanda", "alcolico", "da_bere")),
	"sigaretta": ("Una sigaretta col filtro arancione.", ("tabacco", "da_fumare")),
	"trinciato": ("Trinciato forte da pipa. Senza la pipa non serve a niente.", ("tabacco", "da_fumare")),
	"pipa": ("Una pipa di radica, consumata dai denti.", ()),
	"sella": ("Una sella di cuoio vecchio, con la coperta rossa. Serve un cavallo.", ("sella",)),
	"torcia": ("Una torcia elettrica a pile. Tienila nella mano sinistra (F) e hai luce e mani libere.", ("luce",)),
	"lanterna": ("Una lanterna a olio col vetro affumicato. Tienila in mano e fa una luce calda e ferma.", ("lanterna",)),
	"fiaccola": ("Un bastone con la testa di stracci e pece. Si accende con una fiamma o avvicinandola a una stufa accesa, e brucia circa un'ora.", ("fiaccola",)),
	"mazzo_carte": ("Carte piacentine, un po' unte agli angoli. Per la briscola, la scopa e il tresette.", ("carte",)),
	"scacchiera": ("Una scacchiera di legno con i pezzi. Manca un alfiere, sostituito da un tappo.", ("scacchi",)),
	"dama": ("Una damiera con le pedine rosse e nere.", ("dama",)),
	"bocce": ("Quattro bocce e il pallino nella loro cassetta. Pesano.", ("bocce",)),
	"tombola": ("Il cartellone, le cartelle e il sacchetto con i novanta numeri.", ("tombola",)),
	"canna": ("Già rollata, a cono. Profuma di prato e di guai.", ("droga", "da_fumare")),
	"cime_canapa": ("Cime seccate di canapa. Si fumano nella pipa.", ("droga", "da_fumare")),
	"cocaina": ("Polvere bianca in una bustina. Fa correre, e il cuore ancora di più.", ("droga", "da_tirare")),
	"metanfetamina": ("Cristalli azzurrini in una bustina. Velocissimi, e ti mangiano vivo.", ("droga", "da_tirare")),
	"martello": ("Un martello da carpentiere.", ("arma",)),
	"sega": ("Una sega a mano per la legna.", ("arma",)),
	"pala": ("Una pala con il manico consumato.", ("arma",)),
	"rastrello": ("Un rastrello di legno per il fieno.", ("arma",)),
	"forcone": ("Un forcone a quattro denti, da stalla.", ("arma",)),
	"cacciavite": ("Un cacciavite col manico rosso.", ("arma",)),
	"chiave_inglese": ("Una chiave inglese regolabile.", ("arma",)),
	"secchio": ("Un secchio di latta.", ("arma",)),
	"coltello": ("Un coltello da cucina, ben affilato.", ("arma",)),
	"accetta": ("Un'accetta per spaccare la legna.", ("arma",)),
	"roncola": ("Il pennato di montagna, per i rovi e i rami.", ("arma",)),
	"randello": ("Un bastone nodoso.", ("arma",)),
	"piccone": ("Un piccone da minatore. Sul manico qualcuno ha inciso delle tacche.", ("arma",)),
	"falcetto": ("Un falcetto per l'erba.", ("arma",)),
	"pistola": ("Una pistola semiautomatica da otto colpi.", ("arma",)),
	"fucile": ("Una doppietta da caccia. Due colpi, poi bisogna ricaricare.", ("arma",)),
	"machete": ("Un machete dalla lama larga. Apre la strada nei rovi, e non solo.", ("arma",)),
	"katana": ("Una katana. Chissà come è arrivata fin quassù.", ("arma",)),
	"spada": ("Una spada dritta a due fili, pesante. Colpisce largo.", ("arma",)),
	"fucile_cecchino": ("Un fucile a otturatore con il cannocchiale. Tasto destro per guardarci dentro.", ("arma",)),
	"ak47": ("Un fucile d'assalto. Tieni premuto per sparare a raffica.", ("arma",)),
	"lanciamissili": ("Un tubo lanciarazzi. Un colpo, poi bisogna ricaricare.", ("arma",)),
	"granata": ("Una granata a mano. Si lancia: scoppia dopo tre secondi.", ("arma", "arma_da_fuoco")),
	"sedia": ("Una sedia di legno con il fondo di paglia. Scricchiola ma tiene.", ()),
	"sgabello": ("Uno sgabello a tre gambe. Non traballa mai, nemmeno sui pavimenti storti.", ()),
	"cassa": ("Una cassa di legno a doghe. Buona per le mele, per la legna, per salirci sopra.", ()),
	"ceppo": ("Un ceppo largo e segnato dai colpi: ci si spacca la legna sopra.", ()),
	"damigiana": ("Una damigiana di vino nella sua veste di paglia. Pesa come un bambino.", ()),
	"sacco": ("Un sacco di farina da venticinque chili. Portarlo è un lavoro.", ()),
	"sacco_lettere": ("Tre anni di posta per la baita del margaro. Le buste in fondo sono ingiallite. Nessuna è stata aperta.", ("carta",)),
	"sacco_miniera": ("Pesa, sa di pino e di qualcosa che punge il naso. Va in cantina da Ernesto. Meglio non farselo trovare addosso.", ("droga",)),
	"scatola_7_62": ("Due caricatori da trenta colpi per l'AK-47.", ()),
	"scatola_cecchino": ("Una scatola di cartucce per il fucile da cecchino.", ()),
	"razzo": ("Un razzo per il lanciamissili.", ()),
	"scatola_proiettili": ("Una scatola di proiettili per pistola.", ()),
	"scatola_cartucce": ("Una scatola di cartucce da caccia.", ()),
	"pentola": ("Una pentola di rame col coperchio, annerita sotto dal fuoco.", ("cucina",)),
	"piatto": ("Un piatto bianco, con una sbeccatura sul bordo.", ("stoviglie",)),
	"scodella": ("Una scodella smaltata, per la minestra o il latte.", ("stoviglie",)),
	"bicchiere": ("Un bicchiere da osteria con un dito di rosso dentro.", ("stoviglie",)),
	"brocca": ("La brocca smaltata del lavabo. L'acqua dentro è fredda.", ("stoviglie",)),
	"candela": ("Una candela di cera sul suo piattino d'ottone. Si accende con L, se hai una fiamma, e dura una notte.", ("candela",)),
	"accendino": ("Un accendino a benzina, d'ottone. Accende candele e fiaccole.", ("accende",)),
	"fiammiferi": ("Una scatola da venti. Un fiammifero, una fiamma.", ("accende",)),
	"pietra_focaia": ("Selce e acciarino, come i nonni. Due colpi, una scintilla, e accende candele e fiaccole.", ("accende",)),
	"vaso_caramelle": ("Il vaso delle caramelle del negozio. I bambini lo guardano da sotto il banco.", ()),
	"libro": ("Un libro con la copertina rossa, gli angoli consumati.", ()),
	"libro_vecchio": ("Un libro vecchio, rilegato in pelle scura. Odora di cantina.", ()),
	"quaderno": ("Un quaderno a righe, pieno di compiti da correggere.", ("carta",)),
	"breviario": ("Il breviario di don Livio, col segnalibro rosso.", ("carta",)),
	"ricettario": ("Il blocchetto delle ricette del medico. Firmato in bianco, qualcuno.", ("carta",)),
	"fogli": ("Fogli, moduli e pratiche in una cartellina. Timbri dappertutto.", ("carta",)),
	"bilancia": ("Una bilancia da banco col piatto d'acciaio. Segna sempre un etto in più, dicono.", ()),
	"registratore_cassa": ("Il registratore di cassa d'ottone. Pesa come un vitello.", ()),
	"macchina_scrivere": ("Una macchina da scrivere nera, con un verbale a metà nel rullo.", ()),
	"timbro": ("Il timbro del comune di Pianvecchio. Con questo si fa quasi tutto.", ()),
	"tampone": ("Il tampone dell'inchiostro, viola e appiccicoso.", ()),
	"stetoscopio": ("Lo stetoscopio del medico, freddo come il ghiaccio.", ()),
	"gesso": ("Un gessetto bianco della lavagna.", ()),
	"penna": ("La penna rossa della maestra, quella degli errori.", ()),
	"annaffiatoio": ("Un annaffiatoio di latta, ammaccato.", ()),
	"zappa": ("Una zappa da orto, la lama lucida di terra.", ()),
	"corda": ("Un rotolo di corda di canapa, ruvida e forte.", ()),
	"campanaccio": ("Il campanaccio di una capra. Suona anche se lo guardi.", ()),
	"cassetta": ("Una cassetta bassa con la paglia sul fondo, per la frutta.", ()),
	"lattina": ("Una lattina di birra. Vuota, o quasi.", ()),
	"borsa_spesa": ("Un sacchetto annodato con dentro tutto quello che Bill possiede. Più o meno.", ()),
	"calamaio": ("Un calamaio con l'inchiostro secco. Nessuno lo usa dal dopoguerra.", ()),
	"bandierina": ("Il tricolore da scrivania del sindaco.", ()),
	"vaso_lavanda": ("Un vaso di lavanda. Profuma ancora.", ()),
	"cassa_munizioni": ("Una cassa militare inchiodata. Suona piena.", ()),
	"bidone": ("Un bidone di lamiera rosso. Vuoto, rimbomba.", ()),
	"carriola": ("Una carriola di ferro con la ruota che cigola.", ()),
	"portatile": ("Un computer portatile, l'unico del paese. Quassù prende poco.", ()),
	"macchina_fotografica": ("Una reflex nera con l'obiettivo graffiato.", ()),
	"treppiede": ("Un treppiede da fotografo, richiudibile. Una vite manca.", ()),
	"ritratto": ("Il presidente della Repubblica, in cornice. Sorride come chi non è mai salito fin quassù.", ()),
	"carta_geografica": ("La carta d'Italia della scuola. Pianvecchio ce l'hanno aggiunto a penna.", ()),
	"tabella_vista": ("Lettere sempre più piccole. L'ultima riga non l'ha mai letta nessuno.", ()),
	"specchio": ("Uno specchio macchiato, con la cornice di legno.", ()),
	"asciugamano": ("Un asciugamano ruvido con la riga rossa.", ("stoffa",)),
	"giornale": ("Fogli di giornale tagliati a misura. Le notizie sono dell'anno scorso.", ()),
	"statuina_omino": ("Un omino col cappello, intagliato nel larice.", ("legno",)),
	"statuina_capra": ("Una capretta intagliata nel larice. Le corna sono la parte difficile.", ("legno",)),
	"vaso_geranio": ("Un vasetto di gerani rossi.", ()),
	"botte": ("Una botte di vino. Piena non la smuovi, così a fatica sì.", ()),
	"balla_fieno": ("Una balla di fieno pressata. Pizzica dappertutto.", ()),
	"bicicletta": ("Una bicicletta da donna col cestino. In salita si spinge.", ()),
}
MODELLI_RICORDI = {"lettera": lettera, "fotografia": fotografia, "diario": diario, "banconote": banconote, "barattolo": barattolo}
for _id, _name, _glb, _desc in RICORDI:
	_peso = 0.3 if _glb in ("diario", "barattolo") else 0.05
	CATALOGO.append(Item(_id, _name, "ricordo", _peso, MODELLI_RICORDI[_glb], glb=_glb))
	DESCRIZIONI[_id] = (_desc, ("carta",) if _glb in ("lettera", "diario") else ("soldi",) if _glb in ("banconote", "barattolo") else ())

# Quanti colpi contiene una scatola di munizioni.
MUNIZIONI = {"scatola_proiettili": 16, "scatola_cartucce": 10, "scatola_7_62": 60, "scatola_cecchino": 10, "razzo": 1}


def _scene(item: Item, mesh: Mesh) -> str:
	mn, mx = mesh.bounds()
	size = [max(0.02, mx[i] - mn[i]) for i in range(3)]
	if item.seat:
		# sedie e sgabelli: la forma arriva fino alla seduta (lo schienale non la alza), così
		# il peso sta in basso e posati a terra non si ribaltano
		mx = (mx[0], min(mx[1], 0.47), mx[2])
		size[1] = mx[1] - mn[1]
	center = [(mx[i] + mn[i]) / 2 for i in range(3)]
	cls = "".join(w.capitalize() for w in item.id.split("_"))
	extra = f'metadata/munizioni = {MUNIZIONI[item.id]}\n' if item.id in MUNIZIONI else ""
	seat = ""
	if item.seat:
		# il posto a sedere va con la sedia (world/sedile.gd): il luogo lo dà la posizione
		seat = f'''
[node name="Posto" type="Marker3D" parent="."]
script = ExtResource("4_seat")
'''
	seat_res = '\n[ext_resource type="Script" path="res://world/sedile.gd" id="4_seat"]' if item.seat else ""
	return f'''[gd_scene load_steps={6 if item.seat else 5} format=3]

[ext_resource type="Script" path="res://world/items/pickup.gd" id="1_ogg"]
[ext_resource type="Resource" path="res://data/items/{item.id}.tres" id="2_def"]
[ext_resource type="PackedScene" path="res://assets/modelli/oggetti/{item.glb or item.id}.glb" id="3_mod"]{seat_res}

[sub_resource type="BoxShape3D" id="BoxShape3D_ogg"]
size = Vector3({size[0]:.4f}, {size[1]:.4f}, {size[2]:.4f})

[node name="{cls}" type="RigidBody3D"]
mass = {item.weight}
continuous_cd = true
script = ExtResource("1_ogg")
definition = ExtResource("2_def")
{extra}
[node name="Collisione" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {center[0]:.4f}, {center[1]:.4f}, {center[2]:.4f})
shape = SubResource("BoxShape3D_ogg")

[node name="Modello" parent="." instance=ExtResource("3_mod")]
{seat}'''


def volume_litri(mesh: Mesh) -> float:
	"""Volume della scatola che contiene il modello, in litri (ItemDefinition.volume): dice
	quanti ne stanno in una casella e se va in tasca (sim/items/item_size.gd, ItemSize)."""
	mn, mx = mesh.bounds()
	v = 1.0
	for i in range(3):
		v *= max(0.02, mx[i] - mn[i])
	return max(0.01, round(v * 1000.0, 2))


# Volumi scelti a mano (litri) dove la scatola del modello esagera (la zappa ha la lama di
# traverso, come la pala). La sella si porta a spalla,
# quindi sta in tasca (ItemSize.POCKET_LITRES) e non è "ingombrante".
VOLUME_FISSO = {"sella": 30.0, "zappa": 25.0, "carriola": 180.0,
	"botte": 300.0, "bicicletta": 200.0, "treppiede": 20.0}  # la botte è tonda, la bici è vuota, il treppiede si chiude


def _definition_tres(item: Item, mesh: Mesh) -> str:
	desc, extra_tags = DESCRIZIONI.get(item.id, ("", ()))
	desc = desc.replace('"', '\\"')
	tag_list = ", ".join(f'&"{t}"' for t in (item.category, *extra_tags))
	carry = f'carry = &"{item.carry}"\n' if item.carry else ""
	return f'''[gd_resource type="Resource" script_class="ItemDefinition" load_steps=2 format=3]

[ext_resource type="Script" path="res://sim/inventory/item_definition.gd" id="1_def"]

[resource]
script = ExtResource("1_def")
id = &"{item.id}"
display_name = "{item.name}"
description = "{desc}"
weight = {item.weight}
volume = {VOLUME_FISSO.get(item.id, volume_litri(mesh))}
scene_path = "res://assets/oggetti/{item.id}.tscn"
tags = Array[StringName]([{tag_list}])
{carry}'''


def _weapon_tres(item: Item) -> str:
	w = item.weapon
	lines = [
		'[gd_resource type="Resource" script_class="WeaponData" load_steps=2 format=3]',
		"",
		'[ext_resource type="Script" path="res://sim/items/weapon_data.gd" id="1_arma"]',
		"",
		"[resource]",
		'script = ExtResource("1_arma")',
		f'item_id = &"{item.id}"',
		f'kind = &"{w["kind"]}"',
		f'damage = {float(w["damage"])}',
		f'fire_interval = {float(w["fire_interval"])}',
		f'impulse = {float(w.get("impulse", 4.0))}',
	]
	for key in ("head_factor", "noise_radius"):
		if key in w:
			lines.append(f'{key} = {float(w[key])}')
	if item.id in DUE_MANI:
		lines.append('two_handed = true')
	if w["kind"] == "corpo_a_corpo":
		lines.append(f'reach = {float(w["reach"])}')
		lines.append(f'sweep_deg = {float(w.get("sweep_deg", 0.0))}')
		lines.append(f'windup = {float(w.get("windup", 0.12))}')
		if item.id in LAME:
			lines.append('edged = true')
		lines.append(f'block = {float(PARATA.get(item.id, 0.6))}')
	elif w["kind"] == "lancio":
		lines += [
			f'projectile = &"{w["projectile"]}"',
			f'projectile_speed = {float(w["projectile_speed"])}',
			f'blast_radius = {float(w["blast_radius"])}',
			f'blast_damage = {float(w["blast_damage"])}',
			f'fuse = {float(w["fuse"])}',
		]
	else:
		lines += [
			f'magazine_size = {w["magazine_size"]}',
			f'reload_time = {float(w["reload_time"])}',
			f'pellets = {w["pellets"]}',
			f'spread_deg = {float(w["spread_deg"])}',
			f'range_m = {float(w["range_m"])}',
			f'ammo_id = &"{w["ammo_id"]}"',
			f'start_reserve = {w["start_reserve"]}',
			f'recoil_deg = {float(w["recoil_deg"])}',
			f'automatic = {"true" if w.get("automatic") else "false"}',
			f'aim_fov = {float(w.get("aim_fov", 0.0))}',
			f'aim_spread_factor = {float(w.get("aim_spread_factor", 0.4))}',
			f'move_spread_deg = {float(w.get("move_spread_deg", 2.0))}',
			f'scope = {"true" if w.get("scope") else "false"}',
		]
		if item.id in TACCHE:
			(x, y, z), relief = TACCHE[item.id]
			lines += [f'iron_sight = Vector3({x}, {y}, {z})', f'sight_relief = {float(relief)}']
		if w.get("projectile"):
			lines += [
				f'projectile = &"{w["projectile"]}"',
				f'projectile_speed = {float(w["projectile_speed"])}',
				f'blast_radius = {float(w["blast_radius"])}',
				f'blast_damage = {float(w["blast_damage"])}',
			]
	return "\n".join(lines) + "\n"


def main() -> None:
	write_palette(Path(__file__).resolve().parents[2] / "assets" / "modelli" / "palette.png")
	for d in (OUT_GLB, OUT_SCN, OUT_ARMI, OUT_ITEMS):
		d.mkdir(parents=True, exist_ok=True)
	for item in CATALOGO:
		mesh = item.model()
		save_glb(OUT_GLB / f"{item.glb or item.id}.glb", [("Modello", mesh, True)], "../palette.png", a_filo=True)
		(OUT_SCN / f"{item.id}.tscn").write_text(_scene(item, mesh))
		(OUT_ITEMS / f"{item.id}.tres").write_text(_definition_tres(item, mesh))
		if item.weapon:
			(OUT_ARMI / f"{item.id}.tres").write_text(_weapon_tres(item))
		print(f"{item.id}: {mesh.triangle_count()} triangoli")
	OUT_ATTIVITA.mkdir(parents=True, exist_ok=True)
	for name, model in ATTIVITA.items():
		mesh = model()
		save_glb(OUT_ATTIVITA / f"{name}.glb", [("Modello", mesh, True)], "../palette.png", a_filo=True)
		print(f"attivita/{name}: {mesh.triangle_count()} triangoli")


if __name__ == "__main__":
	main()
