class_name GrudgeTalk
extends RefCounted
## I rancori nel dialogo (logica pura, aiutante di DialogueSession come GoalTalk):
## chiedere scusa, e il motivo quando l'NPC dice di no per via di quello che ricorda.
## Le regole stanno in MindMemory; qui ci sono solo le righe e le battute.
## Vedi docs/schede/07_ricordi_e_scelte.md.

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"scuse_accettate": "Va bene. Acqua passata, o quasi.",
	&"scuse_fredde": "Le scuse costano poco. Vedremo.",
	&"favore_rancore": "Un favore? Non mi sono scordato che {motivo}.",
	&"porta_rancore": "No. Non dopo che {motivo}.",
}
## Come l'NPC dice in faccia al giocatore il torto che ricorda ("non mi sono scordato che...").
const TO_YOUR_FACE := {
	&"insulted": "mi <<ha|hai>> insultato",
	&"stole_from": "mi <<ha|hai>> derubato",
	&"stole": "<<ha|hai>> rubato",
	&"entered_home": "mi <<è|sei>> entrato in casa",
	&"lied_about": "mi <<ha|hai>> mentito",
	&"forced_lock": "<<ha|hai>> forzato una serratura",
	&"picked_lock": "<<armeggiava|armeggiavi>> con una serratura",
	&"climbed_window": "<<è|sei>> passato da una finestra",
	&"missing_item": "mi è sparita della roba e in giro <<c'era lei|c'eri tu>>",
	&"asked_about": "<<fa|fai>> troppe domande",
	&"broke_promise": "<<aveva promesso e non si è|avevi promesso e non ti sei>> visto",
	&"stood_up": "mi <<ha|hai>> fatto aspettare all'osteria per niente",
}
const SOMETHING := "<<ha fatto quello che ha|hai fatto quello che hai>> fatto"


## La riga da mettere nell'elenco principale: compare solo se il giocatore gli deve
## davvero delle scuse (MindMemory.owed_apology: un torto fatto a lui, vero, che pesa).
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if MindMemory.owed_apology(s.mind, AgentState.PLAYER_ID) != null:
		out.append(DialogueOption.make(DialogueOption.Kind.APOLOGIZE, "<<Le|Ti>> devo delle scuse."))
	return out


## Il giocatore chiede scusa. Restituisce la battuta dell'NPC.
static func apologize(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var accepted := MindMemory.accept_apology(s.mind, MindMemory.owed_apology(s.mind, AgentState.PLAYER_ID))
	var situation := &"scuse_accettate" if accepted else &"scuse_fredde"
	return s.say_or(situation, ctx, rng, LINES[situation])


## Se ce l'ha col giocatore, la battuta del no con il motivo; altrimenti "" (vale la solita).
static func refusal(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var why := grudge(s.mind)
	if why == null:
		return ""
	var values := {"motivo": TO_YOUR_FACE.get(why.verb, SOMETHING)}
	return s.say_or(situation, ctx, rng, LINES[situation], values)


## Il torto del giocatore che gli pesa di più adesso, se ce l'ha con lui; altrimenti null.
static func grudge(mind: NpcMind) -> Memory:
	if MindMemory.fresh(mind, AgentState.PLAYER_ID) > MindMemory.GRUDGE * 0.5:
		return null
	for m in MindMemory.reasons(mind, AgentState.PLAYER_ID):
		if MindMemory.contribution(mind, m) < 0.0:
			return m
	return null
