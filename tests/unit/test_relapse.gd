extends TestCase
## La ricaduta di chi aveva smesso di bere (sim/substances/relapse.gd, RelapseAction,
## sim/dialogue/relapse_talk.gd): Gigi che dice di no, quando cede, i cinque gradini,
## Rosa che se ne accorge e lo butta fuori, Nino che lo ferma, il segreto che gli scappa.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const IDS: Array[StringName] = [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio", &"ines", &"michele", &"gigi", &"pina", &"nino", &"aldo", &"chiara", &"ettore", &"toni", &"cuccurullo", &"bill"]

var ctx: WorldContext
var player: AgentState


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	ctx.places[&"osteria"] = PlaceInfo.new()
	ctx.npc_places[&"gigi"] = &"osteria"
	ctx.npc_places[&"rosa"] = &"osteria"
	ctx.player_place = &"osteria"


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	m.agent.condition.update(ctx.total_hours())
	ctx.minds[m.npc_id] = m
	return m


## Il giocatore offre `item_id` a `m`: la conversazione dopo la scelta.
func _offer(m: NpcMind, item_id: StringName) -> DialogueSession:
	var item := ctx.items.create(ItemDefinition.find(item_id), ME)
	Inventory.transfer(item, null, player.inventory, ME, 0.0)
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, ctx.rng, {})
	for o in s.options():
		if o.kind == DialogueOption.Kind.OFFER and o.item == item:
			s.choose_option(o, ctx, ctx.rng)
			return s
	assert_true(false, "manca la riga Offri")
	return s


## Fa bere Gigi per `days` giorni di fila, passando il giorno nuovo ogni volta.
func _drink_days(gigi: NpcMind, days: int) -> void:
	for i in days:
		Relapse.on_drink(gigi, &"vino", &"", ctx.day)
		ctx.day += 1
		Relapse.daily(gigi, ctx.day)


func _fallen(stage: Relapse.Stage) -> NpcMind:
	var gigi := _mind("gigi")
	Relapse.on_drink(gigi, &"vino", ME, ctx.day)
	Relapse.state(gigi)["stage"] = stage
	return gigi


func test_only_gigi_has_a_past() -> void:
	assert_true(Relapse.is_recovering(&"gigi"))
	assert_false(Relapse.is_recovering(&"ernesto"))
	var d := Relapse.info(&"gigi")
	for key: String in ["light", "heavy"]:
		assert_not_null(ItemDefinition.find(StringName(d[key])), "manca l'oggetto %s" % d[key])
	assert_eq(StringName(SubstanceRules.BY_ITEM[d["light"]]["effect"]), SubstanceRules.ALCOHOL)
	assert_eq(StringName(SubstanceRules.BY_ITEM[d["heavy"]]["effect"]), SubstanceRules.ALCOHOL)
	for key: String in ["spouse", "child", "supplier"]:
		assert_true(ResourceLoader.exists("res://data/npcs/%s.tres" % d[key]), "manca l'abitante %s" % d[key])
	var gigi := _mind("gigi")
	SecretRules.attach(gigi, SecretCatalog.shared(), 0.0)
	for key: String in ["secret", "act"]:
		assert_true(gigi.secrets.any(func(s: Secret) -> bool: return s.id == StringName(d[key]) and s.has_fact()), "manca il segreto %s" % d[key])


func test_sober_gigi_says_no() -> void:
	var gigi := _mind("gigi")
	assert_true(Relapse.yield_chance(gigi, ME, 0) < 0.25, "da pulito e tranquillo cede di rado")
	gigi.agent.mood_bonus = 10.0
	gigi.relationship_with(ME).adjust_lasting(-60.0, -60.0)
	assert_true(Relapse.yield_chance(gigi, ME, 0) <= 0.0, "a uno che non stima, di buon umore, dice no di sicuro")
	var s := _offer(gigi, &"vino")
	assert_true(s.npc_line != "")
	assert_eq(Relapse.stage(gigi), Relapse.Stage.CLEAN)
	assert_eq(int(Relapse.state(gigi)["offers"]), 1, "il no gli costa: se lo ricorda")
	assert_eq(player.inventory.count(&"vino"), 1, "il vino resta al giocatore")
	assert_almost(Dependence.level(gigi.agent.condition, SubstanceRules.ALCOHOL), 0.0)


