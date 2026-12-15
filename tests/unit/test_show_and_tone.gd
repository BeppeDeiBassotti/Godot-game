extends TestCase
## "Mostra…" (ShowItem), il tono (ToneTalk) e la fine naturale (TalkEnd): tre pezzi
## della conversazione viva, tutti decisi dai dati e dal carattere.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}

var ctx: WorldContext
var rng: RandomNumberGenerator
var player: AgentState
var knowledge: PlayerKnowledge


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	ctx.places[&"piazzetta"] = PlaceInfo.create(&"piazzetta", Vector3.ZERO)
	ctx.player_place = &"piazzetta"
	knowledge = PlayerKnowledge.new()


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	for need_id: StringName in m.agent.needs:
		(m.agent.needs[need_id] as Need).value = 80.0
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _start(m: NpcMind) -> DialogueSession:
	return DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES, null, knowledge)


## Mette nello zaino del giocatore un oggetto di `owner` (preso, non ricevuto).
func _carry(item_id: StringName, owner: StringName) -> ItemInstance:
	var item := ctx.items.create(ItemDefinition.find(item_id), owner)
	Inventory.transfer(item, null, player.inventory, ME, 0.0)
	player.hotbar.remove(item)  # nello zaino, non alla cintura: non si vede
	return item


func _show(s: DialogueSession, item: ItemInstance) -> void:
	var o := DialogueOption.make(DialogueOption.Kind.SHOW, "")
	o.item = item
	s.choose_option(o, ctx, rng)


# --- Mostra… ----------------------------------------------------------------------

func test_only_special_things_can_be_shown() -> void:
	_carry(&"mela", &"")
	_carry(&"rotolo_banconote", &"")
	var photo := _carry(&"foto_nonno", ME)
	var hers := _carry(&"coltello", &"rosa")
	var s := _start(_mind("rosa"))
	var shown := ShowItem.showable(s)
	assert_true(shown.has(photo), "un ricordo si mostra a chiunque")
	assert_true(shown.has(hers), "e la roba sua pure")
	assert_eq(shown.size(), 2, "mele e soldi no")
	assert_true(s.options().any(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.OPEN_SHOW))


func test_clue_shakes_the_owner_of_the_secret() -> void:
	var giulia := _mind("giulia")
	var letter := _carry(&"lettera_licenziamento", ME)
	var sec := giulia.secret(&"promozione_finta")
	assert_almost(SecretRules.strength(knowledge, sec), 0.0)
	var s := _start(giulia)
	_show(s, letter)
	assert_true([&"mostra_prova_turbato", &"mostra_prova_nega"].has(s.last_situation), String(s.last_situation))
	var after := SecretRules.strength(knowledge, sec)
	assert_true(after > 0.0, "per il giocatore è un indizio in più")
	assert_eq(SecretRules.level(knowledge, sec), SecretRules.Level.SUSPECT)
	assert_true(s.suspicion() >= ShowItem.CLUE_SUSPICION)
	assert_true(knowledge.knows(&"mostrato_lettera_licenziamento_giulia"), "gli argomenti scritti possono chiederlo")
	assert_false(knowledge.knows(&"prova_promozione_finta"))
	assert_eq(giulia.reaction.felt, Reaction.Kind.ALARM)
	assert_false(ShowItem.showable(s).has(letter), "una volta per conversazione")
	# la seconda volta il segreto non si scopre di nuovo; con abbastanza intesa cede
	giulia.relationship_with(ME).adjust_lasting(80.0, 80.0)
	s = _start(giulia)
	_show(s, letter)
	assert_eq(s.last_situation, &"mostra_prova_cede")
	assert_almost(SecretRules.strength(knowledge, sec), after, 0.001, "lo stesso indizio non conta due volte")
	assert_true(knowledge.knows(&"prova_promozione_finta"))


func test_showing_his_own_thing_starts_the_challenge() -> void:
	var rosa := _mind("rosa")
	var knife := _carry(&"coltello", &"rosa")
	var s := _start(rosa)
	assert_true(s.challenge.is_empty(), "nello zaino non l'aveva vista")
	_show(s, knife)
	assert_eq(s.last_situation, &"sfida_chiede_mio")
	assert_false(s.challenge.is_empty())
	assert_true(s.options()[0].kind == DialogueOption.Kind.CHALLENGE)


func test_gift_and_stranger_things() -> void:
	var rosa := _mind("rosa")
	var gift := ctx.items.create(ItemDefinition.find(&"coltello"), &"rosa")
	Inventory.transfer(gift, null, rosa.agent.inventory, &"rosa", 0.0)
	Inventory.transfer(gift, rosa.agent.inventory, player.inventory, &"rosa", 1.0)
	player.hotbar.remove(gift)
	var s := _start(rosa)
	_show(s, gift)
	assert_eq(s.last_situation, &"mostra_regalo")
	var photo := _carry(&"foto_nonno", ME)
	rosa.personality.curiosity = 80.0
	_show(s, photo)
	assert_eq(s.last_situation, &"mostra_curioso")
	rosa.personality.curiosity = 20.0
	s = _start(rosa)
	_show(s, photo)
	assert_eq(s.last_situation, &"mostra_niente")


# --- Tono -------------------------------------------------------------------------

