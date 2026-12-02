extends Node
## Prova e foto dell'afferrare con E tenuto (non fa parte del gioco): sulla scena vera
## il giocatore guarda una sedia dell'osteria, tiene premuto E, la porta in giro, la
## lascia; poi porta via la cassa di Ernesto davanti a casa sua e controlla che sia un
## furto; infine un tocco di E su una mela la mette ancora in tasca.
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run. Esce da solo
## con 0 se tutto torna, 1 altrimenti.
##   [autoload]
##   FotoAfferrare="*res://tools/foto/foto_afferrare.gd"

const OUT := "user://foto_afferrare/"

var _frames := 0
var _player: Character
var _chair: Pickup
var _crate: Pickup
var _start := Vector3.ZERO
var _problems: Array[String] = []
var _step := 0
var _wait := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _shot(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # senza schermo si fa solo la prova
	var img := get_tree().root.get_viewport().get_texture().get_image()
	img.save_png(OUT + file + ".png")
	print("foto: ", ProjectSettings.globalize_path(OUT + file + ".png"))


func _check(ok: bool, text: String) -> void:
	print(("ok    " if ok else "MALE  ") + text)
	if not ok:
		_problems.append(text)


## Mette il giocatore a `dist` metri da `target`, girato verso di lui e un po' in giù.
func _face(target: Node3D, dist: float, side: Vector3 = Vector3(0, 0, 1)) -> void:
	var pos := target.global_position + side.normalized() * dist
	_player.global_position = pos + Vector3.UP * 0.1
	_player.velocity = Vector3.ZERO
	var to := target.global_position - pos
	_player.rotation.y = atan2(-to.x, -to.z)
	var head: Node3D = _player.get_node("Head")
	head.rotation.x = -atan2(1.5, dist)


func _press(action: StringName, on: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = on
	Input.parse_input_event(ev)


## Inclina la testa perché il mirino cada sul centro di `target`.
func _look_down_at(target: Node3D) -> void:
	var cam: Camera3D = _player.get_node("Head/Camera3D")
	var to := target.global_position - cam.global_position
	(_player.get_node("Head") as Node3D).rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


func _physics_process(_delta: float) -> void:
	_frames += 1
	if _frames < 90:
		return
	if _wait > 0:
		_wait -= 1
		return
	match _step:
		0:
			_player = get_tree().get_first_node_in_group(&"player") as Character
			_chair = get_tree().root.find_child("sedia_osteria_1", true, false) as Pickup
			_crate = get_tree().root.find_child("cassa_casa_ernesto_2", true, false) as Pickup
			_check(_chair != null and _crate != null, "le sedie e le casse ci sono")
			if _chair == null or _crate == null:
				_finish()
				return
			print("      sedia: v=%.2f sleeping=%s pos=%s" % [_chair.linear_velocity.length(), _chair.sleeping, _chair.global_position])
			_check(_chair.freeze, "la sedia ferma è bloccata (nessuno la spinge via camminando)")
			_start = _chair.global_position
			# dal lato della piazza: alle spalle della sedia c'è l'osteria
			_face(_chair, 1.7, Vector3(-_chair.global_position.x, 0.0, -_chair.global_position.z))
			_wait = 20
		1:
			_look_down_at(_chair)
			_wait = 2
		2:
			_check(_player.looked_at() == _chair, "il mirino è sulla sedia")
			_shot("1_guarda_sedia")
			_press(&"interact", true)
			_wait = 25  # più di GrabRules.HOLD_SECONDS
		3:
			_check(_player.is_grabbing() and _player.grabbed() == _chair, "tenendo premuto E la sedia è afferrata")
			_check(_player.inventory.find(&"sedia") == null, "e non è finita in tasca")
			_press(&"interact", false)
			_wait = 20
		4:
			_check(_player.is_grabbing(), "lasciato E, la si tiene ancora")
			_shot("2_sedia_in_mano")
			var to := -_player.global_position
			_player.rotation.y = atan2(-to.x, -to.z)  # verso la fontana: in piazza c'è spazio
			_press(&"move_forward", true)
			_wait = 45
		5:
			print("      sedia in mano: su·y=%.2f w=%s" % [_chair.global_basis.y.normalized().dot(Vector3.UP), _chair.angular_velocity])
			print("      move_input ", _player.move_input, " vel ", _player.velocity, " busy ", _player.is_busy())
			_press(&"move_forward", false)
			print("      giocatore dopo il passo: ", _player.global_position, " sedia ", _chair.global_position)
			_wait = 10
		6:
			_shot("3_sedia_portata")
			_press(&"interact", true)
			_wait = 2
		7:
			_press(&"interact", false)
			_wait = 90
		8:
			_check(not _player.is_grabbing(), "E di nuovo la lascia")
			print("      sedia posata: su·y=%.2f pos=%s" % [_chair.global_basis.y.normalized().dot(Vector3.UP), _chair.global_position])
			var moved := _chair.global_position.distance_to(_start)
			_check(moved > 1.0, "la sedia si è spostata (%.1f m)" % moved)
			_check(_chair.global_basis.y.dot(Vector3.UP) > 0.9, "ed è rimasta in piedi")
			var seat := _chair.get_node("Posto") as Seat
			_check(seat != null and seat.is_free(), "ci si può ancora sedere sopra")
			print("      posto della sedia spostata: ", seat.current_place() if seat != null else &"")
			_face(_chair, 2.4, Vector3(1, 0, 0.6))
			_wait = 10
		9:
			_shot("4_sedia_posata")
			_face(_crate, 1.6, Vector3(0, 0, 1).rotated(Vector3.UP, _crate.global_rotation.y))
			_wait = 10
		10:
			var why := _player.grab(_crate)
			_check(why == "" and _player.is_grabbing(), "la cassa di Ernesto si afferra")
			_shot("5_cassa_in_mano")
			# portata lontano dal suo posto: è presa
			var jump := Vector3(GrabRules.TAKEN_DISTANCE + 4.0, 0.0, 0.0)
			_player.global_position += jump
			_crate.global_position += jump
			_wait = 40
		11:
			var ernesto: NpcMind = WorldState.minds.get(&"ernesto")
			_check(_player.agent.carrying_away, "portata lontano conta come portata via")
			var uid := _crate.preview_item().uid
			var noticed := ernesto != null and (ernesto.stolen_items.has(uid) or ernesto.trust_for(AgentState.PLAYER_ID) < 50.0)
			_check(noticed, "Ernesto lo saprà (o l'ha visto)")
			_player.throw_grabbed()
			_wait = 30
		12:
			_check(not _player.is_grabbing(), "il clic la lancia via")
			# un tocco di E su una mela: in tasca come sempre (una mela messa in piazza, all'aperto)
			var apple := (load("res://assets/oggetti/mela.tscn") as PackedScene).instantiate() as Pickup
			get_tree().current_scene.add_child(apple)
			var spot := Vector3(-6.0, 0.0, 6.0)
			apple.global_position = spot + Vector3.UP * 0.3
			_player.global_position = spot + Vector3(0, 0.1, 1.1)
			_player.velocity = Vector3.ZERO
			_player.rotation.y = 0.0
			_wait = 30
		13:
			_look_down_at(get_tree().current_scene.get_child(-1) as Node3D)
			_wait = 3
		14:
			var seen: Node = _player.looked_at()
			print("      guarda: ", seen.get_path() if seen != null else NodePath(), " mela a ", get_tree().current_scene.get_child(-1).global_position, " giocatore ", _player.global_position)
			_press(&"interact", true)
			_wait = 3
		15:
			_press(&"interact", false)
			_wait = 60
		16:
			_check(_player.inventory.find(&"mela") != null, "un tocco di E raccoglie la mela")
			_finish()
			return
	_step += 1


func _finish() -> void:
	print("Afferrare: %d problemi" % _problems.size())
	for p in _problems:
		print("  - ", p)
	get_tree().quit(0 if _problems.is_empty() else 1)
