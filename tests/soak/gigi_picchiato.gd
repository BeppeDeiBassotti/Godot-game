extends SceneTree
## Prova breve (scheda 24, segnalazione dell'utente del 13/12/2026 su Gigi picchiato
## all'osteria): dopo un pugno l'umore non è più "contento"; chi è scappato, passato
## un quarto d'ora, lascia avvicinare chi viene piano a mani vuote e gli dà modo di
## spiegarsi; quando non c'è più niente da spiegare dice a parole che non ti parla.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/gigi_picchiato.gd

var _f := 0
var _player: CharacterBody3D
var _npc: CharacterBody3D
var _problems: PackedStringArray = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok:" if ok else "NO:", what])
	if not ok:
		_problems.append(what)


func _flat_dist() -> float:
	var d := _npc.global_position - _player.global_position
	d.y = 0.0
	return d.length()


func _physics_process(_delta: float) -> bool:
	_f += 1
	if _f < 60:
		return false
	var ws: Node = root.get_node(^"/root/WorldState")
	var now: float = root.get_node(^"/root/GameClock").get(&"time").total_hours
	if _player == null:
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		for n in get_nodes_in_group(&"npc"):
			if n.get(&"character_id") == &"gigi":
				_npc = n as CharacterBody3D
		var mind: NpcMind = _npc.get(&"mind")
		mind.awareness_of(&"player").alert(1.0)
		var before := mind.satisfaction
		ws.call(&"report_hit", &"player", &"gigi", CombatRules.Outcome.HURT, false, &"osteria")
		print("umore da %.0f a %.0f, parola '%s'" % [before, mind.satisfaction, MoodRules.word(mind, now)])
		_check(MoodRules.state(mind, now) != &"", "dopo il pugno non è tranquillo (%s)" % MoodRules.word(mind, now))
		# come Gigi nella partita dell'utente: scappa, e il pugno è di venti minuti fa
		var rel := mind.relationship_with(&"player")
		rel.hostility = Hostility.Level.FLEEING
		rel.hostility_hours_left = Hostility.DURATION_HOURS[Hostility.Level.FLEEING] - 0.35
		# in piazza, all'aperto (a casa sua i muri non lasciano arrivare il giocatore)
		_npc.global_position = Vector3(-3.0, 0.1, 0.5)
		# un punto a 9 m in vista di Gigi, senza muri in mezzo
		var space := _npc.get_world_3d().direct_space_state
		var start := _npc.global_position + Vector3(0.0, 0.1, 9.0)
		for i in 16:
			var dir := Vector3(sin(i * TAU / 16.0), 0.0, cos(i * TAU / 16.0))
			var q := PhysicsRayQueryParameters3D.create(_npc.global_position + Vector3.UP, _npc.global_position + Vector3.UP + dir * 10.0 + Vector3.DOWN * 0.5)
			q.exclude = [_npc.get_rid(), _player.get_rid()]
			if space.intersect_ray(q).is_empty():
				start = _npc.global_position + dir * 9.0 + Vector3(0.0, 0.1, 0.0)
				break
		_player.global_position = start
		return false
	if _f < 300:
		# il giocatore gli va incontro camminando, a mani vuote
		var d := _npc.global_position - _player.global_position
		_player.rotation.y = atan2(-d.x, -d.z)
		if _flat_dist() > 2.0:
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
		return false
	if _f == 300:
		Input.action_release(&"move_forward")
		_check(_flat_dist() < 2.8, "lascia avvicinare chi viene piano (%.1f m)" % _flat_dist())
		_npc.call(&"interact", _player)
		return false
	var box: Node = get_first_node_in_group(&"dialogue_box")
	if _f == 320:
		var open: bool = box != null and box.call(&"is_open")
		_check(open, "apre il dialogo per farti spiegare (detto: %s)" % (_npc.get(&"label") as Label3D).text)
		if open:
			box.call(&"close")
		# niente più da spiegare: lo deve dire a parole
		var mind: NpcMind = _npc.get(&"mind")
		for m: Memory in mind.memory.about(&"player"):
			m.apologized = true
		(_npc.get(&"label") as Label3D).text = ""
		return false
	if _f == 340:
		_npc.call(&"interact", _player)
		return false
	if _f < 360:
		return false
	var said: String = (_npc.get(&"label") as Label3D).text
	var open2: bool = box != null and box.call(&"is_open")
	_check(not open2 and said.length() > 6, "rifiuta a parole: %s" % said)
	print("problemi: %d" % _problems.size())
	quit(0 if _problems.is_empty() else 1)
	return true
