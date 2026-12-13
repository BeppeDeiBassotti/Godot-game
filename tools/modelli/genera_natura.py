"""Genera funghi, fiori, frutti del bosco, animali e il loro bottino.

Uso (dalla cartella del progetto):
    python3 tools/modelli/genera_natura.py

Questa tabella è l'UNICA fonte dei dati della natura (ARCHITETTURA R12): per cambiare
dove nasce un fungo o cosa fa se lo mangi si cambia qui e si rigenera.

Per ogni specie (fungo, fiore, frutto) crea:
- assets/modelli/oggetti/<id>.glb   il modello low-poly;
- assets/oggetti/<id>.tscn          la scena raccoglibile (Pickup);
- data/items/<id>.tres              il tipo di oggetto (nome "Nome scientifico - nome comune");
- data/natura/<id>.tres             dove e quando nasce, cosa succede a mangiarlo (NatureSpecies).

Per ogni animale crea assets/modelli/animali/<id>.glb e data/animali/<id>.tres (AnimalDefinition);
per il bottino degli animali crea gli oggetti come sopra (senza data/natura).

Quote: metri sul livello del mare (TerrainZones.altitude_slm). Il paese è a 800 m;
fascia bassa fino a 920 m (castagno, quercia, faggio, betulla, pioppo lungo il torrente),
media fino a 1160 m (faggio, abete bianco), alta fino a 1560 m (abete rosso, larice),
poi alpeggio senza alberi.

Fonti consultate per habitat e stagioni (novembre 2026): schede micologiche della
Regione Piemonte (regione.piemonte.it, schede di B. aereus, B. pinophilus,
A. caesarea, C. cibarius, C. cornucopioides), MSD Manuals (latenza e sintomi delle
intossicazioni da Amanita phalloides, Cortinarius, Psilocybe). Per le altre specie
dati della letteratura micologica corrente; i tempi sono accorciati per il gioco.
"""
from __future__ import annotations

import math
import random
import sys
import zlib
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from genera_oggetti import Item, _scene, cil_y, sfera, volume_litri  # noqa: E402
from lowpoly import Mesh, save_glb, write_palette  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT_GLB = ROOT / "assets" / "modelli" / "oggetti"
OUT_ANIMALI_GLB = ROOT / "assets" / "modelli" / "animali"
OUT_SCN = ROOT / "assets" / "oggetti"
OUT_ITEMS = ROOT / "data" / "items"
OUT_NATURA = ROOT / "data" / "natura"
OUT_ANIMALI = ROOT / "data" / "animali"

# alberi (id di TerrainZones.trees_near)
BET, FAG, CAS, QUE, PIO = "betulla", "faggio", "castagno", "quercia", "pioppo"
ABR, ABB, LAR = "abete_rosso", "abete_bianco", "larice"
CONIFERE = [ABR, ABB, LAR]
TUTTI = [BET, FAG, CAS, QUE, PIO, ABR, ABB, LAR]


# --- Modelli dei funghi -------------------------------------------------------------------
@dataclass
class Fungo:
	"""Forma parametrica di un fungo (metri). Il gambo parte da y=0."""
	cap_r: float = 0.05
	cap_h: float = 0.03
	stem_r: float = 0.015
	stem_h: float = 0.06
	cap: str = "porcino"
	stem: str = "crema"
	under: str = "pori_gialli"
	shape: str = "convesso"  # convesso | piatto | imbuto | campana | ombrello
	bulb: float = 1.0  # >1 = gambo panciuto (porcini)
	ring: str = ""  # colore dell'anello
	volva: str = ""  # colore del sacco alla base (amanite)
	warts: str = ""  # colore delle verruche sul cappello
	scales: str = ""  # colore delle squame sul gambo (porcinelli)
	tilt: float = 0.0


def fungo(f: Fungo, seed: int = 0) -> Mesh:
	m = Mesh()
	rnd = random.Random(seed)
	sr, sh, b = f.stem_r, f.stem_h, f.bulb
	# gambo: dal basso, eventualmente panciuto
	m.lathe([(0.0, 0.0), (sr * b, 0.004), (sr * (1 + (b - 1) * 0.7), sh * 0.35), (sr * 0.85, sh)], 7, f.stem)
	if f.volva:
		m.lathe([(0.0, 0.0), (sr * 1.7, 0.002), (sr * 1.8, sh * 0.18), (sr * 1.4, sh * 0.22)], 7, f.volva)
	if f.ring:
		m.lathe([(sr * 0.9, sh * 0.72), (sr * 2.0, sh * 0.66), (sr * 1.9, sh * 0.7), (sr * 0.9, sh * 0.78)], 7, f.ring)
	if f.scales:
		for i in range(10):
			a = rnd.random() * math.tau
			y = sh * (0.12 + 0.8 * rnd.random())
			r = sr * 1.02
			m.box((math.cos(a) * r - 0.002, y, math.sin(a) * r - 0.002), (math.cos(a) * r + 0.002, y + 0.004, math.sin(a) * r + 0.002), f.scales)
	R, H, y0 = f.cap_r, f.cap_h, sh
	if f.shape == "imbuto":
		# gallinaccio, trombetta: il cappello è un imbuto che continua il gambo
		m.lathe([(sr * 0.85, y0 - 0.002), (R * 0.6, y0 + H * 0.5), (R, y0 + H)], 8, f.under)
		m.lathe([(R, y0 + H), (R * 0.92, y0 + H * 1.05), (R * 0.3, y0 + H * 0.55), (0.0, y0 + H * 0.4)], 8, f.cap)
	else:
		lip = {"convesso": 0.25, "piatto": 0.12, "campana": 0.1, "ombrello": 0.05}.get(f.shape, 0.2)
		m.lathe([(sr * 0.85, y0), (R * 0.85, y0 + H * 0.05), (R, y0 + H * lip)], 9, f.under)
		if f.shape == "convesso":
			top = [(R, y0 + H * lip), (R * 0.95, y0 + H * 0.6), (R * 0.65, y0 + H * 0.92), (0.0, y0 + H)]
		elif f.shape == "piatto":
			top = [(R, y0 + H * lip), (R * 0.85, y0 + H * 0.55), (R * 0.4, y0 + H * 0.8), (0.0, y0 + H)]
		elif f.shape == "campana":
			top = [(R, y0 + H * lip), (R * 0.75, y0 + H * 0.5), (R * 0.3, y0 + H * 0.9), (0.0, y0 + H)]
		else:  # ombrello: largo e piatto con l'umbone al centro
			top = [(R, y0 + H * lip), (R * 0.6, y0 + H * 0.35), (R * 0.2, y0 + H * 0.6), (0.0, y0 + H)]
		m.lathe(top, 9, f.cap)
	if f.warts:
		for i in range(9):
			a = rnd.random() * math.tau
			d = R * (0.15 + 0.6 * rnd.random())
			yy = y0 + H * (0.95 - 0.55 * (d / R) ** 2)
			s = R * 0.07
			m.box((math.cos(a) * d - s, yy - s * 0.3, math.sin(a) * d - s), (math.cos(a) * d + s, yy + s * 0.6, math.sin(a) * d + s), f.warts)
	if f.tilt:
		t = f.tilt
		m = m.transformed(lambda p: (p[0] * math.cos(t) - p[1] * math.sin(t), p[0] * math.sin(t) + p[1] * math.cos(t), p[2]))
	return m


