extends TestCase
## I bisogni del corpo per tutti (sim/needs/need_rules.gd): il giocatore, il cibo,
## il bagno, fame e sete che fanno male, le attività dei mobili di casa.


func _player() -> AgentState:
	var a := AgentState.create(AgentState.PLAYER_ID)
	a.needs = NeedRules.player_needs()
	return a


func test_player_has_the_five_needs() -> void:
	var a := _player()
	for id: StringName in [&"fame", &"sete", &"energia", &"igiene", &"bagno"]:
		assert_true(a.needs.has(id), "il giocatore ha il bisogno %s" % id)
		assert_true(NeedRules.LABELS.has(id), "l'HUD sa come chiamare %s" % id)


func test_needs_go_down_and_sleep_slows_them() -> void:
	var awake := _player()
	var asleep := _player()
	NeedRules.step(awake, 4.0)
	NeedRules.step(asleep, 4.0, load("res://data/attivita/dormire.tres"))
	var fame_awake: float = (awake.needs[&"fame"] as Need).value
	assert_true(fame_awake < 80.0, "da sveglio la fame cresce: %.1f" % fame_awake)
	assert_true((asleep.needs[&"fame"] as Need).value > fame_awake, "dormendo la fame cresce più piano")
	assert_true((asleep.needs[&"energia"] as Need).value > (awake.needs[&"energia"] as Need).value, "dormendo ci si riposa")


func test_step_fills_empty_needs() -> void:
	var a := AgentState.create(AgentState.PLAYER_ID)
	NeedRules.step(a, 0.1)
	assert_eq(a.needs.size(), NeedRules.PLAYER_NEEDS.size(), "al primo passo il giocatore riceve i suoi bisogni")


func test_food_by_tags() -> void:
	var porcino: ItemDefinition = load("res://data/items/porcino.tres")
	var mela: ItemDefinition = load("res://data/items/mela.tres")
	var velenoso: ItemDefinition = load("res://data/items/tignosa_verdognola.tres")
	var chiave: ItemDefinition = load("res://data/items/chiave_casa_giocatore.tres")
	assert_true(float(NeedRules.food_value(porcino).get(&"fame", 0.0)) > 0.0, "un porcino sazia")
	assert_true(float(NeedRules.food_value(mela).get(&"sete", 0.0)) > 0.0, "una mela toglie anche un po' di sete")
	assert_true(NeedRules.food_value(velenoso).is_empty(), "un fungo velenoso non sazia")
	assert_true(NeedRules.food_value(chiave).is_empty(), "una chiave non si mangia")
	var a := _player()
	(a.needs[&"fame"] as Need).value = 30.0
	NeedRules.eat(a, porcino)
	assert_true((a.needs[&"fame"] as Need).value > 30.0, "mangiando la fame passa")
	assert_true((a.needs[&"bagno"] as Need).value < 90.0, "e prima o poi bisognerà andare in bagno")


func test_starving_weakens_in_highlander() -> void:
	var a := _player()
	(a.needs[&"fame"] as Need).value = 0.0
	(a.needs[&"sete"] as Need).value = 0.0
	NeedRules.step(a, 2.0)
	assert_almost(a.condition.health, 100.0 - NeedRules.STARVING_DAMAGE * 2.0 * 2.0, 0.01, "fame e sete a zero fanno male")
	NeedRules.step(a, 100.0)
	assert_false(a.condition.is_dead(), "ma in Highlander di stenti non si muore")
	assert_almost(a.condition.health, NeedRules.STARVING_FLOOR, 0.01)


func test_villagers_get_weak_but_do_not_starve_to_death() -> void:
	var a := AgentState.create(&"ernesto")
	a.needs = NeedRules.player_needs()
	(a.needs[&"fame"] as Need).value = 0.0
	a.decay_needs(48.0)
	assert_false(a.condition.is_dead(), "un abitante non muore di fame (la morte è per sempre)")
	assert_almost(a.condition.health, NeedRules.STARVING_FLOOR, 0.01, "ma resta debole")


func test_only_time_at_zero_hurts() -> void:
	var a := _player()
	(a.needs[&"fame"] as Need).value = 3.0  # cala di 3 l'ora: a zero dopo un'ora
	(a.needs[&"sete"] as Need).value = 100.0
	a.decay_needs(3.0)
	assert_almost(a.condition.health, 100.0 - NeedRules.STARVING_DAMAGE * 2.0, 0.01, "fanno male solo le due ore passate a zero")


func test_bladder_gives_way() -> void:
	var a := _player()
	(a.needs[&"bagno"] as Need).value = 1.0
	(a.needs[&"igiene"] as Need).value = 80.0
	NeedRules.step(a, 1.0)
	assert_eq(a.accidents, 1, "la vescica ha ceduto")
	assert_almost((a.needs[&"bagno"] as Need).value, 100.0, 0.01, "dopo, almeno, non scappa più")
	assert_true((a.needs[&"igiene"] as Need).value <= NeedRules.ACCIDENT_HYGIENE, "ma bisogna lavarsi")
	assert_true(a.mood_bonus < 0.0, "e che vergogna")


