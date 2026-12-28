extends TestCase
## Ogni bestia ha lo scheletro con gli stessi nomi (così passo e fantoccio valgono per
## tutte) e, con AnimalGait, le animazioni che AnimalAnim si aspetta.

const BONES: Array[String] = ["Body", "Neck", "Head", "FrontUpLeg.L", "FrontUpLeg.R", "FrontLowLeg.L",
	"FrontLowLeg.R", "BackUpLeg.L", "BackUpLeg.R", "BackLowLeg.L", "BackLowLeg.R"]


func _animals() -> Array[AnimalDefinition]:
	var out: Array[AnimalDefinition] = []
	for file: String in ResourceLoader.list_directory("res://data/animali"):
		out.append(load("res://data/animali/" + file) as AnimalDefinition)
	return out


func test_every_animal_has_the_same_skeleton_and_walks() -> void:
	var animals := _animals()
	assert_true(animals.size() >= 10, "le bestie ci sono")
	for def in animals:
		var model := (load(def.model_path) as PackedScene).instantiate() as Node3D
		var skeletons := model.find_children("*", "Skeleton3D", true, false)
		assert_eq(skeletons.size(), 1, "%s: uno scheletro" % def.id)
		if skeletons.size() == 1:
			for bone: String in BONES:
				assert_true((skeletons[0] as Skeleton3D).find_bone(bone) >= 0, "%s: manca l'osso %s" % [def.id, bone])
		var anim := AnimalAnim.from_model(model, def.walk_speed)
		assert_not_null(anim, "%s: animazioni" % def.id)
		var player: AnimationPlayer = null
		var found := model.find_children("*", "AnimationPlayer", true, false)
		if not found.is_empty():
			player = found[0]
		for clip: String in ["Idle", "Walk", "Run"]:
			assert_true(player != null and player.has_animation(AnimalGait.PREFIX + clip), "%s: manca %s" % [def.id, clip])
		model.free()


func test_bones_without_their_own_piece_go_with_the_right_one() -> void:
	assert_eq(AnimalRagdoll.segment_of("FrontFoot.R"), &"FrontLowLeg.R", "lo zoccolo va con lo stinco")
	assert_eq(AnimalRagdoll.segment_of("BackLowLeg.L_end"), &"BackLowLeg.L")
	assert_eq(AnimalRagdoll.segment_of("Tail4_end"), &"Tail2")
	assert_eq(AnimalRagdoll.segment_of("Hips"), AnimalRagdoll.TORSO)
