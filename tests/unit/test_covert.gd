extends TestCase
## Attività nascoste (scheda 18, S4): l'impegno nascosto in agenda, la prudenza, la
## copertura a parole, chi vede, le chiacchiere riservate.

const S := preload("res://tools/segreti/_base.gd")
const ME := AgentState.PLAYER_ID
## Lunedì del primo giorno, le 23.
const NIGHT := 23.0

var ctx: WorldContext
var giulia: NpcMind
var secret: Secret


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 1
	ctx.hour = NIGHT
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(ME)
	for id: StringName in [&"miniera", &"casa_giulia", &"piazzetta"]:
		ctx.places[id] = PlaceInfo.create(id, Vector3.ZERO)
	giulia = NpcMind.from_definition(load("res://data/npcs/giulia.tres"))
	giulia.goals.goals.clear()
	giulia.first_goals.clear()
	secret = S.secret(&"scavi", &"giulia", {
		"title": "Giulia scava di notte", "vague_title": "Giulia di notte esce",
		"fact_verb": &"cooks_drugs", "fact_object": &"cristalli", "involved": [&"rosa"],
	}, [S.witnessed(&"vista_scavare", &"foto_miniera", &"miniera", 60.0, "L'hai vista scavare all'imbocco, di notte."),
		S.overheard(&"discorso", &"tra_segreto", 45.0, "Ne parlava sottovoce con Rosa.")])
	giulia.secrets = [secret] as Array[Secret]
	# l'impegno nascosto: di notte alla miniera, e dice di riordinare le ricerche
	var c := Commitment.create(&"notte_miniera", "Due passi", &"foto_miniera", NIGHT, 1.0, 0.8)
	c.covert_secret = secret.id
	c.cover_action = &"ricerche"
	giulia.schedule = [c] as Array[Commitment]
	giulia.agenda.plan_day(1, giulia.schedule)
	ctx.npc_places[&"giulia"] = &"miniera"


func _action(id: StringName) -> NpcAction:
	for a in giulia.actions:
		if a.id == id:
			return a
	return null


## La mette a fare la cosa nascosta, arrivata e cominciata.
func _doing() -> void:
	giulia._set_current(_action(&"foto_miniera"), ctx)
	giulia._now = ctx.total_hours()
	giulia.current_elapsed = 0.2


func test_covert_commitment_enters_the_agenda() -> void:
	var e: Dictionary = giulia.agenda.entries[0]
	assert_eq(String(e["covert"]), "scavi")
	assert_eq(String(e["cover"]), "ricerche")
	assert_eq(String(e["label"]), "Due passi", "l'etichetta è quella che direbbe")
	assert_true(giulia.agenda.lines(ctx.total_hours())[0].contains("di nascosto"), "in F3 si vede")
	assert_true(CovertRules.is_covert_action(giulia, &"foto_miniera"))
	assert_false(CovertRules.is_covert_action(giulia, &"ricerche"))


func test_covert_action_only_when_the_commitment_calls() -> void:
	ctx.hour = 10.0  # di giorno, fuori dall'impegno
	giulia.choose_action(ctx)
	assert_almost(float(giulia.last_scores.get(&"foto_miniera", 0.0)), 0.0, 0.001, "di giorno non ci va")
	ctx.hour = NIGHT
	giulia.choose_action(ctx)
	assert_true(float(giulia.last_scores.get(&"foto_miniera", 0.0)) > 0.0, "di notte l'impegno la chiama")


func test_doing_and_cover() -> void:
	assert_eq(CovertRules.current_secret(giulia, ctx.total_hours()), &"")
	_doing()
	assert_eq(CovertRules.current_secret(giulia, ctx.total_hours()), &"scavi")
	assert_true(CovertRules.is_doing(giulia, ctx.total_hours()))
	assert_eq(CovertRules.cover_of(giulia, ctx.total_hours()), &"ricerche")
	assert_eq(ActionTalk.covering(giulia), _action(&"ricerche"))
	var says := ActionTalk.clause(giulia)
	giulia.agenda.entries[0].erase("covert")
	assert_true(says != ActionTalk.clause(giulia), "dice la copertura, non la verità: %s" % says)


func test_gives_up_when_she_notices_the_player() -> void:
	_doing()
	assert_eq(CovertRules.check(giulia, ctx), &"", "sola: va avanti")
	var aw := Awareness.create(ME)
	aw.detected = true
	aw.last_seen_hour = ctx.total_hours()
	giulia.awareness[ME] = aw
	var mood := giulia.satisfaction
	var before := giulia.relationship_with(ME).suspicion
	assert_eq(CovertRules.check(giulia, ctx), ME)
	var e: Dictionary = giulia.agenda.entries[0]
	assert_eq(String(e["outcome"]), CovertRules.GIVEN_UP)
	assert_true(giulia.relationship_with(ME).suspicion > before, "sospetta di chi l'ha vista")
	assert_true(giulia.agent.satisfaction <= mood)
	assert_eq(CovertRules.current_secret(giulia, ctx.total_hours()), &"", "per stanotte basta")
	assert_almost(giulia.agenda.pull(&"foto_miniera", ctx.total_hours()), 0.0)
	assert_eq(CovertRules.check(giulia, ctx), &"", "una volta sola")


