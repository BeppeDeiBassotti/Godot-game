class_name HandsWeapons
extends RefCounted
## Le armi in mano al giocatore, tolte da hands.gd per tenerlo leggibile: sparare
## (a raggio, a raffica, il razzo), mirare col tasto destro (e il cannocchiale), lanciare
## le granate, la guardia, il rinculo che si riassorbe, l'oscillazione
## dell'arma quando si gira la vista e la vista che trema per un'esplosione.
## I fendenti delle lame e l'attacco caricato stanno in HandsMelee (hands_melee.gd).
## Il "come si sente" sta qui; i numeri stanno nel WeaponData dell'arma (data/armi/),
## il danno in CombatRules, e ogni colpo passa da take_hit (R6).

## Il raggio del mirino in pixel per un grado di dispersione, a campo visivo 75°.
const PIXELS_PER_DEGREE := 9.0
## Quanto il rinculo della vista torna giù da solo (gradi al secondo)...
const KICK_RECOVER := 14.0
## ...e quanta parte resta (la raffica sale: tocca a chi gioca tenerla giù).
const KICK_KEEP := 0.3
## Oscillazione dell'arma quando si gira la vista, e quanto in fretta torna a posto.
const SWAY_PER_PIXEL := 0.0009
const SWAY_MAX := 0.06
const SWAY_RETURN := 9.0
## Spostamento dell'arma mirando, per le armi senza tacca di mira (WeaponData.iron_sight):
## la canna va al centro della vista. Quelle con la tacca la portano davanti all'occhio
## (sight_offset()), allineata con il mirino: si mira con l'arma, non con un disegno.
const AIM_OFFSET := Vector3(-0.16, 0.085, 0.07)
const AIM_SPEED := 9.0
## Piano vicino della camera di solito e mirando (vedi _update_camera).
const NEAR := 0.05
const AIM_NEAR := 0.005
## Secondi di "grilletto prenotato": un clic appena prima che l'arma sia pronta spara lo stesso.
const BUFFER := 0.12
## Tremolio della vista: ampiezza massima (m) e quanto in fretta si calma.
const SHAKE_MAX := 0.12
const SHAKE_DECAY := 2.5
## Il primo colpo dopo una pausa va quasi dove si mira; sparando di fila la dispersione
## cresce (fino a BLOOM_MAX volte quella dell'arma) e torna giù smettendo.
const BLOOM_MIN := 0.45
const BLOOM_MAX := 1.3
const BLOOM_PER_SHOT := 0.22
const BLOOM_RECOVER := 1.6
## Guardia (tasto destro con una lama, un attrezzo o a mani nude): dove va l'arma e quanto in fretta.
const GUARD_OFFSET := Vector3(-0.14, 0.1, 0.06)
const GUARD_ROLL := 1.1
const GUARD_SPEED := 12.0
## Dove sta il pugno alzato a mani nude.
const GUARD_FIST := Vector3(0.02, -0.1, -0.4)

var _h: PlayerHands
var rig: Node3D
var overlay: CombatOverlay
var aiming := false
var _aim := 0.0  # 0..1, quanto si è arrivati in mira
var _sway := Vector2.ZERO
var _kick := Vector2.ZERO  # rinculo della camera (x = su, y = di lato), in radianti
var _shake := 0.0
var _queued := 0.0
var _bloom := 0.0  # 0..1
var _guard := 0.0  # 0..1, quanto è alzata la guardia
var _fist: Node3D  # il pugno alzato a mani nude
## I fendenti e l'attacco caricato delle armi bianche (hands_melee.gd).
var melee: HandsMelee


func _init(hands: PlayerHands) -> void:
	_h = hands
	rig = Node3D.new()
	rig.name = "Rig"
	hands.add_child(rig)
	var layer := CanvasLayer.new()
	layer.layer = 2
	overlay = CombatOverlay.new()
	layer.add_child(overlay)
	hands.add_child(layer)
	melee = HandsMelee.new(hands, self)


