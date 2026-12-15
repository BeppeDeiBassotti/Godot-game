class_name ThresholdTalk
extends RefCounted
## "Dove vai? Di sopra è casa mia" (aiutante di DialogueSession come ExplainTalk): chi
## abita sopra una bottega o un ufficio ferma il giocatore che comincia a salire e gli
## chiede conto (ThresholdRules). Il giocatore può scusarsi e tornare giù, dire che
## guardava soltanto, chiedere il permesso (percentuale di Persuasion, la stessa di
## "Posso entrare?") o rispondere male. Dal 15/12/2026 anche inventarsi una scusa
## (percentuale di Persuasion, come ogni inganno) o far finta di niente e salire lo
## stesso (la riga apposta, o Esc: CallOut.walked_off). Lo chiama anche da qualche metro,
## dal bancone (CallOut). Finché non risponde non si parla d'altro.

enum Move { BACK_OFF, LOOKING, ASK, DEFY, EXCUSE, IGNORE }

## Le righe del giocatore.
const LABELS := {
	Move.BACK_OFF: "<<Scusi|Scusa>>, non sapevo. Torno giù.",
	Move.LOOKING: "Stavo solo dando un'occhiata.",
	Move.ASK: "Posso salire un momento?",
	Move.DEFY: "Non sono affari <<suoi|tuoi>>.",
	Move.IGNORE: "[Fai finta di niente e sali]",
}
## Le scuse che il giocatore si può inventare (una per abitante, vedi excuse_label).
const EXCUSES: Array[String] = [
	"Cercavo il bagno.",
	"Credevo fosse l'uscita sul retro.",
	"Mi era sembrato di sentire chiamare di sopra.",
	"Scusi, mi è caduta una moneta sul gradino.",
]
const LOOKING_SUSPICION := 5.0
## Una scusa a cui non crede: più sospetto di un "davo un'occhiata".
const EXCUSE_CAUGHT_SUSPICION := 12.0
const EXCUSE_CAUGHT_TRUST := -4.0
## Quanto è credibile una scusa: da qui si parte, poi fiducia, stima e sospetti.
const EXCUSE_BASE := 0.55
## La seconda volta (stessa scusa o un'altra) ci crede molto meno.
const EXCUSE_AGAIN := 0.3
## Far finta di niente e salire: sgarbo, e da subito è un intruso.
const IGNORE_AFFECTION := -5.0
const IGNORE_TRUST := -6.0
const IGNORE_SUSPICION := 10.0
const DEFY_AFFECTION := -4.0
const DEFY_TRUST := -6.0


## L'abitante lo ferma e chiede. Da qui in poi `s.threshold` è la domanda aperta.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.threshold = {"open": true}
	var wary := s.mind.hostility_toward(AgentState.PLAYER_ID) != Hostility.Level.NONE
	var situation := &"soglia_chiede_dura" if wary else &"soglia_chiede"
	return s.say_or(situation, ctx, rng, ThresholdRules.LINES[situation])


## Le righe del giocatore finché non ha risposto.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for move: int in [Move.BACK_OFF, Move.EXCUSE, Move.LOOKING, Move.ASK, Move.DEFY, Move.IGNORE]:
		var label: String = excuse_label(s.mind) if move == Move.EXCUSE else LABELS[move]
		var o := DialogueOption.make(DialogueOption.Kind.THRESHOLD, label)
		o.move = move
		out.append(o)
	return out


## La scusa da dire a questo abitante: sempre la stessa riga, un'altra se gliene ha
## già raccontata una.
static func excuse_label(mind: NpcMind) -> String:
	var rel: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
	var again := 1 if rel != null and rel.has_tag(&"threshold_excuse") else 0
	var i := absi(hash(String(mind.npc_id)) + again) % EXCUSES.size()
	return EXCUSES[i]


## Quanto ci crede (0..1): fiducia e stima aiutano, sospetti e una scusa già sentita no.
## Chi ce l'ha con lui non ci crede quasi mai.
static func excuse_chance(mind: NpcMind) -> float:
	var who := AgentState.PLAYER_ID
	var chance := EXCUSE_BASE + mind.trust_for(who) / 150.0 + mind.affection_for(who) / 300.0
	var rel: Relationship = mind.relationships.get(who)
	if rel != null:
		chance -= rel.suspicion / 100.0
		if rel.has_tag(&"threshold_excuse"):
			chance -= EXCUSE_AGAIN
	if mind.hostility_toward(who) != Hostility.Level.NONE:
		chance -= 0.3
	return clampf(chance, 0.0, 1.0)


## Il giocatore tira dritto senza rispondere (la riga "[Fai finta di niente e sali]" o
## Esc). Lei se la segna, e se lui sale è un intruso subito (niente tempo per tornare
## giù: WorldProperty.threshold_ignored). Restituisce la situazione della battuta che gli
## grida dietro.
static func ignore(s: DialogueSession, _ctx: WorldContext) -> StringName:
	s.threshold = {}
	var rel := s.mind.relationship_with(AgentState.PLAYER_ID)
	rel.adjust(IGNORE_AFFECTION, IGNORE_TRUST)
	rel.add_suspicion(IGNORE_SUSPICION)
	rel.add_tag(&"threshold_ignored")
	VisitRules.refuse(s.mind, AgentState.PLAYER_ID)
	s.over = true
	return &"soglia_ignorata"


## Il giocatore risponde. Restituisce la battuta dell'abitante.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.threshold = {}
	var mind := s.mind
	var who := AgentState.PLAYER_ID
	var situation := &"soglia_scusa"
	match o.move as Move:
		Move.EXCUSE:
			var rel := mind.relationship_with(who)
			# la riga mostra la percentuale: l'esito è quello (Persuasion, inganno)
			if Persuasion.passes(excuse_chance(mind), mind.npc_id, Persuasion.Kind.DECEIVE, ctx):
				situation = &"soglia_scusa_creduta"
			else:
				rel.add_suspicion(EXCUSE_CAUGHT_SUSPICION)
				rel.adjust(0.0, EXCUSE_CAUGHT_TRUST)
				situation = &"soglia_scusa_smascherata"
			rel.add_tag(&"threshold_excuse")
		Move.IGNORE:
			situation = ignore(s, ctx)
		Move.LOOKING:
			mind.relationship_with(who).add_suspicion(LOOKING_SUSPICION)
			situation = &"soglia_occhiata"
		Move.ASK:
			# la riga mostra la percentuale: l'esito è quello (Persuasion)
			if Persuasion.grants(Persuasion.enter_chance(mind, ctx.hour), mind.npc_id, ctx):
				VisitRules.invite(mind, who, ctx.total_hours())
				situation = &"soglia_permesso"
				s.over = true  # la finestra si chiude e sale davvero
			else:
				VisitRules.refuse(mind, who)
				situation = &"soglia_rifiuta"
		Move.DEFY:
			var rel := mind.relationship_with(who)
			rel.adjust(DEFY_AFFECTION, DEFY_TRUST)
			var level := mind.hostility_toward(who)
			Hostility.raise(rel, Hostility.Level.SUSPICIOUS if level == Hostility.Level.NONE else Hostility.Level.WARNING)
			VisitRules.refuse(mind, who)
			situation = &"soglia_sfida"
			s.over = true
	return s.say_or(situation, ctx, rng, ThresholdRules.LINES[situation])
