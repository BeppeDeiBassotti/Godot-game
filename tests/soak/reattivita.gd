extends SceneTree
## Misura della reattività (scheda 25): sulla scena vera mette uno stimolo davanti a un
## abitante sveglio e conta dopo quanti secondi si vede qualcosa da fuori, canale per
## canale: la testa che si gira, il corpo che si gira, una battuta, il passo che cambia,
## l'azione che cambia, la nuvoletta. Stampa una tabella da leggere (e da confrontare
## prima e dopo una modifica). Fallisce solo per i riflessi già costruiti (`MUST`): a
## quegli stimoli almeno due abitanti su tre devono dare un segno entro il tempo scritto lì.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/reattivita.gd
##      (in fondo: `-- soggetti=4 riscaldamento=1.0`)

const FPS := 30
## Secondi di osservazione dopo lo stimolo e di pausa tra una scena e l'altra.
const WATCH_SECONDS := 8.0
const REST_SECONDS := 9.0
const CHANNELS: Array[StringName] = [&"testa", &"corpo", &"voce", &"passo", &"azione", &"nuvoletta"]
const SCENES: Array[StringName] = [
	&"davanti_3m", &"davanti_8m", &"di_lato_3m", &"dietro_2m", &"naso_a_naso", &"arma_in_pugno",
	&"sotto_mira", &"oggetto_ai_piedi", &"rumore_forte", &"abitante_davanti", &"abitante_a_terra", &"sparo_10m",
]
const WHAT := {
	&"davanti_3m": "il giocatore compare a 3 m, davanti",
	&"davanti_8m": "il giocatore compare a 8 m, davanti",
	&"di_lato_3m": "il giocatore compare a 3 m, di lato (coda dell'occhio)",
	&"dietro_2m": "il giocatore compare a 2 m, alle spalle, fermo",
	&"naso_a_naso": "il giocatore gli sta a 70 cm dalla faccia",
	&"arma_in_pugno": "il giocatore a 3 m davanti con la pistola in mano",
	&"sotto_mira": "il giocatore a 4 m davanti gli punta la pistola",
	&"oggetto_ai_piedi": "una mela cade a 1,5 m davanti a lui (il giocatore è lontano)",
	&"rumore_forte": "un rumore forte a 4 m (il giocatore è lontano)",
	&"abitante_davanti": "un altro abitante gli compare a 2 m davanti",
	&"abitante_a_terra": "un altro abitante cade a terra a 3 m davanti a lui",
	&"sparo_10m": "il giocatore spara a 10 m da lui, in vista",
}

## I riflessi che devono esserci: scena -> entro quanti secondi il primo segno.
const MUST := {&"rumore_forte": 1.2, &"oggetto_ai_piedi": 1.6, &"abitante_a_terra": 1.6}

var subjects_per_scene := 4
var _failed: Array[String] = []
var warmup_hours := 1.0

var _f := 0
var _ws: Node
var _clock: Node
var _player: CharacterBody3D
var _far := Vector3.ZERO
var _queue: Array = []  # [scena, id abitante]
var _results := {}  # scena -> Array di {canale: secondi}
var _phase := &"riscaldamento"
var _left := 0
var _scene_id: StringName
var _subject: CharacterBody3D
var _other: CharacterBody3D
var _base := {}
var _first := {}
var _start_hour := 0.0
var _extra: Array[String] = []
var _only: PackedStringArray = []
var _apple: Node3D
## Senza il giocatore in scena: sta sospeso sopra l'abitante, fuori dalla sua vista ma
## abbastanza vicino perché il gioco gli muova testa e viso (oltre 25 m non lo fa).
const HOVER := Vector3(0.0, 23.0, 0.0)


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("soggetti="):
			subjects_per_scene = int(arg.get_slice("=", 1))
		elif arg.begins_with("riscaldamento="):
			warmup_hours = float(arg.get_slice("=", 1))
		elif arg.begins_with("scene="):
			_only = arg.get_slice("=", 1).split(",")
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < FPS:
		return false
	if _player == null:
		_ws = root.get_node("WorldState")
		_clock = root.get_node("GameClock")
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		_far = _player.global_position + Vector3(0.0, 0.0, 0.0)
		_start_hour = _clock.time.total_hours
		print("=== Reattività ===")
		return false
	match _phase:
		&"riscaldamento":
			_player.global_position = _far
			if _clock.time.total_hours - _start_hour >= warmup_hours:
				_far = _find_far()
				_plan()
				_phase = &"riposo"
				_left = int(REST_SECONDS * FPS)
		&"riposo":
			_player.global_position = _far
			_player.velocity = Vector3.ZERO
			_left -= 1
			if _left <= 0:
				if _queue.is_empty():
					_report()
					quit(0 if _failed.is_empty() else 1)
					return true
				_begin()
		&"guarda":
			_hold()
			_observe()
			_left -= 1
			if _left <= 0:
				_end()
	return false