func tick(delta: float) -> void:
	var w := _h.weapon
	var player_locked := _h.controls_locked()
	var can_aim := w != null and w.can_aim() and _h.firearm != null and not _h.firearm.is_reloading()
	aiming = can_aim and not player_locked and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed(&"aim")
	_aim = move_toward(_aim, 1.0 if aiming else 0.0, delta * AIM_SPEED)
	if _h.character() != null:
		_h.character().set(&"aim_fov", w.aim_fov if aiming else 0.0)
	# grilletto: raffica tenendo premuto, o un clic prenotato da poco
	if _h.firearm != null and not player_locked and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if w.automatic and Input.is_action_pressed(&"attack"):
			shoot()
		elif _queued > 0.0 and _h.firearm.can_fire():
			_queued = 0.0
			shoot()
	_queued = maxf(0.0, _queued - delta)
	_bloom = maxf(0.0, _bloom - delta * BLOOM_RECOVER)
	melee.tick(delta, player_locked)
	_update_guard(delta, player_locked)
	_update_rig(delta)
	_update_camera(delta)
	_update_overlay()


## Clic sul grilletto: spara adesso o appena l'arma è pronta.
func trigger() -> void:
	if _h.firearm.can_fire() or _h.firearm.magazine <= 0:
		shoot()
	else:
		_queued = BUFFER


func on_mouse_motion(rel: Vector2) -> void:
	var k := SWAY_PER_PIXEL * (0.25 if aiming else 1.0)
	_sway = (_sway - rel * k).limit_length(SWAY_MAX)


## La vista trema (un'esplosione vicina): `amount` 0..1.
func shake(amount: float) -> void:
	_shake = clampf(maxf(_shake, amount), 0.0, 1.0)


# --- sparare ----------------------------------------------------------------------------------
func shoot() -> void:
	var fs := _h.firearm
	var w := _h.weapon
	if fs.magazine <= 0 and not fs.is_reloading():
		_h.dry_fired.emit(_h.item_id)
		reload()
		return
	var ch := _h.character()
	var move_ratio := 0.0
	if ch != null:
		move_ratio = ch.horizontal_speed() / maxf(ch.sprint_speed, 0.1)
	var dirs := fs.fire(_h.rng(), _spread(w, move_ratio))
	if dirs.is_empty():
		return
	_bloom = minf(1.0, _bloom + BLOOM_PER_SHOT)
	var cam := _h.camera()
	var origin := cam.global_position
	var shooter := _h.shooter_id()
	if w.projectile == WeaponData.PROJECTILE_ROCKET:
		var dir := (cam.global_basis * dirs[0]).normalized()
		var exclude: Array[RID] = []
		if ch != null:
			exclude.append(ch.get_rid())
		RocketProjectile.launch(_h.get_tree().current_scene, origin + dir * 0.9 + cam.global_basis.y * -0.05, dir, w, shooter, exclude)
	else:
		for d in dirs:
			var dir := (cam.global_basis * d).normalized()
			var hit := _h.ray(origin, origin + dir * w.range_m)
			var end := origin + dir * minf(w.range_m, 80.0)
			if not hit.is_empty():
				end = hit.position
				apply_hit(hit, dir, w.damage, w.impulse)
			if w.pellets == 1 or d == dirs[0]:
				PixelFx.tracer(_h.get_tree().current_scene, _muzzle_world(), end)
	_muzzle_fx(w)
	_recoil(w)
	_h.shot_fired.emit(origin, _h.item_id)
	WorldState.report_shot(shooter, origin, w.noise_radius, false)
	_h.refresh_hud()


## La dispersione adesso: quella dell'arma (mira, corsa) per quanto si è sparato di fila.
## I pallini del fucile da caccia restano larghi: è la rosata.
func _spread(w: WeaponData, move_ratio: float) -> float:
	var k := 1.0 if w.pellets > 1 else lerpf(BLOOM_MIN, BLOOM_MAX, _bloom)
	var ch := _h.character()
	var hurt := ch.agent.condition.wounds.aim_factor() if ch != null and ch.agent != null else 1.0
	return w.spread_now(_aim > 0.8, move_ratio) * k * hurt  # col braccio ferito la mano trema


