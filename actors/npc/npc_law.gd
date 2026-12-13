class_name NpcLaw
extends RefCounted
## Il corpo e la legge (scheda 15), tolto da npc.gd come NpcReport: qui non si decide
## niente (lo decidono Justice e WorldLaw).
## - jailed(): un abitante in cella resta in cella (ci torna se il tempo salta).
## - update(): l'appuntato cerca il colpevole che insegue (WorldState.law.pursuit) dove
##   pensa che sia; quando lo vede ci va, camminando e poi correndo; da vicino gli grida "Alt!", arrivato lo multa o lo
##   porta in cella (WorldLaw.confront) e lo dice ad alta voce. Al giocatore prima contesta
##   il fatto e lo lascia rispondere (LawTalk): accettare, spiegarsi, rifiutarsi.

## Ogni quanti secondi reali ricontrolla dov'è il colpevole.
const CHECK_SECONDS := 1.0
## Fuori da questo raggio (metri, in piano) dal centro della cella ci viene riportato.
const CELL_RADIUS := 1.2
## Da così vicino (metri) se ne accorge anche senza guardare.
const NOTICE_DISTANCE := 3.0
## Dopo un "io con lei non vengo" resta un attimo di sasso (secondi) prima di corrergli dietro.
const HEAD_START := 2.5

var _npc: Npc
var _target := Vector3.ZERO
var _has_target := false
var _check_left := 0.0
var _called := false
var _chasing: StringName = &""
var _seen := false
## Dove andare a cercarlo, il primo per primo (quando non lo vede).
var _search: Array[Vector3] = []
var _head_start := 0.0


func _init(npc: Npc) -> void:
	_npc = npc


## Vero se è in cella: il corpo sta lì, fermo (la mente intanto pensa per conto suo).
func jailed() -> bool:
	var book: LawBook = WorldState.law
	if not book.is_jailed(_npc.mind.npc_id):
		return false
	var cell := WorldState.policing.cell_position()
	var off := _npc.global_position - cell
	off.y = 0.0
	if off.length() > CELL_RADIUS or absf(_npc.global_position.y - cell.y) > PerceptionRules.FLOOR_GAP:
		_npc.spot.release()  # se era seduto si alza e lascia il posto
		_npc.global_position = cell
		_npc.velocity = Vector3.ZERO
		_npc.navigation.reset()
	WorldState.set_npc_place(_npc.mind.npc_id, Justice.CELL_PLACE)
	return true


## Una passata: true se sta inseguendo qualcuno (il resto aspetta).
## Sa dov'è il colpevole solo se lo vede (o gli va addosso): altrimenti va a guardare dove
## l'ha visto l'ultima volta, poi dove è successo il fatto e a casa sua
## (WorldLaw.search_points); finiti i posti fa la sua vita, e il caso resta aperto.
func update(delta: float) -> bool:
	var book: LawBook = WorldState.law
	var mind := _npc.mind
	if book.pursuit == &"" or WorldState.policing.officer() != mind.npc_id or mind.is_asleep():
		if book.hearing.get("officer", &"") == mind.npc_id and not _talking():
			book.close_hearing(GameClock.time.total_hours)  # il caso è caduto intanto
		_chasing = &""
		_called = false
		_has_target = false
		return false
	if _chasing != book.pursuit:
		_chasing = book.pursuit
		_called = false
		_check_left = 0.0
		_has_target = false
		_search = WorldState.policing.search_points(_chasing)
	if _head_start > 0.0:
		_head_start -= delta
		return true
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_seen = _sees(_chasing)
		if _seen:
			_has_target = true
			_search = [_target]  # se lo perde di vista, va a guardare lì
		elif not _has_target and not _search.is_empty():
			_target = _search[0]
			_has_target = true
	if not _has_target:
		return false  # non sa dov'è: fa la sua vita, e intanto il caso resta aperto
	var to := _target - _npc.global_position
	to.y = 0.0
	var far := to.length() > Justice.REACH or absf(_target.y - _npc.global_position.y) > PerceptionRules.FLOOR_GAP
	if not _seen:
		if far:
			_npc.move_input = _npc.steer_to(_target)
			_npc.wants_sprint = false
			return true
		# arrivato dove pensava di trovarlo, e non c'è: prova il posto dopo
		if not _search.is_empty():
			_search.pop_front()
		_has_target = false
		_check_left = 0.0
		return true
	if to.length() < Justice.CALL_DISTANCE and not _called:
		_called = true
		_npc.say_line(LineGrammar.finish(_npc.line_for(&"legge_alt", Justice.LINES[&"legge_alt"], _chasing), {}))
		_npc.voice.hush(1.5)
	if far:
		_npc.move_input = _npc.steer_to(_target)
		_npc.wants_sprint = to.length() < Justice.CALL_DISTANCE
		return true
	_npc.face(_target, delta)
	var who := _chasing
	if who == AgentState.PLAYER_ID and _hear(who):
		return true
	if book.pursuit != who:
		_chasing = &""
		return true  # gli ha creduto: il conto è chiuso
	var said := WorldState.policing.confront(who)
	if not said.is_empty():
		var situation: StringName = said["situation"]
		_npc.say_line(LineGrammar.finish(_npc.line_for(situation, Justice.LINES[situation], who), said["values"]))
		_npc.voice.hush(3.0)
	_chasing = &""
	return true