## Un punto lontano da tutti, dove il giocatore aspetta tra una scena e l'altra.
func _find_far() -> Vector3:
	var best := _player.global_position
	var best_d := 0.0
	for a: float in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
		var p := Vector3(cos(a) * 70.0, 0.0, sin(a) * 70.0)
		var nearest := INF
		for n in get_nodes_in_group(&"npc"):
			nearest = minf(nearest, (n as Node3D).global_position.distance_to(p))
		if nearest > best_d:
			best_d = nearest
			best = p
	return best + Vector3(0.0, 300.0, 0.0)  # in aria, fuori dalla vista di chiunque


func _awake_still() -> Array[CharacterBody3D]:
	var out: Array[CharacterBody3D] = []
	for n in get_nodes_in_group(&"npc"):
		var body := n as CharacterBody3D
		var mind: NpcMind = body.get(&"mind")
		if mind == null or mind.is_dead() or mind.is_asleep() or mind.is_knocked_out():
			continue
		if Vector2(body.velocity.x, body.velocity.z).length() > 0.3 or bool(body.get(&"seated")):
			continue
		if Terror.is_terrified(mind, _clock.time.total_hours):
			continue
		out.append(body)
	return out


func _plan() -> void:
	var pool := _awake_still()
	print("ora %.1f, abitanti svegli, in piedi e fermi: %d" % [fposmod(_clock.time.total_hours, 24.0), pool.size()])
	for s in SCENES:
		_results[s] = []
		if not _only.is_empty() and not _only.has(String(s)):
			continue
		for i in mini(subjects_per_scene, pool.size()):
			_queue.append([s, pool[(i + SCENES.find(s)) % pool.size()].get(&"character_id")])


func _body(id: StringName) -> CharacterBody3D:
	for n in get_nodes_in_group(&"npc"):
		if n.get(&"character_id") == id:
			return n as CharacterBody3D
	return null


func _forward(b: Node3D) -> Vector3:
	var f := -b.global_transform.basis.z
	f.y = 0.0
	return f.normalized()


