class_name HandsHud
extends CanvasLayer
## Il testo in basso a destra delle mani in prima persona: cosa si ha in mano,
## colpi rimasti e tasti utili. Lo crea e lo aggiorna actors/player/hands.gd.

var _label: Label


func _init() -> void:
	name = "HudMani"
	_label = Label.new()
	_label.anchor_left = 1.0
	_label.anchor_right = 1.0
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_left = -420.0
	_label.offset_top = -60.0
	_label.offset_right = -16.0
	_label.offset_bottom = -12.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# Cresce verso sinistra e verso l'alto: un testo lungo non esce dallo schermo.
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)


## Riscrive il testo. `hands` è il nodo delle mani (nome, categoria, arma, colpi),
## `character` chi le porta (può mancare), `holding` se c'è un oggetto in mano.
func refresh(hands: Node, character: Character, holding: bool) -> void:
	var others := ""
	if character != null and character.inventory != null:
		others = "   (%d nell'inventario · Q/rotellina: cambia)" % character.inventory.items.size()
	if not holding:
		_label.text = "Mani vuote%s\nE: raccogli  ·  clic: pugno" % others
		return
	var display_name: String = hands.display_name
	var weapon: WeaponData = hands.weapon
	var firearm: FirearmState = hands.firearm
	var hint := "clic: usa  ·  G: posa"
	if firearm != null:
		var boxes := character.inventory.count(weapon.ammo_id) if character != null else 0
		_label.text = "%s   %s   scatole: %d%s\nclic: spara  ·  R: ricarica  ·  G: posa" % [display_name, firearm.ammo_text(), boxes, others]
		return
	if hands.category == &"cibo":
		hint = "clic: mangia  ·  G: posa"
	elif weapon == null:
		hint = "G: posa"
	_label.text = "%s%s\n%s" % [display_name, others, hint]
