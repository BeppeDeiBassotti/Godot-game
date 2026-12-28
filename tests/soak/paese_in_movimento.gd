extends SceneTree
## Prova lunga: fa girare la scena vera del paese (fisica, navmesh, porte, NPC) per
## molte ore di gioco e controlla che nessun NPC resti bloccato e che l'agenda regga. Vedi tests/soak/README.md.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/paese_in_movimento.gd -- ore=24
## Altri argomenti: giorno=4 ora=17 (da quando cominciare), diario=1 (ogni cambio di azione),
## severa=1 (fallisce anche per un solo RESCUE, cioè un teletrasporto di soccorso, o per chi resta
## sospeso, non a terra e fermo, più di MAX_AIRBORNE_SECONDS: è la prova corta della CI),
## spari=0.1 (dopo tante ore dall'inizio quattro colpi in piazza: tutti scappano a casa, e si
## guarda chi si incastra scappando).

## Secondi reali che un NPC può passare a voler camminare senza spostarsi di un metro.
## I rimedi di StuckTracker lo sbloccano prima; oltre è un blocco vero.
const MAX_STALL_SECONDS := 20.0
## Ore di gioco oltre cui un viaggio mai concluso è un fallimento (di solito bastano minuti).
const MAX_TRIP_HOURS := 1.5
const STALL_RADIUS := 1.0
## Con severa=1: secondi che un NPC può restare non a terra e fermo (appeso a uno spigolo).
const MAX_AIRBORNE_SECONDS := 2.0

var hours := 24.0
var diary := false
var strict := false
var shots_after := -1.0  # ore dall'inizio dopo cui si spara in piazza (-1 = mai)
var _shots_left := 0
var _airborne: Dictionary = {}   # npc_id -> {pos, since}: non a terra e fermo da quando
var _worst_airborne: Dictionary = {}  # npc_id -> {seconds, pos, hour}
var _fastest_fall: Dictionary = {}    # npc_id -> la velocità di caduta più alta vista (m/s)
var _rescues: Array[String] = []
var start_day := 0       # giorno=4 comincia di giovedì (1 = lunedì)
var start_hour := -1.0   # ora=5 comincia alle 5 invece che alle 7
var _npcs: Array[Node3D] = []  # gli Npc della scena (senza tipo: gli autoload qui non sono ancora noti al compilatore)
var _started := false
var _seconds := 0.0
var _start_hours := 0.0
var _anchor: Dictionary = {}     # npc_id -> {pos, since}
var _worst_stall: Dictionary = {}  # npc_id -> {seconds, pos, action, target, hour}
var _trips: Dictionary = {}      # npc_id -> {start, action, target}
var _arrived := 0
var _lost_trips: Array[String] = []
var _steps: Dictionary = {}      # StuckTracker.Step -> quante volte
var _outcomes: Dictionary = {}   # npc_id -> {esito: quanti impegni dell'agenda}
var _missed: Array[String] = []
var _problems: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ore="):
			hours = float(arg.substr(4))
		elif arg.begins_with("ora="):
			start_hour = float(arg.substr(4))
		elif arg.begins_with("giorno="):
			start_day = int(arg.substr(7))
		elif arg == "diario=1":
			diary = true
		elif arg == "severa=1":
			strict = true
		elif arg.begins_with("spari="):
			shots_after = float(arg.substr(6))
			_shots_left = 4
	if start_day > 0 or start_hour >= 0.0:
		root.get_node(^"GameClock").time = GameTime.starting_at(maxi(start_day, 1), start_hour if start_hour >= 0.0 else 7.0)
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(delta: float) -> bool:
	if not _started:
		if not _start():
			return false
	_seconds += delta
	var now := _now()
	if _shots_left > 0 and now - _start_hours >= shots_after:
		_fire_in_piazza(now)
	for npc in _npcs:
		_watch(npc, now)
	if now - _start_hours < hours:
		return false
	_report(now)
	quit(0 if _problems.is_empty() else 1)
	return true


