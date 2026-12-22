class_name ExplainTalk
extends RefCounted
## L'occasione di spiegarsi (aiutante di DialogueSession come ChallengeTalk): chi ha
## visto il giocatore combinare qualcosa, o l'ha saputo e ci crede, glielo dice in
## faccia appena gli parla, anche se è ostile, e lo lascia rispondere: è stato uno
## sbaglio; sì, sono stato io ma ho sbagliato; sì, e lo rifarei; non sono stato io;
## non sono affari tuoi. Ogni riga risponde alla domanda ("è vero?", "me lo spieghi?"):
## le scuse vanno insieme all'ammissione, non al posto della risposta (segnalazione
## dell'utente del 15/12/2026). Come la prende
## dipende da quanto era grave (Offense), dal carattere, dalla stima e da quante volte
## ha già sentito le sue scuse. Una volta per torto; dopo MAX_CHANCES non ascolta più.
## Per i fatti gravi (un morto, una bestia ammazzata) non c'è niente da spiegare:
## Offense.shuns() e NpcDread. Vedi docs/sistemi/percezione_e_proprieta.md.

## SORRY = "sì, sono stato io, ma ho sbagliato"; PROUD = "sì, e lo rifarei".
enum Move { MISTAKE, SORRY, DENY, DEFY, PROUD }
enum Outcome { ACCEPTS, COLD, REJECTS }

## Scuse già sentite (per fatti che ricorda ancora) dopo cui non ascolta più.
const MAX_CHANCES := 2
## Clemenza (vedi mercy()): da qui in su accetta, sotto COLD_AT rifiuta.
const ACCEPT_AT := 15.0
const COLD_AT := -20.0
const BASE_MERCY := 30.0
## Quanto pesa la gravità sulla clemenza.
const GRADE_COST := {
	Offense.Grade.NONE: 0.0, Offense.Grade.ODD: -10.0, Offense.Grade.NUISANCE: 5.0,
	Offense.Grade.THEFT: 30.0, Offense.Grade.VIOLENCE: 50.0, Offense.Grade.GRAVE: 200.0,
}
const USED_COST := 20.0
## Senza essere in allarme chiede conto lo stesso di un fatto visto da questo grado in
## su, finché il ricordo è fresco (salienza: circa due giorni per un ricordo da -30).
const WITNESS_GRADE := Offense.Grade.THEFT
const WITNESS_FRESH := 0.6
const REPEAT_COST := 15.0
## "È stato uno sbaglio" regge per le cose da poco; ridare la roba vale di più.
const MISTAKE_BONUS := 15.0
const GAVE_BACK_BONUS := 20.0
## Negare una cosa vista con i suoi occhi.
const LIE_SUSPICION := 10.0
const LIE_AFFECTION := -4.0
const LIE_TRUST := -6.0
## Dopo scuse prese a metà resta questa parte del ricordo.
const COLD_LEFT := 0.85
## Ammettere una voce che si poteva negare: un po' di clemenza per la sincerità.
const HONEST_BONUS := 5.0
## "Sì, e lo rifarei": peggio che "non sono affari tuoi", e la voce diventa certa.
const PROUD_AFFECTION := -8.0
const PROUD_TRUST := -4.0
const PROUD_SUSPICION := 15.0
## Sotto questo coraggio, davanti a chi si vanta di una violenza, ha paura e si scansa.
const PROUD_SCARED_BELOW := 35.0
## Verbi per cui "è stato uno sbaglio" ha senso (roba e posti, non botte e minacce).
const MISTAKES: Array[StringName] = [&"moved_thing", &"took_away", &"stole_from", &"stole", &"carries_item_of", &"entered_home", &"snooped_room", &"entered_forbidden", &"loitered", &"opened_window", &"missing_item"]

