class_name ZombieArena
extends Node3D
## L'arena degli zombie (piano 0.10): una fossa quadrata con gli angoli smussati,
## una rampa per scendere, una leva e le tane nei muri da cui escono gli zombie.
## Tirando la leva parte un'orda a ondate: quante, quanto dure e con che premio lo
## dicono le regole (sim/combat/wave_rules.gd, stato in WorldState.waves); qui ci sono
## solo la fossa, i corpi e i cartelli.
##
## Gli zombie sono quelli di sempre (actors/zombie/zombie.gd) con i numeri dell'ondata
## (WaveRules.zombie_for): niente codice loro qui dentro. Uno zombie abbattuto conta
## appena cade; il corpo sparisce da solo.
## L'orda finisce quando il giocatore resta fuori dalla fossa per WaveRules.LEAVE_GRACE
## secondi, o va a terra: gli zombie rimasti si disfano e restano i primati.
## Durante un'ondata il cancello in fondo alla rampa è giù (world/cancello_arena.gd,
## ArenaGate) e non si esce; nella pausa e a orda finita è su.
##
## L'origine del nodo è il centro della fossa, al livello del terreno attorno; il
## fondo è DEPTH metri sotto. Sulla mappa sta nella cava a nord (world/arena_cava.tscn,
## messa da tools/modelli/genera_paese.py dove dice terreno.ARENA): il generatore del
## terreno scava sotto la fossa e spiana attorno, e l'arena ci costruisce sopra fondo,
## muri, rampa e un bordo di terra. La scena di prova world/arena_zombie.tscn la mette
## su un prato. Gli ostacoli nella fossa sono in world/ostacoli_arena.gd (ArenaObstacles).

const ZOMBIE_SCENE := preload("res://actors/zombie/zombie.tscn")
const SIGN_SCENE := preload("res://world/cartelli/cartello_divieto.tscn")

## Mezza larghezza della fossa e profondità (uguali in tools/modelli/terreno.py, ARENA_*).
const HALF := 15.0
const DEPTH := 3.2
## La rampa: un corridoio largo 2 × RAMP_HALF scavato nel lato sud (+Z), lungo RAMP_LENGTH.
const RAMP_HALF := 2.0
const RAMP_LENGTH := 12.0
## Lato dei blocchi che smussano i quattro angoli.
const CORNER := 12.0
## Le tane (x, z sul fondo): due per lato a nord, ovest ed est. A sud c'è la rampa.
const GATES := [Vector2(-4.0, -13.6), Vector2(4.0, -13.6), Vector2(-13.6, -4.5), Vector2(-13.6, 4.5), Vector2(13.6, -4.5), Vector2(13.6, 4.5)]
## Uno zombie non esce da una tana più vicina di così al giocatore (se ce n'è un'altra).
const GATE_AWAY := 9.0
## Sotto questa quota (rispetto al terreno) il giocatore è "nella fossa".
const INSIDE_BELOW := -0.8
## Il cancello si chiude solo quando il giocatore è dentro di tanto: mai addosso, mai fuori.
const GATE_CLEAR := 0.6
const LEVER_AT := Vector3(3.4, -DEPTH, 14.2)
const PRIZE_AT := Vector3(-3.6, -DEPTH, 13.6)

const EARTH := Color(0.33, 0.27, 0.2)
## Il verde "erba" della tavolozza come lo disegna `terreno_cartoon.gdshader`: uguale al prato vicino.
const GRASS := Color(0.37, 0.54, 0.215)
const DIRT := Color(0.42, 0.35, 0.26)
const WOOD := Color(0.36, 0.25, 0.15)

## Costruisce anche il terreno attorno alla fossa: un bordo di terra largo fino a
## `ground_half` metri dal centro. Nella scena di prova è grande (prato tutto attorno);
## sulla mappa (world/arena_cava.tscn) copre solo la cava che terreno.py scava sotto.
@export var with_ground := true
## Mezzo lato del bordo di terra: almeno HALF + RAMP_LENGTH + 2.
@export var ground_half := 60.0
@export var data: ZombieData

var lever: ArenaLever
var gate: ArenaGate
var _body: StaticBody3D
var _horde: Node3D
var _board: Scritta
var _zombies: Array[Zombie] = []
var _rng := RandomNumberGenerator.new()
var _made := 0
var _out_for := 0.0
var _warned := false
var _player: Character
var _board_text := ""
var _obstacles := ArenaObstacles.new()
## La mappa di navigazione della fossa: gli zombie la seguono per girare attorno agli ostacoli.
var _nav_map := RID()


