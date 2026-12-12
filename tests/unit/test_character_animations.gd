extends TestCase
## Il corpo condiviso (actors/character/character_model.tscn) deve avere
## un'animazione per ogni movimento e per ogni azione prevista dagli NPC.

const MODEL_PATH := "res://actors/character/character_model.tscn"
const NPC_DIR := "res://data/npcs/"
## Animazioni che il corpo usa per muoversi (CharacterModel.update_locomotion).
const LOCOMOTION: Array[StringName] = [
	&"fermo", &"cammina", &"corsa", &"accovacciato", &"accovacciato_cammina",
	&"salto", &"caduta", &"raccogliere",
]


func _animation_names() -> Array[StringName]:
	var scene: PackedScene = load(MODEL_PATH)
	var model := scene.instantiate()
	var player: AnimationPlayer = model.get_node("AnimationPlayer")
	var names: Array[StringName] = []
	for n in player.get_animation_list():
		names.append(StringName(n))
	model.free()
	return names


func test_model_has_locomotion_animations() -> void:
	var names := _animation_names()
	for a in LOCOMOTION:
		assert_true(names.has(a), "manca l'animazione di movimento %s" % a)


func test_model_has_hand_socket() -> void:
	var scene: PackedScene = load(MODEL_PATH)
	var model := scene.instantiate()
	assert_not_null(model.get_node_or_null("Hips/Spine/ShoulderR/ElbowR/WristR/Presa"), "manca il punto d'aggancio dell'oggetto in mano")
	model.free()


## Ogni azione di ogni NPC in data/npcs/ deve avere un'animazione esistente.
func test_every_npc_action_has_an_animation() -> void:
	var names := _animation_names()
	var checked := 0
	for file in DirAccess.get_files_at(NPC_DIR):
		if not file.ends_with(".tres"):
			continue
		var def: NpcDefinition = load(NPC_DIR + file)
		for action in def.actions:
			checked += 1
			assert_true(action.animation != &"", "%s: l'azione %s non ha un'animazione" % [def.id, action.id])
			assert_true(action.animation == &"" or names.has(action.animation), "%s: l'azione %s usa l'animazione inesistente %s" % [def.id, action.id, action.animation])
	assert_true(checked > 0, "nessuna azione controllata")


func test_ernesto_goes_for_wood_in_the_woods() -> void:
	var def: NpcDefinition = load(NPC_DIR + "ernesto.tres")
	var found := false
	for action in def.actions:
		if action.id == &"bosco":
			found = true
			assert_eq(action.pick_up_item, &"legna")
		else:
			assert_eq(action.pick_up_item, &"", "solo il bosco raccoglie qualcosa")
	assert_true(found)
