class_name CrudeTalk
extends RefCounted
## Parole grosse (logica pura, aiutante di DialogueSession): la parolaccia detta
## davanti a un abitante e l'insulto pesante detto a lui. Si arriva qui solo da una
## frase scritta a mano (FreeTalk). Come la prende viene dal carattere
## (CharacterTraits.swearing_taste) e, per gli insulti, dal fegato (Assault.courage).
## Vedi docs/schede/11_dialoghi.md, sezione 2h.

## Sotto questo gusto una parolaccia lo offende, sopra quest'altro lo fa ridere.
const OFFENDED_BELOW := -0.25
const AMUSED_FROM := 0.2
## Un insulto pesante a chi ha fegato e la mano lesta (impulsività da qui in su): ti
## mena (richiesta dell'utente del 15/12/2026). I bambini mai.
const SWING_IMPULSIVITY := 55.0
## Quanto costa a chi si offende (passa in poche ore), e quanto alla seconda volta.
const SWEAR_AFFECTION := -3.0
const SWEAR_AGAIN := -5.0
## Chi ci ride sopra si scalda un poco (con il freno di PlayerTalk.gain_affection).
const SWEAR_LIKED := 1.0
## Un insulto pesante: stima e fiducia perse per davvero, e il ricordo che resta.
const HEAVY_AFFECTION := -14.0
const HEAVY_TRUST := -6.0
const VERB_CURSED := &"cursed_at"
const WEIGHT_CURSED := -55.0
## Situazioni di frasario (facoltative) con la battuta di ripiego.
const LINES := {
	&"parolaccia_offeso": "Ma come <<parla|parli>>! Certe parole davanti a me no, per piacere.",
	&"parolaccia_basta": "Ho detto di no. Con chi parla così io non ci sto. Buona giornata.",
	&"parolaccia_ride": "Ah! <<Lo dica|Dillo>> più forte, che qui la pensano tutti così.",
	&"parolaccia_niente": "Eh. Quando ci vuole ci vuole.",
	&"insulto_pesante_caccia": "Cosa <<ha|hai>> detto? Fuori dai piedi, prima che mi scordi l'educazione.",
	&"insulto_pesante_mena": "[[<<Lo ripeta|Ripetilo>>, se <<ha|hai>> coraggio! Adesso <<gliele|te le>> do io!|Come <<mi ha|mi hai>> chiamato? <<Venga|Vieni>> qui!|Adesso <<le|ti>> insegno io l'educazione!]]",
	&"insulto_pesante_ferito": "…Non c'era bisogno. Non c'era proprio bisogno.",
	&"insulto_pesante_gelo": "Bene. Adesso so con chi ho a che fare. Abbiamo finito.",
}


## C'è una parola pesante nella frase?
static func is_vulgar(text: String) -> bool:
	# Le parole pesanti stanno in WordLists.vulgar (data/dialogue/parole.tres).
	return WordLists.find_in(KeywordReader.normalise(text), WordLists.current().vulgar) != ""


## Il giocatore dice una parolaccia (non contro di lui). Chi è di chiesa o delicato si
## offende, e alla seconda chiude il discorso; chi è ruvido ci ride; agli altri non
## fa né caldo né freddo.
static func swear(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var taste := CharacterTraits.swearing_taste(mind.personality)
	var again := s.pressed.has(PhraseActs.SWEAR)
	s.pressed.append(PhraseActs.SWEAR)
	var now := ctx.total_hours()
	if taste < OFFENDED_BELOW:
		var rel := mind.relationship_with(AgentState.PLAYER_ID)
		ReactionRules.react(mind, Reaction.Kind.TRUST_DOWN, AgentState.PLAYER_ID, now)
		if again:
			rel.adjust(SWEAR_AGAIN, 0.0)
			s.over = true
			return _say(s, &"parolaccia_basta", ctx, rng)
		rel.adjust(SWEAR_AFFECTION, 0.0)
		return _say(s, &"parolaccia_offeso", ctx, rng)
	if taste >= AMUSED_FROM and mind.regard_for(AgentState.PLAYER_ID) > MindMemory.GRUDGE:
		if not again:
			PlayerTalk.gain_affection(mind, SWEAR_LIKED, now, &"risata")
			ReactionRules.react(mind, Reaction.Kind.LIKE, AgentState.PLAYER_ID, now)
		return _say(s, &"parolaccia_ride", ctx, rng)
	return _say(s, &"parolaccia_niente", ctx, rng)


## Il giocatore lo copre di insulti. Costa molto più di un "mi sta antipatico", resta
## nei ricordi (e gira), e il discorso finisce: chi ha fegato ti caccia, chi nasconde
## le ferite ci resta male in silenzio, gli altri ti gelano.
static func heavy_insult(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var rel := mind.relationship_with(AgentState.PLAYER_ID)
	var courage := Assault.courage(mind.personality, mind.regard_for(AgentState.PLAYER_ID), mind.agent.condition.health, false)
	rel.adjust_lasting(HEAVY_AFFECTION, HEAVY_TRUST)
	s.remember(VERB_CURSED, WEIGHT_CURSED)
	s.over = true
	var now := ctx.total_hours()
	if courage >= Assault.FIGHT_AT and swings(mind):
		Assault.set_level(rel, Hostility.Level.ATTACKING)
		ReactionRules.react(mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
		return _say(s, &"insulto_pesante_mena", ctx, rng)
	if courage >= Assault.FIGHT_AT:
		Hostility.raise(rel, Hostility.Level.WARNING)
		ReactionRules.react(mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
		return _say(s, &"insulto_pesante_caccia", ctx, rng)
	if CharacterTraits.hides_hurt(mind.personality) or courage < Assault.FLEE_BELOW:
		ReactionRules.react(mind, Reaction.Kind.TRUST_DOWN, AgentState.PLAYER_ID, now)
		return _say(s, &"insulto_pesante_ferito", ctx, rng)
	ReactionRules.react(mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
	return _say(s, &"insulto_pesante_gelo", ctx, rng)


## Risponde alle parole con le mani: un adulto con la mano lesta.
static func swings(mind: NpcMind) -> bool:
	return mind != null and not Childhood.is_child(mind) and mind.personality != null \
			and mind.personality.impulsivity >= SWING_IMPULSIVITY


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	return s.say_or(situation, ctx, rng, LINES[situation], {Challenge.LISTENER: Challenge.LISTENER_PLAYER})
