class_name PlayerTalk
extends RefCounted
## Cosa succede quando il giocatore attacca discorso con un NPC: si sceglie la
## situazione, poi una frase dal frasario, e si aggiornano relazione e memoria.
## È la prima battuta del dialogo (DialogueSession.start()).
## Logica pura: la chiamano DialogueSession e i test.

## Ore di gioco dopo cui l'NPC saluta di nuovo invece di continuare a chiacchierare.
const GREET_AGAIN_AFTER_HOURS := 2.0
## Sotto questo valore un bisogno può diventare argomento di lamentela.
const COMPLAINT_THRESHOLD := 35.0
## Quante frasi recenti l'NPC evita di ripetere.
const MEMORY_OF_LINES := 4
## Ore di gioco tra due aumenti di affetto dovuti alle chiacchiere (1 ora = 2,5 minuti reali).
## Così riaprire il dialogo di continuo non fa salire l'affetto all'infinito (R10).
const AFFECTION_COOLDOWN_HOURS := 1.0
## Sotto questa soddisfazione le chiacchiere non fanno crescere l'affetto.
const MIN_MOOD_FOR_AFFECTION := 30.0


## La prima battuta dell'NPC. Restituisce [testo, situazione].
static func open(mind: NpcMind, ctx: WorldContext, books: Array[PhraseBook], rng: RandomNumberGenerator) -> Array:
	var now := ctx.total_hours()
	var situation := &"chiacchiera"
	var about_need: StringName = &""
	if is_busy(mind):
		situation = &"occupato"
	elif mind.last_player_talk < 0.0 or now - mind.last_player_talk > GREET_AGAIN_AFTER_HOURS:
		situation = &"saluto"
	else:
		var low := mind.lowest_need()
		if low != null and low.value < COMPLAINT_THRESHOLD and rng.randf() < 0.5:
			situation = &"lamentela"
			about_need = low.id

	var text := say(books, situation, mind, ctx, rng, about_need)
	if text == "" and situation == &"lamentela":
		situation = &"chiacchiera"
		text = say(books, situation, mind, ctx, rng)
	if text == "":
		text = "..."
	if situation != &"occupato":
		mind.last_player_talk = now
		gain_affection(mind, 1.0 if situation == &"chiacchiera" else 0.5, now)
	return [text, situation]


## Come open(), ma restituisce solo il testo (la vecchia interazione con E).
static func respond(mind: NpcMind, ctx: WorldContext, books: Array[PhraseBook], rng: RandomNumberGenerator) -> String:
	return open(mind, ctx, books, rng)[0]


## Un NPC che sta facendo un'azione non interrompibile (dormire) non parla.
static func is_busy(mind: NpcMind) -> bool:
	return mind.current != null and not mind.current.interruptible


## Sceglie una frase della situazione, la ricorda tra le recenti e riempie i
## segnaposto. Restituisce "" se il frasario non ha niente di adatto.
## Il testo passa dalla voce dell'abitante (LineGrammar) prima dei segnaposto.
static func say(books: Array[PhraseBook], situation: StringName, mind: NpcMind, ctx: WorldContext, rng: RandomNumberGenerator, about_need: StringName = &"", extra: Dictionary = {}, about_person: StringName = &"") -> String:
	var line := PhraseBook.pick(books, situation, mind, ctx.hour, rng, about_need, about_person)
	if line == null:
		return ""
	mind.recent_lines.append(PhraseBook._key(line))
	if mind.recent_lines.size() > MEMORY_OF_LINES:
		mind.recent_lines.pop_front()
	var listener: StringName = StringName(extra.get("ascolta", LineGrammar.PLAYER))
	return fill(LineGrammar.render(line.text, mind, rng, listener, line.npc_id != &""), mind, ctx.hour, extra)


## Fa crescere l'affetto verso il giocatore, al massimo una volta ogni
## AFFECTION_COOLDOWN_HOURS e solo se l'NPC è di umore decente.
## Restituisce true se l'affetto è cambiato.
static func gain_affection(mind: NpcMind, amount: float, now: float) -> bool:
	if amount <= 0.0 or mind.satisfaction < MIN_MOOD_FOR_AFFECTION:
		return false
	if mind.last_player_affection_gain >= 0.0 and now - mind.last_player_affection_gain < AFFECTION_COOLDOWN_HOURS:
		return false
	# Il caloroso si scalda in fretta, il burbero poco (CharacterTraits).
	mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(amount * CharacterTraits.chat_warmth(mind.personality), 0.0)
	mind.last_player_affection_gain = now
	return true


static func fill(text: String, mind: NpcMind, hour: float, extra: Dictionary = {}) -> String:
	var doing := mind.current.display_name.to_lower() if mind.current != null else "niente"
	var values := {
		"saluto": mind.voice.greet(greeting_for_hour(hour)) if mind.voice != null else greeting_for_hour(hour),
		"npc": mind.display_name.get_slice(" ", 0),
		"azione": doing,
	}
	values.merge(extra, true)
	return text.format(values)


static func greeting_for_hour(hour: float) -> String:
	var h := fposmod(hour, 24.0)
	if h >= 5.0 and h < 13.0:
		return "Buongiorno"
	if h >= 13.0 and h < 17.0:
		return "Buon pomeriggio"
	if h >= 17.0 and h < 23.0:
		return "Buonasera"
	return "Buonanotte"
