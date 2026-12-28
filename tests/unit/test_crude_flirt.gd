extends TestCase
## Parole grosse e parole dolci scritte a mano (CrudeTalk, FlirtTalk): il mini-modello
## le riconosce, ognuno le prende secondo il carattere, e fare il filo a qualcuno
## passa dalle stesse regole dei legami tra abitanti (Bonds).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const MODEL: PhraseModel = preload("res://data/dialogue/modello_frasi.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}

var ctx: WorldContext
var player: AgentState
var rng: RandomNumberGenerator
var reader: ModelReader


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 15.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	for id: StringName in [&"piazzetta", &"osteria"]:
		ctx.places[id] = PlaceInfo.new()
	ctx.player_place = &"piazzetta"
	reader = ModelReader.new(MODEL)


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	_free(m)
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _start(m: NpcMind) -> DialogueSession:
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES)
	s.player_inventory = player.inventory
	s.reader = reader
	return s


func _act(text: String) -> StringName:
	var lex := PhraseReader.Lexicon.new()
	lex.names = NAMES
	lex.listener = &"giulia"
	return reader.read(text, lex).act


## Intesa già decisa, così il test non dipende dal tiro.
func _chemistry(m: NpcMind, value: float) -> Relationship:
	var rel := m.relationship_with(ME)
	rel.chemistry = value
	return rel


func test_model_tells_swearing_insults_and_flirting_apart() -> void:
	for text: String in ["porca miseria che freddo", "che palle", "ma che cazzo succede", "merda"]:
		assert_eq(_act(text), PhraseActs.SWEAR, text)
	for text: String in ["sei uno stronzo", "vaffanculo", "brutto coglione", "sei un idiota"]:
		assert_eq(_act(text), PhraseActs.INSULT, text)
	for text: String in ["sei bellissima", "mi piaci tanto", "usciamo insieme stasera", "hai degli occhi stupendi", "ti amo"]:
		assert_eq(_act(text), PhraseActs.FLIRT, text)
	assert_eq(_act("che bella casa"), PhraseActs.PRAISE, "un complimento resta un complimento")
	assert_eq(_act("come va"), PhraseActs.HOW_ARE_YOU)


func test_keywords_alone_catch_the_obvious_ones() -> void:
	var plain := KeywordReader.new()
	var lex := PhraseReader.Lexicon.new()
	assert_eq(plain.read("vaffanculo", lex).act, PhraseActs.INSULT)
	assert_eq(plain.read("porca miseria", lex).act, PhraseActs.SWEAR)
	assert_eq(plain.read("mi piaci", lex).act, PhraseActs.FLIRT)


func test_swearing_offends_the_priest_and_twice_ends_the_talk() -> void:
	var livio := _mind("don_livio")
	var before := livio.affection_for(ME)
	var s := _start(livio)
	s.say_text("porca miseria che freddo", ctx, rng)
	assert_eq(s.last_situation, &"parolaccia_offeso")
	assert_true(livio.affection_for(ME) < before)
	assert_false(s.over)
	s.say_text("che palle", ctx, rng)
	assert_eq(s.last_situation, &"parolaccia_basta")
	assert_true(s.over)


func test_swearing_amuses_the_gruff_and_leaves_others_cold() -> void:
	var ernesto := _mind("ernesto")
	var s := _start(ernesto)
	s.say_text("porca miseria che freddo", ctx, rng)
	assert_eq(s.last_situation, &"parolaccia_ride")
	assert_false(s.over)
	var giulia := _mind("giulia")
	var s2 := _start(giulia)
	var before := giulia.affection_for(ME)
	s2.say_text("che palle", ctx, rng)
	assert_eq(s2.last_situation, &"parolaccia_niente")
	assert_eq(giulia.affection_for(ME), before)


func test_heavy_insult_costs_more_than_a_plain_one_and_is_remembered() -> void:
	var plain := _mind("rosa")
	var a := _start(plain)
	a.say_text("sei un idiota", ctx, rng)
	var heavy := _mind("rosa")
	var b := _start(heavy)
	b.say_text("sei uno stronzo", ctx, rng)
	assert_true(String(b.last_situation).begins_with("insulto_pesante_"), String(b.last_situation))
	assert_true(b.over)
	assert_true(heavy.affection_for(ME) < plain.affection_for(ME))
	var told := false
	for m in b.pending_facts:
		told = told or m.verb == CrudeTalk.VERB_CURSED
	assert_true(told, "e lo racconterà")
	assert_true(MemoryText.VERBS.has(CrudeTalk.VERB_CURSED) and MindMemory.JUDGED.has(CrudeTalk.VERB_CURSED))


func test_heavy_insult_the_fierce_throws_you_out() -> void:
	var ernesto := _mind("ernesto")
	ernesto.personality.impulsivity = CrudeTalk.SWING_IMPULSIVITY - 1.0
	ernesto.personality.trust = 10.0
	var s := _start(ernesto)
	s.say_text("vaffanculo", ctx, rng)
	assert_eq(s.last_situation, &"insulto_pesante_caccia")
	assert_eq(ernesto.hostility_toward(ME), Hostility.Level.WARNING)


## Richiesta dell'utente del 15/12/2026: insultato pesante, chi ha fegato e la mano
## lesta ti mena (Hostility ATTACKING, lo fa NpcFight). I bambini mai.
func test_heavy_insult_makes_the_hot_headed_swing() -> void:
	var ernesto := _mind("ernesto")
	ernesto.personality.impulsivity = 90.0
	ernesto.personality.trust = 10.0
	assert_true(CrudeTalk.swings(ernesto))
	var s := _start(ernesto)
	s.view = DialogueSession.View.PRESS
	var insult: Array = PressTalk.options(s).filter(func(o: DialogueOption) -> bool: return o.act == PhraseActs.INSULT)
	assert_eq(insult.size(), 1, "la riga \"Insulta\" in Cambia registro")
	s.choose_option(insult[0], ctx, rng)
	assert_eq(s.last_situation, &"insulto_pesante_mena")
	assert_eq(ernesto.hostility_toward(ME), Hostility.Level.ATTACKING)
	var kid := _mind("nino")
	kid.personality.impulsivity = 100.0
	assert_false(CrudeTalk.swings(kid), "un bambino non mena")


