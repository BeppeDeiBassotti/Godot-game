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
	&"snooped_room": "mi <<ha|hai>> ficcato il naso in giro per casa",
	&"entered_forbidden": "mi <<è|sei>> entrato dove non deve entrare nessuno",
	&"entered_home": "mi <<è|sei>> entrato in casa",
	&"moved_thing": "<<metteva|mettevi>> le mani sulla roba d'altri",
	&"took_away": "<<si è|ti sei>> portato via roba non <<sua|tua>>",
	&"loitered": "<<girava|giravi>> attorno a casa mia",
	&"lied_about": "mi <<ha|hai>> mentito",
	&"forced_lock": "<<ha|hai>> forzato una serratura",
	&"picked_lock": "<<armeggiava|armeggiavi>> con una serratura",
	&"climbed_window": "<<è|sei>> passato da una finestra",
	&"missing_item": "mi è sparita della roba e in giro <<c'era lei|c'eri tu>>",
	&"asked_about": "<<fa|fai>> troppe domande",
	&"broke_promise": "<<aveva promesso e non si è|avevi promesso e non ti sei>> visto",
	&"stood_up": "mi <<ha|hai>> fatto aspettare all'osteria per niente",
	&"hit": "mi <<ha|hai>> messo le mani addosso",
	&"knocked_out": "mi <<ha|hai>> pestato fino a lasciarmi a terra",
	&"threatened": "mi <<ha|hai>> minacciato",
	&"intimidated": "<<ha|hai>> fatto il prepotente con me",
	&"accused": "mi <<ha|hai>> dato del delinquente",
	&"cursed_at": "mi <<ha|hai>> coperto di insulti",
	&"lowballed": "per la mia roba mi <<ha|hai>> offerto due soldi",
	&"gave_false_name": "mi <<ha|hai>> dato un nome falso",
	&"hurt_animal": "<<ha|hai>> fatto del male a una bestia",
	&"killed_animal": "<<ha|hai>> ammazzato una bestia",
	&"blew_up": "<<ha|hai>> fatto saltare in aria mezza strada",
	&"nearly_killed": "<<ha|hai>> tentato di uccidere qualcuno",
	&"killed": "<<ha|hai>> ammazzato qualcuno",
	&"badmouthed": "<<ha|hai>> sparlato di me",
	&"made_a_scene": "<<ha|hai>> fatto una scenata",
	&"came_armed": "<<è venuto|sei venuto>> qui con un'arma",
	&"shots_fired": "<<ha|hai>> sparato in paese",
	&"shot_in_village": "<<si è messo|ti sei messo>> a sparare in mezzo al paese",
	&"rang_bell": "<<ha|hai>> suonato la campana a martello",
	&"carries_item_of": "<<girava|giravi>> con la roba d'altri",
	&"opened_window": "<<ha|hai>> messo le mani alle mie finestre",
	&"suspected": "<<sospettava|sospettavi>> di me",
	&"told_child": "<<ha|hai>> detto a un bambino una cosa che doveva sentire da me",
	&"preyed_on_sick": "mi <<ha|hai>> chiesto soldi mentre stavo male",
	&"mocked": "mi <<ha|hai>> preso in giro davanti a tutti",
	&"in_the_way": "mi <<ha|hai>> fatto sloggiare dalla piazza",
	&"told_off": "mi <<ha|hai>> fatto la predica",
	&"turned_down": "mi <<ha|hai>> detto di no",
	&"let_down": "mi <<ha|hai>> deluso",
	&"flirted_with": "<<ha fatto|hai fatto>> il cascamorto con chi non doveva",
	&"made_jealous": "mi <<ha|hai>> fatto ingelosire",
	&"passed_on": "<<ha|hai>> dato via della roba mia",
	&"took": "<<ha|hai>> preso della roba",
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
	var wrong := MindMemory.owed_apology(s.mind, AgentState.PLAYER_ID)
	# la riga mostra la percentuale: le accetta se passa (Persuasion); il torto pesa meno comunque
	var accepted := Persuasion.grants(Persuasion.apology_chance(s.mind, wrong), s.mind.npc_id, ctx)
	MindMemory.accept_apology(s.mind, wrong, not accepted)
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
