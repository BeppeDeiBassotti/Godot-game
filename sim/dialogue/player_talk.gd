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
## Quante frasi dette l'NPC tiene a mente per non ripetersi: più o meno quelle di una
## giornata, tra la finestra di dialogo e le battute dette ad alta voce in giro (saluti
## tra abitanti, reazioni, battute al passaggio: una sessantina al giorno per i più
## chiacchieroni). Finché nella situazione ne ha una non detta dice quella; quando le ha
## dette tutte riparte da quella detta da più tempo (PhraseBook.pick).
const MEMORY_OF_LINES := 120
## Ore di gioco tra due aumenti di affetto dovuti allo stesso gesto, per i gesti senza
## un'attesa loro (1 ora = 2,5 minuti reali). Ogni gesto ha la sua attesa e c'è un tetto
## al giorno: vedi Warmth (R10).
const AFFECTION_COOLDOWN_HOURS := Warmth.DEFAULT_COOLDOWN
## Sotto questa soddisfazione le chiacchiere non fanno crescere l'affetto.
const MIN_MOOD_FOR_AFFECTION := Warmth.MIN_MOOD
## Quello che "dice" chi dorme.
const SLEEPING := "Zzz..."
## Situazioni in cui l'abitante non è disponibile a parlare.
const UNAVAILABLE: Array[StringName] = [&"occupato", &"dorme"]


## La prima battuta dell'NPC. Restituisce [testo, situazione].
static func open(mind: NpcMind, ctx: WorldContext, books: Array[PhraseBook], rng: RandomNumberGenerator) -> Array:
	var now := ctx.total_hours()
	var situation := &"chiacchiera"
	var about_need: StringName = &""
	if mind.is_asleep():
		# chi dorme non dice "un attimo che servo": dorme (frasi sue in `dorme`, se ne ha)
		var asleep := say(books, &"dorme", mind, ctx, rng)
		return [asleep if asleep != "" else SLEEPING, &"dorme"]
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
	if not UNAVAILABLE.has(situation):
		mind.last_player_talk = now
		# il primo saluto della giornata scalda un poco, ripassare a fare due parole anche
		if situation == &"saluto":
			gain_affection(mind, 1.0, now, &"saluto")
		elif situation == &"chiacchiera" or situation == &"lamentela":
			gain_affection(mind, 1.0, now, &"chiacchiera")
	return [text, situation]


## Come open(), ma restituisce solo il testo (la vecchia interazione con E).
static func respond(mind: NpcMind, ctx: WorldContext, books: Array[PhraseBook], rng: RandomNumberGenerator) -> String:
	return open(mind, ctx, books, rng)[0]


## Un NPC che sta facendo un'azione non interrompibile (dormire) non parla, e a messa
## nemmeno (ActionTalk.HUSHED): risponde con la battuta `occupato` e basta.
static func is_busy(mind: NpcMind) -> bool:
	return mind.current != null and (not mind.current.interruptible or ActionTalk.is_hushed(mind))


## Segna una frase come detta. Una frase ridetta torna in fondo alla fila (una volta
## sola), così "quella detta da più tempo" resta vero anche con una memoria lunga.
static func note_said(mind: NpcMind, key: StringName) -> void:
	mind.recent_lines.erase(key)
	mind.recent_lines.append(key)
	while mind.recent_lines.size() > MEMORY_OF_LINES:
		mind.recent_lines.pop_front()


## Sceglie la frase dal frasario e la segna come detta: la usano la finestra di dialogo
## (say) e le battute dette ad alta voce (Npc.line_for), così la memoria è una sola.
static func choose_line(books: Array[PhraseBook], situation: StringName, mind: NpcMind, now: float, hour: float, rng: RandomNumberGenerator, about_need: StringName = &"", about_person: StringName = &"") -> DialogueLine:
	var line := PhraseBook.pick(books, situation, mind, hour, rng, about_need, about_person, MoodRules.state(mind, now))
	if line != null:
		note_said(mind, PhraseBook._key(line))
	return line


## Sceglie una frase della situazione, la ricorda tra le recenti e riempie i
## segnaposto. Restituisce "" se il frasario non ha niente di adatto.
## Il testo passa dalla voce dell'abitante (LineGrammar) prima dei segnaposto.
static func say(books: Array[PhraseBook], situation: StringName, mind: NpcMind, ctx: WorldContext, rng: RandomNumberGenerator, about_need: StringName = &"", extra: Dictionary = {}, about_person: StringName = &"") -> String:
	var line := choose_line(books, situation, mind, ctx.total_hours(), ctx.hour, rng, about_need, about_person)
	if line == null:
		return ""
	var listener: StringName = StringName(extra.get("ascolta", LineGrammar.PLAYER))
	return fill(LineGrammar.render(line.text, mind, rng, listener, line.npc_id != &""), mind, ctx.hour, LineGrammar.registered(extra, mind, listener))


