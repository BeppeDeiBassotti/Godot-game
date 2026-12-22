extends SceneTree
## Le stanze sulla scena vera (scheda 20, H2): il giocatore messo in una stanza sotto gli
## occhi del padrone riceve prima le parole e solo se resta passa per intruso; il cliente
## nel retro del negozio viene rimandato di qua; in cantina da Ernesto basta farsi vedere.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/stanze_di_casa.gd

const FPS := 30
const NOON := 24.0 * 3 + 12.0
## stanza, chi guarda, prima cosa detta, fatto che resta se non se ne va.
const CASES: Array = [
	[&"casa_ernesto_davanti", &"ernesto", &"intruso", &"entered_home"],
	[&"casa_giulia_camera", &"giulia", &"stanza_fuori", &"entered_home"],
	[&"negozio_dietro", &"pina", &"stanza_di_la_no", &"snooped_room"],
	[&"casa_ernesto_cantina", &"ernesto", &"stanza_proibita", &"entered_forbidden"],
]
## Secondi veri massimi per arrivare all'intrusione (la pazienza li allunga).
const MAX_SECONDS := 150

var _ws: Node
var _player: CharacterBody3D
var _frame := 0
var _i := -1
var _t := 0
var _said: Array[StringName] = []
var _errors := 0


func _initialize() -> void:
	root.get_node(^"GameClock").time = GameTime.starting_at(4, 12.0)
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_frame += 1
	if _frame < 20:
		return false
	if _ws == null:
		_ws = root.get_node(^"WorldState")
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		_player.set_physics_process(false)
		print("=== Stanze di casa: %d casi ===" % CASES.size())
		# il paese sta fermo: contano solo gli occhi di chi è in prova
		_ws.process_mode = Node.PROCESS_MODE_DISABLED
		_ws.room_event.connect(func(owner: StringName, _who: StringName, situation: StringName, _room: String) -> void:
			if owner == CASES[_i][1]:
				_said.append(situation))
		return _next()
	var c: Array = CASES[_i]
	var mind: NpcMind = _ws.minds[c[1]]
	_t += 1
	_player.call(&"update_house", 0.0, true)
	var aw := mind.awareness_of(AgentState.PLAYER_ID)
	aw.level = 1.0
	aw.detected = true
	if _t == 2 and _player.get(&"current_room") == null:
		_fail("il giocatore non risulta in %s" % c[0])
		return _next()
	var done := mind.memory.knows("%s|%s|%s" % [AgentState.PLAYER_ID, c[3], c[1]])
	if done and _said.is_empty():
		_fail("%s: intruso senza una parola" % c[0])
		return _next()
	if done or _t > MAX_SECONDS * FPS:
		if not done:
			_fail("%s: dopo %d s non è ancora un'intrusione (detto: %s)" % [c[0], MAX_SECONDS, _said])
		elif _said[0] != c[2]:
			_fail("%s: comincia con %s invece di %s" % [c[0], _said[0], c[2]])
		else:
			print("  ok  %s: %s, poi %s dopo %.0f s" % [c[0], _said, c[3], _t / float(FPS)])
		return _next()
	return false


func _next() -> bool:
	_i += 1
	if _i >= CASES.size():
		print("=== Stanze di casa: %d errori ===" % _errors)
		quit(1 if _errors > 0 else 0)
		return true
	_t = 0
	_said.clear()
	var c: Array = CASES[_i]
	var clock: Node = root.get_node(^"GameClock")
	(clock.get(&"time") as GameTime).total_hours = NOON
	_ws.shops[&"negozio"] = true
	var mind: NpcMind = _ws.minds[c[1]]
	mind.relationships.erase(AgentState.PLAYER_ID)
	mind.awareness.erase(AgentState.PLAYER_ID)
	for n in get_nodes_in_group(&"npc"):
		var mine: bool = n.get(&"character_id") == c[1]
		n.process_mode = Node.PROCESS_MODE_INHERIT if mine else Node.PROCESS_MODE_DISABLED
		(n as Node).set_physics_process(false)
		if mine:
			var center: Vector3 = _ws.rooms.center_of(c[0])
			_player.global_position = center + Vector3(0.0, 0.1, 0.0)
			(n as Node3D).global_position = center + Vector3(0.0, 0.1, 0.6)
	if mind.is_asleep():
		mind.wake_up(NOON)
	return false


func _fail(text: String) -> void:
	_errors += 1
	print("  ERRORE  ", text)
