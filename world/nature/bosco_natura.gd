extends Node3D
## Sparge nel bosco e nei prati tanti punti dove nascono funghi, fiori e frutti
## (world/items/item_spawner.gd in modalità natura), in modo deterministico.
## Ogni punto sceglie da solo cosa far nascere in base a quota, alberi vicini,
## torrente, pascolo e mese (sim/nature/forage_logic.gd).

## Quanti punti in tutto.
@export var count := 220
## I punti stanno in un anello tra questi due raggi (metri dal centro del nodo).
@export var inner_radius := 35.0
@export var outer_radius := 260.0
## Oggetti al massimo per punto e raggio in cui li sparge.
@export var items_per_spot := 4
@export var spot_radius := 3.0
@export var respawn_hours := 18.0
## Dopo quanto marcisce un fungo non raccolto.
@export var lifetime_hours := 72.0
@export var random_seed := 2026
## Pendenza massima (gradi) su cui mettere un punto.
@export var max_slope_deg := 40.0

const SPAWNER := preload("res://world/items/item_spawner.gd")


func _ready() -> void:
	# il terreno deve essere già nel mondo fisico prima di lanciare i raggi
	await get_tree().physics_frame
	await get_tree().physics_frame
	build()


func build() -> void:
	for child in get_children():
		child.queue_free()
	var pool := NatureSpecies.all()
	if pool.is_empty():
		push_warning("BoscoNatura: nessuna specie in %s" % NatureSpecies.DIR)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 15:
		attempts += 1
		var r := sqrt(rng.randf_range(inner_radius * inner_radius, outer_radius * outer_radius))
		var a := rng.randf() * TAU
		var ground: Variant = _ground(Vector3(cos(a) * r, 0.0, sin(a) * r))
		if ground == null:
			continue
		var spot := Node3D.new()
		spot.set_script(SPAWNER)
		spot.name = "Punto%d" % placed
		spot.set("species_pool", pool)
		spot.set("count", items_per_spot)
		spot.set("radius", spot_radius)
		spot.set("respawn_hours", respawn_hours)
		spot.set("lifetime_hours", lifetime_hours)
		spot.position = ground
		add_child(spot)
		placed += 1


func _ground(pos: Vector3) -> Variant:
	var origin := global_transform * Vector3(pos.x, 2000.0, pos.z)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 4000.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	# solo sul terreno (il corpo statico del .glb sta sotto il nodo "Terreno"), non sulle strade
	var n := String(hit.collider.name)
	var parent := String(hit.collider.get_parent().name)
	if n.contains("Strade") or n.contains("Greto") or not (n.contains("Terreno") or parent.contains("Terreno")):
		return null
	if hit.normal.angle_to(Vector3.UP) > deg_to_rad(max_slope_deg):
		return null
	return global_transform.affine_inverse() * hit.position
