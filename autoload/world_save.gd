class_name WorldSave
extends RefCounted
## Aiutante di WorldState per il salvataggio (come WorldCombat): registra nel
## registro dei salvataggi le sezioni della simulazione (docs/schede/04_salvataggio.md).
## Solo stato di sim/: i corpi e gli oggetti per terra li salva SaveSystem.

var _w: Node  # WorldState
## Le botteghe del salvataggio che si sta caricando (place_id -> aperta): si rimettono
## dopo le menti, in _load_minds().
var _saved_shops: Dictionary = {}


func _init(world: Node) -> void:
	_w = world


## Le sezioni del mondo, nell'ordine in cui si ricaricano.
func register(registry: SaveRegistry) -> void:
	registry.register(&"orologio", _save_clock, _load_clock, 10)
	registry.register(&"mondo", _save_world, _load_world, 20)
	registry.register(&"lungo", _save_stalker, _load_stalker, 22)
	registry.register(&"ondate", _save_waves, _load_waves, 23)
	registry.register(&"agenti", _save_agents, _load_agents, 30)
	registry.register(&"contenitori", _save_containers, _load_containers, 40)
	registry.register(&"armi_in_casa", func() -> Dictionary: return _w.home_guns.to_dict(), func(d: Dictionary) -> void: _w.home_guns.load_dict(d), 41)
	registry.register(&"mobili", _save_fixtures, _load_fixtures, 45)
	registry.register(&"luci", _save_lights, _load_lights, 46)
	registry.register(&"menti", _save_minds, _load_minds, 50)
	registry.register(&"legge", _save_law, _load_law, 55)
	registry.register(&"allarmi", _save_alarms, _load_alarms, 55)
	registry.register(&"ordinanze", _save_ordinances, _load_ordinances, 56)
	registry.register(&"segreti", _save_secrets, _load_secrets, 57)
	registry.register(&"casa", _save_house, _load_house, 58)
	registry.register(&"debiti", _save_debts, _load_debts, 59)
	registry.register(&"scene", _save_scenes, _load_scenes, 59)
	registry.register(&"regista", _save_director, _load_director, 60)
	registry.register(&"missioni", _save_quests, _load_quests, 61)


func _save_clock() -> Dictionary:
	return {"total_hours": GameClock.time.total_hours}


func _load_clock(d: Dictionary) -> void:
	GameClock.time.total_hours = float(d.get("total_hours", GameClock.time.total_hours))


func _save_world() -> Dictionary:
	return {"rng": {"seed": str(_w.rng.seed), "state": str(_w.rng.state)},
		"items": _w.items.to_dict(), "locks": _w.locks.to_dict(), "deaths": _w.deaths.to_dict(), "departures": _w.departures.to_dict(),
		"animals": _w.animals.to_dict(), "gunfire": _w.gunfire.to_dict(), "bell": _w.bell.to_dict(),
		"player_knowledge": _w.player_knowledge.to_dict(), "shops": _w.shops.duplicate()}


func _load_world(d: Dictionary) -> void:
	# quello che l'autoload ricorda della partita di prima non vale più: i corpi li
	# riscrivono i morti di questa, le denunce a voce ripartono
	_w.corpses.clear()
	_w.property.reset()
	var rng: Dictionary = d.get("rng", {})
	if rng.has("seed"):
		# seed e state sono interi a 64 bit: in JSON viaggiano come testo.
		_w.rng.seed = String(rng["seed"]).to_int()
		_w.rng.state = String(rng.get("state", "0")).to_int()
	_w.items.from_dict(d.get("items", {}))
	_w.locks.from_dict(d.get("locks", {}))
	_w.deaths.load_dict(d.get("deaths", {}))
	_w.departures.load_dict(d.get("departures", {}))
	_w.animals.load_dict(d.get("animals", {}))
	_w.gunfire = Gunfire.from_dict(d.get("gunfire", {}))
	_w.bell = BellAlarm.from_dict(d.get("bell", {}))
	_w.player_knowledge = PlayerKnowledge.from_dict(d.get("player_knowledge", {}))
	_saved_shops = d.get("shops", {})


## Il Lungo (StalkerState): dove si trova adesso non si salva, riparte nascosto.
func _save_stalker() -> Dictionary:
	return _w.stalker.to_dict()


func _load_stalker(d: Dictionary) -> void:
	_w.stalker = StalkerState.from_dict(d)


## L'arena degli zombie (WaveState): solo i primati, un'orda in corso non si salva.
func _save_waves() -> Dictionary:
	return _w.waves.to_dict()


func _load_waves(d: Dictionary) -> void:
	_w.waves = WaveState.from_dict(d)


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


