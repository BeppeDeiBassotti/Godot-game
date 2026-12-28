class_name Challenge
extends RefCounted
## La "sfida": qualcuno ha addosso una cosa che ha un altro padrone, e chi lo vede gliene
## chiede conto (logica pura, vale per il giocatore e tra abitanti).
## L'oggetto porta solo dati (chi è il padrone, com'è passato di mano); le mosse di chi
## risponde sono sempre le stesse (Move) e l'esito (Outcome) viene dal carattere di chi
## chiede, da quello che sa davvero e da quanto si fida. Nessuna regola per oggetto.
## Vedi docs/schede/11_dialoghi.md, sezione 2c.

## Cosa può rispondere chi ha l'oggetto.
enum Move { REFUSE, FOUND, GIVEN, MINE, RETURN }
## Come la prende chi ha chiesto.
enum Outcome {
	BELIEVES,     ## ci crede, finita lì
	WANTS_BACK,   ## ci crede, ma è roba sua e la rivuole (chiede ancora)
	DROPS,        ## lascia perdere (è remissivo, o gli si promette di riportarlo)
	INSISTS,      ## non molla: chiede ancora
	PROBES,       ## non ci crede e fa un'altra domanda
	DOUBTS,       ## non ci crede, non fa niente ma se lo ricorda
	THREATENS,    ## è roba sua: minaccia, e chiude il discorso
	TELLS_OWNER,  ## non è roba sua: lo dirà al padrone
	TAKEN_BACK,   ## l'oggetto torna al padrone
}

## Verbo del ricordo "gira con roba di" (soggetto = chi la porta, oggetto = il padrone).
## Chiave, tra i valori di ogni battuta, di chi la ascolta: id dell'abitante o LISTENER_PLAYER.
const LISTENER := "ascolta"
const LISTENER_PLAYER := &"giocatore"
const VERB := &"carries_item_of"
## Verbo del ricordo "ha reso quello che aveva" (oggetto = il padrone).
const VERB_BACK := &"gave_back"
## Da qui in su un abitante che non è il padrone si impiccia.
const NOSY := 45.0
## Grinta: sotto MEEK lascia perdere al primo no, da FIERCE in su non fa altre domande.
const MEEK := 30.0
const FIERCE := 50.0
const OWNER_GRIT := 15.0
## Quanto è credibile ogni storia, prima di chi la sente.
const CREDIBLE := {Move.FOUND: 0.55, Move.GIVEN: 0.4, Move.MINE: 0.25}
## Al padrone "l'ho trovato" suona peggio, e peggio ancora se sa che gli è sparito da casa.
const OWNER_FOUND := 0.6
const OWNER_FOUND_MISSING := 0.3
## Una scusa può non reggere: sospetto, e un po' di stima e di fiducia perse per sempre.
const LIE_SUSPICION := 8.0
const LIE_AFFECTION := -3.0
const LIE_TRUST := -4.0
const REFUSE_SUSPICION := 4.0
## Una storia che non sta in piedi (ClaimJudge) costa di più di una a cui non si crede.
const CAUGHT_FACTOR := 1.5
## Peso dei ricordi che restano.
const WEIGHT_DOUBT := -10.0
const WEIGHT_TELL := -20.0
const WEIGHT_THREAT := -25.0
const WEIGHT_BACK := 8.0
## Situazioni di frasario (facoltative) con la battuta di ripiego. Chi chiede: sfida_*;
## chi risponde, quando è un abitante: sfida_dico_*. Segnaposto: {oggetto}, {padrone}.
const LINES := {
	&"sfida_chiede": "Un momento: {oggetto} è di {padrone}. Come mai ce <<l'ha lei|l'hai tu>>?",
	&"sfida_chiede_mio": "Fermo lì: {oggetto} è roba mia. Come mai ce <<l'ha lei|l'hai tu>>?",
	&"sfida_insiste": "Non ho capito la risposta. <<Gliel'ho|Te l'ho>> chiesto con le buone: dove <<l'ha|l'hai>> pres((o|a))?",
	&"sfida_indaga": "Ah sì? E dove, di preciso? Quando?",
	&"sfida_lascia": "Va bene, va bene. Non ho detto niente.",
	&"sfida_crede": "Ah, ecco. Allora niente.",
	&"sfida_crede_mio": "Trovat((o|a)), <<dice|dici>>. Può darsi. Comunque è ((mio|mia)): me ((lo|la)) <<ridà|ridai>>?",
	&"sfida_non_crede": "Mah. Sarà.",
	&"sfida_minaccia": "<<Lei mi prende|Mi prendi>> in giro. Quella è roba mia: fuori dai piedi, e non finisce qui.",
	&"sfida_al_padrone": "Come <<vuole|vuoi>>. Vorrà dire che lo chiedo a {padrone}.",
	&"sfida_restituito": "Ecco. Così va meglio.",
	&"sfida_riporti": "Bravo. <<Riporti|Riporta>> tutto a {padrone}, che ((lo|la)) starà cercando.",
	&"sfida_dico_rifiuto": "Non sono affari tuoi.",
	&"sfida_dico_trovato": "L'ho trovat((o|a)) per terra.",
	&"sfida_dico_dato": "Me l'ha dat((o|a)) {padrone}.",
	&"sfida_dico_mio": "È ((mio|mia)), da sempre.",
	&"sfida_dico_rendo": "Hai ragione. Tieni.",
}
const SAYS := {
	Move.REFUSE: &"sfida_dico_rifiuto", Move.FOUND: &"sfida_dico_trovato", Move.GIVEN: &"sfida_dico_dato",
	Move.MINE: &"sfida_dico_mio", Move.RETURN: &"sfida_dico_rendo",
}
const OUTCOME_LINES := {
	Outcome.BELIEVES: &"sfida_crede", Outcome.WANTS_BACK: &"sfida_crede_mio", Outcome.DROPS: &"sfida_lascia",
	Outcome.INSISTS: &"sfida_insiste", Outcome.PROBES: &"sfida_indaga", Outcome.DOUBTS: &"sfida_non_crede",
	Outcome.THREATENS: &"sfida_minaccia", Outcome.TELLS_OWNER: &"sfida_al_padrone", Outcome.TAKEN_BACK: &"sfida_restituito",
}


