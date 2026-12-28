"""Zone della valle e posizione degli alberi, scritte in data/terreno/valle.json.

Uso (dalla cartella del progetto, prima di genera_paese.py):
    python3 tools/modelli/valle.py

Il file JSON serve a due cose:
- `world/pineta.gd` pianta gli alberi esattamente dove dice "alberi";
- `sim/world/terrain_zones.gd` risponde a "che zona è qui? che alberi ci sono vicino?"
  (lo usano funghi, flora e fauna: vedi docs/MODELLI.md, sezione "Zone della valle").

Zone (in ordine di priorità):
- "torrente": entro 12 m dal torrente e sotto i 60 m di quota (pioppi e betulle);
- "pascolo": i prati concimati attorno alla cascina (PASCOLI);
- "paese": la conca del paese (entro 34 m dalla fontana);
- per quota (metri di gioco sopra la piazza; s.l.m. = 800 + 4 × quota):
  "bassa" (< 20 m: castagni, faggi, betulle, querce), "media" (20–60 m: faggi e abeti),
  "alta" (60–190 m: abeti rossi e larici), "alpeggio" (> 190 m: niente alberi).
"""
from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))

import terreno as T  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "data" / "terreno" / "valle.json"

# Modelli degli alberi (assets/modelli/paesaggio/<nome>.glb), nell'ordine usato nel JSON.
TREE_KINDS = ["abete_alto", "abete_medio", "abete_basso", "larice", "betulla", "faggio", "castagno", "quercia", "pioppo"]
# Specie (nome per il gioco) di ogni modello: abete_alto e abete_basso sono abeti rossi,
# abete_medio è l'abete bianco.
SPECIES = {
	"abete_alto": "abete_rosso", "abete_basso": "abete_rosso", "abete_medio": "abete_bianco",
	"larice": "larice", "betulla": "betulla", "faggio": "faggio", "castagno": "castagno",
	"quercia": "quercia", "pioppo": "pioppo",
}
# Peso di ogni modello in ogni zona.
ZONE_TREES = {
	"torrente": {"pioppo": 4, "betulla": 3, "faggio": 0.5},
	"bassa": {"castagno": 4, "faggio": 3, "betulla": 2, "quercia": 1.5, "abete_medio": 0.5},
	"media": {"faggio": 3, "abete_medio": 3, "abete_alto": 2, "abete_basso": 1, "castagno": 0.5, "larice": 0.5},
	"alta": {"abete_alto": 4, "abete_basso": 2, "larice": 3, "abete_medio": 1},
	"pascolo": {"betulla": 0.3},
}
ZONE_DENSITY = {"torrente": 0.9, "bassa": 1.0, "media": 1.0, "alta": 0.85, "pascolo": 0.06}
BANDS = [("bassa", 20.0), ("media", 60.0), ("alta", 190.0)]  # quota massima di ogni fascia
TREE_LINE = 190.0
VILLAGE_R = 34.0

# Arbusti del sottobosco (assets/modelli/paesaggio/arbusto_<nome>.glb), nell'ordine del JSON.
# Solo decorazione: si cammina attraverso, la simulazione non li legge.
SHRUB_KINDS = ["nocciolo", "rovo", "felce", "ginepro", "rododendro", "sambuco", "ciuffo"]
ZONE_SHRUBS = {
	"torrente": {"sambuco": 3, "rovo": 3, "felce": 2, "nocciolo": 1, "ciuffo": 2},
	"bassa": {"nocciolo": 3, "rovo": 3, "felce": 4, "sambuco": 1, "ciuffo": 3},
	"media": {"felce": 4, "nocciolo": 2, "rovo": 1, "ginepro": 1, "ciuffo": 2},
	"alta": {"ginepro": 3, "rododendro": 3, "felce": 1, "ciuffo": 2},
	"alpeggio": {"rododendro": 2, "ginepro": 2, "ciuffo": 4},
	"pascolo": {"ciuffo": 5, "rovo": 0.4},
}
# quanti arbusti, in proporzione, per zona (il bosco basso è il più fitto)
SHRUB_DENSITY = {"torrente": 1.0, "bassa": 1.0, "media": 0.75, "alta": 0.5, "alpeggio": 0.25, "pascolo": 0.35}

