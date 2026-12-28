class_name DoorTalk
extends RefCounted
## Alla porta di casa apre uno di famiglia che non è quello che cercavi (hai bussato da
## Ernesto, apre Ines o Michele): dopo il saluto dice dov'è. "Papà è qua fuori", "Mio
## marito dorme", "Ernesto non c'è, sarà all'osteria". Regole pure; il dove lo dà
## VisitRules.whereabouts, le parole passano dal frasario (R: chi sceglie non scrive frasi).

## Le battute di ripiego (`porta_altro_*`) stanno in VisitRules.LINES con le altre della porta.
## Come chiama il padrone di casa chi gli apre la porta: i figli "papà" e "la mamma",
## gli altri "mio marito", "mia moglie"…
const CHILD_WORDS := {&"padre": "Papà", &"madre": "La mamma"}


## Come `opener` chiama `sought` parlando con uno di fuori (a inizio frase).
static func name_for(opener: NpcMind, sought: StringName, names: Dictionary) -> String:
	var role := StringName(opener.family.get(sought, &""))
	if CHILD_WORDS.has(role):
		return CHILD_WORDS[role]
	if Childhood.MINE.has(role):
		var mine := String(Childhood.MINE[role])
		return mine.substr(0, 1).to_upper() + mine.substr(1)
	return MemoryText.name_of(sought, names)


## La situazione da dire e i suoi valori. `where`: VisitRules.Whereabouts del padrone.
## Di chi è via per una cosa che non si dice (CovertRules) non si dice dov'è.
static func pick(opener: NpcMind, sought: NpcMind, where: VisitRules.Whereabouts, ctx: WorldContext, names: Dictionary) -> Dictionary:
	if opener == null or sought == null or sought.is_dead() or where == VisitRules.Whereabouts.HERE:
		return {}
	var values := {"chi": name_for(opener, sought.npc_id, names)}
	match where:
		VisitRules.Whereabouts.OUTSIDE:
			return {"situation": &"porta_altro_fuori", "values": values}
		VisitRules.Whereabouts.ASLEEP:
			return {"situation": &"porta_altro_dorme", "values": values}
	var there := ctx.place_of(sought.npc_id)
	if not CovertRules.is_doing(sought, ctx.total_hours()) and (AskAbout.PLACES.has(there) or AskAbout.ELSEWHERE.has(there)):
		values["luogo"] = AskAbout.PLACES[there][1] if AskAbout.PLACES.has(there) else AskAbout.ELSEWHERE[there]
		return {"situation": &"porta_altro_posto", "values": values}
	return {"situation": &"porta_altro_via", "values": values}


## Aggiunge al saluto di chi ha aperto dov'è la persona cercata. Vero se ha detto qualcosa.
static func tell(s: DialogueSession, sought: NpcMind, where: VisitRules.Whereabouts, ctx: WorldContext, rng: RandomNumberGenerator) -> bool:
	if s == null or s.busy or s.over:
		return false
	var said := pick(s.mind, sought, where, ctx, s.names)
	if said.is_empty():
		return false
	var before := s.last_situation
	var line := s.say_or(said["situation"], ctx, rng, VisitRules.LINES[said["situation"]], said["values"])
	s.last_situation = before
	# se il saluto finisce con una domanda (come ti chiami?), la domanda resta in fondo
	s.npc_line = ("%s %s" % ([line, s.npc_line] if s.name_question != &"" else [s.npc_line, line])).strip_edges()
	return true
