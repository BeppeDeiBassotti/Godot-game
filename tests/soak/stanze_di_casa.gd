extends SceneTree
## Le stanze sulla scena vera (scheda 20, H2): il giocatore messo in una stanza sotto gli
## occhi del padrone viene fermato con il dialogo "cosa ci fai qui?" (TrespassTalk), risponde,
## e solo se resta passa per intruso; chi si scusa ed esce non lascia niente; il cliente
## nel retro del negozio viene rimandato di qua; in cantina da Ernesto basta farsi vedere.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/stanze_di_casa.gd

## Passi di fisica al secondo.
const FPS := 60
const NOON := 24.0 * 3 + 12.0
## stanza, chi guarda, prima cosa detta, fatto che resta se non se ne va, domanda del
## dialogo che si apre (&"" = nessuno), risposta, se poi esce.
const CASES: Array = [
	[&"casa_ernesto_davanti", &"ernesto", &"intruso", &"entered_home", &"intruso", TrespassTalk.Move.DEFY, false],
	[&"casa_ernesto_davanti", &"ernesto", &"intruso", &"entered_home", &"intruso", TrespassTalk.Move.SORRY, true],
	[&"casa_giulia_camera", &"giulia", &"stanza_fuori", &"entered_home", &"stanza_fuori", TrespassTalk.Move.IGNORE, false],
	[&"negozio_dietro", &"pina", &"stanza_di_la_no", &"snooped_room", &"stanza_chiede", TrespassTalk.Move.EXCUSE, false],
	[&"casa_ernesto_cantina", &"ernesto", &"stanza_proibita", &"entered_forbidden", &"", -1, false],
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
var _asked: StringName = &""
## Quando è uscito (fotogramma), -1 = è ancora lì.
var _left := -1
## Secondi veri fuori dalla stanza dopo cui è chiaro che non è successo niente.
const CALM_SECONDS := 6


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
	if _answer(c, mind):
		return false
	if _left >= 0 and _t - _left > CALM_SECONDS * FPS:
		if done:
			_fail("%s: si è scusato ed è uscito, ma passa per intruso" % c[0])
		else:
			print("  ok  %s: %s, si scusa, esce e non resta niente" % [c[0], _said])
		return _next()
	if done and _said.is_empty():
		_fail("%s: intruso senza una parola" % c[0])
		return _next()
	if done or _t > MAX_SECONDS * FPS:
		if not done:
			_fail("%s: dopo %d s non è ancora un'intrusione (detto: %s)" % [c[0], MAX_SECONDS, _said])
		elif _said[0] != c[2]:
			_fail("%s: comincia con %s invece di %s" % [c[0], _said[0], c[2]])
		elif _asked != c[4]:
			_fail("%s: il dialogo si apre con «%s» invece di «%s»" % [c[0], _asked, c[4]])
		else:
			print("  ok  %s: %s, poi %s dopo %.0f s" % [c[0], _said, c[3], _t / float(FPS)])
		return _next()
	return false


## Se il padrone l'ha fermato risponde come dice il caso, e se deve esce di casa.
func _answer(c: Array, mind: NpcMind) -> bool:
	var box := get_first_node_in_group(&"dialogue_box")
	if box == null or not box.call(&"is_open"):
		return false
	var s: DialogueSession = box.get(&"session")
	if _asked != &"":
		_fail("%s: chiede due volte (%s)" % [c[0], s.last_situation])
	_asked = s.last_situation
	if s.mind != mind or s.trespass.is_empty():
		_fail("%s: si apre un altro dialogo (%s)" % [c[0], s.last_situation])
	print("      %s: «%s»" % [mind.display_name, s.npc_line])
	for o in s.options():
		if o.move == c[5]:
			s.choose_option(o, _ws.call(&"make_context"), _ws.get(&"rng"))
			print("      tu: «%s» · %s: «%s»" % [o.label, mind.display_name, s.npc_line])
			break
	box.call(&"close")
	if c[6]:
		_left = _t
		_player.global_position = _ws.rooms.center_of(c[0]) + Vector3(0.0, 0.1, 40.0)
	return true


func _next() -> bool:
	_i += 1
	if _i >= CASES.size():
		print("=== Stanze di casa: %d errori ===" % _errors)
		quit(1 if _errors > 0 else 0)
		return true
	_t = 0
	_said.clear()
	_asked = &""
	_left = -1
	var c: Array = CASES[_i]
	var clock: Node = root.get_node(^"GameClock")
	(clock.get(&"time") as GameTime).total_hours = NOON
	_ws.shops[&"negozio"] = true
	var mind: NpcMind = _ws.minds[c[1]]
	mind.relationships.erase(AgentState.PLAYER_ID)
	mind.memory.memories.assign(mind.memory.memories.filter(func(m: Memory) -> bool: return m.subject != AgentState.PLAYER_ID))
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
