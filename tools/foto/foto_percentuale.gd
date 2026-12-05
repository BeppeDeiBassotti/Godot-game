extends Node
## Foto della finestra di dialogo con la percentuale di riuscita (non fa parte del gioco).
## Uso: si aggiunge per una volta come autoload (override.cfg, non committato)
## e si avvia il gioco con uno schermo, anche finto (xvfb-run), saltando il menu
## iniziale: godot --path . -- --nuova-partita. Esce da solo.

const OUT := "user://foto_percentuale/"

var _frames := 0
var _box: DialogueBox


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)


func _shot(file: String) -> void:
	var img := get_tree().root.get_viewport().get_texture().get_image()
	img.save_png(OUT + file + ".png")
	print("foto: ", ProjectSettings.globalize_path(OUT + file + ".png"))


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 90:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		var npc: Node3D = null
		for n in get_tree().current_scene.find_children("*", "CharacterBody3D", true, false):
			if n is Npc and (n as Npc).mind != null and (n as Npc).mind.npc_id == &"rosa":
				npc = n
		if npc == null or player == null:
			print("foto: manca Rosa o il giocatore")
			get_tree().quit(1)
			return
		# qualcosa da calmare, così compare anche la riga "(Calma)"
		(npc as Npc).mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(25.0)
		WorldState.player_knowledge.knows_everyone = true
		player.global_position = npc.global_position + Vector3(1.2, 0.0, 0.0)
		DialogueBox.open_for(npc, player)
		_box = get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
	elif _frames == 150 and _box != null:
		_box._finish_typing()
		_box.session.view = DialogueSession.View.PRESS
		_box._show_choices()
	elif _frames == 170:
		_shot("registro")
	elif _frames == 175 and _box != null:
		# i motivi sotto la finestra, come passando col mouse sulla riga della minaccia
		for b in _box.choices_box.get_children():
			if (b as Button).text.contains("Minaccia"):
				(b as Button).mouse_entered.emit()
	elif _frames == 185:
		_shot("motivi")
		get_tree().quit()
