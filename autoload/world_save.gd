class_name WorldSave
extends RefCounted
## Aiutante di WorldState per il salvataggio (come WorldCombat): registra nel
## registro dei salvataggi le sezioni della simulazione (docs/schede/04_salvataggio.md).
## Solo stato di sim/: i corpi e gli oggetti per terra li salva SaveSystem.

var _w: Node  # WorldState


func _init(world: Node) -> void:
	_w = world


## Le sezioni del mondo, nell'ordine in cui si ricaricano.
func register(registry: SaveRegistry) -> void:
	registry.register(&"orologio", _save_clock, _load_clock, 10)
	registry.register(&"mondo", _save_world, _load_world, 20)
	registry.register(&"lungo", _save_stalker, _load_stalker, 22)
	registry.register(&"agenti", _save_agents, _load_agents, 30)
	registry.register(&"contenitori", _save_containers, _load_containers, 40)
	registry.register(&"mobili", _save_fixtures, _load_fixtures, 45)
	registry.register(&"menti", _save_minds, _load_minds, 50)
	registry.register(&"regista", _save_director, _load_director, 60)


func _save_clock() -> Dictionary:
	return {"total_hours": GameClock.time.total_hours}


func _load_clock(d: Dictionary) -> void:
	GameClock.time.total_hours = float(d.get("total_hours", GameClock.time.total_hours))


func _save_world() -> Dictionary:
	return {"rng": {"seed": str(_w.rng.seed), "state": str(_w.rng.state)},
		"items": _w.items.to_dict(), "locks": _w.locks.to_dict(), "deaths": _w.deaths.to_dict(),
		"animals": _w.animals.to_dict(), "gunfire": _w.gunfire.to_dict(),
		"player_knowledge": _w.player_knowledge.to_dict()}


func _load_world(d: Dictionary) -> void:
	var rng: Dictionary = d.get("rng", {})
	if rng.has("seed"):
		# seed e state sono interi a 64 bit: in JSON viaggiano come testo.
		_w.rng.seed = String(rng["seed"]).to_int()
		_w.rng.state = String(rng.get("state", "0")).to_int()
	_w.items.from_dict(d.get("items", {}))
	_w.locks.from_dict(d.get("locks", {}))
	_w.deaths.load_dict(d.get("deaths", {}))
	_w.animals.load_dict(d.get("animals", {}))
	_w.gunfire = Gunfire.from_dict(d.get("gunfire", {}))
	_w.player_knowledge = PlayerKnowledge.from_dict(d.get("player_knowledge", {}))


## Il Lungo (StalkerState): dove si trova adesso non si salva, riparte nascosto.
func _save_stalker() -> Dictionary:
	return _w.stalker.to_dict()


func _load_stalker(d: Dictionary) -> void:
	_w.stalker = StalkerState.from_dict(d)


## Gli agenti senza mente (il giocatore): quelli degli abitanti viaggiano con la mente.
func _save_agents() -> Dictionary:
	var out := {}
	for id: StringName in _w.agents:
		if not _w.minds.has(id) and not _w.dead_minds.has(id):
			out[String(id)] = (_w.agents[id] as AgentState).to_dict()
	return out


func _load_agents(d: Dictionary) -> void:
	for key: Variant in d:
		(_w.agent_for(StringName(key)) as AgentState).load_dict(d[key])


## Porte aperte e stufe accese (FixtureStates): i nodi le rileggono al segnale `loaded`.
func _save_fixtures() -> Dictionary:
	_w.fixtures.forget_cold(GameClock.time.total_hours)
	return _w.fixtures.to_dict()


func _load_fixtures(d: Dictionary) -> void:
	_w.fixtures.load_dict(d)


func _save_containers() -> Dictionary:
	var out := {}
	for id: StringName in _w.containers:
		out[String(id)] = (_w.containers[id]["inventory"] as Inventory).to_dict()
	return out


## Solo i contenitori che ci sono ancora nella scena: uno sparito resta vuoto.
func _load_containers(d: Dictionary) -> void:
	for key: Variant in d:
		var c: Variant = _w.containers.get(StringName(key))
		if c != null:
			(c["inventory"] as Inventory).load_dict(d[key])


func _save_minds() -> Dictionary:
	var out := {}
	for group: Dictionary in [_w.minds, _w.dead_minds]:
		for id: StringName in group:
			out[String(id)] = MindSave.to_dict(group[id])
	return out


## Le menti le ha già create la scena (ogni Npc dalla sua scheda): qui si versa lo
## stato salvato. Chi nel salvataggio è morto esce dalle menti vive, come in kill().
func _load_minds(d: Dictionary) -> void:
	var all := {}
	for group: Dictionary in [_w.minds, _w.dead_minds]:
		for id: StringName in group:
			all[id] = group[id]
	_w.dead_minds.clear()
	for id: StringName in all:
		var mind: NpcMind = all[id]
		_w.minds[id] = mind
		MindSave.load_dict(mind, d.get(String(id), {}))
		if mind.household != null:
			_w.households[mind.household.house_id] = mind.household
		if _w.deaths.is_dead(id):
			_w.minds.erase(id)
			_w.dead_minds[id] = mind
			_w.npc_positions.erase(id)
			_w.npc_places.erase(id)
	_w.forget_runtime()


func _save_director() -> Dictionary:
	return Director.logic.to_dict()


func _load_director(d: Dictionary) -> void:
	Director.logic.load_dict(d)
