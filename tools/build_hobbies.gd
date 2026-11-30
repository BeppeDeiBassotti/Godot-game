extends SceneTree
## Genera il catalogo dei passatempi (data/hobbies/catalogo.tres). Ognuno usa
## animazioni e luoghi che ci sono già; a chi piace lo decidono assi, tratti e valori
## (HobbyChooser). Uso:  godot --headless --path . --script res://tools/build_hobbies.gd

const B := preload("res://tools/build_npcs.gd")
const A := preload("res://sim/actions/npc_action.gd")
## Il tempo libero: pomeriggio e prima sera.
const FREE := [[15.0, 18.5]]


func _init() -> void:
	var cat := HobbyCatalog.new()
	cat.hobbies = [
		hobby(&"lettura", "Leggere", &"leggere", &"", true, {&"curiosity": 0.6, &"sociability": -0.4},
			[&"riservato", &"brillante"], [&"pettegolo"], {&"verita": 0.3}),
		hobby(&"lettere", "Scrivere lettere e diario", &"scrivere", &"", true, {&"impulsivity": -0.4, &"curiosity": 0.2},
			[&"idealista", &"ansioso"], [&"burbero"], {&"famiglia": 0.6}),
		hobby(&"preghiera", "Pregare in chiesa", &"pregare", &"chiesa", false, {&"impulsivity": -0.3},
			[&"gentile", &"ansioso"], [&"inquieto"], {&"fede": 1.2}),
		hobby(&"passeggiata", "Passeggiare nel bosco", &"guardarsi_intorno", &"bosco", false, {&"curiosity": 0.4, &"sociability": -0.3},
			[&"inquieto", &"stralunato"], [], {}),
		hobby(&"piazza", "Due chiacchiere in piazza", &"seduto", &"piazzetta", false, {&"sociability": 0.9},
			[&"caloroso", &"pettegolo"], [&"taciturno", &"riservato"], {&"comunita": 0.6}),
		hobby(&"intaglio", "Intagliare il legno", &"intagliare", &"", true, {&"impulsivity": -0.5, &"sociability": -0.3},
			[&"burbero", &"orgoglioso"], [], {&"lavoro": 0.4}),
		hobby(&"fotografia", "Fotografare la valle", &"fotografare", &"bosco", false, {&"curiosity": 0.7},
			[&"brillante", &"inquieto"], [], {}),
	]
	var err := ResourceSaver.save(cat, HobbyCatalog.DEFAULT_PATH)
	print("catalogo hobby: %s" % ("ok" if err == OK else "ERRORE %d" % err))
	quit()


static func hobby(id: StringName, label: String, anim: StringName, place: StringName, at_home: bool, axes: Dictionary, good: Array[StringName], bad: Array[StringName], values: Dictionary) -> HobbyDefinition:
	var h := HobbyDefinition.new()
	h.id = id
	h.label = label
	h.at_home = at_home
	h.axes = axes
	h.good_traits = good
	h.bad_traits = bad
	h.values = values
	var social := 6.0 if id == &"piazza" else 0.0
	var sat := {&"divertimento": 35.0}
	if social > 0.0:
		sat[&"socialita"] = social
	h.action = B.act(A, StringName("hobby_%s" % id), label, anim, place, 1.0, 0.7, sat, [B.need_c(&"divertimento"), B.window(14.0, 20.5)], FREE)
	return h