# Cascina: posizione, rotazione (il davanti guarda la strada, verso est) e pascoli concimati.
CASCINA = (-62.0, 40.0, math.pi / 2)
PASCOLI = [(-62.0, 62.0, 16.0), (-80.0, 40.0, 14.0), (-60.0, 20.0, 10.0)]  # x, z, raggio
RECINTO = (-62.0, 62.0)  # centro dello steccato del pascolo (26 x 20 m)
# Radure senza alberi: (x, z, raggio). Stalla di Ottavio, piazzale e imbocco della miniera, legnaia nel bosco, cascina.
# Edifici fuori dal paese da tenere sgombri (x, z, raggio): gli alberi e gli arbusti che ci
# cadrebbero sopra si tolgono dopo averli sparsi, così il resto del bosco non cambia.
# L'armeria (genera_armeria.py, messa da genera_paese.py in terreno.ARMERIA, a nord).
# La baita del margaro con il recinto della capra (genera_paese.py, BAITA).
# Il riparo di Bill e la fermata della corriera (genera_paese.py, RIPARO e FERMATA):
# un cespuglio copriva la tettoia (05/12/2026).
SGOMBRI = [(T.ARMERIA[0], T.ARMERIA[1], 7.5), (-49.0, -22.0, 9.0), (-6.0, 47.5, 4.0), (3.6, 43.0, 3.5),
	# le case fuori dalla piazza (genera_paese.py, LAYOUT)
	(11.8, 33.0, 12.0), (-13.0, 35.5, 12.5), (12.0, -35.5, 11.0), (-12.0, -37.5, 11.0), (-31.0, -19.5, 10.0), (30.5, -21.0, 12.0), (31.5, 18.5, 12.0)]
RADURE = [(31.0, 1.1, 13.0), (-22.0, -72.0, 9.0), (T.MINE[0], T.MINE[1], 10.0), (-29.7, -26.8, 3.0), (CASCINA[0], CASCINA[1], 13.0), (RECINTO[0], RECINTO[1], 16.0),
	(T.ARENA[0], T.ARENA[1], T.ARENA_COLLAR * 1.5)]  # la cava dell'arena con il suo bordo


def zone_at(x: float, z: float) -> str:
	alt = float(T.height(x, z))
	if abs(x - float(T.river_x(z))) < 12.0 and alt < 60.0:
		return "torrente"
	for px, pz, r in PASCOLI:
		if math.hypot(x - px, z - pz) < r:
			return "pascolo"
	if math.hypot(x, z) < VILLAGE_R:
		return "paese"
	for name, top in BANDS:
		if alt < top:
			return name
	return "alpeggio"


def _slope_deg(x: float, z: float) -> float:
	e = 1.5
	dx = float(T.height(x + e, z) - T.height(x - e, z)) / (2 * e)
	dz = float(T.height(x, z + e) - T.height(x, z - e)) / (2 * e)
	return math.degrees(math.atan(math.hypot(dx, dz)))


def _near_road(x: float, z: float, margin: float = 5.0) -> bool:
	return abs(z) > 6.0 and abs(x - float(T.valley_x(z))) < T.ROAD_W / 2 + margin


