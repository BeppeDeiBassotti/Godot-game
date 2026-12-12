extends Node
## Autoload "Audio": un piccolo gestore dei suoni, guidato dagli eventi.
##
## I suoni sono in res://assets/audio/: .ogg registrati, CC0 e in stile cartoon
## (tools/audio/importa_cc0.py, crediti in docs/CREDITI_AUDIO.md) e .wav generati
## da codice (tools/audio/genera_suoni.py).
## L'id di un suono è il nome del file senza estensione; le varianti si chiamano
## nome_1, nome_2, ... e rispondono tutte all'id "nome" (ne suona una a caso).
##
## Si aggancia da solo ai segnali che esistono già (niente modifiche alle scene):
## - ogni Character: passi (con la superficie sotto i piedi), salto, atterraggio,
##   raccogliere, posare;
## - le mani del giocatore: spari, fendenti, colpi, mangiare;
## - GameClock: la campana della chiesa suona le ore, l'ambiente cambia tra giorno e notte.
##
## AGGANCI per gli altri sistemi (porte, animali, fiume, ...):
##   Audio.play_at(&"porta_apri", global_position)      # suono nel mondo, una volta
##   Audio.play_ui(&"raccogli")                          # suono "in testa", senza posizione
##   Audio.attach_loop(self, &"amb_fiume", -6.0, 25.0)   # suono continuo attaccato a un nodo
## Suoni pronti: porta_apri, porta_chiudi, porta_bloccata, chiave, scasso, campana,
## cane, mucca, capra, maiale, pecora, cavallo, gatto, cinghiale (vedi docs/AUDIO.md).

const SOUND_DIR := "res://assets/audio/"
const POOL_SIZE := 24
## Distanza oltre la quale un suono nel mondo non si sente più (metri).
const DEFAULT_MAX_DISTANCE := 40.0
## Bus dei suoni (creati all'avvio, uno per categoria del pannello audio).
const BUS_AMBIENT := &"Ambiente"
const BUS_EFFECTS := &"Effetti"
const BUS_BELLS := &"Campane"
## Versi degli animali e cinguettii (actors/animal/animal.gd, autoload/audio_birds.gd).
const BUS_ANIMALS := &"Animali"
## Il borbottio dei dialoghi (sim/audio/babble_voice.gd, ui/dialogue_box.gd).
const BUS_VOICES := &"Voci"
const SETTINGS_PATH := "user://impostazioni_audio.cfg"
const BELL_INTERVAL := 2.2
const BELL_MAX_DISTANCE := 400.0
const AMBIENCE_DB := -14.0
## Nodi del mondo che ricevono da soli un suono continuo (nome del nodo -> [id, dB, distanza]).
## La fontana non ha più il suo scroscio: sembrava il mare (tolto su richiesta dell'utente).
const AUTO_LOOPS := {}

## Falso = silenzio totale (utile per i test o per chi gioca senza audio).
var enabled := true:
	set(value):
		enabled = value
		AudioServer.set_bus_mute(0, not value)

var _sounds: Dictionary = {}          # StringName -> Array[AudioStream]
var _last_variant: Dictionary = {}    # StringName -> int
var _pool: Array[AudioStreamPlayer3D] = []
var _next_in_pool := 0
var _rng := RandomNumberGenerator.new()
var _ambience: Dictionary = {}        # StringName -> AudioStreamPlayer
var _walkers: Dictionary = {}         # Character -> metri percorsi dall'ultimo passo
var _last_pos: Dictionary = {}        # Character -> Vector3
var _purse_watched_at := 0
var _bell_left := 0
var _bell_timer := 0.0
## Gli uccelli posati sugli alberi intorno al giocatore (autoload/audio_birds.gd).
var _birds := AudioBirds.new()
var _warned: Dictionary = {}
var _activity_timers: Dictionary = {}  # Character -> secondi al prossimo suono dell'attività
var _loops: Array[AudioStreamPlayer3D] = []  # suoni continui attaccati ai nodi
## Volumi scelti dal giocatore (generale, ambiente, effetti, campane), salvati su file.
var settings := AudioSettings.new()
var _panel: AudioSettingsPanel


func _ready() -> void:
	_rng.randomize()
	_setup_buses()
	_load_sounds()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer3D.new()
		p.max_distance = DEFAULT_MAX_DISTANCE
		p.unit_size = 4.0
		add_child(p)
		_pool.append(p)
	for id: StringName in SoundRules.ambience_mix(12.0):
		var a := AudioStreamPlayer.new()
		a.stream = _stream(id)
		a.bus = BUS_AMBIENT
		a.volume_db = -80.0
		add_child(a)
		_ambience[id] = a
	GameClock.hour_changed.connect(_on_hour_changed)
	get_tree().node_added.connect(_on_node_added)
	# la scena principale può essere entrata prima di questo autoload: la si guarda a fine frame
	_scan.call_deferred(get_tree().root)