func test_gives_up_for_a_villager_but_not_for_an_accomplice() -> void:
	_doing()
	ctx.npc_places[&"rosa"] = &"miniera"
	assert_eq(CovertRules.watcher(giulia, &"scavi", ctx), &"", "Rosa c'è dentro")
	ctx.npc_places[&"ottavio"] = &"miniera"
	ctx.asleep[&"ottavio"] = true
	assert_eq(CovertRules.watcher(giulia, &"scavi", ctx), &"", "chi dorme non vede")
	ctx.asleep.clear()
	assert_eq(CovertRules.check(giulia, ctx), &"ottavio")


func test_tick_drops_the_covert_action() -> void:
	_doing()
	var aw := Awareness.create(ME)
	aw.detected = true
	giulia.awareness[ME] = aw
	giulia.tick(0.02, ctx)
	assert_true(giulia.current == null or giulia.current.id != &"foto_miniera", "ha cambiato azione")


func test_wary_after_two_scares_and_saved() -> void:
	for day: int in [1, 2]:
		var e := giulia.agenda.add(&"notte", "Due passi", [&"foto_miniera"] as Array[StringName], (day - 1) * 24.0 + NIGHT, 1.0, 0.8)
		e["covert"] = "scavi"
		CovertRules.give_up(giulia, e, ME, day)
	assert_true(CovertRules.is_wary(giulia, &"scavi", 3))
	assert_true(CovertRules.is_wary(giulia, &"scavi", 4))
	assert_false(CovertRules.is_wary(giulia, &"scavi", 5), "poi ci riprova")
	var json: Variant = JSON.parse_string(JSON.stringify(MindSave.to_dict(giulia)))
	var back := NpcMind.from_definition(load("res://data/npcs/giulia.tres"))
	MindSave.load_dict(back, json)
	assert_true(CovertRules.is_wary(back, &"scavi", 4), "si salva")
	# da guardinga, l'agenda del giorno chiude subito la voce nascosta
	giulia.agenda.plan_day(3, giulia.schedule)
	CovertRules.after_plan(giulia, 3)
	var today := giulia.agenda.entries.filter(func(x: Dictionary) -> bool: return int(x["day"]) == 3)
	assert_eq(String(today[0]["outcome"]), CovertRules.GIVEN_UP)
	assert_true(CovertRules.describe(giulia, 0.0, 3).contains("guardingo"))


func test_player_witness_gets_the_clue() -> void:
	var k := PlayerKnowledge.new()
	assert_true(CovertRules.witnessed(k, secret, &"foto_miniera", 23.5))
	assert_true(k.has_clue(&"vista_scavare"), "l'indizio scritto per quell'azione")
	assert_false(CovertRules.witnessed(k, secret, &"foto_miniera", 24.5), "una volta sola")
	var bare := S.secret(&"altro", &"giulia", {"fact_verb": &"odd_habit"})
	assert_true(CovertRules.witnessed(k, bare, &"qualcosa", 1.0))
	assert_almost(SecretRules.strength(k, bare), CovertRules.WITNESSED_STRENGTH, 0.001, "quello generico: l'ho visto io")


func test_witness_reach_shrinks_in_the_dark() -> void:
	assert_almost(CovertRules.witness_reach(1.0), CovertRules.WITNESS_REACH)
	assert_true(CovertRules.witness_reach(0.5) < CovertRules.witness_reach(1.0))
	assert_almost(CovertRules.witness_reach(0.0), CovertRules.WITNESS_REACH * CovertRules.DARK_SHARE, 0.001, "al buio resta qualcosa")


func test_villager_witness_remembers_the_fact() -> void:
	var ottavio := NpcMind.from_definition(load("res://data/npcs/ottavio.tres"))
	var m := CovertRules.fact_for_witness(ottavio, secret, 23.0)
	assert_not_null(m)
	assert_eq(m.key(), secret.fact_key())
	assert_eq(m.source, Memory.Source.SEEN)
	ottavio.memory.add(m)
	assert_true(CovertRules.fact_for_witness(ottavio, secret, 24.0) == null, "lo sa già")
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	assert_true(CovertRules.fact_for_witness(rosa, secret, 23.0) == null, "una complice non è una testimone")


