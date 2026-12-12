class_name QuestTalk
extends RefCounted
## Le missioni nel dialogo (QuestRules, docs/sistemi/missioni.md). Con chi dà una
## missione, quando gli piaci abbastanza, compare la riga "Ti serve una mano?": lui
## spiega cosa gli serve e il giocatore accetta o lascia stare (si può richiedere dopo).
## Con la missione in corso c'è la riga per tornarci sopra: se hai tutto la consegni e
## prendi la ricompensa, altrimenti ti ricorda cosa manca, o ti dice che hai portato la
## roba sbagliata.
##
## Le parole: situazione "missione_<id>_<momento>" nel frasario di chi la dà, con la
## battuta di ripiego scritta nella missione (QuestDefinition.lines).

const MOMENTS: Array[StringName] = [&"offerta", &"accettata", &"rifiutata", &"promemoria", &"sbagliati", &"finita", &"niente_posto"]
## Ripiego dei ripieghi, se la missione non ha la sua battuta.
const FALLBACK := {
	&"offerta": "Mi serve una mano, sì. {cosa}",
	&"accettata": "Bene. Ti aspetto.",
	&"rifiutata": "Come vuoi.",
	&"promemoria": "Allora? Ti ricordo: {cosa}",
	&"sbagliati": "No, questo non va bene.",
	&"finita": "Grazie. Questo è per te.",
	&"niente_posto": "Ti darei una cosa, ma non hai posto addosso. Fai spazio e torna.",
}


## Le righe dell'elenco principale: chiedere se c'è da fare, o tornarci sopra.
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.quests == null or s.mind == null:
		return out
	for def in QuestRules.given_by(s.quest_defs, s.mind.npc_id):
		var o: DialogueOption = null
		if s.quests.is_active(def.id):
			o = DialogueOption.make(DialogueOption.Kind.QUEST_TURN_IN, def.turn_in_label)
		elif QuestRules.can_offer(def, s.mind, s.quests, s.knowledge):
			o = DialogueOption.make(DialogueOption.Kind.QUEST_ASK, def.ask_label)
		if o != null:
			o.quest = def
			out.append(o)
	return out


## Dopo la proposta: accetti o no.
static func offer_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for pair: Array in [[DialogueOption.Kind.QUEST_YES, "Va bene, ci penso io."], [DialogueOption.Kind.QUEST_NO, "Adesso no."]]:
		var o := DialogueOption.make(pair[0], pair[1])
		o.quest = s.quest_offer
		out.append(o)
	return out


static func choose(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var def := o.quest
	if def == null or s.quests == null:
		return ""
	var now := ctx.total_hours()
	match o.kind:
		DialogueOption.Kind.QUEST_ASK:
			s.quest_offer = def
			return say(s, def, &"offerta", ctx, rng)
		DialogueOption.Kind.QUEST_YES:
			s.quest_offer = null
			s.quests.start(def.id, now)
			return say(s, def, &"accettata", ctx, rng)
		DialogueOption.Kind.QUEST_NO:
			s.quest_offer = null
			return say(s, def, &"rifiutata", ctx, rng)
		DialogueOption.Kind.QUEST_TURN_IN:
			return _turn_in(s, def, ctx, rng, now)
	return ""


static func _turn_in(s: DialogueSession, def: QuestDefinition, ctx: WorldContext, rng: RandomNumberGenerator, now: float) -> String:
	var player := s.player_agent
	var is_ready := QuestRules.ready(def, player, s.knowledge, ctx.ordinances, now)
	if not is_ready:
		var wanted := def.items_objective()
		var wrong := QuestRules.decoys(player.inventory if player != null else null, wanted)
		if not wrong.is_empty():
			# il fungo sbagliato lo riconosce, e lo chiama col suo nome: anche così si impara
			return say(s, def, &"sbagliati", ctx, rng, {"oggetto": MemoryText.that(wrong[0].display_name)})
		return say(s, def, &"promemoria", ctx, rng, {"mancano": str(_missing(def, player))})
	if not QuestRules.deliver(def, s.quests, player, s.mind.agent, ctx.items, s.knowledge, ctx.ordinances, now):
		return say(s, def, &"niente_posto", ctx, rng)
	PlayerTalk.gain_affection(s.mind, def.reward_affection, now, &"missione")
	s.remember(QuestRules.VERB_DONE, def.memory_weight)
	ReactionRules.react(s.mind, Reaction.Kind.LIKE, AgentState.PLAYER_ID, now)
	return say(s, def, &"finita", ctx, rng)


## Quanti oggetti mancano ancora per il passo degli oggetti.
static func _missing(def: QuestDefinition, player: AgentState) -> int:
	var wanted := def.items_objective()
	if wanted == null:
		return 0
	return maxi(wanted.count - QuestRules.count_items(player.inventory if player != null else null, wanted.item_ids), 0)


## La battuta del momento `moment`: dal frasario di chi parla, o il ripiego della missione.
static func say(s: DialogueSession, def: QuestDefinition, moment: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	var fallback := String(def.lines.get(String(moment), def.lines.get(moment, FALLBACK.get(moment, ""))))
	var extra := values.merged({"cosa": def.summary})
	return s.say_or(situation(def, moment), ctx, rng, fallback, extra)


static func situation(def: QuestDefinition, moment: StringName) -> StringName:
	return StringName("missione_%s_%s" % [def.id, moment])
