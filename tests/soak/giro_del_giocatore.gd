extends SceneTree
## Giro di prova del giocatore: sulla scena vera del paese fa quello che farebbe una
## persona con le mani sulla tastiera, ma a caso e in fretta. Parla con ogni abitante
## scegliendo righe a caso (a mani vuote, armato, con roba d'altri, con i soldi, alla
## porta), usa ogni mobile, apre ogni contenitore e ogni finestra, salva e ricarica.
## Fallisce se una battuta esce rotta (segnaposto rimasti, vuota), se un menu resta
## senza righe o se compare un errore di script. Vedi tests/soak/README.md.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/giro_del_giocatore.gd -- giri=6 seme=1

const SETTLE_FRAMES := 90
## Pezzi che in una battuta finita non devono esserci: segnaposto, varianti, registri.
const BROKEN := ["{", "}", "[[", "]]", "<<", ">>", "((", "))", "|", "  ", " ,", " . ", "<null>"]
## "Null" scritto da un segnaposto vuoto: solo come parola intera ("Nulla" va bene).
const NULL_WORD := "\\bNull\\b"
## Cosa scrive il giocatore quando il campo c'è.
const TYPED := [
	"sì volentieri", "no, non posso", "l'ho trovato in piazza ieri sera", "me l'ha dato Rosa",
	"è mio", "ti do 3 euro", "è troppo caro", "affare fatto", "asdf qwerty", "",
	"non sono affari tuoi", "te lo rendo subito", "vaffanculo", "sei bellissima",
]
## Cosa ha addosso nei vari giri: [in mano, in tasca...].
const KITS := [
	[],
	[&"pistola"],
	[&"foto_ginevra", &"cassa_osteria", &"lettera_ines"],
	[&"coltello", &"porcino", &"legna", &"patata", &"mela"],
	[&"diario_parroco", &"taccuino_giulia", &"foto_squadra_1974"],
	[&"fucile", &"granata", &"castagna", &"genziana", &"cipolla", &"cavolo"],
	[&"canna", &"grappa", &"sigaretta", &"pipa", &"trinciato", &"cocaina"],
]
## Conciato in modi diversi a ogni giro (scheda 16): sobrio, ubriaco, fatto, strafatto.
const HIGHS: Array[StringName] = [&"", &"grappa", &"canna", &"metanfetamina", &"cocaina"]

var rounds := 6
var steps := 40
var seed_value := 1
var echo := false
var _frame := 0
var _phase := 0
var _rng := RandomNumberGenerator.new()
var _problems: Array[String] = []
var _lines := 0
var _menus := 0
var _typed := 0
var _kinds: Dictionary = {}
var _situations: Dictionary = {}
## Quante volte ognuno ha detto la stessa battuta nello stesso giorno di gioco:
## "chi|giorno" -> {battuta -> volte} (scheda 19, P5). Solo conto, non fa fallire.
var _said_today: Dictionary = {}
## Con `ripetute=N` il giro fallisce se una battuta lunga torna più di N volte in un giorno.
var max_repeats := 0
var _fixtures := 0
var _containers := 0
var _wait := 0
var _round := 0


var _door_left_open := NodePath()


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("giri="):
			rounds = int(arg.substr(5))
		elif arg.begins_with("seme="):
			seed_value = int(arg.substr(5))
		elif arg == "stampa=1":
			echo = true
		elif arg.begins_with("ripetute="):
			max_repeats = int(arg.substr(9))
		elif arg.begins_with("passi="):
			steps = int(arg.substr(6))
	_rng.seed = seed_value
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_frame += 1
	if _frame < SETTLE_FRAMES:
		return false
	if _wait > 0:
		_wait -= 1
		return false
	match _phase:
		0:
			# un giro per volta, con qualche ora in mezzo: cambiano umore, impegni, saluti
			_talk_round(_round, _round % 3 == 2)
			root.get_node(^"GameClock").time.total_hours += 5.0
			_keep_alive()
			_round += 1
			_wait = 20
			if _round < rounds:
				return false
		1:
			_use_fixtures()
		2:
			_open_containers()
		3:
			_open_windows()
		4:
			_close_windows()
		5:
			_save()
		6:
			_load()
		7:
			_check_loaded()
			_wait = 30
		8:
			_talk_round(0, false)
		_:
			_report()
			quit(0 if _problems.is_empty() else 1)
			return true
	_phase += 1
	return false


func _world() -> Node:
	return root.get_node(^"WorldState")


func _player() -> Node3D:
	return get_first_node_in_group(&"player") as Node3D


func _npcs() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in get_nodes_in_group(&"npc"):
		if node.get(&"mind") != null:
			out.append(node)
	return out


func _problem(text: String) -> void:
	if not _problems.has(text):
		_problems.append(text)


