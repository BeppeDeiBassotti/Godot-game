extends DirectionalLight3D
## Ruota il sole in base all'ora di GameClock: mezzogiorno in alto, mezzanotte sotto.

@export var day_energy := 0.9
@export var night_energy := 0.05


func _process(_delta: float) -> void:
	var h := GameClock.time.hour()
	# 6:00 alba (orizzonte est), 12:00 zenit, 18:00 tramonto.
	var angle := (h - 6.0) / 24.0 * TAU
	rotation = Vector3(-angle, deg_to_rad(-30.0), 0.0)
	var height := sin(angle)
	light_energy = lerpf(night_energy, day_energy, clampf(height * 2.0, 0.0, 1.0))
