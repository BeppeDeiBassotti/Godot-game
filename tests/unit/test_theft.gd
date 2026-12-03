extends TestCase
## Furto dalle tasche degli NPC e ostilità a gradi (sim/perception/).

const ERNESTO: NpcDefinition = preload("res://data/npcs/ernesto.tres")
const MELA: ItemDefinition = preload("res://data/items/mela.tres")
const P := AgentState.PLAYER_ID

var registry := ItemRegistry.new()


func _victim() -> NpcMind:
	return NpcMind.from_definition(ERNESTO)


func _give(mind: NpcMind, def: ItemDefinition) -> ItemInstance:
	var item := registry.create(def, mind.npc_id)
	assert_true(Inventory.transfer(item, null, mind.agent.inventory, mind.npc_id, 0.0))
	return item


func _personality(imp: float, mor: float, tru: float) -> Personality:
	var p := Personality.new()
	p.impulsivity = imp
	p.morality = mor
	p.trust = tru
	return p


func test_must_crouch_and_be_unseen() -> void:
	var m := _victim()
	assert_eq(TheftRules.can_attempt(m, P, false), TheftRules.Result.NOT_CROUCHING)
	assert_eq(TheftRules.can_attempt(m, P, true), TheftRules.Result.OK)
	m.awareness_of(P).alert(1.0)
	assert_eq(TheftRules.can_attempt(m, P, true), TheftRules.Result.SEEN)


func test_knocked_out_can_be_robbed_standing_up() -> void:
	var m := _victim()
	var item := _give(m, MELA)
	m.awareness_of(P).alert(1.0)
	Hostility.raise(m.relationship_with(P), Hostility.Level.ATTACKING)
	assert_eq(m.agent.condition.take_damage(500.0, 0.0, P, 1.0), CombatRules.Outcome.KNOCKED_OUT)
	assert_true(m.is_knocked_out())
	assert_eq(TheftRules.can_attempt(m, P, false), TheftRules.Result.OK, "a terra: niente accovacciarsi")
	var rng := seeded_rng()
	assert_eq(TheftRules.attempt(m, P, false, item, 0.0, rng), TheftRules.Result.OK, "a terra non si accorge")
	assert_eq(m.stolen_items[item.uid]["suspect"], P, "quando si riprende pensa a chi l'ha steso")


func test_cannot_surprise_who_knows_you_are_home() -> void:
	var m := _victim()
	var aw := m.awareness_of(P)
	aw.alert(1.0)
	aw.update(1.0, 0.0, 0.01, 5.0, m.npc_id, m.npc_id)
	# Anche quando non ti guarda più, sa che sei lì.
	for i in 200:
		aw.update(0.0, 0.0, 1.0 / 3600.0, 5.1, m.npc_id, m.npc_id)
	assert_false(aw.detected)
	assert_eq(TheftRules.can_attempt(m, P, true), TheftRules.Result.KNOWS_YOU_ARE_HERE)


func test_successful_theft_is_noticed_later() -> void:
	var m := _victim()
	var mela := _give(m, MELA)
	# NPC tranquillo: con questo seme va liscia.
	var rng := seeded_rng(7)
	var result := TheftRules.attempt(m, P, true, mela, 10.0, rng)
	assert_eq(result, TheftRules.Result.OK)
	assert_true(m.stolen_items.has(mela.uid), "il furto è da notare")
	assert_true(TheftRules.newly_noticed(m, 11.0).is_empty(), "subito non se ne accorge")
	var noticed := TheftRules.newly_noticed(m, 10.0 + TheftRules.NOTICE_AFTER_HOURS)
	assert_eq(noticed.size(), 1, "dopo qualche ora sì")
	assert_eq(noticed[0]["item"], &"mela")
	assert_eq(m.hostility_toward(P), Hostility.Level.NONE, "non sospettava di nessuno")


func test_suspicion_at_theft_time_points_to_you() -> void:
	var m := _victim()
	var mela := _give(m, MELA)
	m.awareness_of(P).level = 0.25
	var rng := seeded_rng(1)
	var result := TheftRules.attempt(m, P, true, mela, 0.0, rng)
	if result == TheftRules.Result.CAUGHT:
		return  # con poca fortuna ti scopre subito: va bene anche così
	TheftRules.newly_noticed(m, 10.0)
	assert_eq(m.hostility_toward(P), Hostility.Level.SUSPICIOUS, "pensa a te")


func test_items_in_hand_cannot_be_stolen() -> void:
	var m := _victim()
	var mela := _give(m, MELA)
	m.agent.equip(mela, AgentState.SLOT_MAIN)
	assert_eq(TheftRules.attempt(m, P, true, mela, 0.0, seeded_rng()), TheftRules.Result.IN_HAND)