def grifola() -> Mesh:
	"""Un cespo di ventagli grigi su una base comune."""
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.04, 0.0, 0.05, "crema", 7)
	rnd = random.Random(16)
	for i in range(11):
		a = i * math.tau / 11 + rnd.random() * 0.3
		lvl = 0.03 + (i % 3) * 0.035
		d = 0.05 + (i % 2) * 0.02
		c = (math.cos(a) * d, lvl + 0.02, math.sin(a) * d)
		out = (math.cos(a), 0.35, math.sin(a))
		side = (-math.sin(a), 0, math.cos(a))
		m.obox(c, side, out, 0.07, 0.06, 0.006, "grigio_grifola")
	return m


def palla(r: float, col: str, seed: int, crepe: str = "") -> Mesh:
	"""Sclerodermo, tartufo: una palla bitorzoluta."""
	m = Mesh()
	sfera(m, (0, r * 0.8, 0), r, col, 7, 0.8)
	rnd = random.Random(seed)
	m = m.transformed(lambda p: (p[0] * (1 + 0.15 * math.sin(p[1] * 90 + seed)), p[1], p[2] * (1 + 0.12 * math.cos(p[0] * 80))))
	if crepe:
		for _ in range(7):
			a = rnd.random() * math.tau
			y = r * (0.6 + 0.6 * rnd.random())
			m.box((math.cos(a) * r * 0.95 - 0.003, y, math.sin(a) * r * 0.95 - 0.003), (math.cos(a) * r * 0.95 + 0.003, y + 0.002, math.sin(a) * r * 0.95 + 0.003), crepe)
	return m


# --- Modelli di fiori e frutti ------------------------------------------------------------
def castagna() -> Mesh:
	m = Mesh()
	m.lathe([(0.0, 0.0), (0.016, 0.003), (0.018, 0.012), (0.01, 0.022), (0.0, 0.026)], 7, "castagna")
	m.box((-0.005, 0.0, -0.005), (0.005, 0.003, 0.005), "crema")
	return m.transformed(lambda p: (p[0], p[1], p[2] * 0.6))


def mirtilli() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.003, 0.0, 0.08, "legno", 4)
	for i, (x, y, z) in enumerate([(0.012, 0.06, 0), (-0.01, 0.05, 0.008), (0.004, 0.04, -0.012), (-0.006, 0.07, -0.006), (0.0, 0.03, 0.012)]):
		sfera(m, (x, y, z), 0.006, "mirtillo", 5)
		m.obox((x * 1.6, y + 0.006, z * 1.6), (1, 0.4, 0), (0, 0, 1), 0.016, 0.009, 0.002, "verde_foglia")
	return m


def fragole() -> Mesh:
	m = Mesh()
	for x, z in ((0.0, 0.0), (0.015, 0.01), (-0.012, 0.012)):
		m.obox((x, 0.003, z), (1, 0, 0), (0, 0, 1), 0.025, 0.02, 0.003, "verde_foglia")
		m.lathe([(0.0, 0.012), (0.006, 0.018), (0.005, 0.026), (0.0, 0.03)], 5, "fragola", center=(x, 0, z))
	return m


def fiore(stem_h: float, petal: str, center: str, petals: int = 5, size: float = 0.015, cup: float = 0.3, leaves: str = "verde_foglia") -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.002, 0.0, stem_h, "verde_foglia", 4)
	for a in range(3):
		ang = a * math.tau / 3
		m.obox((math.cos(ang) * 0.012, 0.004, math.sin(ang) * 0.012), (math.cos(ang), 0.15, math.sin(ang)), (-math.sin(ang), 0, math.cos(ang)), 0.025, 0.01, 0.002, leaves)
	for i in range(petals):
		ang = i * math.tau / petals
		c = (math.cos(ang) * size * 0.55, stem_h + size * cup * 0.5, math.sin(ang) * size * 0.55)
		m.obox(c, (math.cos(ang), cup, math.sin(ang)), (-math.sin(ang), 0, math.cos(ang)), size, size * 0.6, 0.002, petal)
	sfera(m, (0, stem_h + 0.002, 0), size * 0.25, center, 5)
	return m


def genziana() -> Mesh:
	"""Grande campana blu quasi senza gambo."""
	m = Mesh()
	for a in range(4):
		ang = a * math.tau / 4
		m.obox((math.cos(ang) * 0.014, 0.003, math.sin(ang) * 0.014), (math.cos(ang), 0.1, math.sin(ang)), (-math.sin(ang), 0, math.cos(ang)), 0.03, 0.012, 0.002, "verde_foglia")
	m.lathe([(0.004, 0.005), (0.008, 0.012), (0.014, 0.035), (0.019, 0.05)], 6, "blu_genziana")
	return m


def rododendro() -> Mesh:
	m = Mesh()
	cil_y(m, (0, 0, 0), 0.004, 0.0, 0.1, "legno_scuro", 4)
	for i in range(6):
		ang = i * math.tau / 6
		m.obox((math.cos(ang) * 0.02, 0.085, math.sin(ang) * 0.02), (math.cos(ang), 0.3, math.sin(ang)), (-math.sin(ang), 0, math.cos(ang)), 0.035, 0.012, 0.002, "verde_scuri")
	for i in range(5):
		ang = i * math.tau / 5
		m.lathe([(0.0, 0.1), (0.005, 0.105), (0.008, 0.118)], 5, "rododendro", center=(math.cos(ang) * 0.01, 0, math.sin(ang) * 0.01))
	return m


# --- Bottino degli animali ----------------------------------------------------------------
def carne_cruda() -> Mesh:
	m = Mesh()
	sfera(m, (0, 0.03, 0), 0.06, "carne", 7, 0.5)
	m = m.transformed(lambda p: (p[0] * 1.3, p[1], p[2]))
	cil_y(m, (0.07, 0, 0), 0.01, 0.02, 0.04, "osso", 5)
	return m


def zanna() -> Mesh:
	m = Mesh()
	pts = [(0.0, 0.0), (0.03, 0.03), (0.05, 0.07), (0.055, 0.11)]
	for i in range(len(pts) - 1):
		r = 0.009 * (1 - i / len(pts))
		a, b = pts[i], pts[i + 1]
		m.obox(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0), (b[0] - a[0], b[1] - a[1], 0), (0, 0, 1), math.dist(a, b) * 1.1, r * 2, r * 2, "osso")
	return m.transformed(lambda p: (p[0], p[2], p[1]))


def pelle_lepre() -> Mesh:
	m = Mesh()
	m.obox((0, 0.004, 0), (1, 0, 0), (0, 0, 1), 0.3, 0.2, 0.008, "pelo_lepre")
	m.obox((0.12, 0.006, 0.05), (1, 0, 0.3), (0, 0, 1), 0.08, 0.03, 0.006, "pelo_lepre")
	return m


