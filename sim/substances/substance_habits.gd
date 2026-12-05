class_name SubstanceHabits
extends RefCounted
## Gli abitanti e le sostanze (scheda 16, S4): quando bevono o fumano a volte esagerano
## con una dose in più (impulsività e dipendenza), e da ubriachi o strafatti fanno una
## scenata a chi gli sta antipatico o si mettono a cantare e a sproloquiare; chi li vede
## se lo ricorda e lo racconta. Logica pura: il corpo segue solo la mente, le battute
## le dice NpcVoice, la scenata passa da SocialIntentions.outburst().

## Probabilità di una dose in più: base, più impulsività e dipendenza, meno moralità.
const OVERDO_BASE := 0.05
const OVERDO_IMPULSIVITY := 0.3
const OVERDO_DEPENDENCE := 0.4
const OVERDO_MORALITY := 0.15
const OVERDO_MAX := 0.8
## Probabilità, per tick cognitivo da ubriaco, di fare qualcosa di plateale (una volta al
## giorno al massimo), moltiplicata da 0,5 a 1,5 dall'impulsività.
const SCENE_CHANCE := 0.12
## Sotto questa stima una persona presente si prende la scenata; sopra, si canta.
const SCENE_REGARD := MindMemory.GRUDGE
## Chiave in NpcMind.reaction_watch: il giorno dell'ultima scenata.
const SCENE_KEY := "scena_sbronza"
## Peso del ricordo di chi lo vede conciato (verbo SubstanceSight.VERB).
const WITNESS_WEIGHT := -4.0

## Chi la prende da sé, per abitudine, ci ha fatto il callo: di una dose gli resta
## questa parte del danno (zero: se no un abitante che si fa ogni giorno morirebbe in
## una settimana). L'effetto, la dipendenza e l'astinenza restano interi: a fargli male
## è restare senza.
const HABIT_DAMAGE := 0.0

const LINES := {
	&"sbronza_canto": "[[♪ Quel mazzolin di fiori... che vien dalla montagna... ♪|♪ E la Violetta, la va, la va... ♪|Un brindisi! A me! Che nessuno me lo fa mai!]]",
	&"strafatto_sproloquio": "[[Le capre! Le capre parlano, capo, io le ho sentite!|Zitti tutti, sento la miniera che respira...|Ho un piano. Un piano grosso. Domani ve lo dico. Forse.]]",
}


## Un abitante prende `item_id` (già tolto dall'inventario da NpcAction.start): l'effetto,
## e forse una dose in più se ne ha ancora con sé. Restituisce le dosi prese.
static func consume(mind: NpcMind, item_id: StringName, ctx: WorldContext) -> int:
	var now := ctx.total_hours()
	if not _take(mind.agent.condition, item_id, now):
		return 0
	var extra := mind.agent.inventory.find(item_id)
	if extra == null or ctx.rng.randf() >= overdo_chance(mind, item_id):
		return 1
	Inventory.consume(extra, mind.agent.inventory, mind.npc_id, now)
	_take(mind.agent.condition, item_id, now)
	return 2


## `item_id` è una sostanza di cui `cond` sente ancora l'effetto (NpcAction.score: finché
## dura non ne prende un'altra; la dose in più, se esagera, la prende sul momento).
static func still_on(cond: AgentCondition, item_id: StringName, now: float) -> bool:
	var d: Dictionary = SubstanceRules.BY_ITEM.get(item_id, {})
	return not d.is_empty() and SubstanceRules.has(cond, StringName(d["effect"]), now)


## Una dose presa per abitudine: come SubstanceRules.take(), con il danno di HABIT_DAMAGE.
static func _take(cond: AgentCondition, item_id: StringName, now: float) -> bool:
	var before := cond.effects.size()
	if not SubstanceRules.take(cond, item_id, now):
		return false
	for i in range(before, cond.effects.size()):
		cond.effects[i].damage = float(cond.effects[i].damage) * HABIT_DAMAGE
	return true


static func overdo_chance(mind: NpcMind, item_id: StringName) -> float:
	var d: Dictionary = SubstanceRules.BY_ITEM.get(item_id, {})
	if d.is_empty():
		return 0.0
	var p := mind.personality
	var chance := OVERDO_BASE + OVERDO_IMPULSIVITY * p.impulsivity / 100.0 \
		+ OVERDO_DEPENDENCE * Dependence.level(mind.agent.condition, StringName(d["effect"])) / 100.0 \
		- OVERDO_MORALITY * p.morality / 100.0
	return clampf(chance, 0.0, OVERDO_MAX)


## A ogni tick: `mind` è ubriaco o strafatto e combina qualcosa? Vuoto se no; altrimenti
## {"kind": &"scenata" con "with" (chi), oppure "situation" (&"sbronza_canto",
## &"strafatto_sproloquio"); "witnesses": chi c'era}. Chi chiama fa la scenata con
## SocialIntentions.outburst() e manda la battuta ad alta voce.
static func act_up(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	if mind.is_asleep() or mind.is_knocked_out() or mind.agent == null:
		return {}
	var shows := SubstanceRules.signs(mind.agent.condition, ctx.total_hours())
	if shows < SubstanceRules.Sign.DRUNK:
		return {}
	if int(mind.reaction_watch.get(SCENE_KEY, 0)) == ctx.day:
		return {}
	var p := mind.personality
	if ctx.rng.randf() >= SCENE_CHANCE * lerpf(0.5, 1.5, p.impulsivity / 100.0):
		return {}
	var place := ctx.place_of(mind.npc_id)
	var here := ctx.people_at(place, mind.npc_id)
	mind.reaction_watch[SCENE_KEY] = ctx.day
	var worst: StringName = &""
	var worst_regard := SCENE_REGARD
	for other in here:
		if other == AgentState.PLAYER_ID:
			continue
		# con un bambino non ci si sfoga, nemmeno da ubriachi (però vede, ed è un testimone)
		if Childhood.is_child_age(int(ctx.ages.get(other, 0))):
			continue
		var r := mind.regard_for(other)
		if r < worst_regard:
			worst_regard = r
			worst = other
	var witnesses: Array[StringName] = []
	for other in here:
		if other != AgentState.PLAYER_ID:
			witnesses.append(other)
	if worst != &"" and shows == SubstanceRules.Sign.DRUNK:
		return {"kind": &"scenata", "with": worst, "witnesses": witnesses}
	var situation := &"strafatto_sproloquio" if shows == SubstanceRules.Sign.WASTED else &"sbronza_canto"
	return {"kind": &"spettacolo", "situation": situation, "witnesses": witnesses}
