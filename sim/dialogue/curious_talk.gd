class_name CuriousTalk
extends RefCounted
## Gli abitanti fanno domande al giocatore (logica pura, aiutante di DialogueSession).
## Quando chiedono: all'inizio di un dialogo (opening) o dopo una risposta, nel mezzo
## della chiacchierata (after_turn), ogni tanto, più spesso i curiosi. Cosa chiedono:
## dal carattere (valori, tratti, i loro argomenti del cuore) e dalla confidenza, a
## gradini (regola di Giacomo: le domande personali solo con la confidenza); delle cose
## strane che hai in mano (mai della mela: Giacomo, 06/12/2026); cosa pensi di un altro.
## Come rispondi: righe del menu (le risposte possibili, "Lasciamo stare", "Non sono
## affari suoi") oppure scrivendo, perché è una domanda precisa. Cosa resta: il ricordo
## (NpcMind.story), la voce che gira (PlayerStory.VERB), l'affetto che sale o scende con
## i valori di chi chiede, e chi sente in giro un'altra versione te ne chiede conto.
## Le domande e la verità stanno in PlayerStory. Vedi docs/sistemi/dialoghi.md,
## "Le domande al giocatore".

## La domanda aperta (DialogueSession.curious): {"q": domanda, "key": chiave del
## ricordo, "about": persona o tipo di oggetto, "doubt": è una contraddizione da chiarire}.

