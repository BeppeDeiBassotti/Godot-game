extends TestCase
## Il buon senso di tutti i giorni (controllo del 28/12/2026): porte incontrate per strada,
## sonno secondo l'età, niente azione rifatta subito, pasti secondo la fame, dispensa di
## famiglia, messa insieme, voci che non tornano a chi le ha fatte nascere.


func _need(id: StringName, value: float) -> Need:
	var n := Need.new()
	n.id = id
	n.value = value
	return n


func _action(id: StringName, need_id: StringName, relief := 50.0) -> NpcAction:
	var a := NpcAction.new()
	a.id = id
	a.satisfies = {need_id: relief}
	a.duration_hours = 1.0
	return a


func _mind(needs: Array[Need], actions: Array[NpcAction], age := 40) -> NpcMind:
	var def := NpcDefinition.new()
	def.id = &"test"
	def.age = age
	def.personality = Personality.new()
	def.needs = needs
	def.actions = actions
	return NpcMind.from_definition(def)


func _advance(ctx: WorldContext, hours: float) -> void:
	ctx.hour += hours
	while ctx.hour >= 24.0:
		ctx.hour -= 24.0
		ctx.day += 1


func _ctx(hour := 10.0) -> WorldContext:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = hour
	return ctx


# --- porte ---------------------------------------------------------------------------

func test_a_locked_door_on_the_way_does_not_stop_the_trip() -> void:
	assert_false(LockRules.door_stops_trip(&"casa_maestra", &"", &""), "la porta della maestra, andando alla miniera")
	assert_false(LockRules.door_stops_trip(&"negozio", &"casa_ernesto", &""), "la porta del negozio, andando a letto")
	assert_true(LockRules.door_stops_trip(&"osteria", &"osteria", &""), "la porta della meta ferma")
	assert_true(LockRules.door_stops_trip(&"casa_rosa", &"", &"casa_rosa"), "chiuso dentro: ferma")
	assert_true(LockRules.door_stops_trip(&"", &"osteria", &""), "un cancello di nessuno vale come prima")


# --- sonno ---------------------------------------------------------------------------

func test_sleep_hours_follow_age() -> void:
	assert_true(SleepRules.need_hours(9) > SleepRules.need_hours(40), "un bambino dorme più di un adulto")
	assert_true(SleepRules.need_hours(40) >= SleepRules.need_hours(74))
	assert_eq(SleepRules.need_hours(0), SleepRules.ADULT_HOURS, "età non detta: adulto")


func test_stays_in_bed_until_the_usual_hour() -> void:
	assert_false(SleepRules.done(9, 7.0, true), "un bambino dopo sette ore dorme ancora")
	assert_false(SleepRules.done(40, 7.6, true), "ore finite, ma è ancora notte: resta a letto")
	assert_true(SleepRules.done(40, 7.6, false), "ore finite ed è mattina: in piedi")
	assert_true(SleepRules.done(40, SleepRules.ADULT_HOURS + SleepRules.LIE_IN_HOURS, true), "ma non a letto all'infinito")


