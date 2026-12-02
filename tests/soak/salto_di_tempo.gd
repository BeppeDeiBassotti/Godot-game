extends SceneTree
## Prova del salto di tempo sulla scena vera: fa partire il paese, salta alle 22 e poi
## alle 3 di notte (WorldSkip, come il menu di pausa), stampa quanto ci mette e dove
## ricompare ognuno, poi lascia girare la scena qualche secondo. Esce con 1 se un
## abitante non ricompare sulla sua meta o se il salto non porta all'ora giusta.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/salto_di_tempo.gd

const WARMUP_FRAMES := 90
const AFTER_FRAMES := 300

var _frame := 0
var _problems: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	_frame += 1
	if _frame == WARMUP_FRAMES:
		_jump(22.0)
		_jump(3.0)
	if _frame < WARMUP_FRAMES + AFTER_FRAMES:
		return false
	for p in _problems:
		print("PROBLEMA ", p)
	print("salto di tempo: %s" % ("ok" if _problems.is_empty() else "%d problemi" % _problems.size()))
	quit(0 if _problems.is_empty() else 1)
	return true


func _jump(hour: float) -> void:
	var world := root.get_node(^"WorldState")
	var clock := root.get_node(^"GameClock")
	var hours: float = world.skipping.skip_to_hour(hour)
	var info: Dictionary = world.skipping.last
	print("salto di %.1f ore fino alle %s in %d ms" % [hours, clock.time.formatted(), int(info.get("ms", 0))])
	if absf(clock.time.hour() - hour) > 0.01:
		_problems.append("dopo il salto sono le %.2f invece delle %.2f" % [clock.time.hour(), hour])
	for node in get_nodes_in_group(&"character"):
		var mind: Variant = node.get(&"mind")
		if mind == null:
			continue
		var target: StringName = mind.current_target
		var doing: String = mind.current.display_name if mind.current != null else "-"
		var place: StringName = world.place_at((node as Node3D).global_position, 3.0, target)
		print("  %-10s %-22s meta %-20s è a %s%s" % [mind.npc_id, doing, target, place, " (dorme)" if mind.is_asleep() else ""])
		if target != &"" and world.places.has(target) and place != target and not mind.is_knocked_out():
			_problems.append("%s non è ricomparso sulla meta %s (è a %s)" % [mind.npc_id, target, place])
