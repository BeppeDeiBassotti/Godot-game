class_name AskAbout
extends RefCounted
## "Chiedi di…" (logica pura, aiutante di DialogueSession come GoalTalk): il giocatore
## chiede a chiunque di una persona, di un posto o di una cosa che ha sentito, e
## l'abitante risponde con quello che pensa e ricorda davvero. Qui non c'è nessuna
## risposta scritta per argomento: si leggono stima, legami, ricordi, agenda e paure.
## Le parole passano da DialogueSession.say_or(): situazioni facoltative `chiedi_*`
## con ripiego in LINES. Vedi docs/schede/11_dialoghi.md, sezione 3.

## I posti di cui si può chiedere: id -> [nome, "dove" con la preposizione].
const PLACES := {
	&"piazzetta": ["La piazza", "in piazza"],
	&"osteria": ["L'osteria", "all'osteria"],
	&"chiesa": ["La chiesa", "in chiesa"],
	&"negozio": ["Il negozio", "al negozio"],
	&"municipio": ["Il municipio", "in municipio"],
	&"miniera": ["La miniera", "su alla miniera"],
	&"bosco": ["Il bosco", "nel bosco"],
	&"cascina": ["La cascina", "alla cascina"],
	&"pascolo": ["Il pascolo", "al pascolo"],
	&"fermata": ["La fermata", "alla fermata"],
}
## Posti senza una riga nel menu ma dove qualcuno può essere ("Dove trovo Ottavio?").
const ELSEWHERE := {
	&"stalla": "alla stalla", &"prato_capre": "al prato delle capre", &"imbocco_miniera": "su alla miniera",
	&"ambulatorio": "all'ambulatorio", &"caserma": "in caserma", &"baita_margaro": "su alla baita",
}
## Cos'è un posto, detto da chi non ha niente di suo da dirne: quello che sanno tutti.
const ABOUT := {
	&"piazzetta": "È il cuore del paese: la fontana, le panchine. Prima o poi ci passano tutti.",
	&"osteria": "Si mangia e si beve. La sera ci si ritrova mezzo paese.",
	&"chiesa": "La messa è al mattino, e la domenica ci va tutto il paese. La sera suona la campana.",
	&"negozio": "Pane, latte e il resto della spesa. La domenica è chiuso.",
	&"municipio": "Ci sono l'ufficio del sindaco e la scuola. La mattina si lavora, lì dentro.",
	&"miniera": "La miniera di talco, chiusa dall'ottantasei. Sta in cima ai tornanti, col cancello del Comune. Non c'è niente da vedere.",
	&"bosco": "Castagni in basso, larici più su. Di giorno ci si va volentieri. Di notte no.",
	&"cascina": "Ci sono la stalla e le bestie: mucche e capre.",
	&"pascolo": "Ci stanno le bestie quando è giornata. Erba, vento e campanacci.",
	&"fermata": "Ci passa la corriera per il fondovalle. Quando passa.",
}
## Domande che sopporta in una conversazione prima di averne abbastanza.
const PATIENCE := 4
## Sotto questa intesa non risponde alle domande sugli altri.
const REFUSES_BELOW := -20.0
## Da questa intesa ammette una cosa vera e scomoda su di sé.
const ADMITS_FROM := 30.0
## Da questa moralità la ammette comunque (non sa mentire).
const HONEST := 65.0
## Quanto resta credibile una voce quando uno che c'era dice che è stato un altro.
const WRONG_PERSON := 0.3
## Da qui in su un posto gli fa paura abbastanza da dirlo.
const DREADS := 0.3
## Da questa curiosità una domanda gli mette la pulce nell'orecchio.
const NOSY := 60.0
## Quanto vale, come voce, una cosa solo chiesta ("è vero che…?").
const QUESTION_RELIABILITY := 0.5
const TOO_MANY_SUSPICION := 3.0
const TRUE_ABOUT_ME_SUSPICION := 12.0

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"chiedi_rifiuto": "Degli altri con <<Lei|te>> non parlo.",
	&"chiedi_basta": "Quante domande. Per oggi basta così.",
	&"chiedi_dove_qui": "{chi}? È qui, basta guardare.",
	&"chiedi_dove_casa": "{chi}? A quest'ora sarà a casa sua.",
	&"chiedi_dove_posto": "{chi}? Sarà {luogo}, a quest'ora.",
	&"chiedi_dove_boh": "{chi}? Non ne ho idea.",
	&"chiedi_dove_rancore": "Non lo so e non mi interessa.",
	&"chiedi_dove_tace": "Con quella roba addosso? Non <<glielo|te lo>> dico di certo.",
	&"chiedi_legame_coppia": "Io e {chi} stiamo insieme. Ormai lo sa tutto il paese.",
	&"chiedi_legame_cotta": "{chi}… mi piace, ecco. Ma che resti tra noi.",
	&"chiedi_legame_ex": "Con {chi} è finita. Non <<mi faccia|farmi>> parlare.",
	&"chiedi_legame_rivale": "{chi} mi sta tra i piedi. E sa bene perché.",
	&"chiedi_legame_amico": "Con {chi} ci si vuole bene, da una vita.",
	&"chiedi_legame_famiglia": "{chi}? È {ruolo}. In famiglia ci si sopporta e ci si vuole bene.",
	&"chiedi_legame_rancore": "Con {chi} non ci parliamo. {motivo}, ecco perché.",
	&"chiedi_legame_tace": "Sono cose mie e di {chi}.",
	&"chiedi_legame_detesta": "{chi}? Non ci possiamo vedere, e lo sa tutto il paese.",
	&"chiedi_legame_detesta_segreto": "Che resti tra noi: con {chi} non ci posso stare. Ma in paese bisogna pur salutarsi.",
	&"chiedi_legame_niente": "Con {chi}? Ci si saluta. Niente di più.",
	&"chiedi_posto_paura": "{luogo}? Non ci vado volentieri, dopo quello che è successo.",
	&"chiedi_posto_piace": "{luogo}? Ci sto bene. Ci andrei tutti i giorni.",
	&"chiedi_posto_nonpiace": "{luogo}? Se posso, giro alla larga.",
	&"chiedi_posto_chiuso": "{luogo}? A quest'ora <<trova|trovi>> chiuso. Si apre alle {apre}.",
	&"chiedi_posto_lavoro": "{luogo}? Ci lavoro: lì faccio {mestiere}. Che c'è da sapere?",
	&"chiedi_posto_cosa": "{luogo}? {cosa}",
	&"chiedi_posto_vado": "{luogo}? Ci vado alle {ora}. Ho da fare: {impegno}.",
	&"chiedi_posto_chi": "{luogo}? Adesso ci <<trova|trovi>> {chi}.",
	&"chiedi_posto_mio": "È casa mia. Che c'è da sapere?",
	&"chiedi_posto_niente": "{luogo}? Un posto come un altro.",
	&"chiedi_vero_visto": "È vero. L'ho visto con i miei occhi.",
	&"chiedi_vero_visto_altrove": "È vero, l'ho visto io. Ma è stato {luogo}, non dove dicono.",
	&"chiedi_vero_altro": "No. Non è stato {chi}: è stato {altro}. L'ho visto con i miei occhi.",
	&"chiedi_vero_sentito": "L'ho sentito anch'io, da {fonte}. Sarà vero.",
	&"chiedi_vero_da_te": "Me l'<<ha|hai>> detto <<lei|tu>>. Io ne so quanto prima.",
	&"chiedi_vero_difende": "Di {chi}? Non ci credo, e non <<lo ripeta|ripeterlo>>.",
	&"chiedi_vero_boh": "Mai sentito. Chi lo dice?",
	&"chiedi_vero_pulce": "Mai sentito… Però, ora che me lo <<dice|dici>>…",
	&"chiedi_vero_tace": "Io non so niente.",
	&"chiedi_vero_ammette": "…È vero. Tanto vale dirlo.",
	&"chiedi_vero_nega": "Io? Ma figuriamoci. Chi mette in giro certe cose?",
	&"chiedi_vero_bugia": "È una bugia. E vorrei sapere chi la racconta.",
}


