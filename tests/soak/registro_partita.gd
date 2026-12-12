extends SceneTree
## Prova breve del registro della partita (GameLog, F4/F8): sulla scena vera il giocatore
## prende il fucile, va davanti a un abitante, spara un colpo, segna un problema; poi controlla che il file
## del registro abbia le righe dello sparo (chi l'ha sentito e da quanto), la nota e
## l'intestazione, e stampa le ultime righe da leggere. Dura una ventina di secondi.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/registro_partita.gd -- --registro

const FPS := 30

var _f := 0
var _log: Node
var _player: CharacterBody3D
var _target: Node3D
var _failed: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f == 2 * FPS:
		_log = root.get_node_or_null(^"GameLog")
		if _log == null or not bool(_log.get(&"enabled")):
			print("Registro spento: lancia con `-- --registro`")
			quit(1)
			return true
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		for npc: Node3D in get_nodes_in_group(&"npc"):
			if npc.get(&"character_id") == &"giulia" or _target == null:
				_target = npc
	elif _f == 10 * FPS and _target != null:
		# il giocatore compare a 8 m davanti all'abitante
		var ws := root.get_node(^"WorldState")
		var agent: AgentState = ws.get(&"agents")[AgentState.PLAYER_ID]
		var item: ItemInstance = ws.get(&"items").create(load("res://data/items/fucile.tres") as ItemDefinition, &"")
		if Inventory.transfer(item, null, agent.inventory, AgentState.PLAYER_ID, 0.0):
			agent.equip(item, AgentState.SLOT_MAIN)
		var ahead := -_target.global_transform.basis.z
		_player.global_position = _target.global_position + ahead * 6.0 + Vector3.UP * 0.2
		var to := _target.global_position - _player.global_position
		_player.rotation.y = atan2(-to.x, -to.z)
	elif _f == 15 * FPS:
		var ws := root.get_node(^"WorldState")
		ws.call(&"report_shot", &"player", _player.global_position, 80.0, false)
	elif _f == 18 * FPS:
		_log.call(&"_open_note")
		var note: Node = _log.get(&"_note")
		if note != null:
			note.emit_signal(&"done", "prova del registro")
	elif _f == 20 * FPS:
		_finish()
		return true
	return false


func _finish() -> void:
	var path := String(_log.get(&"file_path"))
	var text := FileAccess.get_file_as_string(path)
	print("=== Registro della partita: %s" % path)
	var lines := text.split("\n")
	for i in range(maxi(0, lines.size() - 40), lines.size()):
		print(lines[i])
	if not text.begins_with("Registro della partita"):
		_failed.append("manca l'intestazione")
	if not text.contains("EVENTO  sparo (tuo)"):
		_failed.append("manca la riga dello sparo")
	if not text.contains("SENTE"):
		_failed.append("nessuno ha sentito lo sparo")
	if not text.contains("NOTA    prova del registro"):
		_failed.append("manca la nota F8")
	if not text.contains("VEDE"):
		print("(nota: nessuna riga VEDE: nessuno si è accorto del giocatore in tempo)")
	var rows: Array[Dictionary] = _log.call(&"entries_since", 0)
	if rows.is_empty():
		_failed.append("entries_since vuoto")
	print("=== Esito: %s" % ("ok" if _failed.is_empty() else "FALLITA: " + ", ".join(_failed)))
	quit(0 if _failed.is_empty() else 1)
