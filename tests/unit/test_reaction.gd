extends TestCase
## Le reazioni (sim/character/reaction*.gd): cosa prova un abitante dopo
## un'interazione e cosa mostra nella nuvoletta (chi maschera mostra altro).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")

var ctx: WorldContext


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 10.0


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	return m


func _start(m: NpcMind) -> DialogueSession:
	return DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, ctx.rng, {})


func _choice(s: DialogueSession, id: StringName) -> DialogueOption:
	for c in s.available_choices():
		if c.id == id:
			var o := DialogueOption.make(DialogueOption.Kind.CHOICE, c.text)
			o.choice = c
			return o
	return null


func test_felt_follows_what_changed() -> void:
	var calm := {"affection": 0.0, "trust": 0.0, "suspicion": 0.0, "hostility": 0}
	var K := Reaction.Kind
	assert_eq(ReactionRules.felt_from(calm, calm), K.NONE)
	assert_eq(ReactionRules.felt_from(calm, {"affection": 1.0, "trust": 0.0, "suspicion": 0.0, "hostility": 0}), K.LIKE)
	assert_eq(ReactionRules.felt_from(calm, {"affection": -8.0, "trust": -3.0, "suspicion": 0.0, "hostility": 0}), K.ANGER)
	assert_eq(ReactionRules.felt_from(calm, {"affection": 0.0, "trust": 0.0, "suspicion": 10.0, "hostility": 0}), K.ALARM)
	assert_eq(ReactionRules.felt_from(calm, {"affection": 0.0, "trust": -2.0, "suspicion": 0.0, "hostility": 0}), K.TRUST_DOWN)
	assert_eq(ReactionRules.felt_from(calm, {"affection": 0.0, "trust": 2.0, "suspicion": 0.0, "hostility": 0}), K.TRUST_UP)
	assert_eq(ReactionRules.felt_from(calm, calm, true), K.ALARM, "chi mente è in allarme")


func test_maskers_show_what_suits_them_proud_hide_hurt() -> void:
	var K := Reaction.Kind
	var rosa := _mind("rosa").personality
	var ernesto := _mind("ernesto").personality
	var giulia := _mind("giulia").personality
	assert_eq(ReactionRules.shown_for(rosa, K.ALARM), K.LIKE, "Rosa, calcolatrice, in allarme sorride")
	assert_eq(ReactionRules.shown_for(rosa, K.ANGER), K.NONE)
	assert_eq(ReactionRules.shown_for(ernesto, K.ANGER), K.NONE, "Ernesto, orgoglioso, fa finta di niente")
	assert_eq(ReactionRules.shown_for(ernesto, K.LIKE), K.LIKE)
	assert_eq(ReactionRules.shown_for(giulia, K.ANGER), K.ANGER, "Giulia mostra quello che prova")
	assert_eq(ReactionRules.shown_for(giulia, K.ALARM), K.ALARM)


func test_insult_in_dialogue_makes_a_reaction() -> void:
	var m := _mind("giulia")
	var s := _start(m)
	var serial := m.reaction.serial if m.reaction != null else 0
	s.choose_option(_choice(s, &"insulto"), ctx, ctx.rng)
	assert_not_null(m.reaction)
	assert_true(m.reaction.serial > serial, "una reazione nuova")
	assert_eq(m.reaction.felt, Reaction.Kind.ANGER)
	assert_eq(m.reaction.shown, Reaction.Kind.ANGER)
	assert_eq(m.reaction.toward, AgentState.PLAYER_ID)
	var e := _mind("ernesto")
	var s2 := _start(e)
	s2.choose_option(_choice(s2, &"insulto"), ctx, ctx.rng)
	assert_eq(e.reaction.felt, Reaction.Kind.ANGER)
	assert_true(e.reaction.is_masked(), "Ernesto non lo dà a vedere: lo tradisce la faccia")


func test_a_greeting_is_liked() -> void:
	var m := _mind("rosa")
	_start(m)
	assert_not_null(m.reaction)
	assert_eq(m.reaction.shown, Reaction.Kind.LIKE)


