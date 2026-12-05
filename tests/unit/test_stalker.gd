extends TestCase
## Il Lungo (sim/horror/): esce solo di notte nel bosco vero, lontano dal paese;
## l'inquietudine sale e scende, lo avvicina e lo fa restare; ricompare alle spalle;
## si salva; in paese te lo leggono in faccia o ti avvertono la sera (WorldTalk).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")


func test_haunts_only_at_night_in_real_woods_far_from_the_village() -> void:
	assert_true(StalkerRules.haunts(23.0, &"media", 8, 150.0))
	assert_true(StalkerRules.haunts(3.0, &"alta", 5, 300.0), "anche dopo mezzanotte")
	assert_false(StalkerRules.haunts(12.0, &"media", 8, 150.0), "di giorno no")
	assert_false(StalkerRules.haunts(6.0, &"media", 8, 150.0), "all'alba se ne va")
	assert_false(StalkerRules.haunts(23.0, &"pascolo", 8, 150.0), "nei prati no")
	assert_false(StalkerRules.haunts(23.0, &"alpeggio", 8, 400.0), "sopra il bosco no")
	assert_false(StalkerRules.haunts(23.0, &"media", 1, 150.0), "con due alberi in croce no")
	assert_false(StalkerRules.haunts(23.0, &"bassa", 9, 40.0), "vicino alle luci del paese no")


func test_dread_rises_in_the_woods_and_falls_outside() -> void:
	var s := StalkerState.new()
	assert_false(StalkerRules.may_appear(s), "appena entrato non si vede")
	StalkerRules.tick(s, 0.5, true, 22.0)
	assert_true(StalkerRules.may_appear(s), "dopo mezz'ora di bosco al buio sì")
	assert_eq(s.nights, 1)
	StalkerRules.tick(s, 0.5, true, 22.5)
	assert_eq(s.nights, 1, "stessa notte")
	StalkerRules.tick(s, 0.2, true, 24.0 + 2.0)
	assert_eq(s.nights, 1, "le due di notte sono ancora la notte di ieri")
	StalkerRules.tick(s, 10.0, true, 48.0 + 22.0)
	assert_almost(s.dread, 1.0, 0.0001, "non va oltre 1")
	assert_eq(s.nights, 2)
	StalkerRules.tick(s, 2.0, false, 48.0 + 23.0)
	assert_almost(s.dread, 0.0, 0.0001, "fuori dal bosco passa")


func test_more_dread_brings_it_closer_and_it_lets_itself_be_seen_longer() -> void:
	assert_true(StalkerRules.watch_distance(0.9) < StalkerRules.watch_distance(0.2))
	assert_true(StalkerRules.look_limit(0.9) > StalkerRules.look_limit(0.2))
	assert_true(StalkerRules.vanish_distance(StalkerRules.WATCH_FAR) < StalkerRules.WATCH_FAR, "non ti lascia arrivare")
	assert_true(StalkerRules.vanish_distance(5.0) >= StalkerRules.VANISH_MIN)
	var rng := seeded_rng()
	assert_true(StalkerRules.rest_seconds(1.0, rng) < StalkerRules.rest_seconds(0.0, rng), "con la paura torna prima")


func test_reappears_behind_your_back_not_in_view() -> void:
	var rng := seeded_rng()
	var from := Vector3(10.0, 5.0, -40.0)
	var forward := Vector3(0.0, 0.0, -1.0)
	for i in 30:
		var p := StalkerRules.spot_behind(from, forward, 30.0, rng)
		assert_almost(Vector2(p.x - from.x, p.z - from.z).length(), 30.0, 0.01)
		assert_false(StalkerRules.in_view(from, forward, p, 35.0), "fuori dallo schermo")
	var ahead := StalkerRules.spot_ahead(from, forward, StalkerRules.FRONT_DISTANCE, rng)
	assert_true(StalkerRules.in_view(from, forward, ahead, 35.0), "quando si fa trovare davanti, è davanti")


