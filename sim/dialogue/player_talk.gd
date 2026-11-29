class_name PlayerTalk
extends RefCounted
## Cosa succede quando il giocatore preme E su un NPC: si sceglie la
## situazione, poi una frase dal frasario, e si aggiornano relazione e memoria.
## Logica pura: la chiama actors/npc/npc.gd, i test la chiamano direttamente.

## Ore di gioco dopo cui l'NPC saluta di nuovo invece di continuare a chiacchierare.
const GREET_AGAIN_AFTER_HOURS := 2.0
## Sotto questo valore un bisogno può diventare argomento di lamentela.
const COMPLAINT_THRESHOLD := 35.0
## Quante frasi recenti l'NPC evita di ripetere.
const MEMORY_OF_LINES := 4


static func respond(mind: NpcMind, ctx: WorldContext, books: Array[PhraseBook], rng: RandomNumberGenerator) -> String:
	var now := ctx.total_hours()
	var situation := &"chiacchiera"
	var about_need: StringName = &""
	if mind.current != null and not mind.current.interruptible:
		situation = &"occupato"
	elif mind.last_player_talk < 0.0 or now - mind.last_player_talk > GREET_AGAIN_AFTER_HOURS:
		situation = &"saluto"
	else:
		var low := mind.lowest_need()
		if low != null and low.value < COMPLAINT_THRESHOLD and rng.randf() < 0.5:
			situation = &"lamentela"
			about_need = low.id

	var line := PhraseBook.pick(books, situation, mind, ctx.hour, rng, about_need)
	if line == null and situation == &"lamentela":
		situation = &"chiacchiera"
		line = PhraseBook.pick(books, situation, mind, ctx.hour, rng)
	var text := "..." if line == null else fill(line.text, mind, ctx.hour)

	if line != null:
		mind.recent_lines.append(PhraseBook._key(line))
		if mind.recent_lines.size() > MEMORY_OF_LINES:
			mind.recent_lines.pop_front()
	if situation != &"occupato":
		mind.last_player_talk = now
		# Chiacchierare fa crescere un po' l'affetto, ma non se l'NPC è di cattivo umore.
		if mind.satisfaction >= 30.0:
			mind.relationship_with(&"player").adjust(1.0 if situation == &"chiacchiera" else 0.5, 0.0)
	return text


static func fill(text: String, mind: NpcMind, hour: float) -> String:
	var doing := mind.current.display_name.to_lower() if mind.current != null else "niente"
	return text.format({
		"saluto": greeting_for_hour(hour),
		"npc": mind.display_name.get_slice(" ", 0),
		"azione": doing,
	})


static func greeting_for_hour(hour: float) -> String:
	var h := fposmod(hour, 24.0)
	if h >= 5.0 and h < 13.0:
		return "Buongiorno"
	if h >= 13.0 and h < 17.0:
		return "Buon pomeriggio"
	if h >= 17.0 and h < 23.0:
		return "Buonasera"
	return "Buonanotte"
