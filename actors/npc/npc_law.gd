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
## Chi resiste con la forza gli dà un colpo: barcolla tanto (secondi) prima di reagire.
const FORCE_STAGGER := 5.0
## Da più lontano (metri) il colpo non arriva: resta solo la fuga.
const FORCE_REACH := 2.6
## Se in tanti secondi non arriva a un posto dove cercare (strada sbarrata), prova il prossimo.
const LEG_SECONDS := 75.0
## Quanto oltre Justice.REACH (metri) lo ferma lo stesso, se tra i due non c'è niente.
const ARM_SLACK := 0.6
## Con il colloquio già aperto, quanto può scostarsi senza che si perda.
const HEARING_SLACK := 1.5
## Da così vicino alla cella parla con chi è dentro (sotto CallOut.TALK_DISTANCE).
const CELL_TALK_METERS := 3.4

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
## Da quanti secondi cammina verso lo stesso posto dove cercare.
var _leg_time := 0.0
## L'alibi o il testimone dell'ultimo colloquio, da verificare (LawTalk hearing["check"]).
var _last_check: Dictionary = {}
## Quante volte ha provato ad aprire il colloquio in cella senza riuscirci.
var _cell_tries := 0
const CELL_TRIES := 5
## Quante volte il colloquio per strada si è chiuso senza una risposta e senza che il
## giocatore se ne andasse (spinto lontano in una rissa, un'altra finestra): lo riapre
## (CallOut.RETRIES) invece di prenderlo per un silenzio.
var _hear_tries := 0
## Al colloquio ha ammesso il fatto ("È vero, appuntato"): vale come prova (Justice.proves).
var _confessed := false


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
		if WorldState.policing.officer() == mind.npc_id and not mind.is_asleep() and _cell_hearing(delta):
			return true  # l'interrogatorio in cella di chi ha fatto resistenza
		if book.hearing.get("officer", &"") == mind.npc_id and not _talking():
			book.close_hearing(GameClock.time.total_hours)  # il caso è caduto intanto
		_chasing = &""
		_called = false
		_has_target = false
		return false
	if _chasing != book.pursuit:
		_chasing = book.pursuit
		_hear_tries = 0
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
		elif not _has_target:
			# finiti i posti ricomincia il giro: finché il caso è aperto non fa altro
			# (regola dell'utente del 13/12/2026: la ricerca è la priorità, anche di notte)
			if _search.is_empty():
				_search = WorldState.policing.patrol_points(_chasing, _npc.global_position)
			if not _search.is_empty():
				_target = _search[0]
				_has_target = true
				_leg_time = 0.0
	if not _has_target:
		return true  # nessun posto dove guardare in questo momento: resta in piedi, all'erta
	var to := _target - _npc.global_position
	to.y = 0.0
	var far := to.length() > Justice.REACH or absf(_target.y - _npc.global_position.y) > PerceptionRules.FLOOR_GAP
	if far and _seen and absf(_target.y - _npc.global_position.y) <= PerceptionRules.FLOOR_GAP:
		# un mobile o uno steso per terra tra i due: a un braccio, con niente di mezzo, basta;
		# e un colloquio già aperto non si perde per mezzo passo
		var slack := HEARING_SLACK if book.hearing.get("officer", &"") == mind.npc_id else ARM_SLACK
		var near_body := _body_of(_chasing)
		if to.length() <= Justice.REACH + slack and near_body != null and _clear_to(near_body):
			far = false
	if not _seen:
		_leg_time += delta
		if far and _leg_time < LEG_SECONDS:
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
		# la navigazione si ferma a un passo dalla meta: gli ultimi centimetri li fa dritto,
		# se lo ha davanti (prima restava impalato a due metri senza poterlo toccare)
		if _npc.move_input.length() < 0.05 and to.length() < Justice.REACH + 1.5 and absf(_target.y - _npc.global_position.y) <= PerceptionRules.FLOOR_GAP:
			var caught_body := _body_of(_chasing)
			if caught_body != null and _clear_to(caught_body):
				_npc.move_input = to.normalized()
		_npc.wants_sprint = to.length() < Justice.CALL_DISTANCE
		return true
	_npc.face(_target, delta)
	var who := _chasing
	var caught := _body_of(who)
	if caught == null or not _clear_to(caught):
		# è a due passi ma di là da un muro o da una porta: non lo può toccare, gira intorno
		_npc.move_input = _npc.steer_to(_target)
		return true
	if who == AgentState.PLAYER_ID and _hear(who):
		return true
	if book.pursuit != who:
		_chasing = &""
		return true  # gli ha creduto: il conto è chiuso
	var said := WorldState.policing.confront(who, _confessed)
	_confessed = false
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
	if outcome == "" and _hear_tries < CallOut.RETRIES:
		# la finestra si è chiusa da sola (non con Esc: quello è un "rifiuta"): ci riprova
		_hear_tries += 1
		book.hearing = {}
		WorldState.npc_event.emit(_npc.mind.npc_id, &"colloquio_interrotto", {"con": who, "tentativo": _hear_tries})
		return true
	_hear_tries = 0
	var said := String(book.hearing.get("said", ""))
	_last_check = book.hearing.get("check", {})
	# se scappa o resiste conta lo stesso quello che ha detto prima (LawTalk, l'ultima parola)
	var verdict := String(book.hearing.get("verdict", outcome))
	book.close_hearing(GameClock.time.total_hours)
	WorldState.npc_event.emit(_npc.mind.npc_id, &"colloquio", {"con": who, "risposta": said, "esito": outcome if outcome != "" else "non risponde"})
	_confessed = verdict == LawTalk.ACCEPTED
	match outcome:
		LawTalk.EXCUSED:
			WorldState.policing.excuse(who)
			return false
		LawTalk.RELEASED:
			WorldState.policing.start_check(who, _last_check)
			return true  # lo lascia andare e va a verificare
		LawTalk.LIED:
			WorldState.policing.caught_lying(who)
			return false  # colto a mentire: si procede, con la pena cresciuta
		LawTalk.REFUSED, LawTalk.RESISTED:
			if verdict == LawTalk.LIED:
				WorldState.policing.caught_lying(who)
			_head_start = HEAD_START
			if outcome == LawTalk.RESISTED and _struck_by(player):
				_head_start = FORCE_STAGGER
			_called = false
			book.cell_pending[who] = true  # l'interrogatorio lo farà in cella
			return true
	return false  # ha accettato, non gli ha creduto o non ha risposto: si procede


