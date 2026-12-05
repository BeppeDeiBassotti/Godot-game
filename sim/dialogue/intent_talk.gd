class_name IntentTalk
extends RefCounted
## Le intenzioni sociali nel dialogo con il giocatore (logica pura, aiutante di
## DialogueSession come GoalTalk e GrudgeTalk): quando gli parli, l'NPC dice per prima
## cosa quello che aveva in mente per te (un grazie, una sfuriata, una pace), ti parla
## male di chi non sopporta, o ti chiede una mano per quello che gli manca.
## Le regole stanno in SocialIntentions; qui ci sono le battute e le righe.
## Vedi docs/schede/08_intenzioni_sociali.md, sezione 3.

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"intento_grazie": "<<Aspetti, glielo|Aspetta, te lo>> volevo dire: grazie. Non mi scordo che {motivo}.",
	&"intento_sfuriata": "Proprio <<lei|tu>>. Non mi sono scordato che {motivo}, e non mi è andata giù.",
	&"intento_pace": "<<Senta|Senti>>. Tra noi è andata storta, ma non mi va di portarmela dietro. Pietra sopra.",
	&"intento_maldicenza": "E un consiglio: occhio a {chi}. Si sa che {voce}.",
	&"intento_chiede": "<<Senta, se le|Senti, se ti>> capita tra le mani {oggetto}, a me servirebbe proprio.",
	&"intento_invito": "Stasera verso le {ora} sono all'osteria. Se <<le|ti>> va, beviamo un bicchiere.",
	&"intento_corte": "<<Senta|Senti>>… stasera verso le {ora} sono all'osteria. Mi farebbe piacere se <<venisse|venissi>>. Ecco, l'ho detto.",
	&"intento_gioca": "Dopo giochiamo? Io sono in piazza.",
	&"invito_si": "Bene. <<L'aspetto|Ti aspetto>>.",
	&"invito_no": "Sarà per un'altra volta.",
	&"intento_ritrovo": "<<Lo sa|Lo sai>>? Stasera c'è la {cosa}, verso le {ora}. <<Venga anche lei|Vieni anche tu>>, c'è tutto il paese.",
	&"intento_sospetto": "<<Glielo|Te lo>> dico in faccia: da quando è sparita {cosa} io penso a <<lei|te>>. Se <<c'entra|c'entri>>, lo vengo a sapere.",
	&"intento_chiama": "Ehi! <<Aspetti|Aspetta>> un momento.",
	&"promessa_si": "<<La|Ti>> ringrazio. Ci conto.",
	&"promessa_no": "Pazienza, mi arrangio.",
}
## Il bene ricevuto, detto in faccia ("non mi scordo che...").
const GOOD_TURNS := {
	&"gave": "mi <<ha|hai>> portato quello che mi serviva",
	&"comforted": "mi <<è|sei>> stato vicino",
	&"helped": "mi <<ha|hai>> dato una mano",
	&"kept_company": "<<è|sei>> venuto a bere un bicchiere con me",
}
const SOMETHING_GOOD := "<<è|sei>> stato gentile con me"
## Stima minima per chiedere una mano al giocatore, e intesa minima per sparlare con lui.
const ASKS_FROM := 5.0
const GOSSIPS_FROM := 0.0
## Giorni per mantenere una promessa, e cosa vale mantenerla (affetto, fiducia).
const PROMISE_DAYS := 2
const KEPT_AFFECTION := 3.0
const KEPT_TRUST := 6.0
## Le intenzioni per cui va incontro al giocatore, se sono nello stesso luogo, e ogni
## quante ore di gioco al massimo ci riprova.
const APPROACH: Array[StringName] = [Intention.THANK, Intention.TELL_OFF, Intention.MAKE_PEACE, Intention.BE_WITH, Intention.COURT]
## Le intenzioni che con il giocatore diventano un invito per la sera.
const INVITES: Array[StringName] = [Intention.BE_WITH, Intention.COURT]
const APPROACH_EVERY_HOURS := 3.0
## Un sospetto si dice in faccia solo finché pesa almeno così (dopo che la cosa si è
## chiarita resta un quarto e non se ne parla più).
const SUSPICION_SAID_BELOW := -10.0
## Con un impegno in corso almeno così importante non si muove per andargli incontro.
const TOO_IMPORTANT := 0.7
## Peso del ricordo di una promessa non mantenuta: più di un semplice no (che non pesa).
const BROKEN_PROMISE := -25.0


