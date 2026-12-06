class_name ThresholdTalk
extends RefCounted
## "Dove vai? Di sopra è casa mia" (aiutante di DialogueSession come ExplainTalk): chi
## abita sopra una bottega o un ufficio ferma il giocatore che comincia a salire e gli
## chiede conto (ThresholdRules). Il giocatore può scusarsi e tornare giù, dire che
## guardava soltanto, chiedere il permesso (percentuale di Persuasion, la stessa di
## "Posso entrare?") o rispondere male. Finché non risponde non si parla d'altro.

enum Move { BACK_OFF, LOOKING, ASK, DEFY }

## Le righe del giocatore.
const LABELS := {
	Move.BACK_OFF: "<<Scusi|Scusa>>, non sapevo. Torno giù.",
	Move.LOOKING: "Stavo solo dando un'occhiata.",
	Move.ASK: "Posso salire un momento?",
	Move.DEFY: "Non sono affari <<suoi|tuoi>>.",
}
const LOOKING_SUSPICION := 5.0
const DEFY_AFFECTION := -4.0
const DEFY_TRUST := -6.0


## L'abitante lo ferma e chiede. Da qui in poi `s.threshold` è la domanda aperta.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.threshold = {"open": true}
	var wary := s.mind.hostility_toward(AgentState.PLAYER_ID) != Hostility.Level.NONE
	var situation := &"soglia_chiede_dura" if wary else &"soglia_chiede"
	return s.say_or(situation, ctx, rng, ThresholdRules.LINES[situation])


## Le righe del giocatore finché non ha risposto.
static func options(_s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for move: int in [Move.BACK_OFF, Move.LOOKING, Move.ASK, Move.DEFY]:
		var o := DialogueOption.make(DialogueOption.Kind.THRESHOLD, LABELS[move])
		o.move = move
		out.append(o)
	return out


## Il giocatore risponde. Restituisce la battuta dell'abitante.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.threshold = {}
	var mind := s.mind
	var who := AgentState.PLAYER_ID
	var situation := &"soglia_scusa"
	match o.move as Move:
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
