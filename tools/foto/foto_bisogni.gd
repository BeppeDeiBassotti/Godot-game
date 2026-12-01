extends Node
## Foto dei bisogni del giocatore e dei mobili per la PR (non fa parte del gioco).
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run. Esce da solo.

const OUT := "user://foto_bisogni/"

var _frames := 0
var _player: Character
var _shots := [
	# [nodo da guardare, distanza, altezza dell'occhio sopra il mobile, file]
	["materasso_casa_giocatore", 2.2, 1.0, "casa_materasso"],
	["rubinetto_casa_giocatore_1", 1.9, 0.6, "casa_rubinetto"],
	["secchio_casa_giocatore_2", 1.7, 0.9, "casa_secchio"],
	["gabinetto_casa_rosa", -1.4, 0.9, "rosa_gabinetto"],
	["latrina_osteria", 3.2, 0.9, "osteria_latrina"],
	["latrina_casa_ottavio_1", 3.2, 0.9, "ottavio_latrina"],
]
var _i := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _shot(file: String) -> void:
	var img := get_tree().root.get_viewport().get_texture().get_image()
	img.save_png(OUT + file + ".png")
	print("foto: ", ProjectSettings.globalize_path(OUT + file + ".png"))


func _aim(target: Node3D, dist: float, eye: float) -> void:
	var fwd := target.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var pos := target.global_position + fwd * dist
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	var to := target.global_position - pos
	_player.rotation.y = atan2(-to.x, -to.z)
	var head: Node3D = _player.get_node("Head")
	head.rotation.x = -atan2(eye + 1.4 - 0.4, dist) * 0.6


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 40:
		_player = get_tree().get_first_node_in_group(&"player") as Character
		GameClock.time.total_hours += 4.0
		var n: Dictionary = _player.agent.needs
		if n.is_empty():
			_player.agent.needs = NeedRules.player_needs()
			n = _player.agent.needs
		(n[&"fame"] as Need).value = 55.0
		(n[&"sete"] as Need).value = 22.0
		(n[&"energia"] as Need).value = 40.0
		(n[&"igiene"] as Need).value = 8.0
		(n[&"bagno"] as Need).value = 70.0
	if _frames >= 60 and (_frames - 60) % 90 == 0:
		if _i > 0:
			var k := _i - 1
			_shot(_shots[k % _shots.size()][3] + ("_notte" if k >= _shots.size() else ""))
		if _i >= _shots.size() * 2:
			get_tree().quit()
			return
		if _i == _shots.size():
			GameClock.time.total_hours += 11.0  # di notte, con le luci di casa
		var s: Array = _shots[_i % _shots.size()]
		var t := get_tree().root.find_child(s[0], true, false) as Node3D
		if t != null:
			_aim(t, s[1], s[2])
		else:
			print("manca ", s[0])
		_i += 1
