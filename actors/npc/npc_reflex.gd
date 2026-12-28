class_name NpcReflex
extends RefCounted
## Il primo riflesso del corpo (scheda 25, regole in sim/perception/reflex.gd): sente
## quello che succede intorno (WorldState.noise_made: spari, scassi, vetri, cose che
## cadono, uno che finisce a terra) e dopo qualche decimo di secondo gira la testa, si
## gira, sobbalza, dice una parola. Dura pochi secondi e poi la vita riprende: se la cosa
## era seria ci pensano la mente e gli altri aiutanti (terrore, soccorso, denuncia).
## Costa niente: si muove solo quando arriva uno stimolo, non guarda niente a ogni passo.

## Secondi del sobbalzo: per tanto resta inchiodato, poi fa quello che deve (anche scappare).
const FLINCH_SECONDS := 0.5
## Per uno sparo o uno scoppio resta chinato con le mani sulla testa per questi secondi.
const COVER_SECONDS := 0.9
## Tra chi resta a guardare, uno su tre indica, per questi secondi.
const POINT_CHANCE := 0.35
const POINT_SECONDS := 1.6
## Oltre questo angolo dallo sguardo la testa non ci arriva: per guardare si gira.
const BEHIND := deg_to_rad(60.0)

## Quando qualcuno ha detto l'ultima battuta per un tipo di stimolo (secondi di gioco giocato), per tutti.
static var _last_bark := {}

var _npc: Npc
var _rng := RandomNumberGenerator.new()
## Il riflesso che sta per partire: {grade, kind, point, left}.
var _pending := {}
var _grade := Reflex.Grade.NONE
var _point := Vector3.ZERO
var _left := 0.0
## Quanto doveva durare il riflesso in corso (per sapere da quanto è cominciato).
var _held := 0.0
## Si copre la testa (sparo, scoppio) invece di sobbalzare; indica quello che guarda.
var _cover := false
var _pointing := false
## La sua paura che questo stimolo ha toccato (Fears.on_noise; &"" = nessuna): lo dice.
var _fear := &""
## Quando ha sentito l'ultima volta ogni tipo di stimolo (secondi, vedi _seconds()).
var _heard := {}


func _init(npc: Npc) -> void:
	_npc = npc
	_rng.seed = hash(npc.character_id)
	WorldState.noise_made.connect(_on_noise)


func _on_noise(pos: Vector3, radius: float, kind: StringName) -> void:
	notice(kind, pos, radius)


## Uno stimolo `kind` in `pos`, che arriva fino a `radius` metri.
func notice(kind: StringName, pos: Vector3, radius: float) -> void:
	var mind := _npc.mind
	if mind == null or mind.is_dead() or mind.is_knocked_out() or not _npc.is_inside_tree():
		return
	var distance := pos.distance_to(_npc.global_position)
	var g := Reflex.grade(kind, distance, radius, mind.is_asleep(), ArmedRules.is_night(GameClock.time.hour()) or WorldState.alarms.on_guard(mind.npc_id, GameClock.time.total_hours))
	if g == Reflex.Grade.NONE:
		return
	var p := mind.personality
	g = Reflex.temper(g, kind, Assault.courage(p, 0.0, 100.0, false), p.curiosity if p != null else 50.0)
	var now := _seconds()
	g = Reflex.habituated(g, now - float(_heard[kind]) if _heard.has(kind) else -1.0)
	_heard[kind] = now
	if g == Reflex.Grade.NONE:
		return
	# una cosa più debole non scaccia quella che sta guardando o sta per guardare
	if (_left > 0.0 and g < _grade) or (not _pending.is_empty() and g < int(_pending["grade"])):
		return
	_fear = Fears.on_noise(mind, kind, GameClock.time.total_hours)
	_pending = {"grade": g, "kind": kind, "point": pos, "left": Reflex.delay(g, PerceptionRules.attention(p), _rng)}


