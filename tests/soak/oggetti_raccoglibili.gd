extends SceneTree
## Ogni oggetto è raccoglibile (regola dell'utente): sulla scena vera, per ogni oggetto posato
## nel paese (scaffali, tavoli, banchi, armeria) controlla che
##  1. si possa guardare: da almeno un punto lì attorno il raggio lo tocca per primo
##     (non è chiuso dentro un muro o un mobile);
##  2. si prenda davvero: finisce nell'inventario, o se è ingombrante si afferra;
##  3. nessuno resti a mezz'aria: tolto il piatto in fondo alla pila, gli altri cadono;
##  4. le cose grosse (botti, balle, cataste) fermano chi cammina solo finché stanno al loro posto,
##     e gli sgabelli da lavoro sono sotto le loro postazioni.
## Meno di un minuto. Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/oggetti_raccoglibili.gd

const SEE_FROM := 1.1
const SAME_PILE := 0.5
const PER_FRAME := 12
## Pickup.ITEM_LAYER (qui la classe non si nomina: lo script si carica prima degli autoload).
const ITEM_LAYER := 4
## Oggetti posati nel paese: se il numero crolla, qualcuno li ha ridisegnati nei modelli.
const AT_LEAST := 600

var _f := 0
var _player: CharacterBody3D
var _items: Array[RigidBody3D] = []
var _i := 0
var _pile: Array[RigidBody3D] = []
var _pile_y := 0.0
var _picked := 0
var _grabbed := 0
var _problems: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f == 30:
		_look()
	elif _f == 31:
		_pull_the_bottom()
	elif _f == 75:
		_check_pile()
	elif _f > 75:
		var stop := mini(_i + PER_FRAME, _items.size())
		while _i < stop:
			_take(_items[_i])
			_i += 1
		if _i >= _items.size():
			return _finish()
	return false


func _problem(what: String) -> void:
	_problems.append(what)
	print("  NO  " + what)


func _look() -> void:
	print("=== Oggetti raccoglibili ===")
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for node in get_nodes_in_group(&"pickup"):
		var holder := node.get_parent().name
		if holder == &"Mobili" or holder == &"Oggetti":
			_items.append(node as RigidBody3D)
	for item in _items:
		if not _can_be_seen(item):
			_problem("%s non si riesce a guardare (chiuso in un muro o in un mobile?) in %s" % [item.name, item.global_position.snappedf(0.01)])
		if bool(item.get(&"solid")) != (item.collision_layer & 1 == 1):
			_problem("%s: ferma chi cammina o no? solid e strato non sono d'accordo" % item.name)
	for spot in get_nodes_in_group(&"postazioni"):
		if not spot.call(&"has_seat"):
			_problem("%s: manca lo sgabello" % spot.name)
	if _items.size() < AT_LEAST:
		_problem("solo %d oggetti posati nel paese (almeno %d)" % [_items.size(), AT_LEAST])


func _can_be_seen(item: RigidBody3D) -> bool:
	var space := item.get_world_3d().direct_space_state
	var at: Vector3 = item.call(&"center")
	for up: float in [0.35, 0.9, 0.05, 2.0]:
		for k in 16:
			var a := k * TAU / 16.0
			var from := at + Vector3(cos(a), up, sin(a)).normalized() * SEE_FROM
			var inside := PhysicsPointQueryParameters3D.new()
			inside.position = from
			inside.collision_mask = 1
			if not space.intersect_point(inside, 1).is_empty():
				continue
			var query := PhysicsRayQueryParameters3D.create(from, at, 1 | ITEM_LAYER)
			query.exclude = [_player.get_rid()]
			var hit := space.intersect_ray(query).get("collider") as Node3D
			# davanti può esserci un altro oggetto della stessa pila: si prende prima quello
			if hit == item or hit != null and hit.is_in_group(&"pickup") and hit.global_position.distance_to(at) < SAME_PILE:
				return true
	return false


## Prende il piatto in fondo a una pila di tre, su una credenza.
func _pull_the_bottom() -> void:
	var plates := _items.filter(func(item: RigidBody3D) -> bool: return item.get(&"item_id") == &"piatto")
	for base: RigidBody3D in plates:
		# un piatto da solo su un tavolo non è una pila: servono tre vicini
		_pile.assign(plates.filter(func(p: RigidBody3D) -> bool:
			return p.global_position.distance_to(base.global_position) < 0.15))
		if _pile.size() >= 3:
			_pile.sort_custom(func(p: RigidBody3D, q: RigidBody3D) -> bool: return p.global_position.y < q.global_position.y)
			_pile.resize(3)
			break
	if _pile.size() < 3:
		_problem("non trovo la pila di piatti")
		return
	_pile_y = _pile[2].global_position.y
	var home := _player.global_position
	_take(_pile[0])
	_player.global_position = home  # via di lì: il corpo del giocatore sposterebbe la pila
	_items.erase(_pile[0])


func _check_pile() -> void:
	if _pile.size() < 3:
		return
	var fell := _pile_y - _pile[2].global_position.y
	print("  tolto il piatto in fondo, quello in cima scende di %.3f m" % fell)
	if fell < 0.005 or fell > 0.2:
		_problem("la pila di piatti non si assesta (scende di %.3f m)" % fell)


func _take(item: RigidBody3D) -> void:
	if not is_instance_valid(item) or item.is_queued_for_deletion():
		return
	var def: ItemDefinition = item.get(&"definition")
	_player.global_position = item.global_position
	if not def.is_bulky():
		var bag: Inventory = _player.get(&"inventory")
		if not _player.call(&"pick_up", item) or bag.items.is_empty():
			_problem("%s non si raccoglie" % item.name)
		else:
			_picked += 1
		for thing: ItemInstance in bag.items.duplicate():
			Inventory.transfer(thing, bag, null, &"", 0.0)
	else:
		var why := String(_player.call(&"grab", item))
		if _player.call(&"grabbed") != item:
			_problem("%s non si afferra: %s" % [item.name, why])
		else:
			_grabbed += 1
			if item.collision_layer & 1 == 1:
				_problem("%s spostato ferma ancora chi cammina" % item.name)
			_player.call(&"release_grab")


func _finish() -> bool:
	print("  %d oggetti: %d raccolti, %d ingombranti afferrati" % [_items.size() + 1, _picked, _grabbed])
	print("  problemi: %d" % _problems.size())
	quit(0 if _problems.is_empty() else 1)
	return true
