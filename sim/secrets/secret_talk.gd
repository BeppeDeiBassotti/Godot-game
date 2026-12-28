class_name SecretTalk
extends RefCounted
## Le leve sui segreti nel dialogo (scheda 18, sezione 5; logica pura, aiutante di
## DialogueSession come PressTalk). Con chi è dentro a un segreto che il giocatore almeno
## sospetta compare "Quello che so…": si sceglie il segreto e poi cosa farne.
##   - metterglielo davanti: se riesce ammette (il giocatore adesso lo sa);
##   - promettere il silenzio: un patto, e fiducia in proporzione a quanto rischia;
##   - ricattarlo: se riesce paga, e resta il fatto (`blackmailed`); se non riesce ti
##     caccia, ti sfida o, se il segreto è scuro e ha fegato, passa alle mani.
## I patti stanno nel SecretBook (chiave segreto@abitante). Dirlo in giro è la riga
## "Ho sentito una cosa…" che c'è già: qui il fatto diventa raccontabile (`make_tellable`)
## e chi aveva la tua promessa viene tradito (`told_around`).
## Con l'appuntato la stessa riga serve a denunciare: i segreti degli altri che il
## giocatore sa e che sono reati. Con la prova in mano ci crede di sicuro.

const CONFRONT := &"confront"
const SILENCE := &"silence"
const BLACKMAIL := &"blackmail"
const DENOUNCE := &"denounce"
## Le due risposte all'offerta di chi vuole comprarsi il silenzio.
const TAKE := &"take"
const DECLINE := &"decline"
## Voce di SecretBook.fired: l'offerta l'ha già fatta (una volta sola per segreto).
const OFFERED := &"offerta"
## Verbi dei ricordi (soggetto = il giocatore, oggetto = l'abitante).
const VERB_BLACKMAIL := &"blackmailed"
const VERB_BETRAYED := &"betrayed_secret"
const WEIGHT_BLACKMAIL := -40.0
const WEIGHT_BETRAYED := -45.0
## Un bambino ricattato pesa il doppio (come Justice.CHILD_FACTOR).
const CHILD_FACTOR := 2.0
## I patti.
const PACT_SILENCE := "silenzio"
const PACT_BLACKMAIL := "ricatto"
## Metterglielo davanti: da dove parte la probabilità, per quanto ne sa il giocatore.
const CONFRONT_BASE := {SecretRules.Level.SUSPECT: 0.2, SecretRules.Level.KNOWS: 0.55, SecretRules.Level.PROOF: 0.9}
## Ricattare: senza una prova in mano è più difficile; ogni richiesta dopo la prima pesa.
const BLACKMAIL_BASE := {SecretRules.Level.KNOWS: 0.45, SecretRules.Level.PROOF: 0.7}
const BLACKMAIL_AGAIN := 0.2
## Denunciare: con una prova l'appuntato si muove di sicuro; a parole dipende da quanto
## si fida, e la sua convinzione resta appena sopra la soglia di Justice.
const DENOUNCE_BASE := 0.35
const PROOF_RELIABILITY := 0.95
const WORD_RELIABILITY := 0.6
## Voce di SecretBook.fired: questo segreto il giocatore l'ha denunciato.
const DENOUNCED := &"denunciato"
## Quanto chiede il giocatore (euro): metà della posta, tra questi due.
const MIN_PRICE := 10
const MAX_PRICE := 50
## Cosa costa ai rapporti.
const CONFRONT_SUSPICION := 10.0
const DENIED_SUSPICION := 15.0
const BLACKMAIL_AFFECTION := -15.0
const BLACKMAIL_TRUST := -25.0
## La promessa: stima e fiducia in su, in proporzione alla posta.
const SILENCE_AFFECTION := 0.15
const SILENCE_TRUST := 0.3
## Situazioni di frasario (facoltative) con la battuta di ripiego.
const LINES := {
	&"segreto_ammette": "…Va bene. È vero. Adesso <<lo sa|lo sai>>. Cosa <<vuole|vuoi>> farne?",
	&"segreto_nega": "Io? Ma no. Chi <<le|ti>> ha messo in testa una cosa così?",
	&"segreto_nega_basta": "Basta con questa storia. Non ho altro da dire.",
	&"segreto_grato": "…Grazie. Non me lo dimentico. Davvero.",
	&"segreto_gia_promesso": "Me l'<<ha|hai>> già detto. Mi fido. Non <<mi faccia|farmi>> pentire.",
	&"ricatto_paga": "Tenga. {soldi}. E adesso sparisca, e che resti tra noi.",
	&"ricatto_niente": "Non ho un soldo addosso. Che cosa <<vuole|vuoi>> che <<le|ti>> dia?",
	&"ricatto_rifiuta": "Da me non <<avrà|avrai>> niente. Vada a raccontarlo a chi <<vuole|vuoi>>. Fuori.",
	&"ricatto_sfida": "<<Lo dica|Dillo>> pure. Vediamo a chi credono, a me o a un forestiero.",
	&"segreto_offre": "Senta… quella cosa che sa. Le do {soldi}, e non ne parliamo più. Con nessuno. Va bene?",
	&"segreto_offerta_si": "Ecco. {soldi}. E io e <<lei|te>> non ci siamo mai detti niente.",
	&"segreto_offerta_no": "Come <<vuole|vuoi>>. Ma allora… allora mi <<dica|dici>> cosa <<vuole|vuoi>> da me.",
	&"denuncia_presa": "Questa è una cosa seria. Metto a verbale. Da qui in avanti ci penso io.",
	&"denuncia_parole": "Parole. Senza una prova in mano io non mi muovo. Mi porti qualcosa.",
	&"ricatto_mani": "A me queste cose non si fanno. Adesso <<gliela|te la>> faccio passare io, la voglia.",
}
const LABELS := {
	CONFRONT: "(Mettiglielo davanti) «So come stanno le cose. <<Me lo dica lei|Dimmelo tu>>.»",
	SILENCE: "(Prometti il silenzio) «Con me è al sicuro. Non lo saprà nessuno.»",
	TAKE: "Va bene. Resta tra noi.",
	DECLINE: "Tenga i suoi soldi. Non li voglio.",
	DENOUNCE: "(Denuncia) «Appuntato, devo dirle una cosa su {persona}.»",
	BLACKMAIL: "(Ricatta) «Sarebbe un peccato se si sapesse in giro. Diciamo {soldi}.»",
}


