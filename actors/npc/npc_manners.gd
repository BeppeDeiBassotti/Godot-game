class_name NpcManners
extends RefCounted
## Come reagisce al modo di fare del giocatore quando gli è vicino (scheda 25, R4, regole
## in sim/perception/manners.gd): se gli sta addosso fa un passo indietro e lo dice, se
## gli sbarra la strada chiede permesso, se gli viene dietro a lungo si volta e chiede,
## se gli punta un'arma si gela, supplica o sfida. Guarda quattro volte al secondo e solo
## quando il giocatore è a tiro: lontano non costa niente.

const CHECK_SECONDS := 0.25
## Secondi del passo indietro e del restare girato a guardarlo.
const BACK_SECONDS := 0.7
const STARE_SECONDS := 2.0
## Per quanto resta con le mani alzate (o a fissarti) dopo essersi visto puntare l'arma.
const HANDS_UP_SECONDS := 3.5

var _npc: Npc
var _rng := RandomNumberGenerator.new()
var _check_left := 0.0
var _event := Manners.Event.NONE
var _for := 0.0
var _last := {}  # evento -> secondi (NpcReflex._seconds) dell'ultima reazione
var _back_left := 0.0
var _frozen_left := 0.0
var _hands_up := false


func _init(npc: Npc) -> void:
	_npc = npc
	_rng.seed = hash(npc.character_id) + 29
	_check_left = _rng.randf() * CHECK_SECONDS


## Da chiamare nel _think: true finché tiene il corpo (passo indietro, gelato dalla mira).
func update(delta: float, player: Character) -> bool:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_watch(player)
	if _frozen_left > 0.0:
		_frozen_left -= delta
		if is_instance_valid(player):
			_npc.face(player.global_position, delta)
		if _hands_up and not _npc.seated:
			_npc.activity = &"mani_alzate"
		if _back_left <= 0.0:
			return true
	if _back_left > 0.0 and is_instance_valid(player):
		_back_left -= delta
		var away := _npc.global_position - player.global_position
		away.y = 0.0
		_npc.face(player.global_position, delta)
		_npc.move_input = away.normalized() * 0.6
		return true
	return false


func _watch(player: Character) -> void:
	var mind := _npc.mind
	if player == null or mind.is_asleep():
		_event = Manners.Event.NONE
		return
	var to := player.global_position - _npc.global_position
	var other_floor := absf(to.y) > PerceptionRules.FLOOR_GAP  # al piano di sopra non gli sta addosso
	to.y = 0.0
	var d := to.length()
	if other_floor or d > Manners.AIM_METERS or (player.has_method(&"controls_locked") and player.call(&"controls_locked")):
		_event = Manners.Event.NONE
		_for = 0.0
		return
	var forward := -_npc.global_transform.basis.z
	var angle := absf(rad_to_deg(Vector2(forward.x, forward.z).angle_to(Vector2(to.x, to.z))))
	var aw: Awareness = mind.awareness.get(player.character_id)
	var event := Manners.happening(d, angle <= 60.0, angle >= 120.0, _npc.is_walking(), player.horizontal_speed() > 0.6, _aimed_by(player, to, d), aw != null and aw.detected)
	if event != _event:
		_event = event
		_for = 0.0
		return
	if event == Manners.Event.NONE:
		return
	_for += CHECK_SECONDS
	var regard := mind.regard_for(player.character_id)
	var now := NpcReflex._seconds()
	if _for < Manners.patience(event, regard) or now - float(_last.get(event, -INF)) < float(Manners.AGAIN_SECONDS[event]):
		return
	_last[event] = now
	_for = 0.0
	_react(event, player, regard)


## Il giocatore mira con un'arma da fuoco verso di lui?
func _aimed_by(player: Character, to: Vector3, distance: float) -> bool:
	if float(player.get(&"aim_fov")) <= 0.0 or player.equipped == null or distance < 0.01:
		return false
	if ArmedRules.threat_of(player.equipped.definition) != ArmedRules.Threat.GUN:
		return false
	var aim := -player.global_transform.basis.z
	return absf(rad_to_deg(Vector2(aim.x, aim.z).angle_to(Vector2(-to.x, -to.z)))) <= Manners.AIM_DEGREES


func _react(event: Manners.Event, player: Character, regard: float) -> void:
	var mind := _npc.mind
	var courage := Assault.courage(mind.personality, 0.0, 100.0, false)
	var situation := Manners.situation(event, courage, regard)
	if situation != &"" and _npc.voice.can_speak():
		_npc.say_line(_npc.line_for(situation, Manners.fallback(situation, _rng)))
		_npc.voice.hush(0.6)
	ReactionRules.react(mind, Manners.feeling(event), player.character_id, GameClock.time.total_hours, event == Manners.Event.AIMED_AT)
	if Manners.steps_back(event, courage) and not _npc.seated:
		_back_left = BACK_SECONDS
	match event:
		Manners.Event.AIMED_AT:
			_frozen_left = HANDS_UP_SECONDS
			_hands_up = courage < Manners.DEFIANT  # chi ha paura alza le mani; chi ha fegato ti guarda e basta
		Manners.Event.FOLLOWED, Manners.Event.TOO_CLOSE:
			_npc.look_at_for(player.character_id, STARE_SECONDS)
