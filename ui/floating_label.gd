class_name FloatingLabel
extends RefCounted
## La scritta che galleggia sopra abitanti, animali e oggetti (porte, stufe,
## contenitori): stessa grandezza per tutti. Da vicino è piccola e cresce un po'
## con la distanza, così sullo schermo resta più o meno uguale. Quelle degli
## abitanti si leggono anche da lontano, le altre solo da vicino.

const FONT_SIZE := 32
const OUTLINE := 6
const PIXEL := 0.003
## Fattore della grandezza: da vicino, quanto cresce per metro e il massimo (da lontano).
const NEAR := 0.6
const PER_METER := 0.035
const MAX := 2.2
## Oltre questa distanza le scritte degli animali e degli oggetti non si vedono.
const NEAR_ONLY_RANGE := 12.0


## Una scritta nuova, già con lo stile comune. `near_only`: si vede solo da vicino.
static func make(near_only: bool = true) -> Label3D:
	var label := Label3D.new()
	style(label, near_only)
	return label


static func style(label: Label3D, near_only: bool = true) -> void:
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = FONT_SIZE
	label.outline_size = OUTLINE
	label.pixel_size = PIXEL * NEAR
	label.visibility_range_end = NEAR_ONLY_RANGE if near_only else 0.0


## Da chiamare a ogni frame mentre la scritta si vede: la grandezza segue la distanza.
static func fit(label: Label3D) -> void:
	if label == null or not label.visible or not label.is_inside_tree():
		return
	var cam := label.get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := cam.global_position.distance_to(label.global_position)
	var size := PIXEL * clampf(NEAR + PER_METER * d, NEAR, MAX)
	# cambiare la grandezza rifà la scritta: solo se cambia di più del 3% (non si vede)
	if absf(size - label.pixel_size) > label.pixel_size * 0.03:
		label.pixel_size = size
