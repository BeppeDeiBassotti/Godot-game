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

from lowpoly import Mesh, by_normal, save_glb, write_palette  # noqa: E402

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


def cil_z(m: Mesh, c, r: float, z0: float, z1: float, color, sides: int = 8) -> None:
	"""Cilindro lungo l'asse Z (canne, manici orizzontali)."""
	tmp = Mesh()
	tmp.frustum((0, 0, 0), r, r, z0, z1, sides, color)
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


# --- Attrezzi --------------------------------------------------------------------
def martello() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.016, -0.08, 0.24, "legno_chiaro")
	m.box((-0.022, 0.22, -0.07), (0.022, 0.265, 0.05), "acciaio_scuro")
	m.box((-0.018, 0.225, -0.1), (0.018, 0.26, -0.07), "acciaio")
	# granchio per i chiodi
	m.obox((0, 0.235, 0.075), (0, -0.4, 1), (1, 0, 0), 0.06, 0.01, 0.03, "acciaio_scuro")
	return m


def sega() -> Mesh:
	m = Mesh()
	m.box((-0.02, -0.06, -0.015), (0.02, 0.06, 0.015), "legno")
	m.box((-0.002, 0.04, -0.05), (0.002, 0.5, 0.0), "acciaio")
	m.box((-0.002, 0.04, 0.0), (0.002, 0.08, 0.04), "acciaio")
	return m


def pala() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.018, -0.35, 0.75, "legno_chiaro")
	m.box((-0.05, -0.4, -0.015), (0.05, -0.35, 0.015), "legno")
	m.extrude([(-0.12, 0.75, 0), (0.12, 0.75, 0), (0.11, 1.0, 0), (0.0, 1.06, 0), (-0.11, 1.0, 0)], (0, 0, 0.012), "acciaio_scuro")
	return m


def rastrello() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.016, -0.35, 0.95, "legno_chiaro")
	m.box((-0.22, 0.93, -0.02), (0.22, 0.97, 0.02), "legno")
	for i in range(9):
		x = -0.2 + i * 0.05
		m.box((x - 0.006, 0.97, -0.006), (x + 0.006, 1.06, 0.006), "legno")
	return m


def forcone() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.016, -0.35, 0.95, "legno_chiaro")
	m.box((-0.1, 0.93, -0.012), (0.1, 0.96, 0.012), "acciaio_scuro")
	for x in (-0.09, -0.03, 0.03, 0.09):
		m.frustum((x, 0, 0), 0.007, 0.002, 0.96, 1.25, 4, "acciaio_scuro")
	return m


def cacciavite() -> Mesh:
	m = Mesh()
	m.frustum((0, 0, 0), 0.015, 0.018, -0.05, 0.06, 6, "manico_rosso")
	cil_y(m, (0, 0, 0), 0.004, 0.06, 0.19, "acciaio", 5)
	m.box((-0.006, 0.19, -0.0015), (0.006, 0.2, 0.0015), "acciaio")
	return m


def chiave_inglese() -> Mesh:
	m = Mesh()
	m.box((-0.012, -0.08, -0.005), (0.012, 0.12, 0.005), "acciaio")
	m.box((-0.035, 0.12, -0.005), (0.035, 0.15, 0.005), "acciaio")
	m.box((-0.035, 0.15, -0.005), (-0.012, 0.19, 0.005), "acciaio")
	m.box((0.012, 0.15, -0.005), (0.035, 0.19, 0.005), "acciaio")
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
	m.box((-0.012, -0.06, -0.008), (0.012, 0.05, 0.008), "legno_scuro")
	m.box((-0.016, 0.05, -0.01), (0.016, 0.056, 0.01), "ottone")
	m.extrude([(-0.013, 0.056, -0.0015), (0.013, 0.056, -0.0015), (0.01, 0.17, -0.0015), (-0.013, 0.2, -0.0015)], (0, 0, 0.003), "acciaio")
	return m


