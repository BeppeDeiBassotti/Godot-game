class_name CorpseDrag
extends RefCounted
## Trascinare un cadavere: E tenuto premuto su un morto lo prende per le spalle, il
## giocatore cammina piano e il fantoccio (Ragdoll) viene dietro. E o G lo lascia.
## Il corpo segue il bacino del fantoccio, quindi dove lo lasci lo trovano gli altri
## (WorldState.corpses) e lo ritrova il salvataggio.

## Quanto più piano si cammina trascinando un corpo.
const SLOW := 0.55
## Dove si tiene: avanti (m) e all'altezza delle mani basse.
const AHEAD := 1.0
const HEIGHT := 0.55
## Oltre questa distanza (incastrato) si perde la presa.
const LOSE_DISTANCE := 3.0

var _body: Character
var target: Character


func _init(body: Character) -> void:
	_body = body


func is_dragging() -> bool:
	return target != null and is_instance_valid(target) and target.ragdoll != null


func start(corpse: Character) -> void:
	if corpse == null or corpse.ragdoll == null or _body.is_grabbing():
		return
	target = corpse
	_body.drag_slow = SLOW


func stop() -> void:
	target = null
	_body.drag_slow = 1.0


func tick() -> void:
	if target == null:
		return
	if not is_dragging() or _body.global_position.distance_to(target.ragdoll.hips_position()) > LOSE_DISTANCE:
		stop()
		return
	var fwd := -_body.global_basis.z
	fwd.y = 0.0
	target.ragdoll.pull(_body.global_position + fwd.normalized() * AHEAD + Vector3.UP * HEIGHT)