func _save_lights() -> Dictionary:
	return _w.lights.to_dict()


func _load_lights(d: Dictionary) -> void:
	_w.lights.load_dict(d)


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
	# un contenitore che il salvataggio non conosce (versione prima) tiene la roba della
	# scena, con id nuovi: quelli di partenza possono essere già di oggetti salvati
	if not d.is_empty():
		for id: StringName in _w.containers:
			if not d.has(String(id)):
				_renumber(_w.containers[id]["inventory"])


func _renumber(inventory: Inventory) -> void:
	for item in inventory.items:
		_w.items.renumber(item)


func _save_minds() -> Dictionary:
	var out := {}
	for group: Dictionary in [_w.minds, _w.dead_minds]:
		for id: StringName in group:
			out[String(id)] = MindSave.to_dict(group[id])
	return out


## Le menti le ha già create la scena (ogni Npc dalla sua scheda): qui si versa lo
## stato salvato. Chi nel salvataggio è morto esce dalle menti vive, come in kill().
func _load_minds(d: Dictionary) -> void:
	# le menti appena create dalla scena vincono su quelle dei morti di prima del
	# caricamento (dead_minds sopravvive alla scena: sarebbe la mente vecchia)
	var all := {}
	for group: Dictionary in [_w.dead_minds, _w.minds]:
		for id: StringName in group:
			all[id] = group[id]
	_w.dead_minds.clear()
	for id: StringName in all:
		var mind: NpcMind = all[id]
		_w.minds[id] = mind
		if not d.is_empty() and not d.has(String(id)):
			_renumber(mind.agent.inventory)  # non c'era nel salvataggio: vedi _load_containers()
		MindSave.load_dict(mind, d.get(String(id), {}))
		if mind.household != null:
			_w.households[mind.household.house_id] = mind.household
		if _w.deaths.is_dead(id) or _w.departures.is_gone(id):
			_w.minds.erase(id)
			_w.dead_minds[id] = mind
			_w.npc_positions.erase(id)
			_w.npc_places.erase(id)
	if not _w.departures.gone.is_empty():
		Departures.close_school(_w.minds)
	_w.forget_runtime()
	_w.restore_shops(_saved_shops)


## La legge (scheda 15): inseguimento, conti pagati, chi è in cella.
func _save_law() -> Dictionary:
	return _w.law.to_dict()


func _load_law(d: Dictionary) -> void:
	_w.law.load_dict(d)


## Le emergenze in corso (scheda 26): cosa ne sa ognuno e che parte si è preso.
func _save_alarms() -> Dictionary:
	return _w.alarms.to_dict()


func _load_alarms(d: Dictionary) -> void:
	_w.alarms = AlarmBook.from_dict(d)


## I segreti (scheda 18): patti e conseguenze scattate. Chi sa cosa è nelle menti.
func _save_secrets() -> Dictionary:
	return _w.secrets.to_dict()


func _load_secrets(d: Dictionary) -> void:
	_w.secrets.load_dict(d)


## Le ordinanze (scheda 17): solo il registro dei patentini, i manifesti vengono dai dati.
func _save_ordinances() -> Dictionary:
	return _w.ordinances.to_dict()


func _load_ordinances(d: Dictionary) -> void:
	_w.ordinances.load_dict(d)


## La casa della zia (scheda 21): materiali posati, ore fatte, chi ha dato una mano.
## I modelli dei lavori vengono dai dati (data/casa/).
func _save_house() -> Dictionary:
	return _w.house.to_dict()


func _load_house(d: Dictionary) -> void:
	_w.house.load_dict(d)
	_w.house_works.refresh_favours()


## I debiti (DebtBook): chi deve a chi, credito perso, precedenti. Un salvataggio di
## prima dei debiti arriva vuoto: allora ripartono quelli di inizio partita.
## Le missioni del giocatore (QuestLog): i modelli vengono dai dati.
func _save_quests() -> Dictionary:
	return _w.quests.to_dict()


func _load_quests(d: Dictionary) -> void:
	_w.quests.load_dict(d)


func _save_debts() -> Dictionary:
	return _w.debts.to_dict()


func _load_debts(d: Dictionary) -> void:
	_w.debts.load_dict(d)


## Le scene scritte a mano (scheda 19): quali sono successe, i finali, i segni.
func _save_scenes() -> Dictionary:
	return _w.scenes.to_dict()


func _load_scenes(d: Dictionary) -> void:
	_w.scenes.load_dict(d)


func _save_director() -> Dictionary:
	return Director.logic.to_dict()


func _load_director(d: Dictionary) -> void:
	Director.logic.load_dict(d)
