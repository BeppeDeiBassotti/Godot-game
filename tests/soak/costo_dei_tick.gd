extends SceneTree
## Quanto costa far pensare il paese: sulla scena vera misura un tick cognitivo di ogni
## mente (NpcMind.tick con il contesto di WorldState) con i cinque abitanti di oggi e
## poi con `menti` abitanti (di serie 14, come nella 0.7). Gli abitanti in più sono
## copie senza corpo dei cinque, con un altro id: bastano per misurare le parti che
## crescono con il numero di teste (con chi parlare, intenzioni, polso del paese).
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/costo_dei_tick.gd -- menti=14 ore=24
## Fallisce se con `menti` abitanti il pensiero costa più di BUDGET_MS al secondo.

const SETTLE_FRAMES := 90
## Tick misurati per mente, sparsi su `hours` ore di gioco (così capitano notte, impegni, chiacchiere).
const SAMPLES := 400
## Millisecondi di pensiero al secondo che il paese si può permettere (un fotogramma a 60 fps ne dura 16,7).
const BUDGET_MS := 4.0
## Un solo tick più lungo di così si vede come uno scatto.
const SPIKE_MS := 8.0

var target := 14
var hours := 24.0
var _frame := 0
var _phase := 0
var _rows: Array[String] = []
var _failed := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("menti="):
			target = int(arg.substr(6))
		elif arg.begins_with("ore="):
			hours = float(arg.substr(4))
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_frame += 1
	if _frame < SETTLE_FRAMES:
		return false
	var world := root.get_node(^"WorldState")
	match _phase:
		0:
			_measure(world, "oggi")
		1:
			_add_clones(world)
		2:
			_measure(world, "con %d" % target)
		_:
			print("=== Costo dei tick cognitivi ===")
			for row in _rows:
				print(row)
			print("  budget: %.1f ms al secondo, scatto oltre %.1f ms" % [BUDGET_MS, SPIKE_MS])
			print("  FALLITO" if _failed else "  OK")
			quit(1 if _failed else 0)
			return true
	_phase += 1
	return false


## Copie senza corpo dei cinque, fino a `target` menti: stessa scheda, altro id e altra casa.
func _add_clones(world: Node) -> void:
	var ids: Array = world.minds.keys()
	var k := 0
	while world.minds.size() < target:
		var base: NpcMind = world.minds[ids[k % ids.size()]]
		var def := (load("res://data/npcs/%s.tres" % base.npc_id) as NpcDefinition).duplicate(true) as NpcDefinition
		def.id = StringName("%s_%d" % [base.npc_id, floori(float(k) / ids.size()) + 2])
		var mind := NpcMind.from_definition(def)
		world.register_npc(mind)
		world.set_npc_place(mind.npc_id, base.home_place)
		k += 1


func _measure(world: Node, label: String) -> void:
	var clock := root.get_node(^"GameClock")
	var saved: float = clock.time.total_hours
	var step := hours / SAMPLES
	var total_usec := 0
	var worst_usec := 0
	var worst_who := &""
	var ticks := 0
	var ctx_usec := 0
	for i in SAMPLES:
		clock.time.total_hours += step
		for id: StringName in world.minds.keys():
			var mind: NpcMind = world.minds.get(id)
			if mind == null:
				continue
			var t0 := Time.get_ticks_usec()
			var ctx: WorldContext = world.make_context()
			var t1 := Time.get_ticks_usec()
			mind.tick(step, ctx)
			var t2 := Time.get_ticks_usec()
			ctx_usec += t1 - t0
			total_usec += t2 - t0
			ticks += 1
			if t2 - t0 > worst_usec:
				worst_usec = t2 - t0
				worst_who = id
	clock.time.total_hours = saved
	var count: int = world.minds.size()
	var mean_ms := total_usec / 1000.0 / maxi(ticks, 1)
	# ogni mente pensa in media ogni (TICK_MIN + TICK_MAX) / 2 secondi veri
	var every: float = (world.TICK_MIN_SECONDS + world.TICK_MAX_SECONDS) / 2.0
	var per_second := mean_ms * count / every
	_rows.append("  %s: %d menti, %.3f ms a tick (di cui %.3f il contesto), il più lungo %.2f ms (%s), %.2f ms al secondo"
		% [label, count, mean_ms, ctx_usec / 1000.0 / maxi(ticks, 1), worst_usec / 1000.0, worst_who, per_second])
	if count >= target and (per_second > BUDGET_MS or worst_usec / 1000.0 > SPIKE_MS):
		_failed = true