def accetta() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.016, -0.12, 0.3, "legno_chiaro")
	m.extrude([(0.03, 0.24, -0.012), (0.12, 0.2, -0.012), (0.13, 0.33, -0.012), (0.03, 0.3, -0.012)], (0, 0, 0.024), "acciaio_scuro")
	m.box((-0.03, 0.24, -0.016), (0.03, 0.3, 0.016), "acciaio_scuro")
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
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.015, -0.07, 0.07, "legno")
	pts = []
	for i in range(7):
		a = math.radians(-10 + i * 32)
		pts.append((0.1 - math.cos(a) * 0.1, 0.07 + math.sin(a) * 0.14 + i * 0.012))
	for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
		w0 = 0.022 * (1 - (y0 - 0.07) / 0.3)
		w1 = 0.022 * (1 - (y1 - 0.07) / 0.3)
		m.extrude([(x0, y0, -0.0015), (x1, y1, -0.0015), (x1 + w1, y1 - w1 * 0.4, -0.0015), (x0 + w0, y0 - w0 * 0.4, -0.0015)], (0, 0, 0.003), "acciaio")
	return m


# --- Armi da fuoco ----------------------------------------------------------------------
def pistola() -> Mesh:
	m = Mesh()
	# impugnatura inclinata
	grip = Mesh()
	grip.box((-0.014, -0.1, -0.02), (0.014, 0.0, 0.022), "brunito")
	grip.box((-0.0155, -0.09, -0.012), (0.0155, -0.01, 0.016), "noce")
	m.add_mesh(grip.transformed(lambda p: (p[0], p[1] * math.cos(0.25) - p[2] * math.sin(0.25), p[1] * math.sin(0.25) + p[2] * math.cos(0.25))))
	# carrello e canna
	m.box((-0.014, 0.0, -0.17), (0.014, 0.034, 0.03), "brunito")
	m.box((-0.012, 0.034, -0.165), (0.012, 0.04, 0.025), "acciaio_scuro")
	cil_z(m, (0, 0.017, 0), 0.006, -0.172, -0.168, "nero", 6)
	# mirino e tacca
	m.box((-0.002, 0.04, -0.16), (0.002, 0.047, -0.15), "acciaio")
	m.box((-0.007, 0.04, 0.012), (0.007, 0.047, 0.02), "acciaio")
	# ponticello e grilletto
	m.box((-0.004, -0.03, -0.075), (0.004, -0.024, -0.02), "brunito")
	m.box((-0.004, -0.03, -0.08), (0.004, 0.0, -0.074), "brunito")
	m.box((-0.003, -0.02, -0.045), (0.003, 0.0, -0.04), "acciaio")
	return m


def fucile() -> Mesh:
	"""Doppietta da caccia: due canne affiancate, calcio in noce."""
	m = Mesh()
	for x in (-0.011, 0.011):
		cil_z(m, (x, 0.02, 0), 0.011, -0.72, -0.02, "brunito", 8)
	m.box((-0.004, 0.03, -0.72), (0.004, 0.036, -0.03), "acciaio_scuro")
	m.box((-0.0025, 0.036, -0.715), (0.0025, 0.042, -0.705), "ottone")
	# astina sotto le canne
	m.box((-0.018, -0.008, -0.38), (0.018, 0.014, -0.12), "noce")
	# bascula
	m.box((-0.022, -0.01, -0.12), (0.022, 0.035, 0.0), "acciaio")
	# calcio: collo dietro la mano, poi più alto e largo verso la spalla (+Z)
	m.extrude([(-0.017, 0.03, 0.0), (0.017, 0.03, 0.0), (0.017, -0.06, 0.0), (-0.017, -0.06, 0.0)], (0, 0, 0.06), "noce")
	m.extrude([(-0.02, 0.03, 0.06), (0.02, 0.03, 0.06), (0.02, -0.06, 0.06), (-0.02, -0.06, 0.06)], (0, 0, 0.001), "noce")
	m.extrude([(-0.02, y, z) for z, y in [(0.06, 0.03), (0.32, 0.025), (0.32, -0.13), (0.15, -0.08), (0.06, -0.06)]], (0.04, 0, 0), "noce")
	m.box((-0.021, -0.13, 0.32), (0.021, 0.026, 0.335), "nero")
	# grilletti e ponticello
	m.box((-0.003, -0.05, -0.07), (0.003, -0.01, -0.064), "acciaio")
	m.box((-0.003, -0.05, -0.045), (0.003, -0.01, -0.039), "acciaio")
	m.box((-0.004, -0.058, -0.1), (0.004, -0.052, 0.0), "brunito")
	# cani esterni
	for x in (-0.012, 0.012):
		m.box((x - 0.004, 0.035, -0.01), (x + 0.004, 0.06, 0.005), "acciaio_scuro")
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
	# schermo inclinato all'indietro di ~15°: cerniera sul bordo lontano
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


