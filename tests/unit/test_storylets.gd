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


func test_the_chestnut_evening_is_on_an_autumn_saturday_and_the_most_sociable_hosts() -> void:
	var feast := _story("castagnata")
	_mind(&"rosa").personality.sociability = 90.0
	ctx.hour = 9.0
	ctx.day = 5
	assert_eq(feast.blocked_by(minds, ctx, DirectorLogic.State.LIVELY), "sab")
	ctx.day = 6
	assert_eq(feast.try_cast(minds, ctx, DirectorLogic.State.LIVELY, ctx.rng), {&"chi": &"rosa"})
	ctx.day = 6 + 7 * 30
	assert_true(feast.try_cast(minds, ctx, DirectorLogic.State.LIVELY) == null, "non fuori stagione")


func test_a_gathering_books_the_same_evening_for_whoever_is_willing_and_free() -> void:
	var feast := _story("castagnata")
	ctx.day = 6
	ctx.hour = 9.0
	_mind(&"ernesto").relationship_with(&"rosa").adjust_lasting(-60.0, 0.0)  # in rotta con chi invita
	var start := (ctx.day - 1) * 24.0 + 19.0
	_mind(&"ottavio").agenda.add(&"bestie", "Le bestie", [&"mungere"], start + 0.5, 1.0)  # ha già da fare
	var world := feast.apply(minds, ctx, {&"chi": &"rosa"})
	assert_eq(String(world[0]["kind"]), "say")
	for id: StringName in [&"rosa", &"don_livio", &"giulia"]:
		var e := _mind(id).agenda.entries.filter(func(x: Dictionary) -> bool: return x.get("event", "") == "castagnata")
		assert_eq(e.size(), 1, "%s ci va" % id)
		assert_almost(float(e[0]["start"]), start, 0.01)
		assert_eq((e[0]["group"] as Array).size(), 5)
	for id: StringName in [&"ernesto", &"ottavio"]:
		assert_true(_mind(id).agenda.entries.all(func(x: Dictionary) -> bool: return not x.has("event")), "%s no" % id)
	assert_not_null(_has(&"ottavio", "rosa|invites_all|castagnata"), "ma lo sanno tutti")


func test_who_was_at_the_gathering_remembers_the_others_fondly() -> void:
	ctx.day = 6
	var start := (ctx.day - 1) * 24.0 + 19.0
	SocialIntentions.gather(minds, &"rosa", &"castagnata", "Castagnata", start, 1.5)
	var giulia := _mind(&"giulia")
	var entry: Dictionary = giulia.agenda.entries[0]
	ctx.hour = 19.5
	_put(&"osteria", [&"giulia", &"rosa", &"don_livio"])
	ctx.player_place = &"osteria"
	SocialIntentions.note_company(giulia, ctx)
	assert_true((entry["met"] as Array).is_empty(), "finché non ha cominciato non conta")
	giulia.agenda.note_progress(SocialIntentions.DATE_ACTION, ctx.total_hours(), 0.5)
	SocialIntentions.note_company(giulia, ctx)
	assert_eq((entry["met"] as Array).size(), 3, "Rosa, don Livio e il forestiero: %s" % [entry["met"]])
	var before := giulia.regard_for(&"don_livio")
	entry["done"] = 1.4  # è rimasta fino alla fine
	SocialIntentions.after_gathering(giulia, entry, ctx.total_hours())
	assert_true(giulia.regard_for(&"don_livio") > before + 2.0)
	assert_true(giulia.regard_for(AgentState.PLAYER_ID) > 2.0, "anche di te, se c'eri")
	assert_true(giulia.agent.mood_bonus > 0.0)
	var ernesto := _mind(&"ernesto")
	var missed: Dictionary = ernesto.agenda.entries[0]
	SocialIntentions.after_gathering(ernesto, missed, ctx.total_hours())
	assert_true(ernesto.memory.memories.is_empty(), "chi non c'è andato non ricorda niente")
	assert_eq(JSON.parse_string(JSON.stringify(giulia.agenda.to_dict()))["entries"][0]["met"].size(), 3, "la voce resta salvabile")