def collare() -> Mesh:
	m = Mesh()
	for i in range(10):
		a, b = i * math.tau / 10, (i + 1) * math.tau / 10
		c = ((math.cos(a) + math.cos(b)) * 0.035, 0.012, (math.sin(a) + math.sin(b)) * 0.035)
		m.obox(c, (math.cos((a + b) / 2 + math.pi / 2), 0, math.sin((a + b) / 2 + math.pi / 2)), (0, 1, 0), 0.046, 0.024, 0.006, "collare_rosso")
	m.box((0.07, 0.005, -0.006), (0.085, 0.02, 0.006), "ottone")
	return m


# --- Catalogo delle specie ----------------------------------------------------------------
@dataclass
class Specie:
	id: str
	sci: str
	comune: str
	kind: str  # fungo | fiore | frutto
	edibility: str  # commestibile | non_commestibile | tossico | mortale | psicoattivo
	months: list
	alt: tuple
	hosts: list
	model: object
	desc: str
	abundance: float = 1.0
	cluster: tuple = (1, 1)
	weight: float = 0.08
	pasture: str = ""  # "" | "serve" | "evita"
	river: str = ""  # "" | "vicino" | "lontano"
	river_m: float = 40.0
	found_by: str = ""
	effect: tuple = ("", 0.0, 0.0, 0.0)  # effetto, incubazione (ore), durata (ore), danno


def F(**kw) -> object:
	f = Fungo(**kw)
	seed = zlib.crc32(repr(sorted(kw.items())).encode()) & 0xFFFF
	return lambda: fungo(f, seed)


