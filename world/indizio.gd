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

## Il modello si appoggia sulla prima superficie trovata scendendo da quest'altezza.
const SETTLE_FROM := 1.0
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
		var spot_at := container.global_position + toward * 0.6 + side * (count * 0.3 - 0.15)
		spot._taken_out = true
		spot._refresh()
		spot._settle(spot_at)
		count += 1
	return count


## Al primo passo della fisica il paese c'è tutto: allora si appoggia.
func _settle_later() -> void:
	var at := global_position
	await get_tree().physics_frame
	if is_inside_tree():
		_settle(at)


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