## Vero se `item` è di qualcun altro rispetto a `carrier_id` e il padrone non gliel'ha
## dato lui (nella storia c'è un passaggio fatto dal padrone verso chi lo porta).
static func is_foreign(item: ItemInstance, carrier_id: StringName) -> bool:
	if item == null or item.owner_id == &"" or item.owner_id == carrier_id:
		return false
	for h: Dictionary in item.history:
		if h.get("by", &"") == item.owner_id and h.get("to", &"") == carrier_id:
			return false
	return true


## La cosa d'altri che si vede addosso a `agent`: in mano, e da vicino (`close`) anche
## alla cintura (barra rapida), e quello che porta afferrato lontano dal suo posto (GrabRules).
## Null se non ne ha. Quello che sta nello zaino non si vede.
static func spotted(agent: AgentState, close: bool = false) -> ItemInstance:
	if agent == null:
		return null
	for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
		var held := agent.equipped_in(slot)
		if is_foreign(held, agent.id):
			return held
	# una cosa d'altri portata in braccio lontano dal suo posto si vede eccome
	if agent.carrying_away and is_foreign(agent.carrying, agent.id):
		return agent.carrying
	# un vestito d'altri addosso si vede da lontano (ClothingRules)
	if agent.worn != null:
		for item: ItemInstance in agent.worn.items:
			if is_foreign(item, agent.id):
				return item
	if close and agent.hotbar != null:
		for item: ItemInstance in agent.hotbar.slots:
			if is_foreign(item, agent.id):
				return item
	return null


## `asker` capisce di chi è? Dipende dal tipo di oggetto (unico, anonimo, comune) e da
## quanto il padrone ci è attaccato: vedi Ownership.
static func recognises(asker: NpcMind, item: ItemInstance) -> bool:
	return Ownership.recognises(asker, item)


## Quanto `asker` è uno che si impiccia della roba di `owner_id` vista addosso a `carrier_id`.
static func nosiness(asker: NpcMind, carrier_id: StringName, owner_id: StringName) -> float:
	var p := asker.personality
	var n := p.curiosity * 0.4 + (100.0 - p.trust) * 0.3
	n += asker.regard_for(owner_id) * 0.4 - asker.regard_for(carrier_id) * 0.3
	return n * CharacterTraits.gossip_factor(p)