MESI_AUTUNNO = [9, 10, 11]
SPECIE = [
	# --- porcini ---
	Specie("porcino", "Boletus edulis", "porcino", "fungo", "commestibile", [8, 9, 10], (800, 1600), [FAG, CAS, ABR, ABB],
		F(cap_r=0.055, cap_h=0.035, stem_r=0.02, stem_h=0.06, cap="porcino", stem="crema", under="crema", bulb=1.6),
		"Il re del bosco: cappello bruno, pori bianchi poi gialli, gambo panciuto con un reticolo chiaro. Faggete, castagneti e abetaie, da fine estate.",
		0.6, (1, 2), 0.2, pasture="evita"),
	Specie("porcino_rosso", "Boletus pinophilus", "porcino rosso", "fungo", "commestibile", [6, 9, 10], (900, 1600), [ABR, ABB, CAS, FAG, BET],
		F(cap_r=0.06, cap_h=0.036, stem_r=0.022, stem_h=0.055, cap="ruggine", stem="porcino_chiaro", under="crema", bulb=1.7),
		"In Piemonte pôrsin rôs: cappello rosso mattone. Sotto abeti e castagni, a fine primavera e di nuovo in autunno.",
		0.4, (1, 2), 0.22, pasture="evita"),
	Specie("porcino_estivo", "Boletus aestivalis", "porcino estivo", "fungo", "commestibile", [5, 6, 7, 8, 9], (800, 1100), [QUE, CAS, FAG],
		F(cap_r=0.05, cap_h=0.03, stem_r=0.018, stem_h=0.065, cap="porcino_chiaro", stem="porcino_chiaro", under="crema", bulb=1.4),
		"Il primo porcino dell'anno: cappello nocciola chiaro e vellutato, gambo tutto reticolato. Querce e castagni dopo i temporali.",
		0.5, (1, 2), 0.18, pasture="evita"),
	Specie("porcino_nero", "Boletus aereus", "porcino nero", "fungo", "commestibile", [8, 9, 10, 11], (800, 1000), [CAS, QUE],
		F(cap_r=0.055, cap_h=0.035, stem_r=0.021, stem_h=0.055, cap="porcino_nero", stem="porcino_chiaro", under="crema", bulb=1.6),
		"Il morô: cappello quasi nero, carne sodissima. Rarissimo, solo sui versanti caldi e asciutti dei castagneti.",
		0.04, (1, 1), 0.22, river="lontano", river_m=60.0),
	# --- amanite ---
	Specie("tignosa_verdognola", "Amanita phalloides", "tignosa verdognola", "fungo", "mortale", [7, 8, 9, 10, 11], (800, 1100), [QUE, CAS, FAG],
		F(cap_r=0.045, cap_h=0.02, stem_r=0.009, stem_h=0.09, cap="verde_oliva", stem="bianco_volva", under="bianco_volva", shape="piatto", ring="bianco_volva", volva="bianco_volva"),
		"MORTALE. Cappello verde oliva, lamelle bianche, anello e sacco bianco alla base. I sintomi arrivano dopo molte ore, quando il fegato è già colpito.",
		0.35, (1, 2), 0.06, effect=("epatico", 8.0, 72.0, 140.0)),
	Specie("ovolo_malefico", "Amanita muscaria", "ovolo malefico", "fungo", "tossico", [8, 9, 10, 11], (800, 1600), [BET, ABR, ABB],
		F(cap_r=0.055, cap_h=0.025, stem_r=0.011, stem_h=0.1, cap="rosso_amanita", stem="bianco_volva", under="bianco_volva", shape="piatto", ring="bianco_volva", volva="bianco_volva", warts="bianco_volva"),
		"TOSSICO. Il fungo delle fiabe: rosso con le verruche bianche. Sotto betulle e abeti rossi. Confonde la mente e lo stomaco.",
		0.6, (1, 2), 0.09, effect=("panterinico", 0.5, 8.0, 20.0)),
	Specie("tignosa_bruna", "Amanita pantherina", "tignosa bruna", "fungo", "tossico", [6, 7, 8, 9, 10], (800, 1300), [FAG, QUE, CAS, ABR],
		F(cap_r=0.042, cap_h=0.02, stem_r=0.009, stem_h=0.085, cap="bruno_pantera", stem="bianco_volva", under="bianco_volva", shape="piatto", ring="bianco_volva", volva="bianco_volva", warts="bianco_volva"),
		"TOSSICO, più della muscaria. Cappello bruno con verruche bianche in cerchi, volva a bordo netto. Agitazione, confusione, visioni.",
		0.3, (1, 1), 0.06, effect=("panterinico", 0.5, 10.0, 45.0)),
	Specie("ovolo_buono", "Amanita caesarea", "ovolo buono", "fungo", "commestibile", [7, 8, 9], (800, 1000), [QUE, CAS],
		F(cap_r=0.05, cap_h=0.024, stem_r=0.011, stem_h=0.08, cap="arancio_ovolo", stem="tuorlo", under="tuorlo", shape="piatto", ring="tuorlo", volva="bianco_volva"),
		"Il côcôn dei piemontesi: arancio vivo, lamelle e gambo giallo uovo, volva bianca a sacco. Querce e castagni assolati. Vietato raccoglierlo ancora chiuso.",
		0.15, (1, 2), 0.1, river="lontano", river_m=50.0),
	# --- altri ---
	Specie("psilocibe", "Psilocybe semilanceata", "psilocibe", "fungo", "psicoattivo", [9, 10, 11], (800, 1800), [],
		F(cap_r=0.008, cap_h=0.014, stem_r=0.0015, stem_h=0.07, cap="bruno_psilo", stem="crema", under="bruno_mazza", shape="campana", tilt=0.15),
		"Piccolo cappello a punta su un gambo sottile. Solo nei pascoli concimati dalle mucche, in autunno. Allucinogeno.",
		0.8, (2, 5), 0.01, pasture="serve", effect=("allucinazioni", 0.3, 6.0, 0.0)),
	Specie("steccherino_dorato", "Hydnum repandum", "steccherino dorato", "fungo", "commestibile", [8, 9, 10, 11], (800, 1500), [FAG, CAS, ABR, ABB],
		F(cap_r=0.045, cap_h=0.018, stem_r=0.014, stem_h=0.04, cap="crema_steccherino", stem="crema", under="crema", shape="piatto", tilt=0.1),
		"Cappello color albicocca chiaro; sotto, al posto delle lamelle, tanti aculei fragili. Faggete e abetaie, fino ai primi geli.",
		0.6, (1, 3), 0.07),
	Specie("gallinaccio", "Cantharellus cibarius", "gallinaccio", "fungo", "commestibile", [6, 7, 8, 9, 10], (800, 1600), [FAG, CAS, QUE, ABR, ABB],
		F(cap_r=0.035, cap_h=0.03, stem_r=0.01, stem_h=0.035, cap="giallo_gallinaccio", stem="giallo_gallinaccio", under="giallo_gallinaccio", shape="imbuto"),
		"Il galèt: giallo tuorlo, a imbuto, con pieghe che scendono sul gambo. Profuma di albicocca. Terreni acidi sotto faggi, castagni e abeti.",
		0.8, (2, 5), 0.04),
	Specie("boleto_baio", "Imleria badia", "boleto baio", "fungo", "commestibile", [8, 9, 10, 11], (900, 1600), [ABR, ABB, FAG],
		F(cap_r=0.045, cap_h=0.028, stem_r=0.012, stem_h=0.06, cap="baio", stem="porcino_chiaro", under="pori_gialli", bulb=1.1),
		"Cappello color castagna, lucido se bagnato; i pori gialli diventano blu se li tocchi. Nelle abetaie.",
		0.5, (1, 2), 0.1),
	Specie("porcinello_grigio", "Leccinum scabrum", "porcinello grigio", "fungo", "commestibile", [6, 7, 8, 9, 10], (800, 1500), [BET],
		F(cap_r=0.042, cap_h=0.028, stem_r=0.01, stem_h=0.08, cap="grigio_leccino", stem="bianco_volva", under="crema", scales="squame_nere"),
		"Una delle crave: cappello bruno grigio, gambo alto e bianco con squamette nere. Solo sotto le betulle.",
		0.7, (1, 2), 0.08),
	Specie("porcinello_arancio", "Leccinum versipelle", "porcinello arancio", "fungo", "commestibile", [7, 8, 9, 10], (800, 1400), [BET],
		F(cap_r=0.05, cap_h=0.03, stem_r=0.012, stem_h=0.085, cap="arancio_leccino", stem="bianco_volva", under="grigio_leccino", scales="squame_nere"),
		"La crava arancione: cappello arancio fulvo con la pellicina che sborda. Sotto le betulle; la carne annerisce al taglio.",
		0.4, (1, 2), 0.1),
	Specie("porcinello_rosso", "Leccinum vulpinum", "porcinello rosso", "fungo", "commestibile", [7, 8, 9, 10], (1100, 1600), [ABR],
		F(cap_r=0.048, cap_h=0.03, stem_r=0.012, stem_h=0.08, cap="ruggine_leccino", stem="crema", under="crema", scales="porcino_scuro"),
		"La crava delle conifere: cappello rosso volpe, squame scure sul gambo. Nelle peccete in quota.",
		0.3, (1, 2), 0.1),
	Specie("grifola", "Grifola frondosa", "grifola", "fungo", "commestibile", MESI_AUTUNNO, (800, 1000), [QUE, CAS], grifola,
		"Un cespo di ventagli grigi alla base delle querce e dei castagni vecchi, anche di qualche chilo. C'è chi in valle la chiama liberin.",
		0.1, (1, 1), 1.5),
	Specie("laricino", "Suillus grevillei", "laricino", "fungo", "commestibile", [7, 8, 9, 10], (1100, 1600), [LAR],
		F(cap_r=0.04, cap_h=0.022, stem_r=0.009, stem_h=0.06, cap="giallo_laricino", stem="giallo_laricino", under="pori_gialli", ring="bianco_volva"),
		"Cappello giallo oro viscido, anello bianco. Nasce solo sotto i larici.",
		0.9, (2, 4), 0.05),
	Specie("mazza_di_tamburo", "Macrolepiota procera", "mazza di tamburo", "fungo", "commestibile", [7, 8, 9, 10, 11], (800, 1400), [],
		F(cap_r=0.1, cap_h=0.03, stem_r=0.008, stem_h=0.2, cap="bruno_mazza", stem="bruno_mazza", under="bianco_volva", shape="ombrello", ring="bianco_volva", warts="crema"),
		"Un ombrello alto fino a trenta centimetri, con le squame brune e un anello che scorre sul gambo. Radure e margini dei boschi.",
		0.5, (1, 2), 0.12),
	Specie("porcino_malefico", "Rubroboletus satanas", "porcino malefico", "fungo", "tossico", [6, 7, 8, 9], (800, 1000), [QUE, FAG, CAS],
		F(cap_r=0.065, cap_h=0.04, stem_r=0.026, stem_h=0.06, cap="grigio_satana", stem="pori_rossi", under="pori_rossi", bulb=1.9),
		"TOSSICO. Cappello bianco grigio, pori e gambo rosso sangue, carne che vira al blu. Vomito violento per ore. Raro, su terreni calcarei e caldi.",
		0.1, (1, 1), 0.3, river="lontano", river_m=40.0, effect=("gastro", 1.5, 10.0, 45.0)),
	Specie("chiodino", "Armillaria mellea", "chiodino", "fungo", "commestibile", MESI_AUTUNNO, (800, 1300), [FAG, CAS, QUE, BET, PIO],
		F(cap_r=0.03, cap_h=0.015, stem_r=0.006, stem_h=0.07, cap="miele", stem="crema", under="crema", shape="piatto", ring="crema", tilt=0.2),
		"A cespi sulle ceppaie, color miele con un anello. Commestibile solo dopo una lunga bollitura: crudo fa stare male.",
		0.9, (3, 7), 0.03, effect=("gastro", 2.0, 6.0, 10.0)),
	Specie("falso_chiodino", "Hypholoma fasciculare", "falso chiodino", "fungo", "tossico", [4, 5, 6, 7, 8, 9, 10, 11, 12], (800, 1600), TUTTI,
		F(cap_r=0.025, cap_h=0.012, stem_r=0.005, stem_h=0.06, cap="zolfo", stem="zolfo", under="verde_oliva", shape="piatto", tilt=0.25),
		"TOSSICO. A cespi sulle ceppaie come il chiodino, ma giallo zolfo, lamelle verdastre, niente anello e sapore amarissimo.",
		0.6, (3, 7), 0.02, effect=("gastro", 2.0, 12.0, 30.0)),
	Specie("trombetta_dei_morti", "Craterellus cornucopioides", "trombetta dei morti", "fungo", "commestibile", [8, 9, 10, 11], (800, 1300), [FAG, CAS, QUE],
		F(cap_r=0.03, cap_h=0.05, stem_r=0.008, stem_h=0.015, cap="nero_trombetta", stem="nero_trombetta", under="grigio_grifola", shape="imbuto"),
		"La trômbëtta dij mort: una tromba nera e cava, quasi invisibile tra le foglie. In gruppi sotto faggi e castagni.",
		0.4, (3, 6), 0.02),
	Specie("cortinario_orellano", "Cortinarius orellanus", "cortinario orellano", "fungo", "mortale", [8, 9, 10], (800, 1100), [QUE, CAS, FAG],
		F(cap_r=0.035, cap_h=0.02, stem_r=0.008, stem_h=0.06, cap="fulvo_cortinario", stem="porcino_chiaro", under="fulvo_cortinario", shape="piatto"),
		"MORTALE. Un fungo fulvo qualunque, senza segni particolari. Nessun sintomo per giorni, poi i reni smettono di funzionare.",
		0.12, (1, 2), 0.04, river="lontano", river_m=40.0, effect=("renale", 72.0, 96.0, 130.0)),
	# --- non commestibili ---
	Specie("porcino_amaro", "Tylopilus felleus", "porcino amaro", "fungo", "non_commestibile", [7, 8, 9, 10], (800, 1500), [ABR, ABB, CAS, FAG],
		F(cap_r=0.05, cap_h=0.032, stem_r=0.018, stem_h=0.06, cap="porcino_chiaro", stem="porcino_chiaro", under="rosa_tilopilo", bulb=1.4, scales="porcino_scuro"),
		"Sembra un porcino, ma i pori diventano rosa e il gambo ha un reticolo scuro. Amaro come il fiele: rovina un intero risotto.",
		0.4, (1, 2), 0.15, effect=("amaro", 0.0, 0.5, 0.0)),
	Specie("colombina_rossa", "Russula emetica", "colombina rossa", "fungo", "non_commestibile", [7, 8, 9, 10, 11], (1000, 1600), [ABR, ABB],
		F(cap_r=0.04, cap_h=0.015, stem_r=0.01, stem_h=0.05, cap="rosso_russula", stem="bianco_volva", under="bianco_volva", shape="piatto"),
		"Rosso ciliegia, lamelle e gambo bianchissimi, fragile. Nei boschi umidi di abete. Piccante e purgativo: il nome dice tutto.",
		0.5, (1, 2), 0.04, river="vicino", river_m=70.0, effect=("gastro", 0.5, 4.0, 12.0)),
	Specie("sclerodermo", "Scleroderma citrinum", "falso tartufo", "fungo", "non_commestibile", [7, 8, 9, 10, 11], (800, 1300), [CAS, QUE, BET, FAG],
		lambda: palla(0.03, "ocra_sclerodermo", 26, "porcino_scuro"),
		"Una palla giallastra e screpolata, nera dentro. Non è un tartufo: fa stare male.",
		0.4, (1, 3), 0.05, effect=("gastro", 0.5, 4.0, 15.0)),
	Specie("tartufo_bianco", "Tuber magnatum", "tartufo bianco", "fungo", "commestibile", [9, 10, 11, 12], (800, 920), [QUE, PIO],
		lambda: palla(0.025, "tartufo", 27),
		"La trifola d'Alba: vive sotto terra vicino a querce e pioppi, nei terreni umidi lungo il torrente. Senza un animale addestrato non lo trovi.",
		0.3, (1, 1), 0.06, river="vicino", river_m=60.0, found_by="maiale_tartufo"),
	# --- frutti del bosco ---
	Specie("castagna", "Castanea sativa", "castagna", "frutto", "commestibile", MESI_AUTUNNO, (800, 1000), [CAS], castagna,
		"Una castagna lucida appena uscita dal riccio. Il pane dei poveri delle valli.",
		1.5, (3, 6), 0.012),
	Specie("mirtilli", "Vaccinium myrtillus", "mirtillo nero", "frutto", "commestibile", [7, 8, 9], (1000, 2000), [ABR, LAR, ABB], mirtilli,
		"Un rametto di mirtilli neri, dal sottobosco delle conifere in quota. Tingono le dita di viola.",
		1.0, (2, 4), 0.03),
	Specie("fragole", "Fragaria vesca", "fragolina di bosco", "frutto", "commestibile", [5, 6, 7], (800, 1400), [], fragole,
		"Tre fragoline di bosco, piccole e profumatissime, lungo i sentieri e ai margini del bosco.",
		0.6, (1, 3), 0.01, pasture="evita"),
	# --- fiori (non si mangiano: niente tag cibo) ---
	Specie("genziana", "Gentiana acaulis", "genziana", "fiore", "non_commestibile", [5, 6, 7, 8], (1200, 2500), [], genziana,
		"Una grande campana blu quasi senza gambo, nei prati d'alta quota.",
		0.8, (1, 3), 0.01, pasture="evita"),
	Specie("stella_alpina", "Leontopodium alpinum", "stella alpina", "fiore", "non_commestibile", [7, 8, 9], (1450, 3000), [],
		lambda: fiore(0.06, "feltro", "feltro", 7, 0.016, 0.1, "feltro"),
		"Una stella di feltro bianco, sulle rocce più alte. Specie protetta in Piemonte: raccoglierla è vietato.",
		0.15, (1, 1), 0.01),
	Specie("arnica", "Arnica montana", "arnica", "fiore", "non_commestibile", [6, 7, 8], (1100, 2200), [],
		lambda: fiore(0.12, "arnica", "giallo_gallinaccio", 9, 0.02, 0.05),
		"Un fiore giallo arruffato dei pascoli magri di montagna. Buono per le contusioni, velenoso da mangiare.",
		0.6, (1, 3), 0.01, pasture="evita"),
	Specie("rododendro", "Rhododendron ferrugineum", "rododendro rosso", "fiore", "non_commestibile", [6, 7], (1400, 2300), [], rododendro,
		"Un rametto di rododendro: fiori rosa acceso e foglie ruggine sotto. Copre i versanti sopra il bosco a inizio estate.",
		0.7, (1, 2), 0.04),
]

