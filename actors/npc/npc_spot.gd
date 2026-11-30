class_name NpcSpot
extends RefCounted
## Il posto preciso dove un NPC fa un'attività: un posto a sedere (Seat) per le
## azioni da seduti, o una postazione (Workstation) per quelle che ne chiedono una
## (NpcAction.station: fornelli, bancone, tavolo delle carte, sgabello della stalla...).
## Aiutante di npc.gd: trova il posto libero, ci fa arrivare il corpo, lo mette
## nel punto giusto girato dalla parte giusta e lo libera al cambio di azione.

## Entro quanti metri cerca un posto a sedere libero nel luogo.
const SEAT_SEARCH := 8.0
## Entro quanti metri cerca la postazione (l'orto è dietro casa, la campana in fondo alla chiesa).
const STATION_SEARCH := 40.0
## Da quanto vicino si accomoda su un sedile (i banchi sono troppo stretti per la navmesh).
const SNAP := 2.5
## A una postazione in piedi ci arriva camminando fin qui.
const REACH := 0.5
## Secondi a due passi dal posto senza riuscire a entrarci, poi si accomoda comunque.
const NEAR_SECONDS := 4.0
## Secondi di cammino verso il posto oltre cui lascia perdere e fa l'attività dov'è.
const WALK_SECONDS := 45.0
## Animazioni che si fanno da seduti: senza postazione cercano un posto a sedere.
const SEATED: Array[StringName] = [&"seduto", &"giocare_carte", &"leggere", &"scrivere", &"mangiare_seduto", &"bere_seduto"]

## Il sedile o la postazione presa (null = nessuna).
var spot: Marker3D
## L'animazione da tenere mentre è sul posto (anche se gli si parla).
var animation: StringName = &""

var _body: Character
var _navigation: NpcNavigation
var _return := Vector3.ZERO  # dove si rimette in piedi
var _near := 0.0
var _walk := 0.0
var _failed := false         # nessun posto: fa l'attività dov'è fino alla prossima azione
var _action: NpcAction       # l'azione per cui ha preso il posto


func _init(body: Character, navigation: NpcNavigation) -> void:
	_body = body
	_navigation = navigation


func is_taken() -> bool:
	return spot != null


## Da chiamare a ogni passo mentre l'azione si svolge nel luogo `place`. Porta il
## corpo al posto giusto (imposta `move_input` tramite `steer`) e restituisce
## l'animazione da fare adesso (&"" mentre ci sta andando).
func use(delta: float, place: StringName, action: NpcAction, steer: Callable) -> StringName:
	var wants_seat := SEATED.has(action.animation)
	if action.station == &"" and not wants_seat:
		return action.animation
	animation = &"seduto_panca" if action.animation == &"seduto" else action.animation
	_action = action
	if _body.seated:
		return animation
	if _failed:
		return _fallback(action)
	if spot == null:
		spot = _find(place, action, wants_seat)
		if spot == null:
			_failed = true
			return _fallback(action)
		spot.set(&"occupant", _body)
	var to := spot.global_position - _body.global_position
	to.y = 0.0
	var reach := SNAP if wants_seat or spot is Seat else REACH
	if to.length() > reach:
		_walk += delta
		if to.length() <= SNAP:
			_near += delta
		if _walk > WALK_SECONDS and to.length() > SNAP:
			# non ci arriva: niente teletrasporto, fa l'attività dov'è
			spot.set(&"occupant", null)
			spot = null
			_failed = true
			return _fallback(action)
		if _near <= NEAR_SECONDS:
			_body.move_input = steer.call(spot.global_position)
			return &""
	_return = _body.global_position
	_body.seated = true
	_navigation.set_avoidance(false)
	_body.collision.disabled = true
	_body.global_position = spot.global_position
	_body.rotation.y = spot.global_rotation.y
	return animation


## La mente ha scelto `action`: se è la stessa di prima ed è già al suo posto ci
## resta (Rosa che continua a servire non esce e rientra dal banco), altrimenti si alza.
func change_action(action: NpcAction) -> void:
	if action != null and action == _action and _body.seated:
		return
	release()


## Si alza e libera il posto.
func release() -> void:
	if _body.seated:
		_body.global_position = _return
		_body.collision.disabled = false
		_navigation.set_avoidance(true)
		_body.seated = false
	if spot != null:
		spot.set(&"occupant", null)
		spot = null
	_near = 0.0
	_walk = 0.0
	_failed = false
	_action = null
	animation = &""


func _find(place: StringName, action: NpcAction, wants_seat: bool) -> Marker3D:
	var tree := _body.get_tree()
	if action.station != &"":
		var station := Workstation.nearest_free(tree, _body.global_position, action.station, place, STATION_SEARCH)
		if station != null or not wants_seat:
			return station
	return Seat.nearest_free(tree, _body.global_position, SEAT_SEARCH, place)


## Senza posto: in piedi si fa lo stesso sul posto; da seduti ci si siede per terra.
static func _fallback(action: NpcAction) -> StringName:
	return &"seduto" if SEATED.has(action.animation) else action.animation