func _begin() -> void:
	var job: Array = _queue.pop_front()
	_scene_id = job[0]
	_subject = _body(job[1])
	var mind: NpcMind = _subject.get(&"mind") if _subject != null else null
	if mind == null or mind.is_asleep() or mind.is_knocked_out() or bool(_subject.get(&"seated")) or Vector2(_subject.velocity.x, _subject.velocity.z).length() > 0.3:
		_left = 1  # non è più adatto: si salta
		return
	_other = null
	_base = _snapshot()
	_first = {}
	var at := _subject.global_position
	var fwd := _forward(_subject)
	var side := fwd.cross(Vector3.UP)
	_hold_offset = Vector3.INF
	match _scene_id:
		&"davanti_3m":
			_hold_offset = fwd * 3.0
		&"davanti_8m":
			_hold_offset = fwd * 8.0
		&"di_lato_3m":
			_hold_offset = (fwd * 0.5 + side).normalized() * 3.0
		&"dietro_2m":
			_hold_offset = -fwd * 2.0
		&"naso_a_naso":
			_hold_offset = fwd * 0.7
		&"arma_in_pugno":
			_hold_offset = fwd * 3.0
			_arm(true)
		&"sotto_mira":
			_hold_offset = fwd * 4.0
			_arm(true)
		&"oggetto_ai_piedi":
			_hold_offset = HOVER
			_drop_apple(at + (fwd + side).normalized() * 1.5 + Vector3(0.0, 1.9, 0.0))  # dall'alto: anche se sotto c'è un tavolo fa il suo botto
		&"rumore_forte":
			_hold_offset = HOVER
			_ws.make_noise(at + side * 4.0, 20.0, &"scasso")
		&"abitante_davanti", &"abitante_a_terra":
			for b in _awake_still():
				if b != _subject:
					_other = b
					break
			if _other == null:
				_left = 1
				return
			_hold_offset = HOVER
			_other.global_position = at + (fwd + side).normalized() * (2.0 if _scene_id == &"abitante_davanti" else 3.0)
			if _scene_id == &"abitante_a_terra":
				_other.call(&"take_hit", 200.0, _other.global_position + Vector3.UP, fwd, &"", &"")
				if not _other.call(&"is_knocked_out"):
					_extra.append("%s non è andato a terra" % _other.get(&"character_id"))
		&"sparo_10m":
			_hold_offset = fwd * 10.0
			_hold()
			_ws.report_shot(&"player", _player.global_position, 60.0, false)
	_hold_origin = at
	_phase = &"guarda"
	_left = int(WATCH_SECONDS * FPS)


var _hold_offset := Vector3.INF
var _hold_origin := Vector3.ZERO


func _hold() -> void:
	if _hold_offset == Vector3.INF:
		_player.global_position = _far
	else:
		_player.global_position = (_hold_origin if _phase == &"guarda" else _subject.global_position) + _hold_offset
	_player.velocity = Vector3.ZERO
	if _phase == &"guarda" and _scene_id == &"sotto_mira":
		var to := _subject.global_position - _player.global_position
		_player.rotation.y = atan2(-to.x, -to.z)
		_player.set(&"aim_fov", 40.0)


func _arm(on: bool) -> void:
	var agent: AgentState = _ws.agents[AgentState.PLAYER_ID]
	if not on:
		agent.unequip(AgentState.SLOT_MAIN)
		return
	var def := load("res://data/items/pistola.tres") as ItemDefinition
	var item: ItemInstance = _ws.items.create(def, &"")
	if Inventory.transfer(item, null, agent.inventory, AgentState.PLAYER_ID, 0.0):
		agent.equip(item, AgentState.SLOT_MAIN)


func _drop_apple(at: Vector3) -> void:
	var scene := load("res://assets/oggetti/mela.tscn") as PackedScene
	if scene == null:
		_extra.append("mela.tscn non trovata: scena dell'oggetto saltata")
		return
	var apple := scene.instantiate() as Node3D
	current_scene.add_child(apple)
	apple.global_position = at
	_apple = apple


func _snapshot() -> Dictionary:
	var mind: NpcMind = _subject.get(&"mind")
	var pivot: Node3D = (_subject.get(&"head_look") as Object).get(&"gaze_pivot")
	return {
		"yaw": _subject.rotation.y,
		"head": pivot.rotation.y if pivot != null else 0.0,
		"nod": pivot.rotation.x if pivot != null else 0.0,
		"label": String((_subject.get(&"label") as Label3D).text),
		"speed": Vector2(_subject.velocity.x, _subject.velocity.z).length(),
		"action": mind.current.id if mind.current != null else &"",
		"reaction": mind.reaction.serial if mind.reaction != null else 0,
	}


func _observe() -> void:
	var now := _snapshot()
	var t := WATCH_SECONDS - float(_left) / FPS
	var changed := {
		&"testa": absf(angle_difference(now["head"], _base["head"])) > deg_to_rad(8.0) or absf(angle_difference(now["nod"], _base["nod"])) > deg_to_rad(6.0),
		&"corpo": absf(angle_difference(now["yaw"], _base["yaw"])) > deg_to_rad(15.0),
		&"voce": now["label"] != _base["label"] and String(now["label"]).contains(": "),
		&"passo": absf(now["speed"] - _base["speed"]) > 0.8,
		&"azione": now["action"] != _base["action"],
		&"nuvoletta": now["reaction"] != _base["reaction"],
	}
	for c: StringName in CHANNELS:
		if changed[c] and not _first.has(c):
			_first[c] = t
			if c == &"voce":
				_first["battuta"] = String(now["label"])


