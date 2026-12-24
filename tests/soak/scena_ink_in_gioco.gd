extends SceneTree
## La scena in Ink di Bill ("Sei anni") nella finestra di dialogo vera: sulla scena del
## paese mette Bill sotto la sua tettoia, dà al giocatore l'indizio dei disegni, gli
## parla, controlla che parta la scena al posto del saluto, sceglie "Per cosa, allora?" e
## "Buona fortuna, Bill.", chiude e controlla che il registro delle scene la ricordi, che
## l'indizio della lattina sia arrivato e che parlandogli di nuovo la scena non riparta.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/scena_ink_in_gioco.gd

const SETTLE_FRAMES := 90
var _frame := 0
var _problems: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_frame += 1
	if _frame < SETTLE_FRAMES:
		return false
	_run()
	for p in _problems:
		print("PROBLEMA: ", p)
	print("Scena in Ink nel gioco: ", "ok" if _problems.is_empty() else "%d problemi" % _problems.size())
	quit(0 if _problems.is_empty() else 1)
	return true


func _run() -> void:
	var world := root.get_node(^"WorldState")
	var clock := root.get_node(^"GameClock")
	var player := get_first_node_in_group(&"player") as Node3D
	var bill: Node3D = null
	for node in get_nodes_in_group(&"npc"):
		if node.get(&"mind") != null and node.mind.npc_id == &"bill":
			bill = node
	if bill == null or player == null:
		_problems.append("manca Bill o il giocatore")
		return
	# mezzogiorno, sotto la tettoia, con i disegni visti
	clock.time.total_hours = floorf(clock.time.total_hours / 24.0) * 24.0 + 12.0
	world.npc_places[&"bill"] = &"riparo_bill"
	world.player_knowledge.meet(&"bill", 12.0)
	world.player_knowledge.find_clue(&"disegni_di_bill", clock.time.total_hours, "prova")
	player.global_position = bill.global_position + Vector3(1.2, 0.0, 0.0)
	var box: Node = get_first_node_in_group(&"dialogue_box")
	if box == null:
		box = (load("res://ui/dialogue_box.tscn") as PackedScene).instantiate()
		current_scene.add_child(box)
	box.start(bill, player)
	if box.scene_view == null:
		_problems.append("parlando a Bill non parte la scena (scene_view vuota)")
		return
	var shown: Array[String] = []
	_read_all(box, shown)
	if not _choose(box, "Per cosa, allora?"):
		return
	_read_all(box, shown)
	if not _choose(box, "Buona fortuna"):
		return
	_read_all(box, shown)
	for line in shown:
		print("  ", line)
	if not box.scene_view.run.is_over():
		_problems.append("dopo «Buona fortuna» la scena non è finita")
	box.close()
	var ending: StringName = world.scenes.ending_of(&"sei_anni")
	if ending != &"trentotto_e_venti":
		_problems.append("il registro dice «%s» invece di «trentotto_e_venti»" % ending)
	if not world.player_knowledge.has_clue(&"lattina_alla_fermata"):
		_problems.append("il finale non ha dato l'indizio della lattina")
	box.start(bill, player)
	if box.scene_view != null:
		_problems.append("la scena è ripartita: dovrebbe vivere una volta sola")
	elif not box.is_open():
		_problems.append("la seconda volta il dialogo di sempre non si apre")
	box.close()


## Fa scorrere tutte le battute in coda, segnandole.
func _read_all(box: Node, shown: Array[String]) -> void:
	var guard := 0
	while guard < 40:
		guard += 1
		shown.append(box.line_label.text)
		box.scene_view.advance()  # finisce di scrivere
		if box.scene_view._queue.is_empty():
			return
		box.scene_view.advance()  # passa alla prossima


func _choose(box: Node, starts_with: String) -> bool:
	var buttons: Array[Node] = box.choices_box.get_children()
	for i in buttons.size():
		var b := buttons[i] as Button
		if b != null and not b.is_queued_for_deletion() and b.text.contains(starts_with):
			box.choose(i)
			return true
	var texts: PackedStringArray = []
	for b in buttons:
		texts.append((b as Button).text)
	_problems.append("manca la riga «%s» (righe: %s)" % [starts_with, " | ".join(texts)])
	return false
