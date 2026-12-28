class_name NpcLockedOut
extends RefCounted
## Chi vuole raggiungere qualcuno chiuso in una casa d'altri con tutte le porte chiuse a
## chiave non sbatte contro l'anta: si ferma davanti alla porta, fuori, e aspetta lì
## Le finestre non contano: gli abitanti non le scavalcano
## (prova di gioco del 13/12/2026: Ernesto e l'appuntato bloccati più volte alla porta di
## Don Livio mentre il giocatore era dentro). Aiutante di `Npc.steer_to`.

## Quanto davanti alla soglia aspetta (fuori dal vano: NpcNavigation.DOORWAY_KEEP_CLEAR).
const WAIT_METERS := 1.9
## Ogni quanto rivede le porte (secondi reali).
const CHECK_SECONDS := 0.5
## Così vicino al punto d'attesa è arrivato.
const ARRIVED := 0.6
## Entro questi metri dal punto d'attesa un altro lo occupa.
const CROWD := 1.2
## Chi è lì solo per la sua giornata (il pranzo all'osteria, la spesa) dopo questi secondi
## reali davanti alla porta chiusa lascia perdere e sceglie altro.
const PATIENCE_SECONDS := 12.0

var _npc: Npc
var _check_left := 0.0
var _wait_at: Variant = null   # Vector3 davanti alla porta, o null = cammina come sempre
var _door: Door
var _waited := 0.0


func _init(npc: Npc) -> void:
	_npc = npc


## Dove andare al posto di `target`: null se si passa (o non serve passare da una porta),
## altrimenti il punto davanti alla porta chiusa più vicina.
func goal_for(target: Vector3, delta: float) -> Variant:
	_check_left -= delta
	if _check_left > 0.0:
		return _wait_at
	_check_left = CHECK_SECONDS
	_wait_at = null
	_door = null
	var zones: BuildingZones = WorldState.buildings
	var there := zones.building_at(target + Vector3.UP * 0.5)
	if there == &"" or there == zones.building_at(_npc.global_position + Vector3.UP * 0.5):
		return null
	var best_dist := INF
	for node in _npc.get_tree().get_nodes_in_group(&"porte"):
		var d0 := node as Door
		if d0 == null or d0 is HouseWindow or d0.building() != there:
			continue
		if d0.is_inner():
			continue  # la porta della cucina è aperta, ma da fuori non ci si arriva
		if d0.lets_through(_npc):
			return null  # c'è una porta da cui passa: la navmesh fa il resto
		var d := _npc.global_position.distance_to(d0.doorway_center())
		if d < best_dist:
			best_dist = d
			_door = d0
	if _door != null:
		_wait_at = _door.outside_point(WAIT_METERS)
	return _wait_at


## Vero se è già davanti alla porta chiusa ad aspettare.
func waiting() -> bool:
	if not (_wait_at is Vector3):
		return false
	var to: Vector3 = (_wait_at as Vector3) - _npc.global_position
	to.y = 0.0
	if to.length() <= ARRIVED:
		return true
	# il posto davanti alla porta l'ha preso un altro: chi è già a portata di porta aspetta
	# lì accanto. Prima si accalcavano in cinque attorno allo stesso punto, nessuno ci
	# arrivava, e l'appuntato non bussava né sfondava (prova "porta sfondata", 13/12/2026)
	var at_door := _npc.global_position - _door.doorway_center()
	at_door.y = 0.0
	return at_door.length() <= BreakIn.AT_DOOR and _spot_taken(_wait_at as Vector3)


## Per chi segue la sua mente e non ha niente di urgente di là: vero quando ha aspettato
## abbastanza. Prima restava lì finché non gli veniva un bisogno urgente: la mente non
## sapeva della porta (Aldo un'ora e mezza davanti all'osteria chiusa, prova del 22/12/2026).
func tired_of_waiting(delta: float) -> bool:
	if not (_wait_at is Vector3) or _npc.break_in.urgent():
		_waited = 0.0
		return false
	if waiting():
		_waited += delta  # si somma: voltarsi a guardare qualcosa non fa ricominciare da capo
	if _waited < PATIENCE_SECONDS:
		return false
	_waited = 0.0
	return true


## Un altro è già nel punto d'attesa (o lì a un passo).
func _spot_taken(spot: Vector3) -> bool:
	for id: StringName in WorldState.npc_positions:
		if id == _npc.mind.npc_id:
			continue
		var d: Vector3 = (WorldState.npc_positions[id] as Vector3) - spot
		d.y = 0.0
		if d.length() <= CROWD:
			return true
	return false


## La porta davanti a cui aspetta (per guardarla), o null.
func door() -> Door:
	return _door
