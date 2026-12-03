class_name TalkEnd
extends RefCounted
## La fine naturale di una conversazione (logica pura, aiutante di DialogueSession):
## un abitante non resta a parlare all'infinito. Chi ha un impegno importante in corso
## o imminente taglia corto dopo poche battute, chi ha un bisogno urgente pure, e
## dopo un po' chiunque ne ha abbastanza (un amico più tardi, un riservato prima).
## Situazioni facoltative `fine_*` con ripiego in LINES.
## Vedi docs/schede/11_dialoghi.md, sezione 3.

## Da questa importanza un impegno fa tagliare corto.
const IMPORTANT := 0.6
## Un impegno che comincia entro queste ore conta già.
const SOON_HOURS := 0.25
## Battute che concede con un impegno o un bisogno che preme.
const HURRIED_TURNS := 3
## Battute dopo cui ne ha abbastanza comunque.
const LONG_TURNS := 14
const RESERVED_TURNS := 9
## Battute in più per chi stima (da FRIEND in su).
const FRIEND := 30.0
const FRIEND_HURRIED := 1
const FRIEND_LONG := 6

## Come dice il bisogno che lo porta via.
const NEEDS := {
	&"fame": "devo mettere qualcosa sotto i denti",
	&"sete": "ho la gola secca",
	&"energia": "casco dal sonno",
	&"igiene": "devo darmi una sistemata",
	&"bagno": "devo scappare un attimo",
}
## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"fine_impegno": "Adesso devo proprio andare: {impegno}.",
	&"fine_bisogno": "<<Mi scusi|Scusa>>, ma {bisogno}. Ne riparliamo.",
	&"fine_stanco": "Abbiamo parlato abbastanza, per oggi.",
}


## Perché dovrebbe andarsene adesso: {} se può restare, altrimenti
## {"situation", "values"}. Regola pura: non cambia niente.
static func reason(s: DialogueSession, ctx: WorldContext) -> Dictionary:
	var mind := s.mind
	var friend := mind.regard_for(AgentState.PLAYER_ID) >= FRIEND
	var hurried := HURRIED_TURNS + (FRIEND_HURRIED if friend else 0)
	if s.turns >= hurried:
		var entry := pressing(mind, ctx.total_hours())
		if not entry.is_empty():
			return {"situation": &"fine_impegno", "values": {"impegno": String(entry["label"]).to_lower()}}
		var need := mind.lowest_need()
		if need != null and need.value < NpcMind.URGENT_NEED and NEEDS.has(need.id):
			return {"situation": &"fine_bisogno", "values": {"bisogno": NEEDS[need.id]}}
	var limit := RESERVED_TURNS if CharacterTraits.is_reserved(mind.personality) else LONG_TURNS
	if s.turns >= limit + (FRIEND_LONG if friend else 0):
		return {"situation": &"fine_stanco", "values": {}}
	return {}


## L'impegno importante in corso, o che comincia tra poco; {} se non ce n'è.
static func pressing(mind: NpcMind, now: float) -> Dictionary:
	var due := mind.agenda.due(now)
	if not due.is_empty() and float(due["importance"]) >= IMPORTANT:
		return due
	for e in mind.agenda.entries:
		if Agenda.is_open(e) and float(e["importance"]) >= IMPORTANT \
				and float(e["start"]) > now and float(e["start"]) - now <= SOON_HOURS:
			return e
	return {}


## Dopo ogni risposta dell'abitante: conta la battuta e, se è ora, aggiunge il
## congedo e chiude. Non interrompe una domanda aperta (sfida, promessa, invito).
static func after_turn(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> void:
	s.turns += 1
	if s.over or s.is_asked():
		return  # ha appena fatto una domanda (il nome, un prezzo, un invito): aspetta la risposta
	var why := reason(s, ctx)
	if why.is_empty():
		return
	var situation: StringName = why["situation"]
	var values: Dictionary = why["values"]
	values[Challenge.LISTENER] = Challenge.LISTENER_PLAYER
	var bye := s.say_or(situation, ctx, rng, LINES[situation], values)
	s.npc_line = "%s %s" % [s.npc_line, bye]
	s.over = true