## Quanto `asker` tiene il punto con `carrier_id`: impulsivo, poco socievole, e di più
## se la roba è sua; meno con chi stima.
static func grit(asker: NpcMind, carrier_id: StringName, owns: bool) -> float:
	var p := asker.personality
	return p.impulsivity * 0.5 + (100.0 - p.sociability) * 0.2 + (OWNER_GRIT if owns else 0.0) + CharacterTraits.grit(p) - asker.regard_for(carrier_id) * 0.25


## `asker` chiederebbe conto a `carrier_id` di `item`, oggi? Una volta al giorno per
## oggetto; il padrone sempre, gli altri solo se si impicciano; non chi dorme, e non chi
## con quella persona è già oltre le parole.
static func wants_to_ask(asker: NpcMind, carrier_id: StringName, item: ItemInstance, day: int) -> bool:
	if item == null or asker.npc_id == carrier_id or not is_foreign(item, carrier_id):
		return false
	if asker.is_asleep() or asker.is_knocked_out() or Hostility.rank(asker.hostility_toward(carrier_id)) >= Hostility.rank(Hostility.Level.HOSTILE):
		return false
	if int(asker.challenged.get(item.uid, 0)) == day or not recognises(asker, item):
		return false
	if Childhood.is_child(asker):
		return item.owner_id == asker.npc_id  # un bambino rivuole le sue cose, non fa l'interrogatorio per quelle degli altri
	return item.owner_id == asker.npc_id or nosiness(asker, carrier_id, item.owner_id) >= NOSY


## L'ha chiesto: per oggi di questo oggetto non chiede più. Restituisce lo stato della
## sfida, da passare a resolve() finché `again` è vero.
static func ask(asker: NpcMind, item: ItemInstance, day: int) -> Dictionary:
	asker.challenged[item.uid] = day
	var owns := item.owner_id == asker.npc_id
	return {"item": item, "refused": 0, "probed": false, "moves": moves_for(owns, false, [])}


static func opening_situation(asker: NpcMind, item: ItemInstance) -> StringName:
	return &"sfida_chiede_mio" if item.owner_id == asker.npc_id else &"sfida_chiede"


## Le mosse rimaste: al padrone non si dice "me l'ha dato lei"; una storia già
## raccontata non si ripete; se la rivuole restano solo ridarlo o rifiutare.
static func moves_for(owns: bool, wants_back: bool, used: Array) -> Array[int]:
	var out: Array[int] = []
	for m: int in [Move.FOUND, Move.GIVEN, Move.MINE]:
		if wants_back or used.has(m) or (owns and m == Move.GIVEN):
			continue
		out.append(m)
	out.append(Move.RETURN)
	out.append(Move.REFUSE)
	return out


## Quanto `asker` crede alla storia `move` (0..1). Zero se sa già com'è andata: ha visto
## il furto, oppure è il padrone e gli si dice che è un regalo suo o che non è suo.
## `giver`: chi gliel'avrebbe dato, se non il padrone (al padrone si può dire "me l'ha
## dato Rosa": non lo sa per certo, ma gli suona come "l'ho trovato").
## `all_he_knows` = false: come la stima chi racconta, che non sa se l'altro l'ha visto
## rubare (Persuasion: il numero a schermo).
static func credibility(asker: NpcMind, carrier_id: StringName, item: ItemInstance, move: Move, giver: StringName = &"", all_he_knows := true) -> float:
	if not CREDIBLE.has(move) or (all_he_knows and saw_theft(asker, carrier_id, item.owner_id)):
		return 0.0
	var c := float(CREDIBLE[move])
	if item.owner_id == asker.npc_id:
		var third := move == Move.GIVEN and giver != &"" and giver != item.owner_id
		if move != Move.FOUND and not third:
			return 0.0
		c *= OWNER_FOUND_MISSING if asker.stolen_items.has(item.uid) else OWNER_FOUND
	var rel: Relationship = asker.relationships.get(carrier_id)
	c += asker.trust_for(carrier_id) / 200.0 + (asker.personality.trust - 50.0) / 200.0
	c -= (rel.suspicion if rel != null else 0.0) / 200.0 + CharacterTraits.doubt(asker.personality)
	return clampf(c, 0.02, 0.95)