func _muzzle_world() -> Vector3:
	var view := _h.view()
	if view == null or (_aim > 0.8 and _h.weapon.scope):
		return _h.camera().global_position + -_h.camera().global_basis.z * 0.6 + _h.camera().global_basis.y * -0.1
	return view.to_global(_h.muzzle())


func _muzzle_fx(w: WeaponData) -> void:
	var view := _h.view()
	if view == null:
		return
	_h.effects().flash(view, _h.muzzle(), _h.get_tree())
	PixelFx.burst(view, _h.muzzle(), -view.global_basis.z, &"lampo", true)
	if w.projectile == WeaponData.PROJECTILE_ROCKET:
		# la fiammata dietro il tubo: abbastanza indietro da non finire davanti agli occhi
		var back := _h.camera().global_basis.z
		PixelFx.burst(_h.get_tree().current_scene, _h.camera().global_position + back * 1.6, back, &"fumo", false, 0.45)
	elif w.pellets == 1:
		var right := _h.camera().global_basis.x
		PixelFx.burst(_h.get_tree().current_scene, view.global_position + right * 0.05 + Vector3.UP * 0.05, right + Vector3.UP, &"bossolo")


func _recoil(w: WeaponData) -> void:
	var view := _h.view()
	var kick := deg_to_rad(w.recoil_deg)
	if view != null:
		var rest: Transform3D = view.get_meta(&"posa", view.transform)
		var t := view.create_tween()
		t.tween_property(view, "transform", Transform3D(rest.basis * Basis.from_euler(Vector3(kick * 2.0, 0, 0)), rest.origin + Vector3(0, 0.015, 0.06)), 0.04)
		t.tween_property(view, "transform", rest, 0.16)
	# la vista sale e scarta un po' di lato; poi torna giù quasi tutta da sola
	var side := _h.rng().randf_range(-0.35, 0.35) * kick
	_kick += Vector2(kick * 0.6, side)
	var head := _h.camera().get_parent() as Node3D
	if head != null:
		head.rotation.x = clampf(head.rotation.x + kick * KICK_KEEP, deg_to_rad(-85.0), deg_to_rad(85.0))


## Ricarica (R, o da solo con il caricatore vuoto): se la scorta è finita apre una
## scatola di munizioni giuste dall'inventario.
func reload() -> void:
	var fs := _h.firearm
	if fs == null:
		return
	if fs.reserve <= 0:
		_open_ammo_box()
	if fs.start_reload():
		_h.reloading.emit(_h.item_id)
		_h.refresh_hud()
		_reload_motion(_h.weapon.reload_time)


## Si vede la ricarica: l'arma si inclina, il caricatore vuoto scende e cade ("cik"),
## quello pieno sale e si incastra ("ciak", segnale magazine_in), l'arma torna su.
func _reload_motion(total: float) -> void:
	var view := _h.view()
	if view == null:
		return
	var rest: Transform3D = view.get_meta(&"posa", view.transform)
	var model := view.get_child(0) as Node3D
	var mag := HandsEffects.make_magazine(model)
	view.add_child(mag)
	var seat := mag.position
	var below := seat + Vector3(0.0, -0.22, 0.04)
	var tilt := Transform3D(rest.basis * Basis.from_euler(Vector3(0.35, 0.0, 0.6)), rest.origin + Vector3(-0.03, 0.03, 0.0))
	# i tempi si allargano con la ricarica dell'arma (minimo 1 s)
	var k := maxf(total, 1.0)
	var t := view.create_tween()
	t.tween_property(view, "transform", tilt, 0.18 * k).set_trans(Tween.TRANS_SINE)
	t.tween_property(mag, "position", below, 0.16 * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: mag.visible = false)
	t.tween_interval(0.14 * k)
	t.tween_callback(func() -> void:
		mag.position = below
		mag.visible = true)
	t.tween_property(mag, "position", seat, 0.22 * k).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: _h.magazine_in.emit(_h.item_id))
	t.tween_interval(0.08 * k)
	t.tween_callback(mag.queue_free)
	t.tween_property(view, "transform", rest, maxf(0.1, total - 0.78 * k)).set_trans(Tween.TRANS_SINE)


