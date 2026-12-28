extends SceneTree
## Prova breve: il giocatore cammina per un secondo contro un abitante fermo e lo sposta
## un poco (tra 0,2 e 2 metri), senza farlo volare.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/spinta_leggera.gd

var _f := 0
var _player: CharacterBody3D
var _npc: CharacterBody3D
var _start := Vector3.ZERO


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	_f += 1
	if _f < 60:
		return false
	if _player == null:
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		for n in get_nodes_in_group(&"npc"):
			if n.get(&"character_id") == &"rosa":
				_npc = n as CharacterBody3D
		_player.global_position = _npc.global_position + Vector3(0.0, 0.1, 1.0)
		_player.rotation.y = 0.0  # guarda verso -Z, cioè verso di lei
		_start = _npc.global_position
		return false
	if _f < 90:
		Input.action_press(&"move_forward")
		return false
	Input.action_release(&"move_forward")
	if _f < 120:
		return false
	if _f == 120:
		pass
	var moved := _start.z - _npc.global_position.z  # quanto è andata avanti nella direzione della spinta
	var ok := moved > 0.2 and moved < 2.0
	print("giocatore da %s a %s, Rosa seduta=%s attività=%s" % [_start + Vector3(0, 0.1, 1.0), _player.global_position, _npc.get(&"seated"), _npc.get(&"activity")])
	print("Rosa spostata di %.2f m: %s" % [moved, "ok" if ok else "NO"])
	quit(0 if ok else 1)
	return true