def place_trees(count: int = 3400, inner: float = VILLAGE_R, outer: float = 480.0, clearings=tuple(RADURE), seed: int = 1974) -> list:
	"""Alberi: [x, y, z, indice del modello, scala, rotazione]."""
	rng = random.Random(seed)
	trees = []
	attempts = 0
	while len(trees) < count and attempts < count * 30:
		attempts += 1
		r = math.sqrt(rng.uniform(inner * inner, outer * outer))
		a = rng.uniform(0, math.tau)
		x, z = math.cos(a) * r, math.sin(a) * r
		if any(math.hypot(x - cx, z - cz) < cr for cx, cz, cr in clearings):
			continue
		if _near_road(x, z) or abs(x - float(T.river_x(z))) < 5.0 or float(T.path_distance(x, z)) < 3.0:
			continue
		zone = zone_at(x, z)
		if zone in ("paese", "alpeggio") or rng.random() > ZONE_DENSITY.get(zone, 1.0):
			continue
		if _slope_deg(x, z) > 38.0:
			continue
		# macchie: a tratti una specie domina, così il bosco non è un miscuglio uniforme
		weights = dict(ZONE_TREES[zone])
		patch = T.NOISE(x / 60.0 + 300.0, z / 60.0)
		for kind in weights:
			if kind in ("castagno", "faggio", "quercia") and patch > 0.6:
				weights[kind] *= 2.0
			if kind in ("abete_alto", "abete_medio") and patch < 0.35:
				weights[kind] *= 2.0
		kinds = list(weights)
		kind = rng.choices(kinds, [weights[k] for k in kinds])[0]
		y = float(T.height(x, z)) - 0.3
		s = rng.uniform(0.6, 1.2)
		trees.append([round(x, 2), round(y, 2), round(z, 2), TREE_KINDS.index(kind), round(s, 3), round(rng.uniform(0, math.tau), 3)])
	return trees


def _grid_height(x: float, z: float) -> float:
	"""La quota come la legge TerrainZones: interpolata tra i vertici della griglia di valle.json."""
	fx, fz = (x + T.SIZE / 2) / T.CELL, (z + T.SIZE / 2) / T.CELL
	i, j = math.floor(fx), math.floor(fz)
	tx, tz = fx - i, fz - j
	x0, z0 = -T.SIZE / 2 + i * T.CELL, -T.SIZE / 2 + j * T.CELL
	h = T.height(np.array([x0, x0 + T.CELL, x0, x0 + T.CELL]), np.array([z0, z0, z0 + T.CELL, z0 + T.CELL]))
	return float((h[0] * (1 - tx) + h[1] * tx) * (1 - tz) + (h[2] * (1 - tx) + h[3] * tx) * tz)


