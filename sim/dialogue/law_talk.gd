class_name LawTalk
extends RefCounted
## Il colloquio con l'appuntato prima di una multa o della cella (scheda 15; aiutante di
## DialogueSession come AlarmTalk). Quando raggiunge il giocatore che inseguiva non lo
## porta via e basta: gli contesta il fatto ("Mi risulta che...") e lo lascia rispondere.
## È un interrogatorio (13/12/2026): l'appuntato dice cosa sa e da chi, e il giocatore
## sceglie una linea di difesa che si controlla sui fatti veri (Defense): un alibi o un
## testimone (l'appuntato va a verificare, intanto lo lascia libero), farsi perquisire,
## la legittima difesa, dare la colpa a un altro, comprarlo, minacciarlo; oppure accetta,
## o si rifiuta di seguirlo (e allora l'interrogatorio si fa in cella). Chi è colto a
## mentire paga di più e non viene più ascoltato. L'esito va in `LawBook.hearing`: multa,
## cella, verifica o inseguimento li fa il corpo dell'appuntato (NpcLaw) alla chiusura.
## L'ultima parola (regola dell'utente del 24/12/2026): quando non c'è più niente da dire e
## l'appuntato lo porterebbe in cella (will_arrest), il colloquio non si chiude da solo: gli
## dice "con le buone o con le cattive" e restano solo tre righe, lasciarsi arrestare,
## tentare la fuga, resistere con la forza (STEP_FINAL).

enum Move { ACCEPT, ALIBI, WITNESS, SEARCH, SELF_DEFENSE, BLAME, BRIBE, THREATEN, REFUSE, BACK, SURRENDER, FLEE, FIGHT }

const LABELS := {
	Move.ACCEPT: "È vero, appuntato. Faccia quello che deve.",
	Move.ALIBI: "A quell'ora io ero da un'altra parte…",
	Move.WITNESS: "Chieda a chi mi conosce…",
	Move.SEARCH: "Mi perquisisca pure: non ho niente da nascondere.",
	Move.SELF_DEFENSE: "Mi sono solo difeso: ha cominciato lui.",
	Move.BLAME: "Non sono stato io. È stato…",
	Move.BRIBE: "Possiamo metterci d'accordo? (%s)",
	Move.THREATEN: "Stia attento a quello che fa, appuntato.",
	Move.REFUSE: "Io con lei non vengo da nessuna parte.",
	Move.BACK: "(Ci ripenso.)",
	Move.SURRENDER: "(Lasciati arrestare) Va bene. Vengo con lei.",
	Move.FLEE: "(Tenta la fuga) Mi prenda, se ci riesce.",
	Move.FIGHT: "(Resisti con la forza) Giù le mani!",
}
## Ammettere una cosa da cella: come va a finire si sceglie dopo, all'ultima parola.
const CONFESS_LABEL := "È vero, appuntato. Sono stato io."
## In cella non c'è da rifiutarsi di seguirlo: si può solo tacere.
const SILENT_LABEL := "Non ho niente da dire."
## I passi in cui si sceglie un posto o una persona (hearing["step"]).
const STEP_ALIBI := "alibi"
const STEP_WITNESS := "testimone"
const STEP_BLAME := "colpa"
## L'ultima parola: farsi arrestare oppure no.
const STEP_FINAL := "ultima"
## Gli esiti scritti in LawBook.hearing["outcome"].
const ACCEPTED := "accetta"
const EXCUSED := "creduto"
const NOT_BELIEVED := "non_creduto"
const REFUSED := "rifiuta"
const RESISTED := "resiste"    ## gli mette le mani addosso, e poi scappa o mena (NpcLaw)
const RELEASED := "verifica"   ## lo lascia andare e va a controllare (hearing["check"])
const LIED := "mentito"        ## colto a mentire: si procede, e la pena cresce
## Quanto è credibile chi si spiega: da qui si parte.
const HEARSAY_BASE := 0.55   ## l'appuntato l'ha solo sentito dire
const SEEN_BASE := 0.1       ## l'ha visto con i suoi occhi
const ARREST_PENALTY := 0.25 ## una cosa da cella non si liquida a parole
const RECORD_PENALTY := 0.15 ## è già stato multato o arrestato

