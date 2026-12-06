class_name CharacterClimb
extends RefCounted
## Il gesto di arrampicarsi su una corda (per ora quella del campanile, world/corda_campana.gd).
## Tolto da character.gd per tenerlo leggibile: il corpo lo espone con start_climb(),
## stop_climb(), is_climbing(). Il cervello dice solo su o giù (Character.climb_input).
## Appeso alla corda il corpo non cade e non cammina: va su e giù lungo di lei; in cima
## entra nella cella, in fondo si stacca da solo.

## Metri al secondo su per la corda (giù un po' più svelti).
const SPEED_UP := 1.6
const SPEED_DOWN := 2.4
## Secondi per aggrapparsi o per passare dalla corda alla cella.
const MOVE_SECONDS := 0.45

var _body: Character
## La corda (BellRope) a cui è appeso; null = non sta arrampicando.
var rope: BellRope
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := -1.0
var _release_after := false


func _init(body: Character) -> void:
	_body = body


func is_active() -> bool:
	return rope != null and is_instance_valid(rope)


## Si aggrappa a `r`: da sotto all'altezza dei piedi, dalla cella in cima.
func start(r: BellRope) -> void:
	rope = r
	_body.velocity = Vector3.ZERO
	_body.rotation.y = r.facing_yaw()
	var y := r.top_y if r.is_up_here(_body.global_position) else clampf(r.to_local(_body.global_position).y, r.bottom_y(), r.top_y)
	_glide(r.hang_point(y), false)


func stop() -> void:
	rope = null
	_t = -1.0


func tick(delta: float) -> void:
	_body.velocity = Vector3.ZERO
	if _t >= 0.0:
		_t = minf(_t + delta / MOVE_SECONDS, 1.0)
		_body.global_position = _from.lerp(_to, _t)
		if _t >= 1.0:
			_t = -1.0
			if _release_after:
				stop()
		return
	var y := rope.to_local(_body.global_position).y
	var dir := clampf(_body.climb_input, -1.0, 1.0)
	y += dir * (SPEED_UP if dir > 0.0 else SPEED_DOWN) * delta
	var bottom := rope.bottom_y()
	y = clampf(y, bottom, rope.top_y)
	_body.global_position = rope.hang_point(y)
	if dir > 0.0 and y >= rope.top_y:
		_glide(rope.landing_point(), true)  # in cima: dentro la cella
	elif dir < 0.0 and y <= bottom + 0.01:
		stop()  # coi piedi per terra


func _glide(to: Vector3, release_after: bool) -> void:
	_from = _body.global_position
	_to = to
	_t = 0.0
	_release_after = release_after
