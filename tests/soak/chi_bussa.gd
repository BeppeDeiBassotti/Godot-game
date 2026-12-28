extends SceneTree
## Scena recitata (prova di gioco dell'utente del 24/12/2026): il giocatore bussa da Ernesto.
## Pretende che:
## - Ernesto, che è in giardino, risponda da fuori e gli vada incontro senza rientrare in casa;
## - dopo il sì vada lui ad aprire, e la porta resti aperta finché il giocatore è entrato;
## - se in casa c'è Ines, apra lei e dica che il marito è fuori; dopo il sì la porta resta
##   aperta, e si richiude solo quando il giocatore è passato.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/chi_bussa.gd

const FPS := 30
const SETTLE_FRAMES := 300
const OWNER := &"ernesto"
const RELATIVE := &"ines"
const HOUSE := &"casa_ernesto"
const SEED := 1974
## Secondi veri massimi per ogni attesa.
const WAIT := 25
## Per quanto il giocatore resta fuori dopo il sì: la porta non deve richiudersi.
const LINGER := 8

var _frame := 0
var _step := 0
var _t := 0
var _ws: Node
var _player: CharacterBody3D
var _door: Node3D
var _npcs := {}
var _garden := Vector3.ZERO
var _went_inside := false
var _errors := 0


func _initialize() -> void:
	root.get_node(^"GameClock").time = GameTime.starting_at(4, 10.0)
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	if _frame == 0:
		(root.get_node(^"WorldState").get(&"rng") as RandomNumberGenerator).seed = SEED
	var region := get_first_node_in_group(&"navigazione")
	if _frame != 59 or region == null or bool(region.get(&"baked")):
		_frame += 1
	if _frame < SETTLE_FRAMES:
		return false
	_t += 1
	match _step:
		0:
			if not _setup():
				return _end()
			_scene(false)
			_go(1)
		1:  # Ernesto in giardino, casa vuota: risponde da fuori e viene incontro
			_track_owner()
			if _talking_with(OWNER):
				_check(not _went_inside, "Ernesto risponde da fuori e viene incontro senza rientrare (%.0f s)" % (_t / float(FPS)), "Ernesto è rientrato in casa per rispondere")
				_say_yes(OWNER)
				_go(2)
			elif _late():
				_fail("Ernesto in giardino non è venuto a parlare (fase %s)" % _phase_of(OWNER))
				_go(5)
		2:  # dopo il sì va lui ad aprire
			_track_owner()
			if bool(_door.call(&"is_open")):
				_check(not _went_inside, "dopo il sì Ernesto apre la porta da fuori (%.0f s)" % (_t / float(FPS)), "Ernesto è passato da dentro per aprire")
				_go(3)
			elif _late():
				_fail("dopo il sì nessuno ha aperto la porta")
				_go(5)
		3, 7:  # il giocatore se la prende comoda: la porta resta aperta
			if not bool(_door.call(&"is_open")):
				_fail("la porta si è richiusa dopo %.1f s, prima che il giocatore entrasse" % (_t / float(FPS)))
				_go(_step + 2)
			elif _t >= LINGER * FPS:
				print("  ok  la porta resta aperta mentre il giocatore è ancora fuori (%d s)" % LINGER)
				_player.global_position = _door.call(&"inside_point", 2.6) + Vector3(0, 0.2, 0)
				_go(_step + 1)
		4, 8:  # entrato: si richiude
			if not bool(_door.call(&"is_open")):
				print("  ok  entrato il giocatore, la porta si richiude (%.1f s)" % (_t / float(FPS)))
				_go(_step + 1)
			elif _late():
				_fail("la porta non si è più richiusa dopo l'ingresso")
				_go(_step + 1)
		5:
			_scene(true)
			_go(6)
		6:  # Ines in casa: apre lei e dice dov'è il marito
			if _talking_with(RELATIVE):
				var line := String(_session().get(&"npc_line"))
				_check(line.to_lower().contains("fuori"), "apre Ines e dice: «%s»" % line, "Ines apre ma non dice dov'è Ernesto: «%s»" % line)
				_check(bool(_door.call(&"is_open")), "la porta è aperta mentre si parla sulla soglia", "la porta si è richiusa durante il dialogo")
				_say_yes(RELATIVE)
				_go(7)
			elif _talking_with(OWNER):
				_fail("con Ines in casa ha risposto Ernesto")
				_go(9)
			elif _late():
				_fail("Ines in casa non è venuta ad aprire (fase %s)" % _phase_of(RELATIVE))
				_go(9)
		9:
			return _end()
	return false


