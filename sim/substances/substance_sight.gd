class_name SubstanceSight
extends RefCounted
## Cosa vuol dire, per un abitante, trovarsi davanti il giocatore ubriaco o fatto
## (scheda 16). Logica pura, sullo stampo di ArmedRules: si vede da fuori
## (SubstanceRules.signs), pesa secondo la moralità, e chi la stessa roba la usa
## non ci trova niente di male (`Personality.likes` contiene l'effetto, es. &"canapa").
## Il ricordo "l'ho visto conciato" (`seen_high`) nasce una volta al giorno e gira come voce.

const VERB := &"seen_high"
## Chiave in NpcMind.told_player: il giorno in cui ha già preso nota.
const TOLD_KEY := "sostanza"
## Ore di gioco prima di farci caso di nuovo vedendolo passare.
const NOTICE_EVERY_HOURS := 3.0
## Peso del ricordo per una moralità media; brillo non lascia ricordo.
const WEIGHT := {
	SubstanceRules.Sign.TIPSY: 0.0,
	SubstanceRules.Sign.HIGH: -6.0,
	SubstanceRules.Sign.WIRED: -8.0,
	SubstanceRules.Sign.DRUNK: -6.0,
	SubstanceRules.Sign.WASTED: -15.0,
}
## Sospetto che sale verso chi gira strafatto o agitato.
const SUSPICION := {SubstanceRules.Sign.WIRED: 4.0, SubstanceRules.Sign.WASTED: 10.0}
## Moralità da cui chi si trova davanti uno strafatto chiude il discorso.
const LEAVES_FROM_MORALITY := 55.0
## L'effetto che si riconosce da ogni segno (per capire se è roba che usa anche lui).
const EFFECT_OF := {
	SubstanceRules.Sign.TIPSY: SubstanceRules.ALCOHOL,
	SubstanceRules.Sign.DRUNK: SubstanceRules.ALCOHOL,
	SubstanceRules.Sign.HIGH: SubstanceRules.CANNABIS,
	SubstanceRules.Sign.WIRED: SubstanceRules.COCAINE,
	SubstanceRules.Sign.WASTED: SubstanceRules.METH,
}

## Battute di ripiego (i frasari possono averne di proprie con la stessa situazione).
const LINES := {
	&"mondo_brillo": "<<Ha|Hai>> già fatto un giro all'osteria, mi sa.",
	&"mondo_ubriaco": "<<Lei sta|Stai>> in piedi per miracolo. <<Vada|Va'>> a dormire, che è meglio.",
	&"mondo_fatto": "Che odore... e quegli occhi rossi. <<Ha|Hai>> fumato roba strana.",
	&"mondo_agitato": "<<Si calmi|Calmati>>, che mi <<fa|fai>> venire l'ansia solo a <<guardarla|guardarti>>.",
	&"mondo_strafatto": "No, no. In quello stato con <<lei|te>> non ci parlo. <<Si faccia|Fatti>> vedere da un medico.",
	&"mondo_complice": "Ah, vedo che <<anche lei|anche tu>>... Ognuno ha le sue medicine, eh.",
}
const SITUATION := {
	SubstanceRules.Sign.TIPSY: &"mondo_brillo",
	SubstanceRules.Sign.DRUNK: &"mondo_ubriaco",
	SubstanceRules.Sign.HIGH: &"mondo_fatto",
	SubstanceRules.Sign.WIRED: &"mondo_agitato",
	SubstanceRules.Sign.WASTED: &"mondo_strafatto",
}


## Vero se `mind` usa anche lei quello che si vede (non giudica).
static func complicit(mind: NpcMind, seen_sign: SubstanceRules.Sign) -> bool:
	var effect: StringName = EFFECT_OF.get(seen_sign, &"")
	return effect != &"" and mind.personality != null and mind.personality.likes.has(effect)


## Peso del ricordo per `mind`: la moralità lo moltiplica (da 0,3 a 1,7), chi usa la
## stessa roba non lo pesa.
static func weight_for(mind: NpcMind, seen_sign: SubstanceRules.Sign) -> float:
	if complicit(mind, seen_sign):
		return 0.0
	var morality := mind.personality.morality if mind.personality != null else 50.0
	return float(WEIGHT.get(seen_sign, 0.0)) * lerpf(0.3, 1.7, morality / 100.0)


## `mind` si trova davanti il giocatore: cosa vede e come la prende, con gli effetti
## sulla mente (sospetto). Vuoto se non c'è niente da dire. Altrimenti {"situation",
## "seen_sign", "first", "weight", "leaves"}: `first` = è la prima volta di oggi, e chi
## chiama fa nascere il ricordo con `weight` (se non è zero).
static func confront(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	if ctx.player == null:
		return {}
	var seen_sign := SubstanceRules.signs(ctx.player.condition, ctx.total_hours())
	if seen_sign == SubstanceRules.Sign.NONE:
		return {}
	var friendly := complicit(mind, seen_sign)
	var first := int(mind.told_player.get(TOLD_KEY, 0)) != ctx.day
	if first:
		mind.told_player[TOLD_KEY] = ctx.day
		if not friendly and SUSPICION.has(seen_sign):
			mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(float(SUSPICION[seen_sign]))
	var morality := mind.personality.morality if mind.personality != null else 50.0
	return {
		"situation": &"mondo_complice" if friendly else SITUATION[seen_sign], "seen_sign": seen_sign, "first": first,
		"weight": weight_for(mind, seen_sign),
		"leaves": seen_sign == SubstanceRules.Sign.WASTED and not friendly and morality >= LEAVES_FROM_MORALITY,
	}


## Il giocatore apre il dialogo conciato: la battuta da aggiungere al saluto (o "") e
## gli effetti. Una volta al giorno; chi non ci vuole parlare chiude il discorso.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var already := int(mind.told_player.get(TOLD_KEY, 0)) == ctx.day
	var seen := confront(mind, ctx)
	if seen.is_empty():
		return ""
	if seen["leaves"]:
		s.over = true
	elif already:
		return ""
	if seen["first"] and float(seen["weight"]) != 0.0:
		s.remember(VERB, seen["weight"])
	mind.reaction_watch["high_at"] = ctx.total_hours()
	var situation: StringName = seen["situation"]
	return s.say_or(situation, ctx, rng, LINES[situation])


static func is_due(mind: NpcMind, now: float) -> bool:
	return now - float(mind.reaction_watch.get("high_at", -99.0)) >= NOTICE_EVERY_HOURS


## A ogni tick, fuori dal dialogo: `mind` vede il giocatore (Awareness) conciato.
## Restituisce quello che confront() ha visto, perché WorldState faccia nascere il
## ricordo (e la voce) e il corpo lo dica ad alta voce; vuoto se non c'è niente di nuovo.
static func notice(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or mind.is_asleep() or mind.is_knocked_out():
		return {}
	var now := ctx.total_hours()
	if not is_due(mind, now):
		return {}
	var seen := confront(mind, ctx)
	if seen.is_empty() or seen["seen_sign"] == SubstanceRules.Sign.TIPSY:
		return {}
	mind.reaction_watch["high_at"] = now
	if float(seen["weight"]) < 0.0:
		ReactionRules.react(mind, Reaction.Kind.TRUST_DOWN, AgentState.PLAYER_ID, now)
	return seen