## Le righe del giocatore.
const LABELS := {
	Move.MISTAKE: "È stato uno sbaglio: non volevo. Rimetto tutto a posto.",
	Move.SORRY: "Sì, sono stato io, ma è stato un errore. <<Le|Ti>> chiedo scusa.",
	Move.PROUD: "Sì, sono stato io. E lo rifarei.",
	Move.DENY: "Non sono stato io.",
	Move.DEFY: "Non sono affari <<suoi|tuoi>>.",
}
## L'ordine delle righe nel menu.
const ORDER: Array[Move] = [Move.MISTAKE, Move.SORRY, Move.PROUD, Move.DENY, Move.DEFY]
## Come glielo dice in faccia: [fatto ad altri, fatto a lui]. {padrone} = l'altro.
const TO_YOUR_FACE := {
	&"moved_thing": ["<<l'ho vista|ti ho visto>> con le mani sulla roba di {padrone}", "<<l'ho vista|ti ho visto>> con le mani sulla mia roba"],
	&"took_away": ["<<l'ho vista|ti ho visto>> portare via la roba di {padrone}", "<<l'ho vista|ti ho visto>> portare via la mia roba"],
	&"stole_from": ["<<l'ho vista|ti ho visto>> rubare a {padrone}", "<<mi ha|mi hai>> rubato"],
	&"carries_item_of": ["<<gira|giri>> con roba di {padrone}", "<<gira|giri>> con roba mia"],
	&"snooped_room": ["<<ha|hai>> ficcato il naso nelle stanze di {padrone}", "mi <<ha|hai>> ficcato il naso in giro per casa"],
	&"entered_forbidden": ["<<è|sei>> entrato dove {padrone} non fa entrare nessuno", "mi <<è|sei>> entrato dove non deve entrare nessuno"],
	&"entered_home": ["<<è|sei>> entrato in casa di {padrone} senza permesso", "mi <<è|sei>> entrato in casa"],
	&"loitered": ["<<girava|giravi>> attorno a casa di {padrone}", "<<girava|giravi>> attorno a casa mia"],
	&"hit": ["<<ha|hai>> messo le mani addosso a {padrone}", "mi <<ha|hai>> messo le mani addosso"],
	&"knocked_out": ["<<ha|hai>> pestato {padrone}", "mi <<ha|hai>> pestato"],
	&"threatened": ["<<ha|hai>> minacciato {padrone}", "mi <<ha|hai>> minacciato"],
	&"intimidated": ["<<ha|hai>> fatto il prepotente con {padrone}", "<<ha|hai>> fatto il prepotente con me"],
	&"hurt_animal": ["<<ha|hai>> fatto male a una bestia di {padrone}", "<<ha|hai>> fatto male a una mia bestia"],
	&"killed_animal": ["<<ha|hai>> ammazzato una bestia di {padrone}", "<<ha|hai>> ammazzato una mia bestia"],
}
## Battute di ripiego (situazioni di frasario facoltative, stesso id). {motivo} = il
## fatto detto in faccia, {fatto} = il fatto come gira in paese, {chi} = chi gliel'ha detto.
const LINES := {
	&"spiega_chiede": "[[Fermo lì|Un momento|Ehi]]: {motivo}. [[Cos'<<ha|hai>> da dire?|Allora?|Me <<lo spiega|lo spieghi>>?]]",
	&"spiega_chiede_sentito": "[[Senti un po'|Un momento]]: in paese dicono che {fatto}. [[È vero?|Cos'<<ha|hai>> da dire?]]",
	&"spiega_accetta": "[[Mh. Per stavolta passi. Ma che non succeda più.|Va bene, va bene. Può capitare.|E sia. Acqua passata.]]",
	&"spiega_fredda": "[[Sarà. Io intanto <<la|ti>> tengo d'occhio.|Le scuse costano poco. Vedremo.]]",
	&"spiega_rifiuta": "[[Troppo comodo. Fuori dai piedi.|Non me la <<racconta|racconti>> giusta. Via.]]",
	&"spiega_bugia": "[[<<L'ho vista|Ti ho visto>> con questi occhi! E adesso mi <<prende|prendi>> anche in giro?|Ah, non <<è stato lei|sei stato tu>>? C'ero io, lì!]]",
	&"spiega_crede": "[[Mah. In effetti {chi} parla tanto. Va bene, niente.|Sarà come <<dice|dici>>. Le voci sono voci.]]",
	&"spiega_sfida": "[[Ah sì? Allora fuori dai piedi.|Bella risposta. Me la ricordo.]]",
	&"spiega_fiero": "[[Ah. E me lo <<dice|dici>> pure in faccia. Adesso so chi <<è|sei>>.|E <<lo rifarebbe|lo rifaresti>>, anche. Bene, me lo segno.|Almeno <<non mente|non menti>>. Ma <<mi stia|stammi>> lontano.]]",
	&"spiega_ripreso": "[[E questo me lo riprendo.|Ecco, questo torna a casa.]]",
}


