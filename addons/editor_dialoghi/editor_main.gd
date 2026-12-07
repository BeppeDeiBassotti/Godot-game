@tool
extends VBoxContainer
## La scheda «Dialoghi»: in alto l'abitante e il pulsante Salva, sotto tre pagine.
##   Frasi      le frasi per situazione (tools/voci/testi/<abitante>.json)
##   Argomenti  le domande del menu, ad albero (tools/argomenti/testi/<abitante>.json)
##   Scene      le scene in Ink a riquadri e frecce (data/dialogue/ink/*.ink)
##   Parole     le parolacce, gli insulti e le parole volgari, per tutti (data/dialogue/parole.tres)
## Salva riscrive i file di dati e i .tres che usa il gioco (DialogueSources): niente
## codice da toccare. Poi si porta tutto su GitHub con GitHub Desktop, come sempre.

const LinesPage := preload("res://addons/editor_dialoghi/lines_page.gd")
const TopicsPage := preload("res://addons/editor_dialoghi/topics_page.gd")
const ScenesPage := preload("res://addons/editor_dialoghi/scenes_page.gd")
const WordsPage := preload("res://addons/editor_dialoghi/words_page.gd")

var _npc_menu: OptionButton
var _status: Label
var _tabs: TabContainer
var _lines: Control
var _topics: Control
var _scenes: Control
var _words: Control
var _npcs: Array[StringName] = []


func _ready() -> void:
	var bar := HBoxContainer.new()
	add_child(bar)
	var who := Label.new()
	who.text = "Abitante:"
	bar.add_child(who)
	_npc_menu = OptionButton.new()
	_npc_menu.custom_minimum_size.x = 160
	_npc_menu.item_selected.connect(_on_npc_selected)
	bar.add_child(_npc_menu)
	var save := Button.new()
	save.text = "Salva"
	save.tooltip_text = "Salva frasi, argomenti e scena, e aggiorna i dati del gioco (Ctrl+S non basta: usa questo)."
	save.pressed.connect(save_all)
	bar.add_child(save)
	var reload := Button.new()
	reload.text = "Ricarica"
	reload.tooltip_text = "Rilegge i file da disco, perdendo le modifiche non salvate."
	reload.pressed.connect(_reload)
	bar.add_child(reload)
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	bar.add_child(_status)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_tabs)
	_lines = LinesPage.new()
	_lines.name = "Frasi"
	_tabs.add_child(_lines)
	_topics = TopicsPage.new()
	_topics.name = "Argomenti"
	_tabs.add_child(_topics)
	_scenes = ScenesPage.new()
	_scenes.name = "Scene"
	_tabs.add_child(_scenes)
	_words = WordsPage.new()
	_words.name = "Parole"
	_tabs.add_child(_words)
	for page: Control in [_lines, _topics, _scenes, _words]:
		page.connect(&"status", say)
	_topics.connect(&"open_scene", func(path: String, knot: String) -> void:
		_tabs.current_tab = _scenes.get_index()
		_scenes.call(&"show_scene", path, knot))
	_fill_npcs()


func _fill_npcs() -> void:
	_npc_menu.clear()
	_npcs = DialogueSources.editable_npcs()
	for id in _npcs:
		_npc_menu.add_item(String(id).capitalize())
	if _npcs.is_empty():
		say("Nessun abitante ha ancora i testi come dati (tools/voci/testi/).")
		return
	_npc_menu.select(0)
	_on_npc_selected(0)


func _on_npc_selected(index: int) -> void:
	var npc := _npcs[index]
	_lines.call(&"open", npc)
	_topics.call(&"open", npc)
	_scenes.call(&"open", npc)
	_words.call(&"open", npc)
	say("Aperto %s." % String(npc).capitalize())


func _reload() -> void:
	if _npc_menu.selected >= 0:
		_on_npc_selected(_npc_menu.selected)


func save_all() -> void:
	var notes := PackedStringArray()
	for page: Control in [_lines, _topics, _scenes, _words]:
		var r := String(page.call(&"save"))
		if r != "":
			notes.append(r)
	EditorInterface.get_resource_filesystem().scan()
	say(" · ".join(notes) if not notes.is_empty() else "Niente da salvare.")


func say(text: String) -> void:
	_status.text = text
	_status.tooltip_text = text
