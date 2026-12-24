extends SceneTree
## Tutte le scene scritte a mano nel paese vero (scheda 19): per ogni finale di ogni scena
## esegue le conseguenze e pretende che nessuna resti a metà (nemmeno quelle rimandate);
## poi fa cominciare una scena nei tre modi (saluto, riga del menu, l'abitante che viene
## incontro), prova ad andarsene a metà, e controlla che chi parte sparisca dal paese.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/scene_scritte.gd

const SETTLE_FRAMES := 60
## Le partenze per ultime: chi parte non recita più.
const LEAVERS: Array[StringName] = [&"la_bicicletta", &"la_posta_di_oggi"]
var _frame := 0
var _problems: Array[String] = []
var _world: Node
var _clock: Node
var _box: Node
var _player: Node3D
var _checked := 0


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_frame += 1
	if _frame == SETTLE_FRAMES:
		_world = root.get_node(^"WorldState")
		_clock = root.get_node(^"GameClock")
		_player = get_first_node_in_group(&"player") as Node3D
		_box = get_first_node_in_group(&"dialogue_box")
		if _box == null:
			_box = (load("res://ui/dialogue_box.tscn") as PackedScene).instantiate()
			current_scene.add_child(_box)
		_starts()
		_endings()
	if _frame < SETTLE_FRAMES + 30:
		return false
	_gone()
	for p in _problems:
		print("PROBLEMA: ", p)
	print("Scene scritte: %d finali provati, %s" % [_checked, "ok" if _problems.is_empty() else "%d problemi" % _problems.size()])
	quit(0 if _problems.is_empty() else 1)
	return true


func _npc(id: StringName) -> Node3D:
	for node in get_nodes_in_group(&"npc"):
		if node.get(&"mind") != null and node.mind.npc_id == id:
			return node
	return null


## Mette l'abitante in un luogo a quell'ora, con il giocatore accanto.
func _meet(id: StringName, place: StringName, hour: float) -> Node3D:
	var npc := _npc(id)
	_clock.time.total_hours = floorf(_clock.time.total_hours / 24.0) * 24.0 + hour
	_world.npc_places[id] = place
	_world.player_place = place
	_world.player_knowledge.meet(id, _clock.time.total_hours)
	_player.global_position = npc.global_position + Vector3(1.2, 0.0, 0.0)
	return npc


func _starts() -> void:
	var now: float = _clock.time.total_hours
	# 1. al saluto, e poi andarsene a metà dopo aver risposto
	_world.player_knowledge.find_clue(&"telefonata_con_mamma", now, "prova")
	var npc := _meet(&"cuccurullo", &"caserma", 10.0)
	_box.start(npc, _player)
	if _box.scene_view == null:
		_problems.append("al saluto di Cuccurullo la scena non parte")
	else:
		_box.close()
		if _world.scenes.has_played(&"mamma"):
			_problems.append("andarsene senza aver risposto non deve consumare la scena")
		_box.start(npc, _player)
		_read(_box)
		_box.choose(0)
		var before: float = npc.mind.affection_for(AgentState.PLAYER_ID)
		_box.close()
		if _world.scenes.ending_of(&"mamma") != SceneBook.LEFT_HALFWAY or npc.mind.affection_for(AgentState.PLAYER_ID) >= before:
			_problems.append("andarsene a metà deve restare (finale «%s»)" % _world.scenes.ending_of(&"mamma"))
	# 2. con una riga del menu
	_world.player_knowledge.find_clue(&"lettera_della_provincia", now, "prova")
	npc = _meet(&"aldo", &"municipio", 10.0)
	_world.scenes.played[&"il_quarto_uomo"] = {"ending": &"prova", "day": 1}
	_box.start(npc, _player)
	var row := -1
	for i: int in _box._choices.size():
		if _box._choices[i].kind == DialogueOption.Kind.SCENE:
			row = i
	if row < 0:
		_problems.append("nel menu di Aldo manca la riga della scena")
	else:
		_read(_box)
		_box.choose(row)
		if _box.scene_view == null or _box.scene_view.run.scene.id != &"cittadino_onorario":
			_problems.append("la riga di Aldo non apre la scena")
	_box.close()
	# 3. è lui che ti viene incontro
	npc = _meet(&"nino", &"piazzetta", 15.0)
	npc.mind.intentions.next_approach = 0.0
	if _world.scene_works.wants_to_approach(npc.mind, &"piazzetta") == null:
		_problems.append("Nino non ti viene incontro (azione %s)" % npc.mind.current.id if npc.mind.current != null else "Nino non ti viene incontro")
	if _world.scene_works.wants_to_approach(npc.mind, &"bosco") != null:
		_problems.append("Nino ti viene incontro anche se sei altrove")
	_world.law.pursuit = AgentState.PLAYER_ID
	if _world.scene_works.wants_to_approach(npc.mind, &"piazzetta") != null:
		_problems.append("Nino ti ferma mentre l'appuntato ti insegue")
	_world.law.pursuit = &""