## A ogni passo: fa partire il riflesso quando è il suo momento e conta quanto dura.
func tick(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
	if _pending.is_empty():
		return
	_pending["left"] = float(_pending["left"]) - delta
	if float(_pending["left"]) > 0.0:
		return
	var kind: StringName = _pending["kind"]
	_grade = _pending["grade"]
	_point = _pending["point"]
	_pending = {}
	var p := _npc.mind.personality
	_left = Reflex.hold(_grade, p.curiosity if p != null else 50.0, _rng)
	_held = _left
	if _npc.mind.is_dead() or _npc.mind.is_knocked_out():
		_left = 0.0
		return
	# un'occhiata a una cosa alle spalle non si può dare con la testa sola: si gira
	var to := _point - _npc.global_position
	var forward := -_npc.global_transform.basis.z
	if _grade == Reflex.Grade.GLANCE and not _npc.seated and absf(Vector2(forward.x, forward.z).angle_to(Vector2(to.x, to.z))) > BEHIND:
		_grade = Reflex.Grade.TURN
	_cover = _grade == Reflex.Grade.STARTLE and bool(Reflex.info(kind).get("cover", false))
	if _grade == Reflex.Grade.STARTLE and not _cover and _npc.model != null and not _npc.seated:
		_npc.model.play_action(&"colpito")  # il sobbalzo
	_bark(kind, p)
	# uno va a vedere; di quelli che restano a guardare, qualcuno indica
	var role := _npc.investigate.consider(kind, _point, _grade)
	_pointing = role == Investigate.Role.WATCH and not _npc.seated and _rng.randf() < POINT_CHANCE


func _bark(kind: StringName, p: Personality) -> void:
	if _npc.conversation_partner != null or not _npc.voice.can_speak():
		return
	if _fear != &"":
		var afraid := Fears.situation(_fear)
		_fear = &""
		_npc.say_line(_npc.line_for(afraid, Fears.LINES.get(afraid, "")))
		_npc.voice.hush(1.0)
		return
	var now := _seconds()
	var since := now - float(_last_bark[kind]) if _last_bark.has(kind) else -1.0
	var close := Reflex.shouts(kind, _point.distance_to(_npc.global_position))
	if not Reflex.speaks(_grade, kind, p.sociability if p != null else 50.0, since, _rng, close):
		return
	var situation: StringName = Reflex.info(kind)["line"]
	_npc.say_line(_npc.line_for(situation, Reflex.fallback(situation, _rng)))
	_npc.voice.hush(0.6)
	_last_bark[kind] = now


## Secondi passati, contati sui passi della fisica (a gioco fermo non scorrono).
static func _seconds() -> float:
	return float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second


## Un sobbalzo ferma tutto per un attimo, anche la fuga: nei decimi di secondo prima di
## reagire e nel mezzo secondo del sobbalzo nessuno parte a correre. Così un paese che
## sente uno sparo non scatta tutto insieme come un solo pupazzo.
func freezes() -> bool:
	if not _pending.is_empty() and int(_pending["grade"]) == Reflex.Grade.STARTLE:
		return true
	return _grade == Reflex.Grade.STARTLE and _left > 0.0 and _held - _left < (COVER_SECONDS if _cover else FLINCH_SECONDS)


## Il gesto mentre è inchiodato: per uno sparo o uno scoppio si china con le mani sulla testa.
func freeze_activity() -> StringName:
	return &"coprirsi" if _cover and _pending.is_empty() and not _npc.seated else &""


## Lo tiene fermo a guardare (si è girato o ha sobbalzato)? Un'occhiata no: gira solo la testa.
func holds(delta: float) -> bool:
	if _left <= 0.0 or _grade < Reflex.Grade.TURN:
		return false
	_npc.face(_point, delta)
	if _pointing and _held - _left < POINT_SECONDS:
		_npc.activity = &"indicare"
	return true


## Dove guarda per riflesso (null = da nessuna parte): la testa lo segue.
func look_point() -> Variant:
	if _left > 0.0:
		return _point
	return null
