extends SceneTree
## L'arena degli zombie a ondate, sulla scena di prova vera (world/arena_zombie.tscn):
##  1. Il terreno regge, la rampa scende senza gradini dal bordo al fondo.
##  2. Il giocatore nella fossa tira la leva: parte la prima ondata, gli zombie escono
##     dalle tane e gli vanno addosso.
##  3. Abbattuti tutti, l'ondata è superata: soldi in tasca, munizioni sulla pietra, pausa.
##  4. La leva durante la pausa chiama subito la seconda ondata, più numerosa.
##  5. Il giocatore si ripara dietro ogni ostacolo e ci sale sopra: gli zombie ci girano
##     attorno e lo raggiungono tutti, e riescono a morderlo.
##     Il cancello in fondo alla rampa è giù durante le ondate, su prima, in pausa e dopo.
##  6. Il giocatore esce dalla fossa: dopo qualche secondo l'orda si scioglie e resta il primato.
##  7. Un'altra orda: con uno zombie sulla rampa il cancello lo aspetta, poi cade. Il giocatore
##     va a terra: si riapre.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/arena_ondate.gd

const FPS := 30
## Dove si ripara (x, z dal centro, altezza dal fondo): dietro il masso, una palizzata, un
## pilastro, una barricata, e in piedi su una barricata.
const SHELTERS := [[Vector2(0.0, 2.6), 0.1], [Vector2(-10.2, -0.4), 0.1], [Vector2(10.6, -0.8), 0.1], [Vector2(5.4, 4.6), 0.1], [Vector2(-9.0, 8.9), 0.1], [Vector2(0.0, 5.4), 1.0]]
## In quanti secondi devono arrivargli tutti addosso.
const REACH_SECONDS := 22.0

var _f := 0
var _step := 0
var _wait := 0
## Senza nominare le classi dei corpi (Character, ZombieArena): uno script lanciato con
## --script le caricherebbe prima degli autoload.
var _player: CharacterBody3D
var _arena: Node3D
var _half := 15.0
var _depth := 3.2
var _ramp := 12.0
var _ws: Node
var _problems: Array[String] = []
var _money := 0
var _pickups := 0
var _closest := INF
var _first_far := 0.0
var _seen := 0
var _shelter := -1
var _since := 0
var _bites := 0
var _paused_for := 0
## Lo zombie lasciato sulla rampa mentre il giocatore rientra nella fossa.
var _stray: CharacterBody3D


