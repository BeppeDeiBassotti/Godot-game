class_name GoalTalk
extends RefCounted
## Gli obiettivi nel dialogo col giocatore (aiutante di DialogueSession, logica pura):
## cosa risponde un NPC su quello che ha in ballo, il suo scopo di vita, l'oggetto che
## gli manca e che il giocatore gli porta, i favori che il giocatore gli chiede.
## Un fallimento si racconta o si tace secondo il carattere: chi è riservato tace.
## Vedi docs/schede/06_obiettivi.md (O4).

## Sotto questa socievolezza un NPC senza tratti scritti è riservato: i suoi guai se li
## tiene. Con i tratti decide il tratto `riservato` (CharacterTraits.is_reserved()).
const RESERVED_SOCIABILITY := CharacterTraits.RESERVED_SOCIABILITY
## Con questa intesa anche un riservato si apre col giocatore.
const OPEN_UP_RAPPORT := 40.0
## Intesa che serve per farsi dire lo scopo di vita (ai riservati ne serve di più).
const LIFE_RAPPORT := 30.0
const LIFE_RAPPORT_RESERVED := 45.0
## Un fallimento si racconta per queste ore di gioco, poi è acqua passata.
const FAILURE_FRESH_HOURS := 72.0
## Affetto e fiducia per chi porta l'oggetto che mancava, e umore di chi lo riceve.
const GIFT_AFFECTION := 8.0
const GIFT_TRUST := 5.0
const GIFT_MOOD := 4.0
## Aver fatto un favore a qualcuno lega un po' anche chi l'ha fatto.
const FAVOUR_AFFECTION := 4.0
const FAVOUR_TRUST := 3.0

## Battute di ripiego, usate se il frasario non ha la situazione con lo stesso nome.
const LINES := {
	&"obiettivo": "Ho in ballo una cosa: {obiettivo}. Adesso tocca a questo: {passo}.",
	&"obiettivo_bloccato": "Vorrei {obiettivo}, ma sono fermo. Mi manca: {oggetto}.",
	&"obiettivo_manca": "Sto dietro a una cosa: {obiettivo}. Prima però devo procurarmi: {oggetto}.",
	&"obiettivo_fallito": "Volevo {obiettivo}. Non ce l'ho fatta. Lasciamo perdere.",
	&"obiettivo_aiuto": "Proprio quello che mi mancava. Grazie, non me lo scordo.",
	&"obiettivo_aiuto_pagato": "Proprio quello che mi mancava. <<Tenga|Tieni>>, {soldi}: il lavoro si paga.",
	&"obiettivo_aiuto_pieno": "Grazie del pensiero, ma adesso non saprei dove metterlo.",
	&"scopo_vita": "Se proprio <<vuole|vuoi>> saperlo: {scopo}.",
	&"scopo_vita_no": "Che domande. Campare, come tutti.",
	&"favore_si": "Va bene, <<glielo|te lo>> faccio. <<Mi dia|Dammi>> qualche giorno.",
	&"favore_no": "Non ci conosciamo abbastanza perché <<lei|tu>> mi chieda favori.",
	&"favore_troppo": "Adesso ho già troppe cose per le mani. Me lo richieda più avanti.",
	&"favore_pronto": "Ecco qua, come promesso.",
	&"favore_pieno": "È pronto, ma non <<ha|hai>> posto per portarlo via. <<Torni quando può|Torna quando puoi>>.",
	&"favore_perso": "L'avevo messo da parte, ma non ce l'ho più. Mi dispiace.",
	&"favore_fallito": "Quella cosa che mi aveva chiesto... non ce l'ho fatta. Mi dispiace.",
}


static func is_reserved(mind: NpcMind) -> bool:
	return CharacterTraits.is_reserved(mind.personality)


## Vero se un guaio suo (obiettivo fermo o fallito) non lo racconta a chi ha questa intesa con lui.
static func keeps_to_self(mind: NpcMind, rapport: float) -> bool:
	return is_reserved(mind) and rapport < OPEN_UP_RAPPORT