## Il torto del giocatore di cui `mind` gli chiederebbe conto adesso: il più grave tra
## quelli che sa, non ancora spiegato. Null se non ce n'è, se è un fatto grave (non c'è
## niente da spiegare) o se di scuse ne ha già sentite troppe.
static func pending(mind: NpcMind, other: StringName) -> Memory:
	if mind.is_asleep() or Offense.shuns(mind, other) or used(mind, other) >= MAX_CHANCES:
		return null
	# finché è in allarme per quello che ha visto o saputo; a mente fredda restano le
	# scuse di GrudgeTalk, nel menu. Ma un furto o una violenza visti con i suoi occhi,
	# anche fatti ad altri o a una bestia, te li dice in faccia lo stesso finché sono
	# freschi (segnalazione dell'utente del 13/12/2026: Gigi ti aveva visto ferire una
	# bestia di Ottavio e ti parlava come se niente fosse)
	var alarmed := Hostility.rank(mind.hostility_toward(other)) >= Hostility.rank(Hostility.Level.SUSPICIOUS)
	for m: Memory in Offense.known(mind, other):
		if m.apologized:
			continue
		var g := Offense.grade_for(mind, m)
		if g == Offense.Grade.NONE:
			continue
		# (un torto a lui, a mente fredda, passa invece dalle scuse di GrudgeTalk)
		if alarmed or (m.source == Memory.Source.SEEN and m.object != mind.npc_id and g >= WITNESS_GRADE and m.salience >= WITNESS_FRESH):
			return m
	return null


## Quante volte ha già sentito le sue scuse, per fatti che ricorda ancora.
static func used(mind: NpcMind, other: StringName) -> int:
	var n := 0
	for m: Memory in mind.memory.about(other):
		if m.apologized and Offense.GRADES.has(m.verb):
			n += 1
	return n


## L'NPC gli chiede conto del torto, o "" se non ha niente da chiedere. Da qui in poi
## `s.explain` è la spiegazione in corso.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var m := pending(s.mind, AgentState.PLAYER_ID)
	if m == null:
		return ""
	# se ha addosso roba d'altri gliene chiede conto con la sfida (ChallengeTalk)
	if ctx.player != null and Challenge.wants_to_ask(s.mind, AgentState.PLAYER_ID, Challenge.spotted(ctx.player, true), ctx.day):
		return ""
	s.explain = {"memory": m}
	var heard := m.source == Memory.Source.HEARD
	var situation := &"spiega_chiede_sentito" if heard else &"spiega_chiede"
	return s.say_or(situation, ctx, rng, LINES[situation], _values(s, m))


## Le righe del giocatore finché deve una spiegazione.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var m: Memory = s.explain.get("memory")
	if m == null:
		return out
	var heard := m.source == Memory.Source.HEARD
	for move: Move in ORDER:
		if move == Move.MISTAKE and (heard or not MISTAKES.has(m.verb)):
			continue
		var o := DialogueOption.make(DialogueOption.Kind.EXPLAIN, LABELS[move])
		o.move = move
		out.append(o)
	return out