## Quello che l'NPC aggiunge al saluto perché ce l'aveva in mente, o "". Lo dice una
## volta: l'intenzione verso il giocatore si chiude qui.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var held := mind.intentions.toward(AgentState.PLAYER_ID)
	var why := mind.memory.find_by_key(held.reason) if held != null and held.reason != "" else null
	if held != null and INVITES.has(held.kind) and Childhood.is_child(mind):
		# un bambino non invita a bere un bicchiere: chiede di giocare, e finisce lì
		SocialIntentions.done(mind, held.kind, AgentState.PLAYER_ID, ctx.day)
		return _say(s, &"intento_gioca", ctx, rng)
	if held != null and INVITES.has(held.kind):
		var start := SocialIntentions.evening_slot(mind, null, ctx.total_hours())
		if start >= 0.0:
			s.pending_invite = start
			s.invite_kind = held.kind
			SocialIntentions.done(mind, held.kind, AgentState.PLAYER_ID, ctx.day)
			# chi ha un debole per te lo chiede in un altro modo
			return _say(s, &"intento_corte" if held.kind == Intention.COURT else &"intento_invito", ctx, rng, {"ora": Agenda.clock(start)})
	if held != null and SocialIntentions.SPOKEN.has(held.kind):
		var situation := &"intento_pace"
		var values := {}
		match held.kind:
			Intention.THANK:
				situation = &"intento_grazie"
				values = {"motivo": GOOD_TURNS.get(why.verb if why != null else &"", SOMETHING_GOOD)}
			Intention.TELL_OFF:
				situation = &"intento_sfuriata"
				values = {"motivo": GrudgeTalk.TO_YOUR_FACE.get(why.verb if why != null else &"", GrudgeTalk.SOMETHING)}
				MindMemory.vent(mind, AgentState.PLAYER_ID)
			Intention.MAKE_PEACE:
				SocialIntentions.forgive(mind, AgentState.PLAYER_ID)
		SocialIntentions.done(mind, held.kind, AgentState.PLAYER_ID, ctx.day)
		return _say(s, situation, ctx, rng, values)
	var doubt := _suspicion(mind)
	if doubt != null:
		mind.intentions.asked[doubt.id] = ctx.day  # glielo dice una volta sola
		return _say(s, &"intento_sospetto", ctx, rng, {"cosa": MemoryText.pretty(doubt.object).capitalize()})
	var feast := _gathering_today(mind, ctx)
	if not feast.is_empty() and mind.regard_for(AgentState.PLAYER_ID) >= SocialIntentions.GATHER_FROM and int(mind.intentions.asked.get(&"ritrovo", 0)) < ctx.day:
		mind.intentions.asked[&"ritrovo"] = ctx.day  # glielo dice una volta sola
		return _say(s, &"intento_ritrovo", ctx, rng, {"cosa": String(feast["label"]), "ora": Agenda.clock(float(feast["start"]))})
	var dirt := _gossip(s, rng)
	if dirt != null:
		return _say(s, &"intento_maldicenza", ctx, rng, {"chi": MemoryText.name_of(dirt.subject, s.names), "voce": MemoryText.describe(dirt, s.names)})
	var item := _wanted_item(s, ctx.day)
	if item != &"":
		s.pending_ask = item
		mind.intentions.asked[item] = ctx.day
		return _say(s, &"intento_chiede", ctx, rng, {"oggetto": MemoryText.pretty(item)})
	return ""


## Il sospetto che questa mente ha messo sul giocatore (ricordo `suspected` nato da lei,
## ancora intero) e che non gli ha ancora detto: così il giocatore sa perché lo guarda
## storto. Dopo che l'animale è tornato non lo dice più.
static func _suspicion(mind: NpcMind) -> Memory:
	for m in mind.memory.memories:
		if m.verb == StoryEffect.SUSPECTED and m.subject == AgentState.PLAYER_ID and m.origin == mind.npc_id \
				and m.emotional_weight <= SUSPICION_SAID_BELOW and not mind.intentions.asked.has(m.id):
			return m
	return null


