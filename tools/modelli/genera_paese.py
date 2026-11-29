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
# All'osteria si beve gratis e si fa la spesa (la piccola bottega di Rosa al bancone).
LUOGHI_CASE = [
	("osteria", "osteria", "bancone", ["acqua", "spesa"], 7.0, 24.0),
	("chiesa", "chiesa", "dentro", [], 0.0, 24.0),
	("casa_giocatore", "casa_giocatore", "dentro", [], 0.0, 24.0),
]

# Case degli NPC: (proprietario, edificio). Per ognuna: "casa_<id>" al lavello (tag acqua e casa:
# la fontanella di casa, preferita alle altre fonti) e "letto_<id>" accanto al letto, entrambi
# del proprietario (owner_id), più una luce che la simulazione accende e spegne (world/house_light.gd).
CASE_NPC = [
	("ernesto", "casa_ernesto"),
	("rosa", "casa_rosa"),
	("don_livio", "casa_don_livio"),
	("giulia", "casa_giulia"),
	("ottavio", "casa_ottavio"),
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

	def place(self, place_id: str, x: float, y: float, z: float, tags: list[str], open_h: float = 0.0, close_h: float = 24.0, owner: str = "") -> None:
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
		if owner:
			lines.append(f'owner_id = &"{owner}"')
		self.node("\n".join(lines))

	def stair_link(self, name: str, a: tuple, b: tuple) -> None:
		"""Collegamento di navigazione lungo la scala: gli NPC salgono al letto anche
		se la navmesh cotta non unisce i due piani (scala stretta tra muro e ringhiera)."""
		self.node(
			f'[node name="{name}" type="NavigationLink3D" parent="Scale"]\n'
			f"start_position = Vector3({a[0]:.3f}, {a[1]:.3f}, {a[2]:.3f})\n"
			f"end_position = Vector3({b[0]:.3f}, {b[1]:.3f}, {b[2]:.3f})\n"
			# costa meno della navmesh: si sale dal piede della scala, non dal fianco
			"travel_cost = 0.3"
		)

	def house_light(self, name: str, house_id: str, x: float, y: float, z: float) -> None:
		self.node(
			f'[node name="{name}" type="OmniLight3D" parent="Luci"]\n'
			f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x:.3f}, {y:.3f}, {z:.3f})\n"
			"visible = false\nlight_color = Color(1, 0.78, 0.5, 1)\nlight_energy = 1.4\nomni_range = 6.0\n"
			f'script = ExtResource("{self.res("res://world/house_light.gd", "Script")}")\n'
			f'house_id = &"{house_id}"'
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
	for name, deg, r in LAYOUT:
		house = builders[name]()[0]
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
	for owner, building in CASE_NPC:
		punti = where[building][3]
		x, y, z = world(building, punti["acqua"])
		sc.place(building, x, y, z, ["acqua", "casa"], owner=owner)
		x, y, z = world(building, punti["letto"])
		sc.place(f"letto_{owner}", x, y, z, ["letto"], owner=owner)
		sc.stair_link(f"Scala_{owner}", world(building, punti["scala_giu"]), world(building, punti["scala_su"]))
		x, y, z = world(building, punti["dentro"])
		sc.house_light(f"Luce_{owner}", building, x, y + 2.2, z)
	ow = genera_case.casa_ottavio()[0].st.width
	x, y, z = world("casa_ottavio", (-ow / 2 - 3.75, 0.0, 4.8))
	sc.place("stalla", x, y, z, [])
	# pascolo delle capre di Ottavio, oltre la stalla
	x, y, z = world("casa_ottavio", (-ow / 2 - 10.0, 0.0, 10.0))
	sc.place("prato_capre", x, ground(x, z), z, [])
	sc.place("bosco", BOSCO[0], ground(*BOSCO), BOSCO[1], [])
	dx, dz = rot_y(m_th, 1.6, 6.5)
	sc.place("miniera", mx + dx, ground(mx + dx, mz + dz), mz + dz, [])
	sc.place("fermata", FERMATA[0] - 1.0, 0.0, FERMATA[1] + 1.2, [])

	# --- cascina con il pascolo ------------------------------------------------
	cx, cz, c_th = valle.CASCINA
	put("cascina", "Cascina", cx, cz, c_th)
	rx, rz = valle.RECINTO
	put("recinto_pascolo", "RecintoPascolo", rx, rz, 0.0)
	# mucche e capre sono animali vivi: world/natura.tscn (actors/animal/)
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
		'[node name="Luci" type="Node3D" parent="."]',
		"",
		'[node name="Scale" type="Node3D" parent="."]',
		"",
	]
	# l'intestazione si scrive alla fine, quando tutte le risorse esterne sono note
	head = f"[gd_scene load_steps={len(sc.ext) + 2} format=3]\n\n" + "\n".join(sc.ext) + "\n\n"
	text = head + "\n".join(body) + "\n" + "\n".join(sc.nodes)
	OUT.write_text(text)
	print(f"{OUT.relative_to(ROOT)}: {len(sc.nodes)} nodi")
	for name, (x, z, th, _p) in where.items():
		print(f"  {name:15s} ({x:6.1f}, {z:6.1f}) guarda verso {math.degrees(th):6.1f}°")


if __name__ == "__main__":
	main()
