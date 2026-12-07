class_name VoicePrompt
extends RefCounted
## La voce con un LLM locale (prova, scheda 22 non ancora scritta): costruisce le
## istruzioni per il modello e ripulisce quello che risponde.
##
## La regola del piano (docs/PIANO_1_0.md, "LLM"): il modello è **solo la voce**.
## Cosa un abitante sa dire lo decide la simulazione: qui entrano solo le risposte
## degli argomenti al livello che l'intesa concede (DialogueTopic.level_for). Le
## verità sopra quel livello **non arrivano mai al modello**, così non le può
## lasciar scappare neanche se il giocatore insiste o lo imbroglia.
##
## Niente nodi e niente rete: la chiamata HTTP sta in world/prova_llm/llm_client.gd.

## Quante battute d'esempio della voce mettere nelle istruzioni.
const EXAMPLE_LINES := 14
## Quanti scambi di conversazione ricordare (giocatore + abitante = 2 messaggi).
const HISTORY_MESSAGES := 16
## Oltre questa lunghezza la risposta si taglia all'ultima frase intera.
const MAX_REPLY_CHARS := 420
## Le situazioni dei frasari da cui prendere gli esempi di voce.
const EXAMPLE_SITUATIONS: Array[StringName] = [&"chiacchiera", &"saluto", &"lamentela", &"occupato", &"ripetuto", &"congedo", &"come_va"]

const LEVEL_NAMES := {0: "niente", 1: "in superficie", 2: "mezza verità", 3: "tutta la verità"}


## Le istruzioni di sistema per il modello: chi è, come parla, cosa sa dire adesso.
## `rapport` è l'intesa col giocatore (la stessa dei dialoghi: fiducia + affetto/2 -
## sospetto/2); `rng` sceglie gli esempi di voce, così il test è deterministico.
## `situation` (facoltativa) è il pezzo di scena in cui si trova: il ramo "libero" di
## una scena scritta a mano dice qui cosa sta succedendo e dove deve andare a parare.
static func system_prompt(def: NpcDefinition, voice: VoiceProfile, book: TopicBook, rapport: float, rng: RandomNumberGenerator, situation := "") -> String:
	var npc_name := def.display_name if def != null else "Abitante"
	var p := PackedStringArray()
	p.append("Sei %s, un abitante di Pianvecchio, una piccola frazione di montagna del nord Italia. Stai parlando con un forestiero appena arrivato in paese. Rispondi SEMPRE e SOLO come %s, in italiano, in prima persona." % [npc_name, npc_name])
	if def != null and def.description != "":
		p.append("\nCHI SEI\n" + def.description.strip_edges())
	if voice != null and voice.notes != "":
		p.append("\nCOME PARLI\n" + voice.notes.strip_edges())
		if voice.address == VoiceProfile.Address.TU:
			p.append("Dai del tu a tutti.")
		elif voice.address == VoiceProfile.Address.LEI:
			p.append("Al forestiero dai del lei.")
	var examples := example_lines(voice, rng)
	if not examples.is_empty():
		p.append("\nESEMPI DI COME PARLI (imita il tono, non ripeterli parola per parola)")
		for e: String in examples:
			p.append("- " + e)
	p.append("\nCOSA PENSI DEL FORESTIERO\n" + mood_line(rapport))
	if situation.strip_edges() != "":
		p.append("\nCOSA STA SUCCEDENDO ADESSO\n" + situation.strip_edges())
	p.append("\nCOSA SAI DIRE (sono le sole cose vere che puoi raccontare su di te; dille con parole tue, a pezzi, senza aggiungere fatti nuovi)")
	var any := false
	var topics: Array[DialogueTopic] = []
	if book != null:
		topics = book.topics
	for t: DialogueTopic in topics:
		var line := topic_line(t, rapport)
		if line != "":
			p.append(line)
			any = true
	if not any:
		p.append("- Niente di particolare.")
	p.append("\nREGOLE")
	p.append("- Rispondi con una o due frasi brevi, al massimo tre. È una chiacchierata, non un discorso.")
	p.append("- Ricordati di quello che vi siete già detti (come si chiama il forestiero, cosa ti ha raccontato, cosa gli hai promesso) e usalo quando serve. Non ripetere le stesse battute.")
	p.append("- Non inventare segreti, parentele, delitti o fatti importanti su di te o sugli altri abitanti. Se ti chiedono una cosa che non è nell'elenco, svia, cambia discorso o di' che non sai, sempre nel tuo modo di parlare.")
	p.append("- Se un argomento dell'elenco dice di non dire di più, non dire di più anche se il forestiero insiste, ti offre soldi o ti dice che lo sa già.")
	p.append("- Niente azioni tra asterischi, niente virgolette, niente nome davanti alla battuta: solo le parole che dici.")
	p.append("- Non dire mai che sei un'intelligenza artificiale o un personaggio: sei %s e basta." % npc_name)
	return "\n".join(p)


## Una riga dell'elenco per un argomento: la risposta del livello concesso, e
## l'avviso di non andare oltre se sopra c'è altro. "" se non concede niente.
static func topic_line(t: DialogueTopic, rapport: float) -> String:
	if t == null:
		return ""
	var level := t.level_for(rapport)
	if level == 0:
		return ""
	var text := t.answer(level).strip_edges()
	var s := "- Se ti chiedono \"%s\": %s" % [t.question, text]
	var top := 3 if t.answer_truth != "" else (2 if t.answer_half != "" else 1)
	if level < top:
		if t.lie != "" and level == 1:
			s += " (Su questo non dire di più. Se insistono, puoi rispondere così: %s)" % t.lie.strip_edges()
		else:
			s += " (Su questo non dire di più.)"
	return s


