class_name AudioSettingsPanel
extends CanvasLayer
## Pannello semplice dei volumi (F10): generale, ambiente, effetti, campane.
## Si crea da codice (come il dialogo) e blocca i comandi del giocatore finché è aperto.
## I valori sono in AudioSettings e vengono salvati da Audio a ogni modifica.

const LOCK_SOURCE := &"impostazioni_audio"

var _player: Node
var _sliders: Dictionary = {}  # StringName -> HSlider


func _init() -> void:
	layer = 60
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var title := Label.new()
	title.text = "Audio"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	for c: Dictionary in AudioSettings.CATEGORIES:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = c["label"]
		label.custom_minimum_size = Vector2(100, 0)
		row.add_child(label)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value = Audio.settings.get_volume(c["id"])
		slider.value_changed.connect(func(v: float) -> void: Audio.set_volume(c["id"], v))
		row.add_child(slider)
		_sliders[c["id"]] = slider
		box.add_child(row)
	var hint := Label.new()
	hint.text = "F10 o Esc: chiudi"
	hint.modulate = Color(1, 1, 1, 0.6)
	box.add_child(hint)


func is_open() -> bool:
	return visible


func toggle() -> void:
	if visible:
		close()
		return
	_player = get_tree().get_first_node_in_group(&"player")
	if _player != null and _player.has_method("controls_locked") and _player.controls_locked():
		return  # un'altra interfaccia è già aperta
	for id: StringName in _sliders:
		(_sliders[id] as HSlider).set_value_no_signal(Audio.settings.get_volume(id))
	visible = true
	if _player != null and _player.has_method("lock_controls"):
		_player.lock_controls(LOCK_SOURCE, true)


func close() -> void:
	visible = false
	if _player != null and is_instance_valid(_player) and _player.has_method("lock_controls"):
		_player.lock_controls(LOCK_SOURCE, false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