## Intesa (LineGrammar.rapport) da cui si sale ai gradini 1, 2, 3.
const STEP_RAPPORT: Array[float] = [-1000.0, 10.0, 25.0, 45.0]
## Ore di gioco tra un dialogo con domande e il successivo, con lo stesso abitante.
const COOLDOWN_HOURS := 3.0
## Ore prima di richiedere una cosa a cui il giocatore non ha voluto rispondere.
const REASK_REFUSED_HOURS := 48.0
## Domande per conversazione: una, due per i curiosi e i pettegoli.
const MAX_PER_TALK := 1
const MAX_PER_TALK_CURIOUS := 2
const CURIOUS_FROM := 70.0
## Sospetto da cui chi chiede fa un interrogatorio (sale di un gradino, rifiutare costa).
const INTERROGATE_FROM := 25.0
## Chi non fa mai domande (Michele non parla).
const NEVER_ASKS: Array[StringName] = [&"michele"]
## Le domande del cuore di ognuno: le fa più volentieri (peso FAVOURITE).
const FAVOURITES := {
	&"rosa": [&"famiglia", &"lasciato", &"opinione"],
	&"ernesto": [&"in_mano", &"lavoro"],
	&"don_livio": [&"fede", &"famiglia", &"paura"],
	&"giulia": [&"origine", &"lasciato", &"lavoro"],
	&"ottavio": [&"in_mano"],
	&"aldo": [&"quanto_resta", &"lavoro", &"motivo"],
	&"cuccurullo": [&"origine", &"giornate", &"in_mano"],
	&"pina": [&"lavoro", &"quanto_resta", &"opinione"],
	&"chiara": [&"lavoro", &"origine"],
	&"ettore": [&"paura", &"giornate"],
	&"toni": [&"in_mano", &"giornate"],
	&"gigi": [&"famiglia", &"opinione"],
	&"ines": [&"famiglia", &"origine"],
	&"nino": [&"in_mano", &"origine"],
	&"bill": [&"origine", &"lasciato"],
}
const FAVOURITE := 3.0
## Peso di "cosa ci fa qui?" al primo dialogo dopo la presentazione.
const FIRST_MOTIVE := 8.0
## Peso della cosa in mano, moltiplicato per quanto gli interessa (item_interest).
const IN_HAND_WEIGHT := 4.0
## Interesse da cui chiede di una cosa che hai in mano (0..1).
const INTEREST_FROM := 0.5
## Quanto interessa una cosa strana o vistosa a chiunque (is_odd).
const ODD_INTEREST := 0.6
## Quanto in più interessa una cosa che gli piace, o che non sopporta (Personality.taste).
const LIKED_INTEREST := 0.5
const DISLIKED_INTEREST := 0.3
## L'interesse di ognuno per certe cose (Giacomo, 06/12/2026: "un livello di interesse di
## ogni oggetto per ogni abitante"): abitante -> {tag o id dell'oggetto: 0..1}. Vale il
## più alto tra quelli che toccano l'oggetto; il resto lo dicono is_odd e i gusti.
const ITEM_INTEREST := {
	&"rosa": {&"fiore": 0.8, &"fungo": 0.6, &"salume": 0.6, &"alcolico": 0.5},
	&"ernesto": {&"attrezzo": 0.9, &"legna": 0.8, &"arma_bianca": 0.7, &"fungo": 0.5},
	&"don_livio": {&"ricordo": 0.7, &"fiore": 0.6, &"sostanza": 0.8},
	&"giulia": {&"ricordo": 0.6, &"fiore": 0.7, &"carta": 0.6},
	&"ottavio": {&"attrezzo": 0.6, &"pelle_di_lepre": 0.8, &"carne_cruda": 0.7},
	&"aldo": {&"soldi": 0.9, &"carta": 0.7, &"arma_da_fuoco": 0.8},
	&"cuccurullo": {&"arma": 0.9, &"sostanza": 0.9, &"grimaldello": 1.0, &"munizioni": 0.8},
	&"pina": {&"soldi": 0.9, &"cibo": 0.5, &"sostanza": 0.6},
	&"chiara": {&"carta": 0.8, &"fiore": 0.6, &"arma": 0.7},
	&"ettore": {&"fungo": 0.8, &"sostanza": 0.7, &"arnica": 0.9},
	&"toni": {&"formaggio": 0.9, &"cime_canapa": 1.0, &"latte": 0.7, &"carne_cruda": 0.6},
	&"gigi": {&"alcolico": 0.7, &"salume": 0.6},
	&"ines": {&"fiore": 0.6, &"cibo": 0.5},
	&"nino": {&"arma": 0.9, &"trofeo": 1.0, &"esplosivo": 1.0, &"pelle_di_lepre": 0.8},
	&"bill": {&"sostanza": 1.0, &"soldi": 0.9, &"alcolico": 0.9},
}
## Peso delle domande di gusto: domande sciocche, per rompere il ghiaccio.
const TASTE_WEIGHT := 1.5
## Quanto pesa sull'affetto una risposta di gusto che va d'accordo o no con lui.
const TASTE_AFFECTION := 3.0
## Quanto pesa un valore del carattere (0..100, 50 = indifferente) su una domanda che lo
## tocca: fede -> "a messa ci va?".
const VALUE_QUESTIONS := {&"fede": &"fede", &"famiglia": &"famiglia", &"lavoro": &"lavoro", &"comunita": &"quanto_resta"}
## Effetti delle risposte.
const OPEN_AFFECTION := 2.0      ## rispondere a una domanda gentile scalda un po'
const PLEASE := 4.0              ## una risposta che va d'accordo con i suoi valori
const OPINION_AGREE := 3.0       ## la pensa come lui su un altro
const OPINION_DISAGREE := -2.0
const OPINION_REGARD := 15.0     ## stima di qualcuno da cui "ha un'opinione"
const REFUSE_AFFECTION := -2.0
const REFUSE_SUSPICION := 4.0    ## solo durante un interrogatorio
const HEARD_OTHER_SUSPICION := 4.0  ## "a me avevano detto un'altra cosa"
const DOUBT_SUSPICION := 3.0     ## ha sentito in giro un'altra versione (PlayerStory.on_heard)
const KEEP_BELIEVED := -2.0      ## gli crede: il sospetto scende
const KEEP_DISBELIEVED := 6.0
const KEEP_BELIEVE_FROM := 0.0   ## intesa da cui crede a "a lei ho detto la verità"
const ADMIT_AFFECTION := -3.0
const ADMIT_TRUST := 2.0
## Peso del ricordo "ha parlato male di…" quando glielo dici.
const BADMOUTH_WEIGHT := -10.0

