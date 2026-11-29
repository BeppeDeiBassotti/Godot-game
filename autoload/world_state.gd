extends Node
## Autoload "WorldState": registro di NPC, luoghi e indicatori del paese.
## Fa anche i tick cognitivi degli NPC, sfalsati nel tempo.

## Secondi reali tra due tick cognitivi di uno stesso NPC (sfalsati a caso).
const TICK_MIN_SECONDS := 0.5
const TICK_MAX_SECONDS := 2.0

var minds: Dictionary = {}        # npc_id -> NpcMind
var places: Dictionary = {}       # place_id -> PlaceInfo
var npc_places: Dictionary = {}   # npc_id -> place_id (&"" se in cammino)
var npc_positions: Dictionary = {}
var households: Dictionary = {}     # place_id della casa -> Household  # npc_id -> Vector3
var rng := RandomNumberGenerator.new()
## Giocatore e NPC: id -> AgentState (inventario e, in futuro, bisogni).
var agents: Dictionary = {}
## Registro degli oggetti: assegna id unici e salvabili.
var items := ItemRegistry.new()

var _next_tick_in: Dictionary = {}     # npc_id -> secondi reali
var _last_tick_hours: Dictionary = {}  # npc_id -> ore di gioco totali


func register_place(info: PlaceInfo) -> void:
	places[info.id] = info


func place_position(place_id: StringName, fallback: Vector3) -> Vector3:
	var p: PlaceInfo = places.get(place_id)
	return p.position if p != null else fallback


func register_agent(agent: AgentState) -> void:
	agents[agent.id] = agent


## L'AgentState di `id`, creato e registrato se non c'è ancora (es. il giocatore).
func agent_for(id: StringName) -> AgentState:
	if not agents.has(id):
		register_agent(AgentState.create(id))
	return agents[id]


func register_npc(mind: NpcMind) -> void:
	minds[mind.npc_id] = mind
	if mind.household != null:
		households[mind.household.house_id] = mind.household
	if mind.agent != null:
		register_agent(mind.agent)
	npc_places[mind.npc_id] = &""
	_next_tick_in[mind.npc_id] = rng.randf_range(0.0, TICK_MAX_SECONDS)
	_last_tick_hours[mind.npc_id] = GameClock.time.total_hours
	mind.talked_with.connect(RumorBus.conversation.bind(mind.npc_id))


func set_npc_place(npc_id: StringName, place_id: StringName) -> void:
	npc_places[npc_id] = place_id


func set_npc_position(npc_id: StringName, pos: Vector3) -> void:
	npc_positions[npc_id] = pos


## Aggiorna luci e serratura della casa di un NPC (chiamata dopo ogni suo tick).
func _update_household(mind: NpcMind) -> void:
	if mind.household == null:
		return
	var here: PlaceInfo = places.get(npc_places.get(mind.npc_id, &""))
	var at_home := here != null and here.owner_id == mind.npc_id
	mind.household.update(GameClock.time.hour(), at_home, mind.is_asleep())


func make_context() -> WorldContext:
	var ctx := WorldContext.new()
	ctx.day = GameClock.time.day()
	ctx.hour = GameClock.time.hour()
	ctx.npc_places = npc_places.duplicate()
	ctx.npc_positions = npc_positions.duplicate()
	ctx.places = places
	ctx.households = households
	ctx.rng = rng
	return ctx


func _process(delta: float) -> void:
	if GameClock.paused:
		return
	for npc_id: StringName in minds:
		_next_tick_in[npc_id] -= delta
		if _next_tick_in[npc_id] > 0.0:
			continue
		_next_tick_in[npc_id] = rng.randf_range(TICK_MIN_SECONDS, TICK_MAX_SECONDS)
		var now := GameClock.time.total_hours
		var delta_hours: float = now - _last_tick_hours[npc_id]
		_last_tick_hours[npc_id] = now
		minds[npc_id].tick(delta_hours, make_context())
		_update_household(minds[npc_id])


# --- Indicatori del paese (vedi GDD, "Stati del paese") ---

## Media dell'affetto tra NPC (-100..100).
func cohesion() -> float:
	var total := 0.0
	var count := 0
	for mind: NpcMind in minds.values():
		for other: StringName in mind.relationships:
			if minds.has(other):
				total += mind.relationships[other].affection
				count += 1
	return total / count if count > 0 else 0.0


## Somma dell'esposizione di tutti i segreti.
func truth_emerged() -> float:
	var total := 0.0
	for mind: NpcMind in minds.values():
		for s in mind.secrets:
			total += s.exposure
	return total