func _ready() -> void:
	if data == null:
		data = ZombieData.load_default()
	_rng.seed = 5150
	# un'orda rimasta a metà da una scena di prima non ha più i suoi zombie
	WaveRules.stop(WorldState.waves, WaveRules.END_LEFT)
	_body = StaticBody3D.new()
	_body.name = "Fossa"
	_body.add_to_group(Meadow.LAWN_GROUP)  # sui lastroni attorno alla fossa cresce il prato
	add_child(_body)
	_build_pit()
	_obstacles.build(self, _body, -DEPTH)
	_nav_map = _obstacles.bake(AABB(Vector3(-HALF, -DEPTH - 0.4, -HALF), Vector3(HALF * 2.0, DEPTH, HALF * 2.0 + RAMP_LENGTH)))
	_build_gates()
	_build_signs()
	lever = ArenaLever.new()
	lever.name = "Leva"
	lever.position = LEVER_AT
	add_child(lever)
	lever.pulled.connect(_on_lever)
	gate = ArenaGate.new()
	gate.name = "Cancello"
	gate.width = RAMP_HALF * 2.0
	gate.depth = DEPTH
	gate.position = Vector3(0.0, -DEPTH, HALF + 0.3)
	add_child(gate)
	_horde = Node3D.new()
	_horde.name = "Orda"
	add_child(_horde)
	_refresh()


func _exit_tree() -> void:
	_obstacles.free_map()


func _physics_process(delta: float) -> void:
	var s: WaveState = WorldState.waves
	if not s.is_running():
		if not _zombies.is_empty():
			_dissolve()  # dopo un caricamento, o un'orda chiusa da fuori
		gate.set_closed(false)
		_refresh()
		return
	var player := _find_player()
	if player == null or player.is_dead() or player.is_knocked_out():
		_end(WaveRules.END_DOWN)
		return
	if is_inside(player.global_position):
		_out_for = 0.0
		_warned = false
	else:
		_out_for += delta
		if not _warned:
			_warned = true
			_say("Sei fuori dalla fossa: torna giù o l'orda si scioglie.")
		if _out_for >= WaveRules.LEAVE_GRACE:
			_end(WaveRules.END_LEFT)
			return
	for z: Zombie in _zombies.duplicate():
		if not is_instance_valid(z):
			_zombies.erase(z)
			WaveRules.on_lost(s)
		elif z.is_dead():
			_zombies.erase(z)
			WaveRules.on_kill(s)
	for e: Dictionary in WaveRules.tick(s, delta):
		match e["type"]:
			&"spawn":
				_spawn(e["kind"], s.wave)
			&"cleared":
				_reward(player, int(e["wave"]), e["reward"])
			&"started":
				_announce(int(e["wave"]))
	_update_gate(player)
	_refresh()


## Il punto (del mondo) è dentro la fossa, sotto il bordo? La rampa è fuori.
func is_inside(point: Vector3) -> bool:
	var p := to_local(point)
	return absf(p.x) <= HALF + 0.3 and absf(p.z) <= HALF + 0.3 and p.y < INSIDE_BELOW


## Giù appena comincia l'ondata e il giocatore e gli zombie usciti dalle tane sono tutti
## dentro (uno rimasto sulla rampa non rientrerebbe più, e l'ondata non finirebbe mai), su
## appena è finita.
func _update_gate(player: Character) -> void:
	if WorldState.waves.phase != WaveState.Phase.FIGHT:
		gate.set_closed(false)
	elif _is_past_gate(player) and standing().all(_is_past_gate):
		gate.set_closed(true)


## È nella fossa, oltre la soglia del cancello?
func _is_past_gate(who: Character) -> bool:
	return is_inside(who.global_position) and to_local(who.global_position).z < HALF - GATE_CLEAR


## Gli zombie dell'orda ancora in piedi.
func standing() -> Array[Zombie]:
	var out: Array[Zombie] = []
	for z: Zombie in _zombies:
		if is_instance_valid(z) and not z.is_dead():
			out.append(z)
	return out


# --- La leva e l'orda ---------------------------------------------------------

func _on_lever(by: Node) -> void:
	var s: WaveState = WorldState.waves
	Audio.play_at(&"porta_bloccata", lever.global_position, 2.0)
	var who := by as Character
	if who == null or who != _find_player():
		return
	if s.phase == WaveState.Phase.FIGHT:
		_say("La leva non torna su: ne restano %d." % s.left())
	elif WaveRules.skip_pause(s):
		pass  # l'annuncio lo fa l'evento `started`, al prossimo fotogramma
	elif WaveRules.start(s):
		_out_for = 0.0
		_warned = false
		_announce(1)
	_refresh()


