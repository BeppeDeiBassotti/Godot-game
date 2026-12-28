class_name NpcSpot
extends RefCounted
## Il posto preciso dove un NPC fa un'attività: un posto a sedere (Seat) per le
## azioni da seduti, o una postazione (Workstation) per quelle che ne chiedono una
## (NpcAction.station: fornelli, bancone, tavolo delle carte, sgabello della stalla...).
## Aiutante di npc.gd: trova il posto libero, ci fa arrivare il corpo, lo mette
## nel punto giusto girato dalla parte giusta e lo libera al cambio di azione.

## Entro quanti metri cerca un posto a sedere libero nel luogo.
const SEAT_SEARCH := 8.0
## In casa propria cerca una sedia in tutta la casa.
const HOME_SEAT_SEARCH := 20.0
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

## Chi beve senza postazione (alla fontana) va al bordo della fonte più vicina e la
## guarda fisso finché beve: una fonte è un mobile da usare (world/mobile_uso.gd) che fa bere.
const DRINK := &"bere"
## Entro quanti metri dal luogo cerca la fonte.
const WATER_SEARCH := 8.0
## A che distanza dal bordo della vasca si ferma.
const WATER_GAP := 0.7
## Da quanto vicino al punto si ferma: il più possibile, la vasca lo ferma comunque.
const WATER_REACH := 0.2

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
var _water: Node3D           # la fonte a cui beve (null = nessuna)
var _water_point := Vector3.ZERO


func _init(body: Character, navigation: NpcNavigation) -> void:
	_body = body
	_navigation = navigation


func is_taken() -> bool:
	return spot != null


## Sta bevendo alla fonte (arrivato al bordo): la testa resta giù, niente occhiate in giro.
func is_drinking() -> bool:
	return settled and _water != null


## Da chiamare a ogni passo mentre l'azione si svolge nel luogo `place`. Porta il
## corpo al posto giusto (imposta `move_input` tramite `steer`) e restituisce
## l'animazione da fare adesso (&"" mentre ci sta andando).
func use(delta: float, place: StringName, action: NpcAction, steer: Callable) -> StringName:
	var wants_seat := SEATED.has(action.animation) or action.animation == LYING
	if action.station == &"" and not wants_seat:
		if action.animation == DRINK:
			return _drink(delta, action, steer)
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
	_water = null
	animation = &""
	prop = &""


## Bere alla fonte: va al bordo dalla parte da cui arriva, poi resta girato verso
## l'acqua. Senza una fonte vicina beve dov'è, come prima.
func _drink(delta: float, action: NpcAction, steer: Callable) -> StringName:
	_action = action
	if _water == null and not _failed:
		_water = _water_source()
		_failed = _water == null
		if _water != null:
			_water_point = _edge_point(_water)
	if _water == null or not is_instance_valid(_water):
		return action.animation
	if not settled:
		var left := _flat_distance(_water_point)
		if left <= SNAP:
			_near += delta  # a due passi va bene lo stesso (c'è gente, il bordo è più largo)
		if left > WATER_REACH and _walk <= WALK_SECONDS and _near <= NEAR_SECONDS:
			_walk += delta
			var move: Vector3 = steer.call(_water_point)
			if move.length() > 0.01 or _walk < 1.0:
				_body.move_input = move
				return &""
			# la navigazione si è fermata lì vicino (qualcuno davanti): beve da lì
		settled = true
		_return = _body.global_position
	var to := _water.global_position - _body.global_position
	to.y = 0.0
	if to.length() > 0.05:
		_body.rotation.y = atan2(-to.x, -to.z)
	return action.animation


## La fonte più vicina: un mobile da usare che fa bere, entro WATER_SEARCH metri e dalla sua
## parte dei muri. Tóni in casa sceglieva l'abbeveratoio di là dal muro: ci andava contro,
## poi si scostava dalla porta, e restava lì a fare avanti e indietro (prova del 24/12/2026).
func _water_source() -> Node3D:
	var here := WorldState.buildings.building_at(_body.global_position + Vector3.UP * 0.5)
	var best: Node3D = null
	var best_d := WATER_SEARCH
	for node in _body.get_tree().get_nodes_in_group(&"mobili_uso"):
		var fx := node as Node3D
		var act: NpcAction = fx.get(&"activity") if fx != null else null
		if act == null or act.id != DRINK:
			continue
		if WorldState.buildings.building_at(fx.global_position + Vector3.UP * 0.5) != here:
			continue
		var d := _flat_distance(fx.global_position)
		if d < best_d:
			best_d = d
			best = fx
	return best


## Il punto appena fuori dal bordo della fonte più vicino a chi arriva (la forma della
## fonte è una scatola: si prende il punto del bordo e ci si scosta di WATER_GAP).
func _edge_point(fx: Node3D) -> Vector3:
	var half := Vector3(0.5, 0.0, 0.5)
	for child in fx.get_children():
		var shape := child as CollisionShape3D
		if shape != null and shape.shape is BoxShape3D:
			half = (shape.shape as BoxShape3D).size * 0.5
	var local := fx.to_local(_body.global_position)
	local.y = 0.0
	if local.length() < 0.01:
		local = Vector3(0.0, 0.0, 1.0)
	var edge := Vector3(clampf(local.x, -half.x, half.x), 0.0, clampf(local.z, -half.z, half.z))
	var out := local - edge
	if out.length() < 0.01:
		out = local  # già dentro la scatola: esce verso dov'era
	edge += out.normalized() * WATER_GAP
	var point := fx.to_global(edge)
	point.y = _body.global_position.y
	return point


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
	return mind != null and Terror.is_terrified(mind, GameClock.time.total_hours) and not Panic.is_away(mind, GameClock.time.total_hours) and not WorldState.buildings.is_empty()


func _find_any(place: StringName, action: NpcAction, wants_seat: bool) -> Marker3D:
	var tree := _body.get_tree()
	if action.animation == LYING:
		return Workstation.nearest_free(tree, _body.global_position, BED, &"", BED_SEARCH)
	if action.station != &"":
		var station := Workstation.nearest_free(tree, _body.global_position, action.station, place, STATION_SEARCH)
		if station != null or not wants_seat:
			return station
	# a casa sua la tavola la sa trovare anche dal piano di sopra: prima chi si svegliava
	# affamato mangiava in piedi in camera (diario del 28/12/2026)
	var info: PlaceInfo = WorldState.places.get(place)
	var at_home := info != null and info.has_tag(&"casa") and Household.same_home(info.owner_id, _body.get(&"mind").npc_id if _body.get(&"mind") != null else &"", WorldState.households)
	return Seat.nearest_free(tree, _body.global_position, HOME_SEAT_SEARCH if at_home else SEAT_SEARCH, place)


## Senza posto: vedi SeatRules.without_seat (niente seduti sul nulla).
static func _fallback(action: NpcAction) -> StringName:
	return SeatRules.without_seat(action.animation)