func _setup() -> bool:
	_ws = root.get_node(^"WorldState")
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for n in get_nodes_in_group(&"npc"):
		_npcs[n.get(&"character_id")] = n
	for d in get_nodes_in_group(&"porte"):
		if d.has_method(&"house_owner") and d.call(&"house_owner") == OWNER and not bool(d.call(&"is_inner")):
			_door = d
	print("=== Chi bussa ===")
	if _door == null or not _npcs.has(OWNER) or not _npcs.has(RELATIVE):
		_fail("manca la porta di Ernesto, Ernesto o Ines")
		return false
	# un punto del giardino: davanti a casa, di lato, fuori dai muri
	var out: Vector3 = _door.call(&"outside_point", 5.0)
	var side: Vector3 = (out - (_door.call(&"inside_point", 1.0) as Vector3)).normalized().cross(Vector3.UP)
	for k: float in [5.0, -5.0, 3.0, -3.0, 0.0]:
		_garden = out + side * k
		if _ws.buildings.building_at(_garden + Vector3.UP) == &"":
			break
	return true


## Mette tutti al loro posto e bussa. `relative_home`: Ines è in casa.
func _scene(relative_home: bool) -> void:
	var away: Vector3 = _ws.place_position(&"piazzetta", Vector3.ZERO)
	for id: StringName in _npcs:
		var mind: NpcMind = _ws.minds.get(id)
		if id == OWNER:
			_place(id, _garden)
		elif id == RELATIVE and relative_home:
			_place(id, _ws.place_position(HOUSE, Vector3.ZERO))
		elif mind != null and mind.household != null and mind.household.house_id == HOUSE:
			_place(id, away)
	_door.call(&"close")
	_player.global_position = _door.call(&"outside_point", 1.3) + Vector3(0, 0.2, 0)
	_player.velocity = Vector3.ZERO
	_went_inside = false
	print(">>> il giocatore bussa da Ernesto (Ernesto in giardino, %s)" % ("Ines in casa" if relative_home else "in casa nessuno"))
	_door.call(&"knock", _player)


func _place(id: StringName, pos: Vector3) -> void:
	var npc: CharacterBody3D = _npcs[id]
	npc.global_position = pos + Vector3(0, 0.2, 0)
	npc.velocity = Vector3.ZERO
	_ws.set_npc_position(id, npc.global_position)
	var mind: NpcMind = _ws.minds[id]
	mind.awareness_of(AgentState.PLAYER_ID)


func _track_owner() -> void:
	if _ws.buildings.building_at((_npcs[OWNER] as Node3D).global_position + Vector3.UP) != &"":
		_went_inside = true


func _session() -> RefCounted:
	var box := get_first_node_in_group(&"dialogue_box")
	return box.get(&"session") as RefCounted if box != null else null


func _talking_with(id: StringName) -> bool:
	var s := _session()
	return s != null and (s.get(&"mind") as NpcMind).npc_id == id


func _say_yes(id: StringName) -> void:
	var mind: NpcMind = _ws.minds[id]
	VisitRules.invite(mind, AgentState.PLAYER_ID, root.get_node(^"GameClock").time.total_hours)
	_npcs[id].call(&"door_answered", true)
	get_first_node_in_group(&"dialogue_box").call(&"close")
	print("      «Posso entrare?» · sì")


func _phase_of(id: StringName) -> String:
	var visit: RefCounted = _npcs[id].get(&"door_visit")
	return str(visit.get(&"phase"))  # NpcDoorVisit.Phase (qui non si può nominare: usa gli autoload)


func _late() -> bool:
	return _t > WAIT * FPS


func _go(step: int) -> void:
	_step = step
	_t = 0


func _check(ok: bool, good: String, bad: String) -> void:
	if ok:
		print("  ok  %s" % good)
	else:
		_fail(bad)


func _fail(text: String) -> void:
	_errors += 1
	print("  ERRORE  %s" % text)


func _end() -> bool:
	print("=== Chi bussa: %d errori ===" % _errors)
	quit(1 if _errors > 0 else 0)
	return true
