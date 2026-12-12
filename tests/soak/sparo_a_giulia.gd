extends SceneTree
## Scena recitata dell'allarme di paese (scheda 26), quella che ha chiesto l'utente: di
## mattina il giocatore prende il fucile, va in piazza e spara a Giulia. Stampa il
## registro di tutto (chi lo vede col fucile, chi vede lo sparo, chi lo sente, chi grida
## cosa a chi, chi sceglie quale parte, chi avverte l'appuntato) e pretende che:
## - qualcuno veda o senta lo sparo, e ognuno di loro si prenda una parte;
## - chi ha visto e scappa sia terrorizzato;
## - chi ha solo sentito e ha fegato venga a vedere;
## - l'appuntato venga a saperlo (uno ci corre, o lo sente gridare, o l'ha visto lui).
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/sparo_a_giulia.gd

## L'ora della scena: a metà mattina Giulia è seduta in piazza.
const HOUR := 10.0
const SETTLE_FRAMES := 600
## Fotogrammi col fucile in mano prima di sparare, e dopo lo sparo (a 30 al secondo).
const ARMED_FRAMES := 180
const AFTER_FRAMES := 3600
const SHOT_RADIUS := 90.0
const VICTIM := &"giulia"

var _frame := 0
var _phase := 0
var _count := 0
var _ws: Node
var _player: CharacterBody3D
var _victim: CharacterBody3D
var _events: Array[Dictionary] = []
var _failures: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_frame += 1
	if _frame == 60:
		root.get_node(^"WorldState").skipping.skip_to_hour(HOUR)
	if _frame < SETTLE_FRAMES:
		return false
	match _phase:
		0:
			_ws = root.get_node(^"WorldState")
			_ws.npc_event.connect(func(npc_id: StringName, kind: StringName, detail: Dictionary) -> void: _events.append({"npc": npc_id, "kind": kind, "detail": detail}))
			_ws.armed_seen.connect(func(npc_id: StringName, situation: StringName, _values: Dictionary) -> void:
				if not String(situation).begins_with("allarme_"):
					_events.append({"npc": npc_id, "kind": &"arma_vista", "detail": {"reazione": situation}}))
			_player = get_first_node_in_group(&"player") as CharacterBody3D
			for n in get_nodes_in_group(&"npc"):
				if n.get(&"character_id") == VICTIM:
					_victim = n as CharacterBody3D
			if _victim == null:
				_fail("Giulia non c'è")
				return _report()
			if _ws.npc_places.get(VICTIM, &"") != &"piazzetta":
				_fail("Giulia a quest'ora non è in piazza (è in: %s)" % _ws.npc_places.get(VICTIM, &"?"))
			print("=== Sparo a Giulia ===")
			print("Ore %s. Giulia è in: %s" % [root.get_node(^"GameClock").time.formatted(), _ws.npc_places.get(VICTIM, &"?")])
			# il giocatore arriva a 9 metri da lei, col fucile in mano
			var away: Vector3 = _ws.place_position(&"piazza", _victim.global_position + Vector3(6, 0, 0)) - _victim.global_position
			away.y = 0.0
			away = away.normalized() if away.length() > 0.5 else Vector3(1, 0, 0)
			_player.global_position = _victim.global_position + away * 9.0 + Vector3(0, 0.3, 0)
			_arm()
			_phase = 1
		1:
			_count += 1
			if _count >= ARMED_FRAMES:
				print("--- col fucile in mano, prima dello sparo ---")
				_print_events()
				_shoot()
				_phase = 2
				_count = 0
		2:
			_count += 1
			if _count >= AFTER_FRAMES:
				print("--- dopo lo sparo ---")
				_print_events()
				_check()
				return _report()
	return false


func _arm() -> void:
	var agent: AgentState = _ws.agent_for(AgentState.PLAYER_ID)
	var def := load("res://data/items/fucile.tres") as ItemDefinition
	var item: ItemInstance = _ws.items.create(def, &"")
	if Inventory.transfer(item, null, agent.inventory, AgentState.PLAYER_ID, 0.0):
		agent.equip(item, AgentState.SLOT_MAIN)


func _shoot() -> void:
	var from := _player.global_position + Vector3(0.0, 1.5, 0.0)
	_ws.report_shot(AgentState.PLAYER_ID, from, SHOT_RADIUS, false)
	var dir := (_victim.global_position - _player.global_position).normalized()
	_victim.call(&"take_hit", 200.0, _victim.global_position + Vector3.UP, dir, &"fucile", AgentState.PLAYER_ID)
	print(">>> SPARO a Giulia, da %.0f metri" % _player.global_position.distance_to(_victim.global_position))


var _printed := 0

func _print_events() -> void:
	for i in range(_printed, _events.size()):
		var e: Dictionary = _events[i]
		print("  %-11s %-18s %s" % [e["npc"], e["kind"], _plain(e["detail"])])
	_printed = _events.size()


func _check() -> void:
	var alarms: AlarmBook = _ws.alarms
	if alarms.alarms.is_empty():
		_fail("nessuna emergenza aperta")
		return
	var alarm := alarms.alarms[0]
	var now: float = root.get_node(^"GameClock").time.total_hours
	var saw := 0
	var heard := 0
	var checkers := 0
	print("--- chi sa cosa, e che parte si è preso ---")
	for id: StringName in alarm.notes:
		var note: AlarmNote = alarm.notes[id]
		var mind: NpcMind = _ws.minds.get(id)
		print("  %-11s %-20s parte: %-28s sa chi: %s%s" % [id, AlarmNote.SOURCE_NAMES[note.source], AlarmRules.ROLE_NAMES[note.role], "sì" if note.knows_who() else "no", "  (dorme)" if mind != null and mind.is_asleep() else ""])
		if note.source == AlarmNote.Source.SAW:
			saw += 1
		elif note.source == AlarmNote.Source.HEARD:
			heard += 1
		if mind == null or not AlarmRules.is_able(mind):
			continue
		if note.role == AlarmRules.Role.NONE:
			_fail("%s sa dell'emergenza ma non ha deciso niente" % id)
		if note.role == AlarmRules.Role.FLEE and not Terror.is_terrified(mind, now):
			_fail("%s scappa ma non è terrorizzato" % id)
		if note.checked or note.role == AlarmRules.Role.CHECK:
			checkers += 1
	print("Hanno visto: %d. Hanno solo sentito: %d. Sono andati a vedere: %d. Autorità avvertita: %s (da %s)." % [saw, heard, checkers, "sì" if alarm.is_warned() else "NO", alarm.warned_by])
	if saw + heard == 0:
		_fail("nessuno ha visto né sentito lo sparo")
	if heard > 0 and checkers == 0:
		_fail("c'è chi ha solo sentito, ma nessuno è andato a vedere")
	if not alarm.is_warned():
		_fail("l'appuntato non è stato avvertito")


## Come WorldAlarm._plain (qui non si può nominare: usa gli autoload, e questo script
## nasce prima di loro).
static func _plain(detail: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in detail:
		var v: Variant = detail[key]
		if v is float:
			parts.append("%s=%.0f" % [key, v])
		elif (v is StringName or v is String) and String(v) == "":
			continue
		elif v is bool and not v:
			continue
		else:
			parts.append("%s=%s" % [key, v])
	return ", ".join(parts)


func _fail(text: String) -> void:
	_failures.append(text)


func _report() -> bool:
	for f in _failures:
		print("FALLITO: " + f)
	print("=== Sparo a Giulia: %s ===" % ("tutto a posto" if _failures.is_empty() else "%d problemi" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
	return true
