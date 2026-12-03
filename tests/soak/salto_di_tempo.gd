extends SceneTree
## Prova del salto di tempo sulla scena vera: fa partire il paese, salta alle 22 e poi
## alle 3 di notte (WorldSkip, come il menu di pausa), stampa quanto ci mette e dove
## ricompare ognuno, poi lascia girare la scena qualche secondo. Alla fine mette a terra
## moribondo un abitante e salta di 4 ore (più di CombatRules.DYING_HOURS): nel salto non
## muore nessuno, deve essere ancora moribondo con le stesse ore davanti. Esce con 1 se
## un abitante non ricompare sulla sua meta, se il salto non porta all'ora giusta o se
## il moribondo muore.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/salto_di_tempo.gd

const WARMUP_FRAMES := 90
const AFTER_FRAMES := 300
## Quando, dopo i primi due salti, si prova il moribondo.
const DYING_AT := 150

var _frame := 0
var _problems: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	_frame += 1
	if _frame == WARMUP_FRAMES:
		_jump(22.0)
		_jump(3.0)
	if _frame == WARMUP_FRAMES + DYING_AT:
		_dying_jump()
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


## Un moribondo senza soccorso non muore durante il salto: il suo tempo è fermo.
func _dying_jump() -> void:
	var world := root.get_node(^"WorldState")
	var clock := root.get_node(^"GameClock")
	var victim: StringName = &"ottavio"
	var mind: Variant = world.minds.get(victim)
	if mind == null:
		_problems.append("manca %s per la prova del moribondo" % victim)
		return
	var cond: Variant = mind.agent.condition
	cond.health = 0.0
	cond.dying_since = clock.time.total_hours
	var left: float = mind.dying_hours_left()
	var from: float = clock.time.total_hours
	var hours: float = world.skipping.skip_to(from + 4.0)
	var after: float = mind.dying_hours_left()
	print("salto di %.1f ore con %s moribondo: %s, ore rimaste %.2f -> %.2f" % [hours, victim, "morto" if mind.is_dead() else "vivo", left, after])
	if absf(hours - 4.0) > 0.01:
		_problems.append("il salto con un moribondo si è fermato a %.2f ore" % hours)
	if mind.is_dead() or world.dead_minds.has(victim) or not world.minds.has(victim):
		_problems.append("%s è morto durante il salto" % victim)
	elif not mind.is_dying() or absf(after - left) > 0.3:
		_problems.append("%s: il tempo del moribondo è andato avanti nel salto (%.2f -> %.2f)" % [victim, left, after])
	# lo si rimette in piedi, così la scena finisce pulita
	cond.dying_since = -1.0
	cond.health = 50.0