# --- Righe -------------------------------------------------------------------

## Vero se ha ancora voglia di rispondere a domande in questa conversazione.
static func willing(s: DialogueSession) -> bool:
	return s.asked < patience(s.mind.personality)


## Quante domande sopporta: chi è socievole o curioso di più, chi è riservato di meno.
static func patience(p: Personality) -> int:
	var n := PATIENCE
	if CharacterTraits.is_reserved(p):
		n -= 2
	elif p.sociability >= 65.0:
		n += 2
	return maxi(n, 2)


## L'elenco "Chiedi di…": i tre generi di cose di cui si può chiedere.
static func kinds(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if not s.people().is_empty():
		out.append(DialogueOption.make(DialogueOption.Kind.OPEN_PEOPLE, "…una persona"))
	if not s.askable_places.is_empty():
		out.append(DialogueOption.make(DialogueOption.Kind.OPEN_PLACES, "…un posto"))
	if not checkable(s).is_empty():
		out.append(DialogueOption.make(DialogueOption.Kind.OPEN_VERIFY, "…una cosa che ho sentito"))
	return out


## Le domande su `person`.
static func person_options(s: DialogueSession, person: StringName) -> Array[DialogueOption]:
	var who := MemoryText.name_of(person, s.names)
	var out: Array[DialogueOption] = []
	for row: Array in [
		[DialogueOption.Kind.PERSON, "Cosa <<pensa|pensi>> di %s?" % who],
		[DialogueOption.Kind.WHERE_IS, "Dove trovo %s?" % who],
		[DialogueOption.Kind.BOND_WITH, "In che rapporti siete, con %s?" % who],
	]:
		var o := DialogueOption.make(row[0], row[1])
		o.person = person
		out.append(o)
	return out


static func place_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for id: StringName in s.askable_places:
		var o := DialogueOption.make(DialogueOption.Kind.PLACE, "…%s?" % String(PLACES[id][0]).to_lower())
		o.place = id
		out.append(o)
	return out


static func verify_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for m in checkable(s):
		var o := DialogueOption.make(DialogueOption.Kind.VERIFY, "«È vero che %s?»" % MemoryText.describe(m, s.names))
		o.memory = m
		out.append(o)
	return out


## I posti di cui si può chiedere qui: quelli con un nome che esistono in questo mondo.
static func places(ctx: WorldContext) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in PLACES:
		if ctx.places.has(id):
			out.append(id)
	return out


## Le voci che il giocatore può chiedere di confermare a questo abitante: non quelle
## che gli ha raccontato lui, e una volta per conversazione.
static func checkable(s: DialogueSession) -> Array[Memory]:
	var out: Array[Memory] = []
	for m in s.knowledge.rumors.most_interesting(DialogueSession.MAX_TELL + 3):
		if s.checked.has(m.key()) or m.heard_from == s.mind.npc_id:
			continue
		# quello che sa solo perché gliel'ha detto il giocatore non lo può confermare
		var own := s.mind.memory.find_by_key(m.key())
		if own != null and own.source == Memory.Source.HEARD and own.heard_from == AgentState.PLAYER_ID:
			continue
		out.append(m)
		if out.size() >= DialogueSession.MAX_TELL:
			break
	return out


# --- Risposte ----------------------------------------------------------------

## Conta la domanda. Se ne ha abbastanza restituisce la battuta che chiude il
## capitolo (e un po' di sospetto: "fa troppe domande"); altrimenti "".
static func _count(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.asked += 1
	if s.asked <= patience(s.mind.personality):
		return ""
	s.mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(TOO_MANY_SUSPICION)
	return _say(s, &"chiedi_basta", ctx, rng)


## "Dove trovo…?": lo dice se lo sa e se gli va di dirlo.
static func where(s: DialogueSession, person: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var enough := _count(s, ctx, rng)
	if enough != "":
		return enough
	s.remember(&"asked_about", 0.0, person)
	var values := {"chi": MemoryText.name_of(person, s.names)}
	if s.rapport() < REFUSES_BELOW:
		return _say(s, &"chiedi_rifiuto", ctx, rng, values)
	var there := ctx.place_of(person)
	if there != &"" and there == ctx.place_of(s.mind.npc_id):
		return _say(s, &"chiedi_dove_qui", ctx, rng, values)
	# a uno armato non si dice dove trovare qualcuno a cui si tiene
	if s.armed_stance >= ArmedRules.Stance.WARY and s.mind.regard_for(person) >= 0.0:
		return _say(s, &"chiedi_dove_tace", ctx, rng, values)
	if s.mind.regard_for(person) < MindMemory.GRUDGE:
		return _say(s, &"chiedi_dove_rancore", ctx, rng, values)
	var info: PlaceInfo = ctx.places.get(there)
	# casa sua è anche quella dove abita con i suoi (Ines da Ernesto), e il suo letto
	if info != null and (info.owner_id == person or ctx.lives_at(person, info)):
		return _say(s, &"chiedi_dove_casa", ctx, rng, values)
	if PLACES.has(there) or ELSEWHERE.has(there):
		values["luogo"] = PLACES[there][1] if PLACES.has(there) else ELSEWHERE[there]
		return _say(s, &"chiedi_dove_posto", ctx, rng, values)
	return _say(s, &"chiedi_dove_boh", ctx, rng, values)


## "In che rapporti siete?": il legame vero (Bonds), detto o taciuto secondo il carattere.
static func bond(s: DialogueSession, person: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var text := _bond(s, person, ctx, rng)
	# chi sa un segreto di quella persona può lasciarsi scappare qualcosa (SecretSlip)
	if not s.over and s.last_situation != &"chiedi_rifiuto" and s.last_situation != &"chiedi_basta":
		var secret := SecretSlip.pick(s.mind, person, s.knowledge, s.knowledge.secrets_catalog())
		if secret != null:
			text = "%s %s" % [text, SecretSlip.say(s, secret, ctx, rng)]
	return text


static func _bond(s: DialogueSession, person: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var enough := _count(s, ctx, rng)
	if enough != "":
		return enough
	s.remember(&"asked_about", 0.0, person)
	var mind := s.mind
	var values := {"chi": MemoryText.name_of(person, s.names)}
	if s.rapport() < REFUSES_BELOW:
		return _say(s, &"chiedi_rifiuto", ctx, rng, values)
	var closed := CharacterTraits.is_reserved(mind.personality) or CharacterTraits.masks_feelings(mind.personality)
	match Bonds.kind(mind, person):
		Bonds.Kind.COUPLE:
			return _say(s, &"chiedi_legame_coppia", ctx, rng, values)
		Bonds.Kind.CRUSH:
			if closed or mind.regard_for(AgentState.PLAYER_ID) < WorldTalk.CONFIDES_FROM:
				# non lo dice: ma è una bugia, e in faccia per un attimo si vede
				s.lied()
				return _say(s, &"chiedi_legame_niente", ctx, rng, values)
			var crush := Memory.new()
			crush.subject = mind.npc_id
			crush.verb = Bonds.VERB_FANCIES
			crush.object = person
			crush.emotional_weight = 10.0
			crush.game_time = ctx.total_hours()
			s.knowledge.hear(crush.retold(mind.npc_id, 0.0, rng), ctx.total_hours())
			return _say(s, &"chiedi_legame_cotta", ctx, rng, values)
		Bonds.Kind.EX:
			return _say(s, &"chiedi_legame_ex", ctx, rng, values)
		Bonds.Kind.FAMILY:
			values["ruolo"] = Childhood.mine(mind.family[person])
			return _say(s, &"chiedi_legame_famiglia", ctx, rng, values)
		Bonds.Kind.FRIEND:
			return _say(s, &"chiedi_legame_amico", ctx, rng, values)
	var rel: Relationship = mind.relationships.get(person)
	if rel != null and rel.has_tag(Bonds.TAG_RIVAL):
		return _say(s, &"chiedi_legame_rivale", ctx, rng, values)
	if Loathing.hides(mind, person):
		# detesta di nascosto: lo ammette solo in confidenza, se no mente (e la faccia lo tradisce)
		if mind.regard_for(AgentState.PLAYER_ID) < WorldTalk.CONFIDES_FROM:
			s.lied()
			return _say(s, &"chiedi_legame_niente", ctx, rng, values)
		return _say(s, &"chiedi_legame_detesta_segreto", ctx, rng, values)
	if Loathing.detests(mind, person) and MindMemory.reasons(mind, person).is_empty():
		return _say(s, &"chiedi_legame_detesta", ctx, rng, values)
	if mind.regard_for(person) < MindMemory.GRUDGE:
		if closed:
			return _say(s, &"chiedi_legame_tace", ctx, rng, values)
		for m in MindMemory.reasons(mind, person):
			if MindMemory.contribution(mind, m) < 0.0:
				# il motivo del rancore è una voce che adesso il giocatore conosce
				values["motivo"] = _capital(MemoryText.describe(m, s.names))
				s.knowledge.hear(m.retold(mind.npc_id, 0.0, rng), ctx.total_hours())
				return _say(s, &"chiedi_legame_rancore", ctx, rng, values)
		return _say(s, &"chiedi_legame_tace", ctx, rng, values)
	return _say(s, &"chiedi_legame_niente", ctx, rng, values)


## "Cosa mi dice di… (un posto)?": paura, gusti, orari, quando ci va, chi c'è adesso.
static func place(s: DialogueSession, place_id: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var enough := _count(s, ctx, rng)
	if enough != "":
		return enough
	var mind := s.mind
	var names: Array = PLACES.get(place_id, [MemoryText.pretty(place_id).capitalize(), MemoryText.pretty(place_id)])
	var values := {"luogo": names[0]}
	var info: PlaceInfo = ctx.places.get(place_id)
	if place_id == mind.home_place or ctx.lives_at(mind.npc_id, info):
		return _say(s, &"chiedi_posto_mio", ctx, rng, values)
	if mind.workplaces.has(place_id):
		# del posto dove lavora parla da chi ci lavora, non da uno che ne ha paura
		values["mestiere"] = _job(String(mind.workplaces[place_id]))
		return _say(s, &"chiedi_posto_lavoro", ctx, rng, values)
	if MindMemory.dread(mind, place_id) >= DREADS:
		return _say(s, &"chiedi_posto_paura", ctx, rng, values)
	if info != null and not info.is_open(ctx.hour):
		values["apre"] = Agenda.clock(info.open_hour)
		return _say(s, &"chiedi_posto_chiuso", ctx, rng, values)
	if ctx.place_of(mind.npc_id) == place_id:
		var others: Array[String] = []
		for id in ctx.people_at(place_id, mind.npc_id):
			if id != AgentState.PLAYER_ID:
				others.append(MemoryText.name_of(id, s.names))
		if not others.is_empty():
			values["chi"] = " e ".join(others)
			return _say(s, &"chiedi_posto_chi", ctx, rng, values)
	var visit := next_visit(mind, place_id, ctx.total_hours())
	if not visit.is_empty():
		values["ora"] = Agenda.clock(float(visit["start"]))
		values["impegno"] = LineGrammar.lower_label(String(visit["label"]))
		return _say(s, &"chiedi_posto_vado", ctx, rng, values)
	if mind.personality.dislikes.has(place_id):
		return _say(s, &"chiedi_posto_nonpiace", ctx, rng, values)
	if mind.personality.likes.has(place_id):
		return _say(s, &"chiedi_posto_piace", ctx, rng, values)
	if ABOUT.has(place_id):
		values["cosa"] = ABOUT[place_id]
		return _say(s, &"chiedi_posto_cosa", ctx, rng, values)
	return _say(s, &"chiedi_posto_niente", ctx, rng, values)


## Il prossimo impegno aperto di oggi che lo porta in `place_id` (voce d'agenda), o {}.
static func next_visit(mind: NpcMind, place_id: StringName, now: float) -> Dictionary:
	for e in mind.agenda.entries:
		if not Agenda.is_open(e) or float(e["start"]) < now:
			continue
		if e.has("place") and StringName(e["place"]) == place_id:
			return e
		for a in mind.actions:
			if a.target_place == place_id and (e["actions"] as Array).has(String(a.id)):
				return e
	return {}


## "È vero che…?": conferma, smentisce, difende, tace o mente, secondo quello che sa
## e quello che è. Una conferma resta al giocatore (PlayerKnowledge.confirm) e rende
## la voce più credibile quando la racconta ad altri.
static func verify(s: DialogueSession, m: Memory, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.checked.append(m.key())
	var enough := _count(s, ctx, rng)
	if enough != "":
		return enough
	var mind := s.mind
	var rel := mind.relationship_with(AgentState.PLAYER_ID)
	var values := {"chi": MemoryText.name_of(m.subject, s.names)}
	if m.subject == mind.npc_id:
		return _about_me(s, m, rel, ctx, rng)
	var own := mind.memory.find_by_key(m.key())
	if SocialTalk.protects(mind, m):
		rel.adjust(-1.0, 0.0)
		return _say(s, &"chiedi_vero_difende", ctx, rng, values)
	if own == null:
		var other := _seen_version(mind, m)
		if other != null:
			# lui ha visto com'è andata: la voce ha sbagliato persona
			m.reliability *= WRONG_PERSON
			s.knowledge.hear(other.retold(mind.npc_id, 0.0, rng), ctx.total_hours())
			s.knowledge.confirm(other.key(), mind.npc_id, true)
			values["altro"] = MemoryText.name_of(other.subject, s.names)
			return _say(s, &"chiedi_vero_altro", ctx, rng, values)
		if mind.personality.curiosity >= NOSY or CharacterTraits.gossip_factor(mind.personality) > 1.0:
			# una domanda è già mezza voce: chi è curioso se la segna
			var heard := m.retold(AgentState.PLAYER_ID, 0.0, rng)
			heard.reliability = m.reliability * QUESTION_RELIABILITY
			mind.memory.add(heard)
			return _say(s, &"chiedi_vero_pulce", ctx, rng, values)
		return _say(s, &"chiedi_vero_boh", ctx, rng, values)
	if CharacterTraits.is_reserved(mind.personality) and s.rapport() < WorldTalk.CONFIDES_FROM:
		s.lied()
		return _say(s, &"chiedi_vero_tace", ctx, rng, values)
	var seen := own.source == Memory.Source.SEEN
	if not seen and own.heard_from == AgentState.PLAYER_ID:
		# una conferma in tondo non vale: lo sa solo perché gliel'ha detto il giocatore
		return _say(s, &"chiedi_vero_da_te", ctx, rng, values)
	s.knowledge.confirm(m.key(), mind.npc_id, seen)
	if seen:
		if m.place != &"" and own.place != &"" and own.place != m.place:
			# la voce ha sbagliato posto: chi c'era lo rimette a posto
			m.place = own.place
			m.distorted.erase(RumorDistortion.PLACE)
			values["luogo"] = Claim.place_phrase(own.place, s.names)
			return _say(s, &"chiedi_vero_visto_altrove", ctx, rng, values)
		return _say(s, &"chiedi_vero_visto", ctx, rng, values)
	values["fonte"] = MemoryText.name_of(own.heard_from, s.names) if own.heard_from != &"" else "qualcuno"
	return _say(s, &"chiedi_vero_sentito", ctx, rng, values)


## La stessa cosa che `mind` ha visto fare a un altro (la voce ha sbagliato persona), se
## è disposto a dirlo: non il male di chi stima, e non lui stesso. O null.
static func _seen_version(mind: NpcMind, m: Memory) -> Memory:
	for other in RumorDistortion.other_versions(mind.memory, m):
		if other.source == Memory.Source.SEEN and other.subject != mind.npc_id and not SocialTalk.protects(mind, other):
			return other
	return null


## Una voce su di lui, chiesta in faccia.
static func _about_me(s: DialogueSession, m: Memory, rel: Relationship, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	if not m.is_true:
		rel.adjust(-2.0, 0.0)
		return _say(s, &"chiedi_vero_bugia", ctx, rng)
	if m.emotional_weight >= 0.0:
		s.knowledge.confirm(m.key(), mind.npc_id, true)
		return _say(s, &"chiedi_vero_ammette", ctx, rng)
	rel.add_suspicion(TRUE_ABOUT_ME_SUSPICION)
	var honest := mind.personality.morality >= HONEST and not CharacterTraits.masks_feelings(mind.personality)
	if honest or s.rapport() >= ADMITS_FROM:
		s.knowledge.confirm(m.key(), mind.npc_id, true)
		return _say(s, &"chiedi_vero_ammette", ctx, rng)
	s.lied()
	return _say(s, &"chiedi_vero_nega", ctx, rng)


## "ostessa" -> "l'ostessa", "maestra" -> "la maestra", "parroco" -> "il parroco".
static func _job(title: String) -> String:
	if title == "":
		return "il mio mestiere"
	if title.left(1) in ["a", "e", "i", "o", "u"]:
		return "l'" + title
	return ("la " if title.ends_with("a") else "il ") + title


static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	values[Challenge.LISTENER] = Challenge.LISTENER_PLAYER
	return s.say_or(situation, ctx, rng, LINES[situation], values)