## I segreti in cui questo abitante è dentro e che il giocatore almeno sospetta.
static func secrets(s: DialogueSession) -> Array[Secret]:
	var out: Array[Secret] = []
	if s.knowledge == null:
		return out
	var carried := SecretRules.carried_ids(s.player_agent)
	for secret in s.knowledge.secrets_catalog().all():
		if secret.draft or not secret.has_fact():
			continue
		var lvl := SecretRules.level(s.knowledge, secret, carried)
		if secret.holders().has(s.mind.npc_id):
			if lvl >= SecretRules.Level.SUSPECT:
				out.append(secret)
		elif lvl >= SecretRules.Level.KNOWS and can_denounce(s, secret):
			out.append(secret)
	return out


## Davanti c'è chi fa rispettare la legge, il segreto è un reato e lui non lo sa ancora.
static func can_denounce(s: DialogueSession, secret: Secret) -> bool:
	if not (s.mind.workplaces.has(Justice.OFFICER_PLACE) or s.mind.workplaces.has(String(Justice.OFFICER_PLACE))):
		return false
	if not (Justice.ARREST_HOURS.has(secret.fact_verb) or Justice.fine_for(secret.fact_verb) > 0):
		return false
	var own := s.mind.memory.find_by_key(secret.fact_key())
	return own == null or not Justice.credible(own)


## La riga nell'elenco principale.
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.secret_offer == null and not secrets(s).is_empty():
		out.append(DialogueOption.make(DialogueOption.Kind.OPEN_SECRET, "Quello che so…"))
	return out


## Le due risposte all'offerta in sospeso, in cima all'elenco.
static func offer_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.secret_offer != null:
		out.append(_lever(TAKE, s.secret_offer, LABELS[TAKE]))
		out.append(_lever(DECLINE, s.secret_offer, LABELS[DECLINE]))
	return out