# Oggetti del bottino degli animali: id, nome, categoria, peso, modello, descrizione, tag in più.
BOTTINO = [
	("carne_cruda", "Carne cruda", "cibo", 1.0, carne_cruda, "Un taglio di carne fresca. Andrebbe cotta.", ("carne",)),
	("zanna_di_cinghiale", "Zanna di cinghiale", "trofeo", 0.1, zanna, "Una zanna ricurva, giallastra. Un trofeo da appendere all'osteria.", ()),
	("pelle_di_lepre", "Pelle di lepre", "materiale", 0.2, pelle_lepre, "Una pelle morbida, buona per foderare un paio di guanti.", ()),
	("collare", "Collare", "ricordo", 0.1, collare, "Un collare di cuoio rosso con la fibbia d'ottone. Chi conosce la bestia lo riconosce.", ()),
]


# --- Animali ------------------------------------------------------------------------------
@dataclass
class Animale:
	id: str
	nome: str
	size: tuple  # larghezza, altezza al garrese, lunghezza (m)
	pelo: str
	muso: str = "muso"
	extra: dict = field(default_factory=dict)
	behaviour: dict = field(default_factory=dict)
	loot: dict = field(default_factory=dict)
	# Modello CC0 al posto di quello generato (tools/modelli/importa_cc0.py lo scarica in
	# assets/modelli/animali/cc0/): {"file": "mucca.fbx", "scala": 0.27}. Il modello guarda
	# verso +Z: la scena che lo avvolge lo gira verso −Z e lo porta alla misura giusta.
	cc0: dict = field(default_factory=dict)


