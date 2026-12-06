class_name FlirtTalk
extends RefCounted
## Fare il filo a un abitante (logica pura, aiutante di DialogueSession). Si arriva
## qui solo da una frase scritta a mano (FreeTalk). Non c'è una risposta giusta: come
## la prende viene da quello che c'è già tra i due (stima, se sta con qualcuno,
## l'intesa tirata a sorte di Bonds) e dal carattere. Se l'intesa c'è, l'attrazione
## cresce come tra abitanti (Bonds.after_flirt), e da Bonds.CRUSH è lui a cercarti
## (Intention.COURT, IntentTalk). Vedi docs/schede/11_dialoghi.md, sezione 2h.

## Dopo quante volte nella stessa conversazione diventa troppo, e quando chiude.
const TOO_MUCH := 2
const ENOUGH := 3
## Quanto costa insistere, e provarci con chi non ti può vedere o è impegnato.
const PUSHY_AFFECTION := -4.0
const UNWELCOME_AFFECTION := -2.0
## Il piccolo piacere di un complimento gradito (con il freno di PlayerTalk).
const PLEASED := 2.0
## Il ricordo che resta (soggetto = giocatore): gira come ogni voce, e pesa secondo
## come è stato preso.
const VERB := &"flirted_with"
const WEIGHT_WELCOME := 6.0
const WEIGHT_UNWELCOME := -10.0
## Dove la mente segna il giorno dell'ultima volta che ha contato (reaction_watch).
const WATCH_DAY := "flirt_day"
## Situazioni di frasario (facoltative) con la battuta di ripiego.
const LINES := {
	&"flirt_gelo": "Con me certe moine non attaccano. <<Lasci|Lascia>> perdere.",
	&"flirt_impegnato": "<<Guardi|Guarda>> che io sto con {chi}. Certe cose <<le dica|dille>> a qualcun altro.",
	&"flirt_troppo": "Adesso <<sta|stai>> esagerando. Una volta fa piacere, così no.",
	&"flirt_basta": "Basta così. Ne riparliamo quando <<le|ti>> sarà passata.",
	&"flirt_ride": "Ah ah! Ma <<senta|senti>> questo. <<Mi fa|Mi fai>> ridere, <<lo sa|lo sai>>?",
	&"flirt_imbarazzo": "Eh… grazie, credo. Parliamo d'altro, va'.",
	&"flirt_arrossisce": "Io… ma cosa <<dice|dici>>. Non… non si dicono certe cose così.",
	&"flirt_gradito": "Però. Era un pezzo che nessuno me lo diceva. <<Continui|Continua>> pure.",
	&"flirt_bambino": "Eh? Non ho capito. Io vado a giocare.",
	&"flirt_ricambia": "<<Lo sa|Lo sai>> che ci pensavo anch'io? <<Si faccia|Fatti>> vedere, una di queste sere.",
}


## Il giocatore gli fa il filo. Restituisce la battuta.
static func flirt(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var me := AgentState.PLAYER_ID
	var rel := mind.relationship_with(me)
	var now := ctx.total_hours()
	if Childhood.is_child(mind):
		# a un bambino certe cose non si dicono: non capisce, e se ne va
		ReactionRules.react(mind, Reaction.Kind.PUZZLED, me, now)
		s.over = true
		return _say(s, &"flirt_bambino", ctx, rng)
	var times := s.pressed.count(PhraseActs.FLIRT)
	s.pressed.append(PhraseActs.FLIRT)
	if times >= TOO_MUCH:
		rel.adjust(PUSHY_AFFECTION, 0.0)
		ReactionRules.react(mind, Reaction.Kind.ANGER, me, now)
		if times >= ENOUGH:
			s.over = true
			return _say(s, &"flirt_basta", ctx, rng)
		return _say(s, &"flirt_troppo", ctx, rng)
	if mind.regard_for(me) < MindMemory.GRUDGE or rel.hostility != Hostility.Level.NONE:
		_unwelcome(s, rel, now, times)
		return _say(s, &"flirt_gelo", ctx, rng)
	var partner := Bonds.partner_of(mind)
	if partner != &"" and rel.attraction < Bonds.CRUSH:
		_unwelcome(s, rel, now, times)
		return _say(s, &"flirt_impegnato", ctx, rng, {"chi": MemoryText.name_of(partner, s.names)})
	var age := int(ctx.ages.get(me, 0))
	var spark := Bonds.chemistry(mind, me, age, rng) >= Bonds.SPARK
	# conta una volta al giorno: ripeterlo non lo fa innamorare più in fretta
	var counts := int(mind.reaction_watch.get(WATCH_DAY, -1)) != ctx.day
	if counts:
		mind.reaction_watch[WATCH_DAY] = ctx.day
		if spark:
			Bonds.after_flirt(mind, me, age, rng)
			PlayerTalk.gain_affection(mind, PLEASED, now, &"flirt")
			s.remember(VERB, WEIGHT_WELCOME)
	if not spark:
		# niente intesa: non se la prende, ma non scatta niente
		ReactionRules.react(mind, Reaction.Kind.PUZZLED, me, now)
		var laughs := mind.personality.sociability >= 60.0 and not CharacterTraits.is_shy(mind.personality)
		return _say(s, &"flirt_ride" if laughs else &"flirt_imbarazzo", ctx, rng)
	ReactionRules.react(mind, Reaction.Kind.LIKE, me, now)
	if rel.attraction >= Bonds.CRUSH:
		return _say(s, &"flirt_ricambia", ctx, rng)
	return _say(s, &"flirt_arrossisce" if CharacterTraits.is_shy(mind.personality) else &"flirt_gradito", ctx, rng)


static func _unwelcome(s: DialogueSession, rel: Relationship, now: float, times: int) -> void:
	ReactionRules.react(s.mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
	if times == 0:
		rel.adjust(UNWELCOME_AFFECTION, 0.0)
		s.remember(VERB, WEIGHT_UNWELCOME)


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	var all := {Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	all.merge(values)
	return s.say_or(situation, ctx, rng, LINES[situation], all)
