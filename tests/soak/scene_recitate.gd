extends SceneTree
## Scene recitate (scheda 24, pilastro 5): sulla scena vera rifà le scene che il giocatore
## ha visto andare storte e pretende la reazione giusta. Ogni scena nuova della scheda 24
## si aggiunge qui.
##  1. Rosa calma: E apre il dialogo.
##  2. Rosa ha visto un morto (terrorizzata): E non apre il dialogo, lei dice la sua
##     battuta sopra la testa.
##  3. Passato il terrore: si parla di nuovo.
##  4. Il terrore arriva a dialogo aperto: Rosa taglia e il dialogo si chiude da solo.
##  5. Chiara cammina verso la scuola che comincia adesso: non si ferma, "non posso fermarmi".
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/scene_recitate.gd

var _f := 0
var _step := 0
var _wait := 0
var _ws: Node
var _player: CharacterBody3D
var _rosa: CharacterBody3D
var _chiara: CharacterBody3D
var _mind: NpcMind
var _problems: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < 30:
		return false
	if _f > 30 * 120:
		print("  NO  la prova non finisce (passo %d)" % _step)
		quit(1)
		return true
	if _player == null:
		_setup()
		return false
	if _wait > 0:
		_wait -= 1
		return false
	_step += 1
	return _run_step()


func _setup() -> void:
	_ws = root.get_node("WorldState")
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for n in get_nodes_in_group(&"npc"):
		var body := n as CharacterBody3D
		body.set_physics_process(false)  # restano dove sono: qui conta cosa dicono
		if body.get(&"character_id") == &"rosa":
			_rosa = body
		elif body.get(&"character_id") == &"chiara":
			_chiara = body
	_mind = _ws.minds[&"rosa"]
	_mind.agenda.entries.clear()  # niente fretta: qui si prova il terrore
	_player.global_position = _rosa.global_position + Vector3(1.5, 0.0, 0.0)
	print("=== Scene recitate ===")


func _now() -> float:
	return root.get_node("GameClock").time.total_hours


func _box() -> Node:
	return get_first_node_in_group(&"dialogue_box")


func _open() -> bool:
	var box := _box()
	return box != null and box.call(&"is_open")


func _said(who: CharacterBody3D = null) -> String:
	return String(((who if who != null else _rosa).get(&"label") as Label3D).text)


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok " if ok else "NO ", what])
	if not ok:
		_problems.append(what)


func _calm() -> void:
	_mind.reaction_watch.erase("status")


func _run_step() -> bool:
	match _step:
		1:
			_rosa.call(&"interact", _player)
			_check(_open(), "Rosa calma: E apre il dialogo")
			_wait = 10
		2:
			if _open():
				_box().call(&"close")
			Terror.on_corpse(_mind, 1, _now())
			(_rosa.get(&"label") as Label3D).text = ""
			_rosa.call(&"interact", _player)
			_check(not _open(), "Rosa terrorizzata: il dialogo non si apre")
			_check(_said() != "", "Rosa terrorizzata: dice la sua battuta sopra la testa (\"%s\")" % _said())
		3:
			_calm()
			_rosa.call(&"interact", _player)
			_check(_open(), "passato il terrore: si parla di nuovo")
			Terror.on_corpse(_mind, 1, _now())
			(_rosa.get(&"label") as Label3D).text = ""
			_wait = 30  # un secondo: DialogueBox guarda ogni mezzo secondo
		4:
			_check(not _open(), "terrore a dialogo aperto: Rosa taglia e il dialogo si chiude")
			_check(_said() != "", "e dice perché se ne va (\"%s\")" % _said())
		5:
			var chiara: NpcMind = _ws.minds[&"chiara"]
			chiara.agenda.entries.clear()
			chiara.agenda.add(&"scuola", "La scuola", [&"insegnare"] as Array[StringName], _now() + 0.05, 3.0, 0.95)
			_chiara.global_position = _player.global_position + Vector3(0.0, 0.0, 1.5)
			_chiara.velocity = Vector3(1.4, 0.0, 0.0)  # sta camminando (il corpo è fermo: conta la velocità)
			(_chiara.get(&"label") as Label3D).text = ""
			_chiara.call(&"interact", _player)
			_check(not _open(), "Chiara di corsa verso la scuola: il dialogo non si apre")
			_check(_said(_chiara).contains("scuola"), "e dice perché tira dritto (\"%s\")" % _said(_chiara))
			_chiara.velocity = Vector3.ZERO
			_chiara.call(&"interact", _player)
			_check(_open(), "ferma al suo posto, con la stessa fretta, due battute le concede")
		_:
			print("=== %s ===" % ("tutto a posto" if _problems.is_empty() else "%d problemi" % _problems.size()))
			quit(0 if _problems.is_empty() else 1)
			return true
	return false
