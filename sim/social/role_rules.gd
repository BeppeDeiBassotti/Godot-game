class_name RoleRules
extends RefCounted
## Il ruolo che un abitante ha ADESSO, dal posto in cui si trova (logica pura).
## Rosa al bancone dell'osteria fa l'ostessa; la stessa Rosa in piazza è una vicina
## che chiacchiera, a casa sua è la padrona di casa. Le battute (DialogueLine.role,
## chiave "@lavoro" / "@casa" / "@ospite" / "@fuori" in tools/voci/<abitante>.gd) e le
## botteghe (ShopRules) leggono questo, non il posto: così un abitante nuovo con un
## mestiere nuovo è solo una riga in `NpcDefinition.workplaces`.
## Vedi docs/sistemi/dialoghi.md, "Luogo e ruolo".

## Al suo posto di lavoro (NpcDefinition.workplaces): l'ostessa, il parroco, il margaro.
const WORK := &"lavoro"
## A casa sua o di chi ci abita con lui: il padrone di casa.
const HOME := &"casa"
## In casa d'altri: l'ospite.
const GUEST := &"ospite"
## Tutto il resto (piazza, strade, bosco, l'osteria da cliente, in cammino): un paesano.
const OUT := &"fuori"
const ALL: Array[StringName] = [WORK, HOME, GUEST, OUT]


## Il ruolo di `mind` nel luogo `place` (&"" = in cammino, quindi fuori).
static func role_at(mind: NpcMind, place: StringName, ctx: WorldContext) -> StringName:
	if place == &"":
		return OUT
	if mind.workplaces.has(place):
		return WORK
	var info: PlaceInfo = ctx.places.get(place)
	if place == mind.home_place or (info != null and ctx.lives_at(mind.npc_id, info)):
		return HOME
	if info != null and info.owner_id != &"" and info.owner_id != AgentState.PLAYER_ID:
		return GUEST
	return OUT


## Aggiorna mind.role e mind.role_place da dove si trova adesso (a ogni tick e
## all'inizio di un dialogo). Non si salva: si rifà dal posto.
static func update(mind: NpcMind, ctx: WorldContext) -> void:
	var place := ctx.place_of(mind.npc_id)
	mind.role = role_at(mind, place, ctx)
	mind.role_place = place


## Il mestiere che fa adesso ("ostessa"), o "" se non è al lavoro (per F3 e le frasi).
static func title(mind: NpcMind) -> String:
	if mind.role != WORK:
		return ""
	return String(mind.workplaces.get(mind.role_place, ""))


## Vero se `mind` è al lavoro nel luogo `place` e lo sta facendo: sveglio, in piedi, vivo.
static func on_duty(mind: NpcMind, place: StringName) -> bool:
	return mind != null and mind.role == WORK and mind.role_place == place \
		and not mind.is_asleep() and not mind.is_knocked_out() and not mind.is_dead()


## Riga per F3: "ostessa (osteria)", "a casa", "fuori".
static func describe(mind: NpcMind) -> String:
	match mind.role:
		WORK:
			return "%s (%s)" % [title(mind), mind.role_place]
		HOME:
			return "a casa"
		GUEST:
			return "ospite (%s)" % mind.role_place
	return "fuori"
