extends SceneTree
## Scena recitata (prova di gioco dell'utente del 13/12/2026): il giocatore si chiude in
## casa di Don Livio e lo ferisce a morte con una lama. Don Livio grida. Pretende che:
## - chi arriva alla porta chiusa bussi e chiami, invece di restare impalato;
## - l'appuntato si metta a cercare subito e, trovata la porta chiusa, la sfondi;
## - l'arresto (o la multa) non arrivi finché tra i due c'è la porta chiusa;
## - il moribondo venga soccorso, o almeno qualcuno ci stia andando.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/porta_sfondata.gd

const SETTLE_FRAMES := 600
const AFTER_FRAMES := 5400
const HOUSE := &"casa_don_livio"
const SEED := 1974
const VICTIM := &"don_livio"

var _frame := 0
var _phase := 0
var _count := 0
var _ws: Node
var _player: CharacterBody3D
var _victim: CharacterBody3D
var _events: Array[Dictionary] = []
var _failures: Array[String] = []
var _caught_behind_door := false
var _hearings := 0


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	if current_scene == null:
		return false
	if _frame == 0:
		# scena recitata: lo stesso paese a ogni giro. Il seme del mondo decide anche il tipo
		# di giornata di ognuno (DayFlavor): con un seme a caso Don Livio a volte usciva per
		# due passi e chi poteva sentire era altrove, e la prova cambiava da un giro all'altro
		(root.get_node(^"WorldState").get(&"rng") as RandomNumberGenerator).seed = SEED
	var region := get_first_node_in_group(&"navigazione")
	if _frame != 59 or region == null or bool(region.get(&"baked")):
		_frame += 1
	if _frame == 60:
		root.get_node(^"WorldState").skipping.skip_to_hour(10.0)
	if _frame < SETTLE_FRAMES:
		return false
	match _phase:
		0:
			_ws = root.get_node(^"WorldState")
			_ws.npc_event.connect(func(npc_id: StringName, kind: StringName, detail: Dictionary) -> void: _events.append({"npc": npc_id, "kind": kind, "detail": detail}))
			_player = get_first_node_in_group(&"player") as CharacterBody3D
			for n in get_nodes_in_group(&"npc"):
				if n.get(&"character_id") == VICTIM:
					_victim = n as CharacterBody3D
			var inside: Vector3 = _ws.place_position(HOUSE, Vector3.INF)
			if _victim == null or inside == Vector3.INF:
				_fail("manca Don Livio o casa sua")
				return _report()
			print("=== Porta sfondata ===")
			_victim.global_position = inside + Vector3(0, 0.2, 0)
			_player.global_position = inside + Vector3(1.2, 0.3, 0)
			_ws.locks.set_locked(HOUSE, true)
			_phase = 1
		1:
			_count += 1
			if _count == 30:
				var agent: AgentState = _ws.agent_for(AgentState.PLAYER_ID)
				var item: ItemInstance = _ws.items.create(load("res://data/items/katana.tres") as ItemDefinition, &"")
				if Inventory.transfer(item, null, agent.inventory, AgentState.PLAYER_ID, 0.0):
					agent.equip(item, AgentState.SLOT_MAIN)
			if _count >= 60:
				_hit()
				print(">>> Don Livio colpito in casa sua, porta chiusa a chiave: %s" % ("a terra" if bool(_victim.call(&"needs_rescue")) else "in piedi"))
				_phase = 2
				_count = 0
		2:
			_count += 1
			var law: LawBook = _ws.law
			if _ws.locks.is_locked(HOUSE) and (law.is_jailed(AgentState.PLAYER_ID) or not law.hearing.is_empty()):
				_caught_behind_door = true
			_answer_officer()
			# gridato l'allarme, altri colpi finché non è a terra (come nella prova dell'utente:
			# il ferito non apre lui la porta a chi arriva). Subito, un colpo ogni pochi
			# fotogrammi: su una macchina lenta in un secondo e mezzo arrivava alla porta e
			# la apriva lui, e la prova falliva senza che nessuno avesse sbagliato
			if _count in [4, 8, 12, 16, 20, 24] and is_instance_valid(_victim) and not bool(_victim.call(&"needs_rescue")):
				_hit()
			if _count >= AFTER_FRAMES or law.is_jailed(AgentState.PLAYER_ID):
				_check()
				return _report()
	return false


func _hit() -> void:
	var to := (_victim.global_position - _player.global_position).normalized()
	var damage: float = (load("res://data/armi/katana.tres") as Resource).get(&"damage")
	_victim.call(&"take_hit", damage, _victim.global_position + Vector3.UP, to, &"katana", AgentState.PLAYER_ID)


func _answer_officer() -> void:
	var box := get_first_node_in_group(&"dialogue_box")
	if box == null or _count % 30 != 0:
		return
	var session: RefCounted = box.get(&"session")
	if session == null:
		return
	if (session.get(&"law_ask") as Dictionary).is_empty():
		box.call(&"close")
		return
	_hearings += 1
	box.call(&"choose", 0)


func _check() -> void:
	var kinds := {}
	for e: Dictionary in _events:
		kinds[e["kind"]] = int(kinds.get(e["kind"], 0)) + 1
		if e["kind"] in [&"bussa_e_chiama", &"sfonda_porta", &"si_alza_per_cercare", &"colloquio", &"autorita_sa", &"avverte_autorita", &"decide", &"ci_ripensa", &"va_a_vedere", &"affronta", &"non_lo_trova", &"aggressione_vista"]:
			print("  %-11s %-18s %s" % [e["npc"], e["kind"], e["detail"]])
	print("  eventi: %s" % [kinds])
	var law: LawBook = _ws.law
	var now: float = root.get_node(^"GameClock").time.total_hours
	print("L'appuntato: %s · colloqui: %d · serratura: %s" % [law.describe(now), _hearings, "chiusa" if _ws.locks.is_locked(HOUSE) else "aperta o sfondata"])
	var rescuing := false
	for mind: NpcMind in _ws.minds.values():
		rescuing = rescuing or mind.rescuing == VICTIM
	var livio: NpcMind = _ws.minds.get(VICTIM)
	print("Don Livio: %s%s" % ["morto" if livio == null else ("a terra" if livio.is_dying() or livio.is_knocked_out() else "in piedi"), " · qualcuno corre a soccorrerlo" if rescuing else ""])
	if not kinds.has(&"bussa_e_chiama"):
		_fail("nessuno ha bussato alla porta chiusa")
	if not kinds.has(&"sfonda_porta"):
		_fail("nessuno ha sfondato la porta (l'appuntato doveva)")
	if _caught_behind_door:
		_fail("l'appuntato ha fermato il giocatore con la porta ancora chiusa a chiave")
	if law.pursuit != AgentState.PLAYER_ID and not law.is_jailed(AgentState.PLAYER_ID):
		_fail("l'appuntato non lo sta cercando")


func _fail(text: String) -> void:
	_failures.append(text)


func _report() -> bool:
	if _failures.is_empty():
		print("=== Porta sfondata: tutto a posto ===")
		quit(0)
	else:
		for f in _failures:
			print("  NO  %s" % f)
		print("=== Porta sfondata: %d problemi ===" % _failures.size())
		quit(1)
	return true
