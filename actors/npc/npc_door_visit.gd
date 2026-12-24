class_name NpcDoorVisit
extends RefCounted
## Chi risponde quando qualcuno bussa alla porta di casa (VisitRules.who_answers).
## - Chi è dentro cammina fino alla porta (dalla parte di dentro), la apre e, se chi ha
##   bussato è il giocatore ed è lì davanti, parte il dialogo sulla soglia ("Posso
##   entrare?"). Se non è lui quello cercato, dice dov'è il padrone (DoorTalk).
## - Chi è fuori lì vicino (in giardino, nell'orto) non rientra per aprire: chiama da
##   dov'è, va incontro a chi ha bussato e gli parla lì; se lo fa entrare va lui ad
##   aprire la porta da fuori.
## Dopo il sì la porta resta aperta finché l'invitato è passato (Door.hold_open) e chi
## ha aperto si fa da parte; dopo un no, o se non hai chiesto, richiude.
## Tolto da npc.gd per tenerlo leggibile.

enum Phase { NONE, TO_DOOR, TO_VISITOR, TALKING, OPEN_FOR_GUEST, STEP_ASIDE }

## Secondi reali massimi per arrivare alla porta (o da chi ha bussato): poi lascia perdere.
const ANSWER_SECONDS := 25.0
## Distanza dalla porta, dentro casa, in cui si ferma ad aprire.
const INSIDE_DISTANCE := 1.0
const ARRIVE_DISTANCE := 0.8
## Chi ha bussato deve essere ancora qui davanti per parlare.
const TALK_DISTANCE := 4.0
## Chi viene da fuori si ferma a questa distanza da chi ha bussato.
const MEET_DISTANCE := 2.4
## Secondi reali per arrivare alla porta dopo il sì: poi la apre comunque.
const OPEN_SECONDS := 10.0
## Da fuori apre la porta quando è a questa distanza dal vano.
const REACH_DISTANCE := 2.2
## Se chi ha bussato si è allontanato più di così, chi veniva da fuori lascia perdere.
const GIVE_UP_DISTANCE := 35.0
## Dopo il sì chi ha aperto fa qualche passo indietro per lasciare libero il vano.
const ASIDE_DISTANCE := 3.2
const ASIDE_SECONDS := 4.0

var door: Door
var visitor: Node3D
## Il padrone della casa a cui hanno bussato, se non è chi risponde (&"" se è lui).
var sought: StringName = &""
var phase := Phase.NONE
var _npc: Npc
var _left := 0.0
var _outside := false
var _let_in := false


func _init(npc: Npc) -> void:
	_npc = npc


func is_active() -> bool:
	return phase != Phase.NONE


## Hanno bussato. `outside`: chi risponde è fuori casa e va incontro a chi ha bussato,
## altrimenti va ad aprire da dentro. `p_sought`: di chi è la casa, se non è sua.
func start(p_door: Door, p_visitor: Node3D, outside := false, p_sought: StringName = &"") -> void:
	if is_active():
		return
	door = p_door
	visitor = p_visitor
	sought = p_sought
	_outside = outside
	_left = ANSWER_SECONDS
	_let_in = false
	phase = Phase.TO_VISITOR if outside else Phase.TO_DOOR
	if outside:
		door.answered_from_outside()
	else:
		door.answering(true)
	# Se è seduto (a tavola, a leggere) o a una postazione si alza: da seduto il corpo
	# non cammina. Finita la visita NpcSpot gli fa riprendere il posto.
	if _npc.spot != null:
		_npc.spot.release()


## Da chiamare nel _think del corpo: true finché se ne occupa (il resto aspetta).
func update(delta: float) -> bool:
	if phase == Phase.NONE or phase == Phase.TALKING:
		return false  # il dialogo lo gestisce conversation_partner
	_left -= delta
	if not is_instance_valid(door):
		finish()
		return false
	if _left <= 0.0:
		if phase == Phase.OPEN_FOR_GUEST:
			_let_guest_in()  # ha detto di sì: la porta si apre comunque, anche se è rimasto indietro
		else:
			finish()
		return false
	match phase:
		Phase.TO_DOOR:
			_go_to_door()
		Phase.TO_VISITOR:
			_go_to_visitor()
		Phase.OPEN_FOR_GUEST:
			_open_for_guest()
		Phase.STEP_ASIDE:
			if _walk_to(door.inside_point(ASIDE_DISTANCE), ARRIVE_DISTANCE):
				finish()
	return phase != Phase.NONE and phase != Phase.TALKING


