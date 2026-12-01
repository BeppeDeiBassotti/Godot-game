class_name NpcRescue
extends RefCounted
## Come un NPC soccorre un moribondo (scheda 2, C4): chi va la sceglie
## Mortality.rescuer_for() in sim/ (mind.rescuing); qui il corpo corre da lui
## chiamandolo, si china e fa Character.rescue(), la stessa azione del giocatore.
## Tolto da npc.gd come NpcApproach e NpcFight: qui non si decide niente.

## Da qui si china e comincia a soccorrere.
const REACH := 1.3

var _npc: Npc
var _target: Character
var _called := false


func _init(npc: Npc) -> void:
	_npc = npc


## Una passata: true se sta andando a soccorrere qualcuno (o lo sta già facendo).
func update(delta: float) -> bool:
	var id := _npc.mind.rescuing
	if id == &"":
		_target = null
		_called = false
		return false
	if _target == null or not is_instance_valid(_target) or _target.character_id != id:
		_target = _body_of(id)
		_called = false
	if _target == null or not _target.is_dying():
		_npc.mind.rescuing = &""  # già soccorso da altri, o morto
		return false
	if _npc.is_busy():
		return true  # è chino su di lui
	var to := _target.global_position - _npc.global_position
	to.y = 0.0
	if not _called:
		_called = true
		_npc.say_line(_npc.line_for(&"soccorso_corre", Mortality.LINES[&"soccorso_corre"]))
	if to.length() > REACH:
		_npc.move_input = _npc.steer_to(_target.global_position)
		_npc.wants_sprint = to.length() > 3.0
		return true
	_npc.face(_target.global_position, delta)
	if _npc.rescue(_target):
		_npc.say_line(_npc.line_for(&"soccorso_fatto", Mortality.LINES[&"soccorso_fatto"]))
	return true


func _body_of(id: StringName) -> Character:
	for c in _npc.get_tree().get_nodes_in_group(&"character"):
		if c is Character and (c as Character).character_id == id:
			return c as Character
	return null