## Il ricatto alla rovescia: chi sa che il giocatore sa, non ha la sua promessa, ha poco
## fegato e qualche soldo, la prima volta che gli parla gli offre dei soldi perché stia
## zitto. Una volta sola per segreto. Restituisce la battuta, o "".
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if s.knowledge == null or Childhood.is_child(s.mind) or Persuasion.threat_courage(s, ctx) >= Assault.FIGHT_AT:
		return ""
	for secret in s.knowledge.secrets_catalog().all():
		if secret.draft or not secret.has_fact() or secret.owner_id != s.mind.npc_id or not admitted(s, secret):
			continue
		if not pact_of(s, secret).is_empty() or s.secret_book.has_fired(secret.id, OFFERED):
			continue
		if SecretAftermath.worry(s.secret_book, secret, s.mind.npc_id, 0.0, true) < SecretAftermath.SUSPEND_AT or s.mind.agent.money < price(secret):
			continue
		s.secret_book.fire(secret.id, OFFERED)
		s.secret_offer = secret
		return _say(s, &"segreto_offre", secret, ctx, rng, {"soldi": Money.text(price(secret))})
	return ""


## Il giocatore risponde all'offerta. Se accetta è una promessa pagata: romperla è un
## tradimento come l'altra. Se rifiuta non costa niente, e lui resta in pensiero.
static func answer_offer(s: DialogueSession, yes: bool, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var secret := s.secret_offer
	s.secret_offer = null
	if secret == null:
		return ""
	if not yes:
		return _say(s, &"segreto_offerta_no", secret, ctx, rng)
	var amount := price(secret)
	if not Money.pay(s.mind.agent, ctx.player, amount):
		return _say(s, &"ricatto_niente", secret, ctx, rng)
	s.secret_book.pacts[pact_key(secret, s.mind.npc_id)] = {"kind": PACT_SILENCE, "hour": ctx.total_hours(), "paid": amount}
	return _say(s, &"segreto_offerta_si", secret, ctx, rng, {"soldi": Money.text(amount)})


## Un segreto per riga: chi lo sa vede il titolo vero, chi sospetta quello vago.
static func pick_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var carried := SecretRules.carried_ids(s.player_agent)
	for secret in secrets(s):
		var known := SecretRules.level(s.knowledge, secret, carried) >= SecretRules.Level.KNOWS
		var o := DialogueOption.make(DialogueOption.Kind.PICK_SECRET, secret.shown_title(known))
		o.secret = secret
		out.append(o)
	return out


## Cosa si può fare del segreto scelto: metterglielo davanti finché non l'ha ammesso;
## promettere e ricattare solo quando lo si sa.
static func lever_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var secret := s.secret_pick
	if secret == null:
		return out
	var lvl := level(s, secret)
	if not secret.holders().has(s.mind.npc_id):
		# il segreto di un altro, davanti all'appuntato
		if can_denounce(s, secret) and not s.pressed.has(_tried(secret)):
			out.append(_lever(DENOUNCE, secret, String(LABELS[DENOUNCE]).format({"persona": MemoryText.name_of(secret.owner_id, s.names)})))
		return out
	var pact := pact_of(s, secret)
	if not admitted(s, secret) and not s.pressed.has(_tried(secret)):
		out.append(_lever(CONFRONT, secret, LABELS[CONFRONT]))
	if lvl >= SecretRules.Level.KNOWS:
		if String(pact.get("kind", "")) == "":
			out.append(_lever(SILENCE, secret, LABELS[SILENCE]))
		out.append(_lever(BLACKMAIL, secret, String(LABELS[BLACKMAIL]).format({"soldi": Money.text(price(secret))})))
	return out


## Il giocatore ha scelto una leva. Restituisce la battuta dell'abitante.
static func use(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if o.secret == null:
		return ""
	match o.act:
		SILENCE:
			return promise(s, o.secret, ctx, rng)
		BLACKMAIL:
			return blackmail(s, o.secret, ctx, rng)
		DENOUNCE:
			return denounce(s, o.secret, ctx, rng)
		TAKE, DECLINE:
			return answer_offer(s, o.act == TAKE, ctx, rng)
	return confront(s, o.secret, ctx, rng)


static func level(s: DialogueSession, secret: Secret) -> SecretRules.Level:
	return SecretRules.level(s.knowledge, secret, SecretRules.carried_ids(s.player_agent))


## L'ha già ammesso (a parole, in un argomento o messo davanti al fatto).
static func admitted(s: DialogueSession, secret: Secret) -> bool:
	return s.knowledge.has_clue(Clue.confessed_id(secret.id))


static func pact_key(secret: Secret, npc_id: StringName) -> StringName:
	return StringName("%s@%s" % [secret.id, npc_id])


static func pact_of(s: DialogueSession, secret: Secret) -> Dictionary:
	return s.secret_book.pacts.get(pact_key(secret, s.mind.npc_id), {})


## Quanto chiede il giocatore con un ricatto.
static func price(secret: Secret) -> int:
	return clampi(int(round(secret.stake / 10.0)) * 5, MIN_PRICE, MAX_PRICE)


## Probabilità (0..1) che ammetta: quanto ne sa il giocatore, l'intesa, e quanto rischia.
static func confront_chance(s: DialogueSession, secret: Secret) -> float:
	if SecretAftermath.denies_forever(s.secret_book, secret):
		return 0.0  # la sua versione contro quella del paese
	var lvl := level(s, secret)
	var c: float = CONFRONT_BASE.get(lvl, 0.0)
	c += s.rapport() / 250.0 - secret.stake / 400.0
	return clampf(c, 0.0, 1.0)


## Probabilità (0..1) che paghi: la prova in mano, la posta, il suo fegato, e quante
## volte gliel'hai già chiesto (il ricatto non è un bancomat).
static func blackmail_chance(s: DialogueSession, secret: Secret, ctx: WorldContext) -> float:
	var c: float = BLACKMAIL_BASE.get(level(s, secret), 0.0)
	c += secret.stake / 300.0 - (Persuasion.threat_courage(s, ctx) - Assault.FLEE_BELOW) / 100.0
	c -= BLACKMAIL_AGAIN * float(pact_of(s, secret).get("count", 0))
	return clampf(c, 0.0, 1.0)


## I motivi a parole, per la colonna a destra.
static func factors(s: DialogueSession, secret: Secret, act: StringName) -> PackedStringArray:
	var why := PackedStringArray()
	if act == CONFRONT and SecretAftermath.denies_forever(s.secret_book, secret):
		why.append("Lo sanno tutti, e lui nega lo stesso")
		return why
	if act == DENOUNCE:
		why.append("Hai una prova" if level(s, secret) >= SecretRules.Level.PROOF else "Sono solo parole: conta quanto si fida")
		return why
	match level(s, secret):
		SecretRules.Level.PROOF:
			why.append("Hai una prova")
		SecretRules.Level.SUSPECT:
			why.append("È solo un sospetto")
	if secret.stake >= 60.0:
		why.append("Ha molto da perdere" if act == BLACKMAIL else "Rischia troppo per ammetterlo")
	if act == BLACKMAIL and int(pact_of(s, secret).get("count", 0)) > 0:
		why.append("Ha già pagato")
	return why


## Metterglielo davanti. Una volta per conversazione.
static func confront(s: DialogueSession, secret: Secret, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var rel := s.mind.relationship_with(AgentState.PLAYER_ID)
	if s.pressed.has(_tried(secret)):
		s.over = true
		return _say(s, &"segreto_nega_basta", secret, ctx, rng)
	s.pressed.append(_tried(secret))
	if not SecretAftermath.denies_forever(s.secret_book, secret) and Persuasion.passes(confront_chance(s, secret), s.mind.npc_id, Persuasion.Kind.CONVINCE, ctx):
		s.knowledge.find_clue(Clue.confessed_id(secret.id), ctx.total_hours(), SecretRules.HOW_TOLD)
		rel.add_suspicion(CONFRONT_SUSPICION)
		ReactionRules.react(s.mind, Reaction.Kind.ALARM, AgentState.PLAYER_ID, ctx.total_hours())
		return _say(s, &"segreto_ammette", secret, ctx, rng)
	rel.add_suspicion(DENIED_SUSPICION)
	s.lied()
	return _say(s, &"segreto_nega", secret, ctx, rng)


## Promettere il silenzio: un patto, e fiducia in proporzione a quanto rischia.
static func promise(s: DialogueSession, secret: Secret, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var key := pact_key(secret, s.mind.npc_id)
	if s.secret_book.pacts.has(key):
		return _say(s, &"segreto_gia_promesso", secret, ctx, rng)
	s.secret_book.pacts[key] = {"kind": PACT_SILENCE, "hour": ctx.total_hours()}
	s.knowledge.find_clue(Clue.confessed_id(secret.id), ctx.total_hours(), SecretRules.HOW_TOLD)
	s.mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(secret.stake * SILENCE_AFFECTION, secret.stake * SILENCE_TRUST)
	ReactionRules.react(s.mind, Reaction.Kind.TRUST_UP, AgentState.PLAYER_ID, ctx.total_hours())
	return _say(s, &"segreto_grato", secret, ctx, rng)


## Ricattare. Il fatto resta comunque (e lo racconterà, se ha con chi); se aveva la
## promessa del silenzio è anche un tradimento.
static func blackmail(s: DialogueSession, secret: Secret, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var rel := mind.relationship_with(AgentState.PLAYER_ID)
	var key := pact_key(secret, mind.npc_id)
	var pact: Dictionary = s.secret_book.pacts.get(key, {})
	# prima di toccare i rapporti: il numero a schermo è quello di prima
	var courage := Persuasion.threat_courage(s, ctx)
	var pays := Persuasion.passes(blackmail_chance(s, secret, ctx), mind.npc_id, Persuasion.Kind.INTIMIDATE, ctx)
	var weight := WEIGHT_BLACKMAIL * (CHILD_FACTOR if Childhood.is_child(mind) else 1.0)
	if String(pact.get("kind", "")) == PACT_SILENCE:
		s.remember(VERB_BETRAYED, WEIGHT_BETRAYED)
	s.remember(VERB_BLACKMAIL, weight)
	rel.adjust_lasting(BLACKMAIL_AFFECTION, BLACKMAIL_TRUST)
	var now := ctx.total_hours()
	if pays:
		# chi paga ha ammesso
		s.knowledge.find_clue(Clue.confessed_id(secret.id), now, SecretRules.HOW_TOLD)
		s.secret_book.pacts[key] = {"kind": PACT_BLACKMAIL, "hour": now, "count": int(pact.get("count", 0)) + 1}
		var payer: AgentState = ctx.agents.get(mind.npc_id, mind.agent)
		var amount := price(secret)
		if payer != null:
			amount = mini(amount, payer.money)
		ReactionRules.react(mind, Reaction.Kind.ALARM, AgentState.PLAYER_ID, now)
		if amount <= 0 or (payer != null and not Money.pay(payer, ctx.player, amount)):
			return _say(s, &"ricatto_niente", secret, ctx, rng)
		if payer == null and ctx.player != null:
			Money.pay(null, ctx.player, amount)
		s.over = true
		return _say(s, &"ricatto_paga", secret, ctx, rng, {"soldi": Money.text(amount)})
	s.over = true
	ReactionRules.react(mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
	if courage >= Assault.FIGHT_AT and secret.kind == Secret.Kind.DARK and not Childhood.is_child(mind):
		Hostility.raise(rel, Hostility.Level.HOSTILE)
		return _say(s, &"ricatto_mani", secret, ctx, rng)
	if courage >= Assault.FIGHT_AT:
		Hostility.raise(rel, Hostility.Level.WARNING)
		return _say(s, &"ricatto_sfida", secret, ctx, rng)
	Hostility.raise(rel, Hostility.Level.WARNING)
	return _say(s, &"ricatto_rifiuta", secret, ctx, rng)


## Probabilità (0..1) che l'appuntato prenda la denuncia: sicura con la prova.
static func denounce_chance(s: DialogueSession, secret: Secret) -> float:
	if level(s, secret) >= SecretRules.Level.PROOF:
		return 1.0
	return clampf(DENOUNCE_BASE + s.mind.trust_for(AgentState.PLAYER_ID) / 100.0, 0.05, 0.9)


## Denunciare all'appuntato il segreto di un altro. Se la prende, il fatto entra nella
## sua mente abbastanza credibile perché Justice si muova; la promessa del silenzio, se
## c'era, è rotta. Una volta per conversazione.
static func denounce(s: DialogueSession, secret: Secret, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.pressed.append(_tried(secret))
	var proof := level(s, secret) >= SecretRules.Level.PROOF
	if not proof and not Persuasion.passes(denounce_chance(s, secret), s.mind.npc_id, Persuasion.Kind.CONVINCE, ctx):
		return _say(s, &"denuncia_parole", secret, ctx, rng)
	var now := ctx.total_hours()
	var m := secret.fact_memory(now)
	m.source = Memory.Source.HEARD
	m.heard_from = AgentState.PLAYER_ID
	m.reliability = PROOF_RELIABILITY if proof else WORD_RELIABILITY
	var old := s.mind.memory.find_by_key(m.key())
	if old != null:
		old.reliability = maxf(old.reliability, m.reliability)
	else:
		s.mind.memory.add(m)
	told_around(s.secret_book, s.knowledge.secrets_catalog(), m, now)
	s.secret_book.fire(secret.id, DENOUNCED)
	return _say(s, &"denuncia_presa", secret, ctx, rng)


## Quello che il giocatore sa per certo diventa una cosa che può raccontare
## ("Ho sentito una cosa…"): il fatto del segreto entra tra le sue voci, una volta.
static func make_tellable(knowledge: PlayerKnowledge, carried: Array[StringName], now: float) -> void:
	for secret in knowledge.secrets_catalog().all():
		if secret.draft or not secret.has_fact() or knowledge.rumors.find_by_key(secret.fact_key()) != null:
			continue
		var lvl := SecretRules.level(knowledge, secret, carried)
		if lvl < SecretRules.Level.KNOWS:
			continue
		var m := secret.fact_memory(now)
		m.source = Memory.Source.HEARD
		m.origin = AgentState.PLAYER_ID
		m.is_true = true
		m.reliability = 1.0 if lvl == SecretRules.Level.PROOF else 0.8
		m.emotional_weight = -secret.stake / 2.0
		knowledge.rumors.add(m)


## Il giocatore ha raccontato in giro il fatto `m`: se è un segreto per cui aveva
## promesso il silenzio, i patti sono rotti (il conto arriva quando al padrone torna
## all'orecchio: passo S6). Restituisce quanti patti ha rotto.
static func told_around(book: SecretBook, catalog: SecretCatalog, m: Memory, now: float) -> int:
	var secret := catalog.by_fact(m.key()) if m != null else null
	if secret == null:
		return 0
	var broken := 0
	for holder in secret.holders():
		var key := pact_key(secret, holder)
		var pact: Dictionary = book.pacts.get(key, {})
		if String(pact.get("kind", "")) == PACT_SILENCE and not pact.has("broken"):
			pact["broken"] = now
			book.pacts[key] = pact
			broken += 1
	return broken


static func _tried(secret: Secret) -> StringName:
	return StringName("segreto:%s" % secret.id)


static func _lever(act: StringName, secret: Secret, label: String) -> DialogueOption:
	var o := DialogueOption.make(DialogueOption.Kind.SECRET_LEVER, label)
	o.act = act
	o.secret = secret
	return o


## La battuta: prima quella scritta per quel segreto ("segreto_ammette:gemello"), se no
## quella sua per tutti i segreti, se no il ripiego.
static func _say(s: DialogueSession, situation: StringName, secret: Secret, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	var v := {Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	v.merge(values)
	return s.say_or(situation, ctx, rng, LINES[situation], v, secret.id if secret != null else &"")