## Il colloquio con il giocatore prima della multa o della cella (LawTalk): true finché
## non si può procedere (sta parlando, aspetta che finisca un altro discorso, gli ha
## creduto, o quello si è rifiutato e ha qualche secondo per scappare). Uno per inseguimento.
func _hear(who: StringName) -> bool:
	var book: LawBook = WorldState.law
	var player := _body_of(who)
	if player == null or not player.has_method(&"controls_locked"):
		return false
	var busy: bool = player.call(&"controls_locked")
	if book.hearing.is_empty():
		if not book.needs_hearing(who):
			return false
		if busy:
			return true  # sta facendo altro (un'altra finestra): aspetta
		if not WorldState.policing.open_hearing(who):
			return false
		DialogueBox.open_for(_npc, player)
		return true
	if busy:
		return true  # stanno parlando
	var outcome := String(book.hearing.get("outcome", ""))
	var said := String(book.hearing.get("said", ""))
	book.close_hearing(GameClock.time.total_hours)
	WorldState.npc_event.emit(_npc.mind.npc_id, &"colloquio", {"con": who, "risposta": said, "esito": outcome if outcome != "" else "non risponde"})
	match outcome:
		LawTalk.EXCUSED:
			WorldState.policing.excuse(who)
			return false
		LawTalk.REFUSED:
			_head_start = HEAD_START
			_called = false
			return true
	return false  # ha accettato, non gli ha creduto o non ha risposto: si procede


## Sta parlando con il giocatore in questo momento?
func _talking() -> bool:
	var player := _body_of(AgentState.PLAYER_ID)
	return player != null and player.has_method(&"controls_locked") and bool(player.call(&"controls_locked"))


## Vero se in questo momento vede `id` (e allora _target = dove sta): il giocatore con la
## sua percezione (Awareness), un abitante a vista libera entro VIEW_DISTANCE. Da vicino
## (NOTICE_DISTANCE) se ne accorge comunque.
func _sees(id: StringName) -> bool:
	var body := _body_of(id)
	if body == null:
		return false
	var d := body.global_position.distance_to(_npc.global_position)
	var seen := d < NOTICE_DISTANCE
	if not seen and id == AgentState.PLAYER_ID:
		var aw: Awareness = _npc.mind.awareness.get(id)
		seen = aw != null and aw.detected
	elif not seen and d <= PerceptionRules.VIEW_DISTANCE:
		var eye := Vector3(0.0, 1.5, 0.0)
		var query := PhysicsRayQueryParameters3D.create(_npc.global_position + eye, body.global_position + eye)
		var exclude: Array[RID] = [_npc.get_rid()]
		if body is CollisionObject3D:
			exclude.append((body as CollisionObject3D).get_rid())
		query.exclude = exclude
		seen = _npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	if seen:
		_target = body.global_position
	return seen


## Il corpo di `id`: il giocatore o un abitante (null se non c'è).
func _body_of(id: StringName) -> Node3D:
	if id == AgentState.PLAYER_ID:
		return _npc.get_tree().get_first_node_in_group(&"player") as Node3D
	for n in _npc.get_tree().get_nodes_in_group(&"npc"):
		if n.get(&"character_id") == id:
			return n as Node3D
	return null