## All'uscita si fermano i loop: un suono ancora in riproduzione resterebbe in memoria.
func _exit_tree() -> void:
	for a: AudioStreamPlayer in _ambience.values():
		a.stop()
		a.stream = null
	for p in _pool:
		p.stop()
		p.stream = null
	for l in _loops:
		if is_instance_valid(l):
			l.stop()
			l.stream = null
	_loops.clear()


# --- Volumi ------------------------------------------------------------------

## Crea i bus Ambiente, Effetti, Campane e Voci (mandano al Master) e applica i volumi salvati.
func _setup_buses() -> void:
	for id: StringName in [BUS_AMBIENT, BUS_EFFECTS, BUS_BELLS, BUS_ANIMALS, BUS_VOICES]:
		if AudioServer.get_bus_index(id) < 0:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, id)
			AudioServer.set_bus_send(idx, &"Master")
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK and cfg.has_section("volumi"):
		var d := {}
		for key in cfg.get_section_keys("volumi"):
			d[key] = cfg.get_value("volumi", key)
		settings.from_dict(d)
	_apply_volumes()


func _apply_volumes() -> void:
	for c: Dictionary in AudioSettings.CATEGORIES:
		var id: StringName = c["id"]
		var bus: StringName = AudioSettings.BUS_FOR_GENERAL if id == &"Generale" else id
		var idx := AudioServer.get_bus_index(bus)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, settings.db(id))


## Cambia il volume di una categoria (Generale, Ambiente, Effetti, Campane). Resta
## così finché non si chiude il gioco, a meno di save_settings() (pannello F10).
func set_volume(id: StringName, value: float) -> void:
	settings.set_volume(id, value)
	_apply_volumes()


## Torna ai volumi di fabbrica (non li salva).
func reset_volumes() -> void:
	settings.reset()
	_apply_volumes()


## Salva i volumi correnti come predefiniti del giocatore.
func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key: String in settings.to_dict():
		cfg.set_value("volumi", key, settings.to_dict()[key])
	cfg.save(SETTINGS_PATH)


## Apre il pannello delle impostazioni sulla pagina `tab` (0 audio, 1 movimento, 2 comandi),
## anche a gioco fermo: lo usa il menu di pausa (ui/pause_menu.gd). null se non si apre.
func open_settings(tab: int) -> AudioSettingsPanel:
	if _panel == null:
		_panel = AudioSettingsPanel.new()
		add_child(_panel)
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	if not _panel.is_open():
		_panel.toggle()
	if not _panel.is_open():
		return null
	_panel.show_tab(tab)
	return _panel


## F10 apre e chiude il pannello dei volumi.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F10:
		if _panel == null:
			_panel = AudioSettingsPanel.new()
			add_child(_panel)
		_panel.toggle()
		get_viewport().set_input_as_handled()


# --- Agganci pubblici --------------------------------------------------------

## Vero se esiste un suono con questo id.
func has_sound(id: StringName) -> bool:
	return _sounds.has(id)


## Suona `id` una volta nel punto `pos` del mondo. `pitch_jitter` varia un po'
## l'intonazione, così lo stesso suono ripetuto non sembra una macchinetta.
func play_at(id: StringName, pos: Vector3, volume_db := 0.0, max_distance := DEFAULT_MAX_DISTANCE, pitch_jitter := 0.08, bus := BUS_EFFECTS) -> void:
	var stream := _stream(id)
	if stream == null:
		return
	var p := _pool[_next_in_pool]
	_next_in_pool = (_next_in_pool + 1) % _pool.size()
	p.stream = stream
	p.global_position = pos
	p.volume_db = volume_db
	p.bus = bus
	p.max_distance = max_distance
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## Suona `id` senza posizione (interfaccia, suoni del giocatore stesso).
func play_ui(id: StringName, volume_db := 0.0) -> void:
	var stream := _stream(id)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.bus = BUS_EFFECTS
	p.process_mode = Node.PROCESS_MODE_ALWAYS  # anche a gioco fermo (menu di pausa)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


## Attacca a `node` un suono continuo (fiume, fontana, stalla...). Si ferma da solo
## quando il nodo sparisce. Restituisce il player per cambiarne il volume.
func attach_loop(node: Node3D, id: StringName, volume_db := 0.0, max_distance := 25.0) -> AudioStreamPlayer3D:
	var stream := _stream(id)
	if stream == null or node == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.name = "Audio_" + String(id)
	p.stream = stream
	p.volume_db = volume_db
	p.bus = BUS_AMBIENT
	p.max_distance = max_distance
	p.unit_size = 3.0
	p.autoplay = true
	node.add_child(p)
	_loops.append(p)
	p.tree_exiting.connect(func() -> void:
		# fermato e svuotato quando il nodo esce: altrimenti all'uscita resta in memoria
		p.stop()
		p.stream = null
		_loops.erase(p))
	return p


