class_name ClueSpot
extends StaticBody3D
## Un indizio che c'è davvero (scheda 18): un oggetto messo dove deve stare (la lattina
## piena di monete dietro la panca della fermata, la giacca appesa all'ingresso…). Non
## basta passarci vicino: il giocatore lo guarda col mirino e preme E ("esamina"), si
## apre la pagina che spiega cosa ha visto (ui/clue_screen.gd) e l'indizio entra nel
## taccuino (PlayerKnowledge.see → ClueBook.seen, Clue di tipo PLACE con `ref` = thing).
## Il modello lo costruisce ClueShapes secondo `shape`. Si mette nella scena come i luoghi
## (R13): quelli del paese li scrive tools/modelli/indizi_paese.py.
## Quelli chiusi in un mobile (`inside`) non si vedono finché il giocatore non apre il
## mobile: allora li tira fuori e li posa davanti (reveal_in), e si esaminano allo stesso modo.

## L'id della cosa: lo stesso scritto nel `ref` dell'indizio.
@export var thing: StringName
## La forma del modello (ClueShapes.SHAPES).
@export var shape: StringName = &"foglio"
## Come si chiama a parole ("una lattina piena di monete"): suggerimento e pagina.
@export var title: String = ""
## Se sta chiuso in un mobile (l'id del contenitore): si tira fuori aprendolo.
@export var inside: StringName
## Dentro un edificio: fin dove (metri dal suo punto) si cerca un mobile su cui stare, un
## tavolo, un bancone, un comò, un letto. 0 = si posa dove cade (fuori, o le cose da
## terra di ClueShapes.FLOOR_SHAPES).
@export var search: float = 0.0

## Per terra: si appoggia sulla prima superficie trovata scendendo da quest'altezza
## (bassa: la latta sotto il carretto resta sotto, le carte sotto il letto pure).
const SETTLE_FROM := 0.4
## Su un mobile: altezze buone sopra il pavimento (da un letto basso a uno scaffale alto).
const SHELF_LOW := 0.6
const SHELF_HIGH := 1.95
## Passo della griglia con cui si cerca il mobile, e mezzo lato del piano libero che serve.
const SHELF_STEP := 0.2
const SHELF_ROOM := 0.15
## Due indizi non stanno più vicini di così.
const SPACING := 0.35

## I posti già presi dagli indizi sistemati (per non metterne due uno sull'altro).
static var _taken: Array[Vector3] = []
## Ogni quanto ricontrolla se è sparito o se è stato tirato fuori (secondi reali).
const REFRESH_SECONDS := 1.0
## La collisione non è mai più piccola di così: si deve poter mirare anche una chiave.
const MIN_PICK := Vector3(0.3, 0.15, 0.3)

var _model: Node3D
var _shape_node: CollisionShape3D
var _taken_out := false
var _wait := 0.0


func _ready() -> void:
	add_to_group(&"indizi")
	if get_tree().get_nodes_in_group(&"indizi").size() == 1:
		_taken.clear()  # il primo indizio di un paese nuovo (anche dopo un caricamento)
	collision_layer = Pickup.ITEM_LAYER  # come gli oggetti: il mirino lo vede, chi cammina no
	collision_mask = 0
	_model = ClueShapes.build(shape)
	add_child(_model)
	rotation.y = float(hash(String(thing)) % 628) / 100.0
	var box := ClueShapes.bounds(_model)
	var pick := BoxShape3D.new()
	pick.size = box.size.max(MIN_PICK)
	_shape_node = CollisionShape3D.new()
	_shape_node.shape = pick
	_shape_node.position = box.get_center()
	add_child(_shape_node)
	_refresh()
	if inside == &"":
		_settle_later()


## Suggerimento sotto il mirino (ui/interaction_prompt.gd).
func interaction_hint() -> String:
	return "E: esamina %s" % (title if title != "" else "da vicino")


## E: lo guarda da vicino. Per il giocatore apre la pagina dell'indizio.
func interact(by: Node) -> void:
	var agent: AgentState = by.get(&"agent") if by != null else null
	if agent == null or agent.id != AgentState.PLAYER_ID or not visible:
		return
	var page := ClueBook.examine(WorldState.player_knowledge, thing, GameClock.time.total_hours)
	ClueScreen.open_for(by, title, page["rows"], page["footer"])


## Il padrone l'ha fatto sparire (SecretAftermath.hide_evidence): non c'è più niente da vedere.
func gone() -> bool:
	return SecretAftermath.is_gone(WorldState.secrets, thing)


