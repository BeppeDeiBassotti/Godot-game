extends TestCase
## Il ruolo del momento (sim/social/role_rules.gd), le battute legate al ruolo
## (DialogueLine.role) e le botteghe aperte solo con chi ci lavora (sim/world/shop_rules.gd).

var ctx: WorldContext
var rosa: NpcMind


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	for p: PlaceInfo in [
		PlaceInfo.create(&"osteria", Vector3.ZERO, [&"acqua", &"spesa", &"bottega"] as Array[StringName], 7.0, 24.0),
		PlaceInfo.create(&"negozio", Vector3(10, 0, 0), [&"bottega"] as Array[StringName]),
		PlaceInfo.create(&"piazzetta", Vector3(5, 0, 0)),
		PlaceInfo.create(&"casa_rosa", Vector3(0, 0, 10), [&"casa"] as Array[StringName], 0.0, 24.0, &"rosa"),
		PlaceInfo.create(&"casa_ernesto", Vector3(0, 0, -10), [&"casa"] as Array[StringName], 0.0, 24.0, &"ernesto"),
	]:
		ctx.places[p.id] = p
	rosa = NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	ctx.households[&"casa_rosa"] = rosa.household


func _put(mind: NpcMind, place: StringName) -> void:
	ctx.npc_places[mind.npc_id] = place
	RoleRules.update(mind, ctx)


func test_role_follows_where_she_is() -> void:
	assert_eq(rosa.workplaces.get(&"osteria"), "ostessa", "la scheda dice dove lavora")
	_put(rosa, &"osteria")
	assert_eq(rosa.role, RoleRules.WORK)
	assert_eq(RoleRules.title(rosa), "ostessa")
	_put(rosa, &"piazzetta")
	assert_eq(rosa.role, RoleRules.OUT)
	assert_eq(RoleRules.title(rosa), "", "in piazza non fa l'ostessa")
	_put(rosa, &"casa_rosa")
	assert_eq(rosa.role, RoleRules.HOME)
	_put(rosa, &"casa_ernesto")
	assert_eq(rosa.role, RoleRules.GUEST)
	_put(rosa, &"")
	assert_eq(rosa.role, RoleRules.OUT, "in cammino è in giro")


func test_role_is_refreshed_by_the_tick() -> void:
	ctx.npc_places[&"rosa"] = &"osteria"
	rosa.tick(0.1, ctx)
	assert_eq(rosa.role, RoleRules.WORK)


func test_a_line_tied_to_work_is_said_only_at_work() -> void:
	var l := DialogueLine.new()
	l.situation = &"saluto"
	l.role = RoleRules.WORK
	_put(rosa, &"osteria")
	assert_true(l.matches(&"saluto", rosa, 10.0, &""))
	_put(rosa, &"piazzetta")
	assert_false(l.matches(&"saluto", rosa, 10.0, &""), "fuori dall'osteria non vale")


## Il caso dell'utente: Rosa in piazza parlava come se fosse al bancone.
func test_rosa_outside_does_not_talk_like_behind_the_bar() -> void:
	var books: Array[PhraseBook] = [rosa.voice.book, load("res://data/dialogue/base_phrases.tres")]
	var rng := seeded_rng(7)
	for situation: StringName in [&"saluto", &"chiacchiera", &"congedo", &"cosa_fai", &"occupato"]:
		_put(rosa, &"piazzetta")
		for i in 40:
			var line := PhraseBook.pick(books, situation, rosa, 10.0, rng)
			if line == null:
				continue
			assert_true(line.role != RoleRules.WORK, "%s in piazza: «%s»" % [situation, line.text])
			for bar_word: String in ["bicchiere?", "all'osteria passa", "servo", "il conto lo segno"]:
				assert_false(line.text.to_lower().contains(bar_word.to_lower()), "%s in piazza: «%s»" % [situation, line.text])
	# al bancone invece le battute da ostessa ci sono
	_put(rosa, &"osteria")
	var at_work := 0
	for i in 40:
		var line := PhraseBook.pick(books, &"saluto", rosa, 10.0, rng)
		if line != null and line.role == RoleRules.WORK:
			at_work += 1
	assert_true(at_work > 10, "al bancone saluta da ostessa: %d su 40" % at_work)