func test_low_and_fond_gigi_gives_in_and_the_body_remembers() -> void:
	var gigi := _mind("gigi")
	gigi.agent.mood_bonus = -AgentState.MOOD_LIMIT
	gigi.relationship_with(ME).adjust_lasting(100.0, 100.0)
	for i in 4:
		Relapse.refused(gigi)
	assert_true(Relapse.yield_chance(gigi, ME, Relapse.CARDS_MORNING_AFTER) >= 1.0, "a terra, con un amico, dopo le carte: cede di sicuro")
	ctx.day = 5  # venerdì
	var s := _offer(gigi, &"vino")
	assert_true(s.npc_line != "")
	assert_eq(Relapse.stage(gigi), Relapse.Stage.HIDDEN)
	assert_eq(Relapse.made_by(gigi), ME)
	assert_eq(player.inventory.count(&"vino"), 0)
	assert_true(Dependence.is_hooked(gigi.agent.condition, SubstanceRules.ALCOHOL), "il corpo si ricorda")
	assert_true(Relapse.yield_chance(gigi, ME, 0) >= 0.9, "ormai un altro lo prende")


func test_another_villager_is_not_touched() -> void:
	var rosa := _mind("rosa")
	assert_false(Relapse.guards(rosa, &"vino"))
	assert_false(Relapse.on_drink(rosa, &"vino", ME, ctx.day))
	assert_true(rosa.vice.is_empty())
	assert_eq(Relapse.stage(rosa), Relapse.Stage.CLEAN)


func test_descent_goes_step_by_step() -> void:
	var gigi := _mind("gigi")
	assert_true(Relapse.on_drink(gigi, &"vino", ME, ctx.day), "il primo bicchiere è la caduta")
	assert_false(Relapse.on_drink(gigi, &"vino", &"", ctx.day), "il secondo no")
	ctx.day += 1
	Relapse.daily(gigi, ctx.day)
	assert_eq(Relapse.stage(gigi), Relapse.Stage.HIDDEN, "un giorno non basta")
	_drink_days(gigi, 1)
	assert_eq(Relapse.stage(gigi), Relapse.Stage.VISIBLE)
	_drink_days(gigi, 3)
	assert_eq(Relapse.stage(gigi), Relapse.Stage.TALKS)
	_drink_days(gigi, 3)
	assert_eq(Relapse.stage(gigi), Relapse.Stage.HEAVY)
	_drink_days(gigi, 6)
	assert_eq(Relapse.stage(gigi), Relapse.Stage.HEAVY, "il fondo arriva solo quando lo buttano fuori")


func test_rosa_catches_him_early_and_he_tries_to_stop() -> void:
	var gigi := _fallen(Relapse.Stage.VISIBLE)
	var rosa := _mind("rosa")
	var before := rosa.regard_for(&"gigi")
	assert_true(Relapse.caught_by_spouse(gigi, rosa, ctx.day, ctx.total_hours()))
	assert_false(Relapse.caught_by_spouse(gigi, rosa, ctx.day, ctx.total_hours()), "una volta sola")
	assert_true(rosa.regard_for(&"gigi") < before)
	assert_true(Relapse.is_quitting(gigi))
	assert_false(Relapse.wants_drink(gigi))
	# giù di morale e con la voglia addosso ci ricasca
	gigi.agent.mood_bonus = -20.0
	ctx.day += 1
	var events := Relapse.daily(gigi, ctx.day)
	assert_true(events.any(func(e: Dictionary) -> bool: return e["kind"] == Relapse.EVENT_GAVE_IN))
	assert_true(Relapse.wants_drink(gigi))