# --- Dialoghi ---------------------------------------------------------------

## Il giro non deve finire perché il giocatore muore di fame mentre il tempo salta.
func _keep_alive() -> void:
	var agent: AgentState = _player().get(&"agent")
	for need: Need in agent.needs.values():
		need.value = 90.0


func _talk_round(r: int, at_door: bool) -> void:
	var player := _player()
	var world := _world()
	_dress(player, KITS[r % KITS.size()])
	var agent: AgentState = player.get(&"agent")
	agent.money = 5 + 40 * (r % 3)
	agent.condition.effects.clear()
	var high := HIGHS[r % HIGHS.size()]
	for i in (2 if high == &"grappa" else 1):
		SubstanceRules.take(agent.condition, high, root.get_node(^"GameClock").time.total_hours)
	_seed(world, r)
	for npc in _npcs():
		var mind: NpcMind = npc.get(&"mind")
		if world.minds.get(mind.npc_id) == null or mind.is_knocked_out():
			continue
		player.global_position = npc.global_position + Vector3(1.2, 0.0, 0.0)
		var box: Node = get_first_node_in_group(&"dialogue_box")
		if box == null:
			box = (load("res://ui/dialogue_box.tscn") as PackedScene).instantiate()
			current_scene.add_child(box)
		if box.is_open():
			box.close()
		# il giro spara e trova morti: chi è terrorizzato o cammina di fretta non si ferma
		# (TalkGate, provato in scene_recitate). Qui si provano i dialoghi: lo si calma.
		mind.reaction_watch.erase("status")
		(npc as CharacterBody3D).velocity = Vector3.ZERO
		box.start(npc, player, at_door)
		if not box.is_open():
			_problem("%s: il dialogo non si apre (giro %d)" % [mind.npc_id, r])
			continue
		if box.get(&"scene_view") != null:
			box.close()  # è partita una scena scritta: la prova a parte scena_ink_in_gioco.gd
			continue
		_converse(box, mind, r)
		box.close()


## Mette in scena le righe che a caso non escono quasi mai: una voce da raccontare e da
## verificare (dal secondo giro), qualcuno che ha voglia di invitare il giocatore (dal terzo).
func _seed(world: Node, r: int) -> void:
	var now: float = root.get_node(^"GameClock").time.total_hours
	if r == 1:
		var m := Memory.new()
		m.id = &"giro_voce"
		m.subject = &"ernesto"
		m.verb = &"stole_from"
		m.object = &"rosa"
		m.place = &"osteria"
		m.game_time = now
		m.source = Memory.Source.HEARD
		m.heard_from = &"giulia"
		m.reliability = 0.7
		m.emotional_weight = -40.0
		world.player_knowledge.hear(m)
	if r >= 2:
		for id: StringName in world.minds:
			var mind: NpcMind = world.minds[id]
			if mind.intentions.toward(AgentState.PLAYER_ID) != null:
				continue
			var want := Intention.new()
			want.kind = Intention.BE_WITH
			want.toward = AgentState.PLAYER_ID
			want.strength = 0.8
			want.born_day = int(now / 24.0)
			mind.intentions.held.append(want)


func _converse(box: Node, mind: NpcMind, r: int) -> void:
	var who := "%s giro %d" % [mind.npc_id, r]
	for i in steps:
		var session: DialogueSession = box.session
		if session == null:
			return
		# solo se ha parlato davvero: aprire un elenco ("Chiedi di…", "Indietro") lascia a
		# schermo la battuta di prima, che non è una battuta ridetta
		if i == 0 or box._typing:
			_check_line(session.npc_line, who, session.last_situation)
		box._finish_typing()
		# una battuta lunga va su più pagine: finché non le ha lette tutte la finestra non
		# accetta risposte (se no il giro resta fermo sulla stessa battuta e la conta 40 volte)
		while box._more_pages():
			box._next_page()
			box._finish_typing()
		if session.over:
			return
		var options: Array = box._choices
		if options.is_empty():
			_problem("%s: menu senza righe (dopo \"%s\")" % [who, session.npc_line])
			return
		_menus += 1
		for o: DialogueOption in options:
			_check_label(o.label, who)
			_kinds[DialogueOption.Kind.keys()[o.kind]] = true
		if session.can_type() and _rng.randf() < 0.5:
			_typed += 1
			box._on_answer_written(TYPED[_rng.randi() % TYPED.size()])
			continue
		# di rado se ne va: più spesso prova le altre righe
		var pick := _rng.randi() % options.size()
		var o: DialogueOption = options[pick]
		if o.kind == DialogueOption.Kind.CHOICE and o.choice != null and o.choice.ends_dialogue and _rng.randf() < 0.8 and options.size() > 1:
			pick = (pick + 1) % options.size()
		if echo:
			print("      > ", (options[pick] as DialogueOption).label)
		box.choose(pick)


