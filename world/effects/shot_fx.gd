class_name ShotFx
extends RefCounted
## Tutto quello che si vede e si sente quando un abitante spara (l'appuntato per ora, poi
## gli altri con un'arma): lampo alla bocca della canna con un attimo di luce, un po' di
## fumo, il bossolo che salta, il suono dalla sua parte, la scia del proiettile più visibile
## di quella del giocatore (chi la subisce deve vederla arrivare) e, se il proiettile passa
## vicino al giocatore, il fischio e l'indicatore di direzione (ui/shot_hud.gd).
## Solo effetti: i colpi veri passano da take_hit e WorldState.report_shot (R6).

const TRACER_WIDTH := 0.035
const TRACER_LIFE := 0.09
const TRACER_COLOR := Color(1.0, 0.85, 0.4)


## Chi ha sparato, dal punto `origin` verso `dir`, e il proiettile è arrivato in `end`.
## `hit_player` = ha preso il giocatore: ci pensano già colpo e indicatore del danno.
static func npc_fire(scene: Node, origin: Vector3, dir: Vector3, end: Vector3, item_id: StringName, hit_player := false) -> void:
	if scene == null or not scene.is_inside_tree():
		return
	var muzzle := origin + dir * 0.45
	PixelFx.burst(scene, muzzle, dir, &"lampo", false, 2.5)
	PixelFx.burst(scene, muzzle, dir + Vector3.UP * 0.4, &"fumo", false, 0.3)
	PixelFx.burst(scene, origin, dir.cross(Vector3.UP).normalized() + Vector3.UP, &"bossolo")
	_light(scene, muzzle)
	PixelFx.tracer(scene, muzzle, end, TRACER_WIDTH, TRACER_LIFE, TRACER_COLOR)
	var sound := StringName("sparo_" + String(item_id))
	Audio.play_at(sound if Audio.has_sound(sound) else &"sparo_pistola", origin, 2.0, 300.0, 0.04)
	if not hit_player:
		var hud := scene.get_tree().get_first_node_in_group(&"shot_hud")
		if hud != null:
			hud.shot_passed(origin, end)


## Un attimo di luce calda attorno alla canna: si vede anche di notte e sulle pareti vicine.
static func _light(scene: Node, at: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.4)
	light.light_energy = 3.0
	light.omni_range = 9.0
	light.shadow_enabled = false
	scene.add_child(light)
	light.global_position = at
	scene.get_tree().create_timer(0.06).timeout.connect(light.queue_free)
