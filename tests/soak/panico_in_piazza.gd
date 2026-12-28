extends SceneTree
## Quanto costa il panico: sulla scena vera il giocatore spara qualche colpo in piazza
## e tutto il paese si spaventa (Terror: corre a casa, chiude, trema). Misura il tempo
## di ogni fotogramma prima (paese calmo) e dopo gli spari (paese in panico), e
## fallisce se il panico costa troppo più della calma (il confronto vale su ogni macchina,
## anche su quelle lente della CI). Prima della correzione costava 1,4 volte la calma.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/panico_in_piazza.gd
## Stampa anche, ogni 150 fotogrammi, quanti corrono e quanti si muovono.

const SETTLE_FRAMES := 600
## A che ora si spara: di mattina tardi, con la gente in giro.
const HOUR := 10.5
const MEASURE_FRAMES := 1800
## Colpi sparati in piazza, uno ogni SHOT_GAP fotogrammi (come una raffica lenta).
const SHOTS := 4
const SHOT_GAP := 8
const SHOT_RADIUS := 110.0
## Quanto può costare in più un fotogramma medio in panico rispetto alla calma.
const MAX_RATIO := 1.5

var _frame := 0
var _phase := 0
var _count := 0
var _last_usec := 0
var _calm: Array[float] = []
var _panic: Array[float] = []
var _ws: Node
var _player: Node3D


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	if current_scene == null:
		return false
	var now_usec := Time.get_ticks_usec()
	var spent := (now_usec - _last_usec) / 1000.0
	_last_usec = now_usec
	# il salto dell'ora solo a navmesh cotta: prima, i corpi ricompaiono tutti sullo stesso
	# punto del luogo (uno dentro l'altro) e la fisica li spinge fin sul soffitto
	var region := get_first_node_in_group(&"navigazione")
	if _frame != 59 or region == null or bool(region.get(&"baked")):
		_frame += 1
	if _frame == 60:
		root.get_node(^"WorldState").skipping.skip_to_hour(HOUR)
	if _frame < SETTLE_FRAMES:
		return false
	match _phase:
		0:
			_ws = root.get_node(^"WorldState")
			_player = get_first_node_in_group(&"player") as Node3D
			_player.global_position = _ws.place_position(&"piazza", _player.global_position)
			_phase = 1
			_count = 0
		1:
			_count += 1
			if _count > 30:  # i primi dopo lo spostamento non contano
				_calm.append(spent)
			if _count >= MEASURE_FRAMES + 30:
				_phase = 2
				_count = 0
		2:
			if _count % SHOT_GAP == 0 and _count < SHOT_GAP * SHOTS:
				_ws.report_shot(&"player", _player.global_position + Vector3(0.0, 1.5, 0.0), SHOT_RADIUS, false)
			_count += 1
			_panic.append(spent)
			if _count % 150 == 0:
				var sprint := 0
				var moving := 0
				for n in get_nodes_in_group(&"npc"):
					if n.get(&"wants_sprint"):
						sprint += 1
					if (n as CharacterBody3D).velocity.length() > 0.5:
						moving += 1
				print("  %d: corrono %d, si muovono %d, fisica %.2f ms, nav %.2f ms" % [_count, sprint, moving, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0])
			if _count >= MEASURE_FRAMES:
				_report()
				return true
	return false


func _report() -> void:
	var scared := 0
	var now: float = root.get_node(^"GameClock").time.total_hours
	for mind: NpcMind in _ws.minds.values():
		if Terror.is_terrified(mind, now):
			scared += 1
	var calm := _stats(_calm)
	var panic := _stats(_panic)
	print("=== Panico in piazza ===")
	print("  abitanti: %d, terrorizzati dopo gli spari: %d" % [_ws.minds.size(), scared])
	print("  calma:  media %.2f ms, 95%% sotto %.2f ms, il più lungo %.2f ms" % [calm[0], calm[1], calm[2]])
	print("  panico: media %.2f ms, 95%% sotto %.2f ms, il più lungo %.2f ms" % [panic[0], panic[1], panic[2]])
	var ratio: float = panic[0] / maxf(calm[0], 0.001)
	for w in range(0, _panic.size(), 150):
		var part: Array[float] = []
		part.assign(_panic.slice(w, w + 150))
		var st := _stats(part)
		print("    da %4d: media %.2f ms, il più lungo %.2f ms" % [w, st[0], st[2]])
	print("  il panico costa %.2f volte la calma (limite %.1f)" % [ratio, MAX_RATIO])
	var failed: bool = scared < 3 or ratio > MAX_RATIO
	if scared < 3:
		print("  NO  troppo pochi terrorizzati: la prova non misura il panico")
	print("  FALLITO" if failed else "  OK")
	quit(1 if failed else 0)


## Media, novantacinquesimo percentile e massimo, in millisecondi.
func _stats(values: Array[float]) -> Array[float]:
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for v: float in sorted:
		total += v
	return [total / maxf(sorted.size(), 1.0), sorted[int(sorted.size() * 0.95)], sorted[-1]]