func test_a_child_in_bed_at_nine_is_not_up_at_four() -> void:
	var sleep := _action(&"dormire", &"energia", 14.0)
	sleep.animation = &"dormire"
	sleep.duration_hours = 7.0
	sleep.interruptible = false
	var c := Curve.new()  # la fascia del sonno: dalle 21 alle 7
	for pt: Array in [[0.0, 1.0], [7.0, 1.0], [8.0, 0.0], [20.0, 0.0], [21.0, 1.0], [24.0, 1.0]]:
		c.add_point(Vector2(pt[0] / 24.0, pt[1]), 0, 0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
	sleep.routine_bonus = c
	var tired := NeedConsideration.new()
	tired.need_id = &"energia"
	sleep.considerations.append(tired)
	var mind := _mind([_need(&"energia", 20.0), _need(&"divertimento", 60.0)], [sleep, _action(&"giocare", &"divertimento", 20.0)], 9)
	var ctx := _ctx(21.0)
	mind.tick(0.05, ctx)
	mind.tick(0.05, ctx)
	assert_true(mind.is_asleep(), "alle 21 va a letto")
	for i in 30:  # sette ore e mezza dopo: le 4:30
		_advance(ctx, 0.25)
		mind.tick(0.25, ctx)
	assert_true(mind.is_asleep(), "alle 4:30 dorme ancora")
	for i in 16:  # altre quattro ore: le 8:30
		_advance(ctx, 0.25)
		mind.tick(0.25, ctx)
	assert_true(mind.current_elapsed < 2.0, "dopo le 7 si è alzato (e in questa prova, non avendo altro, si è rimesso giù)")


# --- ripetizioni -----------------------------------------------------------------------

func test_a_finished_action_is_not_redone_at_once() -> void:
	assert_eq(RepeatRules.factor(0.2), 0.0)
	assert_eq(RepeatRules.factor(RepeatRules.FULL_AGAIN_HOURS), 1.0)
	var bell := _action(&"campana", &"scopo", 10.0)
	var sit := _action(&"riposare", &"energia", 2.0)
	sit.base_weight = 0.1
	var mind := _mind([_need(&"scopo", 70.0), _need(&"energia", 90.0)], [bell, sit])
	var ctx := _ctx(18.5)
	assert_eq(mind.choose_action(ctx).id, &"campana")
	RepeatRules.note_done(mind, bell, ctx.total_hours())
	assert_eq(mind.choose_action(ctx).id, &"riposare", "appena suonata: non la risuona")
	_advance(ctx, RepeatRules.FULL_AGAIN_HOURS)
	assert_eq(mind.choose_action(ctx).id, &"campana", "ore dopo sì")


func test_shifts_and_pressing_needs_can_repeat() -> void:
	var serve := _action(&"servire", &"scopo", 10.0)
	serve.shift = true
	var drink := _action(&"bere", &"sete", 300.0)
	var mind := _mind([_need(&"scopo", 70.0), _need(&"sete", 20.0)], [serve, drink])
	RepeatRules.note_done(mind, serve, 10.0)
	RepeatRules.note_done(mind, drink, 10.0)
	assert_eq(RepeatRules.willingness(mind, serve, 10.1), 1.0, "un turno continua")
	assert_eq(RepeatRules.willingness(mind, drink, 10.1), 1.0, "ha ancora sete: beve ancora")
	mind.needs[&"sete"].value = 90.0
	assert_eq(RepeatRules.willingness(mind, drink, 10.1), 0.0, "dissetato: non ribeve subito")


func test_done_actions_are_saved() -> void:
	var mind := _mind([_need(&"scopo", 70.0)], [_action(&"campana", &"scopo", 10.0)])
	mind.done_at[&"campana"] = 12.5
	var d: Dictionary = JSON.parse_string(JSON.stringify(MindSave.to_dict(mind)))
	var other := _mind([_need(&"scopo", 70.0)], [_action(&"campana", &"scopo", 10.0)])
	MindSave.load_dict(other, d)
	assert_almost(float(other.done_at[&"campana"]), 12.5)


# --- pasti -----------------------------------------------------------------------------

func test_nobody_eats_when_full_even_at_lunch_time() -> void:
	var eat := _action(&"mangiare", &"fame", 60.0)
	var sit := _action(&"riposare", &"energia", 2.0)
	sit.base_weight = 0.1
	var mind := _mind([_need(&"fame", 90.0), _need(&"energia", 90.0)], [eat, sit])
	var ctx := _ctx(12.5)
	var lunch := mind.agenda.add(&"pranzo", "Pranzo", [&"mangiare"] as Array[StringName], ctx.total_hours(), 0.6, 0.5, 1.0)
	assert_eq(mind.choose_action(ctx).id, &"riposare", "sazio: il pranzo non lo chiama")
	mind.needs[&"fame"].value = 40.0
	assert_eq(mind.choose_action(ctx).id, &"mangiare", "con la fame sì")
	lunch["outcome"] = "MISSED"
	mind.needs[&"fame"].value = 85.0
	assert_true(MealRules.skipped_gladly(mind, lunch), "saltato da sazio: non pesa")
	mind.needs[&"fame"].value = 30.0
	assert_false(MealRules.skipped_gladly(mind, lunch), "saltato con la fame: pesa")


func test_two_meals_count_as_the_same_thing() -> void:
	var home := _action(&"mangiare", &"fame", 60.0)
	var out := _action(&"pranzo_osteria", &"fame", 60.0)
	var mind := _mind([_need(&"fame", 70.0)], [home, out])
	RepeatRules.note_done(mind, home, 12.0)
	assert_eq(RepeatRules.willingness(mind, out, 12.5), 0.0, "ha appena mangiato a casa: niente osteria")


func test_family_pantry_scales_with_the_people() -> void:
	var h := Household.create(&"casa_ernesto", &"ernesto", Household.KeyHabit.ALWAYS_LOCKED, &"cassapanca", 3)
	h.add_member(&"ines")
	h.add_member(&"michele")
	assert_eq(h.pantry, 3 + 2 * Household.PORTIONS_PER_MEMBER)
	assert_eq(h.capacity(), 18)
	h.pantry = 0
	h.restock(4)
	assert_eq(h.pantry, 12, "la spesa è per tre")


func test_cooking_needs_something_in_the_pantry() -> void:
	var mind := _mind([_need(&"scopo", 40.0)], [])
	mind.household = Household.create(&"casa", &"test", Household.KeyHabit.OPEN_BY_DAY, &"cassetto", 0)
	var ctx := _ctx()
	ctx.households[&"casa"] = mind.household
	var cook := _action(&"cucinare", &"scopo", 18.0)
	cook.needs_pantry = true
	assert_false(cook.is_available(mind, ctx), "dispensa vuota: non si cucina")
	mind.household.restock(4)
	assert_true(cook.is_available(mind, ctx))
	cook.start(mind, ctx)
	assert_eq(mind.household.pantry, 4, "cucinare non consuma porzioni")


# --- messa insieme ---------------------------------------------------------------------

func test_waiting_before_a_shared_start_does_not_count() -> void:
	var agenda := Agenda.new()
	var mass := agenda.add(&"messa", "Messa", [&"messa"] as Array[StringName], 10.0, 1.0, 0.8, 0.5)
	mass["together"] = true
	agenda.note_progress(&"messa", 9.5, 0.25)
	assert_eq(float(mass["done"]), 0.0, "arrivato prima: aspetta")
	agenda.note_progress(&"messa", 10.0, 0.25)
	assert_almost(float(mass["done"]), 0.25)
	assert_almost(float(mass["started_at"]), 10.0)


func test_when_the_mass_is_over_everybody_gets_up() -> void:
	var mass := _action(&"messa", &"scopo", 8.0)
	mass.duration_hours = 1.5
	var sit := _action(&"riposare", &"energia", 2.0)
	sit.base_weight = 0.1
	var mind := _mind([_need(&"scopo", 70.0), _need(&"energia", 90.0)], [mass, sit])
	var ctx := _ctx(9.4)
	var entry := mind.agenda.add(&"messa", "Messa", [&"messa"] as Array[StringName], 10.0, 1.0, 0.8, 0.5)
	entry["together"] = true
	for i in 18:  # dalle 9:24 alle 11:12, arrivato in anticipo
		mind.tick(0.1, ctx)
		_advance(ctx, 0.1)
	assert_eq(entry["outcome"], "RESPECTED")
	assert_eq(mind.current.id, &"riposare", "finita la messa non ne comincia un'altra da solo")


func test_nobody_goes_to_bed_before_time_unless_exhausted() -> void:
	var sleep := _action(&"dormire", &"energia", 14.0)
	sleep.animation = &"dormire"
	var c := Curve.new()
	for pt: Array in [[0.0, 1.0], [7.0, 1.0], [8.0, 0.0], [21.0, 0.0], [22.0, 1.0], [24.0, 1.0]]:
		c.add_point(Vector2(pt[0] / 24.0, pt[1]), 0, 0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
	sleep.routine_bonus = c
	var mind := _mind([_need(&"energia", 60.0)], [sleep])
	assert_true(SleepRules.too_early(mind, sleep, 18.75), "alle 18:45, non stanco: niente letto")
	assert_false(SleepRules.too_early(mind, sleep, 23.0), "alle 23 sì")
	mind.needs[&"energia"].value = 20.0
	assert_false(SleepRules.too_early(mind, sleep, 18.75), "chi crolla va a letto anche presto")


func test_the_villagers_cards_say_it() -> void:
	var livio: NpcDefinition = load("res://data/npcs/don_livio.tres")
	assert_eq(livio.short_name, "Don Livio")
	for c in livio.schedule:
		if c.action_id == &"messa":
			assert_true(c.together, "la messa della domenica si fa insieme")
	var nino: NpcDefinition = load("res://data/npcs/nino.tres")
	for c in nino.schedule:
		assert_false(c.alternatives.has(&"pranzo_osteria"), "un bambino non pranza da solo all'osteria")
	var rosa: NpcDefinition = load("res://data/npcs/rosa.tres")
	for a in rosa.actions:
		if a.id == &"servire":
			assert_true(a.shift, "servire è un turno")
	var ines: NpcDefinition = load("res://data/npcs/ines.tres")
	for a in ines.actions:
		if a.id == &"osteria":
			assert_true(a.quenches > 0.0, "il bicchiere all'osteria toglie la sete")
			assert_false(Livelihood.is_essential(a), "ma non è una cosa per vivere")
		if a.id == &"mangiare":
			assert_true(a.quenches > 0.0, "a tavola si beve: il pasto toglie un po' di sete")
		if a.id == &"cucinare":
			assert_eq(a.quenches, 0.0, "cucinare no")


# --- voci ------------------------------------------------------------------------------

func _fact(subject: StringName, verb: StringName, object: StringName, weight := -40.0) -> Memory:
	var m := Memory.new()
	m.id = StringName("%s_%s_%s" % [subject, verb, object])
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.is_true = true
	return m


func _villager(id: StringName) -> NpcMind:
	var mind := _mind([_need(&"scopo", 70.0)], [])
	mind.npc_id = id
	mind.personality.sociability = 100.0
	return mind


func test_nobody_tells_you_what_you_did_yourself() -> void:
	var rosa := _villager(&"rosa")
	var ernesto := _villager(&"ernesto")
	rosa.memory.add(_fact(&"ernesto", &"missed", &"messa"))
	assert_eq(RumorExchange.tell(rosa, ernesto, seeded_rng(), 10.0), null, "a Ernesto non si racconta che Ernesto ha saltato la messa")
	var pina := _villager(&"pina")
	assert_not_null(RumorExchange.tell(rosa, pina, seeded_rng(), 10.0), "alla Pina sì")


func test_slander_only_travels_to_those_who_care() -> void:
	var m := _fact(&"rosa", &"badmouthed", &"chiara")
	var pina := _villager(&"pina")
	assert_true(SocialTalk.idle_slander(m, pina), "alla Pina di Chiara non importa")
	assert_false(SocialTalk.idle_slander(m, _villager(&"chiara")), "all'interessata arriva")
	pina.relationship_with(&"chiara").adjust(60.0, 60.0)
	assert_false(SocialTalk.idle_slander(m, pina), "e a chi la stima")
	assert_false(SocialTalk.idle_slander(_fact(AgentState.PLAYER_ID, &"badmouthed", &"chiara"), _villager(&"gigi")), "quello che dice il giocatore gira")
