class_name CellNotchWall
extends StaticBody3D
## Il muro di fondo della cella, accanto alla finestrella: il passatempo del carcerato.
## Col tasto E si incide una tacca e passa un'ora (WorldState.skipping, come far passare
## il tempo dal menu: il paese vive l'ora fuori scena). Le tacche restano sul muro, a
## gruppi di cinque, e si contano (WorldState.fixtures, salvate con i mobili); a ogni
## tacca un pensiero (CellBars.thought), e la prima fa notare le sbarre arrugginite.
## Messo da tools/modelli/genera_paese.py dai `mobili` della caserma: l'origine è in
## basso al centro del pezzo di muro, X lungo il muro, +Z verso la cella.

const NOTCHES_ID := &"tacche_cella"

@export var display_name := "Muro della cella"
@export var place_id: StringName = &"caserma"

var _marks: Node3D
var _drawn := -1
var _ink: StandardMaterial3D
var _size := Vector3(0.8, 0.7, 0.08)


func _ready() -> void:
	var shape := get_node_or_null(^"Forma") as CollisionShape3D
	if shape != null and shape.shape is BoxShape3D:
		_size = (shape.shape as BoxShape3D).size
	_ink = StandardMaterial3D.new()
	_ink.albedo_color = Color(0.32, 0.29, 0.26)
	_ink.roughness = 1.0
	_marks = Node3D.new()
	add_child(_marks)
	var world := get_node_or_null(^"/root/WorldState")
	if world != null and world.has_signal(&"loaded"):
		world.connect(&"loaded", _redraw)
	_redraw()


func _count() -> int:
	return int(WorldState.fixtures.level(NOTCHES_ID))


func interaction_hint() -> String:
	return "E: incidi una tacca sul muro (passa un'ora)"


func interact(by: Node) -> void:
	var agent: AgentState = by.get(&"agent") if by != null else null
	if agent == null or agent.id != AgentState.PLAYER_ID:
		return
	var n := _count() + 1
	WorldState.fixtures.set_level(NOTCHES_ID, float(n))
	_redraw()
	Audio.play_at(&"intaglio", global_position + Vector3.UP * _size.y * 0.5, -8.0)
	var now: float = GameClock.time.total_hours
	WorldState.skipping.skip_to(now + CellBars.HOURS_PER_NOTCH)
	UsableFixture._toast(by, "%s %s Sono le %s." % [CellBars.thought(n), CellBars.notches_text(n), Agenda.clock(GameClock.time.total_hours)])


## Le tacche a gruppi di cinque: quattro dritte e la quinta di traverso. Volumi pieni,
## appena in rilievo sull'intonaco (incise col bordo di una moneta, si vedono scure).
func _redraw() -> void:
	var n := mini(_count(), CellBars.MAX_DRAWN_NOTCHES)
	if n == _drawn:
		return
	_drawn = n
	for c in _marks.get_children():
		c.queue_free()
	var per_row := 4
	var z := -_size.z * 0.5 + 0.004
	for k in n:
		@warning_ignore("integer_division")
		var group := k / 5
		var i := k % 5
		var col := group % per_row
		@warning_ignore("integer_division")
		var row := group / per_row
		var x0 := -_size.x * 0.5 + 0.08 + col * (_size.x - 0.12) / per_row
		var y := _size.y - 0.1 - row * 0.16
		var mesh := BoxMesh.new()
		var mi := MeshInstance3D.new()
		mi.material_override = _ink
		mi.mesh = mesh
		if i < 4:
			mesh.size = Vector3(0.012, 0.11, 0.008)
			mi.position = Vector3(x0 + i * 0.03, y, z)
		else:
			mesh.size = Vector3(0.012, 0.15, 0.008)
			mi.position = Vector3(x0 + 0.045, y, z + 0.004)
			mi.rotation.z = -1.0
		_marks.add_child(mi)