func test_dry_for_a_week_he_is_clean_again() -> void:
	var gigi := _fallen(Relapse.Stage.VISIBLE)
	Relapse.quit(gigi, ctx.day)
	for i in Relapse.CLEAN_AFTER + 1:
		ctx.day += 1
		Relapse.daily(gigi, ctx.day)
	assert_eq(Relapse.stage(gigi), Relapse.Stage.CLEAN)
	assert_eq(Relapse.made_by(gigi), &"")


func test_rosa_throws_him_out_and_takes_him_back() -> void:
	var gigi := _fallen(Relapse.Stage.HEAVY)
	var rosa := _mind("rosa")
	Bonds.start_family(gigi)
	Bonds.start_family(rosa)
	assert_false(Relapse.should_throw_out(gigi, rosa), "finché non lo sa, niente")
	Relapse.notice(gigi, &"rosa")
	Relapse.state(gigi)["drink_days"] = Relapse.HEAVY_PATIENCE
	assert_true(Relapse.should_throw_out(gigi, rosa))
	Relapse.throw_out(gigi)
	assert_eq(Relapse.stage(gigi), Relapse.Stage.BOTTOM)
	assert_true(Relapse.is_out(gigi))
	assert_false(Relapse.should_take_back(gigi, rosa, ctx.day), "finché beve resta fuori")
	Relapse.quit(gigi, ctx.day)
	assert_false(Relapse.should_take_back(gigi, rosa, ctx.day + 1))
	assert_true(Relapse.should_take_back(gigi, rosa, ctx.day + Relapse.BACK_AFTER))
	Relapse.take_back(gigi)
	assert_false(Relapse.is_out(gigi))


func test_out_of_home_and_alone_he_still_gets_clean() -> void:
	var gigi := _fallen(Relapse.Stage.HEAVY)
	var rosa := _mind("rosa")
	Bonds.left(rosa, &"gigi", ctx.total_hours())  # non stanno più insieme
	assert_eq(Bonds.partner_of(rosa), &"")
	Relapse.notice(gigi, &"rosa")
	Relapse.throw_out(gigi)
	Relapse.quit(gigi, ctx.day, true)  # giurato: non ci ricasca da solo
	for i in Relapse.CLEAN_AFTER + 1:
		ctx.day += 1
		Relapse.daily(gigi, ctx.day)
		assert_false(Relapse.should_take_back(gigi, rosa, ctx.day), "la coppia è rotta: non lo riprende")
	assert_eq(Relapse.stage(gigi), Relapse.Stage.CLEAN, "asciutto da una settimana è pulito anche da fuori casa")
	assert_true(Relapse.is_out(gigi), "ma fuori casa ci resta")
	var wife := _mind("rosa")  # la Rosa della scheda, ancora sua moglie
	assert_true(Relapse.should_take_back(gigi, wife, ctx.day), "pulito, se stanno insieme lo riprende")
	Relapse.take_back(gigi)
	assert_eq(Relapse.stage(gigi), Relapse.Stage.CLEAN)


func test_quitting_and_giving_in_says_the_first_glass_line() -> void:
	var gigi := _fallen(Relapse.Stage.VISIBLE)
	Relapse.quit(gigi, ctx.day)
	gigi.agent.mood_bonus = -AgentState.MOOD_LIMIT
	gigi.relationship_with(ME).adjust_lasting(100.0, 100.0)
	var chance := Relapse.yield_chance(gigi, ME, 0)
	var s := _offer(gigi, &"vino")
	if Persuasion.grants(chance, &"gigi", ctx):
		assert_true(Relapse.wants_drink(gigi))
		assert_false(s.npc_line.contains("Tanto ormai") or s.npc_line.contains("Riempi") or s.npc_line.contains("decimo"), "chi stava smettendo non dice «versa, versa»: %s" % s.npc_line)


