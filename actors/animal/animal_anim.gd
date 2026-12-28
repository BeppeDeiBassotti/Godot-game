class_name AnimalAnim
extends RefCounted
## Le animazioni vere di un animale con lo scheletro (i modelli CC0 di Quaternius, vedi
## docs/CREDITI_MODELLI.md): fermo, passo, passo lento, corsa, morte. Gli animali generati
## da codice non ne hanno e restano al dondolio di Animal._animate().

const PREFIX := "Armature|"
## Sotto questa velocità (m/s) l'animale è fermo; sopra RUN corre.
const STILL := 0.15
const RUN := 2.2

var _player: AnimationPlayer
var _current := ""


## Null se il modello non ha un AnimationPlayer con almeno "Idle".
static func from_model(model: Node) -> AnimalAnim:
	if model == null:
		return null
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return null
	var p := found[0] as AnimationPlayer
	if not p.has_animation(PREFIX + "Idle"):
		return null
	var a := AnimalAnim.new()
	a._player = p
	# negli FBX le animazioni arrivano senza ripetizione: tutte tranne la morte e il salto girano
	for n: String in ["Idle", "Walk", "WalkSlow", "Run"]:
		if p.has_animation(PREFIX + n):
			p.get_animation(PREFIX + n).loop_mode = Animation.LOOP_LINEAR
	a._play("Idle", 1.0)
	a._player.seek(randf() * a._player.current_animation_length)
	return a


## Vero se sa camminare da solo (mucca, cavallo): allora niente dondolio finto.
func walks() -> bool:
	return _player.has_animation(PREFIX + "Walk")


## Vero se ha un'animazione per cadere morto.
func can_die() -> bool:
	return _player.has_animation(PREFIX + "Death")


## A ogni passo: sceglie l'animazione dalla velocità; `asleep` la rallenta.
func update(speed: float, walk_speed: float, asleep: bool) -> void:
	if _current == "Death":
		return
	if asleep or speed < STILL or not walks():
		_play("Idle", 0.35 if asleep else 1.0)
	elif speed > RUN and _player.has_animation(PREFIX + "Run"):
		_play("Run", clampf(speed / 6.0, 0.6, 1.5))
	elif speed < walk_speed * 0.8 and _player.has_animation(PREFIX + "WalkSlow"):
		_play("WalkSlow", clampf(speed / maxf(walk_speed * 0.5, 0.1), 0.6, 1.4))
	else:
		_play("Walk", clampf(speed / maxf(walk_speed, 0.1), 0.6, 1.6))


## Come update() ma per chi è in sella: passo fino a una certa velocità, poi galoppo.
func update_ridden(speed: float) -> void:
	if _current == "Death":
		return
	if speed < STILL or not walks():
		_play("Idle", 1.0)
	elif speed > 4.5 and _player.has_animation(PREFIX + "Run"):
		_play("Run", clampf(speed / 7.0, 0.9, 1.4))
	else:
		_play("Walk", clampf(speed / 2.4, 0.7, 1.6))


func die() -> void:
	_play("Death", 1.0)


func _play(anim: String, speed: float) -> void:
	_player.speed_scale = speed
	if anim == _current:
		return
	_current = anim
	_player.play(PREFIX + anim, 0.25)
