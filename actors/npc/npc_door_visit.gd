class_name NpcDoorVisit
extends RefCounted
## Il padrone di casa che va ad aprire quando qualcuno bussa: cammina fino alla
## porta (dalla parte di dentro), la apre e, se chi ha bussato è il giocatore ed è
## lì davanti, parte il dialogo sulla soglia ("Posso entrare?", VisitRules).
## Se dice di no richiude la porta a fine dialogo. Tolto da npc.gd per tenerlo leggibile.

## Secondi reali massimi per arrivare alla porta: poi lascia perdere.
const ANSWER_SECONDS := 25.0
## Distanza dalla porta, dentro casa, in cui si ferma ad aprire.
const INSIDE_DISTANCE := 1.0
const ARRIVE_DISTANCE := 0.8
## Chi ha bussato deve essere ancora qui davanti per parlare.
const TALK_DISTANCE := 4.0

var door: Door
var visitor: Node3D
var _npc: Character
var _left := 0.0
var _talking := false
var _refused := false


func _init(npc: Character) -> void:
	_npc = npc


func is_active() -> bool:
	return door != null


## Hanno bussato: va ad aprire.
func start(p_door: Door, p_visitor: Node3D) -> void:
	if is_active():
		return
	door = p_door
	visitor = p_visitor
	_left = ANSWER_SECONDS
	_talking = false
	_refused = false
	door.answering(true)
	# Se è seduto (a tavola, a leggere) o a una postazione si alza: da seduto il corpo
	# non cammina. Finita la visita NpcSpot gli fa riprendere il posto.
	var spot: Variant = _npc.get(&"spot")
	if spot is NpcSpot:
		(spot as NpcSpot).release()


## Da chiamare nel _think del corpo: true finché se ne occupa (il resto aspetta).
func update(delta: float) -> bool:
	if not is_active():
		return false
	if _talking:
		return false  # il dialogo lo gestisce conversation_partner
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(door):
		finish()
		return false
	var inside := door.inside_point(INSIDE_DISTANCE)
	var to := inside - _npc.global_position
	to.y = 0.0
	if to.length() > ARRIVE_DISTANCE:
		_npc.move_input = _npc.call(&"_steer_to", inside)
		return true
	door.open(_npc)
	if is_instance_valid(visitor) and visitor.is_in_group(&"player") \
			and visitor.global_position.distance_to(_npc.global_position) <= TALK_DISTANCE + INSIDE_DISTANCE:
		_talking = true
		DialogueBox.open_for(_npc, visitor, true)
	else:
		_npc.call(&"_say", "Mah... non c'è nessuno.")
		door.close(_npc)
		finish()
	return true


## Risposta data nel dialogo sulla soglia.
func answered(let_in: bool) -> void:
	_refused = not let_in


## Il dialogo è finito: se ha detto di no (o non hai chiesto), richiude.
func conversation_ended() -> void:
	if not _talking:
		return
	if _refused and is_instance_valid(door):
		door.close(_npc)
	finish()


func finish() -> void:
	if is_instance_valid(door):
		door.answering(false)
	door = null
	visitor = null
	_talking = false
