class_name NpcLaw
extends RefCounted
## Il corpo e la legge (scheda 15), tolto da npc.gd come NpcReport: qui non si decide
## niente (lo decidono Justice e WorldLaw).
## - jailed(): un abitante in cella resta in cella (ci torna se il tempo salta).
## - update(): l'appuntato va dal colpevole che insegue (WorldState.law.pursuit),
##   camminando e poi correndo; da vicino gli grida "Alt!", arrivato lo multa o lo
##   porta in cella (WorldLaw.confront) e lo dice ad alta voce.

## Ogni quanti secondi reali ricontrolla dov'è il colpevole.
const CHECK_SECONDS := 1.0
## Fuori da questo raggio (metri, in piano) dal centro della cella ci viene riportato.
const CELL_RADIUS := 1.2

var _npc: Npc
var _target := Vector3.ZERO
var _has_target := false
var _check_left := 0.0
var _called := false
var _chasing: StringName = &""


func _init(npc: Npc) -> void:
	_npc = npc


## Vero se è in cella: il corpo sta lì, fermo (la mente intanto pensa per conto suo).
func jailed() -> bool:
	var book: LawBook = WorldState.law
	if not book.is_jailed(_npc.mind.npc_id):
		return false
	var cell := WorldState.policing.cell_position()
	var off := _npc.global_position - cell
	off.y = 0.0
	if off.length() > CELL_RADIUS or absf(_npc.global_position.y - cell.y) > PerceptionRules.FLOOR_GAP:
		_npc.global_position = cell
		_npc.velocity = Vector3.ZERO
		_npc.navigation.reset()
	WorldState.set_npc_place(_npc.mind.npc_id, Justice.CELL_PLACE)
	return true


## Una passata: true se sta inseguendo qualcuno (il resto aspetta).
func update(delta: float) -> bool:
	var book: LawBook = WorldState.law
	var mind := _npc.mind
	if book.pursuit == &"" or WorldState.policing.officer() != mind.npc_id or mind.is_asleep():
		_chasing = &""
		_called = false
		_has_target = false
		return false
	if _chasing != book.pursuit:
		_chasing = book.pursuit
		_called = false
		_check_left = 0.0
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_has_target = _locate(_chasing)
	if not _has_target:
		return false  # non sa dov'è: fa la sua vita, e intanto il caso resta aperto
	var to := _target - _npc.global_position
	to.y = 0.0
	var far := to.length() > Justice.REACH or absf(_target.y - _npc.global_position.y) > PerceptionRules.FLOOR_GAP
	if to.length() < Justice.CALL_DISTANCE and not _called:
		_called = true
		_npc.say_line(LineGrammar.finish(_npc.line_for(&"legge_alt", Justice.LINES[&"legge_alt"], _chasing), {}))
		_npc.voice.hush(1.5)
	if far:
		_npc.move_input = _npc.steer_to(_target)
		_npc.wants_sprint = to.length() < Justice.CALL_DISTANCE
		return true
	_npc.face(_target, delta)
	var who := _chasing
	var said := WorldState.policing.confront(who)
	if not said.is_empty():
		var situation: StringName = said["situation"]
		_npc.say_line(LineGrammar.finish(_npc.line_for(situation, Justice.LINES[situation], who), said["values"]))
		_npc.voice.hush(3.0)
	_chasing = &""
	return true


## Dove sta adesso `id` (il giocatore o un abitante). Falso se non si sa.
func _locate(id: StringName) -> bool:
	if id == AgentState.PLAYER_ID:
		var player := _npc.get_tree().get_first_node_in_group(&"player") as Node3D
		if player == null:
			return false
		_target = player.global_position
		return true
	if not WorldState.npc_positions.has(id):
		return false
	_target = WorldState.npc_positions[id]
	return true