func test_player_fixtures_use_the_villagers_activities() -> void:
	var bere: NpcAction = load("res://data/attivita/bere.tres")
	var secchio: NpcAction = load("res://data/attivita/gabinetto.tres")
	var materasso: NpcAction = load("res://data/attivita/dormire.tres")
	var ernesto: NpcDefinition = load("res://data/npcs/ernesto.tres")
	for a: NpcAction in ernesto.actions:
		if a.id == &"bere":
			assert_eq(a.satisfies, bere.satisfies, "il rubinetto fa bere come la fontanella di Ernesto")
		if a.id == &"gabinetto":
			assert_eq(a.satisfies, secchio.satisfies, "il secchio fa da gabinetto come quello di Ernesto")
	var a := _player()
	(a.needs[&"sete"] as Need).value = 20.0
	(a.needs[&"bagno"] as Need).value = 20.0
	NeedRules.step(a, bere.duration_hours, bere)
	assert_true((a.needs[&"sete"] as Need).value > 90.0, "al rubinetto ci si disseta")
	NeedRules.step(a, secchio.duration_hours, secchio)
	assert_true((a.needs[&"bagno"] as Need).value > 90.0, "il secchio fa il suo dovere")
	(a.needs[&"energia"] as Need).value = 20.0
	var hours := NeedRules.hours_needed(a, materasso)
	assert_true(hours > 4.0 and hours <= materasso.duration_hours, "per riposarsi servono ore di sonno: %.1f" % hours)
	NeedRules.step(a, hours, materasso)
	assert_true((a.needs[&"energia"] as Need).value >= NeedRules.RESTED - 1.0, "e dopo si è riposati")


func test_villager_goes_to_the_toilet_when_it_presses() -> void:
	var mind := NpcMind.from_definition(load("res://data/npcs/giulia.tres"))
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.places = TestPlaces.village()
	ctx.households[mind.household.house_id] = mind.household
	ctx.day = 2
	ctx.hour = 16.0
	for n: Need in mind.needs.values():
		n.value = 80.0
	(mind.needs[&"bagno"] as Need).value = 8.0
	mind.tick(0.05, ctx)
	assert_not_null(mind.current, "sceglie qualcosa")
	assert_eq(mind.current.id, &"gabinetto", "quando scappa, va in bagno")
	assert_eq(mind.current_target, &"casa_giulia", "a casa sua, non da altri")
	ctx.npc_places[mind.npc_id] = mind.current_target
	for i in 8:
		mind.tick(0.05, ctx)
	assert_true((mind.needs[&"bagno"] as Need).value > 80.0, "e torna libera: %.1f" % (mind.needs[&"bagno"] as Need).value)


## Succede in ogni giornata, che ci sia un impegno a chiamarla o no (prima, nelle
## giornate senza impegni, il lavoro vinceva sul bagno).
func test_urgent_need_wins_with_or_without_commitments() -> void:
	for s: int in 12:
		var mind := NpcMind.from_definition(load("res://data/npcs/giulia.tres"))
		var ctx := WorldContext.new()
		ctx.rng = seeded_rng(s)
		ctx.places = TestPlaces.village()
		ctx.households[mind.household.house_id] = mind.household
		ctx.day = 2
		ctx.hour = 16.0
		for n: Need in mind.needs.values():
			n.value = 80.0
		(mind.needs[&"bagno"] as Need).value = 8.0
		mind.tick(0.05, ctx)
		assert_eq(mind.current.id, &"gabinetto", "giornata %d" % s)


func test_villagers_have_the_toilet() -> void:
	for id: StringName in [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio", &"ines", &"michele", &"gigi", &"pina", &"nino", &"aldo", &"chiara", &"ettore", &"toni", &"cuccurullo", &"bill"]:
		var d: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		assert_true(d.needs.any(func(n: Need) -> bool: return n.id == NeedRules.BLADDER), "%s ha il bisogno del bagno" % id)
		# Bill non ha un gabinetto: la fa per strada (scheda 17)
		var where := &"pipi_fuori" if id == &"bill" else &"gabinetto"
		assert_true(d.actions.any(func(a: NpcAction) -> bool: return a.id == where), "%s sa dove andare" % id)


func test_ready_food_and_drinks() -> void:
	# ogni cibo pronto e ogni bevanda ha il suo valore, e una bevanda disseta
	for id: String in ["pane", "formaggio", "salame", "minestra", "vino", "latte", "borraccia"]:
		var def := load("res://data/items/%s.tres" % id) as ItemDefinition
		assert_true(def != null, "manca data/items/%s.tres" % id)
		var value := NeedRules.food_value(def)
		assert_false(value.is_empty(), "%s si mangia o si beve" % id)
		if def.tags.has(&"bevanda"):
			assert_true(float(value.get(&"sete", 0.0)) > 0.0, "%s disseta" % id)
		else:
			assert_true(float(value.get(&"fame", 0.0)) >= 28.0, "%s sazia più di una mela" % id)
		assert_true(Prices.base(def, load("res://data/economia/prezzi.tres")) >= 2, "%s ha un prezzo" % id)
	var soup := load("res://data/items/minestra.tres") as ItemDefinition
	assert_true(float(NeedRules.food_value(soup)[&"fame"]) > 50.0, "un piatto caldo vale un pasto")