func _initialize() -> void:
	change_scene_to_file("res://world/arena_zombie.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < FPS:
		return false
	if _f > FPS * 420:
		_no("la prova non finisce (passo %d)" % _step)
		return _finish()
	if _player == null:
		_ws = root.get_node("WorldState")
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		_arena = current_scene.get_node("Arena") as Node3D
		_half = _arena.get(&"HALF")
		_depth = _arena.get(&"DEPTH")
		_ramp = _arena.get(&"RAMP_LENGTH")
		return false
	if _wait > 0:
		_wait -= 1
		return false
	return _run()


func _run() -> bool:
	var s: WaveState = _ws.waves
	match _step:
		0:
			_check(_player.global_position.y > -0.5 and _player.is_on_floor(), "il terreno attorno regge il giocatore (y %.2f)" % _player.global_position.y)
			_check_ramp()
			_place(Vector3(0.0, -_depth + 0.1, 9.0))
			_wait = FPS
			_step = 1
		1:
			_check(_inside(_player.global_position) and _player.is_on_floor(), "il fondo della fossa regge (y %.2f)" % _player.global_position.y)
			_check(not _inside(_arena.to_global(Vector3(0.0, -1.5, _half + 4.0))), "la rampa è fuori dalla fossa")
			_check(_lever().interaction_hint().contains("chiama l'orda"), "la leva dice cosa fa: \"%s\"" % _lever().interaction_hint())
			_check(_way_out(), "prima dell'orda il cancello è aperto")
			_money = _money_now()
			_pickups = get_nodes_in_group(&"pickup").size()
			_lever().interact(_player)
			_check(s.is_running() and s.wave == 1, "la leva fa partire la prima ondata")
			_lever().interact(_player)
			_check(s.wave == 1 and s.runs == 1, "tirarla di nuovo non ricomincia")
			_step = 2
		2:
			if _seen == 0 and not _standing().is_empty():
				_check(not _way_out(), "con l'ondata il cancello è chiuso")
			# aspetta che siano usciti e guarda se si avvicinano
			for z: CharacterBody3D in _standing():
				var d := z.global_position.distance_to(_player.global_position)
				if _first_far <= 0.0:
					_first_far = d
				_closest = minf(_closest, d)
			_seen = maxi(_seen, _standing().size())
			if s.queue.is_empty() or _f > FPS * 60:
				_check(_seen == WaveRules.max_alive(1), "ne escono %d insieme, non di più (visti %d)" % [WaveRules.max_alive(1), _seen])
				_check(_closest < _first_far - 2.0, "gli zombie vanno addosso al giocatore (da %.1f a %.1f m)" % [_first_far, _closest])
				_step = 3
			elif _seen >= WaveRules.max_alive(1) and _closest < _first_far - 2.0:
				_kill_one()
		3:
			_kill_all()
			if s.phase == WaveState.Phase.PAUSE and _paused_for < 5:
				_paused_for += 1
			elif s.phase == WaveState.Phase.PAUSE:
				_check(_way_out(), "finita l'ondata il cancello si riapre")
				_check(s.best_wave == 1 and s.run_kills == WaveRules.wave_size(1), "prima ondata superata con %d abbattuti" % s.run_kills)
				_check(_money_now() == _money + int(WaveRules.reward(1)["euro"]), "il premio in tasca (%d €)" % (_money_now() - _money))
				_check(get_nodes_in_group(&"pickup").size() > _pickups, "e le munizioni sulla pietra")
				_check(not _player.call(&"is_dead"), "il giocatore è vivo")
				_lever().interact(_player)
				_wait = 3
				_step = 4
		4:
			_check(s.phase == WaveState.Phase.FIGHT and s.wave == 2, "la leva in pausa chiama subito la seconda ondata")
			_check(s.left() == WaveRules.wave_size(2), "che è più numerosa (%d)" % s.left())
			_step = 5
		5:
			_kill_all()
			if s.phase == WaveState.Phase.PAUSE:
				_check(s.best_wave == 2, "seconda ondata superata")
				_lever().interact(_player)
				_wait = FPS * 4
				_step = 6
		6:
			if _shelter < 0:
				_check(s.wave == 3 and not _standing().is_empty(), "la terza ondata è in corso")
				_check(not _way_out(), "e il cancello è di nuovo chiuso")
				_player.connect(&"got_hit", func(_who: StringName, _damage: float, _down: bool) -> void: _bites += 1)
			if not _hunted():
				return false
			_place(Vector3(0.0, 0.1, 42.0))
			_wait = int(FPS * (WaveRules.LEAVE_GRACE + 2.0))
			_step = 7
		7:
			_check(not s.is_running(), "uscito dalla fossa, l'orda si scioglie")
			_check(_way_out(), "e il cancello si riapre")
			_check(_standing().is_empty(), "e gli zombie rimasti spariscono")
			_check(s.best_wave == 2 and s.last_wave == 2 and s.runs == 1, "restano i primati (%s)" % s.describe())
			var back := WaveState.from_dict(JSON.parse_string(JSON.stringify(_ws.waves.to_dict())))
			_check(back.best_wave == 2 and not back.is_running(), "che si salvano")
			_place(Vector3(0.0, -_depth + 0.1, 9.0))
			_wait = 5
			_step = 8
		8:
			# il giocatore è sulla rampa quando comincia l'ondata: gli zombie gli vanno incontro
			_lever().interact(_player)
			_place(Vector3(0.0, 0.1, _half + _ramp + 1.0))
			_since = 0
			_step = 9
		9:
			_since += 1
			if _standing().is_empty() and _since < FPS * 7:
				return false
			_check(s.is_running() and not _standing().is_empty() and _way_out(), "col giocatore sulla rampa il cancello resta aperto")
			if _standing().is_empty():
				return _finish()
			_stray = _standing()[0]
			_stray.global_position = _arena.to_global(Vector3(0.0, -_depth * 0.5, _half + 5.0))
			_place(Vector3(0.0, -_depth + 0.1, 9.0))
			_wait = 10
			_step = 10
		10:
			_check(_way_out(), "il giocatore è rientrato ma uno zombie è sulla rampa: il cancello lo aspetta")
			_stray.global_position = _arena.to_global(Vector3(3.0, -_depth + 0.1, 9.0))
			_wait = 10
			_step = 11
		11:
			_check(s.is_running() and not _way_out(), "rientrato anche lui, il cancello cade")
			_player.call(&"take_hit", 9999.0, _player.global_position + Vector3.UP, Vector3.FORWARD, &"morso_zombie", &"zombie")
			_wait = FPS
			_step = 12
		12:
			_check(not s.is_running() and _way_out(), "il giocatore a terra: l'orda finisce e il cancello si riapre")
			return _finish()
	return false


## Dal fondo della fossa si passa verso la rampa? (tre raggi all'altezza del petto)
func _way_out() -> bool:
	for x: float in [-1.6, 0.0, 1.6]:
		var q := PhysicsRayQueryParameters3D.create(_arena.to_global(Vector3(x, -_depth + 1.2, _half - 1.0)), _arena.to_global(Vector3(x, -_depth + 1.2, _half + 2.0)), 1)
		q.exclude = [_player.get_rid()]
		var hit := _arena.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit["collider"] == _arena.get(&"gate"):
			return false
	return true


## Un riparo dopo l'altro: false finché non li ha provati tutti. Il giocatore non si muove e
## non muore; ci devono essere almeno tre zombie, e arrivare tutti a portata.
func _hunted() -> bool:
	(_player.get(&"agent") as AgentState).condition.health = 100.0
	var far := 0.0
	for z: CharacterBody3D in _standing():
		far = maxf(far, Vector2(z.global_position.x - _player.global_position.x, z.global_position.z - _player.global_position.z).length())
	if _shelter >= 0:
		var spot: Vector2 = SHELTERS[_shelter][0]
		_hold(spot, SHELTERS[_shelter][1])
		_since += 1
		var there := _standing().size() >= 3 and far < 3.0 and _bites > 0
		if not there and _since < FPS * REACH_SECONDS:
			return false
		_check(there, "riparo %s: gli arrivano addosso in %.0f s (il più lontano a %.1f m, %d zombie, %d morsi)" % [spot, _since / float(FPS), far, _standing().size(), _bites])
	_shelter += 1
	_since = 0
	_bites = 0
	return _shelter >= SHELTERS.size()


func _hold(spot: Vector2, height: float) -> void:
	var at := _arena.to_global(Vector3(spot.x, -_depth + height, spot.y))
	if _since == 0 or Vector2(at.x - _player.global_position.x, at.z - _player.global_position.z).length() > 0.3:
		_player.global_position = at
		_player.velocity = Vector3.ZERO


## La rampa dal bordo al fondo: a ogni mezzo metro c'è terra sotto i piedi e non c'è mai
## un gradino più alto di quanto un personaggio salga da solo.
func _check_ramp() -> void:
	var space := _arena.get_world_3d().direct_space_state
	var last := INF
	var worst := 0.0
	var holes := 0
	var z := _half + _ramp + 2.0
	while z >= _half - 2.0:
		var from := _arena.to_global(Vector3(0.0, 3.0, z))
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 12.0)
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			holes += 1
		else:
			var y: float = (hit["position"] as Vector3).y
			if last != INF:
				worst = maxf(worst, absf(y - last))
			last = y
		z -= 0.5
	_check(holes == 0, "sotto la rampa c'è sempre terra")
	_check(worst < 0.3, "la rampa non ha gradini (il salto più alto è %.2f m)" % worst)
	_check(absf(last - (_arena.global_position.y - _depth)) < 0.05, "e arriva al fondo")


func _kill_one() -> void:
	var up := _standing()
	if not up.is_empty():
		up[0].call(&"take_hit", 9999.0, up[0].global_position + Vector3.UP, Vector3.FORWARD, &"katana", &"player")


func _kill_all() -> void:
	for z: CharacterBody3D in _standing():
		z.call(&"take_hit", 9999.0, z.global_position + Vector3.UP, Vector3.FORWARD, &"katana", &"player")


func _standing() -> Array:
	return _arena.call(&"standing")


func _inside(point: Vector3) -> bool:
	return _arena.call(&"is_inside", point)


func _lever() -> Node:
	return _arena.get(&"lever")


func _money_now() -> int:
	return (_player.get(&"agent") as AgentState).money


func _place(local: Vector3) -> void:
	_player.global_position = _arena.to_global(local)
	_player.velocity = Vector3.ZERO


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok" if ok else "NO", what])
	if not ok:
		_problems.append(what)


func _no(what: String) -> void:
	_check(false, what)


func _finish() -> bool:
	print("=== Arena degli zombie: %s" % ("tutto a posto" if _problems.is_empty() else "%d problemi" % _problems.size()))
	quit(0 if _problems.is_empty() else 1)
	return true