## Le righe della contraddizione da chiarire.
const DOUBT_KEEP := &"tengo"
const DOUBT_ADMIT := &"ammetto"
const MOVE_DODGE := &"_svicola"
const MOVE_REFUSE := &"_rifiuta"

## Situazioni di frasario con la battuta di ripiego. Segnaposto: {x} = la risposta,
## {sentito} = quella sentita in giro, {mio} = quella data a lui, {chi}, {oggetto}.
const LINES := {
	&"curioso_ok": "Ah, ecco. [[Adesso so qualcosa di più.|Bene, bene.|Capito.]]",
	&"curioso_bene": "[[Bravo, così mi piace.|Ah, questa sì che è una bella risposta.|Lo sapevo che <<era|eri>> dei nostri.]]",
	&"curioso_male": "[[Mh. Contento <<lei|tu>>.|Ah. Non lo avrei detto.|Mah. Ognuno ha le sue idee.]]",
	&"curioso_sentito_si": "Ah, allora è vero quello che dicono.",
	&"curioso_sentito_no": "Strano. A me avevano detto {sentito}.",
	&"curioso_svicola": "Va bene, va bene. Me la <<racconterà|racconterai>> un'altra volta.",
	&"curioso_rifiuto": "Come <<vuole|vuoi>>. Ognuno ha i suoi segreti.",
	&"curioso_rifiuto_riservato": "Giusto. Neanch'io parlo dei fatti miei.",
	&"curioso_rifiuto_sospetto": "Non vuole rispondere. Me lo segno, eh.",
	&"curioso_non_capito": "Come, <<scusi|scusa>>? Non ho capito.",
	&"curioso_opinione_uguale": "Eh, la penso come <<lei|te>>.",
	&"curioso_opinione_diversa": "Mh. Io {chi} lo vedo diversamente.",
	&"curioso_opinione_tace": "Fa bene: le lingue lunghe qui non mancano.",
	&"curioso_dubbio": "Aspetti. A me <<ha|hai>> detto {mio}, ma in giro dicono {sentito}. Come la mettiamo?",
	&"curioso_dubbio_creduto": "Mh. Allora qualcuno ha capito male. Sarà.",
	&"curioso_dubbio_no": "Sì, sì. E io sono il vescovo.",
	&"curioso_dubbio_ammesso": "Ah. Quindi a me <<ha|hai>> raccontato una balla. Bello.",
	&"curioso_dubbio_affari": "Ah, è così? Allora mi tengo i miei dubbi.",
}


# --- Quando chiede -------------------------------------------------------------------

## All'inizio di un dialogo: se ha sentito in giro una versione diversa da quella che
## il giocatore gli ha dato, gliene chiede conto subito. Le domande di curiosità
## vengono dopo, nelle chiacchiere (after_turn). Restituisce la battuta, o "".
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if not _can_ask(s) or s.mind.story.doubts.is_empty():
		return ""
	return _ask_doubt(s, ctx, rng)


