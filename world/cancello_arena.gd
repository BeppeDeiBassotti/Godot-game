class_name ArenaGate
extends StaticBody3D
## Il cancello in fondo alla rampa dell'arena (world/arena_zombie.gd): una saracinesca di
## tronchi appesa a un telaio. Giù chiude l'unica uscita, su sta sopra la testa di chi passa.
## Quando si chiude lo decide l'arena con `set_closed()`; qui ci sono solo la forma, il
## movimento e il rumore. L'origine è al centro del passaggio, sul fondo della fossa.

const BAR_RADIUS := 0.12
const BARS := 9
const THICK := 0.34
## Secondi per cadere e per risalire: cade di colpo, sale piano.
const FALL_SECONDS := 0.45
const RISE_SECONDS := 1.6
const WOOD := Color(0.36, 0.25, 0.15)
const IRON := Color(0.22, 0.22, 0.24)

## Larghezza del passaggio e profondità della fossa (le mette l'arena prima di aggiungerlo).
var width := 4.0
var depth := 3.2

var _closed := false
var _down := 0.0  # 0 = tutto su, 1 = a terra
var _grate: Node3D
var _shape: CollisionShape3D


func _ready() -> void:
	_build_frame()
	_build_grate()
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, depth + 1.0, THICK)
	_shape.shape = box
	_shape.position.y = (depth + 1.0) / 2.0
	_shape.disabled = true
	add_child(_shape)
	_place()


func is_closed() -> bool:
	return _closed


## Il passaggio si blocca subito, anche mentre la saracinesca sta ancora cadendo; quando
## risale si libera subito.
func set_closed(closed: bool) -> void:
	if closed == _closed:
		return
	_closed = closed
	_shape.set_deferred(&"disabled", not closed)
	if not closed:
		Audio.play_at(&"porta_apri", global_position, 4.0)


func _process(delta: float) -> void:
	var goal := 1.0 if _closed else 0.0
	if _down == goal:
		return
	_down = move_toward(_down, goal, delta / (FALL_SECONDS if _closed else RISE_SECONDS))
	_place()
	if _closed and _down == 1.0:
		Audio.play_at(&"porta_chiudi", global_position, 6.0)
		for x: float in [-1.0, 0.0, 1.0]:
			PixelFx.burst(self, to_global(Vector3(x * width * 0.35, 0.1, 0.0)), Vector3.UP, &"polvere", false, 2.0)


## Cade accelerando (il quadrato), sale a velocità costante.
func _place() -> void:
	var t := _down * _down if _closed else _down
	_grate.position.y = (1.0 - t) * (depth - 0.25)


## Due pali ai lati della rampa e l'architrave: la saracinesca alzata ci sta in mezzo.
func _build_frame() -> void:
	var top := depth * 2.0
	for sx: float in [-1.0, 1.0]:
		_bar(self, 0.2, depth + 0.3, Vector3(sx * (width / 2.0 + 0.2), depth + (depth + 0.3) / 2.0 - 0.1, 0.0), WOOD)
	var beam := _bar(self, 0.2, width + 1.2, Vector3(0.0, top + 0.1, 0.0), WOOD)
	beam.rotation.z = PI / 2.0


func _build_grate() -> void:
	_grate = Node3D.new()
	_grate.name = "Saracinesca"
	add_child(_grate)
	for i in BARS:
		var x := lerpf(-width / 2.0 + 0.16, width / 2.0 - 0.16, i / float(BARS - 1))
		_bar(_grate, BAR_RADIUS, depth - 0.05, Vector3(x, (depth - 0.05) / 2.0, 0.0), WOOD.lightened(0.05 * (i % 3)))
	for h: float in [0.14, 0.5, 0.86]:
		var m := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(width - 0.06, 0.16, THICK)
		m.mesh = mesh
		m.material_override = _paint(IRON)
		m.position.y = depth * h
		_grate.add_child(m)


func _bar(parent: Node3D, radius: float, length: float, at: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ArenaObstacles.log_mesh(length, radius)
	m.material_override = _paint(color)
	m.position = at
	parent.add_child(m)
	return m


static func _paint(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat
