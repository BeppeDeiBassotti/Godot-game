extends SceneTree

var frames := 0
var npc: Node3D
var player: Node3D
var box

func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")

func _labels() -> String:
	var out := []
	for o in box._choices:
		out.append(o.label)
	return " | ".join(out)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 60:
		for n in get_nodes_in_group(&"npc"):
			if n.mind.npc_id == &"ernesto":
				npc = n
		player = get_first_node_in_group(&"player")
		npc.mind.relationship_with(&"player").trust = 25.0
		npc.mind.current = null
		player.global_position = npc.global_position + Vector3(1.6, 0.3, 1.6)
		npc.interact(player)
		box = get_first_node_in_group(&"dialogue_box")
	if frames == 70:
		box._finish_typing()
		print("radice: ", box.session.npc_line, " -> ", _labels())
		get_root().get_texture().get_image().save_png("/tmp/claude-0/scr/arg1.png")
		box.choose(1)
	if frames == 80:
		box._finish_typing()
		print("risposta: ", box.session.npc_line, " -> ", _labels())
		get_root().get_texture().get_image().save_png("/tmp/claude-0/scr/arg2.png")
		box.choose(0)
	if frames == 90:
		box._finish_typing()
		print("seguito: ", box.session.npc_line, " -> ", _labels())
		box.choose(box._choices.size() - 1)
	if frames == 95:
		print("radice2: ", _labels())
		for i in box._choices.size():
			if box._choices[i].kind == 3:
				box.choose(i)
				break
	if frames == 100:
		print("persone: ", _labels())
		box.choose(1)
	if frames == 110:
		box._finish_typing()
		print("opinione: ", box.session.npc_line, " -> ", _labels())
		get_root().get_texture().get_image().save_png("/tmp/claude-0/scr/arg3.png")
		box.close()
		print("locked: ", player.controls_locked(), " sa: ", box.session == null)
		return true
	return false
