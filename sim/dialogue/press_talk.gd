class_name PressTalk
extends RefCounted
## Mettere pressione a parole, o toglierla (logica pura, aiutante di DialogueSession):
## minacciare, calmare, accusare. Si arriva qui dalle righe di "Cambia registro…"
## (options / use, che portano anche a FlirtTalk). Come la prende l'abitante viene dal suo fegato (Assault.courage, lo
## stesso della rissa e delle armi viste), dalla stima e da cosa ha da nascondere.
## Vedi docs/schede/11_dialoghi.md, sezione 2f.

## Verbi dei ricordi che restano (soggetto = il giocatore, oggetto = l'abitante).
const VERB_THREAT := &"threatened"
## La stessa frase senza un'arma in mano (regola dell'utente del 15/12/2026: "Parla, o
## finisce male" detto così non è una minaccia vera): una prepotenza, grado NUISANCE.
const VERB_INTIMIDATED := &"intimidated"
const VERB_ACCUSED := &"accused"
const WEIGHT_THREAT := -30.0
const WEIGHT_ACCUSED := -12.0
## Una minaccia costa stima e fiducia per sempre, anche quando funziona.
const THREAT_AFFECTION := -8.0
const THREAT_TRUST := -10.0
const THREAT_SUSPICION := 10.0
## Con un'arma in mano una minaccia pesa di più (toglie fegato a chi la sente).
const ARMED_FEAR := 15.0
## Calmare: probabilità di base, e quanto ne toglie parlare con un'arma in mano.
const CALM_BASE := 0.45
const CALM_ARMED := -0.3
const CALM_SUSPICION := -6.0
## Un'accusa: stima e fiducia perse; se ha un segreto ancora sepolto, il sospetto che
## tu sappia qualcosa.
const ACCUSE_AFFECTION := -4.0
const ACCUSE_TRUST := -3.0
const ACCUSE_SUSPICION := 8.0
## Situazioni di frasario (facoltative) con la battuta di ripiego.
const LINES := {
	&"minaccia_paura": "Va bene, va bene! Non <<mi faccia|farmi>> niente. Me ne vado, non ho visto niente.",
	&"minaccia_fredda": "Certe cose a me non si dicono. Fuori dai piedi, e che non <<la|ti>> riveda.",
	&"minaccia_sfida": "Ah sì? <<Ci provi|Provaci>>. <<Venga|Vieni>> avanti, che vediamo.",
	&"calma_bene": "…Va bene. Va bene. Parliamo.",
	&"calma_male": "Calmo un accidente. Con <<lei|te>> non ho finito.",
	&"calma_niente": "Calmo sono calmo. Perché, dovrei agitarmi?",
	&"accusa_offeso": "Io? Ma come si <<permette|permetti>>! Badi a quello che dice.",
	&"accusa_nega": "Io… no. Non so di cosa <<parla|parli>>. Chi <<le|ti>> ha messo in testa certe cose?",
	&"accusa_basta": "Adesso basta. Non sto qui a farmi dare del delinquente.",
}


## Le righe di "Cambia registro…": come le dice il giocatore.
const LABELS := {
	PhraseActs.FLIRT: "(Fai il filo) «<<Lo sa|Lo sai>> che mi <<piace|piaci>> proprio?»",
	PhraseActs.CALM: "(Calma) «Non voglio guai. Parliamone con calma.»",
	PhraseActs.ACCUSE: "(Accusa) «<<Lei|Tu>> mi <<nasconde|nascondi>> qualcosa di grosso.»",
	PhraseActs.THREAT: "(Minaccia) «<<Parli|Parla>>, o finisce male.»",
	# richiesta dell'utente del 15/12/2026: le minacce vere e gli insulti pesanti come righe
	PhraseActs.DEATH_THREAT: "(Minaccia sul serio) «<<La|Ti>> ammazzo. <<Ha|Hai>> capito? <<La|Ti>> ammazzo.»",
	PhraseActs.INSULT: "(Insulta) «<<Lei è|Sei>> un verme schifoso, ecco cosa <<è|sei>>.»",
}


## Le righe che il giocatore può scegliere adesso: fare il filo, accusare e
## minacciare sempre; calmare solo se c'è qualcosa da calmare.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for act: StringName in LABELS:
		if act == PhraseActs.CALM and (not is_upset(s.mind) or s.pressed.has(PhraseActs.CALM)):
			continue
		var o := DialogueOption.make(DialogueOption.Kind.PRESS, LABELS[act])
		o.act = act
		out.append(o)
	return out


