class_name CellBarsNode
extends StaticBody3D
## Le sbarre della finestrella della cella (caserma). Col tasto E il giocatore le forza
## a strattoni (CellBars: a mani nude tanti, con un attrezzo in mano pochi); ogni
## strattone fa rumore e, se l'appuntato è sveglio in caserma, se ne accorge
## (WorldLaw.bars_forced). Divelte, E scavalca la finestrella: chi era in cella è evaso
## (WorldLaw.broke_out). Lo stato sta in WorldState.fixtures (si salva con i mobili);
## l'appuntato le rimette a posto al prossimo arresto (WorldLaw._shut_cell).
## Messo da tools/modelli/genera_paese.py dai `mobili` della caserma: l'origine è in
## basso al centro del buco, X lungo il muro, Z attraverso il muro.

## Distanza dal muro a cui si atterra dall'altra parte.
const LAND_DISTANCE := 0.8
## Lo strato che ferma chi cammina (le sbarre intere chiudono il buco).
const SOLID_LAYER := 1

@export var display_name := "Sbarre"
@export var place_id: StringName = &"caserma"

## Le sbarre verticali (le tre in mezzo saltano quando cedono) e la traversa di sotto.
var _middle: Array[MeshInstance3D] = []
var _bottom: MeshInstance3D
var _shown_level := -1.0
var _last_tug := -10.0
var _size := Vector3(0.8, 0.85, 0.35)


func _ready() -> void:
	var shape := get_node_or_null(^"Forma") as CollisionShape3D
	if shape != null and shape.shape is BoxShape3D:
		_size = (shape.shape as BoxShape3D).size
	_build()
	var world := get_node_or_null(^"/root/WorldState")
	if world != null and world.has_signal(&"loaded"):
		world.connect(&"loaded", _refresh)
	_refresh()


func _level() -> float:
	return WorldState.fixtures.level(WorldLaw.BARS_ID)


func interaction_hint() -> String:
	return CellBars.hint(_level(), _held_name())


func interact(by: Node) -> void:
	var agent: AgentState = by.get(&"agent") if by != null else null
	if agent == null or agent.id != AgentState.PLAYER_ID:
		return
	var level := _level()
	if CellBars.is_broken(level):
		_climb_through(by)
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_tug < CellBars.TUG_COOLDOWN:
		return
	_last_tug = now
	var item := agent.equipped_in(AgentState.SLOT_MAIN)
	var item_id: StringName = item.item_id if item != null else &""
	level = CellBars.after_tug(level, item_id)
	WorldState.fixtures.set_level(WorldLaw.BARS_ID, level)
	var pos := global_position + Vector3.UP * _size.y * 0.5
	var sound: StringName = &"scasso" if item_id == &"" else &"colpo"
	Audio.play_at(sound, pos, -4.0)
	WorldState.policing.bars_forced(AgentState.PLAYER_ID, pos)
	_refresh()
	if CellBars.is_broken(level):
		UsableFixture._toast(by, "Le sbarre cedono e cadono di lato. La finestrella è libera: E per scavalcarla.")
	elif level >= CellBars.LOOSE and level - CellBars.tug_strength(item_id) < CellBars.LOOSE:
		UsableFixture._toast(by, "Le sbarre cominciano a ballare. Ancora qualche strattone.")
	elif item_id == &"" and level <= CellBars.BARE_HANDS + 0.001:
		UsableFixture._toast(by, "Tiri le sbarre: si muovono appena. Con un attrezzo in mano andrebbe meglio.")


## Dall'altra parte della finestrella, appoggiato al pavimento (o al prato).
func _climb_through(by: Node) -> void:
	var b := by as Node3D
	if b == null:
		return
	var center := global_transform * Vector3(0.0, _size.y * 0.5, 0.0)
	var normal := global_transform.basis.z.normalized()
	var to_body := b.global_position - center
	to_body.y = 0.0
	var side := 1.0 if to_body.dot(normal) >= 0.0 else -1.0
	var target := center - normal * side * (LAND_DISTANCE + _size.z * 0.5)
	var floor_y := _floor_below(target)
	if is_nan(floor_y):
		UsableFixture._toast(by, "Dall'altra parte non c'è dove mettere i piedi.")
		return
	b.global_position = Vector3(target.x, floor_y + 0.05, target.z)
	if b is CharacterBody3D:
		(b as CharacterBody3D).velocity = Vector3.ZERO
	Audio.play_at(&"atterraggio", b.global_position, -6.0)
	WorldState.policing.broke_out(AgentState.PLAYER_ID)


func _floor_below(p: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 4.0)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return (hit.position as Vector3).y if hit else NAN


## Il nome dell'attrezzo in mano, se serve a forzare ("" a mani nude o con altro).
func _held_name() -> String:
	var player := get_tree().get_first_node_in_group(&"player")
	var agent: AgentState = player.get(&"agent") if player != null else null
	var item := agent.equipped_in(AgentState.SLOT_MAIN) if agent != null else null
	if item == null or not CellBars.TOOLS.has(item.item_id):
		return ""
	return item.display_name.to_lower()


func _process(_delta: float) -> void:
	# l'appuntato le rimette a posto al prossimo arresto: se lo stato cambia, si vede
	if not is_equal_approx(_level(), _shown_level):
		_refresh()


## Sbarre intere: chiudono il buco. Ballano: le tre in mezzo storte. Divelte: via.
func _refresh() -> void:
	var level := _level()
	_shown_level = level
	var broken := CellBars.is_broken(level)
	collision_layer = 4 if broken else (4 | SOLID_LAYER)
	var tilt := clampf((level - CellBars.LOOSE) / (1.0 - CellBars.LOOSE), 0.0, 1.0) * 0.12 if level >= CellBars.LOOSE else 0.0
	for k in _middle.size():
		var bar := _middle[k]
		bar.visible = not broken
		bar.rotation = Vector3(tilt * (1.0 if k % 2 == 0 else -0.7), 0.0, tilt * (0.6 if k == 1 else -0.4))
	if _bottom != null:
		_bottom.visible = not broken


## Sbarre vere (volumi pieni, non piani): cinque verticali e due traverse, di ferro.
func _build() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.22, 0.21, 0.2)
	iron.roughness = 0.6
	iron.metallic = 0.4
	var w := _size.x
	var h := _size.y
	for k in 5:
		var x := -w * 0.4 + k * w * 0.2
		var bar := _box(Vector3(0.035, h, 0.035), Vector3(x, h * 0.5, 0.0), iron)
		if k >= 1 and k <= 3:
			_middle.append(bar)
	_box(Vector3(w, 0.05, 0.05), Vector3(0.0, h - 0.1, 0.0), iron)
	_bottom = _box(Vector3(w, 0.05, 0.05), Vector3(0.0, 0.12, 0.0), iron)
	# i due spezzoni che restano murati in basso quando le sbarre cedono
	for x: float in [-w * 0.2, w * 0.2]:
		_box(Vector3(0.035, 0.08, 0.035), Vector3(x, 0.04, 0.0), iron)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi
