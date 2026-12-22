class_name NpcGlance
extends RefCounted
## Gli occhi di un abitante sugli altri (scheda 25, R2, regole in sim/perception/glance.gd):
## ogni mezzo secondo guarda chi ha intorno e alza gli occhi su chi gli passa davanti,
## fa un cenno a chi stima, e se vede uno a terra sobbalza (passa dal riflesso, NpcReflex).
## Leggero apposta: solo vicino al giocatore (lontano nessuno lo vedrebbe), un giro sugli
## abitanti ogni mezzo secondo e un solo raggio, per chi ha scelto di guardare.

const CHECK_SECONDS := 0.5
## Oltre questa distanza dal giocatore non guarda nessuno: non si vedrebbe.
const DETAIL_DISTANCE := 30.0

## Quanto dura il cenno con la mano.
const WAVE_SECONDS := 1.6

var _npc: Npc
var _rng := RandomNumberGenerator.new()
var _check_left := 0.0
var _target: Node3D
var _left := 0.0
## id -> secondi (NpcReflex._seconds) dell'ultima occhiata e dell'ultimo cenno.
var _seen := {}
var _greeted := {}


func _init(npc: Npc) -> void:
	_npc = npc
	_rng.seed = hash(npc.character_id) + 7
	_check_left = _rng.randf() * CHECK_SECONDS  # sfalsati: non guardano tutti nello stesso passo


func tick(delta: float) -> void:
	if _npc.spot != null and _npc.spot.is_drinking():
		_left = 0.0  # beve alla fontana: guarda l'acqua, non chi passa
		return
	if _left > 0.0:
		_left -= delta
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	var mind := _npc.mind
	if _left > 0.0 or mind.is_asleep() or _npc.conversation_partner != null or not _npc.near_player(DETAIL_DISTANCE):
		return
	var now := NpcReflex._seconds()
	var forward := -_npc.global_transform.basis.z
	var others: Array = []
	var bodies := {}
	var since := {}
	for n in _npc.get_tree().get_nodes_in_group(&"npc"):
		var other := n as Character
		if other == null or other == _npc:
			continue
		var to := other.global_position - _npc.global_position
		var d := to.length()
		if d > Glance.DOWN_RANGE or absf(to.y) > PerceptionRules.FLOOR_GAP:
			continue
		var oid := other.character_id
		bodies[oid] = other
		if _seen.has(oid):
			since[oid] = now - float(_seen[oid])
		others.append({"id": oid, "distance": d, "speed": other.horizontal_speed(), "down": other.is_knocked_out() or other.is_dead(),
			"angle": rad_to_deg(Vector2(forward.x, forward.z).angle_to(Vector2(to.x, to.z)))})
	if others.is_empty():
		return
	var p := mind.personality
	var pick := Glance.choose(others, since, p.curiosity if p != null else 50.0, p.sociability if p != null else 50.0, _rng)
	if pick.is_empty():
		return
	var id: StringName = pick["id"]
	_seen[id] = now
	var kind: Glance.Kind = pick["kind"]
	var body: Character = bodies[id]
	if kind == Glance.Kind.NONE or not _sees(body):
		_seen[id] = now - Glance.AGAIN_SECONDS + Glance.RETRY_SECONDS  # stavolta no: ci riprova tra poco
		return
	if kind == Glance.Kind.DOWN:
		# uno a terra: il riflesso forte, come se l'avesse visto cadere
		_npc.reflex.notice(&"a_terra", body.global_position, Glance.DOWN_RANGE)
		return
	_target = body
	_left = Glance.hold(kind, _rng)
	var greeted_ago := now - float(_greeted[id]) if _greeted.has(id) else INF
	if _can_wave() and Glance.greets(Loathing.shown_regard(mind, id), greeted_ago, p.sociability if p != null else 50.0, _rng):
		_greeted[id] = now
		_npc.model.play_action(&"salutare")
		_npc.get_tree().create_timer(WAVE_SECONDS).timeout.connect(_npc.model.stop_action)


## Un muro in mezzo? (un raggio solo, dagli occhi al petto dell'altro)
func _sees(body: Character) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_npc.head_position(), body.global_position + Vector3.UP * 1.2, 1)
	query.exclude = [_npc.get_rid(), body.get_rid()]
	return _npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Ha le mani libere per un cenno: in piedi, senza un'attività e senza un gesto in corso.
func _can_wave() -> bool:
	return _npc.model != null and not _npc.seated and _npc.activity == &"" and not _npc.is_busy()


## Chi sta seguendo con gli occhi (null = nessuno): la testa lo segue.
func look_point() -> Variant:
	if _left > 0.0 and is_instance_valid(_target):
		return _target.global_position + Vector3.UP * 1.5
	return null
