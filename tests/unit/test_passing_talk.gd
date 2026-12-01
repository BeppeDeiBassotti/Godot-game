extends TestCase
## Le battute al passaggio (sim/dialogue/passing_talk.gd): cosa dice un abitante
## quando il giocatore gli passa vicino, secondo stima, carattere e quello che fa.

const ME := AgentState.PLAYER_ID

var ctx: WorldContext


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(ME)
	ctx.places[&"piazzetta"] = PlaceInfo.create(&"piazzetta", Vector3.ZERO)
	ctx.player_place = &"piazzetta"


func _mind(id: String, sees := true) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.agenda.entries.clear()
	m.personality.traits = []
	m.personality.sociability = 70.0
	ctx.npc_places[m.npc_id] = &"piazzetta"
	if sees:
		m.awareness_of(ME).detected = true
	return m


func test_greets_by_regard() -> void:
	var rosa := _mind("rosa")
	assert_eq(PassingTalk.pick(rosa, ctx, &""), &"passa_saluto")
	rosa.relationship_with(ME).adjust_lasting(60.0, 0.0)
	assert_eq(PassingTalk.pick(rosa, ctx, &""), &"passa_amico")
	rosa.relationship_with(ME).adjust_lasting(-120.0, 0.0)
	assert_eq(PassingTalk.pick(rosa, ctx, &""), &"passa_rancore")


func test_comments_on_what_you_do() -> void:
	var rosa := _mind("rosa")
	assert_eq(PassingTalk.pick(rosa, ctx, PassingTalk.RUNNING), &"passa_corsa")
	assert_eq(PassingTalk.pick(rosa, ctx, PassingTalk.CROUCHING), &"passa_accovacciato")
	ctx.hour = 1.0
	assert_eq(PassingTalk.pick(rosa, ctx, &""), &"passa_notte")


func test_reserved_speaks_only_for_odd_things() -> void:
	var ernesto := _mind("ernesto")
	ernesto.personality.traits = [&"riservato"]
	assert_eq(PassingTalk.pick(ernesto, ctx, &""), &"", "non saluta chi passa")
	assert_eq(PassingTalk.pick(ernesto, ctx, PassingTalk.RUNNING), &"")
	assert_eq(PassingTalk.pick(ernesto, ctx, PassingTalk.CROUCHING), &"passa_accovacciato")


func test_remark_once_in_a_while_and_only_if_seen() -> void:
	var unseen := _mind("giulia", false)
	assert_true(PassingTalk.remark(unseen, ctx).is_empty(), "se non ti ha visto non dice niente")
	var rosa := _mind("rosa")
	var said := PassingTalk.remark(rosa, ctx, PassingTalk.CROUCHING)
	assert_eq(said["situation"], &"passa_accovacciato")
	assert_true(rosa.relationship_with(ME).suspicion > 0.0)
	assert_true(PassingTalk.remark(rosa, ctx).is_empty(), "non due volte di fila")
	ctx.hour += PassingTalk.EVERY_HOURS + 0.1
	assert_false(PassingTalk.remark(rosa, ctx).is_empty())


func test_silent_after_a_talk_and_when_armed() -> void:
	var rosa := _mind("rosa")
	rosa.last_player_talk = ctx.total_hours() - 0.2
	assert_false(PassingTalk.is_due(rosa, ctx.total_hours()), "vi siete appena parlati")
	rosa.last_player_talk = -1.0
	var gun := ctx.items.create(ItemDefinition.find(&"pistola"), ME)
	Inventory.transfer(gun, null, ctx.player.inventory, ME, 0.0)
	ctx.player.equip(gun, AgentState.SLOT_MAIN)
	assert_true(PassingTalk.remark(rosa, ctx).is_empty(), "dell'arma parla ArmedRules")