## Finisce di scrivere e legge tutto quello che c'è da leggere.
func _read(box: Node) -> void:
	for i: int in 60:
		if box.scene_view != null:
			box.scene_view.advance()
			if box.scene_view._queue.is_empty() and not box._typing:
				return
		else:
			box._finish_typing()
			if not box._more_pages():
				return
			box._next_page()


func _endings() -> void:
	var works: RefCounted = _world.scene_works
	works.greeting(_npc(&"rosa").mind)  # carica le scene in Ink
	_player.agent.money = 5000
	var order: Array[TalkScene] = []
	for s: TalkScene in works.library:
		if not LEAVERS.has(s.id):
			order.append(s)
	for s: TalkScene in works.library:
		if LEAVERS.has(s.id):
			order.append(s)
	for s in order:
		var ends: Dictionary = InkSceneCheck.explore(s)["requests"]
		for ending: StringName in ends:
			var mind: NpcMind = _world.minds.get(s.npc_id)
			if mind == null:
				continue
			_checked += 1
			for item: ItemInstance in _player.agent.inventory.items.duplicate():
				Inventory.consume(item, _player.agent.inventory, AgentState.PLAYER_ID, 0.0)
			for q: Dictionary in ends[ending]:
				if StringName(q["kind"]) == SceneEffect.TAKE:
					var def := ItemDefinition.find(StringName(q["key"]))
					Inventory.transfer(_world.items.create(def, AgentState.PLAYER_ID), null, _player.agent.inventory, AgentState.PLAYER_ID, 0.0)
			_world.debts.open(AgentState.PLAYER_ID, &"pina", 14, Debt.TAB, _clock.time.total_hours, _clock.time.total_hours + 100.0, "spesa")
			for g: Goal in mind.goals.open_goals():
				mind.goals.drop(g, mind.agenda)
			works.left_over.clear()
			works._run(ends[ending], mind, _world.npc_places.get(s.npc_id, &""), s.id)
			_left("%s/%s" % [s.id, ending], works)
	# una settimana dopo: tutto quello che doveva arrivare arriva
	_player.global_position = Vector3(500.0, 0.0, 500.0)
	_world.player_position = _player.global_position
	works.left_over.clear()
	_clock.time.total_hours += 24.0 * 60.0
	works.on_hour(0, 0)
	_left("conseguenze rimandate", works)
	if not _world.scenes.pending.is_empty():
		_problems.append("restano %d conseguenze in attesa" % _world.scenes.pending.size())


func _left(where: String, works: RefCounted) -> void:
	for q: Dictionary in works.left_over:
		_problems.append("%s: non eseguita %s %s %s" % [where, q["kind"], q.get("key", ""), q.get("subject", "")])


func _gone() -> void:
	for id: StringName in [&"chiara", &"giulia"]:
		if not _world.departures.is_gone(id) or _world.minds.has(id):
			_problems.append("%s non è partita" % id)
		if _npc(id) != null:
			_problems.append("il corpo di %s è ancora in paese" % id)
	if (_world.minds[&"nino"] as NpcMind).schedule.any(func(c: Commitment) -> bool: return c.action_id == &"scuola"):
		_problems.append("senza maestra Nino va ancora a scuola")
