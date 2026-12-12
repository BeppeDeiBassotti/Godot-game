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
## Secondi a due passi dal posto senza riuscire a entrarci: poi su un sedile si accomoda
## comunque (i banchi sono fuori dalla navmesh); a una postazione in piedi lavora da lì.
const NEAR_SECONDS := 4.0
## Secondi di cammino verso il posto oltre cui lascia perdere e fa l'attività dov'è.
const WALK_SECONDS := 45.0
## Animazioni che si fanno da seduti: senza postazione cercano un posto a sedere.
const SEATED := SeatRules.SEATED
## Chi dorme si sdraia sul letto (postazione "letto" accanto al suo segnaposto, creata
## da tools/modelli/arredo_interni.giacigli): come da seduti, posato lì senza collisione.
const LYING := &"dormire"
const BED := &"letto"
## Entro quanti metri dal posto in cui dorme cerca il letto (il segnaposto è accanto al letto).
const BED_SEARCH := 3.0

## Strato di collisione di chi è seduto (il 6): nessuno ci sbatte contro, ma i colpi
## (raggi su tutti gli strati) lo prendono lo stesso.
const SEATED_LAYER := 32

## Il sedile o la postazione presa (null = nessuna).
var spot: Marker3D
## L'animazione da tenere mentre è sul posto (anche se gli si parla).
var animation: StringName = &""
## L'oggetto di scena dell'attività (sim/activity_props.gd), tenuto anche mentre gli si parla.
var prop: StringName = &""
## Vero quando è al suo posto: seduto (fermo, senza collisione) o in piedi alla postazione.
var settled := false

var _body: Character
var _navigation: NpcNavigation
var _return := Vector3.ZERO  # dov'era quando si è messo al posto (da seduto, dove si rialza)
var _near := 0.0
var _walk := 0.0
var _failed := false         # nessun posto: fa l'attività dov'è fino alla prossima azione
var _action: NpcAction       # l'azione per cui ha preso il posto
var _layer := 1              # strati di collisione da rimettere quando si alza
var _mask := 1


func _init(body: Character, navigation: NpcNavigation) -> void:
	_body = body
	_navigation = navigation


func is_taken() -> bool:
	return spot != null


## Da chiamare a ogni passo mentre l'azione si svolge nel luogo `place`. Porta il
## corpo al posto giusto (imposta `move_input` tramite `steer`) e restituisce
## l'animazione da fare adesso (&"" mentre ci sta andando).
func use(delta: float, place: StringName, action: NpcAction, steer: Callable) -> StringName:
	var wants_seat := SEATED.has(action.animation) or action.animation == LYING
	if action.station == &"" and not wants_seat:
		return action.animation
	animation = &"seduto_panca" if action.animation == &"seduto" else action.animation
	prop = ActivityProps.for_action(action)
	_action = action
	if settled and not _body.seated and spot != null:
		# in piedi può essersi mosso (ha aperto la porta a chi bussava, l'hanno spinto):
		# se si è allontanato torna alla postazione, altrimenti si rigira dalla parte giusta
		if _flat_distance(_return) > REACH + 0.6:
			settled = false
			_near = 0.0
			_walk = 0.0
	if settled:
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
	settled = true
	_return = _body.global_position
	_body.rotation.y = spot.global_rotation.y
	if not wants_seat:
		if to.length() > REACH:
			_body.rotation.y = atan2(-to.x, -to.z)  # non c'è arrivato (aiuola, bancone): lavora rivolto lì
		# in piedi resta un corpo solido dov'è arrivato: non salta sul punto e non si attraversa
		return animation
	# da seduti è l'unico punto in cui il corpo viene posato a mano, e solo da SNAP metri:
	# sedie e banchi sono fuori dalla navmesh, a piedi non ci si arriva
	_body.seated = true
	_navigation.set_avoidance(false)
	# il corpo non urta più niente (sta dentro la panca), ma resta colpibile: armi e
	# pugni lanciano raggi su tutti gli strati, chi cammina guarda solo lo strato 1
	_layer = _body.collision_layer
	_mask = _body.collision_mask
	_body.collision_layer = SEATED_LAYER
	_body.collision_mask = 0
	_body.global_position = spot.global_position
	_body.rotation.y = spot.global_rotation.y
	return animation


## La mente ha scelto `action`: se è la stessa di prima ed è già al suo posto ci
## resta (Rosa che continua a servire non esce e rientra dal banco), altrimenti si alza.
func change_action(action: NpcAction) -> void:
	if action != null and action == _action and settled:
		return
	release()


## Si alza e libera il posto.
func release() -> void:
	if _body.seated:
		_body.global_position = _return
		_body.collision_layer = _layer
		_body.collision_mask = _mask
		_navigation.set_avoidance(true)
		_body.seated = false
	if spot != null:
		spot.set(&"occupant", null)
		spot = null
	settled = false
	_near = 0.0
	_walk = 0.0
	_failed = false
	_action = null
	animation = &""
	prop = &""


func _flat_distance(point: Vector3) -> float:
	var to := point - _body.global_position
	to.y = 0.0
	return to.length()


func _find(place: StringName, action: NpcAction, wants_seat: bool) -> Marker3D:
	var found := _find_any(place, action, wants_seat)
	if found != null and _hiding() and WorldState.buildings.building_at(found.global_position + Vector3.UP) == &"":
		return null  # terrorizzato: niente panca sull'uscio, resta dentro tra i muri
	return found


## Chi è terrorizzato (si è chiuso in casa) non usa i posti fuori dai muri.
func _hiding() -> bool:
	var mind: NpcMind = _body.get(&"mind")
	return mind != null and Terror.is_terrified(mind, GameClock.time.total_hours) and not WorldState.buildings.is_empty()


func _find_any(place: StringName, action: NpcAction, wants_seat: bool) -> Marker3D:
	var tree := _body.get_tree()
	if action.animation == LYING:
		return Workstation.nearest_free(tree, _body.global_position, BED, &"", BED_SEARCH)
	if action.station != &"":
		var station := Workstation.nearest_free(tree, _body.global_position, action.station, place, STATION_SEARCH)
		if station != null or not wants_seat:
			return station
	return Seat.nearest_free(tree, _body.global_position, SEAT_SEARCH, place)


## Senza posto: vedi SeatRules.without_seat (niente seduti sul nulla).
static func _fallback(action: NpcAction) -> StringName:
	return SeatRules.without_seat(action.animation)