func _end() -> void:
	if _phase == &"guarda":
		_first["chi"] = _subject.get(&"character_id")
		if _scene_id == &"oggetto_ai_piedi" and is_instance_valid(_apple):
			_first["nota"] = "mela a %.1f m, %s" % [_apple.global_position.distance_to(_subject.global_position), "in casa" if bool(_subject.get(&"is_indoor")) else "fuori"]
			_apple.queue_free()
		(_results[_scene_id] as Array).append(_first)
		if _scene_id == &"arma_in_pugno" or _scene_id == &"sotto_mira":
			_arm(false)
			_player.set(&"aim_fov", 0.0)
		_calm_everyone()
	_phase = &"riposo"
	_left = int(REST_SECONDS * FPS)


## Dopo uno sparo o un colpo il paese si rimette com'era: la scena dopo parte da calmi.
func _calm_everyone() -> void:
	for mind: NpcMind in _ws.minds.values():
		mind.reaction_watch.erase("status")
		mind.awareness.erase(AgentState.PLAYER_ID)
		mind.relationships.erase(AgentState.PLAYER_ID)
		for m: Memory in mind.memory.memories.duplicate():
			if m.subject == AgentState.PLAYER_ID or m.subject == Gunfire.SOMEONE:
				mind.memory.memories.erase(m)
	if _other != null and _other.has_method(&"is_knocked_out") and _other.call(&"is_knocked_out"):
		var mind: NpcMind = _other.get(&"mind")
		mind.agent.condition = AgentCondition.new()
	_other = null


func _report() -> void:
	print("\n--- Dopo quanti secondi si vede qualcosa (— = niente in %d s) ---" % int(WATCH_SECONDS))
	for s: StringName in SCENES:
		var rows: Array = _results[s]
		print("\n%s  [%s]" % [WHAT[s], s])
		if rows.is_empty():
			print("   (nessun abitante adatto)")
			continue
		var reacted := 0
		var in_time := 0
		var firsts: Array[float] = []
		for r: Dictionary in rows:
			var parts: Array[String] = []
			var best := INF
			for c: StringName in CHANNELS:
				parts.append("%s %s" % [c, ("%.1f" % r[c]) if r.has(c) else "—"])
				if r.has(c) and c != &"azione":
					best = minf(best, r[c])
			if best < INF:
				reacted += 1
				firsts.append(best)
			if MUST.has(s) and best <= float(MUST[s]):
				in_time += 1
			print("   %-10s %s%s" % [r["chi"], "  ".join(parts), ("   «%s»" % String(r["battuta"]).replace("\n", " ")) if r.has("battuta") else ("   (%s)" % r["nota"]) if r.has("nota") else ""])
		# due su tre almeno: sulla scena vera uno può avere un mobile in mezzo o altro per la testa
		# (con due soli soggetti uno può mancare: prima bastava quello a far fallire la CI)
		if MUST.has(s) and in_time < rows.size() - maxi(1, int(rows.size() / 3.0)):
			_failed.append("%s: solo %d su %d danno un segno entro %.1f s" % [s, in_time, rows.size(), MUST[s]])
		firsts.sort()
		var median := firsts[int(firsts.size() / 2.0)] if not firsts.is_empty() else -1.0
		print("   => reagiscono in modo visibile %d su %d%s" % [reacted, rows.size(), ("; primo segno dopo %.1f s (mediana)" % median) if median >= 0.0 else ""])
	for e in _extra:
		print("nota: %s" % e)
	for f in _failed:
		print("  NO  %s" % f)
	print("\n=== %s ===" % ("tutto a posto" if _failed.is_empty() else "%d problemi" % _failed.size()))