## `asker` ha visto con i suoi occhi `carrier_id` rubare a `owner_id`.
static func saw_theft(asker: NpcMind, carrier_id: StringName, owner_id: StringName) -> bool:
	for m: Memory in asker.memory.memories:
		if m.verb == &"stole_from" and m.subject == carrier_id and m.object == owner_id and m.source != Memory.Source.HEARD:
			return true
	return false


## Chi ha l'oggetto risponde `move`. Tocca la mente di `asker` (sospetto, fiducia,
## ostilità) e aggiorna `state`. Restituisce {"outcome", "situation", "again" (la sfida
## continua, con le mosse in state["moves"]), "give_back" (l'oggetto va reso a
## `give_to`), "closes" (chiude il discorso), "facts": [{verb, weight}] da far ricordare
## (soggetto = chi porta, oggetto = il padrone) passando da RumorBus.report()}.
## Con un `claim` (i particolari della storia: dove, quando, chi) la credibilità passa
## anche da ClaimJudge, e il risultato ha in più "why" e "why_values": la battuta che
## spiega perché non ci crede, da dire prima di quella dell'esito.
static func resolve(asker: NpcMind, carrier_id: StringName, state: Dictionary, move: Move, rng: RandomNumberGenerator, claim: Claim = null, ctx: WorldContext = null, names: Dictionary = {}) -> Dictionary:
	var item: ItemInstance = state["item"]
	var owns := item.owner_id == asker.npc_id
	var rel := asker.relationship_with(carrier_id)
	var g := grit(asker, carrier_id, owns)
	var used: Array = state.get("used", [])
	used.append(move)
	state["used"] = used
	var outcome := Outcome.DROPS
	var facts: Array[Dictionary] = []
	var situation := &""
	var why := &""
	var why_values := {}
	match move:
		Move.RETURN:
			if owns:
				outcome = Outcome.TAKEN_BACK
				facts.append({"verb": VERB_BACK, "weight": WEIGHT_BACK})
			else:
				situation = &"sfida_riporti"
		Move.REFUSE:
			state["refused"] = int(state["refused"]) + 1
			rel.add_suspicion(REFUSE_SUSPICION)
			if g < MEEK:
				outcome = Outcome.DROPS
			elif int(state["refused"]) == 1:
				outcome = Outcome.INSISTS
			else:
				outcome = Outcome.THREATENS if owns else Outcome.TELLS_OWNER
		_:
			var verdict := ClaimJudge.weigh(asker, carrier_id, state, claim, ctx, names)
			var caught: bool = verdict["caught"]
			var credible := credibility(asker, carrier_id, item, move, ClaimJudge.giver_of(claim, item.owner_id)) * float(verdict["factor"])
			var believed := false
			if caught or credible <= 0.0:
				pass  # l'ha visto, o la storia non sta in piedi: non c'è niente da pesare
			elif carrier_id == AgentState.PLAYER_ID and ctx != null:
				# con il giocatore niente dadi: la soglia di oggi (Persuasion)
				believed = Persuasion.passes(credible, asker.npc_id, Persuasion.Kind.DECEIVE, ctx)
			else:
				believed = rng.randf() < credible
			ClaimJudge.note(asker, carrier_id, item, claim, believed, ctx.total_hours() if ctx != null else 0.0)
			state["story"] = move
			if believed:
				outcome = Outcome.WANTS_BACK if owns else Outcome.BELIEVES
			else:
				var harder := CAUGHT_FACTOR if caught else 1.0
				rel.add_suspicion(LIE_SUSPICION * harder)
				rel.adjust_lasting(LIE_AFFECTION * harder, LIE_TRUST * harder)
				why = verdict["why"]
				why_values = verdict["values"]
				var detailed := claim != null and claim.has_where() and claim.has_when()
				if not caught and not detailed and not bool(state["probed"]) and (asker.personality.curiosity >= 50.0 or g < FIERCE):
					state["probed"] = true
					outcome = Outcome.PROBES
					why = &""
				elif g < MEEK:
					outcome = Outcome.DOUBTS
				else:
					outcome = Outcome.THREATENS if owns else Outcome.TELLS_OWNER
	match outcome:
		Outcome.THREATENS:
			Hostility.raise(rel, Hostility.Level.WARNING)
			facts.append({"verb": VERB, "weight": WEIGHT_THREAT})
		Outcome.TELLS_OWNER:
			facts.append({"verb": VERB, "weight": WEIGHT_TELL})
		Outcome.DOUBTS:
			facts.append({"verb": VERB, "weight": WEIGHT_DOUBT})
	var again := outcome in [Outcome.INSISTS, Outcome.PROBES, Outcome.WANTS_BACK]
	state["moves"] = moves_for(owns, outcome == Outcome.WANTS_BACK or bool(state.get("wants_back", false)), used) if again else ([] as Array[int])
	if outcome == Outcome.WANTS_BACK:
		state["wants_back"] = true
	return {
		"outcome": outcome, "situation": situation if situation != &"" else OUTCOME_LINES[outcome], "again": again,
		"give_back": outcome == Outcome.TAKEN_BACK, "give_to": item.owner_id,
		"closes": outcome == Outcome.THREATENS, "facts": facts, "why": why, "why_values": why_values,
	}