func _ottavio_with_goat() -> NpcMind:
	var ottavio := NpcMind.from_definition(load("res://data/npcs/ottavio.tres"))
	minds[&"ottavio"] = ottavio
	ctx.animals = AnimalRegistry.new()
	ctx.animals.register(&"ginevra", &"ottavio", &"stalla")
	ctx.day = 4
	ctx.hour = 6.0
	return ottavio


func test_the_goat_goes_missing_and_its_owner_looks_for_it() -> void:
	var gone := _story("ginevra_sparisce")
	assert_true(gone.try_cast(minds, ctx, DirectorLogic.State.FLAT) == null, "senza capra non c'è evento")
	var ottavio := _ottavio_with_goat()
	var cast: Variant = gone.try_cast(minds, ctx, DirectorLogic.State.FLAT, ctx.rng)
	assert_eq(cast, {&"chi": &"ottavio"}, "tocca al padrone")
	var mood := ottavio.agent.mood_bonus
	gone.apply(minds, ctx, cast)
	assert_true(ctx.animals.is_missing(&"ginevra", ctx.total_hours()))
	assert_true(gone.try_cast(minds, ctx, DirectorLogic.State.FLAT) == null, "non sparisce due volte")
	assert_not_null(ottavio.goals.find(&"cercare_ginevra"), "si dà da fare per ritrovarla")
	assert_true(ottavio.agent.mood_bonus < mood - 5.0)
	assert_not_null(_has(&"rosa", "ottavio|goat_missing|ginevra"), "lo sa tutto il paese")
	assert_true(ottavio.memory.memories.all(func(m: Memory) -> bool: return m.verb != &"suspected"), "senza qualcuno che stima poco non sospetta di nessuno")
	ottavio.goals.plan(ottavio.agenda, ottavio.agent.inventory, ctx.total_hours() + 1.0)
	assert_true(ottavio.agenda.entries.any(func(e: Dictionary) -> bool: return e.get("goal", "") == "cercare_ginevra"), "la ricerca entra in agenda")


func test_suspicion_falls_on_whoever_the_owner_likes_least_even_you() -> void:
	var gone := _story("ginevra_sparisce")
	var ottavio := _ottavio_with_goat()
	ottavio.relationship_with(&"giulia").adjust_lasting(-20.0, 0.0)
	ottavio.relationship_with(AgentState.PLAYER_ID).adjust_lasting(-50.0, 0.0)
	var before := ottavio.regard_for(AgentState.PLAYER_ID)
	gone.apply(minds, ctx, {&"chi": &"ottavio"})
	var m := ottavio.memory.find_by_key("player|suspected|ginevra")
	assert_not_null(m, "sospetta del forestiero")
	assert_false(m.is_true)
	assert_true(ottavio.regard_for(AgentState.PLAYER_ID) < before - 3.0)
	assert_true(MemoryText.describe(m, {}).contains("il forestiero c'entri con la sparizione"), MemoryText.describe(m, {}))