## Quanta clemenza ha per questo torto, con questa risposta (vedi ACCEPT_AT, COLD_AT).
static func mercy(mind: NpcMind, other: StringName, m: Memory, move: Move, gave_back: bool) -> float:
	var rel: Relationship = mind.relationships.get(other)
	var g := Offense.grade_for(mind, m)
	var v := BASE_MERCY + (MindMemory.forgiveness(mind.personality) - 1.0) * 60.0
	v += mind.regard_for(other) * 0.4 + mind.trust_for(other) * 0.1
	v -= float(GRADE_COST[g])
	v -= used(mind, other) * USED_COST
	if rel != null:
		v -= maxi(rel.thefts_seen - 1, 0) * REPEAT_COST
	if move == Move.MISTAKE and g <= Offense.Grade.NUISANCE:
		v += MISTAKE_BONUS
	if gave_back:
		v += GAVE_BACK_BONUS
	if move == Move.SORRY and m.source == Memory.Source.HEARD:
		v += HONEST_BONUS
	return v


## Il giocatore risponde. Restituisce la battuta dell'NPC.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var m: Memory = s.explain.get("memory")
	s.explain = {}
	if m == null:
		return ""
	var mind := s.mind
	var who := AgentState.PLAYER_ID
	var rel := mind.relationship_with(who)
	var values := _values(s, m)
	var move := o.move as Move
	var heard := m.source == Memory.Source.HEARD
	match move:
		Move.PROUD:
			return _proud(s, m, rel, values, ctx, rng)
		Move.DEFY:
			m.apologized = true
			rel.adjust(-5.0, -5.0)
			var level := mind.hostility_toward(who)
			if Hostility.rank(level) < Hostility.rank(Hostility.Level.HOSTILE) and level != Hostility.Level.FLEEING:
				Hostility.raise(rel, Hostility.Level.WARNING if Hostility.rank(level) < Hostility.rank(Hostility.Level.WARNING) else Hostility.Level.HOSTILE)
			s.over = true
			mind.memory.version += 1
			return s.say_or(&"spiega_sfida", ctx, rng, LINES[&"spiega_sfida"], values)
		Move.DENY:
			if not heard:
				m.apologized = true
				rel.add_suspicion(LIE_SUSPICION)
				rel.adjust_lasting(LIE_AFFECTION, LIE_TRUST)
				s.over = true
				mind.memory.version += 1
				return s.say_or(&"spiega_bugia", ctx, rng, LINES[&"spiega_bugia"], values)
			m.apologized = true
			# la sua parola contro quella di chi gliel'ha raccontato
			if Persuasion.passes(Persuasion.deny_chance(mind, m), mind.npc_id, Persuasion.Kind.DECEIVE if m.is_true else Persuasion.Kind.CONVINCE, ctx):
				m.reliability *= 0.4
				Hostility.clear(rel)
				mind.memory.version += 1
				return s.say_or(&"spiega_crede", ctx, rng, LINES[&"spiega_crede"], values)
			Hostility.lower(rel)
			mind.memory.version += 1
			return s.say_or(&"spiega_fredda", ctx, rng, LINES[&"spiega_fredda"], values)
	# ammettere conferma quello che aveva solo sentito dire
	if heard:
		m.reliability = 1.0
	# scuse, o "è stato uno sbaglio": se ha addosso roba sua gliela rende adesso
	var gave_back := _give_back(s, ctx)
	var line := ""
	if gave_back:
		line = s.say_or(&"spiega_ripreso", ctx, rng, LINES[&"spiega_ripreso"], values) + " "
	var v := mercy(mind, who, m, move, gave_back)
	var outcome := Outcome.REJECTS
	if v >= ACCEPT_AT:
		outcome = Outcome.ACCEPTS
	elif v >= COLD_AT:
		outcome = Outcome.COLD
	match outcome:
		Outcome.ACCEPTS:
			MindMemory.accept_apology(mind, m)
			Hostility.clear(rel)
			rel.adjust(3.0, 2.0)
			return line + s.say_or(&"spiega_accetta", ctx, rng, LINES[&"spiega_accetta"], values)
		Outcome.COLD:
			m.apologized = true
			m.salience *= COLD_LEFT
			mind.memory.version += 1
			Hostility.lower(rel)
			return line + s.say_or(&"spiega_fredda", ctx, rng, LINES[&"spiega_fredda"], values)
	m.apologized = true
	mind.memory.version += 1
	s.over = true
	return line + s.say_or(&"spiega_rifiuta", ctx, rng, LINES[&"spiega_rifiuta"], values)


