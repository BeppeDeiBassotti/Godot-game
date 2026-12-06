extends Node
## Foto del Lungo per la PR (non fa parte del gioco).
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run. Esce da solo.
## Porta il giocatore nel bosco di notte, alza l'inquietudine, aspetta che il Lungo
## compaia alle spalle e si gira a guardarlo; poi una foto di giorno per vedere il modello.

const OUT := "user://foto_lungo/"

var _frames := 0
var _player: Character
var _lungo: Stalker
var _step := 0
var _wait := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # il menu iniziale ferma il gioco
	DirAccess.make_dir_recursive_absolute(OUT)


## Chiude il menu iniziale come "Nuova partita".
func _skip_menu() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path == "res://ui/main_menu.gd":
			n.call(&"_close")
	get_tree().paused = false


func _shot(file: String) -> void:
	var img := get_tree().root.get_viewport().get_texture().get_image()
	img.save_png(OUT + file + ".png")
	print("foto: ", ProjectSettings.globalize_path(OUT + file + ".png"))


## Un punto di bosco fitto, lontano dal paese e dalla zona degli zombie.
func _woods_spot() -> Vector3:
	var t := TerrainZones.shared()
	var best := Vector3.ZERO
	var best_n := -1
	for i in range(0, t.tree_positions.size(), 7):
		var p := t.tree_positions[i]
		var d := Vector2(p.x, p.z).length()
		if d < 110.0 or d > 220.0 or Vector2(p.x + 110.0, p.z + 190.0).length() < 90.0:
			continue
		if not StalkerRules.WOOD_ZONES.has(t.zone_at(p)):
			continue
		var n := t.trees_near(p, 14.0).size()
		if n > best_n:
			best_n = n
			best = p + Vector3(2.5, 0.0, 2.5)
	print("bosco: ", best, " alberi ", best_n)
	return best


func _face(target: Vector3, pitch := 0.0) -> void:
	var to := target - _player.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	(_player.get_node("Head") as Node3D).rotation.x = pitch


func _process(_delta: float) -> void:
	_frames += 1
	if _frames < 40:
		return
	match _step:
		0:
			_skip_menu()
			_player = get_tree().get_first_node_in_group(&"player") as Character
			_lungo = get_tree().get_first_node_in_group(&"lungo") as Stalker
			var h := GameClock.time.hour()
			GameClock.time.total_hours += fposmod(23.0 - h, 24.0)
			_player.global_position = _woods_spot() + Vector3.UP * 1.0
			_player.velocity = Vector3.ZERO
			_face(_player.global_position + Vector3.FORWARD)
			WorldState.stalker_enabled = true  # di base è spento
			WorldState.stalker.dread = 0.55
			_step = 1
		1:
			if _lungo.phase != Stalker.Phase.HIDDEN:
				# fermo il Lungo mentre si fanno le foto (il rendering qui è lentissimo)
				_lungo.set_process(false)
				_wait += 1
				if _wait == 4:
					print("comparso a ", _lungo.global_position.distance_to(_player.global_position), " m")
					_shot("1_notte_alle_spalle")
					_face(_lungo.global_position + Vector3.UP * 1.6)
				elif _wait == 10:
					_shot("2_notte_ti_giri")
					_place(14.0, 2.0)
				elif _wait == 16:
					_shot("3_notte_tra_gli_alberi")
					_place(6.5, 2.4)
				elif _wait == 22:
					_shot("4_notte_davanti")
					GameClock.time.total_hours += 14.0  # di giorno: per vedere com'è fatto
				elif _wait == 40:
					_place(5.0, 1.5)
				elif _wait == 46:
					_shot("5_giorno_modello")
					_lungo.rotation.y += PI / 2.0
				elif _wait == 52:
					_shot("6_giorno_profilo")
					get_tree().quit()
			else:
				_lungo._rest_left = minf(_lungo._rest_left, 0.0)
				_wait += 1
				if _wait > 600:
					print("non è comparso")
					get_tree().quit()


## Mette il Lungo a `dist` metri davanti e lo guarda all'altezza `look_y`.
func _place(dist: float, look_y: float) -> void:
	var fwd := -_player.global_basis.z
	fwd.y = 0.0
	var spot := _player.global_position + fwd.normalized() * dist
	var ground: Variant = _lungo._ground(spot)
	_lungo._show_at(ground if ground != null else spot, _player.global_position)
	_face(_lungo.global_position + Vector3.UP * look_y)
