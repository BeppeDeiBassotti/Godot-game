class_name AnimalAnim
extends RefCounted
## Le animazioni di un animale: fermo, passo, passo lento, corsa. Quelle che il modello non
## ha (bestie generate da codice, maiale, pecora) le fa AnimalGait. Da morto non c'è
## animazione: cade come un fantoccio (AnimalRagdoll).

const PREFIX := "Armature|"
## Sotto questa velocità (m/s) l'animale è fermo; sopra RUN corre.
const STILL := 0.15
const RUN := 2.2

var _player: AnimationPlayer
var _current := ""


## Vero se il passo è quello del modello (mucca, cavallo) e non di AnimalGait.
var native_walk := false


## Null se il modello non ha lo scheletro.
static func from_model(model: Node3D, walk_speed: float) -> AnimalAnim:
	if model == null:
		return null
	var found := model.find_children("*", "AnimationPlayer", true, false)
	var native := not found.is_empty() and (found[0] as AnimationPlayer).has_animation(PREFIX + "Walk")
	var p := AnimalGait.ensure_clips(model, walk_speed)
	if p == null or not p.has_animation(PREFIX + "Idle"):
		return null
	var a := AnimalAnim.new()
	a._player = p
	a.native_walk = native
	# negli FBX le animazioni arrivano senza ripetizione: tutte tranne la morte e il salto girano
	for n: String in ["Idle", "Walk", "WalkSlow", "Run"]:
		if p.has_animation(PREFIX + n):
			p.get_animation(PREFIX + n).loop_mode = Animation.LOOP_LINEAR
	a._play("Idle", 1.0)
	a._player.seek(randf() * a._player.current_animation_length)
	return a


## A ogni passo: sceglie l'animazione dalla velocità; `asleep` la rallenta.
func update(speed: float, walk_speed: float, asleep: bool) -> void:
	if asleep or speed < STILL:
		_play("Idle", 0.35 if asleep else 1.0)
	elif speed > RUN and _player.has_animation(PREFIX + "Run"):
		_play("Run", clampf(speed / 6.0, 0.6, 1.5))
	elif speed < walk_speed * 0.8 and _player.has_animation(PREFIX + "WalkSlow"):
		_play("WalkSlow", clampf(speed / maxf(walk_speed * 0.5, 0.1), 0.6, 1.4))
	else:
		_play("Walk", clampf(speed / maxf(walk_speed, 0.1), 0.6, 1.6))


## Come update() ma per chi è in sella: passo fino a una certa velocità, poi galoppo.
func update_ridden(speed: float) -> void:
	if speed < STILL:
		_play("Idle", 1.0)
	elif speed > 4.5 and _player.has_animation(PREFIX + "Run"):
		_play("Run", clampf(speed / 7.0, 0.9, 1.4))
	else:
		_play("Walk", clampf(speed / 2.4, 0.7, 1.6))


func _play(anim: String, speed: float) -> void:
	_player.speed_scale = speed
	if anim == _current:
		return
	_current = anim
	_player.play(PREFIX + anim, 0.25)