## Il giocatore ha aperto un mobile: quello che c'era chiuso dentro lo tira fuori e lo
## posa davanti al mobile, dalla parte di chi l'ha aperto. Restituisce quanti.
static func reveal_in(tree: SceneTree, container: Node3D, container_id: StringName, by: Node3D) -> int:
	var count := 0
	for node in tree.get_nodes_in_group(&"indizi"):
		var spot := node as ClueSpot
		if spot == null or spot.inside != container_id or spot.gone():
			continue
		var toward := Vector3.FORWARD
		if by != null:
			toward = by.global_position - container.global_position
			toward.y = 0.0
			toward = toward.normalized() if toward.length() > 0.01 else Vector3.FORWARD
		var side := toward.cross(Vector3.UP)
		spot._taken_out = true
		spot._refresh()
		# sopra il mobile se è basso abbastanza, sennò per terra davanti
		var on_top := spot._find_shelf(container.global_position, 0.8)
		if on_top != Vector3.INF:
			spot._place_at(on_top)
		else:
			spot._settle(container.global_position + toward * 0.6 + side * (count * 0.3 - 0.15))
		count += 1
	return count


## Al primo passo della fisica il paese c'è tutto: allora si appoggia, su un mobile vicino
## se è una cosa da mobile e sta dentro un edificio, sennò dove cade.
func _settle_later() -> void:
	var at := global_position
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	if search > 0.0 and not ClueShapes.FLOOR_SHAPES.has(shape):
		var shelf := _find_shelf(at, search)
		if shelf != Vector3.INF:
			_place_at(shelf)
			return
	_settle(at)


## Il piano di un mobile più vicino a `hint` entro `radius` metri: abbastanza alto da non
## essere il pavimento, abbastanza basso da arrivarci, piatto e largo quanto basta, e non
## già preso da un altro indizio. Vector3.INF se non ce n'è.
func _find_shelf(hint: Vector3, radius: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_d := INF
	var steps := int(ceil(radius / SHELF_STEP))
	for ix in range(-steps, steps + 1):
		for iz in range(-steps, steps + 1):
			var off := Vector3(ix * SHELF_STEP, 0.0, iz * SHELF_STEP)
			var d := off.length()
			if d > radius or d >= best_d:
				continue
			var top := _surface(space, hint + off, hint.y)
			if top == Vector3.INF or not _flat_around(space, top, hint.y) or _is_taken(top):
				continue
			best = top
			best_d = d
	return best


## Il piano di un mobile sotto il punto (x, z), tra SHELF_LOW e SHELF_HIGH sopra `floor_y`.
func _surface(space: PhysicsDirectSpaceState3D, at: Vector3, floor_y: float) -> Vector3:
	var from := Vector3(at.x, floor_y + SHELF_HIGH + 0.05, at.z)
	var query := PhysicsRayQueryParameters3D.create(from, Vector3(at.x, floor_y + SHELF_LOW - 0.05, at.z))
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.9:
		return Vector3.INF
	# non sulla stufa, sul lettino del dottore, sul gabinetto o sul materasso
	var on: Object = hit["collider"]
	if on is Stove or on is ExamCouch or on is UsableFixture:
		return Vector3.INF
	return hit["position"] as Vector3


## Intorno al punto il piano continua alla stessa altezza: ci sta un oggetto, non è uno spigolo.
func _flat_around(space: PhysicsDirectSpaceState3D, top: Vector3, floor_y: float) -> bool:
	for dir: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var near := _surface(space, top + dir * SHELF_ROOM, floor_y)
		if near == Vector3.INF or absf(near.y - top.y) > 0.03:
			return false
	return true


static func _is_taken(point: Vector3) -> bool:
	for p in _taken:
		if p.distance_to(point) < SPACING:
			return true
	return false


func _place_at(point: Vector3) -> void:
	global_position = point
	_taken.append(point)


## Lo posa sulla prima superficie sotto `point` (un tavolo, il pavimento, il terreno).
func _settle(point: Vector3) -> void:
	global_position = point
	if not is_inside_tree():
		return
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * SETTLE_FROM, point + Vector3.DOWN * 0.6)
	query.collision_mask = 1  # il mondo, non gli oggetti
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit["position"] as Vector3
	_taken.append(global_position)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = REFRESH_SECONDS
	_refresh()


## Si vede (e si mira) se non l'hanno fatto sparire e, se stava in un mobile, se è stato tirato fuori.
func _refresh() -> void:
	var shown := not gone() and (inside == &"" or _taken_out)
	if shown == visible and (_shape_node == null or _shape_node.disabled != shown):
		return
	visible = shown
	if _shape_node != null:
		_shape_node.disabled = not shown