## Vero se questo ricordo è un guaio suo che un riservato non va a raccontare in giro.
static func is_private_trouble(mind: NpcMind, m: Memory) -> bool:
	return is_reserved(mind) and m.subject == mind.npc_id and m.verb in [&"gave_up_on", &"stuck_on"]


## La risposta a "cosa fa?" quando ha qualcosa in ballo, o "" (allora vale la frase solita).
static func what_doing(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var open := mind.goals.open_goals()
	var quiet := keeps_to_self(mind, s.rapport())
	if open.is_empty():
		var failed := _fresh_failure(mind, ctx.total_hours())
		if failed == null or quiet:
			return ""
		return _say(s, &"obiettivo_fallito", ctx, rng, {"obiettivo": _lower_first(_label(mind, failed.object))})
	var g := open[0]
	var step := mind.goals.current_step(g)
	var values := {
		"obiettivo": _lower_first(mind.goals.label_of(g)),
		"passo": _lower_first(GoalBook.named(step.label, g)) if step != null else "",
		"oggetto": MemoryText.pretty(step.needs_item) if step != null else "",
	}
	if _missing(mind, step) > 0 and not quiet:
		return _say(s, &"obiettivo_bloccato" if g.state == Goal.State.BLOCKED else &"obiettivo_manca", ctx, rng, values)
	return _say(s, &"obiettivo", ctx, rng, values)


## Le righe da mettere in cima all'elenco principale: portare quello che manca,
## ritirare un favore.
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for g in s.mind.goals.open_goals():
		var step := s.mind.goals.current_step(g)
		if _missing(s.mind, step) > 0 and s.player_inventory != null and s.player_inventory.count(step.needs_item) > 0:
			var o := DialogueOption.make(DialogueOption.Kind.GIVE_ITEM, "<<Le|Ti>> ho portato questo: %s." % MemoryText.pretty(step.needs_item))
			o.goal = g
			out.append(o)
			break
	for g in s.mind.goals.goals:
		if g.about == AgentState.PLAYER_ID and not g.is_open() and not g.delivered and _is_favour(s.mind, g):
			var o := DialogueOption.make(DialogueOption.Kind.COLLECT_FAVOUR, "E quella cosa che <<le|ti>> avevo chiesto?")
			o.goal = g
			out.append(o)
			break
	return out


## Le righe da mettere tra le chiacchiere: lo scopo di vita, i favori da chiedere.
static func chat_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.mind.life_goal != "" and not s.asked_life_goal:
		out.append(DialogueOption.make(DialogueOption.Kind.LIFE_GOAL, "<<Lei cosa vorrebbe|Tu cosa vorresti>> dalla vita?"))
	for def in s.mind.favours:
		if def == null or def.ask_text == "" or s.mind.goals.find(def.id) != null or _pending_delivery(s.mind, def.id):
			continue
		var o := DialogueOption.make(DialogueOption.Kind.ASK_FAVOUR, def.ask_text)
		o.favour = def
		out.append(o)
	return out


## Il giocatore ha scelto una di quelle righe: restituisce la battuta dell'NPC.
static func choose(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	match o.kind:
		DialogueOption.Kind.GIVE_ITEM:
			return _give(s, o.goal, ctx, rng)
		DialogueOption.Kind.COLLECT_FAVOUR:
			return _collect(s, o.goal, ctx, rng)
		DialogueOption.Kind.ASK_FAVOUR:
			return _ask_favour(s, o.favour, ctx, rng)
		DialogueOption.Kind.LIFE_GOAL:
			return _life_goal(s, ctx, rng)
	return ""


static func _give(s: DialogueSession, g: Goal, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var step := mind.goals.current_step(g)
	var item := s.player_inventory.find(step.needs_item) if step != null and s.player_inventory != null else null
	if item == null or not Inventory.transfer(item, s.player_inventory, mind.agent.inventory, AgentState.PLAYER_ID, ctx.total_hours()):
		return _say(s, &"obiettivo_aiuto_pieno", ctx, rng)
	mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(GIFT_AFFECTION, GIFT_TRUST)
	mind.agent.add_mood(GIFT_MOOD)
	s.remember(&"gave", 30.0, step.needs_item)
	IntentTalk.item_brought(mind, step.needs_item)
	if _missing(mind, step) <= 0:
		mind.goals.item_arrived(mind.agenda, g)
	var pay := Livelihood.pay_for_errand(mind, item.definition, s.player_agent)
	if pay > 0:
		return _say(s, &"obiettivo_aiuto_pagato", ctx, rng, {"soldi": Money.text(pay)})
	return _say(s, &"obiettivo_aiuto", ctx, rng)


static func _ask_favour(s: DialogueSession, def: GoalDefinition, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	if s.rapport() < def.min_rapport - CharacterTraits.favour_ease(s.mind.personality):
		var why := GrudgeTalk.refusal(s, &"favore_rancore", ctx, rng)
		return why if why != "" else _say(s, &"favore_no", ctx, rng)
	var g := mind.give_goal(def, ctx.day)
	if g == null:
		return _say(s, &"favore_troppo", ctx, rng)
	g.about = AgentState.PLAYER_ID
	return _say(s, &"favore_si", ctx, rng)


## Ritira il favore: quello che l'ultimo passo ha dato passa al giocatore.
static func _collect(s: DialogueSession, g: Goal, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	if g.state != Goal.State.DONE:
		g.delivered = true
		return _say(s, &"favore_fallito", ctx, rng)
	var def: GoalDefinition = mind.goals.definitions.get(g.goal_id)
	var last: GoalStep = def.steps[-1] if def != null and not def.steps.is_empty() else null
	if last != null and last.gives_item != null and s.player_inventory != null:
		var moved := 0
		for i in last.gives_count:
			var item := mind.agent.inventory.find(last.gives_item.id)
			if item == null:
				break
			if not Inventory.transfer(item, mind.agent.inventory, s.player_inventory, mind.npc_id, ctx.total_hours()):
				return _say(s, &"favore_pronto" if moved > 0 else &"favore_pieno", ctx, rng)
			moved += 1
		if moved == 0:
			g.delivered = true
			return _say(s, &"favore_perso", ctx, rng)
	g.delivered = true
	mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(FAVOUR_AFFECTION, FAVOUR_TRUST)
	return _say(s, &"favore_pronto", ctx, rng)


static func _life_goal(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.asked_life_goal = true
	var needed := LIFE_RAPPORT_RESERVED if is_reserved(s.mind) else LIFE_RAPPORT
	if s.rapport() < needed:
		return _say(s, &"scopo_vita_no", ctx, rng)
	s.learn([StringName("scopo_%s" % s.mind.npc_id)], ctx)
	return _say(s, &"scopo_vita", ctx, rng, {"scopo": _lower_first(s.mind.life_goal)})


## Quanti oggetti gli mancano per il passo (0 se non serve niente o li ha).
static func _missing(mind: NpcMind, step: GoalStep) -> int:
	if step == null or step.needs_item == &"":
		return 0
	return maxi(step.needs_count - mind.agent.inventory.count(step.needs_item), 0)


static func _is_favour(mind: NpcMind, g: Goal) -> bool:
	return mind.favours.any(func(d: GoalDefinition) -> bool: return d != null and d.id == g.goal_id)


static func _pending_delivery(mind: NpcMind, goal_id: StringName) -> bool:
	return mind.goals.goals.any(func(g: Goal) -> bool: return g.goal_id == goal_id and g.about == AgentState.PLAYER_ID and not g.delivered)


static func _fresh_failure(mind: NpcMind, now: float) -> Memory:
	for m in mind.memory.memories:
		if m.subject == mind.npc_id and m.verb == &"gave_up_on" and now - m.game_time <= FAILURE_FRESH_HOURS:
			return m
	return null


static func _label(mind: NpcMind, goal_id: StringName) -> String:
	var def: GoalDefinition = mind.goals.definitions.get(goal_id)
	return def.label.replace("{chi}", "qualcuno") if def != null else MemoryText.pretty(goal_id)


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	return s.say_or(situation, ctx, rng, LINES[situation], values)


static func _lower_first(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)
