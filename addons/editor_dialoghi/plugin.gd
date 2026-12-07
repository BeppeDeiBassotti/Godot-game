@tool
extends EditorPlugin
## La scheda «Dialoghi» in alto nell'editor di Godot, accanto a 2D, 3D, Script e AssetLib.
## Si accende da Progetto > Impostazioni del progetto > Plugin (è già acceso nel progetto).

const MAIN := preload("res://addons/editor_dialoghi/editor_main.gd")

var _main: Control


func _enter_tree() -> void:
	_main = MAIN.new()
	_main.name = "EditorDialoghi"
	_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(_main)
	_make_visible(false)


func _exit_tree() -> void:
	if is_instance_valid(_main):
		_main.queue_free()


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if is_instance_valid(_main):
		_main.visible = visible


func _get_plugin_name() -> String:
	return "Dialoghi"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon(&"RichTextEffect", &"EditorIcons")
