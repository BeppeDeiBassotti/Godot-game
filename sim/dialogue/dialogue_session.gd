class_name DialogueSession
extends RefCounted
## Una conversazione in corso tra il giocatore e un NPC, a scelta multipla:
## l'NPC dice una battuta, il giocatore sceglie una risposta tra quelle
## disponibili (DialogueMenu), l'NPC risponde, e così via finché uno dei due chiude.
##
## Logica pura (R1, R11): la finestra ui/dialogue_box.gd la usa e la mostra,
## i test la usano direttamente. I fatti da ricordare (es. un insulto) non
## vengono scritti nella memoria da qui: la UI li manda a RumorBus.report() (R6).

## Quanti ricordi più interessanti l'NPC considera quando racconta le voci.
const RUMOR_CANDIDATES := 5

var mind: NpcMind
var books: Array[PhraseBook] = []
var menu: DialogueMenu
## L'ultima battuta dell'NPC.
var npc_line: String = ""
## L'NPC era occupato (dorme) quando si è cominciato a parlare.
var busy: bool = false
var over: bool = false
## Fatti nuovi da ricordare, come Memory senza ora: chi usa la sessione li
## prende con take_facts() e li manda a RumorBus.report().
var pending_facts: Array[Memory] = []
## id -> nome da mostrare, per raccontare le voci (vedi MemoryText).
var names: Dictionary = {}
var _used: Array[StringName] = []
var _told: Array[String] = []


static func start(p_mind: NpcMind, ctx: WorldContext, p_books: Array[PhraseBook], p_menu: DialogueMenu, rng: RandomNumberGenerator, p_names: Dictionary = {}) -> DialogueSession:
	var s := DialogueSession.new()
	s.mind = p_mind
	s.books = p_books
	s.menu = p_menu
	s.names = p_names
	var opening := PlayerTalk.open(p_mind, ctx, p_books, rng)
	s.npc_line = opening[0]
	s.busy = opening[1] == &"occupato"
	s._remember(&"talked_to", 0.0)
	return s


## Le risposte che il giocatore può dare adesso, nell'ordine del menu.
func available_choices() -> Array[DialogueChoice]:
	var result: Array[DialogueChoice] = []
	if over or menu == null:
		return result
	for c in menu.choices:
		if c.once_per_conversation and _used.has(c.id):
			continue
		if c.is_available(mind, busy):
			result.append(c)
	return result


## Il giocatore sceglie `choice`: l'NPC risponde (npc_line) e la relazione cambia.
func choose(choice: DialogueChoice, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	_used.append(choice.id)
	var now := ctx.total_hours()
	if choice.affection_delta > 0.0:
		PlayerTalk.gain_affection(mind, choice.affection_delta, now)
	elif choice.affection_delta < 0.0 or choice.trust_delta != 0.0:
		mind.relationship_with(AgentState.PLAYER_ID).adjust(minf(choice.affection_delta, 0.0), choice.trust_delta)
	if choice.fact_verb != &"":
		_remember(choice.fact_verb, choice.fact_weight)

	var text := ""
	match choice.reply:
		DialogueChoice.Reply.STATO:
			var low := mind.lowest_need()
			if low != null and low.value < PlayerTalk.COMPLAINT_THRESHOLD:
				text = PlayerTalk.say(books, &"lamentela", mind, ctx, rng, low.id)
		DialogueChoice.Reply.VOCE:
			text = _tell_rumor(ctx, rng)
	if text == "":
		text = PlayerTalk.say(books, choice.reply_situation, mind, ctx, rng)
	if text == "":
		text = "..."
	mind.last_player_talk = now
	npc_line = text
	if choice.ends_dialogue:
		over = true
	return text


## Restituisce e svuota i fatti da mandare a RumorBus.report().
func take_facts() -> Array[Memory]:
	var facts := pending_facts.duplicate()
	pending_facts.clear()
	return facts


## Quanto l'NPC ha voglia di raccontare quello che sa al giocatore (0..1):
## dipende da quanto gli è simpatico e dall'umore.
func willingness_to_tell() -> float:
	var affection := mind.affection_for(AgentState.PLAYER_ID)
	return clampf(0.35 + affection / 100.0 + (mind.satisfaction - 50.0) / 200.0, 0.05, 0.95)


func _tell_rumor(ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if rng.randf() > willingness_to_tell():
		return ""
	for m in mind.memory.most_interesting(RUMOR_CANDIDATES):
		# Non racconta al giocatore le cose che il giocatore stesso ha fatto,
		# né due volte la stessa cosa nella stessa conversazione.
		if m.subject == AgentState.PLAYER_ID or _told.has(m.key()):
			continue
		_told.append(m.key())
		return PlayerTalk.say(books, &"voce", mind, ctx, rng, &"", {"voce": MemoryText.describe(m, names)})
	return ""


func _remember(verb: StringName, weight: float) -> void:
	var m := Memory.new()
	m.subject = AgentState.PLAYER_ID
	m.verb = verb
	m.object = mind.npc_id
	m.emotional_weight = weight
	pending_facts.append(m)