func test_catch_chance_grows_with_suspicion_and_weight() -> void:
	assert_true(TheftRules.catch_chance(0.5, 0.2, false) > TheftRules.catch_chance(0.0, 0.2, false))
	assert_true(TheftRules.catch_chance(0.0, 5.0, false) > TheftRules.catch_chance(0.0, 0.2, false))
	assert_true(TheftRules.catch_chance(0.5, 1.0, true) < TheftRules.catch_chance(0.5, 1.0, false), "chi dorme si accorge meno")


func test_greedy_thief_gets_caught_eventually() -> void:
	var m := _victim()
	var rng := seeded_rng(3)
	var caught := false
	for i in 30:
		var mela := _give(m, MELA)
		if TheftRules.attempt(m, P, true, mela, 0.0, rng) == TheftRules.Result.CAUGHT:
			caught = true
			break
	assert_true(caught, "rubando di continuo prima o poi ti scopre")
	var rel: Relationship = m.relationships[P]
	assert_true(rel.affection < 0.0 and rel.trust < 0.0, "ti vuole meno bene")
	assert_true(rel.has_tag(&"thief"))
	assert_true(m.hostility_toward(P) != Hostility.Level.NONE, "reagisce")
	assert_eq(TheftRules.can_attempt(m, P, true) != TheftRules.Result.OK, true, "e ora non ci riprovi")


func test_reaction_depends_on_character() -> void:
	# Giulia: impulsiva e morale -> la prima volta avverte, alla seconda è ostile.
	assert_eq(Hostility.reaction_to_theft(_personality(70, 75, 40), 0.0, 0), Hostility.Level.WARNING)
	assert_eq(Hostility.reaction_to_theft(_personality(70, 75, 40), 0.0, 1), Hostility.Level.HOSTILE)
	# Ernesto: burbero ma non impulsivo -> avvertimento.
	assert_eq(Hostility.reaction_to_theft(_personality(35, 70, 30), 0.0, 0), Hostility.Level.WARNING)
	# Don Livio: mite e poco impulsivo -> scappa (e lo racconta).
	assert_eq(Hostility.reaction_to_theft(_personality(20, 60, 65), 0.0, 0), Hostility.Level.FLEEING)
	# Chi ti vuole bene perdona di più.
	assert_eq(Hostility.reaction_to_theft(_personality(50, 50, 50), 80.0, 0), Hostility.Level.SUSPICIOUS)
	# Chi ti ha già scoperto si arrabbia di più.
	assert_eq(Hostility.reaction_to_theft(_personality(35, 70, 30), 0.0, 1), Hostility.Level.HOSTILE)


func test_every_npc_has_a_reaction() -> void:
	for file in DirAccess.get_files_at("res://data/npcs/"):
		if file.trim_suffix(".remap").ends_with(".tres"):
			var def := load("res://data/npcs/" + file.trim_suffix(".remap")) as NpcDefinition
			var level := Hostility.reaction_to_theft(def.personality, 0.0, 0)
			assert_true(level != Hostility.Level.NONE, "%s non reagisce" % def.id)


func test_hostility_fades_step_by_step() -> void:
	var rel := Relationship.create(0.0, 0.0)
	Hostility.raise(rel, Hostility.Level.HOSTILE)
	assert_eq(rel.hostility, Hostility.Level.HOSTILE)
	Hostility.tick(rel, Hostility.DURATION_HOURS[Hostility.Level.HOSTILE] + 0.1)
	assert_eq(rel.hostility, Hostility.Level.WARNING, "dopo qualche ora si calma un po'")
	Hostility.raise(rel, Hostility.Level.SUSPICIOUS)
	assert_eq(rel.hostility, Hostility.Level.WARNING, "un grado più basso non abbassa")
	Hostility.tick(rel, 1000.0)
	assert_eq(rel.hostility, Hostility.Level.NONE, "col tempo passa")


func test_mind_tick_cools_hostility() -> void:
	var m := _victim()
	Hostility.raise(m.relationship_with(P), Hostility.Level.FLEEING)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	for i in 10:
		m.tick(0.5, ctx)
	assert_eq(m.hostility_toward(P), Hostility.Level.SUSPICIOUS, "smette di scappare")


func test_bystanders_are_who_saw_the_thief_awake() -> void:
	var victim := _victim()
	var seer := NpcMind.new()
	seer.npc_id = &"rosa"
	seer.awareness_of(P).detected = true
	var blind := NpcMind.new()
	blind.npc_id = &"giulia"
	var minds: Array = [victim, seer, blind]
	victim.awareness_of(P).detected = true
	assert_eq(TheftRules.bystanders(minds, victim, P), [&"rosa"] as Array[StringName], "la vittima e chi non ha visto non contano")