func test_tone_depends_on_character() -> void:
	var ernesto := _mind("ernesto")
	var rosa := _mind("rosa")
	ernesto.personality.traits = [&"burbero", &"taciturno"]
	rosa.personality.traits = [&"caloroso"]
	rosa.personality.sociability = 80.0
	ernesto.personality.sociability = 25.0
	assert_true(ToneTalk.taste(rosa, ToneTalk.JOKE) > ToneTalk.taste(ernesto, ToneTalk.JOKE) + 0.3, "la battuta piace a chi è caloroso")
	assert_true(ToneTalk.taste(ernesto, ToneTalk.BLUNT) > ToneTalk.taste(rosa, ToneTalk.BLUNT) + 0.3, "parlare chiaro piace al burbero")
	ernesto.relationship_with(ME).add_suspicion(40.0)
	assert_true(ToneTalk.taste(ernesto, ToneTalk.KIND) < ToneTalk.taste(rosa, ToneTalk.KIND), "chi sospetta fiuta la lusinga")


func test_tone_lands_well_or_badly_once_per_talk() -> void:
	var rosa := _mind("rosa")
	rosa.personality.traits = [&"caloroso"]
	rosa.personality.sociability = 100.0
	rosa.relationship_with(ME).adjust_lasting(60.0, 0.0)
	var s := _start(rosa)
	assert_eq(ToneTalk.options(s).size(), 3)
	rosa.last_player_affection_gain = -1.0
	var before := rosa.affection_for(ME)
	ToneTalk.use(s, ToneTalk.JOKE, ctx, rng)
	assert_eq(s.last_situation, &"tono_scherzo_bene")
	assert_true(rosa.affection_for(ME) > before)
	assert_eq(ToneTalk.options(s).size(), 2, "la stessa carta non si gioca due volte")
	var ernesto := _mind("ernesto")
	ernesto.personality.traits = [&"burbero", &"orgoglioso", &"taciturno"]
	ernesto.personality.sociability = 0.0
	ernesto.personality.impulsivity = 0.0
	ernesto.satisfaction = 20.0
	ernesto.relationship_with(ME).adjust_lasting(-40.0, 0.0)
	s = _start(ernesto)
	before = ernesto.affection_for(ME)
	ToneTalk.use(s, ToneTalk.JOKE, ctx, rng)
	assert_eq(s.last_situation, &"tono_scherzo_male")
	assert_true(ernesto.affection_for(ME) < before)


# --- Fine naturale ----------------------------------------------------------------

func test_important_commitment_cuts_the_talk_short() -> void:
	var giulia := _mind("giulia")
	giulia.agenda.add(&"messa", "La messa", [&"x"], ctx.total_hours() - 0.1, 1.0, 0.9)
	var s := _start(giulia)
	assert_true(TalkEnd.reason(s, ctx).is_empty(), "qualche battuta la concede")
	var place := DialogueOption.make(DialogueOption.Kind.PLACE, "")
	place.place = &"piazzetta"
	for i in TalkEnd.HURRIED_TURNS:
		assert_false(s.over)
		s.choose_option(place, ctx, rng)
	assert_true(s.over, "poi va all'impegno")
	assert_eq(s.last_situation, &"fine_impegno")
	assert_true(s.npc_line.contains("la messa"), s.npc_line)


func test_at_the_counter_never_in_a_hurry() -> void:
	var pina := _mind("pina")
	pina.agenda.add(&"negozio", "Il negozio", [&"x"], ctx.total_hours() - 0.1, 8.0, 0.9)
	(pina.agent.needs[&"fame"] as Need).value = 5.0
	var s := _start(pina)
	s.at_counter = true  # al lavoro dietro il banco
	s.turns = TalkEnd.LONG_TURNS + 20
	assert_true(TalkEnd.reason(s, ctx).is_empty(), "al banco non taglia corto: il suo lavoro è servire")
	pina.hurry = {"volte": 5.0, "fino": ctx.total_hours() + 4.0}
	assert_eq(Hurry.opening(s, ctx, rng), "", "e non manda via chi torna a comprare")
	assert_false(s.over)
	assert_true(TalkGate.check(pina, ctx.total_hours(), true, true).is_empty(), "al banco non tira dritto")
	assert_false(TalkGate.check(pina, ctx.total_hours(), true, false).is_empty(), "fuori dal banco con fretta sì")


func test_minor_commitment_does_not() -> void:
	var giulia := _mind("giulia")
	giulia.agenda.add(&"giro", "Un giro", [&"x"], ctx.total_hours() - 0.1, 1.0, 0.3)
	var s := _start(giulia)
	s.turns = TalkEnd.HURRIED_TURNS + 2
	assert_true(TalkEnd.reason(s, ctx).is_empty())
	(giulia.agent.needs[&"fame"] as Need).value = 5.0
	assert_eq(TalkEnd.reason(s, ctx)["situation"], &"fine_bisogno")


func test_everyone_tires_and_friends_last_longer() -> void:
	var ernesto := _mind("ernesto")
	ernesto.personality.traits = [&"riservato"]
	var s := _start(ernesto)
	s.turns = TalkEnd.RESERVED_TURNS
	assert_eq(TalkEnd.reason(s, ctx)["situation"], &"fine_stanco")
	ernesto.relationship_with(ME).adjust_lasting(80.0, 0.0)
	assert_true(TalkEnd.reason(s, ctx).is_empty(), "con un amico resta di più")


func test_goodbye_row_survives_a_long_list() -> void:
	var s := _start(_mind("rosa"))
	var rows := s.options()
	assert_true(rows.size() <= DialogueSession.MAX_ROWS)
	assert_true(rows[rows.size() - 1].kind == DialogueOption.Kind.CHOICE and rows[rows.size() - 1].choice.ends_dialogue, "si può sempre salutare")