func test_knocked_out_he_says_nothing() -> void:
	var gigi := _fallen(Relapse.Stage.TALKS)
	var now := ctx.total_hours()
	SubstanceRules.take(gigi.agent.condition, &"vino", now)
	SubstanceRules.take(gigi.agent.condition, &"vino", now)
	gigi.agent.condition.knock_out(now, 2.0, &"")
	gigi.tick(0.0, ctx)
	assert_true(gigi.is_knocked_out())
	assert_eq(Relapse.blurt(gigi, 2, ctx.day, now), &"")
	assert_false(Relapse.nasty_joke(gigi, 2, ctx.day, now))


## Fa bere la grappa a Gigi per `days` giorni sul fondo.
func _bottom_days(gigi: NpcMind, days: int) -> void:
	for i in days:
		ctx.day += 1
		Relapse.on_drink(gigi, &"grappa", &"", ctx.day)


func test_at_the_bottom_his_body_gives_in() -> void:
	var gigi := _fallen(Relapse.Stage.HEAVY)
	var now := ctx.total_hours()
	SubstanceRules.take(gigi.agent.condition, &"grappa", now)
	_bottom_days(gigi, Relapse.DEADLY_DAYS + 2)
	assert_false(Relapse.should_collapse(gigi, now), "alla grappa ma ancora in casa non crolla")
	Relapse.throw_out(gigi)
	_bottom_days(gigi, Relapse.DEADLY_DAYS - 1)
	assert_false(Relapse.should_collapse(gigi, now), "non ancora")
	_bottom_days(gigi, 1)
	assert_true(Relapse.should_collapse(gigi, now))
	assert_true(Relapse.collapse(gigi, now))
	assert_true(gigi.agent.condition.is_dying(), "a terra moribondo, non morto subito")
	assert_false(Relapse.should_collapse(gigi, now), "una volta sola")
	gigi.agent.condition.update(now + CombatRules.DYING_HOURS + 0.1)
	assert_true(gigi.agent.condition.is_dead(), "nessuno lo soccorre: muore")
	assert_eq(gigi.agent.condition.cause_of_death, Relapse.CAUSE_DRINK)


func test_sober_at_the_bottom_he_does_not_collapse() -> void:
	var gigi := _fallen(Relapse.Stage.HEAVY)
	Relapse.throw_out(gigi)
	_bottom_days(gigi, Relapse.DEADLY_DAYS)
	assert_false(Relapse.should_collapse(gigi, ctx.total_hours()), "crolla solo con l'alcol in corpo")
	SubstanceRules.take(gigi.agent.condition, &"grappa", ctx.total_hours())
	Relapse.quit(gigi, ctx.day)
	assert_false(Relapse.should_collapse(gigi, ctx.total_hours()), "chi sta smettendo no")


func test_rescued_in_time_he_tries_to_stop() -> void:
	var gigi := _fallen(Relapse.Stage.HEAVY)
	var now := ctx.total_hours()
	Relapse.throw_out(gigi)
	_bottom_days(gigi, Relapse.DEADLY_DAYS)
	SubstanceRules.take(gigi.agent.condition, &"grappa", now)
	assert_true(Relapse.collapse(gigi, now))
	assert_false(Relapse.survived(gigi, ctx.day), "è ancora a terra")
	assert_true(gigi.agent.condition.rescue(now + 1.0, 2.0))
	assert_true(Relapse.survived(gigi, ctx.day))
	assert_true(Relapse.is_quitting(gigi), "ripreso per i capelli, prova a smettere")
	assert_false(Relapse.survived(gigi, ctx.day), "una volta sola")
	gigi.agent.condition.update(now + 10.0)
	assert_false(gigi.agent.condition.is_dead())
	var back := AgentCondition.from_dict(JSON.parse_string(JSON.stringify(gigi.agent.condition.to_dict())))
	assert_eq(back.dying_cause, &"")


func test_collapse_survives_a_save() -> void:
	var c := AgentCondition.new()
	c.update(10.0)
	assert_true(c.collapse(10.0, Relapse.CAUSE_DRINK))
	var back := AgentCondition.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	back.update(10.0)
	back.update(10.0 + CombatRules.DYING_HOURS + 0.1)
	assert_eq(back.cause_of_death, Relapse.CAUSE_DRINK)