func _announce(wave: int) -> void:
	Audio.play_at(&"campana", to_global(Vector3(0.0, 0.0, -HALF)), 0.0, 120.0)
	var extra := " Il cancello si chiude." if wave == 1 else ""
	if WaveRules.brutes(wave) > 0 and WaveRules.brutes(wave) > WaveRules.brutes(wave - 1):
		extra = " Trema la terra: ne arriva uno grosso."
	elif wave == WaveRules.RUNNERS_FROM:
		extra = " Qualcuno corre."
	_say("Ondata %d: %d zombie.%s" % [wave, WaveRules.wave_size(wave), extra])


func _spawn(kind: StringName, wave: int) -> void:
	_made += 1
	var z: Zombie = ZOMBIE_SCENE.instantiate()
	z.character_id = StringName("%s_arena_%d" % [data.id, _made])
	z.data = WaveRules.zombie_for(data, wave, kind)
	z.home = to_global(Vector3(0.0, -DEPTH, 0.0))
	z.roam_radius = HALF - 5.0
	z.nav_map = _nav_map
	_horde.add_child(z)
	var den := _pick_gate()
	z.global_position = den + Vector3.UP * 0.1
	z.look_at(Vector3(z.home.x, z.global_position.y, z.home.z), Vector3.UP)
	_dress(z, kind)
	_zombies.append(z)
	PixelFx.burst(self, den + Vector3.UP * 0.4, Vector3.UP, &"polvere", false, 2.5)
	Audio.play_at(&"zombie_verso", den, -2.0)


## Corridori smunti con la camicia rossa, bruti grossi e scuri: si riconoscono da lontano.
func _dress(z: Zombie, kind: StringName) -> void:
	if z.model == null or kind == WaveRules.NORMAL:
		return
	if kind == WaveRules.RUNNER:
		z.model.apply_appearance(Color(0.62, 0.66, 0.5), Color(0.62, 0.16, 0.12), Color(0.3, 0.27, 0.24), Color(0.14, 0.12, 0.1), Color(0.12, 0.1, 0.09))
	else:
		z.model.apply_appearance(Color(0.3, 0.4, 0.3), Color(0.16, 0.15, 0.17), Color(0.2, 0.18, 0.16), Color(0.08, 0.08, 0.08), Color(0.1, 0.09, 0.08))
	z.model.scale = Vector3.ONE * WaveRules.stature(kind)


## Una tana a caso tra quelle lontane dal giocatore (tutte, se è in mezzo).
func _pick_gate() -> Vector3:
	var player := _find_player()
	var far: Array[Vector3] = []
	var all: Array[Vector3] = []
	for g: Vector2 in GATES:
		var p := to_global(Vector3(g.x, -DEPTH, g.y))
		all.append(p)
		if player == null or p.distance_to(player.global_position) >= GATE_AWAY:
			far.append(p)
	var from := far if not far.is_empty() else all
	return from[_rng.randi() % from.size()]


## Ondata superata: i soldi in tasca (Money.pay, R6) e la roba sulla pietra dei premi.
func _reward(player: Character, wave: int, prize: Dictionary) -> void:
	var euro := int(prize["euro"])
	if player != null and player.agent != null:
		Money.pay(null, player.agent, euro)
	var n := 0
	var names: PackedStringArray = []
	for id: StringName in prize["items"]:
		var def := ItemDefinition.find(id)
		if def == null or not ResourceLoader.exists(def.scene_path):
			continue
		var body := (load(def.scene_path) as PackedScene).instantiate() as Node3D
		var scene := get_tree().current_scene
		(scene if scene != null else get_parent()).add_child(body)
		body.global_position = to_global(PRIZE_AT + Vector3(-0.4 + 0.4 * n, 0.75 + 0.15 * n, 0.0))
		names.append(def.display_name.to_lower())
		n += 1
	Audio.play_ui(&"monete")
	_say("Ondata %d superata: %s%s. Prossima tra %d secondi (la leva la chiama subito)." % [wave, Money.text(euro),
		(" e sulla pietra " + ", ".join(names)) if not names.is_empty() else "", int(WaveRules.PAUSE_SECONDS)])


func _end(reason: StringName) -> void:
	var end := WaveRules.stop(WorldState.waves, reason)
	_dissolve()
	gate.set_closed(false)
	_out_for = 0.0
	_warned = false
	if end.is_empty():
		return
	var text := "L'orda si scioglie." if reason == WaveRules.END_LEFT else "L'orda ti ha avuto."
	text += " Ondate superate: %d, zombie abbattuti: %d." % [end["wave"], end["kills"]]
	if end["record"]:
		text += " Nuovo primato!"
	_say(text)
	_refresh()