## Il ritrovo di paese a cui va stasera (voce d'agenda con `event` ancora aperta), o vuoto.
static func _gathering_today(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	for e in mind.agenda.entries:
		if e.has("event") and int(e["day"]) == ctx.day and e["outcome"] == "PENDING" and ctx.total_hours() < float(e["start"]) + float(e["duration"]):
			return e
	return {}


## Le righe per rispondere alla richiesta di una mano, finché è in sospeso.
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.pending_invite >= 0.0:
		out.append(DialogueOption.make(DialogueOption.Kind.INVITE_YES, "Volentieri, ci sarò."))
		out.append(DialogueOption.make(DialogueOption.Kind.INVITE_NO, "Stasera non posso."))
	if s.pending_ask != &"":
		out.append(DialogueOption.make(DialogueOption.Kind.PROMISE_YES, "Ci penso io: %s." % MemoryText.pretty(s.pending_ask)))
		out.append(DialogueOption.make(DialogueOption.Kind.PROMISE_NO, "Non posso, mi spiace."))
	return out


## Il giocatore risponde alla richiesta. Un sì è una promessa con una scadenza
## (SocialIntentions.update la controlla); un no non costa niente.
static func answer(s: DialogueSession, yes: bool, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if yes:
		s.mind.intentions.promises[s.pending_ask] = ctx.day + PROMISE_DAYS
	s.pending_ask = &""
	return _say(s, &"promessa_si" if yes else &"promessa_no", ctx, rng)


## Il giocatore risponde all'invito. Con un sì la serata entra nell'agenda dell'NPC
## (voce con `with` = giocatore): se poi non si presenta, se lo ricorda. Un no non costa.
static func answer_invite(s: DialogueSession, yes: bool, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if yes:
		SocialIntentions.book_date(s.mind, AgentState.PLAYER_ID, "il forestiero", s.pending_invite)
	elif s.invite_kind == Intention.COURT:
		Bonds.turned_down(s.mind, AgentState.PLAYER_ID)  # un no a chi ci sperava brucia
	s.pending_invite = -1.0
	return _say(s, &"invito_si" if yes else &"invito_no", ctx, rng)


## Vero se adesso l'NPC andrebbe incontro al giocatore: ha qualcosa da dirgli, sono
## nello stesso luogo, non dorme, non ha un impegno importante in corso e non ci ha appena provato.
## Il corpo (actors/npc/npc_approach.gd) fa solo la strada e chiama.
static func wants_to_approach(mind: NpcMind, npc_place: StringName, player_place: StringName, now: float) -> bool:
	var held := mind.intentions.toward(AgentState.PLAYER_ID)
	if held == null or not APPROACH.has(held.kind) or now < mind.intentions.next_approach:
		return false
	if npc_place == &"" or npc_place != player_place:
		return false
	if INVITES.has(held.kind) and SocialIntentions.evening_slot(mind, null, now) < 0.0:
		return false  # per stasera è tardi: l'invito lo farà un altro giorno
	# due parole non fanno saltare l'orto, ma dalla messa non si alza
	var due := mind.agenda.due(now)
	if not due.is_empty() and float(due["importance"]) >= TOO_IMPORTANT:
		return false
	return not mind.is_asleep() and not PlayerTalk.is_busy(mind)


## Ci ha provato (gli ha parlato, o il giocatore se n'è andato): per un po' non insiste.
static func approach_ended(mind: NpcMind, now: float) -> void:
	mind.intentions.next_approach = now + APPROACH_EVERY_HOURS


## La battuta con cui lo chiama da lontano.
static func call_line(mind: NpcMind, books: Array[PhraseBook], ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var text := PlayerTalk.say(books, &"intento_chiama", mind, ctx, rng)
	return text if text != "" else LineGrammar.render(String(LINES[&"intento_chiama"]), mind, rng, LineGrammar.PLAYER, true)


## Il giocatore ha portato `item`: se l'aveva promesso, la promessa è mantenuta.
static func item_brought(mind: NpcMind, item: StringName) -> void:
	if mind.intentions.promises.has(item):
		mind.intentions.promises.erase(item)
		mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(KEPT_AFFECTION, KEPT_TRUST)


## Il peggio che sa di qualcuno di cui vuole parlare male e che il giocatore non sa
## ancora: glielo dice (entra tra le voci che il giocatore conosce). Null se niente.
static func _gossip(s: DialogueSession, rng: RandomNumberGenerator) -> Memory:
	if s.rapport() < GOSSIPS_FROM:
		return null
	for i in s.mind.intentions.of_kind(Intention.BADMOUTH):
		if i.toward == AgentState.PLAYER_ID:
			continue
		for m in MindMemory.reasons(s.mind, i.toward, 3):
			if MindMemory.contribution(s.mind, m) >= 0.0 or s.knowledge.rumors.knows(m.key()):
				continue
			s.knowledge.hear(m.retold(s.mind.npc_id, 0.0, rng), s.mind._now)
			return m
	return null


## L'oggetto che gli manca per un obiettivo e che chiederebbe al giocatore oggi: lo
## stima abbastanza, non è uno che si tiene i suoi guai, non l'ha già chiesto oggi né
## ha già una promessa in sospeso.
static func _wanted_item(s: DialogueSession, day: int) -> StringName:
	var mind := s.mind
	if mind.regard_for(AgentState.PLAYER_ID) < ASKS_FROM or GoalTalk.keeps_to_self(mind, s.rapport()):
		return &""
	for g in mind.goals.open_goals():
		var step := mind.goals.current_step(g)
		if step == null or step.needs_item == &"" or mind.agent.inventory.count(step.needs_item) >= step.needs_count:
			continue
		if mind.intentions.promises.has(step.needs_item) or int(mind.intentions.asked.get(step.needs_item, 0)) == day:
			continue
		return step.needs_item
	return &""


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	return s.say_or(situation, ctx, rng, LINES[situation], values)
