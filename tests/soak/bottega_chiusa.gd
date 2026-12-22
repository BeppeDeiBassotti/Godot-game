extends SceneTree
## Prova breve (22/12/2026): Aldo va a pranzo all'osteria ma la trova chiusa a chiave. Deve
## aspettare un momento davanti alla porta e poi rinunciare e fare altro: prima restava lì
## fuori anche un'ora e mezza di gioco, perché la mente non sapeva della porta. Uso:
##   godot --headless --fixed-fps 30 --path . --script res://tests/soak/bottega_chiusa.gd

const WHO := &"aldo"
const SHOP := &"osteria"
const ACTION := &"pranzo_osteria"
const SETTLE_FRAMES := 90
const PHYSICS_FPS := 60.0
const RUN_FRAMES := 60 * 40   # 40 secondi di fisica, 16 minuti di gioco

var _frame := 0
var _t := 0
var _ws: Node
var _npc: CharacterBody3D
var _mind: NpcMind
var _waited_at := -1


func _initialize() -> void:
	root.get_node(^"GameClock").time = GameTime.starting_at(2, 15.0)
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	var region := get_first_node_in_group(&"navigazione")
	if region == null or not bool(region.get(&"baked")):
		return false
	_frame += 1
	if _frame < SETTLE_FRAMES:
		return false
	if _ws == null:
		return _set_up()
	_t += 1
	var going := _mind.current != null and _mind.current.id == ACTION
	if _waited_at < 0 and going and _npc.get(&"body_doing") == "aspetta alla porta":
		_waited_at = _t
		print("  %d s: aspetta davanti alla porta" % int(_t / PHYSICS_FPS))
	if _waited_at >= 0 and not going:
		print("  %d s: rinuncia e sceglie \"%s\"" % [int(_t / PHYSICS_FPS), _mind.current.id if _mind.current != null else &"-"])
		return _finish(true)
	if _t < RUN_FRAMES:
		return false
	print("  dopo %d s: ancora \"%s\", il corpo: \"%s\", in %s" % [int(_t / PHYSICS_FPS), _mind.current.id if _mind.current != null else &"-", _npc.get(&"body_doing"), _npc.global_position.snappedf(0.1)])
	return _finish(false)


## Aldo davanti all'osteria, deciso a pranzare lì, e la porta che gli si chiude in faccia.
func _set_up() -> bool:
	_ws = root.get_node(^"WorldState")
	_mind = _ws.minds[WHO]
	for n in get_nodes_in_group(&"npc"):
		if n.get(&"character_id") == WHO:
			_npc = n as CharacterBody3D
	# gli osti stanno fermi dove sono: se tornassero ad aprire, Aldo farebbe bene a entrare
	for n in get_nodes_in_group(&"npc"):
		if ShopRules.keepers(SHOP, _ws.minds).has(n.get(&"character_id")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var door: Node3D = null
	for n in get_nodes_in_group(&"porte"):
		if n.get(&"lock_id") == SHOP:
			door = n as Node3D
	var lunch: NpcAction = null
	for a in _mind.actions:
		if a.id == ACTION:
			lunch = a
	if _npc == null or door == null or lunch == null:
		print("FALLITO: manca %s, la porta di %s o l'azione %s" % [WHO, SHOP, ACTION])
		return _finish(false)
	door.call(&"close")
	_ws.shops[SHOP] = false
	_ws.locks.set_locked(SHOP, true)
	_npc.global_position = (door.call(&"outside_point", 6.0) as Vector3) + Vector3.UP * 0.2
	_mind._set_current(lunch, _ws.make_context())
	print("%s va a pranzo: %s aperta: %s" % [WHO, SHOP, _ws.is_shop_open(SHOP)])
	return false


func _finish(ok: bool) -> bool:
	print("=== Bottega chiusa: %s ===" % ("tutto a posto" if ok else "FALLITO"))
	quit(0 if ok else 1)
	return true