## Gli zombie rimasti si disfano in polvere.
func _dissolve() -> void:
	for z: Zombie in _zombies:
		if is_instance_valid(z):
			if not z.is_dead():
				PixelFx.burst(self, z.global_position + Vector3.UP * 0.9, Vector3.UP, &"polvere", false, 3.0)
			z.queue_free()
	_zombies.clear()


## Tabellone e suggerimento della leva secondo lo stato.
func _refresh() -> void:
	var s: WaveState = WorldState.waves
	var text := ""
	match s.phase:
		WaveState.Phase.FIGHT:
			text = "ONDATA %d\nne restano %d" % [s.wave, s.left()]
			lever.hint = "E: leva (bloccata finché ce ne sono)"
		WaveState.Phase.PAUSE:
			text = "ONDATA %d SUPERATA\nla prossima tra %d" % [s.wave, ceili(s.pause_left)]
			lever.hint = "E: tira la leva (prossima ondata subito)"
		_:
			text = "ARENA\nprimato: %d %s" % [s.best_wave, "ondata" if s.best_wave == 1 else "ondate"]
			if s.runs > 0:
				text += "\nultima orda: %d · abbattuti: %d" % [s.last_wave, s.total_kills]
			lever.hint = "E: tira la leva (chiama l'orda)"
	if text != _board_text:
		_board_text = text
		_board.text = text


func _say(text: String) -> void:
	var player := _find_player()
	if player == null:
		return
	for c: Node in player.get_children():
		if c.has_method(&"toast"):
			c.call(&"toast", text)
			return


func _find_player() -> Character:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Character
	return _player


# --- La fossa -----------------------------------------------------------------

func _build_pit() -> void:
	var thick := DEPTH + 1.0
	# il fondo di terra battuta (un po' più largo dei muri, e sotto l'imbocco della rampa)
	_box(Vector3(HALF * 2.0 + 2.0, 1.0, HALF * 2.0 + 2.0), Vector3(0.0, -DEPTH - 0.5, 0.0), DIRT)
	# i quattro angoli smussati: blocchi girati di 45° con lo spigolo dentro la fossa
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(Vector3(CORNER, thick, CORNER), Vector3(HALF * sx, -thick / 2.0, HALF * sz), EARTH, PI / 4.0, true)
	# la rampa: una lastra inclinata nel corridoio a sud, dal bordo al fondo
	var slope := atan2(DEPTH, RAMP_LENGTH)
	var length := Vector2(DEPTH, RAMP_LENGTH).length()
	var mid := Vector3(0.0, -DEPTH / 2.0, HALF + RAMP_LENGTH / 2.0)
	var normal := Vector3(0.0, cos(slope), -sin(slope))
	var ramp := _box(Vector3(RAMP_HALF * 2.0, 1.0, length), mid - normal * 0.5, DIRT)
	ramp.rotation.x = -slope
	(ramp.get_meta(&"shape") as Node3D).rotation.x = -slope
	if not with_ground:
		# senza terreno attorno restano i muri: quattro lati alti quanto la fossa
		_box(Vector3(HALF * 2.0 + 2.0, thick, 1.0), Vector3(0.0, -thick / 2.0, -HALF - 0.5), EARTH)
		_box(Vector3(1.0, thick, HALF * 2.0 + 2.0), Vector3(-HALF - 0.5, -thick / 2.0, 0.0), EARTH)
		_box(Vector3(1.0, thick, HALF * 2.0 + 2.0), Vector3(HALF + 0.5, -thick / 2.0, 0.0), EARTH)
		var side := HALF - RAMP_HALF + 1.0
		for sx: float in [-1.0, 1.0]:
			_box(Vector3(side, thick, 1.0), Vector3(sx * (RAMP_HALF + side / 2.0), -thick / 2.0, HALF + 0.5), EARTH)
			_box(Vector3(1.0, thick, RAMP_LENGTH), Vector3(sx * (RAMP_HALF + 0.5), -thick / 2.0, HALF + RAMP_LENGTH / 2.0), EARTH)
		return
	# il terreno attorno: quattro lastroni, con il corridoio della rampa aperto a sud
	var size := maxf(ground_half, HALF + RAMP_LENGTH + 2.0)
	var deep := size - HALF
	_box(Vector3(size * 2.0, thick, deep), Vector3(0.0, -thick / 2.0, -HALF - deep / 2.0), EARTH, 0.0, true)
	_box(Vector3(deep, thick, HALF * 2.0), Vector3(-HALF - deep / 2.0, -thick / 2.0, 0.0), EARTH, 0.0, true)
	_box(Vector3(deep, thick, HALF * 2.0), Vector3(HALF + deep / 2.0, -thick / 2.0, 0.0), EARTH, 0.0, true)
	var wing := size - RAMP_HALF
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(wing, thick, deep), Vector3(sx * (RAMP_HALF + wing / 2.0), -thick / 2.0, HALF + deep / 2.0), EARTH, 0.0, true)
	_box(Vector3(RAMP_HALF * 2.0, thick, deep - RAMP_LENGTH), Vector3(0.0, -thick / 2.0, HALF + RAMP_LENGTH + (deep - RAMP_LENGTH) / 2.0), EARTH, 0.0, true)