func _start() -> bool:
	if current_scene == null:
		return false
	for node in get_nodes_in_group(&"npc"):
		if node.get(&"mind") != null:
			_npcs.append(node)
	if _npcs.is_empty():
		return false
	_started = true
	_start_hours = _now()
	# il giocatore resta a guardare da lontano: qui si prova la vita degli NPC da soli
	var player := get_first_node_in_group(&"player") as Node3D
	if player != null:
		player.set_physics_process(false)
		player.global_position = Vector3(0.0, 200.0, 0.0)
	for npc in _npcs:
		(npc.get(&"mind") as NpcMind).action_changed.connect(_on_action_changed.bind(npc))
		npc.get(&"navigation").recovery_tried.connect(_on_recovery.bind(npc))
		(npc.get(&"mind") as NpcMind).commitment_resolved.connect(_on_commitment.bind(npc))
	return true


## Un colpo per fotogramma in piazza, come una raffica: il paese è terrorizzato e scappa.
func _fire_in_piazza(now: float) -> void:
	var world := root.get_node(^"WorldState")
	var at: Vector3 = world.place_position(&"piazza", Vector3.ZERO) + Vector3(0.0, 1.5, 0.0)
	world.report_shot(&"player", at, 110.0, false)
	_shots_left -= 1
	if _shots_left == 0:
		print("  %s  quattro spari in piazza" % _clock(now))


func _now() -> float:
	return root.get_node(^"GameClock").time.total_hours


## Tiene il conto di quanto resta fermo mentre vuole camminare, e dei viaggi conclusi.
func _watch(npc: Node3D, now: float) -> void:
	var mind: NpcMind = npc.get(&"mind")
	var id := mind.npc_id
	var world := root.get_node(^"WorldState")
	if _trips.has(id) and ZombieScare.is_panicking(mind, now):
		# terrorizzato corre a casa (NpcZombieFlight) e la meta di prima aspetta: non è un viaggio perso
		_trips[id]["start"] = now
	if _trips.has(id) and world.npc_places.get(id, &"") == _trips[id]["target"]:
		_arrived += 1
		_trips.erase(id)
	elif _trips.has(id) and now - float(_trips[id]["start"]) > MAX_TRIP_HOURS:
		# dov'è e cosa sta facendo il corpo: senza, un viaggio perso di notte non si spiega
		_lost_trips.append("%s non è mai arrivato a %s per \"%s\" (partito alle %s; ora è in %s, luogo \"%s\", il corpo: \"%s\" %s)" % [id, _trips[id]["target"], _trips[id]["action"], _clock(_trips[id]["start"]), npc.global_position.snappedf(0.1), world.npc_places.get(id, &""), npc.get(&"body_doing"), npc.get(&"activity")])
		_trips.erase(id)
	_watch_airborne(npc, id, now)
	var wants_to_move := (npc.get(&"move_input") as Vector3).length() > 0.1
	if not wants_to_move or not _anchor.has(id) or npc.global_position.distance_to(_anchor[id]["pos"]) > STALL_RADIUS:
		_anchor[id] = {"pos": npc.global_position, "since": _seconds}
		return
	var stalled: float = _seconds - float(_anchor[id]["since"])
	if stalled > float(_worst_stall.get(id, {}).get("seconds", 0.0)):
		_worst_stall[id] = {
			"seconds": stalled, "pos": npc.global_position, "hour": now,
			"action": mind.current.id if mind.current != null else &"", "target": mind.current_target,
		}


