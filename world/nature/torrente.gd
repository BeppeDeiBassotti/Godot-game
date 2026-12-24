class_name StreamWater
extends Node3D
## Il pelo dell'acqua del torrente: legge data/terreno/torrente.json (tools/modelli/fiume.py)
## e costruisce l'acqua che scorre, a pezzi, al posto della striscia azzurra di terreno.glb
## (che resta solo per vedere il torrente nell'editor). Solo vista: letto, sponde e massi con
## la loro collisione stanno in terreno.glb. Lo mette nella scena NatureStyle.

const WATER_SHADER := preload("res://world/nature/torrente.gdshader")
## Righe di dati per pezzo (una riga ogni 1,25 m).
const ROWS_PER_PIECE := 48
## Il rumore dell'acqua sta nel punto del torrente più vicino a chi ascolta.
const SOUND := &"amb_fiume"
const SOUND_DB := -8.0
const SOUND_RANGE := 32.0
const SOUND_EVERY := 0.3

var _course := PackedVector3Array()
var _source: Node3D
var _sound_wait := 0.0


func _ready() -> void:
	var rows := StreamSurface.rows()
	if rows.is_empty():
		push_error("StreamWater: non riesco a leggere %s" % StreamSurface.DATA)
		return
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	var first := 0
	while first < rows.size() - 1:
		var last := mini(first + ROWS_PER_PIECE, rows.size() - 1)
		var mi := MeshInstance3D.new()
		mi.name = "Acqua%d" % floori(float(first) / ROWS_PER_PIECE)
		mi.mesh = StreamSurface.piece(rows, first, last)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		first = last
	_course = StreamSurface.course(rows)
	_source = Node3D.new()
	_source.name = "Rumore"
	add_child(_source)
	Audio.attach_loop(_source, SOUND, SOUND_DB, SOUND_RANGE)


func _process(delta: float) -> void:
	_sound_wait -= delta
	var camera := get_viewport().get_camera_3d()
	if _sound_wait > 0.0 or camera == null or _course.is_empty():
		return
	_sound_wait = SOUND_EVERY
	_source.global_position = StreamSurface.nearest(_course, camera.global_position)
