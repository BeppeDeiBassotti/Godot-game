extends SceneTree
## Le missioni con i finali nel paese vero (docs/sistemi/missioni.md): Gigi la propone
## nella finestra di dialogo, con il segreto saputo compare la riga del finale, sceglierla
## chiude la missione e le conseguenze arrivano davvero (soldi, chi viene a saperlo); poi
## esegue le conseguenze di ogni finale di ogni missione e pretende che nessuna resti a
## metà; una scena finita chiude la missione da sola; se non c'è più nessuno a cui dirlo
## è persa; il menu (M) si apre senza errori. Pochi secondi.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/missioni_a_bivi.gd

const SETTLE_FRAMES := 60
const P := AgentState.PLAYER_ID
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
	if _frame < SETTLE_FRAMES:
		return false
	_world = root.get_node(^"WorldState")
	_clock = root.get_node(^"GameClock")
	_player = get_first_node_in_group(&"player") as Node3D
	_box = get_first_node_in_group(&"dialogue_box")
	if _box == null:
		_box = (load("res://ui/dialogue_box.tscn") as PackedScene).instantiate()
		current_scene.add_child(_box)
	_in_the_window()
	_every_ending()
	_by_itself()
	_lost()
	_menu()
	for p in _problems:
		print("PROBLEMA: ", p)
	print("Missioni a bivi: %d finali provati, %s" % [_checked, "ok" if _problems.is_empty() else "%d problemi" % _problems.size()])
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


## Sceglie la prima riga di quel tipo (e, per un finale, con quell'id). False se non c'è.
func _pick(kind: DialogueOption.Kind, answer: StringName = &"") -> bool:
	for i: int in _box._choices.size():
		var o: DialogueOption = _box._choices[i]
		if o.kind == kind and (answer == &"" or o.answer == answer):
			_read()
			_box.choose(i)
			_read()
			return true
	return false


## Finisce di scrivere e legge tutte le pagine della battuta.
func _read() -> void:
	for i: int in 60:
		_box._finish_typing()
		if not _box._more_pages():
			return
		_box._next_page()


func _in_the_window() -> void:
	var quests: QuestLog = _world.quests
	var gigi := _meet(&"gigi", &"osteria", 15.0)
	gigi.mind.relationship_with(P).affection = 40.0
	_box.start(gigi, _player)
	if not _pick(DialogueOption.Kind.QUEST_ASK):
		_problems.append("Gigi non propone la missione delle carte")
		_box.close()
		return
	if not _pick(DialogueOption.Kind.QUEST_YES):
		_problems.append("dopo la proposta di Gigi manca «Va bene, ci penso io»")
	_box.close()
	if not quests.is_active(&"carte_del_giovedi"):
		_problems.append("la missione delle carte non è partita")
		return
	var now: float = _clock.time.total_hours
	_world.player_knowledge.find_clue(&"mazzo_segnato", now, "prova")
	_world.player_knowledge.find_clue(&"lente_in_tasca", now, "prova")
	var money: int = _player.agent.money
	_box.start(gigi, _player)
	if not _pick(DialogueOption.Kind.QUEST_END, &"detto_a_gigi"):
		_problems.append("saputo del mazzo, da Gigi manca la riga per dirglielo: %s" % [_box._choices.map(func(o: DialogueOption) -> String: return o.label)])
	_box.close()
	if quests.ending_of(&"carte_del_giovedi") != &"detto_a_gigi":
		_problems.append("la missione delle carte non si è chiusa (finale «%s»)" % quests.ending_of(&"carte_del_giovedi"))
		return
	if _player.agent.money != money + 25:
		_problems.append("Gigi doveva dare 25 euro: %d -> %d" % [money, _player.agent.money])
	var secret := SecretCatalog.shared().find(&"carte_segnate")
	if gigi.mind.memory.find_by_key(secret.fact_key()) == null:
		_problems.append("Gigi non è venuto a sapere del mazzo segnato")
	if (_world.scenes as SceneBook).pending.is_empty():
		_problems.append("la scenata del giovedì non è rimasta in arrivo")
	_left_over("carte_del_giovedi, finale detto_a_gigi")
	_checked += 1


## Quello che nessuna porta ha eseguito dopo l'ultimo finale.
func _left_over(where: String) -> void:
	for q: Dictionary in _world.scene_works.left_over:
		_problems.append("%s: «%s %s» non eseguita%s" % [where, q.get("kind", ""), q.get("key", ""), " (fallita)" if q.get("failed", false) else ""])


func _every_ending() -> void:
	var quests: QuestLog = _world.quests
	var bag: Inventory = _player.agent.inventory
	for id: StringName in _world.quest_defs:
		var def: QuestDefinition = _world.quest_defs[id]
		for e in def.endings:
			# i regali di prima via, così c'è sempre posto
			for item: ItemInstance in bag.items.duplicate():
				if item != null and [&"toma_margaro", &"libro", &"minestra"].has(item.item_id):
					Inventory.transfer(item, bag, null, P, _clock.time.total_hours)
			quests.entries.erase(id)
			quests.start(id, _clock.time.total_hours)
			_world.scene_works.left_over.clear()
			quests.finish(id, _clock.time.total_hours, e.id, e.npc)
			_left_over("%s, finale %s" % [id, e.id])
			_checked += 1
		quests.entries.erase(id)
	# le conseguenze rimandate arrivano senza errori
	_clock.time.total_hours += 24.0 * 8.0
	_world.scene_works.left_over.clear()
	_world.scene_works.on_hour(0, 0)
	_left_over("conseguenze rimandate")


func _by_itself() -> void:
	var quests: QuestLog = _world.quests
	quests.start(&"posta_di_toni", _clock.time.total_hours)
	_world.quest_works.check()
	if not quests.is_active(&"posta_di_toni"):
		_problems.append("la posta di Tóni si è chiusa senza motivo (finale «%s»)" % quests.ending_of(&"posta_di_toni"))
	_world.scenes.played[&"tre_anni_di_posta"] = {"ending": &"non_te_lo_dico", "day": 1, "path": []}
	_world.quest_works.check()
	if quests.ending_of(&"posta_di_toni") != &"postino_muto":
		_problems.append("finita la scena del sacco, la posta di Tóni doveva chiudersi da sola (finale «%s»)" % quests.ending_of(&"posta_di_toni"))
	_world.scenes.played.erase(&"tre_anni_di_posta")


func _lost() -> void:
	var quests: QuestLog = _world.quests
	quests.start(&"cose_sparite", _clock.time.total_hours)
	var away := {}
	for who: StringName in QuestRules.closers(_world.quest_defs[&"cose_sparite"]):
		away[who] = _world.minds[who]
		_world.minds.erase(who)
	_world.quest_works.check()
	for who: StringName in away:
		_world.minds[who] = away[who]
	if quests.ending_of(&"cose_sparite") != QuestLog.LOST:
		_problems.append("senza più nessuno a cui dirlo la missione doveva essere persa (finale «%s»)" % quests.ending_of(&"cose_sparite"))


func _menu() -> void:
	_world.quests.start(&"il_cuoco", _clock.time.total_hours)
	for child in _player.get_children():
		# niente nome di classe qui: questo script si compila prima degli autoload
		if child.has_method(&"refresh") and child.get(&"LOCK_SOURCE") == &"missioni":
			child.call(&"open")
			if not bool(child.get(&"is_open")):
				_problems.append("il menu delle missioni non si apre")
			child.call(&"close")
			return
	_problems.append("il giocatore non ha il menu delle missioni")
