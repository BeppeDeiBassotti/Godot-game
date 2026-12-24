extends OmniLight3D
## La luce di un lampione della piazza: si accende al crepuscolo e si spegne all'alba,
## con una piccola dissolvenza. Messa da tools/modelli/genera_paese.py.
## Segue la stessa idea del sole (world/day_night.gd): di notte la luce diegetica
## (finestre, lampioni) è la protagonista (vedi docs/STILE.md).

## Energia a piena accensione.
const FULL_ENERGY := 3.0
## Ore di gioco (0..24) in cui è spenta del tutto / accesa del tutto.
const OFF_FROM_HOUR := 7.0
const OFF_UNTIL_HOUR := 17.5
const FADE_HOURS := 1.0


## La fiamma dentro la lanterna: un po' più grande dei vetri del modello, che da soli non
## brillano (la luce nasce dentro di loro). Misure di arredo_piazza.lampione().
var _flame: MeshInstance3D
var _flame_material: StandardMaterial3D


func _ready() -> void:
	add_to_group(&"lampioni")
	var glass := CylinderMesh.new()
	glass.bottom_radius = 0.105
	glass.top_radius = 0.139
	glass.height = 0.158
	glass.radial_segments = 6
	glass.rings = 1
	_flame_material = StandardMaterial3D.new()
	_flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.material = _flame_material
	_flame = MeshInstance3D.new()
	_flame.mesh = glass
	_flame.position = Vector3(0.0, 0.08, 0.0)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)


func _process(_delta: float) -> void:
	var h := GameClock.time.hour()
	var k := 0.0
	if h < OFF_FROM_HOUR - FADE_HOURS or h > OFF_UNTIL_HOUR + FADE_HOURS:
		k = 1.0
	elif h < OFF_FROM_HOUR:
		k = (OFF_FROM_HOUR - h) / FADE_HOURS
	elif h > OFF_UNTIL_HOUR:
		k = (h - OFF_UNTIL_HOUR) / FADE_HOURS
	light_energy = FULL_ENERGY * k
	visible = k > 0.01
	_flame_material.albedo_color = Color(1.0, 0.76, 0.42) * (0.6 + 1.6 * k)