# --- Caricamento -------------------------------------------------------------

func _load_sounds() -> void:
	var names: Dictionary = {}
	for file in DirAccess.get_files_at(SOUND_DIR):
		var f := SoundRules.sound_file(file)
		if f != "":
			names[f] = true
	var files: Array = names.keys()
	files.sort()
	for f: String in files:
		var stream := load(SOUND_DIR + f) as AudioStream
		if stream == null:
			continue
		var id := SoundRules.sound_id(f)
		if not _sounds.has(id):
			_sounds[id] = []
		(_sounds[id] as Array).append(stream)


func _stream(id: StringName) -> AudioStream:
	if id == &"":
		return null  # "nessun suono" detto apposta (SoundRules)
	var list: Array = _sounds.get(id, [])
	if list.is_empty():
		if not _warned.has(id):
			_warned[id] = true
			push_warning("Audio: nessun suono \"%s\" in %s" % [id, SOUND_DIR])
		return null
	var i := SoundRules.pick_variant(list.size(), _rng, _last_variant.get(id, -1))
	_last_variant[id] = i
	return list[i]


# --- Eventi del mondo -------------------------------------------------------

func _scan(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_scan(child)


func _on_node_added(node: Node) -> void:
	if node is Character:
		_watch_character(node as Character)
	elif node.has_signal(&"shot_fired"):
		_watch_hands(node)
	if node is Node3D and AUTO_LOOPS.has(String(node.name)):
		var cfg: Array = AUTO_LOOPS[String(node.name)]
		# a fine frame: il nodo deve essere già nel mondo con la sua posizione
		attach_loop.call_deferred(node, cfg[0], cfg[1], cfg[2])


func _watch_character(c: Character) -> void:
	if _walkers.has(c):
		return
	_walkers[c] = 0.0
	c.tree_exiting.connect(func() -> void:
		_walkers.erase(c)
		_activity_timers.erase(c)
		_last_pos.erase(c))
	c.jumped.connect(func() -> void: play_at(&"salto", c.global_position, -6.0, 15.0))
	var watched_at := Time.get_ticks_msec()
	c.landed.connect(func() -> void:
		# niente "tonfo" quando i personaggi si posano a terra all'avvio della scena
		if Time.get_ticks_msec() - watched_at > 1500:
			play_at(&"atterraggio", c.global_position, -4.0, 20.0))
	c.picked_up.connect(func(_i: ItemInstance) -> void: play_at(&"raccogli", c.global_position, -4.0, 10.0))
	c.dropped.connect(func(_i: ItemInstance) -> void: play_at(&"posa", c.global_position, -4.0, 12.0))
	_watch_purse.call_deferred(c)


## I soldi del giocatore che cambiano tintinnano (l'agente c'è solo dopo il _ready del corpo).
func _watch_purse(c: Character) -> void:
	if not is_instance_valid(c) or c.agent == null or c.agent.id != AgentState.PLAYER_ID:
		return
	if c.agent.money_changed.is_connected(_on_money_changed):
		return
	_purse_watched_at = Time.get_ticks_msec()
	c.agent.money_changed.connect(_on_money_changed)


func _on_money_changed(_amount: int) -> void:
	# non all'avvio o dopo un caricamento, quando la tasca si riempie da sola
	if Time.get_ticks_msec() - _purse_watched_at > 1500:
		play_ui(&"monete", -6.0)


## Chi fa un'attività rumorosa (spacca la legna, zappa, munge, russa) si sente da vicino.
func _update_activities(delta: float) -> void:
	for c: Character in _walkers.keys():
		var cfg := SoundRules.activity_sound(c.activity)
		if cfg.is_empty() or c.horizontal_speed() > 0.3:
			_activity_timers.erase(c)
			continue
		var left := float(_activity_timers.get(c, float(cfg[1]) * 0.5)) - delta
		if left <= 0.0:
			play_at(cfg[0], c.global_position + Vector3.UP, cfg[2], cfg[3], 0.1)
			left = float(cfg[1])
		_activity_timers[c] = left


func _watch_hands(hands: Node) -> void:
	if hands.is_connected(&"shot_fired", _on_shot):
		return
	hands.connect(&"shot_fired", _on_shot)
	if hands.has_signal(&"swung"):
		# "fendente_<arma>" se esiste (le lame lunghe fischiano), altrimenti quello comune
		hands.connect(&"swung", func(id: StringName) -> void: play_ui(_or_default(StringName("fendente_" + String(id)), &"fendente"), -6.0))
	if hands.has_signal(&"dry_fired"):
		hands.connect(&"dry_fired", func(_id: StringName) -> void: play_ui(&"a_vuoto", -4.0))
	if hands.has_signal(&"reloading"):
		# ricarica in due tempi: "cik" il caricatore che esce, "ciak" quello che entra
		hands.connect(&"reloading", func(_id: StringName) -> void: play_ui(&"ricarica_fuori", -4.0))
	if hands.has_signal(&"magazine_in"):
		hands.connect(&"magazine_in", func(_id: StringName) -> void: play_ui(&"ricarica_dentro", -3.0))
	if hands.has_signal(&"thrown"):
		hands.connect(&"thrown", func(_id: StringName) -> void: play_ui(&"granata_lancio", -4.0))
	if hands.has_signal(&"item_used"):
		hands.connect(&"item_used", func(id: StringName) -> void:
			var path := "res://data/items/%s.tres" % id
			var def := load(path) as ItemDefinition if ResourceLoader.exists(path) else null
			play_ui(SoundRules.use_sound(def.tags if def != null else []), -4.0))
	if hands.has_signal(&"target_hit"):
		hands.connect(&"target_hit", func(target: Node, _dmg: float, _id: StringName) -> void:
			if target is Node3D:
				play_at(&"colpo", (target as Node3D).global_position, -2.0, 25.0))


func _on_shot(origin: Vector3, item_id: StringName) -> void:
	# "sparo_<arma>" se esiste (sparo_fucile), altrimenti quello della pistola
	play_at(_or_default(StringName("sparo_" + String(item_id)), &"sparo_pistola"), origin, 0.0, 300.0, 0.04)


func _or_default(id: StringName, fallback: StringName) -> StringName:
	return id if has_sound(id) else fallback


func _on_hour_changed(_day: int, hour: int) -> void:
	_bell_left = SoundRules.bell_strokes(hour)
	_bell_timer = 0.0


func _process(delta: float) -> void:
	_update_ambience(delta)
	_update_activities(delta)
	if _bell_left > 0:
		_bell_timer -= delta
		if _bell_timer <= 0.0:
			_bell_left -= 1
			_bell_timer = BELL_INTERVAL
			var pos := WorldState.place_position(&"chiesa", Vector3.ZERO)
			play_at(&"campana", pos + Vector3.UP * 8.0, 6.0, BELL_MAX_DISTANCE, 0.0, BUS_BELLS)


func _physics_process(_delta: float) -> void:
	for c: Character in _walkers.keys():
		if not is_instance_valid(c) or not c.is_inside_tree():
			continue
		var pos := c.global_position
		var prev: Vector3 = _last_pos.get(c, pos)
		_last_pos[c] = pos
		var noise := c.noise_level()
		if noise <= 0.0:
			_walkers[c] = SoundRules.step_length(0.5) * 0.6  # il primo passo arriva presto
			continue
		var walked: float = _walkers[c] + Vector2(pos.x - prev.x, pos.z - prev.z).length()
		if walked >= SoundRules.step_length(noise):
			walked = 0.0
			var id := StringName("passo_" + String(_surface_under(c)))
			play_at(id, pos, SoundRules.step_volume_db(noise) - 10.0, 10.0 + 8.0 * noise, 0.06)
		_walkers[c] = walked


## Superficie sotto i piedi: dal collisore del pavimento (metadato "superficie"
## o nome del nodo e dei suoi genitori, vedi SoundRules.NAME_HINTS).
func _surface_under(c: Character) -> StringName:
	for i in c.get_slide_collision_count():
		var col := c.get_slide_collision(i)
		if col.get_normal().y < 0.6:
			continue
		var node := col.get_collider() as Node
		var names := PackedStringArray()
		var meta := ""
		var depth := 0
		while node != null and depth < 6:
			if meta == "" and node.has_meta(&"superficie"):
				meta = str(node.get_meta(&"superficie"))
			names.append(String(node.name))
			node = node.get_parent()
			depth += 1
		return SoundRules.surface_from_names(names, meta)
	return SoundRules.DEFAULT_SURFACE


func _update_ambience(delta: float) -> void:
	# i loop partono solo quando c'è una scena di gioco: il runner dei test
	# (nessuna scena) esce subito e non deve lasciare suoni a metà in memoria
	if get_tree().current_scene == null:
		return
	for a: AudioStreamPlayer in _ambience.values():
		if not a.playing and a.stream != null:
			a.play()
	var hour := GameClock.time.hour()
	_birds.update(self, delta, SoundRules.day_amount(hour))
	var mix := SoundRules.ambience_mix(hour, _birds.tree_count)
	for id: StringName in _ambience:
		var a: AudioStreamPlayer = _ambience[id]
		var target := AMBIENCE_DB + linear_to_db(maxf(float(mix[id]), 0.001))
		a.volume_db = move_toward(a.volume_db, target, delta * 10.0)
