extends CharacterBody3D
## Il "corpo" di un NPC: legge mind.current e lo esegue (cammina verso il luogo).
## Tutta la decisione sta in NpcMind (sim/), qui niente logica sociale.

const BASE_PHRASES: PhraseBook = preload("res://data/dialogue/base_phrases.tres")

@export var definition: NpcDefinition
@export var walk_speed := 1.6
## Distanza entro cui l'NPC è considerato "arrivato" in un luogo.
@export var arrive_distance := 1.2

var mind: NpcMind
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _say_timer := 0.0

@onready var label: Label3D = $Label3D
@onready var perception: Node3D = $Perception


func _ready() -> void:
	if definition == null:
		push_error("%s: manca la NpcDefinition" % name)
		set_physics_process(false)
		return
	mind = NpcMind.from_definition(definition)
	WorldState.register_npc(mind)
	# TODO(milestone 3): collegare perception.saw/heard a RumorBus.report().


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var target := _target_position()
	var to_target := target - global_position
	to_target.y = 0.0
	WorldState.set_npc_position(mind.npc_id, global_position)
	if mind.current != null and mind.current_target != &"" and to_target.length() > arrive_distance:
		# TODO(milestone 2): usare NavigationAgent3D al posto della linea retta.
		WorldState.set_npc_place(mind.npc_id, &"")
		var dir := to_target.normalized()
		velocity.x = dir.x * walk_speed
		velocity.z = dir.z * walk_speed
		look_at(global_position + dir, Vector3.UP)
	else:
		if mind.current != null:
			WorldState.set_npc_place(mind.npc_id, mind.current_target)
		velocity.x = 0.0
		velocity.z = 0.0
	move_and_slide()
	_update_label(delta)


func _target_position() -> Vector3:
	if mind.current == null or mind.current_target == &"":
		return global_position
	return WorldState.place_position(mind.current_target, global_position)


## Chiamato dal giocatore quando preme E guardando l'NPC.
func interact(_player: Node) -> void:
	# Frasario dell'NPC + frasario comune a tutti.
	var books: Array[PhraseBook] = [mind.phrase_book, BASE_PHRASES]
	# TODO(milestone 4): aprire il dialogo a scelta multipla (ui/dialogue.tscn).
	_say(PlayerTalk.respond(mind, WorldState.make_context(), books, WorldState.rng))
	RumorBus.report(RumorBus.make_fact(&"player", &"talked_to", mind.npc_id, WorldState.npc_places.get(mind.npc_id, &"")), [mind.npc_id])


func _say(text: String) -> void:
	label.text = "%s: %s" % [mind.display_name, text]
	_say_timer = 4.0


func _update_label(delta: float) -> void:
	if _say_timer > 0.0:
		_say_timer -= delta
		return
	var doing := mind.current.display_name if mind.current != null else "..."
	label.text = "%s\n%s" % [mind.display_name, doing]