def place_shrubs(trees: list, count: int = 7000, inner: float = VILLAGE_R + 2.0, outer: float = 330.0, seed: int = 1975) -> list:
	"""Arbusti: [x, y, z, indice in SHRUB_KINDS, scala, rotazione]. Più fitti sotto gli alberi
	e in macchie; mai su strade, sentieri, torrente o radure."""
	rng = random.Random(seed)
	cell = 8.0
	near: dict = {}
	for t in trees:
		key = (int(t[0] // cell), int(t[2] // cell))
		near[key] = near.get(key, 0) + 1
	out = []
	attempts = 0
	while len(out) < count and attempts < count * 30:
		attempts += 1
		r = math.sqrt(rng.uniform(inner * inner, outer * outer))
		a = rng.uniform(0, math.tau)
		x, z = math.cos(a) * r, math.sin(a) * r
		if any(math.hypot(x - cx, z - cz) < cr for cx, cz, cr in RADURE):
			continue
		if _near_road(x, z, 1.5) or abs(x - float(T.river_x(z))) < 3.5 or float(T.path_distance(x, z)) < 1.6:
			continue
		zone = zone_at(x, z)
		if zone not in ZONE_SHRUBS:
			continue
		trees_here = near.get((int(x // cell), int(z // cell)), 0)
		patch = float(T.NOISE(x / 30.0 + 500.0, z / 30.0))
		chance = SHRUB_DENSITY[zone] * (0.35 + 0.35 * min(trees_here, 2) + patch)
		if rng.random() > chance * 0.7:
			continue
		if _slope_deg(x, z) > 42.0:
			continue
		weights = ZONE_SHRUBS[zone]
		kinds = list(weights)
		kind = rng.choices(kinds, [weights[k] for k in kinds])[0]
		y = float(T.height(x, z)) - 0.08
		if abs(_grid_height(x, z) - y) > 3.0:
			continue  # scarpata (pianori, tagli dei sentieri): la griglia di valle.json sbaglia troppo
		s = rng.uniform(0.7, 1.3)
		out.append([round(x, 2), round(y, 2), round(z, 2), SHRUB_KINDS.index(kind), round(s, 3), round(rng.uniform(0, math.tau), 3)])
	return out


def _cleared(x: float, z: float) -> bool:
	return any(math.hypot(x - cx, z - cz) < cr for cx, cz, cr in SGOMBRI)


def _wet(x: float, z: float, margin: float = 1.0) -> bool:
	"""Nell'acqua o sulla ghiaia? Le anse del torrente le scrive tools/modelli/fiume.py."""
	river = ROOT / "data" / "terreno" / "torrente.json"
	if not river.exists():
		return False
	rows = np.array(json.loads(river.read_text())["righe"])
	mid, half = (rows[:, 0:2] + rows[:, 2:4]) / 2, np.hypot(rows[:, 0] - rows[:, 2], rows[:, 1] - rows[:, 3]) / 2
	d = np.hypot(mid[:, 0] - x, mid[:, 1] - z)
	i = int(np.argmin(d))
	return bool(d[i] < half[i] + margin)


def export(clearings=tuple(RADURE)) -> dict:
	n = int(T.SIZE / T.CELL)
	xs = np.linspace(-T.SIZE / 2, T.SIZE / 2, n + 1)
	X, Z = np.meshgrid(xs, xs, indexing="ij")
	H = T.height(X, Z)
	river = [[round(float(T.river_x(z)), 2), round(float(T.river_level(z)), 2), round(float(z), 2)] for z in np.arange(-T.SIZE / 2 + 10, T.SIZE / 2 - 10, 6.0)]
	trees = place_trees(clearings=clearings)
	shrubs = place_shrubs(trees)
	trees = [t for t in trees if not _cleared(t[0], t[2])]
	shrubs = [t for t in shrubs if not _cleared(t[0], t[2]) and not _wet(t[0], t[2])]
	data = {
		"descrizione": "Zone della valle di Pianvecchio. Generato da tools/modelli/valle.py: non modificare a mano.",
		"size": T.SIZE,
		"cell": T.CELL,
		"n": n + 1,
		"heights": [round(float(h), 2) for h in H.flatten()],  # indice = i * n + j, con x = -size/2 + i*cell
		"river": river,  # punti [x, quota dell'acqua, z] lungo il torrente
		"river_half_width": T.RIVER_W / 2,
		"pastures": [[x, z, r] for x, z, r in PASCOLI],
		"village_radius": VILLAGE_R,
		"bands": [[name, top] for name, top in BANDS],
		"tree_kinds": TREE_KINDS,
		"species": [SPECIES[k] for k in TREE_KINDS],
		"trees": trees,
		"shrub_kinds": SHRUB_KINDS,
		"shrubs": shrubs,
		# strade e sentieri (per i test)
		# [[x, cima, z, fondo del fianco sinistro, fondo del destro], ...], mezza larghezza
		"strips": [[[[round(x, 2), round(y + lift, 3), round(z, 2), round(sec[2][1], 2), round(sec[3][1], 2)] for (x, y, z), sec in zip(pts, T.strip_sections(pts, half, lift))], half] for pts, half, lift, _c in T.CORRIDORS],
	}
	OUT.parent.mkdir(parents=True, exist_ok=True)
	OUT.write_text(json.dumps(data, separators=(",", ":")))
	return data


if __name__ == "__main__":
	d = export()
	from collections import Counter
	print(f"{OUT.relative_to(ROOT)}: {len(d['trees'])} alberi", Counter(TREE_KINDS[t[3]] for t in d["trees"]))
	print(f"{len(d['shrubs'])} arbusti", Counter(SHRUB_KINDS[t[3]] for t in d["shrubs"]))