func test_private_talk_between_accomplices_can_be_overheard() -> void:
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	rosa.secrets = [secret] as Array[Secret]
	ctx.npc_places[&"rosa"] = &"miniera"
	var found := false
	var row := {}
	for i in 20:
		for line in Chatter.script(giulia, rosa, [], [] as Array[Memory], ctx, {&"giulia": "Giulia", &"rosa": "Rosa"}):
			if line["situation"] == &"tra_segreto":
				found = true
				row = line
	assert_true(found, "da sole, prima o poi ne parlano")
	# chi origlia ha l'indizio scritto
	var cat := SecretCatalog.new()
	cat.add(secret)
	var k := PlayerKnowledge.new()
	k.catalog = cat
	k.hear((row["memory"] as Memory).retold(&"giulia", 0.0, ctx.rng))
	assert_true(k.has_clue(&"discorso"))
	# con un altro sveglio lì vicino, zitte
	ctx.npc_places[&"ottavio"] = &"miniera"
	for i in 20:
		for line in Chatter.script(giulia, rosa, [], [] as Array[Memory], ctx):
			assert_true(line["situation"] != &"tra_segreto", "non davanti agli altri")


func test_ernesto_goes_to_the_mine_on_tuesday_and_saturday_nights() -> void:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	var night: Commitment = null
	for c in def.schedule:
		if c.id == &"miniera_notte":
			night = c
	assert_not_null(night, "l'impegno della miniera c'è")
	assert_eq(night.covert_secret, &"miniera")
	assert_eq(night.cover_action, &"grappa", "a chi chiede: un grappino")
	# dopo mezzanotte: mercoledì e domenica sono le notti di martedì e sabato
	assert_true(night.applies_on(2) and night.applies_on(6))
	assert_false(night.applies_on(0) or night.applies_on(3))
	assert_not_null(SecretCatalog.shared().find(night.covert_secret), "il segreto esiste")
	var mine := SecretCatalog.shared().find(&"miniera")
	assert_not_null(mine.clue_for(Clue.Kind.WITNESSED, &"cuocere_miniera"), "vederlo entrare è un indizio scritto")
	var mind := NpcMind.from_definition(def)
	assert_true(CovertRules.is_covert_action(mind, &"cuocere_miniera"), "da sola non la sceglie mai")


func test_family_awake_at_home_does_not_stop_him() -> void:
	var mind := NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	var c := WorldContext.new()
	c.npc_places[&"ernesto"] = mind.home_place
	c.npc_places[&"ines"] = mind.home_place
	assert_eq(CovertRules.watcher(mind, &"miniera", c), &"", "in casa ha la sua scusa")
	c.npc_places[&"ernesto"] = &"miniera"
	c.npc_places[&"toni"] = &"miniera"
	assert_eq(CovertRules.watcher(mind, &"miniera", c), &"toni", "sul posto uno sveglio lo ferma")
	c.npc_places[&"toni"] = &"alpeggio"
	c.npc_places[&"don_livio"] = &"miniera"
	assert_eq(CovertRules.watcher(mind, &"miniera", c), &"", "un complice no")


func _commit_of(def: NpcDefinition, id: StringName) -> Commitment:
	for c in def.schedule:
		if c.id == id:
			return c
	return null


func test_don_livio_weighs_the_packets_on_monday_night() -> void:
	var def: NpcDefinition = load("res://data/npcs/don_livio.tres")
	var c := _commit_of(def, &"sacrestia")
	assert_not_null(c, "l'impegno in sacrestia c'è")
	assert_eq(c.covert_secret, &"miniera")
	assert_true(c.applies_on(0) and not c.applies_on(1), "solo il lunedì")
	assert_false(c.first_week_only, "ogni lunedì")
	var mind := NpcMind.from_definition(def)
	assert_true(CovertRules.is_covert_action(mind, &"pesare_bustine"), "da solo non lo sceglie mai")
	assert_not_null(SecretCatalog.shared().find(&"miniera").clue_for(Clue.Kind.WITNESSED, &"pesare_bustine"), "vederlo è un indizio")


func test_aldo_loads_the_boxes_only_on_the_first_monday_of_the_month() -> void:
	var def: NpcDefinition = load("res://data/npcs/aldo.tres")
	var c := _commit_of(def, &"scatole")
	assert_not_null(c)
	assert_eq(c.covert_secret, &"miniera")
	assert_true(CovertRules.is_covert_action(NpcMind.from_definition(def), &"caricare_scatole"))
	var mondays: Array[int] = []
	for day in range(1, 61):
		if c.applies_on_day(day):
			mondays.append(day)
	assert_eq(mondays.size(), 2, "due mesi, due volte: %s" % [mondays])
	for day in mondays:
		assert_eq(GameTime.weekday_of(day), 0, "di lunedì")
		assert_true(GameTime.day_of_month_of(day) <= 7, "nella prima settimana")