func test_the_goat_comes_back_after_a_day_and_nothing_else_happens_meanwhile() -> void:
	var logic := DirectorLogic.new()
	var gone := _story("ginevra_sparisce").duplicate() as Storylet
	gone.chance = 10.0
	var other := Storylet.new()
	other.id = &"altro"
	other.display_name = "Altro"
	other.kind = Storylet.Kind.UNITES
	other.chance = 10.0
	other.rest_hours = 0.0
	var ottavio := _ottavio_with_goat()
	logic.storylets = [gone]
	assert_eq(logic.check(minds, ctx), gone)
	assert_eq(String(logic.ongoing["id"]), "ginevra_sparisce")
	logic.storylets = [gone, other]
	var copy := DirectorLogic.new()
	copy.storylets = logic.storylets
	copy.load_dict(JSON.parse_string(JSON.stringify(logic.to_dict())))
	logic = copy  # salvato e ricaricato a metà evento
	for i in 29:
		ctx.hour += 1.0
		if ctx.hour >= 24.0:
			ctx.hour -= 24.0
			ctx.day += 1
		assert_true(logic.check(minds, ctx) == null, "finché è in corso non scatta altro")
	assert_true(ctx.animals.is_missing(&"ginevra", ctx.total_hours()))
	assert_true(logic.candidates(minds, ctx)[0].ends_with("in corso"), logic.candidates(minds, ctx)[0])
	var mood := ottavio.agent.mood_bonus
	ctx.hour += 1.0
	logic.check(minds, ctx)
	assert_true(logic.ongoing.is_empty())
	assert_false(ctx.animals.is_missing(&"ginevra", ctx.total_hours()), "è tornata")
	assert_true(ottavio.goals.find(&"cercare_ginevra") == null, "non serve più cercarla")
	assert_true(ottavio.agent.mood_bonus > mood + 5.0)
	assert_not_null(_has(&"rosa", "ottavio|goat_back|ginevra"))
	assert_true(logic.take_world_events().any(func(e: Dictionary) -> bool: return String(e.get("situation", "")) == "evento_ginevra_torna"))


func test_the_animal_registry_can_be_saved() -> void:
	var reg := AnimalRegistry.new()
	reg.register(&"ginevra", &"ottavio", &"stalla")
	reg.go_missing(&"ginevra", 100.0, 30.0)
	var copy := AnimalRegistry.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(reg.to_dict())))
	assert_eq(copy.owner_of(&"ginevra"), &"ottavio")
	assert_true(copy.is_missing(&"ginevra", 120.0))
	assert_false(copy.is_missing(&"ginevra", 131.0))
	copy.come_back(&"ginevra")
	assert_false(copy.is_missing(&"ginevra", 120.0))


func test_the_host_is_always_there_and_you_are_told_about_the_gathering() -> void:
	ctx.day = 6
	ctx.hour = 10.0
	var start := (ctx.day - 1) * 24.0 + 19.0
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	minds[&"rosa"] = rosa
	rosa.agenda.add(&"cena", "La cena del sabato", [&"cucinare"], start, 1.5)
	var coming := SocialIntentions.gather(minds, &"rosa", &"castagnata", "castagnata all'osteria", start, 1.5)
	assert_true(coming.has(&"rosa"), "chi organizza c'è anche se aveva altro")
	var books: Array[PhraseBook] = [load("res://data/dialogue/base_phrases.tres")]
	var s := DialogueSession.start(rosa, ctx, books, load("res://data/dialogue/scelte_base.tres"), ctx.rng, {})
	assert_true(s.npc_line.contains("castagnata") and s.npc_line.contains("19:00"), s.npc_line)
	var again := DialogueSession.start(rosa, ctx, books, load("res://data/dialogue/scelte_base.tres"), ctx.rng, {})
	assert_false(again.npc_line.contains("castagnata"), "una volta sola")


## Il sospetto è una voce falsa: se arriva al sospettato se la prende con chi l'ha messa
## in giro, ma poco e per poco; e quando la capra torna il sospetto pesa un quarto.
func test_the_suspected_takes_it_badly_for_a_while_and_the_return_clears_most_of_it() -> void:
	var gone := _story("ginevra_sparisce")
	var ottavio := _ottavio_with_goat()
	ottavio.relationship_with(&"giulia").adjust_lasting(-60.0, 0.0)
	gone.apply(minds, ctx, {&"chi": &"ottavio"})
	var m := ottavio.memory.find_by_key("giulia|suspected|ginevra")
	assert_not_null(m, "sospetta di Giulia")
	var giulia := _mind(&"giulia")
	var before := giulia.regard_for(&"ottavio")
	assert_true(RumorExchange.react_to_rumor_about_self(giulia, m), "sa che è falso")
	var hurt := giulia.regard_for(&"ottavio")
	assert_true(hurt < before - 5.0 and hurt > before - 25.0, "se la prende, ma non è una rottura: da %.1f a %.1f" % [before, hurt])
	giulia.relationship_with(&"ottavio").drift_to_baseline(48.0)
	assert_true(giulia.regard_for(&"ottavio") > before - 5.0, "in due giorni rientra: %.1f" % giulia.regard_for(&"ottavio"))
	var low := ottavio.regard_for(&"giulia")
	gone.finish(minds, ctx, {&"chi": &"ottavio"})
	assert_almost(m.emotional_weight, -22.0 * StoryEffect.CLEARED, 0.01, "tornata la capra, il sospetto pesa poco")
	assert_true(ottavio.regard_for(&"giulia") > low + 3.0, "e la stima risale")