func test_flirt_with_spark_warms_once_a_day() -> void:
	var giulia := _mind("giulia")
	var rel := _chemistry(giulia, 0.9)
	var s := _start(giulia)
	s.say_text("sei bellissima", ctx, rng)
	assert_eq(s.last_situation, &"flirt_gradito")
	var after_one := rel.attraction
	assert_true(after_one > 0.0)
	assert_eq(giulia.reaction.felt, Reaction.Kind.LIKE)
	s.say_text("mi piaci tanto", ctx, rng)
	assert_eq(rel.attraction, after_one, "ripeterlo non conta di nuovo")
	s.say_text("ti amo", ctx, rng)
	assert_eq(s.last_situation, &"flirt_troppo")
	s.say_text("usciamo insieme stasera", ctx, rng)
	assert_eq(s.last_situation, &"flirt_basta")
	assert_true(s.over)


func test_flirt_makes_the_shy_blush() -> void:
	var ernesto := _mind("ernesto")
	_chemistry(ernesto, 0.9)
	var s := _start(ernesto)
	s.say_text("mi piaci tanto", ctx, rng)
	assert_eq(s.last_situation, &"flirt_arrossisce")


func test_flirt_without_spark_changes_nothing() -> void:
	var rosa := _mind("rosa")
	var rel := _chemistry(rosa, 0.05)
	var s := _start(rosa)
	s.say_text("sei bellissima", ctx, rng)
	assert_eq(s.last_situation, &"flirt_ride")
	assert_eq(rel.attraction, 0.0)
	var ottavio := _mind("ottavio")
	_chemistry(ottavio, 0.05)
	var s2 := _start(ottavio)
	s2.say_text("sei bellissimo", ctx, rng)
	assert_eq(s2.last_situation, &"flirt_imbarazzo")


func test_flirt_with_someone_taken_or_who_cannot_stand_you() -> void:
	var rosa := _mind("rosa")
	rosa.relationship_with(&"ernesto").add_tag(Bonds.TAG_COUPLE)
	var rel := _chemistry(rosa, 0.9)
	var s := _start(rosa)
	var line := s.say_text("mi piaci tanto", ctx, rng)
	assert_true(line)
	assert_eq(s.last_situation, &"flirt_impegnato")
	assert_true(s.npc_line.contains("Ernesto"), s.npc_line)
	assert_eq(rel.attraction, 0.0)
	var unwelcome := false
	for m in s.pending_facts:
		unwelcome = unwelcome or (m.verb == FlirtTalk.VERB and m.emotional_weight < 0.0)
	assert_true(unwelcome)
	var giulia := _mind("giulia")
	_chemistry(giulia, 0.9)
	giulia.relationship_with(ME).adjust_lasting(-60.0, -20.0)
	var s2 := _start(giulia)
	s2.say_text("sei bellissima", ctx, rng)
	assert_eq(s2.last_situation, &"flirt_gelo")


func test_a_crush_on_the_player_becomes_an_invitation() -> void:
	var giulia := _mind("giulia")
	var rel := _chemistry(giulia, 0.9)
	rel.attraction = Bonds.CRUSH + 10.0
	rel.adjust_lasting(20.0, 10.0)
	SocialIntentions.update(giulia, ctx)
	var held := giulia.intentions.toward(ME)
	assert_true(held != null and held.kind == Intention.COURT)
	assert_true(IntentTalk.wants_to_approach(giulia, &"piazzetta", &"piazzetta", ctx.total_hours()))
	var s := _start(giulia)
	assert_true(s.pending_invite >= 0.0)
	assert_eq(s.invite_kind, Intention.COURT)
	var before := rel.attraction
	IntentTalk.answer_invite(s, false, ctx, rng)
	assert_true(rel.attraction < before, "un no a chi ci sperava brucia")


func test_an_evening_with_the_player_counts_for_the_bond() -> void:
	var giulia := _mind("giulia")
	var rel := _chemistry(giulia, 0.9)
	var entry := {"done": 1.0, "duration": 1.0, "met": true, "day": 3}
	SocialIntentions.after_date_with_player(giulia, entry, ctx.total_hours(), rng)
	assert_true(rel.attraction > 0.0)
	assert_eq(rel.evenings, 1)


func test_every_line_has_a_fallback_in_the_right_form() -> void:
	for table: Dictionary in [CrudeTalk.LINES, FlirtTalk.LINES]:
		for id: StringName in table:
			assert_true(String(table[id]) != "", String(id))
	assert_true(MemoryText.VERBS.has(FlirtTalk.VERB) and MindMemory.JUDGED.has(FlirtTalk.VERB))
	for act: StringName in [PhraseActs.SWEAR, PhraseActs.FLIRT]:
		assert_true(Claim.ACT_WORDS.has(act) and MODEL.acts.has(String(act)))


## Qui si provano i legami tra persone libere: niente famiglia né coppie di partenza
## (Rosa e Gigi, Ernesto e Ines: scheda 14).
func _free(m: NpcMind) -> void:
	m.family.clear()
	for id: StringName in m.relationships:
		var rel: Relationship = m.relationships[id]
		if rel.has_tag(Bonds.TAG_COUPLE):
			rel.tags.erase(Bonds.TAG_COUPLE)
			rel.attraction = 0.0