def _sagoma(m: Mesh, x0: float, x1: float, pts_yz: list, color) -> None:
	"""Prisma largo da x0 a x1 la cui sagoma vista di lato (y, z) è un poligono convesso."""
	m.extrude([(x0, y, z) for y, z in pts_yz], (x1 - x0, 0.0, 0.0), color)


def quadrupede(a: Animale) -> Mesh:
	"""Un quadrupede low-poly: testa verso −Z (il davanti in Godot), zampe a terra a y=0.
	Corpo a botte (petto più alto della groppa), collo che unisce testa e corpo, zampe a due
	pezzi con lo zoccolo scuro, occhi e naso: le facce restano piane, ma la sagoma si legge."""
	m = Mesh()
	w, h, L = a.size
	e = a.extra
	leg_h = h * e.get("zampe", 0.5)
	body_h = h - leg_h
	lw = w * 0.24
	pelo = a.pelo
	zampa = e.get("colore_zampe", pelo)
	# zampe: coscia più larga, stinco sottile, zoccolo scuro
	hoof = min(0.05, leg_h * 0.12)
	for sx in (-1, 1):
		for sz in (-1, 1):
			cx, cz = sx * (w / 2 - lw * 0.7), sz * (L / 2 - lw * 1.3)
			front = sz < 0
			top = leg_h + 0.04
			mid = leg_h * 0.45
			m.box((cx - lw * 0.55, mid, cz - lw * 0.6), (cx + lw * 0.55, top, cz + lw * 0.6), zampa)
			k = 0.38 if front else 0.34
			m.box((cx - lw * k, hoof, cz - lw * k), (cx + lw * k, mid + 0.01, cz + lw * k), zampa)
			m.box((cx - lw * 0.46, 0.0, cz - lw * 0.46), (cx + lw * 0.46, hoof, cz + lw * 0.5), "muso")
	# corpo a botte: sagoma di lato estrusa per tutta la larghezza
	y0, y1 = leg_h, h
	_sagoma(m, -w / 2, w / 2, [
		(y0 + body_h * 0.12, -L / 2), (y1, -L / 2 + L * 0.07), (y1 - body_h * 0.05, L / 2 - L * 0.08),
		(y1 - body_h * 0.14, L / 2), (y0 + body_h * 0.3, L / 2 - L * 0.02), (y0, L / 2 - L * 0.2), (y0, -L / 2 + L * 0.22),
	], pelo)
	if "macchie" in e:
		for x, z in ((0.3, -0.2), (-0.3, 0.15), (0.1, 0.3)):
			m.box((w * x - w * 0.14, h - 0.002, L * z - L * 0.09), (w * x + w * 0.14, h + 0.004, L * z + L * 0.09), e["macchie"])
			m.box((w / 2 - 0.002, leg_h + body_h * 0.3, L * z - L * 0.08), (w / 2 + 0.004, leg_h + body_h * 0.75, L * z + L * 0.08), e["macchie"])
	# testa e collo
	hs = e.get("testa", 0.45) * h
	hy = h - hs * 0.2 if not e.get("testa_bassa") else leg_h + body_h * 0.3
	hz = -L / 2 - hs * 0.3
	nk = hs * 0.42
	_sagoma(m, -nk, nk, [(y1 - body_h * 0.05, -L / 2 + L * 0.2), (y1, -L / 2 + L * 0.05), (hy + hs * 0.35, hz + hs * 0.2), (hy - hs * 0.45, hz + hs * 0.3), (y0 + body_h * 0.4, -L / 2 + L * 0.02)], pelo)
	hx = hs * 0.45
	_sagoma(m, -hx, hx, [(hy - hs * 0.5, hz - hs * 0.45), (hy + hs * 0.4, hz - hs * 0.4), (hy + hs * 0.42, hz + hs * 0.45), (hy - hs * 0.5, hz + hs * 0.5)], pelo)
	# muso che si restringe
	sl = e.get("muso_lungo", 0.4) * hs
	mc = a.muso if e.get("muso_colore", True) else pelo
	_sagoma(m, -hs * 0.26, hs * 0.26, [(hy - hs * 0.45, hz - hs * 0.45 - sl), (hy - hs * 0.08, hz - hs * 0.45 - sl * 0.85), (hy - hs * 0.04, hz - hs * 0.4), (hy - hs * 0.5, hz - hs * 0.4)], mc)
	m.box((-hs * 0.1, hy - hs * 0.2, hz - hs * 0.45 - sl - 0.004), (hs * 0.1, hy - hs * 0.05, hz - hs * 0.45 - sl + 0.01), "orbita")  # naso
	# occhi
	for sx in (-1, 1):
		ex = sx * (hx + 0.003)
		m.box((ex - 0.006, hy + hs * 0.12, hz - hs * 0.28), (ex + 0.006, hy + hs * 0.27, hz - hs * 0.14), "orbita")
	# orecchie
	ear = e.get("orecchie", 0.3) * hs
	for sx in (-1, 1):
		m.obox((sx * hs * 0.32, hy + hs * 0.4 + ear / 2, hz + hs * 0.25), (1, 0, 0), (sx * 0.25, 1, 0.1), ear * 0.4, ear, 0.012, e.get("colore_orecchie", pelo))
	# corna
	if "corna" in e:
		for sx in (-1, 1):
			m.obox((sx * hs * 0.25, hy + hs * 0.5 + e["corna"] / 2, hz + hs * 0.1), (1, 0, 0), (sx * 0.3, 1, 0.4), 0.02, e["corna"], 0.02, "corno")
	# zanne
	if e.get("zanne"):
		for sx in (-1, 1):
			m.obox((sx * hs * 0.27, hy - hs * 0.15, hz - hs * 0.45 - sl * 0.7), (1, 0, 0), (sx * 0.3, 1, -0.3), 0.012, hs * 0.25, 0.012, "osso")
	# coda
	t = e.get("coda", 0.25) * L
	su = 1.2 if e.get("coda_su") else -0.7  # il gatto la tiene alta, gli altri la lasciano cadere
	m.obox((0, h - 0.06 - (0 if su > 0 else t * 0.3), L / 2 + t * 0.4), (1, 0, 0), (0, su, 1), 0.035, t, 0.035, e.get("colore_coda", pelo))
	# collare
	if e.get("collare"):
		m.box((-nk * 1.05, hy - hs * 0.5, hz + hs * 0.3), (nk * 1.05, hy - hs * 0.25, hz + hs * 0.5), "collare_rosso")
	return m