## Revisione 0.7: i ruoli degli eventi non vanno ai bambini (Nino ha la socievolezza
## per organizzare la castagnata), e un ritrovo all'osteria non li mette in agenda.
func test_children_get_no_roles_and_no_evening_at_the_osteria() -> void:
	var nino := NpcMind.new()
	nino.npc_id = &"nino"
	nino.age = 9
	nino.personality = Personality.new()
	nino.personality.sociability = 95.0
	minds[&"nino"] = nino
	var feast := _story("castagnata")
	ctx.hour = 9.0
	ctx.day = 6
	assert_true(feast.try_cast(minds, ctx, DirectorLogic.State.LIVELY, ctx.rng) == null, "un bambino non organizza la castagnata")
	_mind(&"rosa").personality.sociability = 90.0
	for i in 10:
		assert_eq(feast.try_cast(minds, ctx, DirectorLogic.State.LIVELY, ctx.rng), {&"chi": &"rosa"})
	var treat := _story("giro_offerto")
	ctx.hour = 19.0
	_put(&"osteria", [&"nino", &"giulia", &"ernesto"])
	assert_true(treat.try_cast(minds, ctx, DirectorLogic.State.TENSE, ctx.rng) == null, "né offre un giro")
	var start := (ctx.day - 1) * 24.0 + 19.0
	var coming := SocialIntentions.gather(minds, &"rosa", &"castagnata", "Castagnata", start, 1.5)
	assert_false(coming.has(&"nino"), "non è tra gli invitati")
	assert_true(nino.agenda.entries.is_empty(), "e non ha l'impegno in agenda")
	var entry: Dictionary = _mind(&"rosa").agenda.entries.filter(func(x: Dictionary) -> bool: return x.get("event", "") == "castagnata")[0]
	assert_false((entry["group"] as Array).has("nino"))


func test_bianchina_goes_missing_and_toni_looks_for_her() -> void:
	var gone := _story("bianchina_sparisce")
	var toni := NpcMind.from_definition(load("res://data/npcs/toni.tres"))
	minds[&"toni"] = toni
	ctx.animals = AnimalRegistry.new()
	ctx.animals.register(&"ginevra", &"ottavio", &"stalla")
	ctx.day = 4
	ctx.hour = 14.0
	assert_true(gone.try_cast(minds, ctx, DirectorLogic.State.FLAT, ctx.rng) == null, "la capra di un altro non conta")
	ctx.animals.register(&"bianchina", &"toni", &"baita_margaro")
	var cast: Variant = gone.try_cast(minds, ctx, DirectorLogic.State.FLAT, ctx.rng)
	assert_eq(cast, {&"chi": &"toni"}, "tocca al margaro")
	gone.apply(minds, ctx, cast)
	assert_true(ctx.animals.is_missing(&"bianchina", ctx.total_hours()))
	assert_false(ctx.animals.is_missing(&"ginevra", ctx.total_hours()), "Ginevra resta dov'è")
	assert_not_null(toni.goals.find(&"cercare_bianchina"), "si mette a cercarla")
	assert_not_null(_has(&"rosa", "toni|goat_missing|bianchina"), "lo sa tutto il paese")