## Se nell'inventario c'è una scatola di munizioni giuste, la apre: i colpi vanno nella scorta.
func _open_ammo_box() -> void:
	var ch := _h.character()
	var w := _h.weapon
	if ch == null or w.ammo_id == &"":
		return
	var box := ch.inventory.find(w.ammo_id)
	if box == null:
		return
	var rounds := 10
	var path := _h.scene_path_of(box)
	if path != "":
		var sample := (load(path) as PackedScene).instantiate()
		rounds = int(sample.get_meta(&"munizioni", rounds))
		sample.free()
	# la scatola si apre e sparisce: nella sua storia resta "consumato"
	if Inventory.consume(box, ch.inventory, ch.character_id, ch.game_hour()):
		_h.firearm.add_ammo(rounds)


## Un colpo arrivato (raggio di uno sparo o di un fendente): la porta unica take_hit
## per chi si può ferire (R6), la spinta agli oggetti, il segno e le particelle.
func apply_hit(hit: Dictionary, dir: Vector3, damage: float, impulse: float) -> void:
	var target: Node = hit.collider
	var normal: Vector3 = hit.normal
	var world := _h.get_tree().current_scene
	if target.has_method(&"take_hit"):
		# a un personaggio o a una bestia: danno, reazioni e voci in paese
		target.take_hit(damage, hit.position, dir, _h.item_id, _h.shooter_id())
		var blood: Variant = target.get(&"blood_fx")
		PixelFx.burst(world, hit.position, -dir + normal * 0.5, blood if blood is StringName else &"sangue")
		var down: bool = target.has_method(&"is_knocked_out") and target.call(&"is_knocked_out")
		overlay.hit_marker(down)
	else:
		PixelFx.burst(world, hit.position, normal, &"polvere")
		if _h.firearm != null:
			PixelFx.burst(world, hit.position, normal, &"scintille")
		_h.effects().mark(hit, world)
	if target is RigidBody3D:
		var body := target as RigidBody3D
		body.apply_impulse(dir * impulse, hit.position - body.global_position)
	_h.target_hit.emit(target, damage, _h.item_id)


# --- guardia ------------------------------------------------------------------------------------
## Si para con una lama, un attrezzo o a mani nude, non con un'arma da fuoco o una granata.
func can_guard() -> bool:
	var w := _h.weapon
	if _h.held_item() == null:
		return true
	return w != null and not w.is_firearm() and not w.is_thrown()


func _update_guard(delta: float, locked: bool) -> void:
	var ch := _h.character()
	if ch == null:
		return
	var want := can_guard() and not melee.is_charging() and not locked and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed(&"aim") and _h.idle()
	ch.set_blocking(want)
	_guard = move_toward(_guard, 1.0 if ch.is_blocking() else 0.0, delta * GUARD_SPEED)
	var bare := _h.held_item() == null
	if bare and _guard > 0.01 and _fist == null:
		_fist = HandsEffects.make_fist()
		rig.add_child(_fist)
	if _fist != null:
		_fist.visible = bare and _guard > 0.01
		_fist.position = GUARD_FIST + Vector3(0.0, -0.25, 0.1) * (1.0 - _guard)


## Ha parato: la guardia trema, di più se il colpo era forte; a tempo, uno scatto.
func on_blocked(perfect: bool, _attacker: StringName) -> void:
	shake(0.18 if perfect else 0.1)
	overlay.hit_marker(perfect)


# --- lanci ------------------------------------------------------------------------
## Lancia la granata in mano: l'oggetto si consuma, la prossima va in mano da sola.
func throw() -> void:
	var w := _h.weapon
	var view := _h.view()
	_h.set_busy(w.fire_interval)
	if view == null:
		return
	var rest: Transform3D = view.get_meta(&"posa", view.transform)
	var t := view.create_tween()
	t.tween_property(view, "position", rest.origin + Vector3(0.05, 0.12, 0.15), 0.18).set_trans(Tween.TRANS_SINE)
	t.tween_property(view, "position", rest.origin + Vector3(-0.05, 0.05, -0.35), 0.09)
	t.tween_callback(_release)


