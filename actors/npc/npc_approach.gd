class_name NpcApproach
extends RefCounted
## L'NPC che ha qualcosa da dire al giocatore e gli va incontro: se sono nello stesso
## luogo si avvicina, lo chiama e, se il giocatore si ferma, apre lui il dialogo.
## Non insegue: se il giocatore se ne va lascia perdere e ci riprova dopo qualche ora.
## Qui c'è solo la strada e il gesto; se e quando lo decide IntentTalk.wants_to_approach()
## (ha un'intenzione verso di lui) o ChallengeTalk.wants_to_approach() (gli vede in mano
## una cosa d'altri e vuole chiedergliene conto), o WorldScenes.wants_to_approach() (c'è
## una scena scritta a mano da vivere con lui, scheda 19).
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

var _npc: Npc
var _mind: NpcMind
var _player: Character
var _left := 0.0
var _still := 0.0
var _check := CHECK_SECONDS
## Gli va incontro per una cosa d'altri che ha in mano: uid dell'oggetto e giorno, o -1.
var _item_uid := -1
var _day := 0
## Gli va incontro perché l'ha trovato fermo nel suo orto o cortile (YardRules: "cosa
## ci fai lì?"): niente intenzione da chiudere, solo il dialogo da aprire.
var _yard := false
## Gli va incontro per una scena scritta a mano (TalkScene.ON_APPROACH), o &"".
var _scene: StringName = &""


func _init(npc: Npc, mind: NpcMind) -> void:
	_npc = npc
	_mind = mind


func is_active() -> bool:
	return _player != null


## Il giocatore è fermo nel suo orto o cortile e gli ha chiesto cosa ci fa lì: gli va
## incontro e, se il giocatore si ferma, apre il dialogo (TrespassTalk, se è ancora lì).
func call_over(player: Character) -> void:
	if is_active() or player == null or _mind.is_asleep():
		return
	_player = player
	_yard = true
	_item_uid = -1
	_left = PATIENCE
	_still = 0.0
	if _npc.spot != null:
		_npc.spot.release()


## Da chiamare nel _think del corpo: true finché se ne occupa (il resto aspetta).
func update(delta: float, player: Character, here: StringName) -> bool:
	if not is_active():
		_check -= delta
		if _check > 0.0:
			return false
		_check = CHECK_SECONDS
		if player == null or not player.has_method(&"controls_locked") or player.call(&"controls_locked"):
			return false
		_item_uid = -1
		if not IntentTalk.wants_to_approach(_mind, here, WorldState.player_place, GameClock.time.total_hours):
			var ctx := WorldState.make_context()
			if ChallengeTalk.wants_to_approach(_mind, ctx, here):
				_item_uid = Challenge.spotted(ctx.player).uid
				_day = ctx.day
			else:
				var scene := WorldState.scene_works.wants_to_approach(_mind, here)
				if scene == null:
					return false
				_scene = scene.id
		_player = player
		_left = PATIENCE
		_still = 0.0
		if _npc.spot != null:
			_npc.spot.release()  # da seduto il corpo non cammina
		_npc.say_line(IntentTalk.call_line(_mind, _npc.dialogue_books(), WorldState.make_context(), WorldState.rng))
	_left -= delta
	# se nel frattempo gliel'ha già detto (il giocatore gli ha parlato per primo), basta così
	var said := false if _yard else WorldState.scenes.has_played(_scene) if _scene != &"" else (_mind.intentions.toward(AgentState.PLAYER_ID) == null if _item_uid < 0 else int(_mind.challenged.get(_item_uid, 0)) == _day)
	if not is_instance_valid(_player) or _left <= 0.0 or said:
		_stop()
		return false
	var to := _player.global_position - _npc.global_position
	to.y = 0.0
	if to.length() > LOSE:
		_stop()
		return false
	if to.length() > REACH:
		_npc.move_input = _npc.steer_to(_player.global_position)
		return true
	_npc.face(_player.global_position, delta)
	_npc.activity = &"salutare"
	_still = _still + delta if _player.velocity.length() < STILL_SPEED else 0.0
	if _still >= STILL_SECONDS and not _player.call(&"controls_locked"):
		var who := _player
		# è ancora lì nel cortile: la domanda è "cosa ci fai lì?" (TrespassTalk)
		var there := _yard and WorldState.law.pursuit != who.character_id and WorldState.property.in_yard_of(_mind, who.global_position)
		_stop()
		DialogueBox.open_for(_npc, who, false, false, TrespassTalk.in_yard() if there else {})
	return true


func _stop() -> void:
	if not _yard:
		IntentTalk.approach_ended(_mind, GameClock.time.total_hours)
	_yard = false
	_scene = &""
	_player = null