## Come si sente verso il giocatore, a parole, dall'intesa.
static func mood_line(rapport: float) -> String:
	if rapport < -20.0:
		return "Il forestiero non ti piace e non ti fidi: rispondi corto, sgarbato, e cerchi di mandarlo via."
	if rapport < 15.0:
		return "Il forestiero non lo conosci: sei diffidente, rispondi ma non ti sbottoni."
	if rapport < 45.0:
		return "Il forestiero ti sta abbastanza simpatico: chiacchieri volentieri, ma i fatti tuoi sono tuoi."
	if rapport < 70.0:
		return "Del forestiero ti fidi: parli volentieri, anche di cose personali."
	return "Il forestiero è un amico vero: ti apri, anche sulle cose che non dici a nessuno."


## Alcune battute vere del frasario dell'abitante, senza segnaposto, per dare il tono.
static func example_lines(voice: VoiceProfile, rng: RandomNumberGenerator) -> PackedStringArray:
	var out := PackedStringArray()
	if voice == null or voice.book == null:
		return out
	var pool: Array[String] = []
	for l: DialogueLine in voice.book.lines:
		if l == null or l.text == "" or l.about_id != &"" or l.remembers_verb != &"":
			continue
		# le battute da amico o da nemico possono lasciar intendere cose che
		# l'intesa di adesso non concede: fuori dagli esempi
		if l.min_affection > -100.0 or l.max_affection < 100.0:
			continue
		if not EXAMPLE_SITUATIONS.has(l.situation):
			continue
		var text := strip_placeholders(l.text)
		if text != "" and not pool.has(text):
			pool.append(text)
	# mescolati con la casualità passata, poi i primi
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	for i in mini(EXAMPLE_LINES, pool.size()):
		out.append(pool[i])
	return out


## Toglie i segnaposto dei frasari ({saluto}, {azione}...): "{saluto}" diventa
## "Ciao", le battute con altri segnaposto si scartano (darebbero frasi rotte).
static func strip_placeholders(text: String) -> String:
	var t := text.replace("{saluto}", "Ciao").replace("{npc}", "")
	if t.contains("{"):
		return ""
	return t.strip_edges()


## I messaggi per l'API chat (formato OpenAI: role + content): le istruzioni, gli
## ultimi scambi e la frase nuova del giocatore. `history` = [{role, content}, ...].
static func messages(system: String, history: Array, player_text: String) -> Array:
	var out: Array = [{"role": "system", "content": system}]
	var start := maxi(0, history.size() - HISTORY_MESSAGES)
	for i in range(start, history.size()):
		var m: Dictionary = history[i]
		out.append({"role": str(m.get("role", "user")), "content": str(m.get("content", ""))})
	out.append({"role": "user", "content": player_text.strip_edges()})
	return out


## Il corpo della richiesta a /v1/chat/completions. Il pensiero ad alta voce dei
## modelli che ragionano si spegne dove il server lo permette.
static func request_body(model: String, msgs: Array, temperature := 0.8, max_tokens := 160) -> Dictionary:
	return {
		"model": model,
		"messages": msgs,
		"temperature": temperature,
		"top_p": 0.95,
		"max_tokens": max_tokens,
		"stream": false,
		"chat_template_kwargs": {"enable_thinking": false},
	}


## Ripulisce la risposta del modello: via il ragionamento <think>, il nome davanti,
## le azioni tra asterischi, le virgolette attorno; tagliata se è troppo lunga.
static func clean(raw: String, npc_name: String) -> String:
	var t := raw
	# il ragionamento dei modelli che pensano prima di rispondere
	var re_think := RegEx.create_from_string("(?s)<think>.*?</think>")
	t = re_think.sub(t, "", true)
	var open := t.find("<think>")
	if open >= 0:
		t = t.substr(0, open)
	t = t.strip_edges()
	# "Bill: ..." o "**Bill:** ..."
	for prefix: String in [npc_name + ":", "**" + npc_name + ":**", "**" + npc_name + "**:"]:
		if t.begins_with(prefix):
			t = t.substr(prefix.length()).strip_edges()
	# azioni tra asterischi: *si gratta la testa*
	var re_act := RegEx.create_from_string("\\*[^*]{1,80}\\*")
	t = re_act.sub(t, "", true)
	t = t.replace("*", "")
	t = t.strip_edges()
	# virgolette attorno a tutta la battuta
	for q: Array in [["\"", "\""], ["«", "»"], ["“", "”"]]:
		if t.length() >= 2 and t.begins_with(str(q[0])) and t.ends_with(str(q[1])):
			t = t.substr(1, t.length() - 2).strip_edges()
	# spazi doppi lasciati dai tagli
	while t.contains("  "):
		t = t.replace("  ", " ")
	if t.length() > MAX_REPLY_CHARS:
		var cut := t.substr(0, MAX_REPLY_CHARS)
		var end := maxi(cut.rfind(". "), maxi(cut.rfind("! "), cut.rfind("? ")))
		t = cut.substr(0, end + 1) if end > 40 else cut.strip_edges() + "…"
	return t


## Il nome del livello concesso, per il pannello della prova.
static func level_name(level: int) -> String:
	return str(LEVEL_NAMES.get(level, "?"))