func test_a_liar_feels_alarm_and_shows_calm() -> void:
	var t := DialogueTopic.new()
	t.id = &"prova"
	t.question = "E la posta?"
	t.answer_surface = "La posta arriva."
	t.answer_truth = "La apro, la posta."
	t.min_rapport_half = -100.0
	t.min_rapport_truth = -100.0
	t.lie = "La posta è sacra."
	var lied := false
	for i in 30:
		var m := _mind("rosa")
		m.personality.morality = 0.0  # mente quasi sempre
		var s := _start(m)
		var o := DialogueOption.make(DialogueOption.Kind.TOPIC, t.question)
		o.topic = t
		s.choose_option(o, ctx, ctx.rng)
		if s.npc_line.contains("sacra"):
			lied = true
			assert_eq(m.reaction.felt, Reaction.Kind.ALARM, "dentro è in allarme")
			assert_eq(m.reaction.shown, Reaction.Kind.LIKE, "fuori sorride")
			break
	assert_true(lied, "in trenta prove almeno una bugia")


func test_watch_reacts_when_hostility_rises_once() -> void:
	var m := _mind("giulia")
	ReactionRules.watch(m, 1.0)
	assert_true(m.reaction == null or m.reaction.felt != Reaction.Kind.ANGER)
	m.relationship_with(AgentState.PLAYER_ID).hostility = Hostility.Level.WARNING
	ReactionRules.watch(m, 1.1)
	assert_eq(m.reaction.felt, Reaction.Kind.ANGER)
	var serial := m.reaction.serial
	ReactionRules.watch(m, 1.2)
	assert_eq(m.reaction.serial, serial, "non si ripete a ogni tick")


func test_watch_uses_severity_not_enum_order() -> void:
	# FLEEING viene dopo HOSTILE nell'enum ma non è più grave: da ostile a in fuga è
	# paura (allarme), non più rabbia; da in fuga ad aggredire è rabbia.
	var m := _mind("giulia")
	var rel := m.relationship_with(AgentState.PLAYER_ID)
	rel.hostility = Hostility.Level.HOSTILE
	ReactionRules.watch(m, 1.0)
	var serial := m.reaction.serial
	rel.hostility = Hostility.Level.FLEEING
	ReactionRules.watch(m, 1.1)
	assert_eq(m.reaction.felt, Reaction.Kind.ALARM, "chi da ostile si mette a scappare si spaventa")
	assert_true(m.reaction.serial > serial)
	serial = m.reaction.serial
	ReactionRules.watch(m, 1.15)
	assert_eq(m.reaction.serial, serial, "mentre scappa non si ripete")
	rel.hostility = Hostility.Level.ATTACKING
	ReactionRules.watch(m, 1.2)
	assert_eq(m.reaction.felt, Reaction.Kind.ANGER)
	assert_true(m.reaction.serial > serial)


func test_bubble_draws_every_kind() -> void:
	for k: Reaction.Kind in ReactionBubble.COLORS:
		var img := ReactionBubble.draw(k)
		assert_eq(img.get_width(), ReactionBubble.W)


func test_fright_is_never_a_heart() -> void:
	# Don Livio (ambiguo) colpito con l'ascia mostrava il cuore: lo spavento del corpo
	# non si copre con il sorriso di comodo.
	var m := _mind("rosa")
	assert_eq(ReactionRules.shown_for(m.personality, Reaction.Kind.ALARM), Reaction.Kind.LIKE, "a parole sorride ancora")
	var r := ReactionRules.fright(m, AgentState.PLAYER_ID, 1.0)
	assert_eq(r.shown, Reaction.Kind.ALARM)
	assert_false(r.is_masked())
	# Chi da tranquillo si mette a scappare dal giocatore: allarme vero anche in nuvoletta.
	var livio := _mind("don_livio")
	assert_true(CharacterTraits.masks_feelings(livio.personality))
	livio.relationship_with(AgentState.PLAYER_ID).hostility = Hostility.Level.FLEEING
	ReactionRules.watch(livio, 2.0)
	assert_eq(livio.reaction.shown, Reaction.Kind.ALARM)


func test_save_round_trip() -> void:
	var m := _mind("rosa")
	var r := ReactionRules.react(m, Reaction.Kind.ALARM, AgentState.PLAYER_ID, 12.5)
	var back := Reaction.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(back.to_dict(), r.to_dict())
	assert_true(back.is_masked())