## Da dentro: fino alla porta, la apre e parla sulla soglia.
func _go_to_door() -> void:
	if not _walk_to(door.inside_point(INSIDE_DISTANCE), ARRIVE_DISTANCE):
		return
	door.open(_npc)
	if _visitor_is_player() and visitor.global_position.distance_to(_npc.global_position) <= TALK_DISTANCE + INSIDE_DISTANCE:
		_talk()
	else:
		_npc.say_line("Mah... non c'è nessuno.")
		door.close(_npc)
		finish()


## Da fuori: incontro a chi ha bussato, senza rientrare in casa.
func _go_to_visitor() -> void:
	if not is_instance_valid(visitor) or visitor.global_position.distance_to(_npc.global_position) > GIVE_UP_DISTANCE:
		finish()
		return
	if not _walk_to(visitor.global_position, MEET_DISTANCE):
		return
	if _visitor_is_player():
		_talk()
	else:
		finish()


## Ha detto di sì da fuori: va lui alla porta e la apre per l'invitato. È lì a due passi,
## ci va dritto (la navmesh lo farebbe girare da un'altra entrata); davanti alla porta
## c'è l'invitato, quindi basta arrivarci a un braccio.
func _open_for_guest() -> void:
	var to := door.outside_point(INSIDE_DISTANCE) - _npc.global_position
	to.y = 0.0
	var center := door.doorway_center() - _npc.global_position
	if not door.is_open() and Vector2(center.x, center.z).length() > REACH_DISTANCE and to.length() > ARRIVE_DISTANCE:
		_npc.move_input = to.normalized()
		return
	_let_guest_in()


func _let_guest_in() -> void:
	_npc.move_input = Vector3.ZERO
	door.open(_npc)
	if is_instance_valid(visitor):
		door.hold_open(visitor)
	finish()


func _talk() -> void:
	phase = Phase.TALKING
	_npc.move_input = Vector3.ZERO
	DialogueBox.open_for(_npc, visitor, true)
	if _npc.conversation_partner == null:
		# il dialogo non si è aperto (un altro era già aperto): niente visita a metà
		if not _outside:
			door.close(_npc)
		finish()


## Cammina verso `target`: true quando è arrivato a meno di `near`.
func _walk_to(target: Vector3, near: float) -> bool:
	var to := target - _npc.global_position
	to.y = 0.0
	if to.length() <= near:
		_npc.move_input = Vector3.ZERO
		return true
	_npc.move_input = _npc.steer_to(target)
	return false


func _visitor_is_player() -> bool:
	return is_instance_valid(visitor) and visitor.is_in_group(&"player")


## Il dialogo alla porta si è appena aperto: chi ha aperto al posto del padrone dice
## dov'è (DoorTalk). Lo chiama DialogueBox prima di mostrare il saluto.
func opening(session: DialogueSession) -> void:
	if phase != Phase.TALKING or sought == &"" or sought == _npc.mind.npc_id or not is_instance_valid(door):
		return
	var owner: NpcMind = WorldState.minds.get(sought)
	if owner == null:
		return
	DoorTalk.tell(session, owner, WorldState.property.whereabouts(sought, door), WorldState.make_context(), WorldState.rng)


## Risposta data nel dialogo sulla soglia.
func answered(let_in: bool) -> void:
	_let_in = let_in


## Il dialogo è finito. Con un sì la porta resta aperta per l'invitato e chi ha aperto
## si fa da parte (da fuori: va ad aprirla); se ha detto di no, o non hai chiesto, richiude.
func conversation_ended() -> void:
	if phase != Phase.TALKING:
		return
	if not is_instance_valid(door):
		finish()
		return
	if not _let_in:
		if not _outside:
			door.close(_npc)
		finish()
	elif _outside:
		phase = Phase.OPEN_FOR_GUEST
		_left = OPEN_SECONDS
		_npc.say_line(_npc.line_for(&"porta_apro", VisitRules.LINES[&"porta_apro"]))
	else:
		if is_instance_valid(visitor):
			door.hold_open(visitor)
		phase = Phase.STEP_ASIDE
		_left = ASIDE_SECONDS


func finish() -> void:
	if is_instance_valid(door) and not _outside:
		door.answering(false)
	door = null
	visitor = null
	sought = &""
	phase = Phase.NONE