func test_cured_by_the_doctor_then_stabbed_he_dies_of_wounds() -> void:
	var c := AgentCondition.new()
	c.update(10.0)
	assert_true(c.collapse(10.0, Relapse.CAUSE_DRINK))
	Medicine.treat(c, 10.5)
	assert_false(c.is_dying())
	assert_eq(c.take_damage(500.0, 11.0, &"ernesto", 1.0, true), CombatRules.Outcome.DYING)
	c.update(11.0 + CombatRules.DYING_HOURS + 0.1)
	assert_true(c.is_dead())
	assert_eq(c.cause_of_death, CombatRules.CAUSE_WOUNDS, "dopo la cura non muore più d'alcol")


func test_kept_alive_through_a_time_skip_he_still_dies_of_drink() -> void:
	var c := AgentCondition.new()
	c.update(10.0)
	assert_true(c.collapse(10.0, Relapse.CAUSE_DRINK))
	var before := {"dead": false, "health": c.health, "dying_since": c.dying_since}
	c.update(10.0 + 8.0)  # il salto di tempo lo farebbe morire
	assert_true(c.is_dead())
	TimeSkip.keep_alive(c, before, 8.0)
	assert_true(c.is_dying(), "il salto lo lascia moribondo")
	c.update(18.0 + CombatRules.DYING_HOURS + 0.1)
	assert_eq(c.cause_of_death, Relapse.CAUSE_DRINK)


func test_nino_stops_him_early_and_breaks_him_late() -> void:
	var early := _fallen(Relapse.Stage.TALKS)
	assert_eq(Relapse.child_saw(early, ctx.day), Relapse.CHILD_QUITS)
	assert_eq(Relapse.child_saw(early, ctx.day), &"", "una volta sola")
	assert_true(Relapse.is_quitting(early))
	assert_almost(Relapse.yield_chance(early, ME, 0), 0.0, 0.001, "l'ha giurato: dice sempre no")
	early.agent.mood_bonus = -30.0
	ctx.day += 1
	assert_true(Relapse.daily(early, ctx.day).is_empty(), "e non ci ricasca da solo")
	var late := _fallen(Relapse.Stage.HEAVY)
	assert_eq(Relapse.child_saw(late, ctx.day), Relapse.CHILD_COLLAPSES)
	assert_true(Relapse.wants_drink(late))
	assert_true(int(Relapse.state(late)["drink_days"]) >= Relapse.HEAVY_PATIENCE)


func test_tipsy_he_blurts_the_secret_once_a_day() -> void:
	var gigi := _fallen(Relapse.Stage.TALKS)
	var now := ctx.total_hours()
	assert_eq(Relapse.blurt(gigi, 2, ctx.day, now), &"", "da sobrio tiene la bocca chiusa")
	SubstanceRules.take(gigi.agent.condition, &"vino", now)
	SubstanceRules.take(gigi.agent.condition, &"vino", now)
	assert_eq(Relapse.blurt(gigi, 0, ctx.day, now), &"", "da solo non parla")
	assert_eq(Relapse.blurt(gigi, 2, ctx.day, now), &"padre_nino")
	assert_eq(Relapse.blurt(gigi, 2, ctx.day, now), &"", "una volta al giorno")
	var hidden := _fallen(Relapse.Stage.VISIBLE)
	SubstanceRules.take(hidden.agent.condition, &"grappa", now)
	assert_eq(Relapse.blurt(hidden, 2, ctx.day, now), &"", "prima del terzo gradino no")
	assert_true(Relapse.nasty_joke(hidden, 2, ctx.day, now), "ma la battuta cattiva sì")