# --- Tra abitanti ---------------------------------------------------------------

## Cosa risponde un abitante a cui chiedono conto, secondo il carattere: chi è retto
## rende, l'impulsivo o chi ce l'ha con chi chiede lo manda a quel paese, chi ha pochi
## scrupoli racconta una storia. `allowed`: le mosse rimaste (state["moves"]).
static func npc_move(carrier: NpcMind, asker_id: StringName, owns: bool, allowed: Array, pressed: bool) -> Move:
	var p := carrier.personality
	if owns and (p.morality >= 60.0 or (pressed and p.morality >= 40.0)):
		return Move.RETURN
	if p.impulsivity >= 60.0 or carrier.regard_for(asker_id) < MindMemory.GRUDGE:
		return Move.REFUSE
	if p.morality < 40.0 and allowed.has(Move.GIVEN):
		return Move.GIVEN
	if allowed.has(Move.FOUND):
		return Move.FOUND
	return Move.RETURN if p.morality >= 50.0 else Move.REFUSE


## Due abitanti si incontrano e `asker` vede addosso a `carrier` roba d'altri: tutta la
## sfida, botta e risposta. Vuoto se non c'è niente da chiedere. Altrimenti
## {"item", "outcome", "lines": [{"who", "situation", "fallback", "values"}] da dire ad alta voce,
## "facts": [{verb, weight}] (soggetto = carrier, oggetto = il padrone, testimone = asker)}.
## Se il padrone la riottiene, l'oggetto passa di mano qui.
static func between(asker: NpcMind, carrier: NpcMind, now: float, day: int, rng: RandomNumberGenerator, names: Dictionary = {}) -> Dictionary:
	var item := spotted(carrier.agent, true)
	if not wants_to_ask(asker, carrier.npc_id, item, day):
		return {}
	var owns := item.owner_id == asker.npc_id
	var values := {"oggetto": MemoryText.that(item.display_name), "padrone": MemoryText.name_of(item.owner_id, names)}
	# chi ascolta ogni battuta (LISTENER): le voci scelgono da lì il tu o il lei
	var to_carrier := values.merged({LISTENER: carrier.npc_id})
	var to_asker := values.merged({LISTENER: asker.npc_id})
	var state := ask(asker, item, day)
	var lines: Array[Dictionary] = [_line(asker.npc_id, opening_situation(asker, item), to_carrier)]
	var facts: Array[Dictionary] = []
	var outcome := Outcome.DROPS
	for turn in 4:
		var move := npc_move(carrier, asker.npc_id, owns, state["moves"], turn > 0)
		lines.append(_line(carrier.npc_id, SAYS[move], to_asker))
		var res := resolve(asker, carrier.npc_id, state, move, rng)
		outcome = res["outcome"]
		facts.append_array(res["facts"])
		lines.append(_line(asker.npc_id, res["situation"], to_carrier))
		if res["give_back"] and asker.agent != null and asker.agent.inventory != null:
			Inventory.transfer(item, ClothingRules.holder_of(carrier.agent, item), asker.agent.inventory, carrier.npc_id, now)
		if outcome == Outcome.THREATENS:
			carrier.relationship_with(asker.npc_id).adjust(-4.0, 0.0)
		if not res["again"]:
			break
	return {"item": item, "outcome": outcome, "lines": lines, "facts": facts}


static func _line(who: StringName, situation: StringName, values: Dictionary) -> Dictionary:
	return {"who": who, "situation": situation, "fallback": String(LINES[situation]), "values": values}
