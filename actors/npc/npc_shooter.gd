class_name NpcShooter
extends RefCounted
## Quello che hanno in comune gli abitanti che sparano: l'appuntato (NpcGun) e chi tiene
## un'arma in casa (NpcHomeGun). Puntare, guardare se c'è un muro in mezzo, tirare. I colpi
## passano dalla porta unica take_hit e lo sparo da WorldState.report_shot (R6).

## Il punto che mira, sopra i piedi del bersaglio (metri): il petto.
const AIM_HEIGHT := 1.1

var _npc: Npc
var _target: Node3D


func _init(npc: Npc) -> void:
	_npc = npc


## Arma puntata a braccia tese quando è fermo a distanza di tiro; in cammino la tiene giù.
func _aim(standing: bool) -> void:
	var model := _npc.model
	if model == null:
		return
	if not standing:
		if model.current_action() == &"mirare_arma":
			model.stop_action()
		return
	if not model.is_playing_action():
		model.play_action(&"mirare_arma")


## Niente muri tra i suoi occhi e `point`.
func _clear_line(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_npc.head_position(), point)
	var exclude: Array[RID] = [_npc.get_rid()]
	if _target is CollisionObject3D:
		exclude.append((_target as CollisionObject3D).get_rid())
	query.exclude = exclude
	return _npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Un colpo verso `aim`, con questa dispersione (gradi). Falso se non è partito (ricarica, o finiti).
func _shoot(gun: ItemInstance, weapon: WeaponData, fs: FirearmState, aim: Vector3, spread: float) -> bool:
	if fs.magazine <= 0:
		fs.start_reload()
		return false
	var origin := _npc.head_position() - Vector3.UP * 0.15
	var forward := (aim - origin).normalized()
	var basis := Basis.looking_at(forward, Vector3.UP)
	var dirs := fs.fire(WorldState.rng, spread * _npc.agent.condition.wounds.aim_factor())
	if dirs.is_empty():
		return false
	var scene := _npc.get_tree().current_scene
	if _npc.model != null:
		_npc.model.play_action(&"sparare")  # il rinculo: poi torna a mirare da solo
	for d in dirs:
		var dir := (basis * d).normalized()
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * weapon.range_m)
		query.exclude = [_npc.get_rid()] as Array[RID]
		var hit := _npc.get_world_3d().direct_space_state.intersect_ray(query)
		var end := origin + dir * minf(weapon.range_m, 80.0)
		var on_player := false
		if not hit.is_empty():
			end = hit.position
			var target: Node = hit.collider
			on_player = target.is_in_group(&"player")
			if target.has_method(&"take_hit"):
				target.take_hit(weapon.damage, hit.position, dir, gun.definition.id, _npc.mind.npc_id)
				var blood: Variant = target.get(&"blood_fx")
				PixelFx.burst(scene, hit.position, -dir, blood if blood is StringName else &"sangue")
			else:
				PixelFx.burst(scene, hit.position, hit.normal, &"polvere")
		ShotFx.npc_fire(scene, origin, dir, end, gun.definition.id, on_player)
	WorldState.report_shot(_npc.mind.npc_id, origin, weapon.noise_radius, false)
	return true