func _release() -> void:
	var w := _h.weapon
	var item := _h.held_item()
	var ch := _h.character()
	if w == null or item == null or ch == null:
		return
	var cam := _h.camera()
	var forward := -cam.global_basis.z
	var vel := forward * w.projectile_speed + Vector3.UP * 3.0 + Vector3(ch.velocity.x, 0.0, ch.velocity.z)
	ThrownGrenade.throw(_h.get_tree().current_scene, cam.global_position + forward * 0.45 - cam.global_basis.y * 0.1, vel, w, _h.shooter_id(), ch)
	_h.thrown.emit(_h.item_id)
	var id := item.item_id
	ch.equip(null)
	Inventory.consume(item, ch.inventory, ch.character_id, ch.game_hour())
	var next := ch.inventory.find(id)
	if next != null:
		ch.equip(next)


# --- come si sente ----------------------------------------------------------------------------------
func _update_rig(delta: float) -> void:
	_sway = _sway.lerp(Vector2.ZERO, clampf(delta * SWAY_RETURN, 0.0, 1.0))
	var aim_offset := sight_offset() * _aim if _h.firearm != null else GUARD_OFFSET * _guard
	var steady := 1.0 - _aim * 0.8
	rig.position = aim_offset + Vector3(_sway.x, _sway.y, 0.0) * steady
	rig.rotation = Vector3(_sway.y * 1.5, _sway.x * 1.5, -_sway.x * 2.0) * steady + Vector3(0.0, 0.0, GUARD_ROLL * _guard)
	var view := _h.view()
	if view != null:
		# nel cannocchiale l'arma non si vede: c'è il mirino ottico
		view.visible = not (_h.weapon != null and _h.weapon.scope and _aim > 0.85)


## Di quanto spostare le mani mirando: la tacca di mira dell'arma (WeaponData.iron_sight)
## finisce al centro della vista, a sight_relief metri dall'occhio, e la linea di mira (che
## va verso −Z come la canna) passa per il mirino davanti. Senza tacca, AIM_OFFSET.
func sight_offset() -> Vector3:
	var w := _h.weapon
	var view := _h.view()
	if w == null or view == null or w.iron_sight == Vector3.ZERO:
		return AIM_OFFSET
	var rest: Transform3D = view.get_meta(&"posa", view.transform)
	var at := rest * w.iron_sight
	return Vector3(-at.x, -at.y, -w.sight_relief - at.z)



func _update_camera(delta: float) -> void:
	var cam := _h.camera()
	# mirando l'occhio sta sul calcio: con il piano vicino normale la camera taglierebbe il
	# calcio e si vedrebbe dentro l'arma; più vicino, il pezzo tagliato resta fuori dalla vista
	cam.near = AIM_NEAR if _aim > 0.01 and _h.firearm != null else NEAR
	_kick = _kick.move_toward(Vector2.ZERO, deg_to_rad(KICK_RECOVER) * delta)
	cam.rotation.x = _kick.x
	cam.rotation.y = _kick.y
	_shake = maxf(0.0, _shake - delta * SHAKE_DECAY)
	var amp := SHAKE_MAX * _shake * _shake
	cam.h_offset = _h.rng().randf_range(-amp, amp)
	cam.v_offset = _h.rng().randf_range(-amp, amp)


func _update_overlay() -> void:
	var w := _h.weapon
	overlay.scoped = w != null and w.scope and _aim > 0.85
	if _h.firearm == null or (_aim > 0.8 and not w.scope):
		overlay.gap = -1.0
	else:
		var ch := _h.character()
		var move_ratio := ch.horizontal_speed() / maxf(ch.sprint_speed, 0.1) if ch != null else 0.0
		var fov_k := 75.0 / maxf(_h.camera().fov, 1.0)
		overlay.gap = _spread(w, move_ratio) * PIXELS_PER_DEGREE * fov_k
	overlay.queue_redraw()
