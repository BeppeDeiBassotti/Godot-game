class_name NpcHead
extends RefCounted
## La testa di un abitante, tolta da npc.gd per tenerlo leggibile: dove guarda (occhi
## e collo), la scritta sopra la testa (nome, cosa fa, l'ultima battuta) e la nuvoletta
## della reazione. Solo aspetto: niente decisioni. Npc la aggiorna una volta per
## fotogramma disegnato (Npc._process) e la espone con say_line() e gaze_forward().

## Entro questa distanza gli occhi seguono il giocatore (se il carattere lo porta).
const FACE_LOOK_DISTANCE := 8.0
## Oltre questa distanza dal giocatore viso e testa non si aggiornano: non si vedono.
const FACE_DETAIL_DISTANCE := 25.0
## Quanto gira la testa verso chi guarda (oltre agli occhi) e quanto in fretta.
const HEAD_TURN_MAX := deg_to_rad(40.0)
const HEAD_TILT_MAX := deg_to_rad(15.0)
const HEAD_TURN_SPEED := 5.0
## La scritta sopra la testa segue la testa (seduto, chino, a terra), sempre alla
## stessa distanza sopra di lei, in proporzione alla statura (cappelli compresi).
const LABEL_ABOVE_HEAD := 0.72
## Per quanti secondi resta scritta una battuta detta ad alta voce.
const SAY_SECONDS := 6.0

var _npc: Npc
## Un perno sotto la testa animata: l'animazione muove "Head", lo sguardo gira questo.
var gaze_pivot: Node3D
var _say_timer := 0.0


func _init(npc: Npc) -> void:
	_npc = npc


func make_gaze_pivot() -> void:
	var head := _npc.model.get_node_or_null(^"Hips/Spine/Head") as Node3D
	if head == null:
		return
	gaze_pivot = Node3D.new()
	gaze_pivot.name = "Sguardo"
	var parts := head.get_children()
	head.add_child(gaze_pivot)
	for part in parts:
		part.reparent(gaze_pivot, false)


## Dove guarda la testa, in pianta. Sdraiato o senza testa da girare vale la
## direzione del corpo.
func gaze_forward() -> Vector3:
	var body := -_npc.global_transform.basis.z
	if gaze_pivot == null or not gaze_pivot.is_inside_tree():
		return body
	var head := -gaze_pivot.global_transform.basis.z
	head.y = 0.0
	# un capo chino (dorme, zappa) non guarda per terra: conta dove punta il corpo più il giro della testa
	return body.rotated(Vector3.UP, gaze_pivot.rotation.y) if head.length() < 0.5 or head.dot(body) < 0.0 else head.normalized()


## Una battuta detta ad alta voce: resta sopra la testa per SAY_SECONDS.
func say(text: String) -> void:
	_npc.label.text = "%s: %s" % [_npc.shown_name(), text]
	_say_timer = SAY_SECONDS


## Un fotogramma: nuvoletta, scritta, viso e collo verso quello che guarda.
func update(delta: float) -> void:
	var mind := _npc.mind
	_npc._bubble.follow(mind.reaction, delta)
	_follow_head_with_label()
	FloatingLabel.fit(_npc.label)
	if _npc.visage != null and _npc.near_player(FACE_DETAIL_DISTANCE):
		var look: Variant = _look_point()
		_npc.visage.follow(mind, look, delta)
		_turn_head(look, delta)
	if _npc.conversation_partner != null:
		return  # le battute sono nella finestra di dialogo
	if _say_timer > 0.0:
		_say_timer -= delta
		return
	var doing := "morto" if mind.is_dead() else ("moribondo" if _npc.is_dying() else ("a terra" if _npc.is_knocked_out() else (_npc.body_doing if _npc.body_doing != "" else (mind.current.display_name if mind.current != null else "..."))))
	_npc.label.text = "%s\n%s" % [_npc.shown_name(), doing]


## Dove guarda adesso (null = dritto davanti): un rumore prima di tutto, poi chi gli
## parla, uno che passa, il giocatore vicino.
func _look_point() -> Variant:
	var look: Variant = _npc.reflex.look_point()
	if look != null:
		return look  # un rumore, uno sparo: guarda là, anche mentre parla
	if _npc.conversation_partner != null:
		return _npc.conversation_partner.global_position + Vector3(0, 1.6, 0)
	if _npc.glance.look_point() != null:
		return _npc.glance.look_point()  # uno che passa
	var player := _npc._player()
	if player != null and player.global_position.distance_to(_npc.global_position) < FACE_LOOK_DISTANCE:
		return player.global_position + Vector3(0, 1.6, 0)
	return null


## Gira un po' la testa verso `look` (dove guarda, o null = dritto davanti).
func _turn_head(look: Variant, delta: float) -> void:
	if gaze_pivot == null:
		return
	var yaw := 0.0
	var pitch := 0.0
	if look is Vector3 and not _npc.is_knocked_out() and not _npc.mind.is_dead():
		var head := gaze_pivot.get_parent() as Node3D
		var local := head.global_transform.affine_inverse() * (look as Vector3)
		if local.z < 0.0:  # davanti: dietro le spalle non si gira
			yaw = clampf(atan2(-local.x, -local.z), -HEAD_TURN_MAX, HEAD_TURN_MAX)
			pitch = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -HEAD_TILT_MAX, HEAD_TILT_MAX)
	var k := clampf(HEAD_TURN_SPEED * delta, 0.0, 1.0)
	gaze_pivot.rotation.y = lerp_angle(gaze_pivot.rotation.y, yaw, k)
	gaze_pivot.rotation.x = lerp_angle(gaze_pivot.rotation.x, pitch, k)


func _follow_head_with_label() -> void:
	var head := _npc.model.get_node_or_null(^"Hips/Spine/Head") as Node3D if _npc.model != null else null
	if head == null:
		return
	_npc.label.global_position = head.global_position + Vector3.UP * (LABEL_ABOVE_HEAD * _npc.body_scale())
