class_name NpcDread
extends RefCounted
## Come sta un NPC davanti a chi ha fatto una cosa grave (ha ammazzato qualcuno o una
## bestia sua): non gli parla più e, secondo il carattere (Offense.stance, deciso in
## sim/), gli si rivolta contro, resta impietrito a tremare o scappa. Dura finché il
## ricordo è vivo, non per le ore di un grado di ostilità. Tolto da npc.gd come NpcFight:
## qui non si decide niente.

## Ogni quanti secondi reali rilegge i ricordi (il conto costa).
const CHECK_SECONDS := 1.0
## Entro questi metri chi è aggressivo ti viene addosso; oltre, ti grida di stare lontano.
const ATTACK_DISTANCE := 4.5
const SHOUT_DISTANCE := 12.0
## Entro questi metri chi è terrorizzato si blocca e trema.
const FREEZE_DISTANCE := 8.0
## Quanto trema (m) e quanto in fretta (rad/s).
const SHAKE := 0.014
const SHAKE_SPEED := 46.0

var _npc: Npc
var _stance := Offense.Stance.NONE
var _check_left := 0.0
var _time := 0.0
var _shaking := false


func _init(npc: Npc) -> void:
	_npc = npc


## Come sta adesso davanti a `id` (riletto ogni CHECK_SECONDS).
func stance() -> Offense.Stance:
	return _stance


## Una passata: true se se ne occupa (il resto aspetta). `seen` = lo vede adesso.
func update(delta: float, player: Character, dist: float, seen: bool) -> bool:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_stance = Offense.stance(_npc.mind, player.character_id)
	var handled := false
	match _stance:
		Offense.Stance.AGGRESSIVE:
			if dist < ATTACK_DISTANCE and not player.is_knocked_out():
				handled = _npc.fight.update(delta, player, dist)
				_say()
			elif dist < SHOUT_DISTANCE and seen:
				_npc.face(player.global_position, delta)
				_say()
				handled = true
		Offense.Stance.TERRIFIED:
			if dist < FREEZE_DISTANCE and (seen or dist < 3.0):
				_npc.face(player.global_position, delta)
				_npc.activity = &""
				_shake(delta)
				_say()
				handled = true
		Offense.Stance.FLEES:
			if dist < NpcPlayerReaction.FLEE_DISTANCE and (seen or dist < 5.0):
				_npc.move_input = _npc.steer_to(_npc.flee_point(player.global_position - _npc.global_position))
				_npc.wants_sprint = true
				_say()
				handled = true
	if _shaking and (_stance != Offense.Stance.TERRIFIED or not handled):
		_still()
	return handled


## La battuta di chi non ti parla più (quando gli premi E, o mentre ti ha davanti).
func line() -> String:
	# sul momento: può chiederglielo prima della prima passata, o appena sveglio
	var player := _npc.get_tree().get_first_node_in_group(&"player") as Character
	if player != null:
		_stance = Offense.stance(_npc.mind, player.character_id)
	var situation := Offense.stance_situation(_stance)
	return _npc.line_for(situation, Offense.LINES[situation]) if situation != &"" else "..."


func _say() -> void:
	if _npc.voice.can_speak():
		_npc.say_line(line())
		_npc.voice.hush(1.6)


func _shake(delta: float) -> void:
	if _npc.model == null:
		return
	_time += delta
	_shaking = true
	_npc.model.position.x = sin(_time * SHAKE_SPEED) * SHAKE
	_npc.model.position.z = cos(_time * SHAKE_SPEED * 0.77) * SHAKE * 0.6


func _still() -> void:
	_shaking = false
	if _npc.model != null:
		_npc.model.position.x = 0.0
		_npc.model.position.z = 0.0
