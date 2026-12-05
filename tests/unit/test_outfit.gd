extends TestCase
## Aspetto: ognuno ha una pettinatura, un copricapo e dei capi tra quelli che CharacterOutfit sa fare,
## e i pezzi finiscono sul modello (agganciati alle articolazioni, così seguono le animazioni).

const MODEL := preload("res://actors/character/character_model.tscn")


func _defs() -> Array[NpcDefinition]:
	var out: Array[NpcDefinition] = []
	for f in DirAccess.get_files_at("res://data/npcs"):
		if f.ends_with(".tres"):
			out.append(load("res://data/npcs/" + f))
	return out


func test_every_villager_has_a_known_look() -> void:
	for d in _defs():
		assert_true(CharacterOutfit.HAIR_STYLES.has(d.hair_style), "%s: pettinatura sconosciuta %s" % [d.id, d.hair_style])
		assert_true(CharacterOutfit.HEADWEAR.has(d.headwear), "%s: copricapo sconosciuto %s" % [d.id, d.headwear])
		for g in d.outfit:
			assert_true(CharacterOutfit.GARMENTS.has(g), "%s: capo sconosciuto %s" % [d.id, g])


func test_villagers_are_not_all_alike() -> void:
	var seen := {}
	for d in _defs():
		seen[[d.hair_style, d.headwear, d.outfit]] = true
	assert_true(seen.size() >= 8, "gli abitanti hanno almeno 8 aspetti diversi (ne ho contati %d)" % seen.size())


func test_pieces_follow_the_body() -> void:
	var d: NpcDefinition = load("res://data/npcs/don_livio.tres")
	var m := MODEL.instantiate() as Node3D
	var before := m.find_children("*", "MeshInstance3D", true, false).size()
	CharacterOutfit.apply(m, d)
	assert_true(m.find_children("*", "MeshInstance3D", true, false).size() > before, "la tonaca si aggiunge al modello")
	assert_true(m.get_node("Hips").get_node_or_null("Tonaca") != null, "la tonaca segue il bacino")
	assert_false((m.get_node("Hips/Spine/Head/Capelli") as Node3D).visible, "chi è calvo non ha i capelli in cima")
	m.free()
