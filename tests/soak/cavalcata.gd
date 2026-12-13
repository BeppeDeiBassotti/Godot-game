extends SceneTree
## Il cavallo cavalcabile, sulla scena vera del paese:
##  1. La sella sta nella cascina, dentro la stalla, e si può raccogliere.
##  2. Senza sella il cavallo non si monta (E lo accarezza e il suggerimento lo dice).
##  3. Con la sella in tasca E la mette e il giocatore sale: la sella sparisce dalle tasche.
##  4. Premendo avanti il cavallo cammina portandosi dietro il giocatore; Maiusc va più forte.
##  5. E smonta: il giocatore è a terra accanto al cavallo, che ha ancora la sella e si risale con E.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/cavalcata.gd

const FPS := 30

var _f := 0
var _step := 0
var _wait := 0
var _player: CharacterBody3D
var _horse: CharacterBody3D
var _ws: Node
var _problems: Array[String] = []
var _start := Vector3.ZERO
## La velocità più alta raggiunta dal cavallo dall'ultimo azzeramento (un recinto può fermarlo).
var _peak := 0.0


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < FPS * 3:
		return false
	if _f > FPS * 120:
		_no("la prova non finisce (passo %d)" % _step)
		return _finish()
	if _player == null:
		_ws = root.get_node("WorldState")
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		for a in get_nodes_in_group(&"animal"):
			if a.get(&"animal_id") == &"cavallo":
				_horse = a as CharacterBody3D
		return false
	_peak = maxf(_peak, Vector3(_horse.velocity.x, 0.0, _horse.velocity.z).length())
	if _wait > 0:
		_wait -= 1
		return false
	return _run()


func _run() -> bool:
	match _step:
		0:
			var saddle := _find_saddle()
			_check(saddle != null, "la sella è nel paese")
			if saddle != null:
				_check(saddle.global_position.distance_to(Vector3(-62.0, saddle.global_position.y, 40.0)) < 7.0, "la sella sta dentro la cascina (a %s)" % saddle.global_position)
			_check(_horse != null, "il cavallo c'è")
			_player.global_position = _horse.global_position + Vector3(2.0, 0.5, 0.0)
			_wait = FPS
			_step = 1
		1:
			_player.look_at(_horse.global_position, Vector3.UP)
			var hint: String = _horse.interaction_hint()
			_check(hint.contains("serve una sella"), "senza sella il suggerimento lo dice: \"%s\"" % hint)
			_horse.interact(_player)
			_check(_player.get(&"steed") == null, "senza sella non si sale")
			var def := ItemDefinition.find(&"sella")
			var item: ItemInstance = _ws.items.create(def, &"")
			_check(_player.inventory.can_add(item), "la sella entra in tasca")
			Inventory.transfer(item, null, _player.inventory, &"giocatore", 0.0)
			_check(_horse.interaction_hint().contains("sella"), "con la sella: \"%s\"" % _horse.interaction_hint())
			_wait = 20
			_step = 2
		2:
			_horse.brain.mode = AnimalBrain.Mode.IDLE
			_horse.interact(_player)
			_check(_player.get(&"steed") == _horse, "con la sella si sale")
			_check(_player.inventory.count(&"sella") == 0, "la sella lascia le tasche")
			_check(_ws.animals.is_saddled(&"cavallo"), "il cavallo ora è sellato (nel registro)")
			_wait = FPS
			_step = 3
		3:
			_check(_player.global_position.distance_to(_horse.seat_position()) < 0.3, "il giocatore sta sul cavallo")
			_player.rotation.y = PI  # verso il centro del recinto: davanti c'è posto per galoppare
			_start = _horse.global_position
			Input.action_press("move_forward")
			_wait = FPS
			_step = 4
		4:
			var walked := _flat(_horse.global_position - _start).length()
			var v := _flat(_horse.velocity).length()
			_check(walked > 2.0 and v > 2.5 and v < 4.5, "il cavallo cammina col giocatore (%.1f m in 1 s, %.1f m/s)" % [walked, v])
			_check(_player.global_position.distance_to(_horse.seat_position()) < 0.5, "il giocatore resta in sella")
			_start = _horse.global_position
			Input.action_press("sprint")
			_peak = 0.0
			_wait = FPS
			_step = 5
		5:
			var fast := _peak
			_check(fast > 6.5, "con Maiusc galoppa (%.1f m/s)" % fast)
			Input.action_release("sprint")
			Input.action_release("move_forward")
			_wait = FPS
			_step = 6
		6:
			_horse.dismount()
			_wait = FPS
			_step = 7
		7:
			_check(_player.get(&"steed") == null, "è sceso")
			_check(_player.global_position.distance_to(_horse.global_position) < 3.0, "è a terra vicino al cavallo")
			_check(_horse.interaction_hint().contains("monta"), "senza più la sella in tasca basta E per risalire: \"%s\"" % _horse.interaction_hint())
			_horse.interact(_player)
			_check(_player.get(&"steed") == _horse, "si risale")
			_horse.dismount()
			_wait = 10
			_step = 8
		_:
			return _finish()
	return false


func _find_saddle() -> Node3D:
	for n in current_scene.find_children("sella_cascina", "", true, false):
		return n as Node3D
	return null


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok" if ok else "NO", what])
	if not ok:
		_problems.append(what)


func _no(what: String) -> void:
	_check(false, what)


func _finish() -> bool:
	print("=== Cavalcata: %s" % ("tutto bene" if _problems.is_empty() else "%d problemi" % _problems.size()))
	quit(0 if _problems.is_empty() else 1)
	return true