## Chi non è a terra e non si muove è appeso da qualche parte (uno spigolo, un mobile).
func _watch_airborne(npc: Node3D, id: StringName, now: float) -> void:
	var body := npc as CharacterBody3D
	_fastest_fall[id] = maxf(float(_fastest_fall.get(id, 0.0)), -body.velocity.y)
	if body.is_on_floor() or not body.is_physics_processing() or bool(npc.get(&"seated")):
		_airborne.erase(id)
		return
	if not _airborne.has(id) or body.global_position.distance_to(_airborne[id]["pos"]) > 0.05:
		_airborne[id] = {"pos": body.global_position, "since": _seconds}
		return
	var hanging: float = _seconds - float(_airborne[id]["since"])
	if hanging > float(_worst_airborne.get(id, {}).get("seconds", 0.0)):
		_worst_airborne[id] = {"seconds": hanging, "pos": body.global_position, "hour": now}


func _on_action_changed(action: NpcAction, npc: Node3D) -> void:
	var mind: NpcMind = npc.get(&"mind")
	var id := mind.npc_id
	if action != null and mind.current_target != &"":
		_trips[id] = {"start": _now(), "action": action.id, "target": mind.current_target}
	else:
		_trips.erase(id)
	if diary:
		print("  %s  %s -> %s @ %s" % [_clock(_now()), id, action.id if action != null else &"-", mind.current_target])


func _on_commitment(entry: Dictionary, npc: Node3D) -> void:
	var id := (npc.get(&"mind") as NpcMind).npc_id
	var tally: Dictionary = _outcomes.get_or_add(id, {"RESPECTED": 0, "LATE": 0, "MISSED": 0})
	if entry["outcome"] == CovertRules.GIVEN_UP:
		# un'attività nascosta lasciata perdere perché c'era gente: non è un impegno saltato
		print("  %s  %s: \"%s\" lasciato perdere (c'era qualcuno)" % [_clock(_now()), id, entry["label"]])
		return
	tally[entry["outcome"]] += 1
	if entry["outcome"] == "MISSED":
		_missed.append("%s: %s delle %s (fatto %.1f di %.1f ore)" % [id, entry["label"], _clock(entry["start"]), entry["done"], entry["duration"]])
	if diary:
		print("  %s  %s: impegno \"%s\" %s" % [_clock(_now()), id, entry["label"], entry["outcome"]])


func _on_recovery(step: StuckTracker.Step, npc: Node3D) -> void:
	var mind: NpcMind = npc.get(&"mind")
	_steps[step] = int(_steps.get(step, 0)) + 1
	if step == StuckTracker.Step.RESCUE:
		_rescues.append("%s ha avuto bisogno del RESCUE (teletrasporto) in %s alle %s, andando a %s" % [mind.npc_id, npc.global_position.snappedf(0.1), _clock(_now()), mind.current_target])
	if step < StuckTracker.Step.BACK_OFF or (step == StuckTracker.Step.BACK_OFF and not diary):
		return
	print("  %s  %s: %s in %s, andando a %s" % [_clock(_now()), mind.npc_id, StuckTracker.Step.keys()[step], npc.global_position.snappedf(0.01), mind.current_target])
	if step == StuckTracker.Step.PASS_THROUGH or diary:
		_explain(npc)


## Stampa contro cosa sta sbattendo: serve a trovare la causa, non solo il sintomo.
func _explain(npc: Node3D) -> void:
	var body := npc as CharacterBody3D
	var nav: Object = npc.get(&"navigation")
	var next: Vector3 = nav.call(&"debug_next_point")
	var wish := next - body.global_position
	wish.y = 0.0
	print("      prossimo punto %s (percorso %s)" % [next.snappedf(0.01), nav.call(&"debug_path")])
	var hit := KinematicCollision3D.new()
	if wish.length() > 0.01 and body.test_move(body.global_transform, wish.normalized() * 0.2, hit, 0.001, false, 4):
		for i in hit.get_collision_count():
			var other := hit.get_collider(i) as Node
			if other != null and hit.get_normal(i).y < 0.7:
				print("      urta %s (normale %s, punto %s)" % [other.get_path(), hit.get_normal(i).snappedf(0.01), hit.get_position(i).snappedf(0.01)])
	for door in get_nodes_in_group(&"porte"):
		if (door as Node3D).global_position.distance_to(body.global_position) < 2.5:
			print("      porta %s: aperta=%s a chiave=%s" % [door.name, door.call(&"is_open"), door.call(&"is_locked")])


