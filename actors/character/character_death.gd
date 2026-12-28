class_name CharacterDeath
extends RefCounted
## Come cade un corpo che muore, tolto da character.gd per tenerlo leggibile: l'attimo
## della morte (un'animazione: testa all'indietro, in ginocchio…) e poi il fantoccio
## (Ragdoll) spinto nel punto colpito. Il corpo lo espone con begin_death(),
## start_ragdoll() e reset_ragdoll(); il fantoccio resta in Character.ragdoll.

var _body: Character
## L'attimo della morte prima del fantoccio (CharacterCombat._react → begin_death).
var _left := 0.0
var _bone := &""
var _kick := Vector3.ZERO


func _init(body: Character) -> void:
	_body = body


## Un fotogramma da morto: finché dura l'attimo della morte rallenta e cade nella posa,
## poi crea il fantoccio e il corpo segue il bacino (sta a terra sotto di lui), così
## chi lo cerca, lo mira o lo salva lo trova dov'è finito.
func tick(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		var v := _body.velocity
		v.x = move_toward(v.x, 0.0, _body.braking * delta)
		v.z = move_toward(v.z, 0.0, _body.braking * delta)
		v.y = maxf(v.y - _body.gravity * delta, -Character.MAX_FALL_SPEED)
		_body.velocity = v
		_body.move_and_slide()
		return
	if _body.ragdoll == null:
		start_ragdoll()
	if _body.ragdoll == null:
		return
	var hips := _body.ragdoll.hips_position()
	_body.global_position = Vector3(hips.x, hips.y - 0.15, hips.z)


func start_ragdoll() -> void:
	if _body.ragdoll != null or _body.model == null:
		return
	_body.collision.disabled = true  # la capsula non serve più: urtano i pezzi del fantoccio
	var doll := Ragdoll.new()
	doll.name = &"Fantoccio"
	_body.ragdoll = doll
	_body.add_child(doll)
	doll.build(_body.model, _body.velocity, _bone, _kick)
	_body.velocity = Vector3.ZERO
	_kick = Vector3.ZERO


## Comincia a morire: `anim` per la sua durata (&"" = subito fantoccio), poi il
## fantoccio con la spinta `kick` (m/s) sul pezzo `bone`.
func begin(anim: StringName, bone: StringName, kick: Vector3) -> void:
	_bone = bone
	_kick = kick
	_left = 0.0
	if anim != &"" and _body.model != null and _body.model.anim.has_animation(anim):
		_left = _body.model.play_action(anim)


## Toglie il fantoccio (il caricamento sposta il corpo): rinasce dov'è il corpo adesso.
func reset() -> void:
	if _body.ragdoll == null:
		return
	_body.ragdoll.queue_free()
	_body.ragdoll = null
	var anim := _body.model.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if anim != null:
		anim.active = true
	_body.model.update_locomotion(0.0, false, true, 0.0, false, &"a_terra", &"")
