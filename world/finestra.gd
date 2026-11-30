class_name HouseWindow
extends Door
## Finestra del piano terra che si apre e si scavalca: l'ingresso alternativo di ogni
## casa (oltre alla porta). Come la porta ha il cardine nell'origine e l'anta verso +X.
## - E sulla finestra chiusa: la apre (cigola: chi è vicino lo sente).
## - E sulla finestra aperta: chi preme la scavalca e si ritrova dall'altra parte.
##   Scavalcare fa rumore (WorldState.make_noise) e chi lo sente ricorda che qualcuno
##   è entrato o uscito dalla finestra di quella casa. Chi guarda lo vede (percezione).
## Generata da tools/modelli/genera_paese.py (nodo Porte, "finestra_<casa>").

## Raggio (m) in cui si sente aprire la finestra e scavalcarla.
const OPEN_NOISE_RADIUS := 6.0
const CLIMB_NOISE_RADIUS := 9.0
## Distanza dal muro a cui si atterra dall'altra parte.
const LAND_DISTANCE := 0.7

## La casa a cui appartiene (&"casa_rosa"): finisce nei ricordi di chi sente.
@export var place_id: StringName


func interaction_hint() -> String:
	return "E: scavalca la finestra" if is_open() else "E: apri la finestra"


func interact(by: Node) -> void:
	if not is_open():
		if try_open(by):
			_noise(OPEN_NOISE_RADIUS, &"finestra", &"opened_window", -5.0)
		return
	climb_through(by)


## Porta `body` dall'altra parte della finestra, appoggiato al pavimento.
func climb_through(body: Node) -> bool:
	var b := body as Node3D
	if b == null:
		return false
	var parent := get_parent() as Node3D
	var frame: Transform3D = parent.global_transform * Transform3D(_closed_basis, transform.origin)
	var center: Vector3 = frame * Vector3(_width / 2.0, _height / 2.0, 0.0)
	var normal: Vector3 = frame.basis.z.normalized()
	var to_body: Vector3 = b.global_position - center
	to_body.y = 0.0
	var side := 1.0 if to_body.dot(normal) >= 0.0 else -1.0
	var target: Vector3 = center - normal * side * LAND_DISTANCE
	var floor_y := _floor_below(target)
	if is_nan(floor_y):
		return false
	b.global_position = Vector3(target.x, floor_y + 0.05, target.z)
	if b is CharacterBody3D:
		(b as CharacterBody3D).velocity = Vector3.ZERO
	_noise(CLIMB_NOISE_RADIUS, &"scavalcare", &"climbed_window", -25.0)
	return true


func _floor_below(p: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 3.0)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	return (hit.position as Vector3).y if hit else NAN


## Un rumore sentito dagli NPC vicini: chi lo sente non sa chi è stato.
func _noise(radius: float, kind: StringName, verb: StringName, weight: float) -> void:
	var world := get_node_or_null(^"/root/WorldState")
	var bus := get_node_or_null(^"/root/RumorBus")
	if world == null or bus == null:
		return
	var fact: Memory = bus.make_fact(LockRules.SOMEONE, verb, door_id, place_id, weight)
	world.make_noise(_center_position() + Vector3.UP * 1.2, radius, kind, fact)