## Il giocatore ha scelto la riga `act`. Restituisce la battuta dell'abitante.
static func use(s: DialogueSession, act: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	match act:
		PhraseActs.FLIRT:
			return FlirtTalk.flirt(s, ctx, rng)
		PhraseActs.CALM:
			return calm(s, ctx, rng)
		PhraseActs.ACCUSE:
			return accuse(s, ctx, rng)
		PhraseActs.INSULT:
			return CrudeTalk.heavy_insult(s, ctx, rng)
		PhraseActs.DEATH_THREAT:
			return threaten(s, ctx, rng, true)
	return threaten(s, ctx, rng)


## Il giocatore minaccia. Se la minaccia riesce (Persuasion.threat_chance: meno fegato
## ha, più è facile) si spaventa e scappa dal discorso, e lo racconterà. Se non riesce,
## chi ha tanto fegato la prende come una sfida e gli altri ti cacciano.
## In ogni caso il discorso finisce e il fatto resta.
## `serious`: "Ti ammazzo" (PhraseActs.DEATH_THREAT), una minaccia vera anche a mani
## vuote; altrimenti è vera solo con un'arma in mano (armed_threat).
static func threaten(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator, serious := false) -> String:
	var mind := s.mind
	var rel := mind.relationship_with(AgentState.PLAYER_ID)
	# prima di toccare la stima: il numero a schermo è quello di prima della minaccia
	var courage := Persuasion.threat_courage(s, ctx)
	var scared := Persuasion.passes(Persuasion.threat_chance(s, ctx), mind.npc_id, Persuasion.Kind.INTIMIDATE, ctx)
	rel.adjust_lasting(THREAT_AFFECTION, THREAT_TRUST)
	rel.add_suspicion(THREAT_SUSPICION)
	s.remember(VERB_THREAT if serious or armed_threat(ctx) else VERB_INTIMIDATED, WEIGHT_THREAT)
	s.over = true
	var now := ctx.total_hours()
	if scared:
		Hostility.raise(rel, Hostility.Level.FLEEING)
		ReactionRules.react(mind, Reaction.Kind.ALARM, AgentState.PLAYER_ID, now)
		return _say(s, &"minaccia_paura", ctx, rng)
	if courage >= Assault.FIGHT_AT:
		Hostility.raise(rel, Hostility.Level.HOSTILE)
		ReactionRules.react(mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
		return _say(s, &"minaccia_sfida", ctx, rng)
	Hostility.raise(rel, Hostility.Level.WARNING)
	ReactionRules.react(mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
	return _say(s, &"minaccia_fredda", ctx, rng)


## C'è qualcosa da calmare? (ostilità, o un bel po' di sospetto)
static func is_upset(mind: NpcMind) -> bool:
	var rel: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
	return rel != null and (rel.hostility != Hostility.Level.NONE or rel.suspicion >= 10.0)


## Probabilità (0..1) che le parole buone facciano effetto: intesa, socievolezza, e
## niente armi in mano. È il numero a destra della riga (Persuasion).
static func calm_chance(s: DialogueSession, ctx: WorldContext) -> float:
	var c := CALM_BASE + s.rapport() / 200.0 + (s.mind.personality.sociability - 50.0) / 200.0
	if ctx.player != null and bool(ArmedRules.sight(ctx.player, false, ctx.hour).get("drawn", false)):
		c += CALM_ARMED
	return clampf(c, 0.05, 0.9)


## Il giocatore prova a calmarlo. Una volta per conversazione: se va, l'ostilità
## scende di un grado e il sospetto cala; se non va, niente.
static func calm(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if not is_upset(s.mind) or s.pressed.has(PhraseActs.CALM):
		return _say(s, &"calma_niente", ctx, rng)
	s.pressed.append(PhraseActs.CALM)
	if not Persuasion.passes(calm_chance(s, ctx), s.mind.npc_id, Persuasion.Kind.CONVINCE, ctx):
		return _say(s, &"calma_male", ctx, rng)
	var rel := s.mind.relationship_with(AgentState.PLAYER_ID)
	if rel.hostility != Hostility.Level.NONE:
		rel.hostility = Hostility.NEXT_LEVEL[rel.hostility]
		rel.hostility_hours_left = Hostility.DURATION_HOURS.get(rel.hostility, 0.0)
	rel.add_suspicion(CALM_SUSPICION)
	return _say(s, &"calma_bene", ctx, rng)


## Ha un segreto ancora sepolto: un'accusa lo tocca sul vivo.
static func has_something_to_hide(mind: NpcMind, knowledge: PlayerKnowledge = null) -> bool:
	return SecretRules.hides_from_player(mind, knowledge)


## Il giocatore lo accusa. Chi ha qualcosa da nascondere nega e si allarma (la faccia
## lo tradisce, come per ogni bugia); chi non ha niente si offende. La seconda volta
## chiude il discorso.
static func accuse(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var rel := s.mind.relationship_with(AgentState.PLAYER_ID)
	rel.adjust_lasting(ACCUSE_AFFECTION, ACCUSE_TRUST)
	s.remember(VERB_ACCUSED, WEIGHT_ACCUSED)
	if s.pressed.has(PhraseActs.ACCUSE):
		s.over = true
		return _say(s, &"accusa_basta", ctx, rng)
	s.pressed.append(PhraseActs.ACCUSE)
	if has_something_to_hide(s.mind, s.knowledge):
		rel.add_suspicion(ACCUSE_SUSPICION)
		s.lied()
		return _say(s, &"accusa_nega", ctx, rng)
	return _say(s, &"accusa_offeso", ctx, rng)


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	return s.say_or(situation, ctx, rng, LINES[situation], {Challenge.LISTENER: Challenge.LISTENER_PLAYER})


## Una minaccia vera: detta con un'arma (lama o da fuoco) in mano, che l'altro vede.
## Senza, è una prepotenza a parole (VERB_INTIMIDATED).
static func armed_threat(ctx: WorldContext) -> bool:
	if ctx == null or ctx.player == null:
		return false
	var seen := ArmedRules.sight(ctx.player, false, ctx.hour)
	return bool(seen.get("drawn", false)) and int(seen.get("threat", ArmedRules.Threat.NONE)) >= ArmedRules.Threat.BLADE
