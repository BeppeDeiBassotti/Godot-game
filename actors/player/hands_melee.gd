class_name HandsMelee
extends RefCounted
## I colpi con le armi bianche del giocatore (lame e attrezzi), tolti da hands_weapons.gd:
## il fendente che sale sopra la spalla e scende di traverso, e l'attacco caricato
## tenendo premuto il tasto (numeri e fiato in BlockRules, il danno passa da take_hit
## con HandsWeapons.apply_hit, R6). Solo il "come si sente".

## Il fendente: l'arma sale sopra la spalla destra con la punta indietro (pronta), poi
## scende di traverso fin davanti a sinistra (colpo). Spostamento e rotazione rispetto
## alla posa di riposo, in coordinate della camera.
const SWING_READY_POS := Vector3(0.04, 0.2, 0.1)
const SWING_READY_ROT := Vector3(0.9, 0.0, -0.45)
const SWING_END_POS := Vector3(-0.34, -0.1, -0.15)
const SWING_END_ROT := Vector3(-0.85, 0.35, 0.85)

var _h: PlayerHands
var _w: HandsWeapons
var _charging := false  # tasto premuto con un'arma bianca: sta caricando
var _charge_held := 0.0
var _swing_charge := 0.0  # la carica del fendente in corso (0 = normale)


func _init(hands: PlayerHands, weapons: HandsWeapons) -> void:
	_h = hands
	_w = weapons


## Tasto premuto con un'arma bianca: comincia la carica. Rilasciato presto è un colpo
## normale; tenuto, l'arma va indietro sopra la spalla e il colpo cresce (BlockRules).
func begin_charge() -> void:
	_charging = true
	_charge_held = 0.0


func is_charging() -> bool:
	return _charging


func tick(delta: float, locked: bool) -> void:
	if not _charging:
		return
	var w := _h.weapon
	var view := _h.view()
	if w == null or w.is_firearm() or w.is_thrown() or locked:
		_charging = false
		if view != null:
			view.transform = view.get_meta(&"posa", view.transform)
		return
	_charge_held += delta
	var ch := _h.character()
	var stamina := ch.stamina() if ch != null else BlockRules.STAMINA_MAX
	var charge := BlockRules.charge_of(w, _charge_held, stamina)
	if Input.is_action_pressed(&"attack") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _charge_held >= BlockRules.CHARGE_MIN and view != null:
			# l'arma sale sopra la spalla man mano; a carica piena trema appena
			var k := minf(1.0, (_charge_held - BlockRules.CHARGE_MIN) / 0.15)
			var shake := 0.012 * charge * charge * sin(_charge_held * 55.0)
			view.transform = _ready_pose(view, 0.35 * k + 0.65 * k * charge, Vector3(shake, shake * 0.5, 0.0))
			if ch != null:
				ch.announce_swing(0.3)  # chi guarda vede il colpo che sta per arrivare
		_w.overlay.charge = charge if _charge_held >= BlockRules.CHARGE_MIN else -1.0
		return
	# rilasciato: parte il colpo
	_charging = false
	_w.overlay.charge = -1.0
	swing(charge if _charge_held >= BlockRules.CHARGE_MIN else 0.0)


## La posa "pronta a colpire" a metà strada (0..1) tra quella di riposo e la lama alta
## sopra la spalla destra, con la punta indietro.
func _ready_pose(view: Node3D, amount: float, jitter := Vector3.ZERO) -> Transform3D:
	var rest: Transform3D = view.get_meta(&"posa", view.transform)
	var raised := Transform3D(Basis.from_euler(SWING_READY_ROT) * rest.basis, rest.origin + SWING_READY_POS)
	var t := rest.interpolate_with(raised, clampf(amount, 0.0, 1.0))
	t.origin += jitter
	return t


## Un fendente: sale sopra la spalla (`windup`, più corto se già caricato), scende di
## traverso da destra a sinistra e colpisce il primo che sta nell'arco (`sweep_deg`),
## poi torna. Costa fiato (di più se caricato); senza fiato si carica più piano.
## Chi guarda vede arrivare il colpo.
func swing(charge := 0.0) -> void:
	var w := _h.weapon
	var view := _h.view()
	var ch := _h.character()
	var windup := w.windup * (1.0 - 0.6 * charge)
	if ch != null:
		if not ch.spend_swing(w, charge):
			windup *= BlockRules.TIRED_WINDUP
		ch.announce_swing(windup + 0.1)
	_swing_charge = charge
	_h.set_busy(w.fire_interval + windup - w.windup)
	_h.swung.emit(_h.item_id)
	if view == null:
		_melee_hit()
		return
	var rest: Transform3D = view.get_meta(&"posa", view.transform)
	var struck := Transform3D(Basis.from_euler(SWING_END_ROT) * rest.basis, rest.origin + SWING_END_POS)
	var t := view.create_tween()
	t.tween_property(view, "transform", _ready_pose(view, 1.0), maxf(windup, 0.04)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(view, "transform", struck, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_melee_hit)
	t.tween_property(view, "transform", rest, maxf(0.12, w.fire_interval - w.windup - 0.1) * 0.8).set_trans(Tween.TRANS_SINE)


func _melee_hit() -> void:
	var w := _h.weapon
	var ch := _h.character()
	if w == null or (ch != null and ch.is_staggered()):
		return  # parato a tempo: il colpo non arriva
	var cam := _h.camera()
	var origin := cam.global_position
	var forward := -cam.global_basis.z
	var reach := w.reach + BlockRules.CHARGE_REACH * _swing_charge
	var rays := 1 if w.sweep_deg <= 0.0 else 5
	var best := {}
	for i in rays:
		var a := 0.0 if rays == 1 else deg_to_rad(lerpf(-w.sweep_deg / 2.0, w.sweep_deg / 2.0, float(i) / float(rays - 1)))
		var dir := forward.rotated(cam.global_basis.y, a)
		var hit := _h.ray(origin, origin + dir * reach)
		if hit.is_empty():
			continue
		# chi si può ferire vince su un muro; a parità, il più vicino al centro
		var hurts: bool = (hit.collider as Object).has_method(&"take_hit")
		if best.is_empty() or (hurts and not best["hurts"]):
			best = {"hit": hit, "dir": dir, "hurts": hurts}
	if not best.is_empty():
		var damage := BlockRules.charged_damage(w.damage, _swing_charge)
		var impulse := w.impulse * (1.0 + (BlockRules.CHARGE_IMPULSE - 1.0) * _swing_charge)
		_w.apply_hit(best["hit"], best["dir"], damage, impulse)
		if _swing_charge > 0.6:
			_w.shake(0.08)
