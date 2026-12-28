class_name HouseWorksite
extends StaticBody3D
## Il cantiere della casa della zia (scheda 21, passo C3): un cavalletto con due assi
## e la cassetta degli attrezzi, dentro la casa del giocatore. Con E apre la finestra
## dei lavori (ui/house_works_screen.gd), da cui si posano i materiali e si lavora.
## Non tiene stato: legge WorldState.house. Si mette da solo dentro la casa
## (`house_path`, `spot` in coordinate dell'edificio), così segue la casa se la mappa
## cambia; il modello è fatto di scatole da codice, in attesa di uno vero.
## Quando un lavoro finisce (WorldState.house_job_done) lo dice con un avviso.

## La casa del giocatore nella scena del paese.
@export var house_path: NodePath = ^"../Paese/Navigazione/Case/casa_giocatore"
## Dove sta il cavalletto, in coordinate dell'edificio, e verso dove guarda (gradi).
@export var spot := Vector3(1.9, 0.0, 2.95)
@export var yaw_deg := 180.0

const WOOD := Color(0.55, 0.4, 0.24)
const WOOD_DARK := Color(0.36, 0.25, 0.15)
const METAL := Color(0.34, 0.36, 0.4)
const BOX_RED := Color(0.55, 0.16, 0.13)

var _label: Label3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var house := get_node_or_null(house_path) as Node3D
	if house != null:
		global_transform = house.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), spot)
	_build()
	WorldState.house_job_done.connect(_on_job_done)
	WorldState.loaded.connect(_refresh)
	_refresh()


func interaction_hint() -> String:
	return "E: lavori di casa"


func interact(by: Node) -> void:
	var agent: AgentState = by.get(&"agent") if by != null else null
	if agent == null or agent.id != AgentState.PLAYER_ID:
		return
	HouseWorksScreen.open_for(by)
	_refresh()


func _on_job_done(job_id: StringName) -> void:
	_refresh()
	var job: RenovationJob = WorldState.house_jobs.find(job_id)
	var player := get_tree().get_first_node_in_group(&"player")
	if job == null or player == null:
		return
	for c in player.get_children():
		if c.has_method("toast"):
			c.toast("Casa: fatto «%s»." % job.label)
			c.toast("Adesso %s." % HouseComfort.benefit_text(job))
			return


func _refresh() -> void:
	if _label != null:
		_label.text = "%d / %d" % [RenovationRules.done_count(WorldState.house_jobs, WorldState.house), WorldState.house_jobs.jobs.size()]


func _build() -> void:
	# il cavalletto: una traversa su quattro gambe aperte
	_box(Vector3(1.2, 0.07, 0.09), Vector3(0, 0.74, 0), WOOD_DARK)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := _box(Vector3(0.06, 0.8, 0.06), Vector3(0.48 * sx, 0.37, 0.16 * sz), WOOD_DARK)
			leg.rotation.x = deg_to_rad(-20.0) * sz
	# due assi appoggiate sopra, una storta
	_box(Vector3(1.6, 0.035, 0.2), Vector3(0.05, 0.795, 0.0), WOOD)
	var plank := _box(Vector3(1.5, 0.035, 0.2), Vector3(-0.08, 0.83, 0.02), WOOD)
	plank.rotation.y = deg_to_rad(7.0)
	# la cassetta degli attrezzi per terra, col manico
	_box(Vector3(0.42, 0.2, 0.2), Vector3(0.2, 0.1, 0.42), BOX_RED)
	_box(Vector3(0.3, 0.03, 0.03), Vector3(0.2, 0.25, 0.42), METAL)
	# il conto dei lavori, scritto col gesso sull'asse
	_label = Label3D.new()
	_label.position = Vector3(0.45, 0.851, 0.03)
	_label.rotation.x = deg_to_rad(-90.0)
	_label.pixel_size = 0.002
	_label.font_size = 48
	_label.outline_size = 0
	_label.modulate = Color(0.93, 0.92, 0.86)
	add_child(_label)
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(1.6, 0.86, 0.5)
	shape.shape = form
	shape.position = Vector3(0, 0.43, 0)
	add_child(shape)


func _box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
	return node
