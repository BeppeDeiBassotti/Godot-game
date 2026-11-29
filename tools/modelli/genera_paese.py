"""Genera world/paese.tscn: la valle con il paese montato (case, piazza, strade, alberi, luoghi).

Uso (dalla cartella del progetto, dopo genera_case.py e genera_paesaggio.py):
    python3 tools/modelli/genera_paese.py

La scena contiene:
- "Navigazione" (NavigationRegion3D con world/navigazione.gd): terreno, case, arredo e
  pineta. All'avvio cuoce la navmesh, così gli NPC girano attorno ai muri ed entrano dalle porte;
- "Montagne" di sfondo;
- "Luoghi": i Marker3D con world/place_marker.gd (piazzetta, osteria, case, bosco, ...),
  messi nei punti giusti dentro e davanti alle case (vedi arredo_interni.arreda_casa).

Per spostare una casa cambia LAYOUT qui sotto e rilancia: i luoghi la seguono.
Rigenerare sovrascrive le modifiche fatte a mano nell'editor a paese.tscn.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import genera_case  # noqa: E402
import valle  # noqa: E402
from terreno import height  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "world" / "paese.tscn"
M = "res://assets/modelli/"
P = M + "paesaggio/"

# Edifici attorno alla piazza: (nome del modello, angolo in gradi, distanza dal centro).
# Angolo 0 = sud (+Z, da dove arriva la strada), 90 = est (+X), 180 = nord (strada per la miniera).
# Ogni edificio guarda la fontana.
LAYOUT = [
	("casa_giocatore", 34, 18.0),
	("casa_rosa", 68, 18.0),
	("casa_ottavio", 88, 31.0),
	("osteria", 106, 19.0),
	("casa_giulia", 148, 18.0),
	("chiesa", 222, 21.0),
	("casa_don_livio", 260, 18.0),
	("casa_ernesto", 305, 18.0),
]

# Luoghi dentro le case: (place_id, edificio, punto dell'edificio, tag, apertura, chiusura)
LUOGHI_CASE = [
	("osteria", "osteria", "bancone", ["acqua"], 11.0, 24.0),
	("chiesa", "chiesa", "dentro", [], 0.0, 24.0),
	# la fontanella di casa di Ernesto è il lavello: tag acqua, la preferisce alle altre
	("casa_ernesto", "casa_ernesto", "acqua", ["acqua", "casa"], 0.0, 24.0),
	("casa_rosa", "casa_rosa", "dentro", ["casa"], 0.0, 24.0),
	("casa_don_livio", "casa_don_livio", "dentro", ["casa"], 0.0, 24.0),
	("casa_giulia", "casa_giulia", "dentro", ["casa"], 0.0, 24.0),
	("casa_ottavio", "casa_ottavio", "dentro", ["casa"], 0.0, 24.0),
	("casa_giocatore", "casa_giocatore", "dentro", [], 0.0, 24.0),
]

BOSCO = (-29.7, -26.8)  # radura nel bosco a nord-ovest, dove si fa legna
MINIERA = (-22.0, -72.0)  # ingresso della miniera, a ovest della strada che sale a nord
FERMATA = (3.6, 36.0)  # fermata della corriera, sulla strada che arriva da sud


def rot_y(th: float, x: float, z: float) -> tuple[float, float]:
	"""Ruota un punto (x, z) del modello: il +Z del modello finisce in direzione (sin th, cos th)."""
	c, s = math.cos(th), math.sin(th)
	return x * c + z * s, -x * s + z * c


def tr(x: float, y: float, z: float, th: float = 0.0, s: float = 1.0) -> str:
	c, sn = math.cos(th) * s, math.sin(th) * s
	return f"Transform3D({c:.4f}, 0, {sn:.4f}, 0, {s:.4f}, 0, {-sn:.4f}, 0, {c:.4f}, {x:.3f}, {y:.3f}, {z:.3f})"


def polar(r: float, deg: float) -> tuple[float, float]:
	a = math.radians(deg)
	return r * math.sin(a), r * math.cos(a)


def face_center(x: float, z: float) -> float:
	return math.atan2(-x, -z)


def ground(x: float, z: float) -> float:
	return float(height(x, z))


class Scene:
	def __init__(self) -> None:
		self.ext: list[str] = []
		self.ids: dict[str, str] = {}
		self.nodes: list[str] = []
		self.subs: list[str] = []  # sub_resource (forme delle porte), prima dei nodi

	def res(self, path: str, typ: str = "PackedScene") -> str:
		if path not in self.ids:
			i = f"{len(self.ext) + 1}_{Path(path).stem}"
			self.ids[path] = i
			self.ext.append(f'[ext_resource type="{typ}" path="{path}" id="{i}"]')
		return self.ids[path]

	def node(self, text: str) -> None:
		self.nodes.append(text.strip("\n") + "\n")

	def instance(self, name: str, parent: str, path: str, transform: str) -> None:
		self.node(f'[node name="{name}" parent="{parent}" instance=ExtResource("{self.res(path)}")]\ntransform = {transform}')

	def label(self, name: str, parent: str, transform: str, text: str, size: int = 64, pixel: float = 0.004, color: str = "Color(0.1, 0.1, 0.12, 1)") -> None:
		self.node(
			f'[node name="{name}" type="Label3D" parent="{parent}"]\ntransform = {transform}\n'
			f'pixel_size = {pixel}\nmodulate = {color}\nfont_size = {size}\noutline_size = 0\ntext = "{text}"'
		)

	def place(self, place_id: str, x: float, y: float, z: float, tags: list[str], open_h: float = 0.0, close_h: float = 24.0) -> None:
		lines = [
			f'[node name="{place_id}" type="Marker3D" parent="Luoghi"]',
			f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x:.3f}, {y:.3f}, {z:.3f})",
			f'script = ExtResource("{self.res("res://world/place_marker.gd", "Script")}")',
			f'place_id = &"{place_id}"',
		]
		if tags:
			lines.append("tags = Array[StringName]([" + ", ".join(f'&"{t}"' for t in tags) + "])")
		if open_h != 0.0 or close_h != 24.0:
			lines.append(f"open_hour = {open_h}")
			lines.append(f"close_hour = {close_h}")
		self.node("\n".join(lines))


# Serrature delle case: la chiave ha id "chiave_<lock_id>" (data/items/, la crea il sistema delle chiavi).
SERRATURE = {
	"casa_ernesto": "casa_ernesto", "casa_rosa": "casa_rosa", "casa_don_livio": "casa_don_livio",
	"casa_giulia": "casa_giulia", "casa_ottavio": "casa_ottavio", "casa_giocatore": "casa_giocatore",
}
# Chi abita in ogni casa (proprietario degli oggetti nei contenitori).
ABITANTI = {
	"casa_ernesto": "ernesto", "casa_rosa": "rosa", "casa_don_livio": "don_livio",
	"casa_giulia": "giulia", "casa_ottavio": "ottavio", "casa_giocatore": "player",
}
# Cosa c'è nei contenitori di ogni casa all'inizio. Una copia della chiave di casa sta
# sempre dentro casa; l'altra la porta addosso il proprietario.
CONTENUTI = {
	"casa_ernesto": {
		"frigo": ["patata", "patata", "cipolla", "cavolo"],
		"credenza": ["coltello", "lettera_ines", "chiave_casa_ernesto"],
		"comodino": ["foto_squadra_1974", "chiave_cantina_ernesto"],
		"baule": ["rotolo_banconote", "sega"],
	},
	"casa_rosa": {
		"frigo": ["pomodoro", "uva", "mela", "mela"],
		"credenza": ["lettere_altrui", "chiave_casa_rosa"],
		"comodino": ["offerta_societa"],
		"baule": ["cassa_osteria"],
	},
	"casa_don_livio": {
		"frigo": ["patata", "carota"],
		"credenza": ["busta_offerte", "chiave_casa_don_livio"],
		"comodino": ["diario_parroco"],
		"baule": ["foto_seminario"],
	},
	"casa_giulia": {
		"frigo": ["pomodoro", "mela", "pera"],
		"credenza": ["lettera_licenziamento", "chiave_casa_giulia"],
		"comodino": ["taccuino_giulia", "foto_nonno"],
		"baule": ["cacciavite"],
	},
	"casa_ottavio": {
		"comodino": ["foto_ginevra"],
		"baule": ["barattolo_monete", "chiave_casa_ottavio", "scatola_cartucce"],
	},
	"casa_giocatore": {
		"credenza": ["lettera_zia", "chiave_casa_giocatore"],
	},
}
NOMI_CONTENITORI = {"frigo": "Frigorifero", "credenza": "Credenza", "comodino": "Comodino", "baule": "Baule"}
# Edifici con le luci alle finestre (il luogo è lo stesso nome dell'edificio).
LUCI = ["casa_ernesto", "casa_rosa", "casa_don_livio", "casa_giulia", "casa_ottavio", "osteria"]


def _basis(x_axis, y_axis) -> list[tuple]:
	"""Colonne di una base destrorsa con X e Y dati: Z = X × Y."""
	zx = (x_axis[1] * y_axis[2] - x_axis[2] * y_axis[1], x_axis[2] * y_axis[0] - x_axis[0] * y_axis[2], x_axis[0] * y_axis[1] - x_axis[1] * y_axis[0])
	return [x_axis, y_axis, zx]


def _tr_basis(cols: list[tuple], o: tuple) -> str:
	X, Y, Z = cols
	v = [X[0], Y[0], Z[0], X[1], Y[1], Z[1], X[2], Y[2], Z[2]]
	return "Transform3D(" + ", ".join(f"{a:.4f}" for a in v) + f", {o[0]:.3f}, {o[1]:.3f}, {o[2]:.3f})"


def _rot_vec(th: float, v: tuple) -> tuple:
	x, z = rot_y(th, v[0], v[2])
	return (x, v[1], z)


def porta(sc: "Scene", node_name: str, glb: str, d: dict, place: tuple, props: dict, axis=(0.0, 1.0, 0.0)) -> None:
	"""Una porta (world/porta.gd) dal cardine annotato nel modello della casa.
	place = (x, z, th) della casa; d = {"hinge", "u", "width", "height", e "open" o "n"}."""
	hx, hz, th = place
	u = _rot_vec(th, d["u"])
	ax = _rot_vec(th, axis)
	cols = _basis(u, ax)
	lx, lz = rot_y(th, d["hinge"][0], d["hinge"][2])
	origin = (hx + lx, d["hinge"][1], hz + lz)
	# verso dove si apre: l'angolo positivo porta l'anta verso −Z locale
	open_dir = _rot_vec(th, d.get("open") or tuple(-c for c in d["n"]))
	sign = 1.0 if sum(a * b for a, b in zip(open_dir, cols[2])) < 0 else -1.0
	sid = f"forma_{node_name}"
	w, h = d["width"], d["height"]
	sc.subs.append(f'[sub_resource type="BoxShape3D" id="{sid}"]\nsize = Vector3({w:.3f}, {h:.3f}, 0.06)\n')
	lines = [
		f'[node name="{node_name}" type="AnimatableBody3D" parent="Porte"]',
		f"transform = {_tr_basis(cols, origin)}",
		f'script = ExtResource("{sc.res("res://world/porta.gd", "Script")}")',
		f'door_id = &"{node_name}"',
		f"open_angle_deg = {sign * props.pop('angle', 95.0):.1f}",
	]
	for k, v in props.items():
		if isinstance(v, bool):
			lines.append(f"{k} = {'true' if v else 'false'}")
		elif isinstance(v, str) and k.endswith("_id"):
			lines.append(f'{k} = &"{v}"')
		else:
			lines.append(f'{k} = "{v}"' if isinstance(v, str) else f"{k} = {v}")
	sc.node("\n".join(lines))
	sc.instance("Anta", f"Porte/{node_name}", f"{M}porte/{glb}.glb", "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)")
	sc.node(
		f'[node name="Forma" type="CollisionShape3D" parent="Porte/{node_name}"]\n'
		f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {w / 2:.3f}, {h / 2:.3f}, 0)\n"
		f'shape = SubResource("{sid}")'
	)


def scrivi_scene_contenitori() -> None:
	"""world/contenitori/<tipo>.tscn: corpo statico + modello + forma + world/contenitore.gd."""
	sys.path.insert(0, str(Path(__file__).parent))
	from arredo_interni import CONTENITORI
	out = ROOT / "world" / "contenitori"
	out.mkdir(parents=True, exist_ok=True)
	for kind, fn in CONTENITORI.items():
		_mesh, (w, h, d) = fn()
		cls = kind.capitalize()
		(out / f"{kind}.tscn").write_text(f"""[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://world/contenitore.gd" id="1_cont"]
[ext_resource type="PackedScene" path="res://assets/modelli/arredo/{kind}.glb" id="2_mod"]

[sub_resource type="BoxShape3D" id="BoxShape3D_cont"]
size = Vector3({w:.3f}, {h:.3f}, {d:.3f})

[node name="{cls}" type="StaticBody3D"]
script = ExtResource("1_cont")
display_name = "{NOMI_CONTENITORI[kind]}"

[node name="Modello" parent="." instance=ExtResource("2_mod")]

[node name="Forma" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {h / 2:.3f}, 0)
shape = SubResource("BoxShape3D_cont")
""")


def porte_e_contenitori(sc: "Scene", houses: dict, where: dict) -> None:
	scrivi_scene_contenitori()
	for name, house in houses.items():
		x, z, th, _p = where[name]
		public = name not in SERRATURE
		for k, d in enumerate(house.doors):
			props: dict = {"display_name": "Porta"}
			if public:
				props["start_open"] = True  # osteria e chiesa: aperte
			else:
				props["lock_id"] = SERRATURE[name]
			porta(sc, f"porta_{name}" + (f"_{k}" if k else ""), f"{name}_{k}", d, (x, z, th), props)
		if house.cellar:
			c = house.cellar
			porta(sc, f"cantina_{name.removeprefix('casa_')}", f"{name}_cantina", c["door"], (x, z, th),
				{"display_name": "Porta della cantina", "lock_id": "cantina_" + name.removeprefix("casa_"), "angle": 100.0})
			t = dict(c["trapdoor"], open=(0.0, 1.0, 0.0))
			porta(sc, f"botola_{name.removeprefix('casa_')}", f"{name}_botola", t, (x, z, th),
				{"display_name": "Botola", "lock_id": "botola_" + name.removeprefix("casa_"), "sealed": True,
				"sealed_text": "Chiusa con una catena e un lucchetto. Da sotto sale un'aria fredda.", "angle": 0.0},
				axis=t["axis"])
		# contenitori
		owner = ABITANTI.get(name, "")
		contents = CONTENUTI.get(name, {})
		for cdef in house.contenitori:
			kind = cdef["kind"]
			if kind not in contents and name not in CONTENUTI:
				continue
			cx, cy, cz = cdef["pos"]
			dx, dz = rot_y(th, cx, cz)
			cid = f"{kind}_{owner}" if owner else f"{kind}_{name}"
			path = f"res://world/contenitori/{kind}.tscn"
			lines = [
				f'[node name="{cid}" parent="Navigazione/Contenitori" instance=ExtResource("{sc.res(path)}")]',
				f"transform = {tr(x + dx, cy, z + dz, th + cdef['rot'])}",
				f'container_id = &"{cid}"',
				f'owner_id = &"{owner}"',
				f'place_id = &"{name}"',
			]
			items = contents.get(kind, [])
			if items:
				lines.append("content_ids = Array[StringName]([" + ", ".join(f'&"{i}"' for i in items) + "])")
			sc.node("\n".join(lines))
		# luci alle finestre
		if name in LUCI:
			hg = house.st.h_ground
			sc.node(
				f'[node name="Luci" type="Node3D" parent="Navigazione/Case/{name}"]\n'
				f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {hg - 0.5:.2f}, 0)\n"
				f'script = ExtResource("{sc.res("res://world/luci_casa.gd", "Script")}")\n'
				f'place_prefix = &"{name}"'
			)


def main() -> None:
	sc = Scene()
	nav = "Navigazione"
	# --- edifici --------------------------------------------------------------
	builders = {
		"casa_ernesto": genera_case.casa_ernesto, "casa_rosa": genera_case.casa_rosa,
		"casa_don_livio": genera_case.casa_don_livio, "casa_giulia": genera_case.casa_giulia,
		"casa_ottavio": genera_case.casa_ottavio, "casa_giocatore": genera_case.casa_giocatore,
		"osteria": genera_case.osteria, "chiesa": genera_case.chiesa,
	}
	where: dict[str, tuple[float, float, float, dict]] = {}
	houses = {}
	for name, deg, r in LAYOUT:
		house = builders[name]()[0]
		houses[name] = house
		x, z = polar(r, deg)
		th = face_center(x, z)
		where[name] = (x, z, th, house.punti)
		sc.instance(name, f"{nav}/Case", f"{M}{name}.glb", tr(x, 0.0, z, th))

	def world(name: str, local: tuple[float, float, float]) -> tuple[float, float, float]:
		x, z, th, _p = where[name]
		dx, dz = rot_y(th, local[0], local[2])
		return x + dx, local[1], z + dz

	# insegna dell'osteria
	ins = where["osteria"][3]["insegna"]
	sc.label("Insegna", f"{nav}/Case/osteria", f"Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {ins[0]:.3f}, {ins[1] - 0.02:.3f}, {ins[2] + 0.01:.3f})", "Al Cervo", 72, 0.005, "Color(0.95, 0.85, 0.55, 1)")

	# --- arredo della piazza --------------------------------------------------
	def put(kind: str, name: str, x: float, z: float, th: float = 0.0, s: float = 1.0, y: float | None = None) -> None:
		yy = ground(x, z) if y is None else y
		sc.instance(name, f"{nav}/Arredo", f"{P}{kind}.glb", tr(x, yy, z, th, s))

	for k, deg in enumerate([45, 135, 225, 315]):
		x, z = polar(4.6, deg)
		put("panchina", f"Panchina{k + 1}", x, z, face_center(x, z) + math.pi)
	for k, deg in enumerate([20, 95, 160, 200, 250, 340]):
		x, z = polar(10.0, deg)
		put("lampione", f"Lampione{k + 1}", x, z, face_center(x, z) + math.pi)
	for k, deg in enumerate([48, 228]):
		x, z = polar(11.8, deg)
		put("tiglio", f"Tiglio{k + 1}", x, z, math.radians(deg))
	for k, deg in enumerate([130, 290]):
		x, z = polar(9.6, deg)
		put("fioriera", f"Fioriera{k + 1}", x, z)
	x, z = polar(9.0, -15)
	put("bacheca", "Bacheca", x, z, face_center(x, z))
	x, z = polar(12.5, 180 + 18)
	put("carretto", "Carretto", x, z, math.radians(30))
	# botti davanti all'osteria
	for k, (r, deg) in enumerate([(13.4, 124), (13.9, 127), (13.2, 129)]):
		x, z = polar(r, deg)
		put("botte", f"Botte{k + 1}", x, z, k)
	# qualche albero tra le case
	for k, (r, deg, kind) in enumerate([(26, 48, "larice"), (27, -22, "abete_medio"), (26, 240, "larice"), (27, 130, "abete_medio"), (25, 278, "abete_medio"), (25, 178 - 14, "larice")]):
		x, z = polar(r, deg)
		put(kind, f"Albero{k + 1}", x, z, k * 1.3, 0.8)
	# cartelli sulle due strade
	put("cartello", "CartelloPaese", 3.4, 48.0, 0.0)
	sc.label("NomePaese", f"{nav}/Arredo/CartelloPaese", "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.8, 0.02)", "PIANVECCHIO")
	put("cartello", "CartelloUscita", -3.4, -45.0, math.pi)
	sc.label("Uscita", f"{nav}/Arredo/CartelloUscita", "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.8, 0.02)", "Miniera  ·  Passo", 48)
	# fermata della corriera, rivolta verso la strada
	put("fermata", "Fermata", FERMATA[0], FERMATA[1], -math.pi / 2)
	# miniera, rivolta verso la strada che sale
	mx, mz = MINIERA
	m_th = math.atan2(-6.7 - mx, -66.0 - mz)
	put("miniera", "Miniera", mx, mz, m_th, y=ground(mx, mz))

	# --- luoghi ---------------------------------------------------------------
	sc.place("piazzetta", 0.0, 0.0, 2.8, ["acqua"])
	for place_id, building, point, tags, o, c in LUOGHI_CASE:
		x, y, z = world(building, where[building][3][point])
		sc.place(place_id, x, y, z, tags, o, c)
	ow = genera_case.casa_ottavio()[0].st.width
	x, y, z = world("casa_ottavio", (-ow / 2 - 3.75, 0.0, 4.8))
	sc.place("stalla", x, y, z, [])
	sc.place("bosco", BOSCO[0], ground(*BOSCO), BOSCO[1], [])
	dx, dz = rot_y(m_th, 1.6, 6.5)
	sc.place("miniera", mx + dx, ground(mx + dx, mz + dz), mz + dz, [])
	sc.place("fermata", FERMATA[0] - 1.0, 0.0, FERMATA[1] + 1.2, [])

	# --- porte, contenitori, luci, cantina ---------------------------------------
	porte_e_contenitori(sc, houses, where)

	# --- cascina con il pascolo ------------------------------------------------
	cx, cz, c_th = valle.CASCINA
	put("cascina", "Cascina", cx, cz, c_th)
	rx, rz = valle.RECINTO
	put("recinto_pascolo", "RecintoPascolo", rx, rz, 0.0)
	import random as _r
	rng = _r.Random(7)
	for k in range(4):
		x, z = rx + rng.uniform(-9, 9), rz + rng.uniform(-6, 6)
		put("mucca", f"Mucca{k + 1}", x, z, rng.uniform(0, math.tau))
	for k in range(5):
		x, z = rx + rng.uniform(-10, 10), rz + rng.uniform(-7, 7)
		put("capra", f"Capra{k + 1}", x, z, rng.uniform(0, math.tau))
	# davanti alle arcate della stalla e dentro il pascolo
	dx, dz = rot_y(c_th, 0.0, 6.0)
	sc.place("cascina", cx + dx, ground(cx + dx, cz + dz), cz + dz, [])
	sc.place("pascolo", rx, ground(rx, rz), rz, [])

	# --- scena ------------------------------------------------------------------
	valle.export()
	trees = [sc.res(P + f"{k}.glb") for k in valle.TREE_KINDS]
	body = [
		'[sub_resource type="NavigationMesh" id="navmesh"]',
		"geometry_parsed_geometry_type = 1",
		"cell_size = 0.1",
		"cell_height = 0.1",
		"agent_height = 1.7",
		"agent_radius = 0.3",
		"agent_max_climb = 0.3",
		"agent_max_slope = 40.0",
		"filter_baking_aabb = AABB(-100, -10, -90, 175, 60, 175)",
		"",
		'[node name="Paese" type="Node3D"]',
		"",
		f'[node name="{nav}" type="NavigationRegion3D" parent="."]',
		'navigation_mesh = SubResource("navmesh")',
		f'script = ExtResource("{sc.res("res://world/navigazione.gd", "Script")}")',
		"",
		f'[node name="Terreno" parent="{nav}" instance=ExtResource("{sc.res(P + "terreno.glb")}")]',
		"",
		f'[node name="Fontana" parent="{nav}" instance=ExtResource("{sc.res(M + "fontana.glb")}")]',
		"",
		f'[node name="Case" type="Node3D" parent="{nav}"]',
		"",
		f'[node name="Arredo" type="Node3D" parent="{nav}"]',
		"",
		f'[node name="Pineta" type="Node3D" parent="{nav}"]',
		f'script = ExtResource("{sc.res("res://world/pineta.gd", "Script")}")',
		"tree_scenes = Array[PackedScene]([" + ", ".join(f'ExtResource("{t}")' for t in trees) + "])",
		'layout_json = "res://data/terreno/valle.json"',
		"",
		f'[node name="Montagne" parent="." instance=ExtResource("{sc.res(P + "montagne.glb")}")]',
		"",
		'[node name="Luoghi" type="Node3D" parent="."]',
		"",
		# le porte stanno fuori da Navigazione: la navmesh passa dalle porte anche se sono chiuse
		'[node name="Porte" type="Node3D" parent="."]',
		"",
		f'[node name="Contenitori" type="Node3D" parent="{nav}"]',
		"",
	]
	body[0:0] = sc.subs
	# l'intestazione si scrive alla fine, quando tutte le risorse esterne sono note
	head = f"[gd_scene load_steps={len(sc.ext) + len(sc.subs) + 2} format=3]\n\n" + "\n".join(sc.ext) + "\n\n"
	text = head + "\n".join(body) + "\n" + "\n".join(sc.nodes)
	OUT.write_text(text)
	print(f"{OUT.relative_to(ROOT)}: {len(sc.nodes)} nodi")
	for name, (x, z, th, _p) in where.items():
		print(f"  {name:15s} ({x:6.1f}, {z:6.1f}) guarda verso {math.degrees(th):6.1f}°")


if __name__ == "__main__":
	main()
