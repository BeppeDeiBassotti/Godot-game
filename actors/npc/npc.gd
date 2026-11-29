extends Character
## Un NPC: un Character il cui "cervello" è NpcMind (sim/), l'Utility AI.
## Qui si traduce la decisione della mente in intenzioni per il corpo:
## camminare verso il luogo, saltare gli ostacoli bassi, fare l'animazione
## dell'azione (NpcAction.animation), raccogliere oggetti (NpcAction.pick_up_item).
## Corpo, inventario e azioni fisiche sono gli stessi del giocatore.

const BASE_PHRASES: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
## Raggio entro cui cerca l'oggetto da raccogliere, attorno al luogo dell'azione.
const PICK_UP_SEARCH_RADIUS := 8.0
## Se cammina ma resta fermo per questo tempo, prova a saltare l'ostacolo.
const STUCK_JUMP_SECONDS := 0.5

@export var definition: NpcDefinition
## Distanza entro cui l'NPC è considerato "arrivato" in un luogo.
@export var arrive_distance := 1.2

var mind: NpcMind
var _say_timer := 0.0
var _stuck_time := 0.0
## Oggetto da raccogliere per l'azione corrente (null = nessuno / già fatto).
var _fetch_target: Pickup
var _fetch_done := false
## Con chi sta parlando in un dialogo (null = nessuno): intanto sta fermo e lo guarda.
var conversation_partner: Node3D

@onready var label: Label3D = $Label3D
@onready var perception: Node3D = $Perception


func _ready() -> void:
	if definition == null:
		push_error("%s: manca la NpcDefinition" % name)
		set_physics_process(false)
		return
	character_id = definition.id
	mind = NpcMind.from_definition(definition)
	agent = mind.agent  # inventario condiviso tra mente e corpo
	super._ready()
	mind.action_changed.connect(_on_action_changed)
	picked_up.connect(_on_picked_up)
	WorldState.register_npc(mind)
	if model != null:
		model.apply_appearance(definition.skin_color, definition.shirt_color, definition.pants_color, definition.hair_color, definition.shoes_color)
		model.scale = Vector3.ONE * definition.height_scale
	# TODO(milestone 3): collegare perception.saw/heard a RumorBus.report().


func _physics_process(delta: float) -> void:
	_think(delta)
	super._physics_process(delta)
	_update_label(delta)


## Il "cervello" del corpo: legge mind.current e imposta le intenzioni.
func _think(delta: float) -> void:
	WorldState.set_npc_position(mind.npc_id, global_position)
	move_input = Vector3.ZERO
	wants_sprint = false
	wants_crouch = false
	activity = &""
	if conversation_partner != null:
		_face(conversation_partner.global_position, delta)
		return
	var to_target := _target_position() - global_position
	to_target.y = 0.0
	if mind.current != null and mind.current_target != &"" and to_target.length() > arrive_distance:
		# TODO(milestone 2): usare NavigationAgent3D al posto della linea retta.
		WorldState.set_npc_place(mind.npc_id, &"")
		move_input = to_target.normalized()
		_jump_if_stuck(delta)
		return
	if mind.current == null:
		return
	WorldState.set_npc_place(mind.npc_id, mind.current_target)
	if _fetch_item(delta):
		return
	activity = mind.current.animation
	wants_crouch = activity == &"accovacciato"


## Arrivato sul posto, se l'azione chiede di raccogliere qualcosa va a prenderlo.
## Restituisce true finché se ne sta occupando.
func _fetch_item(delta: float) -> bool:
	if _fetch_done or not mind.current.wants_to_pick_up(mind):
		return false
	if is_busy():
		return true
	if _fetch_target == null or not is_instance_valid(_fetch_target) or not _fetch_target.is_available():
		_fetch_target = _find_pickup(mind.current.pick_up_item)
		if _fetch_target == null:
			_fetch_done = true  # niente da raccogliere qui: pazienza
			return false
	var to_item := _fetch_target.global_position - global_position
	to_item.y = 0.0
	if to_item.length() > reach * 0.6:
		move_input = to_item.normalized()
		_jump_if_stuck(delta)
		return true
	if pick_up(_fetch_target):
		_fetch_done = true
		_fetch_target = null
		return true
	_fetch_done = true  # non ci sta nell'inventario o non raggiungibile
	return false


func _find_pickup(item_id: StringName) -> Pickup:
	var best: Pickup = null
	var best_dist := PICK_UP_SEARCH_RADIUS
	for node in get_tree().get_nodes_in_group(&"pickup"):
		var p := node as Pickup
		if p == null or p.item_id != item_id or not p.is_available():
			continue
		var d := global_position.distance_to(p.global_position)
		if d < best_dist:
			best_dist = d
			best = p
	return best


## Se vuole camminare ma non avanza (sasso, gradino), salta.
func _jump_if_stuck(delta: float) -> void:
	if is_on_floor() and horizontal_speed() < walk_speed * 0.25:
		_stuck_time += delta
		if _stuck_time > STUCK_JUMP_SECONDS:
			_stuck_time = 0.0
			jump()
	else:
		_stuck_time = 0.0


func _on_action_changed(_action: NpcAction) -> void:
	_fetch_done = false
	_fetch_target = null


func _target_position() -> Vector3:
	if mind.current == null or mind.current_target == &"":
		return global_position
	return WorldState.place_position(mind.current_target, global_position)


## Chiamato dal giocatore quando preme E guardando l'NPC: apre il dialogo.
func interact(player: Node) -> void:
	DialogueBox.open_for(self, player)


## Frasario dell'NPC + frasario comune a tutti.
func dialogue_books() -> Array[PhraseBook]:
	var books: Array[PhraseBook] = [mind.phrase_book, BASE_PHRASES]
	return books


## Punto da guardare quando gli si parla (più o meno gli occhi).
func head_position() -> Vector3:
	var h := 1.55 * (definition.height_scale if definition != null else 1.0)
	return global_position + Vector3(0.0, h, 0.0)


func begin_conversation(partner: Node3D) -> void:
	conversation_partner = partner
	label.visible = false  # nome e battute sono già nella finestra di dialogo


func end_conversation() -> void:
	conversation_partner = null
	label.visible = true


func _face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(turn_speed * delta, 0.0, 1.0))


func _say(text: String) -> void:
	label.text = "%s: %s" % [mind.display_name, text]
	_say_timer = 4.0


func _update_label(delta: float) -> void:
	if conversation_partner != null:
		return  # le battute sono nella finestra di dialogo
	if _say_timer > 0.0:
		_say_timer -= delta
		return
	var doing := mind.current.display_name if mind.current != null else "..."
	label.text = "%s\n%s" % [mind.display_name, doing]


## Come il giocatore: ciò che raccoglie lo tiene in mano, se la mano è libera
## (Ernesto torna dal bosco con la legna in mano).
func _on_picked_up(item: ItemInstance) -> void:
	if equipped == null and slot_of(item) == &"":
		equip(item, AgentState.SLOT_MAIN)
