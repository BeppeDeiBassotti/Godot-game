class_name FireRules
extends RefCounted
## Accendere una fiamma (regole pure): cosa brucia, con cosa si accende, quanto dura.
## - Bruciano la candela e la fiaccola (tag &"candela", &"fiaccola"): sono accese fino a
##   ItemInstance.lit_until, che sta nell'oggetto e si salva con lui.
## - Si accendono con una fiamma viva in mano (fiaccola, candela, lanterna a olio), con un
##   fuoco lì accanto, o con qualcosa che fa fuoco in tasca (tag &"accende"): accendino,
##   pietra focaia, fiammiferi. La torcia elettrica non accende niente.
## - La candela si consuma: quello che ne resta è ItemInstance.condition. Anche la scatola
##   di fiammiferi: uno per volta, finiti quelli sparisce.
## Il corpo (la fiamma che si vede e la luce) è in world/items/fiamma.gd.

const CANDLE := &"candela"
const TORCH := &"fiaccola"
const LANTERN := &"lanterna"
const IGNITER := &"accende"
const MATCHES := &"fiammiferi"

## Ore di gioco di una candela intera e di una fiaccola.
const CANDLE_HOURS := 8.0
const TORCH_HOURS := 1.0
## Fiammiferi in una scatola piena.
const MATCHES_IN_BOX := 20
## Con cosa si accende, dal gesto più comodo: i fiammiferi per ultimi, perché finiscono.
const IGNITERS: Array[StringName] = [&"accendino", &"pietra_focaia", MATCHES]

const NEED_FIRE := "Serve una fiamma: accendino, fiammiferi, pietra focaia, o una fiaccola accesa."
const BURNT_OUT := "La candela è consumata."
const LIT_WITH := {
	&"accendino": "Accesa con l'accendino.",
	&"pietra_focaia": "Due colpi di pietra focaia, ed è accesa.",
	MATCHES: "Accesa con un fiammifero.",
	CANDLE: "Accesa con la candela.",
	TORCH: "Accesa con la fiaccola.",
	LANTERN: "Accesa con la lanterna.",
}
const LIT_NEARBY := "Accesa al fuoco qui accanto."


## È una cosa che si accende con una fiamma?
static func can_burn(item: ItemInstance) -> bool:
	return item != null and item.definition != null and (item.definition.has_tag(CANDLE) or item.definition.has_tag(TORCH))


static func is_candle(item: ItemInstance) -> bool:
	return item != null and item.definition != null and item.definition.has_tag(CANDLE)


static func is_lit(item: ItemInstance, now: float) -> bool:
	return item != null and now < item.lit_until


## Quello che resta di una candela consumata fino in fondo non si riaccende.
static func is_burnt_out(item: ItemInstance) -> bool:
	return is_candle(item) and item.condition < 0.5


static func set_lit(item: ItemInstance, now: float) -> void:
	item.lit_until = now + (CANDLE_HOURS * item.condition / 100.0 if is_candle(item) else TORCH_HOURS)


## Spegne; la candela ricorda quanta cera le resta.
static func put_out(item: ItemInstance, now: float) -> void:
	if item == null or item.lit_until <= 0.0:
		return
	if is_candle(item):
		item.condition = clampf((item.lit_until - now) / CANDLE_HOURS * 100.0, 0.0, 100.0)
	item.lit_until = 0.0


## Con cosa `agent` può accendere `target`: una fiamma viva in mano, se no quello che ha in
## tasca. `lantern_lit` = la lanterna che ha in mano è accesa. null = non ha niente.
static func source_of(agent: AgentState, target: ItemInstance, now: float, lantern_lit := true) -> ItemInstance:
	if agent == null:
		return null
	for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
		var held := agent.equipped_in(slot)
		if held == null or held == target or held.definition == null:
			continue
		if can_burn(held) and is_lit(held, now) or held.definition.has_tag(LANTERN) and lantern_lit:
			return held
	if agent.inventory != null:
		for id in IGNITERS:
			var tool := agent.inventory.find(id)
			if tool != null:
				return tool
	return null


## Accende `target` se c'è di che. Restituisce cosa dire a schermo; se è riuscito lo dice
## is_lit(). `fire_nearby` = c'è un fuoco acceso accanto (una stufa).
static func light(agent: AgentState, target: ItemInstance, now: float, fire_nearby := false, lantern_lit := true) -> String:
	if not can_burn(target):
		return ""
	if is_burnt_out(target):
		return BURNT_OUT
	var source := source_of(agent, target, now, lantern_lit)
	var from_tool := source != null and source.definition.has_tag(IGNITER)
	if fire_nearby and (source == null or from_tool):
		set_lit(target, now)
		return LIT_NEARBY
	if source == null:
		return NEED_FIRE
	set_lit(target, now)
	var text: String = LIT_WITH.get(source.item_id, "Accesa.")
	if source.item_id == MATCHES and _strike_match(agent, source, now):
		text += " Era l'ultimo."
	return text


## Usa un fiammifero della scatola; vero se era l'ultimo (e la scatola se ne va).
static func _strike_match(agent: AgentState, box: ItemInstance, now: float) -> bool:
	box.condition -= 100.0 / MATCHES_IN_BOX
	if box.condition >= 0.5:
		return false
	box.condition = 0.0
	return Inventory.consume(box, agent.inventory, agent.id, now)
