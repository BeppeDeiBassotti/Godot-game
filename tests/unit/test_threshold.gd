extends TestCase
## La soglia della parte privata (sim/property/threshold_rules.gd,
## sim/dialogue/threshold_talk.gd): chi sale verso la casa sopra una bottega aperta
## viene fermato e deve dire dove va.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const P := AgentState.PLAYER_ID
const S := ThresholdRules.Step

var ctx: WorldContext
var rng: RandomNumberGenerator


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(P)


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.voice = null
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	return m


func _shop() -> PlaceInfo:
	return PlaceInfo.create(&"negozio", Vector3(0, 0, 0), [&"bottega"] as Array[StringName], 7.5, 19.5)


func _home() -> PlaceInfo:
	return PlaceInfo.create(&"casa_pina", Vector3(1, 2.8, 0), [&"casa"] as Array[StringName], 0.0, 24.0, &"pina")


func _start(mind: NpcMind) -> DialogueSession:
	return DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, rng, {}, null, null, true)


func _row(s: DialogueSession, move: ThresholdTalk.Move) -> DialogueOption:
	for o in s.options():
		if o.kind == DialogueOption.Kind.THRESHOLD and o.move == move:
			return o
	return null


# --- le regole -------------------------------------------------------------

func test_open_shop_guards_the_home_above() -> void:
	assert_true(ThresholdRules.guards(_shop(), _home(), 10.0))
	assert_false(ThresholdRules.guards(_shop(), _home(), 22.0), "a bottega chiusa è già tutta casa d'altri")
	assert_false(ThresholdRules.guards(_shop(), _home(), 10.0, false), "nessuno al banco: chiusa")
	var flat := _home()
	flat.position.y = 0.0
	assert_false(ThresholdRules.guards(_shop(), flat, 10.0), "una casa allo stesso piano non è di sopra")
	assert_false(ThresholdRules.guards(_home(), _home(), 10.0), "una casa non è un locale pubblico")


func test_private_side_starts_a_few_steps_up() -> void:
	assert_false(ThresholdRules.is_private_side(_shop(), 0.1), "tra gli scaffali")
	assert_true(ThresholdRules.is_private_side(_shop(), 0.8), "sui primi gradini")
	assert_true(ThresholdRules.is_private_side(_shop(), 2.8), "di sopra")


func test_asks_once_then_it_is_an_intrusion() -> void:
	var pina := _mind("pina")
	assert_eq(ThresholdRules.step(pina, P, true, -1.0, 100.0), S.ASK)
	assert_eq(ThresholdRules.step(pina, P, false, -1.0, 100.0), S.NONE, "se non se ne accorge non chiede")
	assert_eq(ThresholdRules.step(pina, P, true, 100.0, 100.01), S.NONE, "il tempo di tornare giù")
	assert_eq(ThresholdRules.step(pina, P, true, 100.0, 100.2), S.INTRUSION, "sale lo stesso")
	assert_eq(ThresholdRules.step(pina, P, true, 100.0, 102.0), S.ASK, "ore dopo richiede")


func test_guests_and_friends_pass() -> void:
	var pina := _mind("pina")
	VisitRules.invite(pina, P, 100.0)
	assert_eq(ThresholdRules.step(pina, P, true, -1.0, 100.5), S.NONE, "l'ha fatto salire lei")
	assert_eq(ThresholdRules.step(pina, P, true, -1.0, 110.0), S.ASK, "l'invito è scaduto")
	pina.relationship_with(P).trust = 80.0
	assert_eq(ThresholdRules.step(pina, P, true, -1.0, 110.0), S.NONE, "di lui si fida")


func test_hostile_host_does_not_ask() -> void:
	var pina := _mind("pina")
	Hostility.raise(pina.relationship_with(P), Hostility.Level.HOSTILE)
	assert_eq(ThresholdRules.step(pina, P, true, -1.0, 100.0), S.INTRUSION)


# --- il dialogo ------------------------------------------------------------

func test_dialogue_opens_with_the_question() -> void:
	var s := _start(_mind("pina"))
	assert_eq(s.last_situation, &"soglia_chiede")
	assert_true(s.npc_line != "", "dice qualcosa")
	var rows := s.options()
	assert_eq(rows.size(), 6, "solo le risposte alla domanda")
	for o in rows:
		assert_eq(o.kind, DialogueOption.Kind.THRESHOLD)


func test_backing_off_costs_nothing_and_talk_goes_on() -> void:
	var pina := _mind("pina")
	var s := _start(pina)
	var trust := pina.trust_for(P)
	s.choose_option(_row(s, ThresholdTalk.Move.BACK_OFF), ctx, rng)
	assert_eq(s.last_situation, &"soglia_scusa")
	assert_false(s.over)
	assert_true(pina.trust_for(P) >= trust)
	assert_true(_row(s, ThresholdTalk.Move.ASK) == null, "risposto: si torna al menu normale")
	assert_true(s.options().size() > 0)


