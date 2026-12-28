extends SceneTree
## L'interrogatorio sulla scena vera (LawTalk, Defense):
##  1. L'appuntato ha sentito dire che il giocatore ha picchiato Rosa all'osteria. A
##     quell'ora Gigi l'ha visto in piazzetta: il giocatore dà l'alibi vero. L'appuntato
##     lo lascia andare, verifica, e il conto è chiuso.
##  2. Di nuovo, ma l'alibi è falso (al negozio non l'ha visto nessuno): lo lascia andare,
##     verifica, scopre la bugia e torna a cercarlo; stavolta non ascolta difese.
##  3. Restano solo le tre righe dell'ultima parola. Il giocatore tenta la fuga: preso, e l'interrogatorio si fa in cella.
##  4. Fuori di nuovo, colto sul fatto: ammette, e all'ultima parola resiste con la forza.
##     L'appuntato prende il colpo e barcolla, il giocatore non finisce in cella da solo;
##     poi lo riprende.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/interrogatorio.gd

const P := &"player"  # AgentState.PLAYER_ID
const COP := &"cuccurullo"

var _f := 0
var _ws: Node
var _player: CharacterBody3D
var _cop: CharacterBody3D
var _step := 0
var _until: Callable = Callable()
var _until_frames := 0
var _problems: Array[String] = []
var _events: Array[Dictionary] = []
## Cosa risponde il giocatore della prova: una lista di mosse, poi il posto se serve.
var _plan: Array[int] = []
var _plan_place: StringName = &""
var _seen_options: Array[int] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < 30:
		return false
	if _f > 30 * 400:
		print("  NO  la prova non finisce (passo %d)" % _step)
		quit(1)
		return true
	if _player == null:
		_setup()
		return false
	_answer()
	if _until.is_valid():
		_until_frames -= 1
		if not _until.call() and _until_frames > 0:
			return false
		_until = Callable()
	_step += 1
	return _run_step()


func _setup() -> void:
	_ws = root.get_node("WorldState")
	root.get_node(^"GameClock").time = GameTime.starting_at(2, 10.0)
	_ws.npc_event.connect(func(npc_id: StringName, kind: StringName, detail: Dictionary) -> void: _events.append({"npc": npc_id, "kind": kind, "detail": detail}))
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for n in get_nodes_in_group(&"npc"):
		var body := n as CharacterBody3D
		if body.get(&"character_id") == COP:
			_cop = body
		else:
			body.set_physics_process(false)
			body.global_position += Vector3(0.0, 0.0, 400.0)  # gli altri fuori dai piedi
			_ws.npc_positions[body.get(&"character_id")] = body.global_position
	print("=== L'interrogatorio ===")


func _place(body: CharacterBody3D, pos: Vector3) -> void:
	body.global_position = pos + Vector3(0.0, 0.1, 0.0)
	body.set(&"velocity", Vector3.ZERO)
	if body != _player:
		_ws.npc_positions[body.get(&"character_id")] = body.global_position


func _now() -> float:
	return (root.get_node(^"GameClock").time as GameTime).total_hours


## Risponde all'appuntato seguendo `_plan`; chiude la finestra quando il discorso è finito.
func _answer() -> void:
	var box := get_first_node_in_group(&"dialogue_box")
	if box == null or _f % 15 != 0:
		return
	var session: RefCounted = box.get(&"session")
	if session == null:
		return
	if (session.get(&"law_ask") as Dictionary).is_empty():
		if bool(session.get(&"over")):
			box.call(&"close")
		return
	var options: Array = session.call(&"options")
	if _seen_options.is_empty():
		for o: DialogueOption in options:
			_seen_options.append(o.move)
	# la finestra può non prendere la scelta mentre scrive la battuta: si riprova finché
	# il colloquio non va avanti, senza cambiare idea
	for i in options.size():
		var o: DialogueOption = options[i]
		if not _plan.has(o.move) or (o.place != &"" and o.place != _plan_place):
			continue
		if _last_said != o.label:
			_last_said = o.label
			print("    > %s" % o.label)
		box.call(&"choose", i)
		return


var _last_said := ""
var _health := 0.0


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok " if ok else "NO ", what])
	if not ok:
		_problems.append(what)


func _wait_for(cond: Callable, seconds: float) -> void:
	_until = cond
	_until_frames = int(seconds * 30.0)


## L'appuntato viene a sapere da Rosa (sentito dire) che il giocatore l'ha picchiata
## all'osteria; con `seen` l'ha visto lui.
func _accuse(seen := false) -> void:
	var cop: NpcMind = _ws.minds[COP]
	var fact: Memory = root.get_node(^"RumorBus").make_fact(P, Assault.VERB_HIT, &"rosa", &"osteria", -50.0)
	fact.game_time = _now()
	if seen:
		cop.memory.add(fact)
		_seen_options.clear()
		return
	var told := fact.retold(&"rosa", 0.0, _ws.rng, _now())
	told.reliability = 0.9
	cop.memory.add(told)
	_seen_options.clear()