func test_till_and_saturday_job() -> void:
	var gigi := _fallen(Relapse.Stage.VISIBLE)
	assert_eq(Relapse.till_take(gigi, ctx.day), int(Relapse.TILL_PER_DAY[Relapse.Stage.VISIBLE]))
	assert_eq(Relapse.till_take(gigi, ctx.day), 0, "una volta al giorno")
	assert_false(Relapse.till_taken(gigi, 5))
	assert_true(Relapse.till_taken(gigi, Relapse.TILL_NOTICED))
	assert_false(Relapse.sacked(gigi, Relapse.ACT_WEEKDAY), "non ancora alla grappa")
	Relapse.state(gigi)["stage"] = Relapse.Stage.HEAVY
	assert_false(Relapse.sacked(gigi, 2))
	assert_true(Relapse.sacked(gigi, Relapse.ACT_WEEKDAY))
	assert_false(Relapse.sacked(gigi, Relapse.ACT_WEEKDAY), "una volta sola")


func test_player_rows_stop_and_tell_rosa() -> void:
	var gigi := _fallen(Relapse.Stage.VISIBLE)
	var rosa := _mind("rosa")
	gigi.relationship_with(ME).adjust_lasting(100.0, 100.0)
	var s := DialogueSession.start(gigi, ctx, [gigi.phrase_book, BASE], MENU, ctx.rng, {})
	var rows := s.options().filter(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.RELAPSE)
	assert_eq(rows.size(), 1, "solo Basta bere: del bambino il giocatore non sa niente")
	Persuasion.annotate(s.options(), s, ctx)
	s.choose_option(rows[0], ctx, ctx.rng)
	assert_true(s.npc_line != "")
	assert_false(s.options().any(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.RELAPSE), "una volta al giorno")
	# a Rosa, che non lo sa
	Relapse.state(gigi)["quit_day"] = 0
	var r := DialogueSession.start(rosa, ctx, [rosa.phrase_book, BASE], MENU, ctx.rng, {})
	var tell := r.options().filter(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.RELAPSE)
	assert_eq(tell.size(), 1)
	r.choose_option(tell[0], ctx, ctx.rng)
	assert_true(Relapse.knows(gigi, &"rosa"))
	assert_true(Relapse.is_quitting(gigi), "la sgridata ai primi gradini lo ferma")
	assert_false(r.options().any(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.RELAPSE))


func test_offer_row_shows_the_chance() -> void:
	var gigi := _mind("gigi")
	var item := ctx.items.create(ItemDefinition.find(&"vino"), ME)
	Inventory.transfer(item, null, player.inventory, ME, 0.0)
	var s := DialogueSession.start(gigi, ctx, [gigi.phrase_book, BASE], MENU, ctx.rng, {})
	var options := s.options()
	Persuasion.annotate(options, s, ctx)
	var row: DialogueOption = null
	for o in options:
		if o.kind == DialogueOption.Kind.OFFER:
			row = o
	assert_not_null(row)
	assert_true(row.chance >= 0 and row.chance <= 40, "la percentuale si vede, ed è bassa: %d" % row.chance)
	assert_true(row.chance_why.has("Non beve da anni"))


func test_state_survives_a_save() -> void:
	var gigi := _fallen(Relapse.Stage.TALKS)
	Relapse.notice(gigi, &"rosa")
	Relapse.mark(gigi, "detto_chi")
	var text := JSON.stringify(SaveCodec.plain(MindSave.to_dict(gigi)))
	var back := NpcMind.from_definition(load("res://data/npcs/gigi.tres"))
	MindSave.load_dict(back, JSON.parse_string(text))
	assert_eq(Relapse.stage(back), Relapse.Stage.TALKS)
	assert_eq(Relapse.made_by(back), ME)
	assert_true(Relapse.knows(back, &"rosa"))
	assert_true(Relapse.has_fired(back, "detto_chi"))
	assert_true(Relapse.wants_drink(back))


