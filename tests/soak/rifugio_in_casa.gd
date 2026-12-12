extends SceneTree
## Prova breve (scheda 24): un abitante terrorizzato torna a casa, sale fino al letto
## (non resta sulla porta) e la porta di casa resta chiusa a chiave.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/rifugio_in_casa.gd -- chi=ernesto

var who := &"ernesto"
var _body: CharacterBody3D
var _mind: NpcMind
var _ws: Node
var _start := -1.0
const HOURS := 1.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("chi="):
			who = StringName(arg.substr(4))
	root.get_node(^"GameClock").time = GameTime.starting_at(2, 15.0)
	change_scene_to_file("res://world/test_scene.tscn")


func _now() -> float:
	return root.get_node(^"GameClock").time.total_hours


func _physics_process(_delta: float) -> bool:
	if _body == null:
		for n in get_nodes_in_group(&"npc"):
			if n.get(&"character_id") == who:
				_body = n as CharacterBody3D
		if _body == null:
			return false
		_ws = root.get_node(^"WorldState")
		_mind = _ws.minds[who]
		_mind.agenda.entries.clear()
		Terror.terrify(_mind, 6.0, &"morto", _now())
		_start = _now()
		return false
	if _now() - _start < HOURS:
		return false
	var bed: Vector3 = _ws.place_position(StringName("letto_%s" % who), _body.global_position)
	var d := Vector2(bed.x - _body.global_position.x, bed.z - _body.global_position.z).length()
	var near_bed := d < 3.0 and absf(bed.y - _body.global_position.y) < 1.0
	var locked: bool = _ws.locks.is_locked(_mind.home_place)
	print("%s dopo %.1f h di terrore: az=%s meta=%s qui=%s  pos=%s  dal letto %.1f m  porta chiusa a chiave=%s" % [who, HOURS, _mind.current.id if _mind.current != null else &"-", _mind.current_target, _ws.npc_places.get(who, &"?"), _body.global_position.snappedf(0.1), d, locked])
	var ok: bool = _mind.current_target == _mind.home_place and near_bed and locked or (_mind.current_target != _mind.home_place and _ws.is_at_home(who) and locked)
	print("  %s" % ("ok: dentro, lontano dalla porta, chiuso a chiave" if ok else "NO"))
	quit(0 if ok else 1)
	return true