ANIMALI = [
	Animale("cinghiale", "Cinghiale", (0.45, 0.8, 1.2), "pelo_cinghiale", extra={"zampe": 0.35, "testa": 0.55, "muso_lungo": 0.6, "zanne": True, "orecchie": 0.25, "coda": 0.15},
		behaviour={"walk_speed": 1.3, "run_speed": 6.5, "health": 120.0, "flee_distance": 14.0, "wander_radius": 30.0, "sleep_from": 9, "sleep_to": 17, "charges_when_hurt": True, "charge_damage": 20.0, "sound": "cinghiale"},
		loot={"carne_cruda": 4, "zanna_di_cinghiale": 2}),
	Animale("lepre", "Lepre", (0.18, 0.3, 0.5), "pelo_lepre", "pelo_lepre", extra={"zampe": 0.35, "testa": 0.5, "orecchie": 1.3, "coda": 0.12, "colore_coda": "bianco"},
		behaviour={"walk_speed": 1.0, "run_speed": 9.0, "health": 15.0, "flee_distance": 10.0, "wander_radius": 20.0, "sleep_from": 10, "sleep_to": 16},
		loot={"carne_cruda": 1, "pelle_di_lepre": 1}),
	Animale("gatto", "Gatto della piazza", (0.14, 0.28, 0.42), "pelo_gatto", "pelo_gatto", extra={"zampe": 0.45, "testa": 0.45, "muso_lungo": 0.15, "orecchie": 0.45, "coda": 0.8, "coda_su": True, "macchie": "bianco"},
		behaviour={"walk_speed": 0.7, "run_speed": 5.0, "health": 15.0, "flee_distance": 2.5, "wander_radius": 14.0, "sleep_from": 13, "sleep_to": 16, "sound": "",
			"pet_name": "il gatto", "pet_reaction": "fa le fusa", "pet_sound": "fusa"},
		loot={}),
	Animale("cane_ottavio", "Otto, il cane di Ottavio", (0.22, 0.55, 0.75), "pelo_cane", extra={"zampe": 0.5, "testa": 0.45, "muso_lungo": 0.6, "orecchie": 0.4, "coda": 0.4, "collare": True},
		behaviour={"walk_speed": 1.4, "run_speed": 6.0, "health": 40.0, "wander_radius": 6.0, "owner_id": "ottavio", "sleep_from": 23, "sleep_to": 6, "sound": "cane",
			"pet_name": "Otto", "pet_reaction": "scodinzola tutto contento"},
		loot={"collare": 1}),
	Animale("maiale_ernesto", "La Contessa, il maiale da tartufi di Ernesto", (0.4, 0.6, 1.0), "rosa_maiale", "rosa_maiale", extra={"zampe": 0.3, "testa": 0.5, "muso_lungo": 0.35, "orecchie": 0.35, "coda": 0.1},
		behaviour={"walk_speed": 1.0, "run_speed": 3.0, "health": 80.0, "wander_radius": 6.0, "owner_id": "ernesto", "sleep_from": 21, "sleep_to": 6, "truffle_finder": True, "sound": "maiale",
			"pet_name": "la Contessa", "pet_reaction": "grugnisce contenta"},
		loot={"carne_cruda": 5}, cc0={"file": "maiale.fbx", "scala": 0.17}),
	Animale("mucca", "Mucca", (0.6, 1.35, 1.9), "pezzato_mucca", "rosa_maiale", extra={"zampe": 0.45, "testa": 0.38, "muso_lungo": 0.5, "orecchie": 0.3, "corna": 0.12, "macchie": "nero", "coda": 0.4, "testa_bassa": True},
		behaviour={"walk_speed": 0.5, "run_speed": 2.5, "health": 200.0, "wander_radius": 7.0, "sound": "mucca", "sleep_from": 21, "sleep_to": 5,
			"pet_name": "la mucca", "pet_reaction": "ti annusa la mano"},
		loot={"carne_cruda": 8}, cc0={"file": "mucca.fbx", "scala": 0.27}),
	# pecore e cavallo della cascina (modelli di Quaternius, dicembre 2026)
	Animale("pecora", "Pecora", (0.4, 0.8, 1.0), "bianco",
		behaviour={"walk_speed": 0.6, "run_speed": 3.5, "health": 45.0, "flee_distance": 3.0, "wander_radius": 7.0, "sound": "pecora", "sleep_from": 21, "sleep_to": 5,
			"pet_name": "la pecora", "pet_reaction": "bela e si lascia grattare la lana"},
		loot={"carne_cruda": 3}, cc0={"file": "pecora.fbx", "scala": 0.2}),
	Animale("cavallo", "Cavallo", (0.6, 1.6, 2.2), "pelo_cane",
		behaviour={"walk_speed": 0.8, "run_speed": 6.0, "health": 220.0, "flee_distance": 4.0, "wander_radius": 9.0, "sound": "cavallo", "sleep_from": 22, "sleep_to": 5, "rideable": True,
			"pet_name": "il cavallo", "pet_reaction": "sbuffa e abbassa il muso"},
		loot={"carne_cruda": 9}, cc0={"file": "cavallo.fbx", "scala": 0.28}),
	Animale("capra", "Capra", (0.3, 0.75, 0.9), "pelo_capra", extra={"zampe": 0.5, "testa": 0.42, "muso_lungo": 0.5, "orecchie": 0.35, "corna": 0.18, "coda": 0.12},
		behaviour={"walk_speed": 0.7, "run_speed": 4.0, "health": 50.0, "flee_distance": 3.0, "wander_radius": 7.0, "sound": "capra", "sleep_from": 21, "sleep_to": 5,
			"pet_name": "la capra", "pet_reaction": "ti dà una testata affettuosa"},
		loot={"carne_cruda": 3}),
	# la capra di Tóni il margaro (scheda 14, N7): bianca, col collare, lo segue dappertutto
	Animale("bianchina", "Bianchina, la capra di Tóni", (0.28, 0.72, 0.85), "bianco", extra={"zampe": 0.5, "testa": 0.42, "muso_lungo": 0.5, "orecchie": 0.35, "corna": 0.15, "coda": 0.12, "collare": True},
		behaviour={"walk_speed": 1.2, "run_speed": 4.0, "health": 50.0, "flee_distance": 2.0, "wander_radius": 3.0, "owner_id": "toni", "follows_owner": True, "sound": "capra", "sleep_from": 21, "sleep_to": 5,
			"pet_name": "Bianchina", "pet_reaction": "ti bruca la manica e poi torna da Tóni"},
		loot={"collare": 1}),
]


# --- Scrittura dei file -------------------------------------------------------------------
def _ids(xs) -> str:
	return ", ".join(f'&"{x}"' for x in xs)