func _clock(total_hours: float) -> String:
	var h := fposmod(total_hours, 24.0)
	return "g%d %02d:%02d" % [int(total_hours / 24.0) + 1, int(h), int((h - int(h)) * 60.0)]


func _report(now: float) -> void:
	var world := root.get_node(^"WorldState")
	print("\n=== Paese in movimento: %.0f ore di gioco, %d NPC ===" % [now - _start_hours, _npcs.size()])
	var tried: PackedStringArray = []
	for step: StuckTracker.Step in _steps:
		tried.append("%s %d" % [StuckTracker.Step.keys()[step], _steps[step]])
	print("Viaggi arrivati: %d · rimedi provati: %s" % [_arrived, ", ".join(tried) if not tried.is_empty() else "nessuno"])
	for id: StringName in _worst_stall:
		var w: Dictionary = _worst_stall[id]
		print("  fermo più a lungo, %s: %.1f s in %s (%s, \"%s\" verso %s)" % [id, w["seconds"], (w["pos"] as Vector3).snappedf(0.1), _clock(w["hour"]), w["action"], w["target"]])
		if float(w["seconds"]) > MAX_STALL_SECONDS:
			_problems.append("%s è rimasto fermo %.0f secondi in %s andando a %s" % [id, w["seconds"], (w["pos"] as Vector3).snappedf(0.1), w["target"]])
	for entry: Dictionary in world.stuck_log:
		_problems.append("%s ha chiesto aiuto e rinunciato a %s in %s (%s)" % [entry["npc"], entry["target"], (entry["position"] as Vector3).snappedf(0.1), _clock(entry["hours"])])
	_problems.append_array(_lost_trips)
	for id: StringName in _worst_airborne:
		var a: Dictionary = _worst_airborne[id]
		print("  sospeso e fermo più a lungo, %s: %.1f s in %s (%s)" % [id, a["seconds"], (a["pos"] as Vector3).snappedf(0.1), _clock(a["hour"])])
		if strict and float(a["seconds"]) > MAX_AIRBORNE_SECONDS:
			_problems.append("%s è rimasto sospeso (non a terra e fermo) %.1f secondi in %s" % [id, a["seconds"], (a["pos"] as Vector3).snappedf(0.1)])
	var worst_fall := 0.0
	var faller: StringName = &""
	for id: StringName in _fastest_fall:
		if float(_fastest_fall[id]) > worst_fall:
			worst_fall = float(_fastest_fall[id])
			faller = id
	print("Caduta più veloce: %.1f m/s (%s)" % [worst_fall, faller])
	if strict:
		_problems.append_array(_rescues)
	print("Agenda (rispettati / in ritardo / saltati):")
	for id: StringName in _outcomes:
		var o: Dictionary = _outcomes[id]
		print("  %s: %d / %d / %d" % [id, o["RESPECTED"], o["LATE"], o["MISSED"]])
		var total: int = o["RESPECTED"] + o["LATE"] + o["MISSED"]
		if total >= 4 and o["MISSED"] * 2 > total:
			_problems.append("%s salta più di metà dei suoi impegni (%d su %d)" % [id, o["MISSED"], total])
	for line in _missed:
		print("    saltato, ", line)
	print("Debiti: %s" % world.debts.describe(now))
	print("  precedenti: %s · senza credito: %s" % [world.debts.records, world.debts.cut.keys()])
	if _arrived == 0:
		_problems.append("nessun NPC è mai arrivato da nessuna parte")
	if _problems.is_empty():
		print("OK: nessun NPC bloccato")
	else:
		print("FALLITO:")
		for p in _problems:
			print("  - ", p)