def zappa() -> Mesh:
	"""Zappa: manico lungo verso +Y, lama di ferro in cima girata verso −Z."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.017, -0.15, 0.95, "legno_chiaro")
	m.box((-0.025, 0.9, -0.03), (0.025, 0.97, 0.03), "ferro")  # occhio
	m.extrude([(-0.09, 0.93, -0.03), (0.09, 0.93, -0.03), (0.08, 0.93, -0.22), (-0.08, 0.93, -0.22)], (0, 0.025, 0), "acciaio_scuro")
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


ATTIVITA = {
	"portatile": portatile, "macchina_fotografica": macchina_fotografica, "breviario": breviario,
	"zappa": zappa, "ciocco": ciocco, "mestolo": mestolo, "bottiglia": bottiglia,
	"bicchiere": bicchiere, "carte": carte, "forchetta": forchetta, "panino": panino,
}
OUT_ATTIVITA = ROOT / "assets" / "modelli" / "attivita"


# --- Catalogo -------------------------------------------------------------------------------
@dataclass
class Item:
	id: str
	name: str
	category: str  # cibo | attrezzo | arma_bianca | arma_da_fuoco | munizioni
	weight: float
	model: object
	weapon: dict = field(default_factory=dict)
	glb: str = ""  # modello condiviso (es. tutte le lettere usano "lettera"); vuoto = id


def melee(damage: float, reach: float, interval: float, impulse: float = 4.0) -> dict:
	return {"kind": "corpo_a_corpo", "damage": damage, "reach": reach, "fire_interval": interval, "impulse": impulse}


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
	Item("pistola", "Pistola", "arma_da_fuoco", 0.9, pistola, {
		"kind": "fuoco", "damage": 34, "fire_interval": 0.22, "magazine_size": 8, "reload_time": 1.4,
		"pellets": 1, "spread_deg": 1.2, "range_m": 60, "impulse": 6, "ammo_id": "scatola_proiettili",
		"start_reserve": 16, "recoil_deg": 4.0,
	}),
	Item("fucile", "Fucile da caccia", "arma_da_fuoco", 3.2, fucile, {
		"kind": "fuoco", "damage": 12, "fire_interval": 0.35, "magazine_size": 2, "reload_time": 2.2,
		"pellets": 9, "spread_deg": 3.5, "range_m": 45, "impulse": 3, "ammo_id": "scatola_cartucce",
		"start_reserve": 10, "recoil_deg": 9.0,
	}),
	Item("scatola_proiettili", "Scatola di proiettili", "munizioni", 0.3, scatola_proiettili),
	Item("scatola_cartucce", "Scatola di cartucce", "munizioni", 0.5, scatola_cartucce),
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
	# Ottavio
	("foto_ginevra", "Fotografia di Ginevra", "fotografia", "Una capra in posa, con un fiocco rosso. Dietro: \"Ginevra, che sa le cose\"."),
	("barattolo_monete", "Barattolo di monete", "barattolo", "Pieno di monete. Sul coperchio: \"per il veterinario di Ginevra\"."),
	# la casa della zia (il giocatore)
	("lettera_zia", "Lettera della zia", "lettera", "\"Se leggi questa lettera la casa è tua. Aggiustala piano piano, e non dare retta a quello che dicono della miniera.\""),
]

# Descrizione e tag in più (oltre alla categoria) di ogni oggetto, per data/items/<id>.tres.
DESCRIZIONI = {
	"mela": ("Una mela rossa, un po' acerba.", ("frutta",)),
	"pera": ("Una pera gialla, dolce e un po' farinosa.", ("frutta",)),
	"uva": ("Un grappolo d'uva nera, dell'ultima vendemmia.", ("frutta",)),
	"patata": ("Una patata di montagna, ancora sporca di terra.", ("verdura",)),
	"carota": ("Una carota dell'orto, con il ciuffo.", ("verdura",)),
	"cipolla": ("Una cipolla dorata. Fa piangere.", ("verdura",)),
	"cavolo": ("Un cavolo verza, pesante e fresco.", ("verdura",)),
	"zucca": ("Una zucca arancione. Pesa parecchio.", ("verdura",)),
	"pomodoro": ("Un pomodoro maturo, l'ultimo della stagione.", ("verdura",)),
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
	"scatola_proiettili": ("Una scatola di proiettili per pistola.", ()),
	"scatola_cartucce": ("Una scatola di cartucce da caccia.", ()),
}
MODELLI_RICORDI = {"lettera": lettera, "fotografia": fotografia, "diario": diario, "banconote": banconote, "barattolo": barattolo}
for _id, _name, _glb, _desc in RICORDI:
	_peso = 0.3 if _glb in ("diario", "barattolo") else 0.05
	CATALOGO.append(Item(_id, _name, "ricordo", _peso, MODELLI_RICORDI[_glb], glb=_glb))
	DESCRIZIONI[_id] = (_desc, ("carta",) if _glb in ("lettera", "diario") else ("soldi",) if _glb in ("banconote", "barattolo") else ())

# Quanti colpi contiene una scatola di munizioni.
MUNIZIONI = {"scatola_proiettili": 16, "scatola_cartucce": 10}


def _scene(item: Item, mesh: Mesh) -> str:
	mn, mx = mesh.bounds()
	size = [max(0.02, mx[i] - mn[i]) for i in range(3)]
	center = [(mx[i] + mn[i]) / 2 for i in range(3)]
	cls = "".join(w.capitalize() for w in item.id.split("_"))
	extra = f'metadata/munizioni = {MUNIZIONI[item.id]}\n' if item.id in MUNIZIONI else ""
	return f'''[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://world/items/pickup.gd" id="1_ogg"]
[ext_resource type="Resource" path="res://data/items/{item.id}.tres" id="2_def"]
[ext_resource type="PackedScene" path="res://assets/modelli/oggetti/{item.glb or item.id}.glb" id="3_mod"]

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
'''


def _definition_tres(item: Item) -> str:
	desc, extra_tags = DESCRIZIONI.get(item.id, ("", ()))
	desc = desc.replace('"', '\\"')
	tag_list = ", ".join(f'&"{t}"' for t in (item.category, *extra_tags))
	return f'''[gd_resource type="Resource" script_class="ItemDefinition" load_steps=2 format=3]

[ext_resource type="Script" path="res://sim/inventory/item_definition.gd" id="1_def"]

[resource]
script = ExtResource("1_def")
id = &"{item.id}"
display_name = "{item.name}"
description = "{desc}"
weight = {item.weight}
scene_path = "res://assets/oggetti/{item.id}.tscn"
tags = Array[StringName]([{tag_list}])
'''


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
	if w["kind"] == "corpo_a_corpo":
		lines.append(f'reach = {float(w["reach"])}')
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
		]
	return "\n".join(lines) + "\n"


def main() -> None:
	write_palette(Path(__file__).resolve().parents[2] / "assets" / "modelli" / "palette.png")
	for d in (OUT_GLB, OUT_SCN, OUT_ARMI, OUT_ITEMS):
		d.mkdir(parents=True, exist_ok=True)
	for item in CATALOGO:
		mesh = item.model()
		save_glb(OUT_GLB / f"{item.glb or item.id}.glb", [("Modello", mesh, True)], "../palette.png")
		(OUT_SCN / f"{item.id}.tscn").write_text(_scene(item, mesh))
		(OUT_ITEMS / f"{item.id}.tres").write_text(_definition_tres(item))
		if item.weapon:
			(OUT_ARMI / f"{item.id}.tres").write_text(_weapon_tres(item))
		print(f"{item.id}: {mesh.triangle_count()} triangoli")
	OUT_ATTIVITA.mkdir(parents=True, exist_ok=True)
	for name, model in ATTIVITA.items():
		mesh = model()
		save_glb(OUT_ATTIVITA / f"{name}.glb", [("Modello", mesh, True)], "../palette.png")
		print(f"attivita/{name}: {mesh.triangle_count()} triangoli")


if __name__ == "__main__":
	main()
