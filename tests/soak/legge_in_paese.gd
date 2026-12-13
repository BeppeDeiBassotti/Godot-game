extends SceneTree
## La legge sulla scena vera (scheda 15):
##  1. L'appuntato sa che il giocatore ha messo le mani addosso a Rosa: lo va a cercare,
##     lo raggiunge e lo porta in cella; la porta si chiude a chiave.
##  2. Il giocatore paga la cauzione dalla porta della cella: esce, la porta si apre.
##  3. L'appuntato sa di un furto: lo raggiunge e gli fa la multa (soldi in meno, niente cella).
##  4. Di nuovo in cella; la serratura cede (scasso): è un'evasione, l'appuntato lo sa.
##  5. Rosa ha picchiato Nino: l'appuntato porta in cella anche lei, il corpo resta dentro
##     (la serratura forzata prima è stata aggiustata).
##  6. Rosa esce mentre il giocatore resta dentro: la portano fuori dalla cella.
##  7. Rosa da sola in cella finisce la pena: la portano fuori (la porta poi si richiude).
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/legge_in_paese.gd

const P := &"player"  # AgentState.PLAYER_ID
const COP := &"cuccurullo"

var _f := 0
var _ws: Node
var _player: CharacterBody3D
var _cop: CharacterBody3D
var _rosa: CharacterBody3D
var _step := 0
var _wait := 0
var _until: Callable = Callable()
var _until_frames := 0
var _problems: Array[String] = []
var _money_before := 0


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < 30:
		return false
	if _f > 30 * 300:
		print("  NO  la prova non finisce (passo %d)" % _step)
		quit(1)
		return true
	if _player == null:
		_setup()
		return false
	_answer_officer()
	if _until.is_valid():
		_until_frames -= 1
		if not _until.call() and _until_frames > 0:
			return false
		_until = Callable()
	if _wait > 0:
		_wait -= 1
		return false
	_step += 1
	return _run_step()


func _setup() -> void:
	_ws = root.get_node("WorldState")
	root.get_node(^"GameClock").time = GameTime.starting_at(2, 10.0)
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for n in get_nodes_in_group(&"npc"):
		var body := n as CharacterBody3D
		match body.get(&"character_id"):
			COP: _cop = body
			&"rosa": _rosa = body
			_:
				body.set_physics_process(false)
				_place(body, body.global_position + Vector3(0.0, 0.0, 400.0))  # gli altri fuori dai piedi
	_rosa.set_physics_process(false)
	print("=== La legge in paese ===")


func _place(body: CharacterBody3D, pos: Vector3) -> void:
	body.global_position = pos + Vector3(0.0, 0.1, 0.0)
	body.set(&"velocity", Vector3.ZERO)
	if body != _player:
		_ws.npc_positions[body.get(&"character_id")] = body.global_position


func _now() -> float:
	return (root.get_node(^"GameClock").time as GameTime).total_hours


## Prima di multa o cella l'appuntato contesta il fatto (LawTalk): il giocatore della
## prova accetta. Quanti colloqui ci sono stati lo contano i controlli.
var _hearings := 0

func _answer_officer() -> void:
	var box := get_first_node_in_group(&"dialogue_box")
	if box == null or _f % 15 != 0:
		return
	var session: RefCounted = box.get(&"session")
	if session == null:
		return
	if (session.get(&"law_ask") as Dictionary).is_empty():
		if bool(session.get(&"over")):
			box.call(&"close")  # sentita la risposta dell'appuntato, chiude la finestra
		return
	if not _heard_now:
		_heard_now = true
		_hearings += 1
	box.call(&"choose", 0)


var _heard_now := false


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok " if ok else "NO ", what])
	if not ok:
		_problems.append(what)


func _wait_for(cond: Callable, seconds: float) -> void:
	_until = cond
	_until_frames = int(seconds * 30.0)


func _cop_knows(verb: StringName, object: StringName, subject: StringName = P) -> void:
	var cop: NpcMind = _ws.minds[COP]
	cop.memory.add(root.get_node(^"RumorBus").make_fact(subject, verb, object, &"piazzetta", -50.0))
	var m: Memory = cop.memory.find_by_key("%s|%s|%s" % [subject, verb, object])
	m.game_time = _now()


func _in_cell(pos: Vector3) -> bool:
	var cell: Vector3 = _ws.policing.cell_position()
	return Vector2(pos.x - cell.x, pos.z - cell.z).length() < 1.6


