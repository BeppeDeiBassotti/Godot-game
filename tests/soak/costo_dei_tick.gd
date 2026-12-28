extends SceneTree
## Quanto costa far pensare il paese: sulla scena vera misura un tick cognitivo di ogni
## mente (NpcMind.tick con il contesto di WorldState) con gli abitanti di oggi e, se
## `menti` è di più, con `menti` abitanti. Gli abitanti in più sono copie senza corpo di
## quelli veri, con un altro id: bastano per misurare le parti che crescono con il numero
## di teste (con chi parlare, intenzioni, polso del paese).
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/costo_dei_tick.gd -- menti=20 ore=24
## Fallisce se il pensiero costa più di BUDGET_RATIO volte un lavoro di riferimento fisso
## (_reference()): così il limite vale uguale sul PC di casa e sulle macchine della CI,
## più lente o più veloci. Stampa anche i millisecondi veri.

const SETTLE_FRAMES := 90
## Tick misurati per mente: BLOCKS gruppi sparsi su `hours` ore di gioco (così capitano
## notte, impegni, chiacchiere), ognuno di BLOCK_TICKS tick di fila al ritmo vero del gioco
## (un tick ogni 1,25 secondi veri): un tick ogni ora farebbe sembrare ogni tick una scelta.
const BLOCKS := 40
const BLOCK_TICKS := 20
## Il limite: millisecondi di pensiero in un secondo diviso il tempo del lavoro di
## riferimento. Tarato il 13/12/2026 sulla macchina cloud: riferimento ~8,3 ms, 16 menti
## ~2,5 ms al secondo (0,30 volte); il limite (0,48 = 4 ms là) lascia più di un terzo di margine.
const BUDGET_RATIO := 0.48
## Un solo tick più lungo di così si vede come uno scatto (8 ms sulla macchina di taratura).
const SPIKE_RATIO := 0.96
## Il lavoro di riferimento: giri di dizionari e conti in GDScript, come fa una mente.
const REFERENCE_LOOPS := 20000

var target := 0
var _reference_ms := 0.0
var _added := false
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
			_reference_ms = _reference()
			_measure(world, "oggi")
		1:
			_add_clones(world)
		2:
			if _added:
				_measure(world, "con %d" % target)
		_:
			print("=== Costo dei tick cognitivi ===")
			for row in _rows:
				print(row)
			print("  riferimento %.2f ms: limite %.2f volte (qui %.1f ms al secondo), scatto oltre %.2f volte (qui %.1f ms)"
				% [_reference_ms, BUDGET_RATIO, BUDGET_RATIO * _reference_ms, SPIKE_RATIO, SPIKE_RATIO * _reference_ms])
			print("  FALLITO" if _failed else "  OK")
			quit(1 if _failed else 0)
			return true
	_phase += 1
	return false


## Il lavoro fisso con cui si confronta il pensiero: il migliore di tre giri, così un
## momento in cui la macchina è occupata non sposta il limite.
func _reference() -> float:
	var best := INF
	for _attempt in 3:
		var t0 := Time.get_ticks_usec()
		var d := {}
		var total := 0.0
		for i in REFERENCE_LOOPS:
			var key := StringName("k%d" % (i % 16))
			d[key] = float(d.get(key, 0.0)) + sqrt(float(i))
			total += float(d[key]) * 0.5
		if total >= 0.0:  # usa il risultato, così il conto non si salta
			best = minf(best, (Time.get_ticks_usec() - t0) / 1000.0)
	return best


## Copie senza corpo degli abitanti veri, fino a `target` menti: stessa scheda, altro id e
## altra casa. Se ce ne sono già abbastanza non aggiunge niente (e non rimisura).
func _add_clones(world: Node) -> void:
	var ids: Array = world.minds.keys()
	_added = world.minds.size() < target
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
	var every: float = (world.TICK_MIN_SECONDS + world.TICK_MAX_SECONDS) / 2.0
	var step := every / GameTime.REAL_SECONDS_PER_GAME_HOUR
	var last := saved
	var total_usec := 0
	var worst_usec := 0
	var worst_who := &""
	var ticks := 0
	var ctx_usec := 0
	for i in BLOCKS * BLOCK_TICKS:
		if i % BLOCK_TICKS == 0:
			clock.time.total_hours = saved + hours * floorf(float(i) / BLOCK_TICKS) / BLOCKS
		clock.time.total_hours += step
		var elapsed: float = clock.time.total_hours - last
		last = clock.time.total_hours
		for id: StringName in world.minds.keys():
			var mind: NpcMind = world.minds.get(id)
			if mind == null:
				continue
			var t0 := Time.get_ticks_usec()
			var ctx: WorldContext = world.make_context()
			var t1 := Time.get_ticks_usec()
			mind.tick(elapsed, ctx)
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
	var per_second := mean_ms * count / every
	var ratio := per_second / maxf(_reference_ms, 0.001)
	var spike := worst_usec / 1000.0 / maxf(_reference_ms, 0.001)
	_rows.append("  %s: %d menti, %.3f ms a tick (di cui %.3f il contesto), il più lungo %.2f ms (%s, %.2f volte), %.2f ms al secondo (%.2f volte)"
		% [label, count, mean_ms, ctx_usec / 1000.0 / maxi(ticks, 1), worst_usec / 1000.0, worst_who, spike, per_second, ratio])
	if count >= target and (ratio > BUDGET_RATIO or spike > SPIKE_RATIO):
		_failed = true
