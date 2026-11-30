class_name NpcApproach
extends RefCounted
## L'NPC che ha qualcosa da dire al giocatore e gli va incontro: se sono nello stesso
## luogo si avvicina, lo chiama e, se il giocatore si ferma, apre lui il dialogo.
## Non insegue: se il giocatore se ne va lascia perdere e ci riprova dopo qualche ora.
## Qui c'è solo la strada e il gesto; se e quando lo decide IntentTalk.wants_to_approach().
## Tolto da npc.gd per tenerlo leggibile (come NpcDoorVisit).

## Ogni quanti secondi reali guarda se è il caso di andargli incontro.
const CHECK_SECONDS := 1.5
## A questa distanza si ferma e chiama; oltre quest'altra lascia perdere.
const REACH := 2.4
const LOSE := 12.0
## Secondi reali in tutto prima di lasciar perdere.
const PATIENCE := 14.0
## Il giocatore "si è fermato": sotto questa velocità per questo tempo, lì vicino.
const STILL_SPEED := 0.8
const STILL_SECONDS := 0.5

var _npc: Character
var _mind: NpcMind
var _player: Character
var _left := 0.0
var _still := 0.0
var _check := CHECK_SECONDS


func _init(npc: Character, mind: NpcMind) -> void:
	_npc = npc
	_mind = mind


func is_active() -> bool:
	return _player != null


## Da chiamare nel _think del corpo: true finché se ne occupa (il resto aspetta).
func update(delta: float, player: Character, here: StringName) -> bool:
	if not is_active():
		_check -= delta
		if _check > 0.0:
			return false
		_check = CHECK_SECONDS
		if player == null or not player.has_method(&"controls_locked") or player.call(&"controls_locked"):
			return false
		if not IntentTalk.wants_to_approach(_mind, here, WorldState.player_place, GameClock.time.total_hours):
			return false
		_player = player
		_left = PATIENCE
		_still = 0.0
		var spot: Variant = _npc.get(&"spot")
		if spot is NpcSpot:
			(spot as NpcSpot).release()  # da seduto il corpo non cammina
		var books: Array[PhraseBook] = []
		books.assign(_npc.call(&"dialogue_books"))
		_npc.call(&"_say", IntentTalk.call_line(_mind, books, WorldState.make_context(), WorldState.rng))
	_left -= delta
	# se nel frattempo gliel'ha già detto (il giocatore gli ha parlato per primo), basta così
	if not is_instance_valid(_player) or _left <= 0.0 or _mind.intentions.toward(AgentState.PLAYER_ID) == null:
		_stop()
		return false
	var to := _player.global_position - _npc.global_position
	to.y = 0.0
	if to.length() > LOSE:
		_stop()
		return false
	if to.length() > REACH:
		_npc.move_input = _npc.call(&"_steer_to", _player.global_position)
		return true
	_npc.call(&"_face", _player.global_position, delta)
	_npc.activity = &"salutare"
	_still = _still + delta if _player.velocity.length() < STILL_SPEED else 0.0
	if _still >= STILL_SECONDS and not _player.call(&"controls_locked"):
		var who := _player
		_stop()
		DialogueBox.open_for(_npc, who)
	return true


func _stop() -> void:
	IntentTalk.approach_ended(_mind, GameClock.time.total_hours)
	_player = null