const LINES := {
	&"legge_contesta": "[[Un momento. Mi risulta che {fatto}. Cos'ha da dire?|Favorisca. Mi hanno riferito che {fatto}. È vero?|Devo farle una domanda. Mi dicono che {fatto}. Sentiamo.]]",
	&"legge_contesta_fonte": "[[Un momento. {fonte} mi ha riferito che {fatto}. Io non c'ero: cos'ha da dire?|Favorisca. Me l'ha detto {fonte}: {fatto}. Sentiamo la sua versione.]]",
	&"legge_contesta_visto": "[[Fermo. L'ho visto io: {fatto}. Ha qualcosa da dire a sua discolpa?|C'ero anch'io: {fatto}. Sentiamo cos'ha da dire.]]",
	&"legge_contesta_cella": "[[Adesso che è qui parliamo con calma. {fatto}. Cos'ha da dire?|Si sieda. Metto a verbale: {fatto}. La sua versione?]]",
	&"legge_bugiardo": "[[Lei mi ha già raccontato una storia. Stavolta non la sto a sentire: {fatto}.|Di nuovo lei. Le sue versioni le conosco: {fatto}. Procediamo.]]",
	&"legge_dove": "[[Ah sì? E dove sarebbe stato?|Sentiamo. Dove?]]",
	&"legge_chi": "[[Sentiamo. Chi?|Un nome. Chi?]]",
	&"legge_procede": "[[Bene. Almeno non me la fa lunga.|Ecco. Così si ragiona. Procediamo.]]",
	&"legge_creduto": "[[Mh. Può darsi che mi abbiano riferito male. Per stavolta vada. Ma la tengo d'occhio.|Va bene. Metto a verbale la sua versione. E che non succeda più.]]",
	&"legge_non_creduto": "[[Non mi convince. La legge è legge.|Belle parole. Ma i fatti sono fatti.]]",
	&"legge_resiste": "[[Ah, è così? Allora la vengo a prendere io!|Resistenza a pubblico ufficiale! Peggio per lei!]]",
	&"legge_ultimatum": "[[Adesso lei viene con me in caserma. Con le buone o con le cattive?|Basta parole. La porto in cella. Viene da solo o la devo prendere io?]]",
	&"legge_ultimatum_multa": "[[Sono {multa} di multa, e lei quei soldi non li ha. Allora si va in cella: con le buone o con le cattive?|{multa}, e in tasca non li ha. La sconta in cella. Viene da solo o la devo prendere io?]]",
	&"legge_si_arrende": "[[Bravo. Mani avanti, e andiamo.|Ecco. Senza storie. Venga.]]",
	&"legge_aggredito": "[[Ehi! Le mani addosso a me? Adesso sono guai seri!|Mi ha messo le mani addosso! Fermo! Fermo lì!]]",
	&"legge_verifico": "[[Va bene. Vado a sentire. Lei intanto non si allontani dal paese.|Lo metto a verbale e controllo. Se è vero, finisce qui. Se no, ci rivediamo.]]",
	&"legge_verifico_cella": "[[Controllo. Lei intanto resta qui.|Vado a sentire. Se è vero la faccio uscire.]]",
	&"legge_colto": "[[No. {chi} l'ha vista lì. Mi sta mentendo, e questo peggiora le cose.|Non me la racconti: {chi} c'era, e l'ha vista. Bugie a un pubblico ufficiale!]]",
	&"legge_colto_visto": "[[L'ho vista io, con questi occhi. Non mi prenda in giro.|Io c'ero. E lei mi viene a raccontare storie?]]",
	&"legge_pulito": "[[Niente. Mh. Questo va a suo favore.|Pulito. Lo metto a verbale.]]",
	&"legge_trovato": "[[E questo cos'è? {cosa}. Bella faccia tosta.|Niente da nascondere, eh? E {cosa}?]]",
	&"legge_difesa": "[[Mi risulta, sì: ha cominciato {vittima}. Legittima difesa. Vada.|È vero, me l'hanno detto anche altri: {vittima} le è venuto addosso per primo. Chiuso.]]",
	&"legge_difesa_creduta": "[[Mh. Nessuno me l'ha detto, ma lei ha l'aria di uno che le ha prese. Vado a sentire {vittima}.|Così sarebbe stato {vittima} a cominciare. Va bene: adesso le domande le faccio a {vittima}.]]",
	&"legge_difesa_no": "[[Difeso? A me non risulta proprio.|Non c'è nessuno che lo dica. Solo lei.]]",
	&"legge_colpa_creduta": "[[{altro}? Mh. Non mi stupirebbe. Vado a sentire {altro}.|{altro}, dice. Va bene. Per ora lei può andare.]]",
	&"legge_colpa_no": "[[Dare la colpa agli altri. Comodo. Non le credo, e questo peggiora le cose.|{altro}? Ma mi faccia il piacere. Bugie a un pubblico ufficiale!]]",
	&"legge_comprato": "[[…Io non ho visto niente. E lei non mi ha dato niente. Circolare.|Mh. Diciamo che il verbale si è perso. Vada.]]",
	&"legge_corruzione": "[[Tentata corruzione! Questa gliela aggiungo al conto!|Metta via quei soldi. E si vergogni. Peggio per lei.]]",
	&"legge_intimidito": "[[Io… va bene. Va bene. Per stavolta non ho visto niente.|Non… non c'è bisogno. Vada. Vada via.]]",
	&"legge_minaccia_fallita": "[[Minacce a un pubblico ufficiale! Si dà atto!|A me non fa paura. E adesso sono due i reati.]]",
}