## Le tane: un vano scuro con l'architrave di legno sul muro dietro a ogni punto d'uscita.
func _build_gates() -> void:
	for g: Vector2 in GATES:
		var on_x := absf(g.x) > absf(g.y)  # tana sul muro ovest/est
		var wall := Vector3(signf(g.x) * (HALF - 0.04), -DEPTH, g.y) if on_x else Vector3(g.x, -DEPTH, signf(g.y) * (HALF - 0.04))
		var yaw := PI / 2.0 if on_x else 0.0
		_deco(Vector3(1.9, 2.3, 0.1), wall + Vector3(0.0, 1.15, 0.0), Color(0.04, 0.035, 0.03), yaw)
		_deco(Vector3(2.5, 0.25, 0.3), wall + Vector3(0.0, 2.45, 0.0), WOOD, yaw)
		for side: float in [-1.0, 1.0]:
			var off := Vector3(0.0, 1.15, side * 1.1) if on_x else Vector3(side * 1.1, 1.15, 0.0)
			_deco(Vector3(0.25, 2.3, 0.3), wall + off, WOOD, yaw)


func _build_signs() -> void:
	# il tabellone in piedi sul bordo nord, leggibile da chi scende dalla rampa: assi
	# grosse di due toni, tenute da due montanti davanti e due pali dietro
	for i in 5:
		_deco(Vector3(9.0 - 0.12 * (i % 2), 0.5, 0.12), Vector3(0.05 * (i % 3), 0.76 + i * 0.52, -HALF - 0.3), WOOD if i % 2 == 0 else WOOD.lightened(0.09))
	for sx: float in [-1.0, 1.0]:
		_deco(Vector3(0.2, 3.1, 0.2), Vector3(sx * 4.0, 1.55, -HALF - 0.45), WOOD)
		_deco(Vector3(0.14, 2.7, 0.06), Vector3(sx * 4.3, 1.8, -HALF - 0.21), WOOD.darkened(0.25))
	_board = Scritta.make("", &"pennello", 0.36, Color(0.93, 0.88, 0.72), 8.0)
	_board.name = "Tabellone"
	_board.position = Vector3(0.0, 1.8, -HALF - 0.24)
	add_child(_board)
	# la pietra dei premi accanto all'imbocco della rampa
	_box(Vector3(1.6, 0.3, 1.0), PRIZE_AT + Vector3(0.0, 0.15, 0.0), Color(0.5, 0.5, 0.48))
	# il cartello in cima alla rampa, per chi arriva dal sentiero (da sud)
	var sign_node: Node3D = SIGN_SCENE.instantiate()
	sign_node.name = "Cartello"
	sign_node.position = Vector3(RAMP_HALF + 1.4, 0.0, HALF + RAMP_LENGTH + 0.8)
	(sign_node.get_node("Riga1") as Scritta).text = "ARENA"
	(sign_node.get_node("Riga2") as Scritta).text = "chi tira la leva"
	(sign_node.get_node("Riga3") as Scritta).text = "li chiama tutti"
	add_child(sign_node)


## Un blocco pieno (muro, fondo, terreno): collisione + scatola colorata. Con `grass`
## ha sopra il prato. Restituisce la scatola; la sua forma è nel meta `shape`.
func _box(size: Vector3, at: Vector3, color: Color, yaw := 0.0, grass := false) -> MeshInstance3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	shape.rotation.y = yaw
	_body.add_child(shape)
	var m := _deco(size, at, color, yaw)
	m.set_meta(&"shape", shape)
	if grass:
		var lawn := _deco(Vector3(size.x, 0.04, size.z), at + Vector3(0.0, size.y / 2.0 - 0.015, 0.0), GRASS, yaw)
		lawn.add_to_group(Meadow.LAWN_GROUP)
	return m


## Una scatola colorata senza collisione.
func _deco(size: Vector3, at: Vector3, color: Color, yaw := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	m.material_override = mat
	m.position = at
	m.rotation.y = yaw
	add_child(m)
	return m