## "Sì, sono stato io. E lo rifarei.": niente più dubbi (la voce è certa e fresca, e
## passa di bocca in bocca come vera), stima e fiducia giù, ostile; chi ha poco fegato,
## davanti a uno che si vanta di una violenza, ha paura e si scansa.
static func _proud(s: DialogueSession, m: Memory, rel: Relationship, values: Dictionary, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	m.apologized = true
	m.reliability = 1.0
	m.salience = maxf(m.salience, 1.0)
	rel.add_suspicion(PROUD_SUSPICION)
	rel.adjust_lasting(PROUD_AFFECTION, PROUD_TRUST)
	var level := mind.hostility_toward(AgentState.PLAYER_ID)
	var violent := Offense.grade_for(mind, m) >= Offense.Grade.VIOLENCE
	var courage := mind.personality.courage if mind.personality != null else 50.0
	if violent and courage < PROUD_SCARED_BELOW and level != Hostility.Level.ATTACKING:
		Hostility.raise(rel, Hostility.Level.FLEEING)
	elif Hostility.rank(level) < Hostility.rank(Hostility.Level.HOSTILE) and level != Hostility.Level.FLEEING:
		Hostility.raise(rel, Hostility.Level.HOSTILE)
	s.over = true
	mind.memory.version += 1
	return s.say_or(&"spiega_fiero", ctx, rng, LINES[&"spiega_fiero"], values)


## Rende all'NPC la roba sua che il giocatore ha in tasca. True se gli ha reso qualcosa.
static func _give_back(s: DialogueSession, ctx: WorldContext) -> bool:
	var from := s.player_inventory
	if from == null or s.mind.agent == null or s.mind.agent.inventory == null:
		return false
	var gave := false
	var sources: Array[Inventory] = [from]
	if ctx.player != null and ctx.player.worn != null:
		sources.append(ctx.player.worn)  # anche i vestiti suoi che hai addosso
	for inv in sources:
		for item: ItemInstance in inv.items.duplicate():
			if item != null and item.owner_id == s.mind.npc_id and Challenge.is_foreign(item, AgentState.PLAYER_ID):
				if Inventory.transfer(item, inv, s.mind.agent.inventory, AgentState.PLAYER_ID, ctx.total_hours()):
					s.mind.stolen_items.erase(item.uid)
					gave = true
	return gave


static func _values(s: DialogueSession, m: Memory) -> Dictionary:
	var mine := m.object == s.mind.npc_id or (m.place != &"" and m.place == s.mind.home_place and m.object == &"")
	var forms: Array = TO_YOUR_FACE.get(m.verb, [])
	var motive: String = forms[1 if mine else 0] if forms.size() == 2 else String(GrudgeTalk.TO_YOUR_FACE.get(m.verb, GrudgeTalk.SOMETHING))
	var owner := MemoryText.name_of(m.object, s.names) if m.object != &"" else "qualcuno"
	# una bestia con un nome si dice per nome: "hai ammazzato Otto", "Otto, il cane di Ottavio"
	if MemoryText.PET_KINDS.has(m.about):
		motive = motive.replace("una mia bestia", String(MemoryText.PETS[m.about])).replace("una bestia di", "%s di" % MemoryText.PET_KINDS[m.about])
	return {
		"motivo": motive.format({"padrone": owner}), "padrone": owner,
		"fatto": MemoryText.describe(m, s.names), "chi": MemoryText.name_of(m.heard_from, s.names) if m.heard_from != &"" else "la gente",
	}