## Il giocatore resiste con la forza: gli dà un pugno vero (Character.take_hit, la porta
## unica: chi vede lo ricorda, e all'appuntato resta un fatto in più) e lui barcolla. In
## quei secondi il giocatore scappa o continua a menare. False se è troppo lontano.
func _struck_by(player: Node3D) -> bool:
	var to := _npc.global_position - player.global_position
	to.y = 0.0
	if to.length() > FORCE_REACH:
		return false
	_npc.stagger(FORCE_STAGGER)
	var chest := _npc.global_position + Vector3.UP * _npc.stand_height * 0.7
	_npc.take_hit(CombatRules.FIST_DAMAGE[CombatRules.Zone.TORSO], chest, to.normalized(), CombatRules.FIST, AgentState.PLAYER_ID)
	return true


## Chi ha fatto resistenza viene interrogato in cella (regola dell'utente del
## 13/12/2026): l'appuntato torna in caserma, si mette davanti alla cella e apre il
## colloquio. True finché ci sta andando o stanno parlando.
func _cell_hearing(delta: float) -> bool:
	var book: LawBook = WorldState.law
	var who := AgentState.PLAYER_ID
	if not book.cell_pending.has(who) or not book.is_jailed(who) or not book.check.is_empty():
		return false
	var player := _body_of(who)
	if player == null or not player.has_method(&"controls_locked"):
		return false
	var cell := WorldState.policing.cell_position()
	var to := cell - _npc.global_position
	to.y = 0.0
	if to.length() > CELL_TALK_METERS or absf(cell.y - _npc.global_position.y) > PerceptionRules.FLOOR_GAP:
		_npc.move_input = _npc.steer_to(cell)
		return true
	_npc.face(cell, delta)
	var busy: bool = player.call(&"controls_locked")
	if book.hearing.is_empty():
		if busy:
			return true
		if not WorldState.policing.open_hearing(who, true):
			book.cell_pending.erase(who)
			return false
		DialogueBox.open_for(_npc, player)
		return true
	if busy:
		return true
	if not bool(book.hearing.get("asked", false)) and _cell_tries < CELL_TRIES:
		_cell_tries += 1
		book.hearing = {}  # la finestra non si è aperta (troppo lontano, un'altra aperta): riprova
		return true
	_cell_tries = 0
	var outcome := String(book.hearing.get("outcome", ""))
	var found: Dictionary = book.hearing.get("check", {})
	WorldState.npc_event.emit(_npc.mind.npc_id, &"colloquio", {"con": who, "risposta": String(book.hearing.get("said", "")), "esito": outcome if outcome != "" else "non risponde", "dove": "in cella"})
	book.close_hearing(GameClock.time.total_hours)
	book.cell_pending.erase(who)
	match outcome:
		LawTalk.EXCUSED:
			WorldState.policing.release(who, false)
		LawTalk.RELEASED:
			WorldState.policing.start_check(who, found, true)
		LawTalk.LIED:
			WorldState.policing.caught_lying(who, true)
	return true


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
	# da vicino se ne accorge anche di spalle, ma non attraverso un muro o una porta chiusa
	var seen := d < NOTICE_DISTANCE and _clear_to(body)
	if not seen and id == AgentState.PLAYER_ID:
		var aw: Awareness = _npc.mind.awareness.get(id)
		seen = aw != null and aw.detected
	elif not seen and d <= PerceptionRules.VIEW_DISTANCE:
		seen = _clear_to(body)
	if seen:
		_target = body.global_position
	return seen


## Niente tra lui e `body`: né un muro né una porta chiusa (per fermare qualcuno bisogna
## averlo davanti: prima l'arresto passava attraverso le pareti).
func _clear_to(body: Node3D) -> bool:
	var eye := Vector3(0.0, 1.5, 0.0)
	var query := PhysicsRayQueryParameters3D.create(_npc.global_position + eye, body.global_position + eye)
	var exclude: Array[RID] = [_npc.get_rid()]
	if body is CollisionObject3D:
		exclude.append((body as CollisionObject3D).get_rid())
	query.exclude = exclude
	var hit := _npc.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") is Character


## Il corpo di `id`: il giocatore o un abitante (null se non c'è).
func _body_of(id: StringName) -> Node3D:
	if id == AgentState.PLAYER_ID:
		return _npc.get_tree().get_first_node_in_group(&"player") as Node3D
	for n in _npc.get_tree().get_nodes_in_group(&"npc"):
		if n.get(&"character_id") == id:
			return n as Node3D
	return null
