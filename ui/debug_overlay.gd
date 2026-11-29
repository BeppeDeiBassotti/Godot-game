extends CanvasLayer
## Modalità debug (F3): orologio, bisogni, azione corrente e punteggi utility
## di ogni NPC, più gli indicatori del paese. Solo per sviluppo.
## TODO(milestone 2): grafo delle relazioni e memorie sopra la testa degli NPC.

@onready var label: Label = $Panel/Label


func _ready() -> void:
	visible = OS.is_debug_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		visible = not visible


func _process(_delta: float) -> void:
	if not visible:
		return
	var lines: PackedStringArray = []
	lines.append("%s   (velocità x%.0f)" % [GameClock.time.formatted(), GameClock.speed])
	lines.append("Coesione %.0f   Verità emersa %.0f" % [WorldState.cohesion(), WorldState.truth_emerged()])
	var player := get_tree().get_first_node_in_group(&"player") as Character
	if player != null and player.inventory != null:
		lines.append("Il tuo inventario: %s" % player.inventory.summary())
	var bodies: Dictionary = {}  # npc_id -> Character
	for node in get_tree().get_nodes_in_group(&"npc"):
		var c := node as Character
		if c != null:
			bodies[c.character_id] = c
	for mind: NpcMind in WorldState.minds.values():
		lines.append("")
		var doing := mind.current.display_name if mind.current != null else "-"
		lines.append("[%s] %s -> %s  (ora @%s)" % [mind.display_name, doing, mind.current_target, WorldState.npc_places.get(mind.npc_id, &"")])
		lines.append("  soddisfazione: %.0f  (tende a %.0f)   affetto verso di te: %.0f" % [mind.satisfaction, mind.satisfaction_target(), mind.relationship_with(&"player").affection])
		var needs: PackedStringArray = []
		for n: Need in mind.needs.values():
			needs.append("%s %.0f" % [n.id, n.value])
		lines.append("  bisogni: " + ", ".join(needs))
		var scores: PackedStringArray = []
		for id: StringName in mind.last_scores:
			scores.append("%s %.2f" % [id, mind.last_scores[id]])
		lines.append("  utility: " + ", ".join(scores))
		lines.append("  ricordi: %d" % mind.memory.memories.size())
		var body: Character = bodies.get(mind.npc_id)
		if body != null and body.inventory != null:
			var anim_name: StringName = body.model.anim.assigned_animation if body.model != null else &""
			lines.append("  inventario: %s   animazione: %s" % [body.inventory.summary(), anim_name])
	lines.append("")
	lines.append("F3 nascondi · E raccogli/parla · G posa · Esc libera il mouse")
	label.text = "\n".join(lines)
