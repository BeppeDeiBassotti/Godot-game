extends Node
## Foto della cella della caserma per la PR (non fa parte del gioco): la finestrella con
## le sbarre, la branda e il muro delle tacche da dentro, la finestrella da fuori, e le
## sbarre forzate e divelte.
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run. Esce da solo.
##   [autoload]
##   FotoCella="*res://tools/foto/foto_cella.gd"

const OUT := "user://foto_cella/"

var _frames := 0
var _cam: Camera3D
var _bars: Node3D
var _bed: Node3D
var _wall: Node3D
var _i := 0
## [nome del file, livello delle sbarre, tacche, dove sta la camera]
var _shots := [
	["dentro", 0.0, 0.0, "dentro"],
	["fuori", 0.0, 0.0, "fuori"],
	["tacche", 0.0, 13.0, "muro"],
	["ballano", 0.6, 13.0, "dentro"],
	["divelte", 1.0, 13.0, "dentro"],
	["divelte_fuori", 1.0, 13.0, "fuori"],
]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 12:
		var root := get_tree().root
		_bars = root.find_child("sbarre_caserma_1", true, false) as Node3D
		_bed = root.find_child("branda_caserma_2", true, false) as Node3D
		_wall = root.find_child("tacche_caserma_3", true, false) as Node3D
		_cam = Camera3D.new()
		_cam.fov = 70.0
		root.add_child(_cam)
		_cam.make_current()
		GameClock.time.total_hours = floorf(GameClock.time.total_hours / 24.0) * 24.0 + 11.0
	if _frames >= 16 and (_frames - 16) % 6 == 0:
		if _i > 0:
			var img := get_tree().root.get_viewport().get_texture().get_image()
			img.save_png(OUT + _shots[_i - 1][0] + ".png")
			print("foto: ", ProjectSettings.globalize_path(OUT + _shots[_i - 1][0] + ".png"))
		if _i >= _shots.size() or _bars == null:
			get_tree().quit()
			return
		var s: Array = _shots[_i]
		WorldState.fixtures.set_level(WorldLaw.BARS_ID, s[1])
		WorldState.fixtures.set_level(CellNotchWall.NOTCHES_ID, s[2])
		if _wall != null:
			_wall.call(&"_redraw")
		var n := _bars.global_basis.z.normalized()  # verso la cella
		var c := _bars.global_position + Vector3.UP * 0.45
		match s[3]:
			"dentro":
				var side := _bars.global_basis.x.normalized()
				_cam.global_position = c + n * 2.4 - side * 0.9 + Vector3.UP * 0.25
				_cam.look_at(c - side * 0.2 + Vector3.DOWN * 0.35)
			"fuori":
				_cam.global_position = c - n * 2.6 + Vector3.UP * 0.1
				_cam.look_at(c)
			"muro":
				_cam.global_position = _wall.global_position + n * 1.3 + Vector3.UP * 0.5
				_cam.look_at(_wall.global_position + Vector3.UP * 0.35)
		_i += 1
