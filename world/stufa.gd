class_name Stove
extends StaticBody3D
## Stufa a legna: per accenderla serve un pezzo di legna nell'inventario di chi preme E
## (lo consuma). Ogni pezzo la tiene accesa `hours_per_log` ore di gioco; si può
## aggiungerne altra mentre brucia. Accesa fa una luce calda e lo sportello brilla.
## Messa da tools/modelli/genera_paese.py nel punto della stufa di ogni casa.

const FUEL_ID := &"legna"

## Ore di gioco di fuoco per ogni pezzo di legna.
@export var hours_per_log := 3.0
## Ore di fuoco al massimo (non si riempie all'infinito).
@export var max_hours := 9.0
## Il lavoro della casa della zia che la rimette in funzione (&"" = funziona già): finché
## non è finito non si accende.
@export var needs_job: StringName = &""

## Ore di gioco totali in cui si spegne: lo stato sta in WorldState.fixtures (R1), così
## si salva e un domani un abitante può sapere se la stufa è accesa.
var _burn_until: float:
	get:
		return WorldState.fixtures.fire_until(state_id())
	set(value):
		WorldState.fixtures.set_fire(state_id(), value)
var _light: OmniLight3D
var _glow: MeshInstance3D
var _label: Label3D
var _label_time := 0.0


var _crackle: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(&"stufe")
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.25)
	_light.light_energy = 1.2
	_light.omni_range = 5.0
	_light.position = Vector3(0.0, 0.5, 0.45)
	_light.visible = false
	add_child(_light)
	# sportello che brilla (la stufa guarda verso +Z)
	_glow = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.3, 0.2, 0.02)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.5, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.45, 0.1)
	mat.emission_energy_multiplier = 3.0
	box.material = mat
	_glow.mesh = box
	_glow.position = Vector3(0.0, 0.4, 0.285)
	_glow.visible = false
	add_child(_glow)


## L'id con cui la stufa sta in WorldState.fixtures (il nome del nodo: stufa_casa_rosa).
func state_id() -> StringName:
	return StringName(name)


func is_lit() -> bool:
	return GameClock.time.total_hours < _burn_until


## Rotta finché il giocatore non finisce il lavoro che la rifà.
func is_broken() -> bool:
	return needs_job != &"" and not WorldState.house.is_done(needs_job)


func interaction_hint() -> String:
	if is_broken():
		return "La stufa è rotta: prima va rifatta"
	if is_lit():
		return "E: aggiungi legna alla stufa"
	return "E: accendi la stufa (serve legna)"


func interact(by: Node) -> void:
	if is_broken():
		_say("Così non si accende: canna e focolare sono da rifare.")
		return
	var agent: AgentState = by.get(&"agent") if by != null else null
	var log_item: ItemInstance = agent.inventory.find(FUEL_ID) if agent != null else null
	if log_item == null:
		_say("Serve della legna." if not is_lit() else "È accesa. Per farla durare serve altra legna.")
		return
	var now := GameClock.time.total_hours
	if is_lit() and _burn_until - now + hours_per_log > max_hours:
		_say("È già piena.")
		return
	if not Inventory.consume(log_item, agent.inventory, agent.id, now):
		return
	_burn_until = maxf(_burn_until, now) + hours_per_log
	_say("La stufa è accesa." if _burn_until - now <= hours_per_log + 0.01 else "Hai aggiunto legna.")
	_update_fire()


func _process(delta: float) -> void:
	_update_fire()
	if _label != null and _label.visible:
		FloatingLabel.fit(_label)
		_label_time -= delta
		_label.modulate.a = clampf(_label_time, 0.0, 1.0)
		if _label_time <= 0.0:
			_label.visible = false


func _update_fire() -> void:
	var lit := is_lit()
	if _light.visible != lit:
		_light.visible = lit
		_glow.visible = lit
	if lit and _crackle == null:
		_crackle = Audio.attach_loop(self, &"fuoco", -10.0, 12.0)
	elif not lit and _crackle != null:
		_crackle.queue_free()
		_crackle = null
	if lit:
		_light.light_energy = 1.1 + 0.15 * sin(Time.get_ticks_msec() * 0.013)


func _say(text: String) -> void:
	if _label == null:
		_label = FloatingLabel.make()
		_label.no_depth_test = true
		_label.position = Vector3(0.0, 1.2, 0.0)
		add_child(_label)
	_label.text = text
	_label.visible = true
	_label_time = 3.0