func _check_line(line: String, who: String, situation: StringName) -> void:
	_lines += 1
	_situations[situation] = true
	if echo:
		print("  [%s] %s: %s" % [situation, who, line])
	if line.strip_edges() == "":
		_problem("%s: battuta vuota (situazione \"%s\")" % [who, situation])
		return
	if line.split(" ", false).size() >= VoiceCoverage.SHORT:
		var day := int(float(root.get_node(^"GameClock").time.total_hours) / 24.0) + 1
		var today: Dictionary = _said_today.get_or_add("%s|%d" % [who.get_slice(" ", 0), day], {})
		today[line] = int(today.get(line, 0)) + 1
	if _lower_after_stop(line):
		_problem("%s: minuscola dopo il punto [%s]: %s" % [who, situation, line])
	for bit: String in BROKEN:
		if line.contains(bit):
			_problem("%s: battuta rotta (\"%s\") [%s]: %s" % [who, bit, situation, line])
			return
	if RegEx.create_from_string(NULL_WORD).search(line) != null:
		_problem("%s: battuta rotta (\"Null\") [%s]: %s" % [who, situation, line])


func _lower_after_stop(line: String) -> bool:
	for i in range(1, line.length() - 2):
		if ".!?".contains(line[i]) and line[i + 1] == " " and line[i - 1] != ".":
			var c := line[i + 2]
			if c != c.to_upper():
				return true
	return false


func _check_label(label: String, who: String) -> void:
	if label.strip_edges() == "":
		_problem("%s: riga del menu vuota" % who)
	for bit: String in ["{", "}", "[[", "]]", "((", "))", "<null>"]:
		if label.contains(bit):
			_problem("%s: riga del menu rotta: %s" % [who, label])


## Mette addosso al giocatore gli oggetti del giro (il primo in mano), di padroni diversi.
func _dress(player: Node3D, kit: Array) -> void:
	var world := _world()
	var inventory: Inventory = player.get(&"inventory")
	var agent: AgentState = player.get(&"agent")
	for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
		agent.unequip(slot)
	for item: ItemInstance in inventory.items.duplicate():
		if item != inventory.capacity_item:
			Inventory.consume(item, inventory, AgentState.PLAYER_ID, 0.0)
	var owners: Array = world.minds.keys()
	var first := true
	for id: StringName in kit:
		var def := load("res://data/items/%s.tres" % id) as ItemDefinition
		if def == null:
			_problem("oggetto che non esiste: %s" % id)
			continue
		var owner_id: StringName = owners[_rng.randi() % owners.size()] if not owners.is_empty() else &""
		var item: ItemInstance = world.items.create(def, owner_id)
		if not Inventory.transfer(item, null, inventory, AgentState.PLAYER_ID, 0.0):
			continue
		if first:
			agent.equip(item, AgentState.SLOT_MAIN)
			first = false


# --- Mobili, contenitori, finestre -----------------------------------------

func _use_fixtures() -> void:
	# nell'attesa dopo le chiacchiere un abitante può essere venuto lui a parlare
	# (NpcApproach): qui si provano i mobili, quel dialogo si chiude
	var open_box: Node = get_first_node_in_group(&"dialogue_box")
	if open_box != null and open_box.is_open():
		open_box.close()
	var player := _player()
	var agent: AgentState = player.get(&"agent")
	var world := _world()
	for node in get_nodes_in_group(&"mobili_uso"):
		for need: Need in agent.needs.values():
			need.value = 20.0
		var hint: String = node.interaction_hint()
		if hint == "":
			_problem("mobile senza suggerimento: %s" % node.name)
		node.interact(player)
		if world.player_doing == null:
			_problem("il mobile %s non fa partire niente con i bisogni bassi" % node.name)
		node.interact(player)
		if world.player_doing != null:
			_problem("il mobile %s non si ferma" % node.name)
		_fixtures += 1
	if player.controls_locked():
		_problem("comandi rimasti bloccati dopo i mobili: %s" % [player.get(&"_locks")])
	if absf(root.get_node(^"GameClock").speed - 1.0) > 0.01:
		_problem("il tempo non è tornato normale dopo i mobili")


func _open_containers() -> void:
	var player := _player()
	# l'osteria deve avere qualcosa da vendere: i mobili di Rosa lì (WorldState.stock_of)
	var stock := 0
	var world := root.get_node(^"WorldState")
	for id: StringName in world.containers:
		var c: Dictionary = world.containers[id]
		if c["owner"] == &"rosa" and c["place"] == &"osteria":
			stock += (c["inventory"] as Inventory).items.size()
	if stock == 0:
		_problem("l'osteria non ha niente da vendere (nessun mobile di Rosa con della roba)")
	for node in get_nodes_in_group(&"contenitori"):
		# un oggetto scritto nel contenuto che non esiste si salterebbe in silenzio
		for id: StringName in node.content_ids:
			if not ResourceLoader.exists("res://data/items/%s.tres" % id):
				_problem("%s contiene \"%s\", che non esiste in data/items/" % [node.container_id, id])
		if node.is_locked():
			continue
		node.interact(player)
		_containers += 1
		var screen := _find(player, "InventoryScreen")
		if screen != null and screen.has_method("close"):
			screen.close()