func test_actions_only_count_once_he_has_fallen() -> void:
	var gigi := _mind("gigi")
	var acts := Relapse.actions(&"gigi")
	assert_eq(acts.size(), 4)
	assert_true(Relapse.actions(&"rosa").is_empty())
	ctx.hour = 12.0
	for a in acts:
		assert_false(a.is_available(gigi, ctx), "%s da pulito non vale" % a.id)
	Relapse.on_drink(gigi, &"vino", ME, ctx.day)
	assert_true(acts[0].is_available(gigi, ctx), "di nascosto, al primo gradino")
	assert_false(acts[1].is_available(gigi, ctx))
	assert_false(acts[3].is_available(gigi, ctx), "non dorme fuori finché ha una casa")
	gigi.agent.condition.effects.clear()
	var before := Dependence.level(gigi.agent.condition, SubstanceRules.ALCOHOL)
	acts[0].start(gigi, ctx)
	assert_true(Dependence.level(gigi.agent.condition, SubstanceRules.ALCOHOL) > before, "la bottiglia gli arriva in mano e la beve")
	assert_eq(gigi.agent.inventory.count(&"vino"), 0)
	Relapse.quit(gigi, ctx.day)
	assert_false(acts[0].is_available(gigi, ctx), "chi sta smettendo non beve")


## Il paese intero senza scena: Gigi pulito non tocca un bicchiere; caduto, beve quasi
## ogni giorno, scende fino alla grappa e continua a fare la sua giornata.
func test_village_gigi_drinks_only_after_the_fall() -> void:
	var clean := _village(3, false)
	assert_eq(Relapse.stage(clean["gigi"]), Relapse.Stage.CLEAN)
	assert_almost(Dependence.level((clean["gigi"] as NpcMind).agent.condition, SubstanceRules.ALCOHOL), 0.0)
	var fallen := _village(10, true)
	var gigi: NpcMind = fallen["gigi"]
	assert_true(Relapse.stage(gigi) >= Relapse.Stage.HEAVY, "in dieci giorni è alla grappa (gradino %d)" % Relapse.stage(gigi))
	assert_true(int(fallen["drink_days"]) >= 8, "beve quasi ogni giorno: %d su 10" % int(fallen["drink_days"]))
	var kept: Dictionary = fallen["outcomes"]
	var total := int(kept["RESPECTED"]) + int(kept["LATE"]) + int(kept["MISSED"])
	assert_true(total > 0 and float(kept["MISSED"]) / total <= 0.4, "continua a fare la sua giornata: %s" % kept)


func _village(days: int, fall: bool) -> Dictionary:
	var w := WorldContext.new()
	w.rng = seeded_rng(3)
	w.places = TestPlaces.village()
	w.items = ItemRegistry.new()
	var minds := {}
	for id in IDS:
		var mind := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		minds[id] = mind
		w.agents[mind.npc_id] = mind.agent
		Household.join(mind, w.households)
		for a in Relapse.actions(id):
			mind.actions.append(a)
	var gigi: NpcMind = minds[&"gigi"]
	var outcomes := {"RESPECTED": 0, "LATE": 0, "MISSED": 0}
	gigi.commitment_resolved.connect(func(e: Dictionary) -> void: outcomes[e["outcome"]] += 1)
	if fall:
		Relapse.on_drink(gigi, &"vino", ME, 1)
	var drink_days := {}
	var t := GameTime.starting_at(1, 6.0)
	while t.total_hours < 6.0 + days * 24.0:
		w.day = t.day()
		w.hour = t.hour()
		for id in IDS:
			var mind: NpcMind = minds[id]
			var where := mind.current_target if mind.current else &""
			w.npc_places[id] = where
			w.npc_positions[id] = TestPlaces.position_of(w.places, where)
			w.moods[id] = mind.satisfaction
		for id in IDS:
			var mind: NpcMind = minds[id]
			mind.tick(0.05, w)
			mind.household.update(t.hour(), w.npc_places[id] in [mind.household.house_id, StringName("letto_" + id)], mind.is_asleep())
		Relapse.daily(gigi, w.day)
		if not gigi.vice.is_empty() and int(gigi.vice["last_day"]) == w.day:
			drink_days[w.day] = true
		t.total_hours += 0.05
	return {"gigi": gigi, "drink_days": drink_days.size(), "outcomes": outcomes}