## Dopo che l'abitante ha risposto al giocatore nelle chiacchiere, dopo che gli ha detto
## il nome o dopo una risposta a una sua domanda: forse una domanda sua.
static func after_turn(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> void:
	if s.over or s.busy or s.is_asked() or not _can_ask(s):
		return
	var line := _maybe_ask(s, ctx, rng)
	if line != "":
		s.npc_line = "%s %s" % [s.npc_line, line]


static func _can_ask(s: DialogueSession) -> bool:
	if s.at_door or NEVER_ASKS.has(s.mind.npc_id) or not s.curious.is_empty():
		return false
	if not s.knowledge.has_met(s.mind.npc_id):
		return false  # al primo incontro c'è la presentazione, e il nome
	return s.curious_count < max_per_talk(s.mind)


static func max_per_talk(mind: NpcMind) -> int:
	var p := mind.personality
	if p != null and (p.curiosity >= CURIOUS_FROM or p.has_trait(&"pettegolo")):
		return MAX_PER_TALK_CURIOUS
	return MAX_PER_TALK


## Quanto è probabile che chieda qualcosa adesso (0..1).
static func chance(s: DialogueSession, now: float) -> float:
	var mind := s.mind
	var story := mind.story
	# la prima domanda della conversazione rispetta la pausa tra un dialogo e l'altro
	if s.curious_count == 0 and story.last_asked >= 0.0 and now - story.last_asked < COOLDOWN_HOURS:
		return 0.0
	# appena conosciuto: "e cosa ci fa qui?" viene quasi sempre
	if not story.told.has(&"motivo"):
		return 0.9
	var p := mind.personality
	var c := 0.5 if p == null else p.curiosity / 100.0 * (0.6 + 0.4 * p.sociability / 100.0)
	if p != null and CharacterTraits.is_reserved(p):
		c *= 0.6
	if interrogates(s):
		c = maxf(c, 0.6)
	return clampf(c, 0.1, 0.9)


static func interrogates(s: DialogueSession) -> bool:
	return s.suspicion() >= INTERROGATE_FROM


static func step(s: DialogueSession) -> int:
	var r := s.rapport()
	var out := 0
	for i in STEP_RAPPORT.size():
		if r >= STEP_RAPPORT[i]:
			out = i
	if interrogates(s):
		out = mini(out + 1, STEP_RAPPORT.size() - 1)
	return out


static func _maybe_ask(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var now := ctx.total_hours()
	if rng.randf() >= chance(s, now):
		return ""
	var pick := choose_question(s, now, rng)
	if pick.is_empty():
		return ""
	return ask(s, pick, ctx, rng)


# --- Cosa chiede ---------------------------------------------------------------------

## Le domande che potrebbe fare adesso, con il peso: [{q, key, about, weight}].
static func candidates(s: DialogueSession, now: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var mind := s.mind
	var story := mind.story
	var top := step(s)
	var favourites: Array = FAVOURITES.get(mind.npc_id, [])
	for q: StringName in PlayerStory.all_questions():
		var def := PlayerStory.question(q)
		if int(def["step"]) > top or PlayerStory.SITUATIONAL.has(q):
			continue
		if not _askable(story, q, now):
			continue
		if def["kind"] == PlayerStory.TASTE:
			# di gusti chiede solo chi ha un gusto forte su quella cosa
			if mind.personality != null and mind.personality.taste(_tags(def)) != 0:
				out.append({"q": q, "key": q, "about": &"", "weight": TASTE_WEIGHT})
			continue
		var w := 1.0
		if q == &"motivo" and not story.told.has(q):
			w = FIRST_MOTIVE
		# prima le cose di superficie: chi sale di gradino non salta le domande facili
		w *= 1.0 + 0.5 * (top - int(def["step"])) if q != &"motivo" else 1.0
		if favourites.has(q):
			w *= FAVOURITE
		for value: StringName in VALUE_QUESTIONS:
			if VALUE_QUESTIONS[value] == q and mind.personality != null:
				w *= 0.5 + float(mind.personality.values.get(value, 50.0)) / 50.0
		out.append({"q": q, "key": q, "about": &"", "weight": w})
	# la cosa che ha in mano, se è strana o gli interessa
	var item := odd_item(s)
	if item != null and s.armed_stance < 0:
		var k := PlayerStory.key(&"in_mano", item.definition.id)
		if _askable(story, k, now):
			var w := IN_HAND_WEIGHT * item_interest(mind, item.definition) * (FAVOURITE if favourites.has(&"in_mano") else 1.0)
			out.append({"q": &"in_mano", "key": k, "about": item.definition.id, "weight": w})
	# cosa pensa di un altro
	if top >= int(PlayerStory.question(&"opinione")["step"]):
		var who := opinion_target(s, now)
		if who != &"":
			var w := 1.0 * (FAVOURITE if favourites.has(&"opinione") else 1.0)
			out.append({"q": &"opinione", "key": PlayerStory.key(&"opinione", who), "about": who, "weight": w})
	return out


static func _askable(story: StoryHeard, k: StringName, now: float) -> bool:
	if story.has_answer(k):
		return false
	var refused := story.refused_at(k)
	return refused < 0.0 or now - refused >= REASK_REFUSED_HOURS


static func choose_question(s: DialogueSession, now: float, rng: RandomNumberGenerator) -> Dictionary:
	var list := candidates(s, now)
	var total := 0.0
	for c in list:
		total += float(c["weight"])
	if total <= 0.0:
		return {}
	var roll := rng.randf() * total
	for c in list:
		roll -= float(c["weight"])
		if roll <= 0.0:
			return c
	return list.back()


## La cosa che il giocatore ha in mano, se a chi parla interessa abbastanza da
## chiederne (item_interest). Una cosa d'altri no: di quella chiede conto ChallengeTalk.
static func odd_item(s: DialogueSession) -> ItemInstance:
	if s.player_agent == null:
		return null
	var item := s.player_agent.equipped_in(AgentState.SLOT_MAIN)
	if item == null or item.definition == null:
		return null
	if item.owner_id != &"" and item.owner_id != AgentState.PLAYER_ID:
		return null
	return item if item_interest(s.mind, item.definition) >= INTEREST_FROM else null


## Quanto interessa a `mind` una cosa (0..1): strana o vistosa per tutti (is_odd), di
## più se gli piace o non la sopporta, e quello che interessa a lui (ITEM_INTEREST).
## La mela non interessa a nessuno; i fiori a Rosa sì.
static func item_interest(mind: NpcMind, def: ItemDefinition) -> float:
	var out := ODD_INTEREST if is_odd(def) else 0.0
	var mine: Dictionary = ITEM_INTEREST.get(mind.npc_id, {})
	var marks: Array[StringName] = [def.id]
	marks.append_array(def.tags)
	for m in marks:
		out = maxf(out, float(mine.get(m, 0.0)))
	if mind.personality != null and out > 0.0:
		var taste := mind.personality.taste(marks)
		out += LIKED_INTEREST if taste > 0 else (DISLIKED_INTEREST if taste < 0 else 0.0)
	return clampf(out, 0.0, 1.0)


## Attrezzo o arma (&"attrezzo"), oppure un'altra cosa (&"cosa"): decide le risposte.
static func item_kind(def: ItemDefinition) -> StringName:
	if def == null:
		return &"attrezzo"
	for tag: StringName in [&"attrezzo", &"arma", &"esplosivo", &"materiale", &"mobile"]:
		if def.tags.has(tag):
			return &"attrezzo"
	return &"attrezzo" if def.carry == &"ingombrante" else &"cosa"


static func _tags(def: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for t: Variant in def.get("tags", []):
		out.append(StringName(t))
	return out


static func is_odd(def: ItemDefinition) -> bool:
	if def.tags.has(&"cibo") or def.tags.has(&"chiave") or def.tags.has(&"carta"):
		return false
	if def.carry == &"ingombrante":
		return true
	for tag: StringName in [&"attrezzo", &"arma", &"materiale", &"trofeo", &"esplosivo", &"mobile"]:
		if def.tags.has(tag):
			return true
	return false


## Di chi chiedergli un'opinione: uno che il giocatore conosce e su cui chi chiede ha
## un'idea forte (bene o male). &"" se nessuno.
static func opinion_target(s: DialogueSession, now: float) -> StringName:
	var best := &""
	var best_strength := OPINION_REGARD
	for id: StringName in s.names:
		if id == s.mind.npc_id or id == AgentState.PLAYER_ID or not s.knowledge.knows_person(id):
			continue
		if not _askable(s.mind.story, PlayerStory.key(&"opinione", id), now):
			continue
		var strength := absf(s.mind.regard_for(id))
		if strength > best_strength:
			best_strength = strength
			best = id
	return best


# --- La domanda ----------------------------------------------------------------------

## Fa la domanda `pick` ({q, key, about}). Restituisce la battuta.
static func ask(s: DialogueSession, pick: Dictionary, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var q: StringName = pick["q"]
	var k: StringName = pick["key"]
	var about: StringName = pick.get("about", &"")
	s.curious = {"q": q, "key": k, "about": about, "doubt": false}
	s.curious_count += 1
	s.mind.story.last_asked = ctx.total_hours()
	var def := PlayerStory.question(q)
	var values := {"chi": MemoryText.name_of(about, s.names)}
	if q == &"in_mano":
		var item := odd_item(s)
		values["oggetto"] = MemoryText.that(item.display_name) if item != null else "quella cosa"
	# ha già sentito una risposta in giro: chiede se è vero
	var heard := String(s.mind.story.heard.get(k, ""))
	var line := ""
	if heard != "" and def.has("heard"):
		values["x"] = PlayerStory.x_of(q, heard)
		line = _say(s, StringName("chiede_%s" % (String(q) + "_sentito")), ctx, rng, String(def["heard"]), values)
	else:
		line = _say(s, StringName("chiede_%s" % q), ctx, rng, String(def["ask"]), values)
	# prima di una domanda profonda, un pensiero suo (Giacomo, 06/12/2026)
	if def.has("reflect"):
		line = "%s %s" % [_say(s, StringName("riflessione_%s" % q), ctx, rng, String(def["reflect"]), values), line]
	return line


static func _ask_doubt(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var story := s.mind.story
	var k: StringName = story.doubts[0]
	var q := PlayerStory.question_of(k)
	s.curious = {"q": q, "key": k, "about": PlayerStory.about_of(k), "doubt": true}
	s.curious_count += 1
	story.last_asked = ctx.total_hours()
	return _say_line(s, &"curioso_dubbio", ctx, rng, {"mio": PlayerStory.x_of(q, story.answer(k)), "sentito": PlayerStory.x_of(q, String(story.heard.get(k, "")))})


# --- Le righe ------------------------------------------------------------------------

## Le righe mentre aspetta la risposta.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var q: StringName = s.curious.get("q", &"")
	if bool(s.curious.get("doubt", false)):
		out.append(_row(DOUBT_KEEP, "A <<lei|te>> ho detto la verità."))
		out.append(_row(DOUBT_ADMIT, "Ho mentito a <<lei|te>>: è come dicono."))
		out.append(_row(MOVE_REFUSE, "Non sono affari <<suoi|tuoi>>."))
		return out
	var truth := PlayerStory.truth(s.knowledge, q)
	var kind := item_kind(ItemDefinition.find(s.curious.get("about", &""))) if q == &"in_mano" else &""
	for ans: Dictionary in PlayerStory.question(q).get("answers", []):
		if ans.has("for") and ans["for"] != kind:
			continue
		var label := String(ans["row"])
		if truth != "" and String(ans["id"]) == truth:
			label = "%s (la verità)" % label
		out.append(_row(StringName(ans["id"]), label))
	if truth.begins_with("="):
		out.push_front(_row(StringName(truth), "%s (la verità)" % truth.substr(1)))
	out.append(_row(MOVE_DODGE, "Lasciamo stare, è una storia lunga."))
	if q == &"opinione":
		out.append(_row(MOVE_REFUSE, "Preferisco non parlare degli altri."))
	else:
		out.append(_row(MOVE_REFUSE, "Non sono affari <<suoi|tuoi>>."))
	return out


static func _row(answer_id: StringName, label: String) -> DialogueOption:
	var o := DialogueOption.make(DialogueOption.Kind.CURIOUS, label)
	o.answer = answer_id
	return o


## Il giocatore ha scelto una riga. Restituisce la battuta.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	return reply(s, String(o.answer), ctx, rng)


## Il giocatore ha scritto la risposta. Restituisce la battuta.
static func answer_text(s: DialogueSession, text: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if PlayerStory.is_refusal(text):
		return reply(s, String(MOVE_REFUSE), ctx, rng)
	if bool(s.curious.get("doubt", false)):
		var t := KeywordReader.normalise(text)
		for word: String in ["mentito", "balla", "bugia", "ho mentito", "e vero quello", "hanno ragione"]:
			if t.contains(word):
				return reply(s, String(DOUBT_ADMIT), ctx, rng)
		return reply(s, String(DOUBT_KEEP), ctx, rng)
	var a := PlayerStory.read_answer(s.curious["q"], text)
	if a == "":
		return _say_line(s, &"curioso_non_capito", ctx, rng)
	return reply(s, a, ctx, rng)


## La frase scritta risponde alla domanda? Una domanda ("dov'è Ernesto?") no: il
## giocatore ha lasciato cadere la cosa.
static func is_answer(s: DialogueSession, text: String) -> bool:
	return bool(s.curious.get("doubt", false)) or not text.contains("?")


## La risposta `a` alla domanda aperta: ricordo, voce, affetto. Restituisce la battuta.
static func reply(s: DialogueSession, a: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var pending := s.curious
	s.curious = {}
	var q: StringName = pending.get("q", &"")
	var k: StringName = pending.get("key", q)
	var about: StringName = pending.get("about", &"")
	var now := ctx.total_hours()
	var mind := s.mind
	var story := mind.story
	var r := mind.relationship_with(AgentState.PLAYER_ID)
	if bool(pending.get("doubt", false)):
		return _clear_doubt(s, k, a, ctx, rng)
	if a == String(MOVE_DODGE):
		return _say_line(s, &"curioso_svicola", ctx, rng)
	if a == String(MOVE_REFUSE):
		story.told[k] = {"a": "", "h": now, "lie": false}
		if q == &"opinione":
			return _say_line(s, &"curioso_opinione_tace", ctx, rng)
		if interrogates(s):
			r.add_suspicion(REFUSE_SUSPICION)
			return _say_line(s, &"curioso_rifiuto_sospetto", ctx, rng)
		if mind.personality != null and CharacterTraits.is_reserved(mind.personality):
			return _say_line(s, &"curioso_rifiuto_riservato", ctx, rng)
		r.adjust(REFUSE_AFFECTION, 0.0)
		return _say_line(s, &"curioso_rifiuto", ctx, rng)
	if q == &"opinione":
		return _opinion(s, k, about, a, ctx, rng)
	var lie := PlayerStory.settle(s.knowledge, q, a)
	story.told[k] = {"a": a, "h": now, "lie": lie}
	var ans := PlayerStory.answer_def(q, a)
	s.remember(PlayerStory.VERB, PlayerStory.WEIGHT + float(ans.get("weight", 0.0)), PlayerStory.memory_object(k, a))
	# ha già sentito una versione in giro?
	var heard := String(story.heard.get(k, ""))
	if heard != "" and heard != a:
		r.add_suspicion(HEARD_OTHER_SUSPICION)
		return _say_line(s, &"curioso_sentito_no", ctx, rng, {"sentito": PlayerStory.x_of(q, heard)})
	PlayerTalk.gain_affection(mind, OPEN_AFFECTION, now)
	var def := PlayerStory.question(q)
	if def.get("kind", &"") == PlayerStory.TASTE:
		return _taste_reply(s, q, def, ans, ctx, rng)
	var taste := pleases(mind, ans)
	if taste > 0.2:
		r.adjust(PLEASE * taste, 0.0)
		return _say_line(s, &"curioso_bene", ctx, rng)
	if taste < -0.2:
		r.adjust(PLEASE * taste, 0.0)
		return _say_line(s, &"curioso_male", ctx, rng)
	if heard == a:
		return _say_line(s, &"curioso_sentito_si", ctx, rng)
	if ans.has("reply"):
		return _say(s, StringName("risposta_%s" % (String(q) + "_" + a)), ctx, rng, String(ans["reply"]), {})
	return _say_line(s, &"curioso_ok", ctx, rng)


## La risposta a una domanda di gusto: la pensate uguale (l'affetto sale) o no (scende).
static func _taste_reply(s: DialogueSession, q: StringName, def: Dictionary, ans: Dictionary, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var his := mind.personality.taste(_tags(def)) if mind.personality != null else 0
	var match_sign := int(ans.get("likes", 0)) * his
	var t: Dictionary = PlayerStory.TASTES[q]
	if match_sign > 0:
		mind.relationship_with(AgentState.PLAYER_ID).adjust(TASTE_AFFECTION, 0.0)
		return _say(s, StringName("gusto_%s" % (String(q) + "_uguale")), ctx, rng, String(t["same"]), {})
	if match_sign < 0:
		mind.relationship_with(AgentState.PLAYER_ID).adjust(-TASTE_AFFECTION, 0.0)
		return _say(s, StringName("gusto_%s" % (String(q) + "_diverso")), ctx, rng, String(t["other"]), {})
	return _say_line(s, &"curioso_ok", ctx, rng)


## Quanto la risposta piace a chi chiede, dai suoi valori: -1..1 (0 = indifferente).
static func pleases(mind: NpcMind, ans: Dictionary) -> float:
	var out := 0.0
	var p := mind.personality
	if p == null:
		return 0.0
	var likes: Dictionary = ans.get("pleases", {})
	for value: Variant in likes:
		var v := float(p.values.get(StringName(value), 50.0))
		out += (v - 50.0) / 50.0 * float(likes[value])
	return clampf(out, -1.0, 1.0)


static func _opinion(s: DialogueSession, k: StringName, about: StringName, a: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var now := ctx.total_hours()
	mind.story.told[k] = {"a": a, "h": now, "lie": false}
	var values := {"chi": MemoryText.name_of(about, s.names)}
	if a == "male":
		# l'ha detto: prima o poi lo sa anche lui (MindMemory, RumorExchange)
		s.remember(&"badmouthed", BADMOUTH_WEIGHT, about)
	var regard := mind.regard_for(about)
	var agree := (a == "bene" and regard >= OPINION_REGARD) or (a == "male" and regard <= -OPINION_REGARD)
	var disagree := (a == "bene" and regard <= -OPINION_REGARD) or (a == "male" and regard >= OPINION_REGARD)
	if agree:
		mind.relationship_with(AgentState.PLAYER_ID).adjust(OPINION_AGREE, 0.0)
		return _say_line(s, &"curioso_opinione_uguale", ctx, rng, values)
	if disagree:
		mind.relationship_with(AgentState.PLAYER_ID).adjust(OPINION_DISAGREE, 0.0)
		return _say_line(s, &"curioso_opinione_diversa", ctx, rng, values)
	return _say_line(s, &"curioso_ok", ctx, rng, values)


static func _clear_doubt(s: DialogueSession, k: StringName, a: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var story := mind.story
	story.doubts.erase(k)
	var r := mind.relationship_with(AgentState.PLAYER_ID)
	if a == String(DOUBT_KEEP):
		if s.rapport() >= KEEP_BELIEVE_FROM and story.caught < 2:
			r.add_suspicion(KEEP_BELIEVED)
			return _say_line(s, &"curioso_dubbio_creduto", ctx, rng)
		story.caught += 1
		r.add_suspicion(KEEP_DISBELIEVED)
		return _say_line(s, &"curioso_dubbio_no", ctx, rng)
	if a == String(DOUBT_ADMIT):
		# la versione giusta è quella che gira: adesso lui sa quella
		var q := PlayerStory.question_of(k)
		var heard := String(story.heard.get(k, ""))
		story.told[k] = {"a": heard, "h": ctx.total_hours(), "lie": PlayerStory.truth(s.knowledge, q) not in ["", heard]}
		r.adjust(ADMIT_AFFECTION, ADMIT_TRUST)
		return _say_line(s, &"curioso_dubbio_ammesso", ctx, rng)
	story.caught += 1
	r.add_suspicion(KEEP_DISBELIEVED)
	return _say_line(s, &"curioso_dubbio_affari", ctx, rng)


# --- Aiutanti ------------------------------------------------------------------------

static func _say_line(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	return _say(s, situation, ctx, rng, String(LINES[situation]), values)


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, fallback: String, values: Dictionary) -> String:
	var all := {Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	all.merge(values, true)
	return s.say_or(situation, ctx, rng, fallback, all)