func test_asking_shows_a_percentage_and_can_make_you_a_guest() -> void:
	var pina := _mind("pina")
	pina.relationship_with(P).trust = 55.0
	pina.relationship_with(P).affection = 60.0
	var s := _start(pina)
	var rows := s.options()
	Persuasion.annotate(rows, s, ctx)
	var ask := _row(s, ThresholdTalk.Move.ASK)
	for o in rows:
		if o.move == ThresholdTalk.Move.ASK:
			assert_true(o.chance >= 0, "la riga mostra la percentuale")
	var chance := Persuasion.enter_chance(pina, ctx.hour)
	var yes := Persuasion.grants(chance, pina.npc_id, ctx)
	s.choose_option(ask, ctx, rng)
	assert_eq(VisitRules.is_guest(pina, P, ctx.total_hours()), yes)
	assert_eq(s.last_situation, &"soglia_permesso" if yes else &"soglia_rifiuta")


func test_refused_when_she_is_wary() -> void:
	var pina := _mind("pina")
	Hostility.raise(pina.relationship_with(P), Hostility.Level.WARNING)
	var s := _start(pina)
	assert_eq(s.last_situation, &"soglia_chiede_dura")
	s.choose_option(_row(s, ThresholdTalk.Move.ASK), ctx, rng)
	assert_eq(s.last_situation, &"soglia_rifiuta")
	assert_false(VisitRules.is_guest(pina, P, ctx.total_hours()))


func test_defying_ends_the_talk_and_makes_her_wary() -> void:
	var pina := _mind("pina")
	var s := _start(pina)
	s.choose_option(_row(s, ThresholdTalk.Move.DEFY), ctx, rng)
	assert_true(s.over)
	assert_true(pina.hostility_toward(P) != Hostility.Level.NONE)
	assert_true(pina.relationship_with(P).has_tag(&"refused_at_door"), "se poi sale è peggio")


func test_excuse_shows_a_deceive_percentage() -> void:
	var pina := _mind("pina")
	var s := _start(pina)
	var rows := s.options()
	Persuasion.annotate(rows, s, ctx)
	for o in rows:
		if o.move == ThresholdTalk.Move.EXCUSE:
			assert_true(o.chance >= 0, "la scusa mostra la percentuale")
			assert_eq(o.chance_kind, Persuasion.Kind.DECEIVE)
			assert_true(ThresholdTalk.EXCUSES.has(o.label))


func test_excuse_believed_or_caught_follows_the_percentage() -> void:
	var pina := _mind("pina")
	var s := _start(pina)
	var chance := ThresholdTalk.excuse_chance(pina)
	var believed := Persuasion.passes(chance, pina.npc_id, Persuasion.Kind.DECEIVE, ctx)
	var before := pina.relationship_with(P).suspicion
	s.choose_option(_row(s, ThresholdTalk.Move.EXCUSE), ctx, rng)
	assert_eq(s.last_situation, &"soglia_scusa_creduta" if believed else &"soglia_scusa_smascherata")
	assert_eq(pina.relationship_with(P).suspicion > before, not believed, "smascherata = sospetto")
	assert_false(s.over, "torna giù: si può continuare a parlare")


func test_second_excuse_is_harder_to_swallow() -> void:
	var pina := _mind("pina")
	var first := ThresholdTalk.excuse_chance(pina)
	var label := ThresholdTalk.excuse_label(pina)
	pina.relationship_with(P).add_tag(&"threshold_excuse")
	assert_true(ThresholdTalk.excuse_chance(pina) < first)
	assert_true(ThresholdTalk.excuse_label(pina) != label, "un'altra scusa")


func test_ignoring_her_closes_and_makes_climbing_an_intrusion_at_once() -> void:
	var pina := _mind("pina")
	var s := _start(pina)
	var trust := pina.trust_for(P)
	s.choose_option(_row(s, ThresholdTalk.Move.IGNORE), ctx, rng)
	assert_true(s.over)
	assert_eq(s.last_situation, &"soglia_ignorata")
	assert_true(pina.trust_for(P) < trust)
	assert_eq(ThresholdRules.step(pina, P, true, 100.0, 100.001), S.INTRUSION, "niente tempo per tornare giù")


func test_escape_key_counts_as_ignoring() -> void:
	var pina := _mind("pina")
	var s := _start(pina)
	assert_true(CallOut.pending(s), "aspetta una risposta")
	assert_eq(CallOut.walked_off(s, ctx), &"soglia_ignorata")
	assert_false(CallOut.pending(s))
	assert_true(pina.relationship_with(P).has_tag(&"threshold_ignored"))
	assert_eq(CallOut.walked_off(s, ctx), &"", "una volta sola")


func test_all_fallback_lines_are_well_formed() -> void:
	for id: StringName in ThresholdRules.LINES:
		var text: String = ThresholdRules.LINES[id]
		assert_eq(text.count("[["), text.count("]]"), String(id))
		assert_eq(text.count("<<"), text.count(">>"), String(id))