func _has_event(kind: StringName, key: String = "", value: Variant = null) -> bool:
	for e: Dictionary in _events:
		if e["kind"] == kind and (key == "" or (e["detail"] as Dictionary).get(key) == value):
			return true
	return false


func _skip(hours: float) -> void:
	var clock := root.get_node(^"GameClock")
	clock.time = GameTime.starting_at(clock.time.day(), clock.time.hour() + hours)


func _run_step() -> bool:
	var book: LawBook = _ws.law
	match _step:
		1:
			_place(_player, Vector3(2.0, 0.0, 4.0))
			_place(_cop, Vector3(2.0, 0.0, 12.0))
			book.trail.note(&"gigi", &"piazzetta", _now())
			_accuse()
			_plan = [LawTalk.Move.ALIBI]
			_plan_place = &"piazzetta"
			_wait_for(func() -> bool: return not book.check.is_empty(), 60.0)
		2:
			_check(not book.check.is_empty(), "alibi vero: l'appuntato va a verificare")
			_check(_seen_options.has(LawTalk.Move.ALIBI) and _seen_options.has(LawTalk.Move.WITNESS) and _seen_options.has(LawTalk.Move.SEARCH), "le righe di difesa ci sono (%s)" % [_seen_options])
			_check(book.pursuit == &"" and not book.is_jailed(P), "intanto è libero")
			_skip(Defense.CHECK_HOURS + 0.1)
			_wait_for(func() -> bool: return book.check.is_empty(), 10.0)
		3:
			_check(_has_event(&"versione_verificata", "regge", true), "la versione regge")
			_check(not book.is_liar(P) and book.settled_until(P) > 0.0, "il conto è chiuso")
			# 2. alibi falso
			_place(_cop, _player.global_position + Vector3(0.0, 0.0, 8.0))
			_accuse()
			_plan = [LawTalk.Move.ALIBI]
			_plan_place = &"negozio"
			_wait_for(func() -> bool: return not book.check.is_empty(), 60.0)
		4:
			_check(not book.check.is_empty() and not bool(book.check.get("holds", true)), "alibi falso: va a verificare (e non reggerà)")
			_skip(Defense.CHECK_HOURS + 0.1)
			_wait_for(func() -> bool: return book.is_liar(P), 10.0)
		5:
			_check(book.is_liar(P), "scopre la bugia")
			_plan = [LawTalk.Move.FLEE]
			_seen_options.clear()
			_place(_cop, _player.global_position + Vector3(0.0, 0.0, 8.0))
			_wait_for(func() -> bool: return book.is_jailed(P), 90.0)
		6:
			_check(book.is_jailed(P), "torna a prenderlo e lo porta in cella")
			_check(not _seen_options.is_empty() and not _seen_options.has(LawTalk.Move.ALIBI), "a chi ha mentito non offre più difese (%s)" % [_seen_options])
			_check(_seen_options == ([LawTalk.Move.SURRENDER, LawTalk.Move.FLEE, LawTalk.Move.FIGHT] as Array[int]), "resta solo farsi arrestare, scappare o resistere")
			_check(book.cell_pending.has(P), "ha fatto resistenza: l'interrogatorio si farà in cella")
			_plan = [LawTalk.Move.SEARCH]
			_seen_options.clear()
			_wait_for(func() -> bool: return _has_event(&"colloquio", "dove", "in cella"), 90.0)
		7:
			_check(_has_event(&"colloquio", "dove", "in cella"), "l'appuntato lo interroga in cella")
			_check(_seen_options.has(LawTalk.Move.SEARCH), "in cella le difese ci sono (%s)" % [_seen_options])
			print("  %s" % book.describe(_now()))
			# 4. resistere con la forza
			_ws.policing.release(P, false)
			_place(_player, Vector3(2.0, 0.0, 4.0))
			_place(_cop, Vector3(2.0, 0.0, 10.0))
			_accuse(true)
			_events.clear()
			_health = (_ws.minds[COP] as NpcMind).agent.condition.health
			_plan = [LawTalk.Move.ACCEPT, LawTalk.Move.FIGHT]
			_wait_for(func() -> bool: return _has_event(&"colloquio"), 60.0)
		8:
			_check(_has_event(&"colloquio", "esito", LawTalk.RESISTED), "ammette, e all'ultima parola resiste con la forza")
			_check((_ws.minds[COP] as NpcMind).agent.condition.health < _health, "l'appuntato ha preso il colpo")
			_check(not book.is_jailed(P), "e il giocatore è ancora libero")
			_wait_for(func() -> bool: return book.is_jailed(P), 60.0)
		9:
			_check(book.is_jailed(P), "poi lo riprende e lo porta in cella")
			print("=== Fine: %d problemi ===" % _problems.size())
			quit(1 if not _problems.is_empty() else 0)
			return true
	return false