func test_every_npc_has_a_line_for_each_place_bound_situation_outside_work() -> void:
	# per ogni situazione con una battuta @lavoro c'è anche una battuta che vale fuori
	for id: StringName in [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio"]:
		var book := VoiceProfile.for_npc(id).book
		var at_work := {}
		var elsewhere := {}
		for l in book.lines:
			if l.role == RoleRules.WORK:
				at_work[l.situation] = true
			elif l.role == &"" or l.role == RoleRules.OUT:
				elsewhere[l.situation] = true
		for situation: StringName in at_work:
			var fallback := elsewhere.has(situation) or _has_code_fallback(situation)
			assert_true(fallback, "%s: «%s» solo al lavoro, fuori non ha niente di suo" % [id, situation])


func _has_code_fallback(situation: StringName) -> bool:
	# le situazioni del frasario comune hanno battute generiche in base_phrases.tres
	for l in (load("res://data/dialogue/base_phrases.tres") as PhraseBook).lines:
		if l.situation == situation:
			return true
	return false


# --- botteghe ---------------------------------------------------------------------

func test_shop_is_open_only_with_someone_at_the_counter() -> void:
	var minds := {&"rosa": rosa}
	var osteria: PlaceInfo = ctx.places[&"osteria"]
	assert_true(ShopRules.is_shop(osteria))
	assert_eq(ShopRules.keepers(&"osteria", minds), [&"rosa"] as Array[StringName])
	_put(rosa, &"casa_rosa")
	assert_false(ShopRules.states(ctx.places, 10.0, minds)[&"osteria"], "Rosa è a casa: osteria chiusa")
	_put(rosa, &"osteria")
	assert_true(ShopRules.states(ctx.places, 10.0, minds)[&"osteria"], "Rosa è al banco: aperta")
	assert_false(ShopRules.states(ctx.places, 3.0, minds)[&"osteria"], "alle tre di notte è chiusa anche se c'è")
	rosa.current = NpcAction.new()
	rosa.current.animation = &"dormire"
	rosa.current.interruptible = false
	rosa._started = true  # già coricata
	assert_false(ShopRules.states(ctx.places, 10.0, minds)[&"osteria"], "se dorme dietro al banco non serve nessuno")


func test_a_shop_without_keepers_stays_closed() -> void:
	var states := ShopRules.states(ctx.places, 10.0, {&"rosa": rosa})
	assert_false(states[&"negozio"], "il negozio non ha ancora chi ci lavora")
	assert_false(states.has(&"piazzetta"), "la piazza non è una bottega")
	assert_eq(ShopRules.closed_text(ctx.places[&"negozio"], 10.0, []), "Chiuso. Non c'è nessuno al banco.")
	assert_eq(ShopRules.closed_text(ctx.places[&"osteria"], 10.0, ["Rosa"] as Array[String]), "Chiuso: Rosa non c'è.")
	assert_eq(ShopRules.closed_text(ctx.places[&"osteria"], 3.0, ["Rosa"] as Array[String]), "Chiuso. Apre alle 7.")


func test_a_closed_shop_keeps_customers_away_but_not_its_keeper() -> void:
	# come WorldState.make_context(): la bottega chiusa è tra i luoghi chiusi, a nome di chi ci lavora
	ctx.locked_places[&"osteria"] = &"rosa"
	assert_true(ctx.is_shut_out(&"ernesto", &"osteria"), "Ernesto non entra a mangiare")
	assert_false(ctx.is_shut_out(&"rosa", &"osteria"), "Rosa ha la chiave")
	var meal := NpcAction.new()
	meal.target_place = &"osteria"
	var ernesto := NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	assert_false(meal.is_available(ernesto, ctx), "con l'osteria chiusa il pranzo all'osteria non si può fare")
	var shopping := NpcAction.new()
	shopping.target_tag = &"spesa"
	assert_eq(shopping.choose_target(ernesto, ctx), &"", "e la spesa lì neanche")


func test_keepers_carry_the_key_of_their_shop() -> void:
	# chi lavora in una bottega con la serratura ne ha la chiave addosso: se no resta
	# fuori quando l'altro se ne va (Gigi all'osteria senza Rosa)
	for file in DirAccess.get_files_at("res://data/npcs/"):
		if not file.ends_with(".tres"):
			continue
		var def: NpcDefinition = load("res://data/npcs/" + file)
		var ids: Array[StringName] = []
		for item_def in def.starting_items:
			ids.append(item_def.id)
		for shop: Variant in def.workplaces:
			if ResourceLoader.exists("res://data/locks/%s.tres" % shop):
				assert_true(ids.has(StringName("chiave_%s" % shop)), "%s lavora a %s e ne ha la chiave: %s" % [def.id, shop, ids])
	var hostess: NpcDefinition = load("res://data/npcs/rosa.tres")
	assert_true(hostess.workplaces.has(&"osteria") or hostess.workplaces.has("osteria"))
