class_name AnimalBrain
extends RefCounted
## Il cervello semplice di un animale: logica pura, il corpo
## (actors/animal/animal.gd) gli passa cosa vede e riceve un'intenzione.
## Stati: gironzola, fermo, dorme, scappa, segue il padrone, carica, morto.

enum Mode { IDLE, WANDER, SLEEP, FLEE, FOLLOW, CHARGE, DEAD }

var definition: AnimalDefinition
var mode: Mode = Mode.IDLE
## Dove vuole andare (spazio del mondo, y ignorata).
var target: Vector3 = Vector3.ZERO
var home: Vector3 = Vector3.ZERO
var health: float = 40.0
## Ore di gioco in cui resta arrabbiato dopo un colpo.
var angry_until: float = -1.0
var _idle_left: float = 0.0
## Per chi segue sempre il padrone (AnimalDefinition.follows_owner), li scrive il corpo
## prima di think(): il padrone dorme; dove aspettarlo se è in una casa privata (null =
## lo segue dov'è).
var owner_asleep := false
var owner_wait: Variant = null
## Il padrone è lontano: lo raggiunge di corsa.
var _far := false
## Oltre questi metri dal padrone corre invece di camminare.
const CATCH_UP := 12.0


static func create(def: AnimalDefinition, p_home: Vector3) -> AnimalBrain:
	var b := AnimalBrain.new()
	b.definition = def
	b.home = p_home
	b.target = p_home
	b.health = def.health
	return b


## Decide cosa fare. `threat` = posizione di chi gli fa paura più vicino (o null),
## `owner_pos` = posizione del padrone (o null), `pos` = dove si trova,
## `hour` = ora del giorno, `now` = ore di gioco totali, `dt` = secondi reali passati.
func think(pos: Vector3, threat: Variant, owner_pos: Variant, hour: float, now: float,
		dt: float, rng: RandomNumberGenerator) -> Mode:
	if mode == Mode.DEAD:
		return mode
	var def := definition
	if threat != null:
		var d := _flat(pos).distance_to(_flat(threat))
		if def.charges_when_hurt and now < angry_until and d < def.flee_distance * 2.0:
			mode = Mode.CHARGE
			target = threat
			return mode
		if def.flee_distance > 0.0 and d < def.flee_distance:
			mode = Mode.FLEE
			var away := _flat(pos) - _flat(threat)
			if away.length() < 0.01:
				away = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1))
			target = pos + away.normalized() * def.flee_distance * 1.5
			return mode
	if def.follows_owner and owner_pos != null:
		return _stay_with_owner(pos, owner_pos, dt, rng)
	if is_sleep_time(hour):
		mode = Mode.SLEEP
		return mode
	if owner_pos != null:
		var anchor: Vector3 = owner_pos
		if _flat(pos).distance_to(_flat(anchor)) > 3.0:
			mode = Mode.FOLLOW
			target = anchor
			return mode
	var center: Vector3 = owner_pos if owner_pos != null else home
	if mode == Mode.WANDER and _flat(pos).distance_to(_flat(target)) > 0.6:
		return mode
	if mode != Mode.IDLE:
		mode = Mode.IDLE
		_idle_left = rng.randf_range(2.0, 8.0)
	_idle_left -= dt
	if _idle_left <= 0.0:
		mode = Mode.WANDER
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.3, 1.0) * def.wander_radius
		target = center + Vector3(cos(a) * r, 0.0, sin(a) * r)
	return mode


## Chi segue sempre il padrone: se lui dorme dorme davanti a casa, se è in una casa
## privata lo aspetta fuori (`owner_wait`), altrimenti gli sta a pochi metri e intanto
## bruca lì intorno.
func _stay_with_owner(pos: Vector3, owner_pos: Vector3, dt: float, rng: RandomNumberGenerator) -> Mode:
	var def := definition
	_far = false
	if owner_asleep:
		if _flat(pos).distance_to(_flat(home)) > 1.5:
			mode = Mode.FOLLOW
			target = home
			_far = _flat(pos).distance_to(_flat(home)) > CATCH_UP
			return mode
		mode = Mode.SLEEP
		return mode
	var anchor: Vector3 = owner_wait if owner_wait != null else owner_pos
	var d := _flat(pos).distance_to(_flat(anchor))
	if d > def.follow_distance:
		mode = Mode.FOLLOW
		target = anchor
		_far = d > CATCH_UP
		return mode
	if mode == Mode.WANDER and _flat(pos).distance_to(_flat(target)) > 0.4:
		return mode
	if mode != Mode.IDLE:
		mode = Mode.IDLE
		_idle_left = rng.randf_range(2.0, 6.0)
	_idle_left -= dt
	if _idle_left <= 0.0:
		mode = Mode.WANDER
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.3, 1.0) * def.follow_distance * 0.6
		target = anchor + Vector3(cos(a) * r, 0.0, sin(a) * r)
	return mode


func is_sleep_time(hour: float) -> bool:
	var f := definition.sleep_from
	var t := definition.sleep_to
	if f == t:
		return false
	if f < t:
		return hour >= f and hour < t
	return hour >= f or hour < t


## Riceve un colpo. Restituisce vero se è morto.
func hurt(damage: float, now: float) -> bool:
	if mode == Mode.DEAD:
		return true
	health -= damage
	angry_until = now + 0.5
	if health <= 0.0:
		mode = Mode.DEAD
		return true
	return false


func speed() -> float:
	match mode:
		Mode.FLEE, Mode.CHARGE:
			return definition.run_speed
		Mode.FOLLOW:
			return definition.run_speed if _far else definition.walk_speed * 2.0
		Mode.WANDER:
			return definition.walk_speed
	return 0.0


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