def _item_tres(id_: str, name: str, desc: str, weight: float, tags, volume: float) -> str:
	return f'''[gd_resource type="Resource" script_class="ItemDefinition" load_steps=2 format=3]

[ext_resource type="Script" path="res://sim/inventory/item_definition.gd" id="1_def"]

[resource]
script = ExtResource("1_def")
id = &"{id_}"
display_name = "{name}"
description = "{desc}"
weight = {weight}
volume = {volume}
scene_path = "res://assets/oggetti/{id_}.tscn"
tags = Array[StringName]([{_ids(tags)}])
'''


def _tags(s: Specie) -> list:
	tags = [s.kind]
	if s.kind != "fiore":
		tags.insert(0, "cibo")
	if s.edibility in ("tossico", "mortale", "psicoattivo"):
		tags.append("velenoso")
	tags.append(s.edibility)
	return tags


def _species_tres(s: Specie) -> str:
	eff, onset, dur, dmg = s.effect
	river = {"": 0, "vicino": 1, "lontano": 2}[s.river]
	return f'''[gd_resource type="Resource" script_class="NatureSpecies" load_steps=2 format=3]

[ext_resource type="Script" path="res://sim/nature/nature_species.gd" id="1_spec"]

[resource]
script = ExtResource("1_spec")
item_id = &"{s.id}"
scientific_name = "{s.sci}"
common_name = "{s.comune}"
kind = &"{s.kind}"
edibility = &"{s.edibility}"
months = Array[int]([{", ".join(str(x) for x in s.months)}])
min_altitude = {float(s.alt[0])}
max_altitude = {float(s.alt[1])}
hosts = Array[StringName]([{_ids(s.hosts)}])
needs_pasture = {"true" if s.pasture == "serve" else "false"}
avoids_pasture = {"true" if s.pasture == "evita" else "false"}
river = {river}
river_distance = {float(s.river_m)}
abundance = {float(s.abundance)}
cluster_min = {s.cluster[0]}
cluster_max = {s.cluster[1]}
found_by = &"{s.found_by}"
effect = &"{eff}"
onset_hours = {float(onset)}
duration_hours = {float(dur)}
damage = {float(dmg)}
'''


# Campi dell'AnimalDefinition che sono testi a schermo (String), non id (StringName).
# Carezze: pet_name = come si chiama nel suggerimento ("E: accarezza il gatto"),
# pet_reaction = cosa fa quando lo accarezzi (vuoto = selvatico, non si lascia toccare),
# pet_sound = il verso in quel momento (se manca, il suo `sound`).
TESTI_ANIMALE = {"pet_name", "pet_reaction"}


def _animal_tres(a: Animale) -> str:
	w, h, L = a.size
	lines = [
		'[gd_resource type="Resource" script_class="AnimalDefinition" load_steps=2 format=3]',
		"",
		'[ext_resource type="Script" path="res://sim/nature/animal_definition.gd" id="1_anim"]',
		"",
		"[resource]",
		'script = ExtResource("1_anim")',
		f'id = &"{a.id}"',
		f'display_name = "{a.nome}"',
		f'model_path = "res://assets/modelli/animali/{a.id}.{"tscn" if a.cc0 else "glb"}"',
		f"body_size = Vector3({w}, {h}, {L})",
	]
	for k, v in a.behaviour.items():
		if isinstance(v, bool):
			lines.append(f"{k} = {'true' if v else 'false'}")
		elif isinstance(v, str) and k in TESTI_ANIMALE:
			lines.append(f'{k} = "{v}"')
		elif isinstance(v, str):
			lines.append(f'{k} = &"{v}"')
		else:
			lines.append(f"{k} = {v}")
	loot = ", ".join(f'"{k}": {v}' for k, v in a.loot.items())
	lines.append(f"loot = {{{loot}}}")
	return "\n".join(lines) + "\n"


def _cc0_scene(a: Animale) -> str:
	"""La scena che avvolge un modello CC0: girato verso −Z, alla scala decisa qui."""
	k = a.cc0["scala"]
	return f'''[gd_scene load_steps=2 format=3]

[ext_resource type="PackedScene" path="res://assets/modelli/animali/cc0/{a.cc0["file"]}" id="1_cc0"]

[node name="Modello" type="Node3D"]

[node name="CC0" parent="." instance=ExtResource("1_cc0")]
transform = Transform3D({-k}, 0, 0, 0, {k}, 0, 0, 0, {-k}, 0, 0, 0)
'''


def _centered(mesh: Mesh) -> Mesh:
	"""Gli oggetti hanno l'origine al centro (convenzione del cibo in genera_oggetti.py)."""
	mn, mx = mesh.bounds()
	c = [(mn[i] + mx[i]) / 2 for i in range(3)]
	return mesh.transformed(lambda p: (p[0] - c[0], p[1] - c[1], p[2] - c[2]))


def main() -> None:
	write_palette(ROOT / "assets" / "modelli" / "palette.png")
	for d in (OUT_GLB, OUT_ANIMALI_GLB, OUT_SCN, OUT_ITEMS, OUT_NATURA, OUT_ANIMALI):
		d.mkdir(parents=True, exist_ok=True)
	for s in SPECIE:
		mesh = _centered(s.model())
		item = Item(s.id, f"{s.sci} - {s.comune}", "cibo", s.weight, s.model)
		save_glb(OUT_GLB / f"{s.id}.glb", [("Modello", mesh, True)], "../palette.png")
		(OUT_SCN / f"{s.id}.tscn").write_text(_scene(item, mesh))
		(OUT_ITEMS / f"{s.id}.tres").write_text(_item_tres(s.id, item.name, s.desc, s.weight, _tags(s), volume_litri(mesh)))
		(OUT_NATURA / f"{s.id}.tres").write_text(_species_tres(s))
		print(f"{s.id}: {mesh.triangle_count()} triangoli")
	for id_, name, cat, weight, model, desc, extra in BOTTINO:
		mesh = _centered(model())
		item = Item(id_, name, cat, weight, model)
		save_glb(OUT_GLB / f"{id_}.glb", [("Modello", mesh, True)], "../palette.png")
		(OUT_SCN / f"{id_}.tscn").write_text(_scene(item, mesh))
		(OUT_ITEMS / f"{id_}.tres").write_text(_item_tres(id_, name, desc, weight, (cat, *extra), volume_litri(mesh)))
		print(f"{id_}: {mesh.triangle_count()} triangoli")
	for a in ANIMALI:
		if a.cc0:
			for old in (f"{a.id}.glb", f"{a.id}.glb.import"):
				(OUT_ANIMALI_GLB / old).unlink(missing_ok=True)
			(OUT_ANIMALI_GLB / f"{a.id}.tscn").write_text(_cc0_scene(a))
			(OUT_ANIMALI / f"{a.id}.tres").write_text(_animal_tres(a))
			print(f"animale {a.id}: modello CC0 {a.cc0['file']}")
			continue
		mesh = quadrupede(a)
		save_glb(OUT_ANIMALI_GLB / f"{a.id}.glb", [("Modello", mesh, True)], "../palette.png")
		(OUT_ANIMALI / f"{a.id}.tres").write_text(_animal_tres(a))
		print(f"animale {a.id}: {mesh.triangle_count()} triangoli")


if __name__ == "__main__":
	main()