## Fa crescere l'affetto verso il giocatore per il gesto `kind`: ogni gesto ha la sua
## attesa, c'è un tetto al giorno e serve un umore decente (Warmth.gain()).
## Restituisce true se l'affetto è cambiato.
static func gain_affection(mind: NpcMind, amount: float, now: float, kind: StringName = &"chiacchiera") -> bool:
	return Warmth.gain(mind, kind, amount, now) > 0.0


static func fill(text: String, mind: NpcMind, hour: float, extra: Dictionary = {}) -> String:
	# cosa sta facendo, detto da lui in prima persona (ActionTalk)
	var values := {
		"saluto": greeting(mind, hour),
		"npc": mind.first_name(),
		"azione": ActionTalk.name(mind),
		"sto": ActionTalk.clause(mind),
	}
	# il rimando: di solito lo mette già LineGrammar.render(); qui per i testi non passati
	# da render (la risposta breve a una domanda richiesta, solo register())
	if text.contains("{dopo_"):
		values.merge(ActionTalk.later_values(mind))
	values.merge(extra, true)
	return LineGrammar.finish(text, values)


## Il nome di un'azione da dire a voce: "Lavorare col portatile (c'è segnale)" ->
## "lavorare col portatile". I nomi propri dentro restano maiuscoli.
static func action_name(display_name: String) -> String:
	var n := display_name.strip_edges()
	var paren := n.find(" (")
	if paren > 0:
		n = n.substr(0, paren)
	if n.length() > 1:
		n = n[0].to_lower() + n.substr(1)
	return n


## Gerundi che non seguono la regola.
const IRREGULAR_GERUNDS := {"fare": "facendo", "far": "facendo", "bere": "bevendo", "dire": "dicendo"}
## "Stare al banco" non diventa "sto stando al banco": "sono al banco".
const BEING := ["stare", "starsene", "restare"]

## La frase "sto ..." per un'azione (segnaposto {sto}): "sto bevendo", "sto mangiando
## all'osteria", "mi sto lavando"; se il nome non è un verbo ("messa del mattino"),
## "ho da fare: messa del mattino". Senza azione: "non sto facendo niente".
static func doing_clause(action: String) -> String:
	if action == "":
		return "non sto facendo niente"
	var first := action.get_slice(" ", 0)
	if BEING.has(first.to_lower()):
		return "sono" + action.substr(first.length())
	var g := gerund(first)
	if g == "":
		return "ho da fare: " + action
	if g.ends_with("ndomi"):  # riflessivo: "mi sto lavando", non "sto lavandomi"
		return "mi sto " + g.trim_suffix("mi") + action.substr(first.length())
	return "sto " + g + action.substr(first.length())


## "mangiare" -> "mangiando", "lavarsi" -> "lavandomi"; "" se non è un infinito.
static func gerund(verb: String) -> String:
	var v := verb.to_lower()
	if IRREGULAR_GERUNDS.has(v):
		return IRREGULAR_GERUNDS[v]
	if v.length() < 4:
		return ""
	if v.ends_with("arsi"):
		return v.trim_suffix("arsi") + "andomi"
	if v.ends_with("ersi") or v.ends_with("irsi"):
		return v.left(v.length() - 4) + "endomi"
	if v.ends_with("are"):
		return v.trim_suffix("are") + "ando"
	if v.ends_with("ere") or v.ends_with("ire"):
		return v.left(v.length() - 3) + "endo"
	return ""


## Il saluto dell'ora come lo dice lui ("Cerea", "'Giorno"): il valore di {saluto}.
static func greeting(mind: NpcMind, hour: float) -> String:
	return mind.voice.greet(greeting_for_hour(hour)) if mind != null and mind.voice != null else greeting_for_hour(hour)


## {saluto} nelle battute dette ad alta voce fuori dal dialogo (al passaggio, tra
## abitanti): lì non passa nessuna fill(), e senza questo usciva scritto "{saluto}".
static func with_greeting(text: String, mind: NpcMind, hour: float) -> String:
	return text.replace("{saluto}", greeting(mind, hour)) if text.contains("{saluto}") else text


static func greeting_for_hour(hour: float) -> String:
	var h := fposmod(hour, 24.0)
	if h >= 5.0 and h < 13.0:
		return "Buongiorno"
	if h >= 13.0 and h < 17.0:
		return "Buon pomeriggio"
	# di notte ci si saluta ancora con "buonasera": "buonanotte" è un congedo, non un saluto
	return "Buonasera"