func _open_windows() -> void:
	for action: StringName in [&"inventory", &"notebook"]:
		_press(action)
		_press(action)
	_press(&"toggle_debug")
	_press(&"toggle_debug")
	_press(&"ui_cancel")
	_wait = 5


func _close_windows() -> void:
	_press(&"ui_cancel")
	paused = false
	_wait = 5


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _find(under: Node, type_name: String) -> Node:
	for child in under.get_children():
		var script: Script = child.get_script()
		if script != null and script.get_global_name() == type_name:
			return child
	return null


# --- Salva e carica ---------------------------------------------------------

func _save() -> void:
	paused = false
	# ogni porta ha il suo nome nel salvataggio: due uguali si scambierebbero lo stato
	var seen: Dictionary = {}
	for door in root.get_tree().get_nodes_in_group(&"porte"):
		if door.has_method(&"state_id"):
			if seen.has(door.state_id()):
				_problem("due porte con lo stesso nome nel salvataggio: %s" % door.state_id())
			seen[door.state_id()] = true
	# una porta lasciata aperta deve ritrovarsi aperta dopo il caricamento
	for door in root.get_tree().get_nodes_in_group(&"porte"):
		if door.has_method(&"state_id") and not door.is_open() and not door.is_locked() and not door.sealed:
			door.open()
			if door.is_open():
				_door_left_open = door.get_path()
				break
	var saves := root.get_node(^"SaveSystem")
	if not saves.save_game("giro_di_prova"):
		_problem("il salvataggio non riesce")


func _load() -> void:
	var saves := root.get_node(^"SaveSystem")
	saves.load_game("giro_di_prova")
	_wait = 20


func _check_loaded() -> void:
	if _door_left_open.is_empty():
		_problem("nessuna porta da lasciare aperta per la prova del salvataggio")
		return
	var door: Node = root.get_node_or_null(_door_left_open)
	if door == null or not door.is_open():
		_problem("la porta %s era aperta al salvataggio e dopo il caricamento è chiusa" % _door_left_open)


func _report() -> void:
	print("=== Giro del giocatore: %d battute, %d menu, %d frasi scritte, %d mobili, %d contenitori ===" % [_lines, _menus, _typed, _fixtures, _containers])
	var kinds: Array = _kinds.keys()
	kinds.sort()
	print("  righe viste: ", ", ".join(PackedStringArray(kinds)))
	var missing: Array[String] = []
	for k: String in DialogueOption.Kind.keys():
		if not _kinds.has(k):
			missing.append(k)
	print("  righe mai viste: ", ", ".join(PackedStringArray(missing)))
	var situations: Array = _situations.keys()
	situations.sort()
	print("  situazioni dette: %d" % situations.size())
	_report_repeats()
	if _problems.is_empty():
		print("  Nessun problema.")
	for p in _problems:
		print("  PROBLEMA: ", p)


## Le battute che uno ha ridetto uguali nello stesso giorno: quante, chi di più, le peggiori.
func _report_repeats() -> void:
	var long_lines := 0
	var again := 0
	var worst: Array = []
	var by_who: Dictionary = {}
	for key: String in _said_today:
		var who := key.get_slice("|", 0)
		var today: Dictionary = _said_today[key]
		for line: String in today:
			var times: int = today[line]
			long_lines += times
			if times < 2:
				continue
			again += times - 1
			by_who[who] = int(by_who.get(who, 0)) + times - 1
			worst.append([times, who, line])
			if max_repeats > 0 and times > max_repeats:
				_problem("%s: la stessa battuta %d volte in un giorno: %s" % [who, times, line])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else str(a[2]) < str(b[2]))
	print("  battute ridette uguali nello stesso giorno: %d su %d (%.1f%%)" % [again, long_lines, 100.0 * again / maxi(1, long_lines)])
	var names: Array = by_who.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return by_who[a] > by_who[b] if by_who[a] != by_who[b] else a < b)
	var parts: PackedStringArray = []
	for n: String in names.slice(0, 6):
		parts.append("%s %d" % [n, by_who[n]])
	if not parts.is_empty():
		print("  chi si ripete di più: ", ", ".join(parts))
	for w: Array in worst.slice(0, 8):
		print("    %d volte, %s: %s" % [w[0], w[1], w[2]])
