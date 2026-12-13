class_name LawTalk
extends RefCounted
## Il colloquio con l'appuntato prima di una multa o della cella (scheda 15; aiutante di
## DialogueSession come AlarmTalk). Quando raggiunge il giocatore che inseguiva non lo
## porta via e basta: gli contesta il fatto ("Mi risulta che...") e lo lascia rispondere.
## Il giocatore può accettare, spiegarsi (percentuale di Persuasion: più facile se
## l'appuntato l'ha solo sentito dire, quasi impossibile se l'ha visto lui) o rifiutarsi
## di seguirlo. L'esito va in `LawBook.hearing`: la multa, la cella o l'inseguimento che
## riprende li fa il corpo dell'appuntato (NpcLaw) quando la finestra si chiude.

enum Move { ACCEPT, EXPLAIN, REFUSE }

const LABELS := {
	Move.ACCEPT: "È vero, appuntato. Faccia quello che deve.",
	Move.EXPLAIN: "Non è andata così. Mi lasci spiegare.",
	Move.REFUSE: "Io con lei non vengo da nessuna parte.",
}
## Gli esiti scritti in LawBook.hearing["outcome"].
const ACCEPTED := "accetta"
const EXCUSED := "creduto"
const NOT_BELIEVED := "non_creduto"
const REFUSED := "rifiuta"
## Quanto è credibile chi si spiega: da qui si parte.
const HEARSAY_BASE := 0.55   ## l'appuntato l'ha solo sentito dire
const SEEN_BASE := 0.1       ## l'ha visto con i suoi occhi
const ARREST_PENALTY := 0.25 ## una cosa da cella non si liquida a parole
const RECORD_PENALTY := 0.15 ## è già stato multato o arrestato

const LINES := {
	&"legge_contesta": "[[Un momento. Mi risulta che {fatto}. Cos'ha da dire?|Favorisca. Mi hanno riferito che {fatto}. È vero?|Devo farle una domanda. Mi dicono che {fatto}. Sentiamo.]]",
	&"legge_contesta_visto": "[[Fermo. L'ho visto io: {fatto}. Ha qualcosa da dire a sua discolpa?|C'ero anch'io: {fatto}. Sentiamo cos'ha da dire.]]",
	&"legge_procede": "[[Bene. Almeno non me la fa lunga.|Ecco. Così si ragiona. Procediamo.]]",
	&"legge_creduto": "[[Mh. Può darsi che mi abbiano riferito male. Per stavolta vada. Ma la tengo d'occhio.|Va bene. Metto a verbale la sua versione. E che non succeda più.]]",
	&"legge_non_creduto": "[[Non mi convince. La legge è legge.|Belle parole. Ma i fatti sono fatti.]]",
	&"legge_resiste": "[[Ah, è così? Allora la vengo a prendere io!|Resistenza a pubblico ufficiale! Peggio per lei!]]",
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
	s.law_ask = h
	var situation := &"legge_contesta_visto" if bool(h.get("seen", false)) else &"legge_contesta"
	return s.say_or(situation, ctx, rng, LINES[situation], _values(h))


static func options(_s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for move: int in [Move.ACCEPT, Move.EXPLAIN, Move.REFUSE]:
		var o := DialogueOption.make(DialogueOption.Kind.LAW, String(LABELS[move]))
		o.move = move
		out.append(o)
	return out


## Quanto gli crede se si spiega (0..1): la fiducia che ha in lui, e contro: l'averlo
## visto, la gravità, i precedenti.
static func explain_chance(s: DialogueSession) -> float:
	var h := s.law_ask
	var c := SEEN_BASE if bool(h.get("seen", false)) else HEARSAY_BASE
	c += s.mind.trust_for(AgentState.PLAYER_ID) / 150.0
	if bool(h.get("arrest", false)):
		c -= ARREST_PENALTY
	if _has_record(s.mind):
		c -= RECORD_PENALTY
	return clampf(c, 0.0, 1.0)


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
	var situation := &"legge_procede"
	var outcome := ACCEPTED
	match o.move:
		Move.EXPLAIN:
			if Persuasion.passes(explain_chance(s), s.mind.npc_id, Persuasion.Kind.CONVINCE, ctx):
				situation = &"legge_creduto"
				outcome = EXCUSED
			else:
				situation = &"legge_non_creduto"
				outcome = NOT_BELIEVED
		Move.REFUSE:
			situation = &"legge_resiste"
			outcome = REFUSED
	var line := s.say_or(situation, ctx, rng, LINES[situation], _values(h))
	h["outcome"] = outcome
	h["said"] = String(LABELS[o.move])
	s.law_ask = {}
	s.over = true
	return line


## L'appuntato l'ha già multato o arrestato una volta (lo ricorda).
static func _has_record(mind: NpcMind) -> bool:
	for m: Memory in mind.memory.about(AgentState.PLAYER_ID):
		if m.verb == Justice.VERB_FINED or m.verb == Justice.VERB_ARRESTED:
			return true
	return false


static func _values(h: Dictionary) -> Dictionary:
	return {"fatto": String(h.get("fatto", "ha combinato un guaio")), Challenge.LISTENER: Challenge.LISTENER_PLAYER}