func test_seen_front_and_mimic() -> void:
	var s := StalkerState.new()
	var rng := seeded_rng()
	assert_false(StalkerRules.counts_as_seen(0.05), "un'occhiata di sfuggita non conta")
	StalkerRules.on_seen(s, 30.0)
	assert_eq(s.sightings, 1)
	assert_almost(StalkerRules.hours_since_seen(s, 32.0), 2.0)
	assert_eq(StalkerRules.hours_since_seen(StalkerState.new(), 32.0), INF, "mai visto")
	assert_false(StalkerRules.wants_mimic(s, rng), "con poca paura non imita")
	s.dread = 1.0
	var fronts := 0
	for i in 40:
		if StalkerRules.wants_front(s, 22.0, rng):
			fronts += 1
	assert_true(fronts > 0)
	StalkerRules.note_front(s, 22.0)
	for i in 40:
		assert_false(StalkerRules.wants_front(s, 23.5, rng), "una volta per notte")
	var names: Array[String] = ["Rosa", "Ottavio"]
	var line := StalkerRules.mimic_line(names, rng)
	assert_true(line.contains("Rosa") or line.contains("Ottavio"), line)
	var nobody: Array[String] = []
	assert_eq(StalkerRules.mimic_line(nobody, rng), StalkerRules.MIMIC_SELF)


func test_state_survives_json() -> void:
	var s := StalkerState.new()
	s.dread = 0.4
	StalkerRules.on_seen(s, 77.5)
	s.nights = 3
	s.front_night = 2
	var back := StalkerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_almost(back.dread, s.dread)
	assert_eq(back.sightings, 1)
	assert_almost(back.last_seen_hour, 77.5)
	assert_eq(back.nights, 3)
	assert_eq(back.front_night, 2)
	assert_eq(StalkerRules.hours_since_seen(StalkerState.from_dict({}), 10.0), INF, "salvataggio vecchio: mai visto")


# --- In paese ------------------------------------------------------------------

func _setup(hour: float, who: String = "ottavio") -> Array:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % who))
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 4
	ctx.hour = hour
	ctx.player = AgentState.create(AgentState.PLAYER_ID)
	ctx.stalker = StalkerState.new()
	return [m, ctx]


func _situations(m: NpcMind, ctx: WorldContext) -> Array[StringName]:
	var out: Array[StringName] = []
	for f in WorldTalk.collect(m, ctx):
		out.append(f.situation)
	return out


func test_the_village_reads_it_on_your_face() -> void:
	var setup := _setup(9.0)
	var m: NpcMind = setup[0]
	var ctx: WorldContext = setup[1]
	assert_false(_situations(m, ctx).has(&"mondo_lungo_visto"))
	StalkerRules.on_seen(ctx.stalker, ctx.total_hours() - 6.0)
	assert_true(_situations(m, ctx).has(&"mondo_lungo_visto"), "stanotte l'hai visto")
	ctx.day += 1
	assert_false(_situations(m, ctx).has(&"mondo_lungo_visto"), "il giorno dopo ancora no")


func test_the_reserved_warn_only_who_was_already_followed() -> void:
	var setup := _setup(19.0)
	var m: NpcMind = setup[0]
	var ctx: WorldContext = setup[1]
	assert_true(CharacterTraits.is_reserved(m.personality), "Ottavio parla poco")
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, ctx.rng, {})
	assert_false(m.told_player.has(WorldTalk.LUNGO_WARN_KEY), s.npc_line)
	ctx.stalker.nights = 1
	m.last_player_talk = -1.0
	s = DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, ctx.rng, {})
	assert_true(m.told_player.has(WorldTalk.LUNGO_WARN_KEY), "ti ha già seguito: allora parla. " + s.npc_line)


func test_evening_warning_once() -> void:
	var setup := _setup(19.0, "rosa")
	var m: NpcMind = setup[0]
	var ctx: WorldContext = setup[1]
	assert_true(_situations(m, ctx).has(&"mondo_lungo_avviso"), "la sera ti avverte")
	ctx.hour = 11.0
	assert_false(_situations(m, ctx).has(&"mondo_lungo_avviso"), "di mattina no")
	ctx.hour = 19.0
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, ctx.rng, {})
	assert_true(m.told_player.has(WorldTalk.LUNGO_WARN_KEY), s.npc_line)
	ctx.day += 3
	assert_false(_situations(m, ctx).has(&"mondo_lungo_avviso"), "una volta sola")


func test_switched_off_nobody_talks_about_it() -> void:
	# spento dal menu di pausa: WorldState passa al contesto stalker = null
	var setup := _setup(19.0, "rosa")
	var m: NpcMind = setup[0]
	var ctx: WorldContext = setup[1]
	StalkerRules.on_seen(ctx.stalker, ctx.total_hours() - 2.0)
	ctx.stalker = null
	var said := _situations(m, ctx)
	assert_false(said.has(&"mondo_lungo_visto"))
	assert_false(said.has(&"mondo_lungo_avviso"))
