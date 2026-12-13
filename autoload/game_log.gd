extends Node
## Autoload "GameLog": il registro della partita. Mentre si gioca scrive in un file tutto
## quello che succede e tutto quello che va storto, così chi sistema il gioco lo può leggere:
## errori e avvisi di Godot, abitanti incastrati (NpcNavigation → BlockDiary), abitanti che
## cambiano idea di continuo o non sanno cosa fare, scatti e lentezze, i fatti del paese
## (furti, colpi, morti, voci, regista), cosa fa ogni abitante e i suoi sensi: chi vede chi
## (e con cosa in mano), chi sente uno sparo e da quanto lontano, chi racconta cosa a chi,
## umori forti e reazioni.
## - F4: la finestra "Cosa succede" a sinistra (nascosta → eventi → tutto, anche le azioni);
##   Maiusc+F4 un abitante alla volta (cosa vede, sente, racconta e fa).
## - F8: "segna un problema": una foto dello schermo, dove sei, chi hai vicino e una frase tua.
## Il file: giocando dall'editor sta nella cartella del progetto, in registri/ (fuori da Git
## e ignorata da Godot); altrimenti in user://registri/. Un file per partita, gli ultimi
## KEEP_FILES. Senza schermo (test, CI) è spento, salvo con l'argomento --registro.
## La logica pura (righe, ripetizioni, scatti) è in sim/diagnostics/event_log.gd.

const FOLDER_IN_PROJECT := "res://registri"
const FOLDER_USER := "user://registri"
const KEEP_FILES := 20
## Oltre questa grandezza il file tiene solo i problemi (niente azioni e fatti).
const MAX_BYTES := 3000000
## Ogni quanto (secondi reali) guarda cosa fanno gli abitanti.
const WATCH_SECONDS := 0.5
## Chi resta senza un'azione per tanti secondi reali "non sa cosa fare".
const IDLE_SECONDS := 10.0
const NOTE_LOCK := &"nota_problema"
## Gli umori forti come nomi, che vanno bene per un uomo e per una donna (MoodRules.state).
const MOOD_NOUNS := {&"": "di nuovo normale", &"terrorizzato": "terrore", &"scosso": "spavento", &"arrabbiato": "rabbia"}

## Una riga nuova nel registro (la finestra F4 la mostra).
signal entry_added(entry: EventLog.Entry)

var enabled := false
var events := EventLog.new()
## Il percorso del file di questa partita (vuoto se spento).
var file_path := ""

var _file: FileAccess
var _folder := ""
var _stamp := ""
var _small := false
var _logger: _ErrorCatcher
var _frames := EventLog.FrameWatch.new()
var _flips := EventLog.FlipWatch.new()
var _watch_left := 0.0
var _seen: Dictionary = {}  # npc -> "azione|luogo"
var _idle_since: Dictionary = {}  # npc -> ms
var _moods: Dictionary = {}  # npc -> stato d'umore forte (MoodRules.state)
var _reactions: Dictionary = {}  # npc -> Reaction.serial già scritto
var _sight: Dictionary = {}  # npc -> {chi vede: true}
var _scene: Node
var _settle := 3.0
var _repeats_left := 5.0
var _written_counts: Dictionary = {}  # Entry -> conto già scritto
var _panel: CanvasLayer
var _note: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless" and not OS.get_cmdline_user_args().has("--registro"):
		return
	enabled = true
	_open_file()
	_logger = _ErrorCatcher.new()
	OS.add_logger(_logger)
	GameLogEvents.new(self).connect_all()
	GameClock.hour_changed.connect(_on_hour)
	WorldState.noise_made.connect(_on_noise)
	if WorldState.has_signal(&"npc_event"):
		WorldState.connect(&"npc_event", _on_npc_event)
	_panel = (load("res://ui/event_panel.gd") as GDScript).new(self)
	add_child(_panel)


## Aggiunge una riga al registro (la usano GameLogEvents, NpcNavigation, la nota F8).
## `who`: gli abitanti di cui parla (la finestra F4 può mostrarne uno solo, Maiusc+F4).
func add(kind: EventLog.Kind, text: String, who: Array[StringName] = []) -> void:
	if not enabled:
		return
	var e := events.add(kind, text, clock_text(), Time.get_ticks_msec(), who)
	if e == null:
		return
	_write(EventLog.file_line(e), kind)
	entry_added.emit(e)