func _run_step() -> bool:
	var book: LawBook = _ws.law
	match _step:
		1:
			_place(_player, Vector3(2.0, 0.0, 4.0))
			_place(_cop, Vector3(2.0, 0.0, 14.0))
			_cop_knows(Assault.VERB_HIT, &"rosa")
			_wait_for(func() -> bool: return book.is_jailed(P), 60.0)
		2:
			_check(_hearings == 1, "prima di arrestarlo gli contesta il fatto e lo lascia rispondere")
			_heard_now = false
			_check(book.is_jailed(P), "l'appuntato raggiunge chi ha picchiato Rosa e lo arresta (%s)" % book.describe(_now()))
			_check(_in_cell(_player.global_position), "il giocatore è nella cella (%s)" % _player.global_position)
			_check(_ws.locks.is_locked(Justice.CELL_LOCK), "la cella è chiusa a chiave")
			var arrested := false
			for m: Memory in (_ws.minds[COP] as NpcMind).memory.memories:
				arrested = arrested or (m.verb == Justice.VERB_ARRESTED and m.object == P)
			_check(arrested, "il fatto 'l'ha arrestato' è nei ricordi")
			_wait = 30
		3:
			var agent: AgentState = _ws.agent_for(P)
			Money.pay(null, agent, 200)
			_money_before = agent.money
			var door: Node = null
			for d in get_nodes_in_group(&"porte"):
				if d.get(&"door_id") == Justice.CELL_DOOR:
					door = d
			_check(door != null and String(door.call(&"interaction_hint")).contains("cauzione"), "sulla porta della cella c'è la cauzione")
			door.call(&"interact", _player)
			_check(not book.is_jailed(P), "pagata la cauzione si esce")
			_check(agent.money == _money_before - 6 * Justice.BAIL_PER_HOUR, "costa 15 euro l'ora (%d -> %d)" % [_money_before, agent.money])
			_check(not _ws.locks.is_locked(Justice.CELL_LOCK), "la serratura si apre")
			_wait = 30
		4:
			_place(_player, Vector3(2.0, 0.0, 4.0))
			_place(_cop, Vector3(2.0, 0.0, 12.0))
			_money_before = (_ws.agent_for(P) as AgentState).money
			_cop_knows(&"stole_from", &"rosa")
			_wait_for(func() -> bool: return (_ws.agent_for(P) as AgentState).money < _money_before or book.is_jailed(P), 60.0)
		5:
			var agent: AgentState = _ws.agent_for(P)
			_check(_hearings == 2, "anche prima della multa lo sente")
			_check(agent.money == _money_before - 25, "per un furto la multa: 25 euro (%d -> %d)" % [_money_before, agent.money])
			_check(not book.is_jailed(P), "e niente cella")
			_check(book.pursuit == &"", "il caso è chiuso")
			_ws.policing.jail(P, 5.0, Justice.BAIL_PER_HOUR)
			_wait = 15
		6:
			_check(book.is_jailed(P), "di nuovo in cella")
			_ws.locks.break_lock(Justice.CELL_LOCK)  # la serratura forzata: resta rotta
			_wait = 10
		7:
			_check(not book.is_jailed(P), "scassinata la serratura si è fuori")
			var cop: NpcMind = _ws.minds[COP]
			_check(cop.memory.knows("%s|%s|%s" % [P, Justice.VERB_ESCAPED, Justice.OFFICER_PLACE]), "l'appuntato sa dell'evasione")
			_check(Justice.case_for(cop, P, book.settled_until(P), _ws.ages())["sanction"] == Justice.Sanction.ARREST, "e torna a cercarlo")
			book.settle(P, _now() + 1.0)  # chiuso il conto del giocatore
			book.pursuit = &""
			# 5. un'abitante: Rosa ha picchiato Nino
			_rosa.set_physics_process(true)
			_place(_rosa, Vector3(-2.0, 0.0, 4.0))
			_place(_cop, Vector3(-2.0, 0.0, 13.0))
			_cop_knows(Assault.VERB_HIT, &"nino", &"rosa")
			_wait_for(func() -> bool: return book.is_jailed(&"rosa"), 60.0)
		8:
			_check(book.is_jailed(&"rosa"), "anche gli abitanti finiscono in cella (%s)" % book.describe(_now()))
			_check(book.bail_for(&"rosa", _now()) == 0, "per un bambino niente cauzione")
			_check(_ws.locks.is_locked(Justice.CELL_LOCK) and not _ws.locks.is_broken(Justice.CELL_LOCK), "la serratura forzata è stata aggiustata e la cella è chiusa")
			_wait = 60
		9:
			_check(_in_cell(_rosa.global_position), "Rosa resta nella cella (%s)" % _rosa.global_position)
			_check(book.is_jailed(&"rosa"), "e non risulta evasa")
			# 6. il giocatore dentro con lei; Rosa esce prima: la portano fuori
			_ws.policing.jail(P, 5.0, Justice.BAIL_PER_HOUR)
			_ws.policing.release(&"rosa")
			_wait = 30
		10:
			_check(not _in_cell(_rosa.global_position), "Rosa liberata è fuori dalla cella (%s)" % _rosa.global_position)
			_check(book.is_jailed(P) and _ws.locks.is_locked(Justice.CELL_LOCK), "il giocatore resta dentro, chiuso")
			# 7. un abitante da solo in cella finisce la pena: lo fanno uscire, non resta
			# chiuso dentro quando la porta si richiude (Bill, di notte, in CI)
			_ws.policing.release(P, false)
			_ws.policing.jail(&"rosa", 5.0, 0)
			_wait = 30
		11:
			_ws.policing.release(&"rosa")
			_wait = 30
		12:
			_check(not _in_cell(_rosa.global_position), "Rosa sola in cella, liberata, è fuori (%s)" % _rosa.global_position)
			print("=== Fine: %d problemi ===" % _problems.size())
			quit(1 if not _problems.is_empty() else 0)
			return true
	return false
