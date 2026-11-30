extends TestCase
## Gli eventi tra persone (data/storylets/, scheda 9 R3): la lite in piazza, il giro
## offerto, la buona parola. Si prova che i ruoli vadano a chi ha un motivo vero e che
## gli effetti passino dalle leve di sempre (ricordi, stima, intenzioni).

const IDS: Array[StringName] = [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio"]

var ctx: WorldContext
var minds: Dictionary = {}


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 11.0
	ctx.places = TestPlaces.village()
	for id in IDS:
		var m := NpcMind.new()
		m.npc_id = id
		m.display_name = String(id).capitalize()
		m.personality = Personality.new()
		minds[id] = m
		ctx.npc_places[id] = StringName("casa_" + id)


func _story(id: String) -> Storylet:
	return load("res://data/storylets/%s.tres" % id)


func _put(place: StringName, who: Array[StringName]) -> void:
	for id in who:
		ctx.npc_places[id] = place


func _mind(id: StringName) -> NpcMind:
	return minds[id]


func _has(id: StringName, key: String) -> Memory:
	return _mind(id).memory.find_by_key(key)


func test_a_fight_needs_a_real_grudge_a_public_place_and_people() -> void:
	var fight := _story("lite_in_piazza")
	_put(&"piazzetta", [&"giulia", &"ernesto", &"rosa", &"ottavio"])
	assert_true(fight.try_cast(minds, ctx, DirectorLogic.State.LIVELY) == null, "nessuno ce l'ha con nessuno")
	_mind(&"giulia").relationship_with(&"ernesto").adjust_lasting(-50.0, 0.0)
	var cast: Variant = fight.try_cast(minds, ctx, DirectorLogic.State.LIVELY, ctx.rng)
	assert_eq(cast, {&"chi": &"giulia", &"con_chi": &"ernesto"})
	_put(&"casa_rosa", [&"ottavio"])
	assert_true(fight.try_cast(minds, ctx, DirectorLogic.State.LIVELY) == null, "con un solo testimone non è una scenata")
	_put(&"casa_giulia", [&"giulia", &"ernesto", &"rosa", &"ottavio"])
	assert_true(fight.try_cast(minds, ctx, DirectorLogic.State.LIVELY) == null, "non in casa di qualcuno")
	_put(&"piazzetta", [&"giulia", &"ernesto", &"rosa"])
	ctx.player_place = &"piazzetta"
	assert_not_null(fight.try_cast(minds, ctx, DirectorLogic.State.LIVELY), "il giocatore conta come testimone")
	assert_true(fight.blocked_by(minds, ctx, DirectorLogic.State.LIVELY) == "")
	ctx.hour = 23.0
	assert_eq(fight.blocked_by(minds, ctx, DirectorLogic.State.LIVELY), "tra le 7 e le 22")


func test_a_fight_is_a_real_outburst_and_witnesses_take_sides() -> void:
	var fight := _story("lite_in_piazza")
	_put(&"piazzetta", [&"giulia", &"ernesto", &"rosa", &"ottavio"])
	_mind(&"giulia").relationship_with(&"ernesto").adjust_lasting(-50.0, 0.0)
	_mind(&"ottavio").relationship_with(&"ernesto").adjust_lasting(-50.0, 0.0)  # anche lui ce l'ha con Ernesto
	var rosa_before := _mind(&"rosa").regard_for(&"giulia")
	var ottavio_before := _mind(&"ottavio").regard_for(&"giulia")
	var cast := {&"chi": &"giulia", &"con_chi": &"ernesto"}
	var world := fight.apply(minds, ctx, cast)
	assert_eq(String(world[0]["kind"]), "say")
	assert_eq(String(world[0]["npc"]), "giulia")
	assert_not_null(_has(&"ernesto", "giulia|told_off|ernesto"), "Ernesto se l'è sentita dire")
	assert_true(_mind(&"ernesto").regard_for(&"giulia") < -5.0)
	assert_true(_mind(&"giulia").intentions.is_resting(Intention.TELL_OFF, &"ernesto", ctx.day), "si è sfogata: per un po' basta")
	assert_true(_mind(&"rosa").regard_for(&"giulia") < rosa_before - 2.0, "a Rosa la scenata non è piaciuta")
	assert_true(_mind(&"ottavio").regard_for(&"giulia") > ottavio_before, "Ottavio, che ce l'ha con Ernesto, le dà ragione")
	assert_true(_has(&"don_livio", "giulia|made_a_scene|ernesto") == null, "chi non c'era non l'ha visto")
	var again: Variant = fight.try_cast(minds, ctx, DirectorLogic.State.LIVELY)
	assert_true(again == null or again[&"chi"] != &"giulia", "e Giulia non ricomincia subito")
	assert_true(MemoryText.describe(_has(&"rosa", "giulia|made_a_scene|ernesto"), {&"giulia": "Giulia", &"ernesto": "Ernesto"}).contains("Giulia ha fatto una scenata a Ernesto"))


func test_the_director_never_starts_a_fight_in_a_tense_village() -> void:
	var logic := DirectorLogic.new()
	var fight := _story("lite_in_piazza").duplicate() as Storylet
	fight.chance = 10.0
	logic.storylets = [fight]
	_put(&"piazzetta", [&"giulia", &"ernesto", &"rosa", &"ottavio"])
	for a in IDS:
		for b in IDS:
			if a != b:
				_mind(a).relationship_with(b).adjust_lasting(-60.0, 0.0)
	assert_true(logic.check(minds, ctx) == null)
	assert_eq(logic.state, DirectorLogic.State.TENSE)
	for a in IDS:
		for b in IDS:
			if a != b and not (a == &"giulia" and b == &"ernesto"):
				_mind(a).relationship_with(b).adjust_lasting(60.0, 0.0)
	ctx.hour += 1.0
	assert_not_null(logic.check(minds, ctx))
	assert_eq(String(logic.last_event()["name"]), "Lite in piazza (Giulia, Ernesto)")
	assert_eq(logic.take_world_events().size(), 1)


func test_a_round_of_drinks_makes_the_host_better_liked() -> void:
	var drinks := _story("giro_offerto")
	ctx.hour = 19.0
	_mind(&"rosa").personality.sociability = 80.0
	for id: StringName in [&"ernesto", &"ottavio"]:
		_mind(id).personality.sociability = 30.0
	_put(&"osteria", [&"rosa", &"ernesto", &"ottavio"])
	assert_true(drinks.try_cast(minds, ctx, DirectorLogic.State.FLAT) == null, "non serve in un paese piatto")
	var cast: Variant = drinks.try_cast(minds, ctx, DirectorLogic.State.TENSE, ctx.rng)
	assert_eq(cast, {&"chi": &"rosa"}, "offre chi è di compagnia")
	var before := _mind(&"ernesto").regard_for(&"rosa")
	drinks.apply(minds, ctx, cast)
	assert_true(_mind(&"ernesto").regard_for(&"rosa") > before + 3.0, "da %.1f a %.1f" % [before, _mind(&"ernesto").regard_for(&"rosa")])
	assert_true(_mind(&"ernesto").agent.mood_bonus > 0.0)
	assert_true(_has(&"giulia", "rosa|treated|") == null, "chi non c'era no")


func test_a_good_word_from_someone_upright_softens_a_grudge() -> void:
	var word := _story("buona_parola")
	_mind(&"don_livio").personality.morality = 85.0
	for id: StringName in [&"giulia", &"ernesto"]:
		_mind(id).personality.morality = 40.0
	var wrong := Memory.new()
	wrong.subject = &"ernesto"
	wrong.verb = &"insulted"
	wrong.object = &"giulia"
	wrong.emotional_weight = -70.0
	wrong.game_time = ctx.total_hours()
	_mind(&"giulia").memory.add(wrong)
	_put(&"chiesa", [&"don_livio", &"giulia"])
	var grudge := _mind(&"giulia").regard_for(&"ernesto")
	assert_true(grudge < MindMemory.GRUDGE, "Giulia ce l'ha con Ernesto: %.1f" % grudge)
	assert_true(word.try_cast(minds, ctx, DirectorLogic.State.LIVELY) == null, "solo quando il paese è teso")
	var cast: Variant = word.try_cast(minds, ctx, DirectorLogic.State.TENSE, ctx.rng)
	assert_eq(cast, {&"paciere": &"don_livio", &"chi": &"giulia", &"con_chi": &"ernesto"})
	var world := word.apply(minds, ctx, cast)
	assert_eq(String(world[0]["about"]), "ernesto")
	assert_true(_mind(&"giulia").regard_for(&"ernesto") > grudge + 5.0, "il rancore si sgonfia: da %.1f a %.1f" % [grudge, _mind(&"giulia").regard_for(&"ernesto")])
	assert_true(_mind(&"giulia").regard_for(&"don_livio") > 0.0, "e a don Livio ne è grata")