## Le righe del registro dopo il numero `serial` (0 = le ultime EventLog.KEEP), come
## dizionari {serial, ora, chi, tipo, testo, volte}: per chi le legge da fuori (sfera di debug).
func entries_since(serial: int) -> Array[Dictionary]:
	return events.since(serial)


## Il percorso di un file compagno di questa partita, con lo stesso orario nel nome:
## companion_path("sfera", "md") = registri/sfera_<orario>.md. Vuoto se il registro è spento.
## Si cancella insieme al registro quando la partita è tra le più vecchie (KEEP_FILES).
func companion_path(prefix: String, extension: String) -> String:
	if not enabled or file_path == "":
		return ""
	return "%s/%s_%s.%s" % [_folder, prefix, _stamp, extension]


## "g2 14:05": il giorno e l'ora del gioco.
static func clock_text() -> String:
	var t := GameClock.time
	return "g%d %02d:%02d" % [t.day(), t.hour_int(), t.minute()]


func _process(delta: float) -> void:
	if not enabled:
		return
	_drain_errors()
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		_settle = 3.0  # il caricamento di una scena scatta sempre: non conta
		_seen.clear()
	if _settle > 0.0:
		_settle -= delta
	else:
		var slow := _frames.frame(delta)
		if slow != "":
			add(EventLog.Kind.PRESTAZIONI, "%s (%d oggetti, %d disegni)" % [slow,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	_watch_left -= delta
	if _watch_left <= 0.0:
		_watch_left = WATCH_SECONDS
		_watch_minds()
	_repeats_left -= delta
	if _repeats_left <= 0.0:
		_repeats_left = 5.0
		_write_repeats()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not enabled or key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F4:
		_panel.call(&"cycle_npc" if key.shift_pressed else &"cycle")
		get_viewport().set_input_as_handled()
	elif key.physical_keycode == KEY_F8 and _note == null:
		_open_note()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_close_file()


# --- abitanti -------------------------------------------------------------

## Cosa fa ognuno: una riga quando cambia azione, e i comportamenti strani.
func _watch_minds() -> void:
	var now := Time.get_ticks_msec()
	for id: StringName in WorldState.minds:
		if WorldState.deaths.is_dead(id):
			continue
		var mind: NpcMind = WorldState.minds[id]
		var doing := mind.current.display_name if mind.current != null else ""
		var key := "%s|%s" % [doing, mind.current_target]
		if mind.current == null:
			if not _idle_since.has(id):
				_idle_since[id] = now
			elif now - int(_idle_since[id]) > IDLE_SECONDS * 1000.0:
				add(EventLog.Kind.IA, "%s non sa cosa fare da %.0f secondi" % [mind.display_name, (now - int(_idle_since[id])) / 1000.0], [id] as Array[StringName])
				_idle_since[id] = now
		else:
			_idle_since.erase(id)
		_watch_feelings(id, mind)
		_watch_sight(id, mind)
		if _seen.get(id, "") == key:
			continue
		var first := not _seen.has(id)
		_seen[id] = key
		if first or doing == "":
			continue
		var where := " (%s)" % MemoryText.pretty(mind.current_target) if mind.current_target != &"" else ""
		add(EventLog.Kind.AZIONE, "%s: %s%s" % [mind.display_name, doing, where], [id] as Array[StringName])
		var flips := _flips.changed(id, doing, now)
		if flips != "":
			add(EventLog.Kind.IA, "%s cambia idea di continuo: %s" % [mind.display_name, flips], [id] as Array[StringName])


## L'umore forte (terrorizzato, scosso, arrabbiato) e la reazione dopo un'interazione.
func _watch_feelings(id: StringName, mind: NpcMind) -> void:
	var now := GameClock.time.total_hours
	var mood := MoodRules.state(mind, now)
	if _moods.has(id) and _moods[id] != mood:
		var cause := MoodRules.cause_of(mind, mood) if mood != &"" else &""
		# il registro non sa il genere degli abitanti: l'umore come nome ("terrore"), non come aggettivo
		add(EventLog.Kind.EVENTO, "%s: umore %s%s" % [mind.display_name, MOOD_NOUNS.get(mood, String(mood)),
			" (per: %s)" % MemoryText.pretty(cause) if cause != &"" else ""], [id] as Array[StringName])
	_moods[id] = mood
	var r := mind.reaction
	if r != null and r.felt != Reaction.Kind.NONE and int(_reactions.get(id, r.serial)) != r.serial:
		add(EventLog.Kind.EVENTO, "%s reagisce%s: %s" % [mind.display_name, " verso " + _who(r.toward) if r.toward != &"" else "", r.describe()], [id, r.toward] as Array[StringName])
	if r != null:
		_reactions[id] = r.serial


## Chi vede chi: una riga quando un abitante si accorge di qualcuno o lo perde di vista,
## con quello che ha in mano (Awareness in mind.awareness).
func _watch_sight(id: StringName, mind: NpcMind) -> void:
	var was: Dictionary = _sight.get(id, {})
	var now_seen: Dictionary = {}
	for target: Variant in mind.awareness:
		var aw: Awareness = mind.awareness[target]
		if aw != null and aw.detected:
			now_seen[target] = true
	for target: Variant in now_seen:
		if not was.has(target):
			var state := ", " + player_state() if StringName(target) == AgentState.PLAYER_ID else ""
			add(EventLog.Kind.VEDE, "%s vede %s%s (%s%s)" % [mind.display_name, _who(StringName(target)), _holding(StringName(target)),
				_distance_text(id, StringName(target)), state], [id, StringName(target)] as Array[StringName])
	for target: Variant in was:
		if not now_seen.has(target):
			add(EventLog.Kind.VEDE, "%s non vede più %s" % [mind.display_name, _who(StringName(target))], [id, StringName(target)] as Array[StringName])
	_sight[id] = now_seen


## Com'è messo il giocatore in questo momento, per le righe "vede" e "testimoni":
## "tu accovacciato, in luce, al chiuso". Serve a capire se uno ti ha visto quando
## credevi di essere nascosto.
func player_state() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Character
	if player == null:
		return "tu ?"
	var h: Household = WorldState.household_of(player.current_house)
	var light := PerceptionRules.light_at(GameClock.time.hour(), player.is_indoor, h != null and h.lights_on)
	return "tu %s, %s, %s" % ["accovacciato" if player.is_crouching else "in piedi",
		"al buio" if light < 0.3 else "in luce", "al chiuso" if player.is_indoor else "all'aperto"]


## Quello che l'indicatore in alto direbbe adesso al giocatore: "VISTO" se almeno un
## abitante l'ha scoperto, altrimenti "NASCOSTO" (ui/stealth_indicator.gd).
func indicator_text() -> String:
	var aw: Awareness = WorldState.strongest_awareness_of(AgentState.PLAYER_ID).get("awareness")
	return "VISTO" if aw != null and aw.detected else "NASCOSTO"


## " con il fucile in mano" se `who` (il giocatore o un abitante) tiene qualcosa.
func _holding(who: StringName) -> String:
	var agent: AgentState = WorldState.agents.get(who)
	if agent == null:
		return ""
	var item := agent.equipped_in(AgentState.SLOT_MAIN)
	return " con %s in mano" % item.display_name if item != null else ""


func _distance_text(a: StringName, b: StringName) -> String:
	var pa: Variant = WorldState.npc_positions.get(a)
	var pb: Variant = _position_of(b)
	if pa == null or pb == null:
		return "?"
	return "%.0f m" % (pa as Vector3).distance_to(pb as Vector3)


func _position_of(id: StringName) -> Variant:
	if id == AgentState.PLAYER_ID:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player == null:
			return null
		return player.global_position
	return WorldState.npc_positions.get(id)


## Uno sparo, un'esplosione, la campana o uno che cade: chi era abbastanza vicino da sentirlo
## (e, se ha sparato il giocatore, chi lo stava guardando). Porte e cose che cadono solo in "tutto".
func _on_noise(pos: Vector3, radius: float, kind: StringName) -> void:
	if kind == &"porta" or kind == &"caduta":
		add(EventLog.Kind.AZIONE, "rumore (%s) a %s" % [kind, _place_text(pos)], Gunfire.hearers(WorldState.npc_positions, pos, radius))
		return
	var hearers := Gunfire.hearers(WorldState.npc_positions, pos, radius)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var shooter := AgentState.PLAYER_ID if player != null and player.global_position.distance_to(pos) < 3.0 else &""
	var who := Gunfire.split(WorldState.minds, shooter, hearers)
	var heard: PackedStringArray = []
	var all: Array[StringName] = []
	for id: StringName in who["heard"]:
		var d := (WorldState.npc_positions[id] as Vector3).distance_to(pos)
		var asleep := (WorldState.minds[id] as NpcMind).is_asleep()
		heard.append("%s %.0f m%s" % [_who(id), d, " (dormiva)" if asleep else ""])
		add(EventLog.Kind.SENTE, "%s sente %s a %.0f m%s, senza vedere chi" % [_who(id), kind, d, " nel sonno" if asleep else ""], [id] as Array[StringName])
		all.append(id)
	var saw: PackedStringArray = []
	for id: StringName in who["saw"]:
		saw.append(_who(id))
		add(EventLog.Kind.SENTE, "%s sente %s e vede chi è stato (a %.0f m)" % [_who(id), kind,
			(WorldState.npc_positions[id] as Vector3).distance_to(pos)], [id, shooter] as Array[StringName])
		all.append(id)
	add(EventLog.Kind.EVENTO, "%s%s a %s · hanno visto chi è stato: %s · l'hanno sentito: %s" % [kind,
		" del giocatore" if shooter != &"" else "", _place_text(pos),
		", ".join(saw) if not saw.is_empty() else "nessuno", ", ".join(heard) if not heard.is_empty() else "nessuno"], all)


func _place_text(pos: Vector3) -> String:
	var place := WorldState.place_at(pos, 8.0)
	return MemoryText.pretty(place) if place != &"" else "%s" % pos.snappedf(1.0)


func _who(id: StringName) -> String:
	if id == AgentState.PLAYER_ID:
		return "il giocatore"
	if id == &"":
		return "nessuno"
	return name_of(id)


## Il nome intero di un abitante per il registro ("Don Livio", non "Don").
func name_of(id: StringName) -> String:
	var mind: NpcMind = WorldState.minds.get(id)
	if mind != null and mind.display_name != "":
		return mind.display_name
	return MemoryText.name_of(id, RumorBus.names())


## Il segnale neutro degli abitanti (se c'è): `WorldState.npc_event(npc_id, kind, detail)`,
## per esempio arma_vista, sparo_visto, sparo_sentito, va_a_vedere, chiede_spiegazioni, fugge.
func _on_npc_event(npc_id: StringName, kind: StringName, detail: Dictionary) -> void:
	var parts: PackedStringArray = []
	for k: Variant in detail:
		var v: Variant = detail[k]
		if v is StringName:
			v = _who(v) if WorldState.minds.has(v) or v == AgentState.PLAYER_ID else MemoryText.pretty(v)
		elif v is float:
			v = "%.1f" % v
		elif v is Vector3:
			v = _place_text(v)
		parts.append("%s %s" % [k, v])
	var who: Array[StringName] = [npc_id]
	for v: Variant in detail.values():
		if v is StringName and WorldState.minds.has(v):
			who.append(v)
	var cat := EventLog.Kind.EVENTO
	if String(kind).contains("vist") or String(kind).begins_with("vede"):
		cat = EventLog.Kind.VEDE
	elif String(kind).contains("sentit") or String(kind).begins_with("sente"):
		cat = EventLog.Kind.SENTE
	add(cat, "%s: %s%s" % [_who(npc_id), String(kind).replace("_", " "), " (%s)" % ", ".join(parts) if not parts.is_empty() else ""], who)


## A ogni ora di gioco, nel file, una riga per abitante: dove è, cosa fa, umore.
func _on_hour(_day: int, hour: int) -> void:
	add(EventLog.Kind.ORA, "— sono le %d —" % hour)
	if _small:
		return
	for id: StringName in WorldState.minds:
		var mind: NpcMind = WorldState.minds[id]
		if WorldState.deaths.is_dead(id):
			continue
		var at := StringName(WorldState.npc_places.get(id, &""))
		_write("        %s: %s · verso %s · è in %s · umore %.0f" % [mind.display_name,
			mind.current.display_name if mind.current != null else "niente",
			MemoryText.pretty(mind.current_target) if mind.current_target != &"" else "-",
			MemoryText.pretty(at) if at != &"" else "cammino", mind.satisfaction], EventLog.Kind.ORA)


## Una riga che descrive l'abitante più vicino al giocatore (per la nota F8).
func _nearest_npc_text(player: Node3D) -> String:
	var best: Node3D = null
	var best_d := 8.0
	for npc: Node3D in get_tree().get_nodes_in_group(&"npc"):
		var d := npc.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = npc
	if best == null:
		return "nessun abitante vicino"
	var id := StringName(best.get(&"character_id"))
	var mind: NpcMind = WorldState.minds.get(id)
	var text := "vicino (%.1f m): %s" % [best_d, name_of(id)]
	if mind != null:
		text += " · %s verso %s" % [mind.current.display_name if mind.current != null else "niente", MemoryText.pretty(mind.current_target)]
	var nav: Variant = best.get(&"navigation")
	if nav is NpcNavigation:
		text += " · " + (nav as NpcNavigation).debug_text()
	return text


# --- errori di Godot ------------------------------------------------------

func _drain_errors() -> void:
	for item: Array in _logger.take():
		add(item[0] as EventLog.Kind, String(item[1]))


## Raccoglie gli errori e gli avvisi che Godot scrive (anche da altri thread: li mette in fila,
## GameLog li scrive al fotogramma dopo).
class _ErrorCatcher extends Logger:
	var _mutex := Mutex.new()
	var _queue: Array[Array] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		var text := rationale if rationale != "" else code
		var where := "%s:%d %s" % [file.get_file(), line, function]
		for bt: ScriptBacktrace in script_backtraces:
			if bt.get_frame_count() > 0:
				where = "%s:%d %s" % [bt.get_frame_file(0).get_file(), bt.get_frame_line(0), bt.get_frame_function(0)]
				if bt.get_frame_count() > 1:
					where += " ← %s:%d" % [bt.get_frame_file(1).get_file(), bt.get_frame_line(1)]
				break
		var kind := EventLog.Kind.AVVISO if error_type == ERROR_TYPE_WARNING else EventLog.Kind.ERRORE
		_push(kind, "%s  [%s]" % [text.strip_edges(), where])

	func _log_message(message: String, error: bool) -> void:
		if error:
			_push(EventLog.Kind.AVVISO, message.strip_edges())

	func _push(kind: EventLog.Kind, text: String) -> void:
		_mutex.lock()
		if _queue.size() < 500:
			_queue.append([kind, text])
		_mutex.unlock()

	func take() -> Array[Array]:
		_mutex.lock()
		var out := _queue.duplicate()
		_queue.clear()
		_mutex.unlock()
		return out


# --- file -----------------------------------------------------------------

func _open_file() -> void:
	_folder = FOLDER_USER
	if OS.has_feature("editor"):
		_folder = FOLDER_IN_PROJECT
	if DirAccess.make_dir_recursive_absolute(_folder + "/foto") != OK and _folder == FOLDER_IN_PROJECT:
		_folder = FOLDER_USER
		DirAccess.make_dir_recursive_absolute(_folder + "/foto")
	# .gdignore: Godot non importa le foto e non mostra la cartella nell'editor
	if not FileAccess.file_exists(_folder + "/.gdignore"):
		var ignore := FileAccess.open(_folder + "/.gdignore", FileAccess.WRITE)
		if ignore != null:
			ignore.store_string("")
	_clean_old()
	_stamp = Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	file_path = "%s/partita_%s.txt" % [_folder, _stamp]
	_file = FileAccess.open(file_path, FileAccess.WRITE)
	if _file == null:
		file_path = ""
		return
	_file.store_line("Registro della partita di Pianvecchio")
	_file.store_line("Iniziata: %s" % Time.get_datetime_string_from_system(false, true))
	_file.store_line("Codice: %s" % _git_version())
	_file.store_line("Godot %s · %s · %s" % [Engine.get_version_info()["string"], OS.get_name(), RenderingServer.get_video_adapter_name()])
	_file.store_line("Righe: ora del gioco, categoria (ERRORE, AVVISO, BLOCCO, IA, LENTO, NOTA, EVENTO, AZIONE, ORA, VEDE, SENTE, VOCI, SFERA), testo.")
	_file.store_line("")
	_file.flush()


func _write(line: String, kind: EventLog.Kind) -> void:
	if _file == null:
		return
	if not _small and _file.get_length() > MAX_BYTES:
		_small = true
		_file.store_line("… il file è grande: da qui solo i problemi")
	if _small and not EventLog.KEEP_WHEN_BIG.has(kind):
		return
	_file.store_line(line)
	_file.flush()


## Le righe che si sono ripetute (la finestra le mostra con ×N): nel file una riga ogni tanto.
func _write_repeats() -> void:
	for e: EventLog.Entry in events.entries:
		var done := int(_written_counts.get(e, 1))
		if e.count > done:
			_written_counts[e] = e.count
			_write("%s  %-6s  … di nuovo (%d volte da %s): %s" % [clock_text(), EventLog.TAGS[e.kind], e.count, e.clock.get_slice(" ", 1), e.text], e.kind)
	if _written_counts.size() > EventLog.KEEP * 2:
		_written_counts.clear()


func _close_file() -> void:
	if _file == null:
		return
	_write_repeats()
	_file.store_line("")
	_file.store_line("Fine: %s · problemi %d · %s" % [Time.get_datetime_string_from_system(false, true), events.problem_count(), events.summary()])
	_file.close()
	_file = null
	if _logger != null:
		OS.remove_logger(_logger)
		_logger = null


## Tiene gli ultimi KEEP_FILES registri e le loro foto.
func _clean_old() -> void:
	var files: Array[String] = []
	for f: String in DirAccess.get_files_at(_folder):
		if f.begins_with("partita_") and f.ends_with(".txt"):
			files.append(f)
	files.sort()
	while files.size() >= KEEP_FILES:
		var old: String = files.pop_front()
		DirAccess.remove_absolute(_folder + "/" + old)
		var stamp := old.trim_prefix("partita_").trim_suffix(".txt")
		# i file compagni della stessa partita (la chat con la sfera: companion_path)
		for side: String in DirAccess.get_files_at(_folder):
			if side != old and side.contains("_" + stamp + "."):
				DirAccess.remove_absolute(_folder + "/" + side)
		for photo: String in DirAccess.get_files_at(_folder + "/foto"):
			if photo.begins_with(stamp):
				DirAccess.remove_absolute(_folder + "/foto/" + photo)


## Il commit del codice che gira (dalla cartella .git del progetto), per sapere quale versione.
static func _git_version() -> String:
	var head := FileAccess.get_file_as_string("res://.git/HEAD").strip_edges()
	if head.begins_with("ref: "):
		var ref := head.trim_prefix("ref: ")
		var sha := FileAccess.get_file_as_string("res://.git/" + ref).strip_edges()
		return "%s %s" % [ref.get_file(), sha.left(10)] if sha != "" else ref.get_file()
	return head.left(10) if head != "" else "sconosciuto"


# --- F8: segna un problema ------------------------------------------------

func _open_note() -> void:
	var photo := ""
	var image: Image = null
	if DisplayServer.get_name() != "headless":
		image = get_viewport().get_texture().get_image()
	if image != null and _file != null:
		photo = "foto/%s_%s.png" % [_stamp, clock_text().replace(" ", "_").replace(":", "-")]
		image.save_png(_folder + "/" + photo)
	var info: PackedStringArray = []
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null:
		var place := WorldState.place_at(player.global_position, 4.0)
		info.append("sei in %s (%s)" % [player.global_position.snappedf(0.01), MemoryText.pretty(place) if place != &"" else "fuori"])
		info.append(_nearest_npc_text(player))
	if photo != "":
		info.append("foto: registri/" + photo)
	_note = (load("res://ui/problem_note.gd") as GDScript).new()
	_note.connect(&"done", func(text: String) -> void:
		add(EventLog.Kind.NOTA, (text if text != "" else "(segnato senza descrizione)") + "  ·  " + " · ".join(info))
		if player != null and is_instance_valid(player) and player.has_method(&"lock_controls"):
			player.call(&"lock_controls", NOTE_LOCK, false)
		_note.queue_free()
		_note = null)
	add_child(_note)
	if player != null and player.has_method(&"lock_controls"):
		player.call(&"lock_controls", NOTE_LOCK, true)
