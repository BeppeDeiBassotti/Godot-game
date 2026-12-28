extends SceneTree
## Prova dei vestiti sulla scena vera: all'avvio ognuno ha addosso i suoi capi (veri, suoi)
## e il resto nel baule di casa; poi salta alle 23 e alla domenica mattina e stampa chi si è
## cambiato (pigiama, vestito della festa). Esce con 1 se qualcuno con una casa resta
## senza vestiti o se nessuno si mette il pigiama.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/guardaroba.gd

const WARMUP_FRAMES := 90
const WAIT_FRAMES := 60

var _frame := 0
var _problems: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	_frame += 1
	if _frame == WARMUP_FRAMES:
		_print("all'avvio")
		_check_dressed()
		_jump(23.0)
	elif _frame == WARMUP_FRAMES + WAIT_FRAMES:
		var pyjamas := _print("alle 23")
		if pyjamas == 0:
			_problems.append("alle 23 nessuno ha il pigiama")
		_jump_to_sunday()
	elif _frame == WARMUP_FRAMES + WAIT_FRAMES * 2:
		_print("domenica mattina")
	elif _frame > WARMUP_FRAMES + WAIT_FRAMES * 2:
		for p in _problems:
			print("PROBLEMA ", p)
		print("guardaroba: %s" % ("ok" if _problems.is_empty() else "%d problemi" % _problems.size()))
		quit(0 if _problems.is_empty() else 1)
		return true
	return false


func _print(when: String) -> int:
	var clock := root.get_node(^"GameClock")
	print("== %s (%s, giorno %d)" % [when, clock.time.formatted(), clock.time.weekday()])
	var pyjamas := 0
	var world := root.get_node(^"WorldState")
	for id: StringName in world.minds:
		var mind: NpcMind = world.minds[id]
		var names: PackedStringArray = []
		for item in mind.agent.worn.items:
			names.append(item.display_name + ("" if item.owner_id == id else " (di %s)" % item.owner_id))
			if item.definition.wear_parts.has(&"pigiama"):
				pyjamas += 1
		var trunk := WorldClothes.wardrobe_of(id)
		var doing: String = String(mind.current.id) if mind.current != null else "-"
		var in_trunk := -1
		if trunk != null:
			in_trunk = trunk.items.filter(func(i: ItemInstance) -> bool: return i.definition.is_garment()).size()
		print("  %-10s [%s] %s · baule: %d capi" % [id, doing, ", ".join(names), in_trunk])
	return pyjamas


func _check_dressed() -> void:
	var world := root.get_node(^"WorldState")
	for id: StringName in world.minds:
		var mind: NpcMind = world.minds[id]
		if mind.agent.worn.items.size() < 3:
			_problems.append("%s ha addosso solo %d capi" % [id, mind.agent.worn.items.size()])
		if id != &"bill" and WorldClothes.wardrobe_of(id) == null:
			_problems.append("%s non ha un baule" % id)


func _jump(hour: float) -> void:
	root.get_node(^"WorldState").skipping.skip_to_hour(hour)


func _jump_to_sunday() -> void:
	var clock := root.get_node(^"GameClock")
	for i in 8:
		root.get_node(^"WorldState").skipping.skip_to_hour(9.5)
		if clock.time.weekday() == 6:
			return