## Il colloquio che `mind` (l'appuntato) ha aperto e a cui il giocatore non ha ancora
## risposto, o {}.
static func pending(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	if ctx.law == null or ctx.law.hearing.is_empty():
		return {}
	var h: Dictionary = ctx.law.hearing
	if h.get("officer", &"") != mind.npc_id or String(h.get("outcome", "")) != "":
		return {}
	return h


## Gli contesta il fatto, o "" se non c'è nessun colloquio. Da qui `s.law_ask` è aperta.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var h := pending(s.mind, ctx)
	if h.is_empty():
		return ""
	h["asked"] = true
	h["step"] = ""
	h["can_bribe"] = ctx.player != null and ctx.player.money >= Defense.bribe_cost(h)
	s.law_ask = h
	h["confess_jails"] = will_arrest(h, ACCEPTED, ctx.player)
	var situation := &"legge_contesta"
	var source: StringName = h.get("source", &"")
	if bool(h.get("liar", false)):
		situation = &"legge_bugiardo"
	elif bool(h.get("in_cell", false)):
		situation = &"legge_contesta_cella"
	elif bool(h.get("seen", false)):
		situation = &"legge_contesta_visto"
	elif source != &"" and source != AgentState.PLAYER_ID and ctx.minds.has(source):
		situation = &"legge_contesta_fonte"
	var line := s.say_or(situation, ctx, rng, LINES[situation], _values(s, h))
	if bool(h.get("liar", false)) and will_arrest(h, NOT_BELIEVED, ctx.player):
		return _last_word(s, h, NOT_BELIEVED, line, ctx, rng)  # le sue storie non le ascolta più
	return line


## Se il colloquio finisse adesso con `outcome`, l'appuntato lo porterebbe in cella? Le
## stesse regole di WorldLaw.confront: per una cosa da cella ci vuole una prova, una
## confessione o una bugia; per una multa, che non abbia i soldi. In cella c'è già.
static func will_arrest(h: Dictionary, outcome: String, player: AgentState) -> bool:
	if bool(h.get("in_cell", false)):
		return false
	var lied := outcome == LIED or bool(h.get("liar", false))
	if bool(h.get("arrest", false)):
		return bool(h.get("proven", false)) or lied or outcome == ACCEPTED
	return player != null and player.money < _fine(h, lied)


static func _fine(h: Dictionary, lied: bool) -> int:
	var fine := int(h.get("fine", 0))
	return int(ceilf(fine * Defense.LIE_FACTOR)) if lied else fine


## Non c'è più niente da dire: dopo `before` (la sua ultima risposta, anche vuota) gli dice
## che lo porta via, e restano solo le tre righe di STEP_FINAL. `verdict` è l'esito che il
## colloquio avrebbe avuto: resta in hearing["verdict"].
static func _last_word(s: DialogueSession, h: Dictionary, verdict: String, before: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	h["step"] = STEP_FINAL
	h["verdict"] = verdict
	var values := _values(s, h)
	var situation := &"legge_ultimatum"
	if not bool(h.get("arrest", false)) and not bool(h.get("threatened", false)):
		situation = &"legge_ultimatum_multa"
		values["multa"] = Money.text(_fine(h, verdict == LIED or bool(h.get("liar", false))))
	var line := s.say_or(situation, ctx, rng, LINES[situation], values)
	return line if before == "" else "%s %s" % [before, line]


## Le righe: le linee di difesa, o (dopo "ero altrove", "chieda a", "è stato") i posti e
## le persone tra cui scegliere. Chi è già stato colto a mentire può solo accettare o no.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var h := s.law_ask
	var in_cell := bool(h.get("in_cell", false))
	var step := String(h.get("step", ""))
	if step == STEP_FINAL:
		for move: int in [Move.SURRENDER, Move.FLEE, Move.FIGHT]:
			out.append(_option(move, String(LABELS[move])))
		return out
	if step == STEP_ALIBI:
		for place: StringName in h.get("places", []):
			var o := _option(Move.ALIBI, "Ero %s." % _at(place))
			o.place = place
			out.append(o)
		out.append(_option(Move.BACK, String(LABELS[Move.BACK])))
		return out
	if step == STEP_WITNESS or step == STEP_BLAME:
		for id: StringName in h.get("people", []):
			var name := MemoryText.name_of(id, s.names)
			var o := _option(Move.WITNESS if step == STEP_WITNESS else Move.BLAME, ("Chieda a %s: ero con %s." % [name, name]) if step == STEP_WITNESS else ("È stato %s." % name))
			o.person = id
			out.append(o)
		out.append(_option(Move.BACK, String(LABELS[Move.BACK])))
		return out
	out.append(_option(Move.ACCEPT, CONFESS_LABEL if bool(h.get("confess_jails", false)) else String(LABELS[Move.ACCEPT])))
	if not bool(h.get("liar", false)):
		if not (h.get("places", []) as Array).is_empty():
			out.append(_option(Move.ALIBI, String(LABELS[Move.ALIBI])))
		if not (h.get("people", []) as Array).is_empty():
			out.append(_option(Move.WITNESS, String(LABELS[Move.WITNESS])))
		if not bool(h.get("seen", false)):
			out.append(_option(Move.SEARCH, String(LABELS[Move.SEARCH])))
		if Defense.VIOLENT.has(h.get("verb", &"")) and h.get("victim", &"") != &"":
			out.append(_option(Move.SELF_DEFENSE, String(LABELS[Move.SELF_DEFENSE])))
		if not (h.get("people", []) as Array).is_empty():
			out.append(_option(Move.BLAME, String(LABELS[Move.BLAME])))
		var cost := Defense.bribe_cost(h)
		if bool(h.get("can_bribe", false)):
			var bribe := _option(Move.BRIBE, String(LABELS[Move.BRIBE]) % Money.text(cost))
			bribe.amount = cost
			out.append(bribe)
		out.append(_option(Move.THREATEN, String(LABELS[Move.THREATEN])))
	out.append(_option(Move.REFUSE, SILENT_LABEL if in_cell else String(LABELS[Move.REFUSE])))
	return out


static func _option(move: int, label: String) -> DialogueOption:
	var o := DialogueOption.make(DialogueOption.Kind.LAW, label)
	o.move = move
	return o


## Quanto gli crede a parole (0..1): la fiducia che ha in lui, e contro: l'averlo
## visto, la gravità, i precedenti. Farsi perquisire ed essere puliti parte da qui.
static func explain_chance(s: DialogueSession) -> float:
	var h := s.law_ask
	var c := SEEN_BASE if bool(h.get("seen", false)) else HEARSAY_BASE
	c += s.mind.trust_for(AgentState.PLAYER_ID) / 150.0
	if bool(h.get("arrest", false)):
		c -= ARREST_PENALTY
	if _has_record(s.mind):
		c -= RECORD_PENALTY
	return clampf(c, 0.0, 1.0)


static func search_chance(s: DialogueSession) -> float:
	return clampf(explain_chance(s) + Defense.CLEAN_BONUS, 0.0, 1.0)


static func threat_chance(s: DialogueSession, ctx: WorldContext) -> float:
	return clampf(Persuasion.threat_chance(s, ctx) - Defense.THREAT_PENALTY, 0.0, 1.0)


static func blame_chance(s: DialogueSession, o: DialogueOption, ctx: WorldContext) -> float:
	return Defense.blame_chance(s.mind, s.law_ask, o.person, ctx.npc_places.get(o.person, &""))


## I motivi a parole, per la riga sotto la finestra.
static func explain_factors(s: DialogueSession) -> PackedStringArray:
	var out: PackedStringArray = []
	var h := s.law_ask
	out.append("Ti ha visto lui" if bool(h.get("seen", false)) else "L'ha solo sentito dire")
	if bool(h.get("arrest", false)):
		out.append("È una cosa grave")
	if _has_record(s.mind):
		out.append("Ti ha già punito una volta")
	var trust := s.mind.trust_for(AgentState.PLAYER_ID)
	if trust >= Persuasion.TRUSTS:
		out.append("Si fida di te")
	elif trust <= Persuasion.DISTRUSTS:
		out.append("Non si fida di te")
	return out


## Il giocatore sceglie una riga.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var h := s.law_ask
	var step := String(h.get("step", ""))
	var in_cell := bool(h.get("in_cell", false))
	var cop := s.mind
	var values := _values(s, h)
	var situation := &"legge_procede"
	var outcome := ACCEPTED
	var said := o.label
	match o.move:
		Move.BACK:
			h["step"] = ""
			return s.say_or(&"legge_contesta", ctx, rng, LINES[&"legge_contesta"], values)
		Move.ALIBI:
			if step != STEP_ALIBI:
				h["step"] = STEP_ALIBI
				return s.say_or(&"legge_dove", ctx, rng, LINES[&"legge_dove"], values)
			var r := Defense.alibi(ctx.law.trail, h, o.place, cop.npc_id)
			var res := _checked(s, h, r, in_cell, values)
			situation = res[0]
			outcome = res[1]
		Move.WITNESS:
			if step != STEP_WITNESS:
				h["step"] = STEP_WITNESS
				return s.say_or(&"legge_chi", ctx, rng, LINES[&"legge_chi"], values)
			var r := Defense.witness(ctx.law.trail, h, ctx.minds.get(o.person), cop.npc_id)
			var res := _checked(s, h, r, in_cell, values)
			situation = res[0]
			outcome = res[1]
		Move.BLAME:
			if step != STEP_BLAME:
				h["step"] = STEP_BLAME
				return s.say_or(&"legge_chi", ctx, rng, LINES[&"legge_chi"], values)
			values["altro"] = MemoryText.name_of(o.person, s.names)
			if Persuasion.passes(blame_chance(s, o, ctx), cop.npc_id, Persuasion.Kind.DECEIVE, ctx):
				s.pending_facts.append(Defense.blamed_memory(h, o.person, ctx.total_hours()))
				situation = &"legge_colpa_creduta"
				outcome = EXCUSED
			else:
				situation = &"legge_colpa_no"
				outcome = LIED
		Move.SEARCH:
			var found := Defense.incriminating(ctx.player, h)
			if found != null:
				values["cosa"] = MemoryText.that(found.display_name)
				situation = &"legge_trovato"
				outcome = LIED
			elif Persuasion.passes(search_chance(s), cop.npc_id, Persuasion.Kind.CONVINCE, ctx):
				situation = &"legge_pulito"
				outcome = EXCUSED
			else:
				situation = &"legge_non_creduto"
				outcome = NOT_BELIEVED
		Move.SELF_DEFENSE:
			var proof := Defense.attacked_first(ctx.minds, h)
			values["vittima"] = MemoryText.name_of(h.get("victim", &""), s.names)
			if proof != null:
				situation = &"legge_difesa"
				outcome = EXCUSED
			elif Persuasion.passes(Defense.self_defense_chance(cop, h), cop.npc_id, Persuasion.Kind.DECEIVE, ctx):
				# nessuno lo può dire, ma gli crede: ora è l'altro ad aver cominciato
				s.pending_facts.append(Defense.attacked_first_memory(h, ctx.total_hours()))
				situation = &"legge_difesa_creduta"
				outcome = EXCUSED
			else:
				situation = &"legge_difesa_no"
				outcome = LIED if bool(h.get("seen", false)) else NOT_BELIEVED
		Move.BRIBE:
			if Persuasion.passes(Defense.bribe_chance(cop, h), cop.npc_id, Persuasion.Kind.CONVINCE, ctx) and Money.pay(ctx.player, cop.agent, Defense.bribe_cost(h)):
				situation = &"legge_comprato"
				outcome = EXCUSED
			else:
				situation = &"legge_corruzione"
				outcome = LIED
		Move.THREATEN:
			var rel := cop.relationship_with(AgentState.PLAYER_ID)
			rel.adjust_lasting(-15.0, -25.0)
			if Persuasion.passes(threat_chance(s, ctx), cop.npc_id, Persuasion.Kind.INTIMIDATE, ctx):
				situation = &"legge_intimidito"
				outcome = EXCUSED
			else:
				s.pending_facts.append(_threat_memory(cop.npc_id, ctx))
				h["threatened"] = true  # una minaccia a lui è già di per sé una cosa da cella
				situation = &"legge_minaccia_fallita"
				outcome = LIED
		Move.REFUSE:
			situation = &"legge_non_creduto" if in_cell else &"legge_resiste"
			outcome = NOT_BELIEVED if in_cell else REFUSED
			if will_arrest(h, NOT_BELIEVED, ctx.player):
				return _last_word(s, h, NOT_BELIEVED, "", ctx, rng)
		Move.SURRENDER:
			situation = &"legge_si_arrende"
			outcome = String(h.get("verdict", NOT_BELIEVED))
		Move.FLEE:
			situation = &"legge_resiste"
			outcome = REFUSED
		Move.FIGHT:
			situation = &"legge_aggredito"
			outcome = RESISTED
	var line := s.say_or(situation, ctx, rng, LINES[situation], values)
	if step != STEP_FINAL and outcome in [ACCEPTED, NOT_BELIEVED, LIED] \
			and (will_arrest(h, outcome, ctx.player) or (bool(h.get("threatened", false)) and not in_cell)):
		return _last_word(s, h, outcome, line, ctx, rng)
	h["outcome"] = outcome
	h["said"] = said
	h["step"] = ""
	s.law_ask = {}
	s.over = true
	return line


## Il giocatore ha chiuso il colloquio senza rispondere (Esc, CallOut.walked_off): ha
## rotto il discorso per passare all'azione. Fuori dalla cella è resistenza, come "Io con
## lei non vengo" (qualche secondo di vantaggio, poi lo insegue); in cella è silenzio.
## Restituisce la battuta che l'appuntato gli grida dietro.
static func walk_off(s: DialogueSession) -> StringName:
	var h := s.law_ask
	var in_cell := bool(h.get("in_cell", false))
	h["outcome"] = NOT_BELIEVED if in_cell else REFUSED
	h["said"] = "(se ne va senza rispondere)"
	h["step"] = ""
	s.law_ask = {}
	s.over = true
	return &"legge_non_creduto" if in_cell else &"legge_resiste"


## L'esito di un alibi o di un testimone: colto subito se chi interroga lo sa già (l'ha
## visto lui), altrimenti va a verificare e il verdetto arriva dopo (hearing["check"]).
## Restituisce [situazione, esito].
static func _checked(s: DialogueSession, h: Dictionary, r: Dictionary, in_cell: bool, values: Dictionary) -> Array:
	var by: StringName = r.get("by", &"")
	if r["verdict"] == Defense.Verdict.CAUGHT and (by == s.mind.npc_id or by == &""):
		return [&"legge_colto_visto", LIED]
	if r["verdict"] == Defense.Verdict.CAUGHT and by == h.get("source", &"") and by != &"":
		values["chi"] = MemoryText.name_of(by, s.names)
		return [&"legge_colto", LIED]
	h["check"] = {"holds": r["verdict"] == Defense.Verdict.HOLDS, "by": by, "covered": bool(r.get("covered", false))}
	return [&"legge_verifico_cella" if in_cell else &"legge_verifico", RELEASED]


static func _threat_memory(cop_id: StringName, ctx: WorldContext) -> Memory:
	var m := Memory.new()
	m.subject = AgentState.PLAYER_ID
	m.verb = &"threatened"
	m.object = cop_id
	m.place = ctx.player_place
	m.game_time = ctx.total_hours()
	m.emotional_weight = -45.0
	m.origin = cop_id
	return m


## "all'osteria", "a casa ernesto", "in piazzetta".
static func _at(place: StringName) -> String:
	if ActionTalk.TOWARD.has(place):
		return String(ActionTalk.TOWARD[place])
	return "a %s" % MemoryText.pretty(place)


## L'appuntato l'ha già multato o arrestato una volta (lo ricorda).
static func _has_record(mind: NpcMind) -> bool:
	for m: Memory in mind.memory.about(AgentState.PLAYER_ID):
		if m.verb == Justice.VERB_FINED or m.verb == Justice.VERB_ARRESTED:
			return true
	return false


static func _values(s: DialogueSession, h: Dictionary) -> Dictionary:
	var source: StringName = h.get("source", &"")
	return {
		"fatto": String(h.get("fatto", "ha combinato un guaio")), Challenge.LISTENER: Challenge.LISTENER_PLAYER,
		"fonte": MemoryText.name_of(source, s.names) if source != &"" else "Qualcuno",
	}
