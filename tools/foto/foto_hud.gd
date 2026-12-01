extends Node
## Foto dell'HUD e dell'inventario per la PR (non fa parte del gioco).
## Uso: si aggiunge per una volta come autoload (override.cfg, non committato)
## e si avvia il gioco con uno schermo, anche finto (xvfb-run). Esce da solo.

const OUT := "user://foto_hud/"

var _frames := 0
var _player: Character
var _screen: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _give(id: StringName, owner_of: StringName = &"") -> ItemInstance:
	var def := ItemDefinition.find(id)
	if def == null:
		return null
	var item: ItemInstance = get_tree().root.get_node("WorldState").items.create(def, owner_of)
	Inventory.transfer(item, null, _player.inventory, &"player", 0.0)
	return item


func _shot(file: String) -> void:
	var img := get_tree().root.get_viewport().get_texture().get_image()
	img.save_png(OUT + file + ".png")
	print("foto: ", ProjectSettings.globalize_path(OUT + file + ".png"))


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 60:
		_player = get_tree().get_first_node_in_group(&"player") as Character
		var bag := _give(&"zaino")
		_player.equip(bag, AgentState.SLOT_BACK)
		_give(&"pistola")
		_give(&"accetta")
		_give(&"mela")
		_give(&"mela")
		_give(&"legna")
		_give(&"porcino")
		_give(&"coltello", &"rosa")
		_give(&"scatola_proiettili")
		_give(&"castagna")
		_give(&"chiave_casa_giocatore")
		_player.equip(_player.agent.hotbar.item_at(0))
		_player.agent.condition.health = 62.0
		for c in _player.get_children():
			if c.has_method(&"open_container"):
				_screen = c
	elif _frames == 200:
		_shot("hud")
	elif _frames == 210:
		var box := Inventory.create(&"comodino_rosa", 20.0, 8)
		var w: Node = get_tree().root.get_node("WorldState")
		for id: StringName in [&"foto_nonno", &"chiave_casa_rosa", &"genziana"]:
			var def := ItemDefinition.find(id)
			if def != null:
				Inventory.transfer(w.items.create(def, &"rosa"), null, box, &"rosa", 0.0)
		_screen.open_container(box, "Comodino di Rosa")
	elif _frames == 320:
		_shot("inventario")
	elif _frames == 330:
		_screen.call(&"_inspect", _player.agent.hotbar.item_at(1))
	elif _frames == 420:
		_shot("vista_3d")
		_screen.close()
		var panel := AudioSettingsPanel.new()
		get_tree().root.add_child(panel)
		panel.toggle()
		panel.get(&"_tabs").current_tab = 2
	elif _frames == 480:
		_shot("comandi")
		get_tree().quit()
