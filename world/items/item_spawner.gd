extends Node3D
## Una "fonte" di oggetti nel mondo: la catasta di legna nel bosco, l'albero di
## mele... Tiene attorno a sé fino a `count` oggetti e ne fa ricomparire uno
## ogni `respawn_hours` ore di gioco quando qualcuno li prende.
##
## Con `species_pool` diventa un punto del bosco dove nascono funghi, fiori e
## frutti: ogni volta sceglie una specie adatta al posto (quota, alberi, torrente,
## pascolo) e al mese (ForageLogic), e la fa marcire dopo `lifetime_hours`.

@export var item_scene: PackedScene
@export var count: int = 3
## Raggio (m) in cui sparpagliare gli oggetti.
@export var radius: float = 1.5
@export var respawn_hours: float = 6.0
@export_group("Natura")
## Specie che possono nascere qui (data/natura/*.tres). Vuoto = usa item_scene.
@export var species_pool: Array[NatureSpecies] = []
## Dopo quante ore di gioco un oggetto non raccolto sparisce (0 = mai).
@export var lifetime_hours: float = 0.0
## Com'è questo posto. Se è null lo calcola NatureWorld dalla posizione.
var habitat: Habitat

var _spawned: Array[Pickup] = []
var _born: Dictionary = {}  # Pickup -> ore di gioco in cui è nato
var _hours_since_spawn := 0.0
var _rng := RandomNumberGenerator.new()

## Stato letto da un salvataggio per le fonti che non sono ancora nate (il bosco
## nasce due fotogrammi dopo la scena): chiave = `save_key()`, valore = Dictionary.
static var pending: Dictionary = {}


func _ready() -> void:
	if item_scene == null and species_pool.is_empty():
		push_warning("%s: manca item_scene" % name)
		return
	if species_pool.is_empty():
		for i in count:
			_spawn()
	else:
		_spawn()
	var clock := get_node_or_null(^"/root/GameClock")
	if clock != null:
		clock.hour_changed.connect(_on_hour_changed)
	add_to_group(&"fonti")
	var key := save_key()
	if pending.has(key):
		load_state(pending[key] as Dictionary)
		pending.erase(key)


## Il nome della fonte nel salvataggio: il suo percorso dentro la scena di gioco.
func save_key() -> String:
	var root := get_tree().current_scene
	return String(root.get_path_to(self)) if root != null else String(get_path())


func save_state() -> Dictionary:
	var st := SpawnerState.new()
	st.hours_since_spawn = _hours_since_spawn
	for p in _spawned:
		if is_instance_valid(p) and not p.is_queued_for_deletion() and p.get_parent() == self \
				and p.scene_file_path != "":
			st.add(p.scene_file_path, p.position, p.rotation.y, float(_born.get(p, NatureWorld.now())), p.freeze)
	return st.to_dict()


## Toglie quello che è nato da solo e rimette quello salvato.
func load_state(d: Dictionary) -> void:
	for p in _spawned:
		if is_instance_valid(p):
			p.remove_from_group(&"pickup")
			p.queue_free()
	_spawned.clear()
	_born.clear()
	var st := SpawnerState.from_dict(d, NatureWorld.now())
	_hours_since_spawn = st.hours_since_spawn
	for row in st.items:
		var scene := load(String(row["scene"])) as PackedScene
		var p := scene.instantiate() as Pickup if scene != null else null
		if p == null:
			continue
		add_child(p)
		p.position = row["pos"]
		p.rotation.y = float(row["yaw"])
		p.freeze = bool(row["frozen"])
		_spawned.append(p)
		_born[p] = float(row["born"])


func _on_hour_changed(_day: int, _hour: int) -> void:
	_hours_since_spawn += 1.0
	if lifetime_hours > 0.0:
		var now := NatureWorld.now()
		for p in _spawned:
			if is_instance_valid(p) and p.get_parent() == self and now - float(_born.get(p, now)) > lifetime_hours:
				p.queue_free()
	# Gli oggetti presi (liberati dalla scena) o portati lontano non contano più.
	_spawned = _spawned.filter(func(p: Variant) -> bool:  # Variant: può essere un oggetto già liberato
		return is_instance_valid(p) and not p.is_queued_for_deletion() \
			and p.global_position.distance_to(global_position) < radius * 3.0)
	for p: Variant in _born.keys():
		if not is_instance_valid(p) or not _spawned.has(p):
			_born.erase(p)
	if _spawned.size() < count and _hours_since_spawn >= respawn_hours:
		_spawn()


func _spawn() -> void:
	_hours_since_spawn = 0.0
	if species_pool.is_empty():
		_spawn_scene(item_scene)
		return
	if habitat == null:
		habitat = NatureWorld.habitat_at(global_position)
	var s := ForageLogic.pick(species_pool, habitat, NatureWorld.month(), _rng)
	if s == null:
		return
	var def := ItemDefinition.find(s.item_id)
	if def == null or def.scene_path == "":
		push_warning("%s: manca l'oggetto di %s" % [name, s.item_id])
		return
	var scene := load(def.scene_path) as PackedScene
	for i in mini(ForageLogic.cluster_size(s, _rng), count - _spawned.size()):
		_spawn_scene(scene, true)


func _spawn_scene(scene: PackedScene, natural: bool = false) -> void:
	var p := scene.instantiate() as Pickup
	if p == null:
		push_warning("%s: item_scene non è un Pickup" % name)
		return
	add_child(p)
	var angle := _rng.randf() * TAU
	var dist := _rng.randf_range(0.2, radius)
	p.position = Vector3(cos(angle) * dist, 0.25, sin(angle) * dist)
	p.rotation.y = _rng.randf() * TAU
	if natural:
		# funghi e fiori stanno fermi dove nascono, appoggiati al terreno
		p.freeze = true
		var ground: Variant = NatureWorld.ground_at(self, p.global_position, [p.get_rid()])
		if ground != null:
			p.global_position = ground + Vector3.UP * 0.03
	_spawned.append(p)
	_born[p] = NatureWorld.now()
