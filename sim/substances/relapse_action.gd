class_name RelapseAction
extends NpcAction
## Le azioni di chi ha ripreso a bere (Relapse): valgono solo tra due gradini della
## discesa e dentro le loro fasce orarie; quando cominciano, la bottiglia gli arriva in
## mano (è dietro un banco pieno) e la beve, e la ricaduta ne tiene il conto. La stessa
## classe fa anche il dormire per strada di chi è stato buttato fuori di casa.
## Come ogni azione non comanda niente: pesa, e la mente sceglie.

## Gradini (Relapse.Stage) tra cui vale.
@export var min_stage: int = Relapse.Stage.HIDDEN
@export var max_stage: int = Relapse.Stage.BOTTOM
## Quante ne beve di fila.
@export var doses: int = 1
## Fasce orarie [[da, a], …] in ore del giorno; vuoto = sempre. Una fascia può
## scavalcare la mezzanotte ([22, 7]).
@export var spans: Array = []
## Vale solo per chi è fuori di casa (dormire per strada).
@export var only_out: bool = false
## Chi è fuori di casa la fa qui invece che in `target_place`.
@export var out_place: StringName = &""
## A chi paga la bottiglia, se ha i soldi (&"" = non la paga), e quanto.
@export var pay_to: StringName = &""
@export var price: int = 0


static func drink(p_id: StringName, p_name: String, place: StringName, item_id: StringName, p_doses: int,
		from_stage: int, to_stage: int, p_spans: Array) -> RelapseAction:
	var a := RelapseAction.new()
	a.id = p_id
	a.display_name = p_name
	a.animation = &"bere"
	a.target_place = place
	a.duration_hours = 0.5
	a.base_weight = 3.0
	a.satisfies = {&"divertimento": 20.0, &"sete": 40.0}
	a.consumes_item = item_id
	a.gains = {item_id: p_doses}
	a.gains_limit = p_doses
	a.doses = p_doses
	a.min_stage = from_stage
	a.max_stage = to_stage
	a.spans = p_spans
	return a


## Dormire per strada: solo per chi è stato buttato fuori.
static func sleep_out(place: StringName) -> RelapseAction:
	var a := RelapseAction.new()
	a.id = &"dormire_fuori"
	a.display_name = "Dormire alla fermata"
	a.animation = &"dormire"
	a.target_place = place
	a.duration_hours = 7.0
	a.base_weight = 6.0
	a.satisfies = {&"energia": 12.0}
	a.interruptible = false
	a.only_out = true
	a.spans = [[22.0, 7.0]]
	return a


func is_available(mind: NpcMind, ctx: WorldContext) -> bool:
	if not _in_spans(ctx.hour):
		return false
	if only_out:
		return Relapse.is_out(mind) and super.is_available(mind, ctx)
	var now_stage := Relapse.stage(mind)
	if not Relapse.wants_drink(mind) or now_stage < min_stage or now_stage > max_stage:
		return false
	return super.is_available(mind, ctx)


func score(mind: NpcMind, ctx: WorldContext) -> float:
	var s := super.score(mind, ctx)
	if only_out and s > 0.0:
		# più è stanco più gli va di stendersi
		var energy: Need = mind.needs.get(&"energia")
		if energy != null:
			s *= clampf((100.0 - energy.value) / 50.0, 0.1, 2.0)
	return s


func choose_target(mind: NpcMind, ctx: WorldContext) -> StringName:
	if out_place != &"" and Relapse.is_out(mind):
		return out_place
	return super.choose_target(mind, ctx)


func start(mind: NpcMind, ctx: WorldContext) -> void:
	if consumes_item == &"" or mind.agent == null:
		super.start(mind, ctx)
		return
	_gain(mind, ctx)  # prima la bottiglia in mano, poi la beve
	var buyer: AgentState = mind.agent
	var seller: AgentState = ctx.agents.get(pay_to) if pay_to != &"" else null
	if seller != null and price > 0 and buyer.money >= price:
		Money.pay(buyer, seller, price)
	for i in doses:
		var item := mind.agent.inventory.find(consumes_item)
		if item == null:
			break
		Inventory.consume(item, mind.agent.inventory, mind.npc_id, ctx.total_hours())
		var taken := SubstanceHabits.consume(mind, consumes_item, ctx)
		for d in taken:
			Relapse.on_drink(mind, consumes_item, &"", ctx.day)


func _in_spans(hour: float) -> bool:
	if spans.is_empty():
		return true
	for span: Array in spans:
		var from := float(span[0])
		var to := float(span[1])
		if (from <= to and hour >= from and hour < to) or (from > to and (hour >= from or hour < to)):
			return true
	return false
