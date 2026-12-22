class_name Armory
extends Node3D
## L'armeria (vicino alla fermata della corriera): una copia di ogni arma e le sue
## munizioni, appoggiate sui banchi. Il capanno è assets/modelli/armeria/armeria.glb
## (tools/modelli/genera_armeria.py); qui si mettono solo gli oggetti.
##
## Gli oggetti hanno un padrone (OWNER_ID): prenderli passa da Character.took_item e
## HomeTheft come ogni roba d'altri. L'armeria non è di nessun abitante, quindi nessuno
## se ne lamenta, ma chi ti vede uscire armato reagisce (ArmedRules).
## Stanno fermi (freeze) finché qualcuno non li prende: così la mostra resta in ordine.

const OWNER_ID := &"armeria"
## Altezza del piano dei banchi (come TABLE_H nel generatore).
const TABLE_TOP := 0.9
const FLOOR := 0.05
## [id dell'oggetto, posizione locale (x, z), altezza del piano, rotazione attorno a Y (gradi)].
## Banco nord: armi da fuoco; banco sud: lame e granate; bancone in fondo: lanciamissili
## e munizioni; i razzi per terra davanti al bancone.
const BANCHI := [
	[&"pistola", Vector2(-2.3, -2.25), TABLE_TOP, 90.0],
	[&"fucile", Vector2(-1.45, -2.25), TABLE_TOP, 90.0],
	[&"fucile_cecchino", Vector2(-0.05, -2.25), TABLE_TOP, 90.0],
	[&"ak47", Vector2(1.25, -2.25), TABLE_TOP, 90.0],
	[&"granata", Vector2(1.95, -2.5), TABLE_TOP, 0.0],
	[&"granata", Vector2(1.95, -2.2), TABLE_TOP, 0.0],
	[&"coltello", Vector2(-2.3, 2.25), TABLE_TOP, 0.0],
	[&"machete", Vector2(-1.7, 2.25), TABLE_TOP, 0.0],
	[&"katana", Vector2(-0.75, 2.25), TABLE_TOP, 0.0],
	[&"spada", Vector2(0.45, 2.25), TABLE_TOP, 0.0],
	[&"granata", Vector2(1.6, 2.2), TABLE_TOP, 0.0],
	[&"granata", Vector2(1.95, 2.2), TABLE_TOP, 0.0],
	[&"lanciamissili", Vector2(2.85, 0.1), TABLE_TOP, 0.0],
	[&"scatola_proiettili", Vector2(2.55, -0.9), TABLE_TOP, 0.0],
	[&"scatola_proiettili", Vector2(2.55, -0.6), TABLE_TOP, 0.0],
	[&"scatola_cartucce", Vector2(3.15, -0.9), TABLE_TOP, 0.0],
	[&"scatola_cartucce", Vector2(3.15, -0.6), TABLE_TOP, 0.0],
	[&"scatola_7_62", Vector2(2.55, 0.6), TABLE_TOP, 0.0],
	[&"scatola_7_62", Vector2(2.55, 0.9), TABLE_TOP, 0.0],
	[&"scatola_cecchino", Vector2(3.15, 0.6), TABLE_TOP, 0.0],
	[&"scatola_cecchino", Vector2(3.15, 0.9), TABLE_TOP, 0.0],
	[&"razzo", Vector2(1.9, -0.4), FLOOR, 0.0],
	[&"razzo", Vector2(1.9, 0.4), FLOOR, 0.0],
	# le casse e il bidone negli angoli: ingombranti, si spostano tenendo premuto E
	[&"cassa_munizioni", Vector2(2.9, -2.3), FLOOR, 0.0],
	[&"cassa_munizioni", Vector2(2.9, -1.65), FLOOR, 0.0],
	[&"cassa_munizioni", Vector2(2.95, -2.0), FLOOR + 0.575, 0.0],
	[&"bidone", Vector2(2.9, 2.3), FLOOR, 0.0],
]

## Le lame si appoggiano di piatto (il modello le ha in piedi, lama verso +Y).
const LYING := [&"coltello", &"machete", &"katana", &"spada"]


func _ready() -> void:
	var holder := Node3D.new()
	holder.name = "Oggetti"
	add_child(holder)
	for slot: Array in BANCHI:
		_place(holder, slot[0], slot[1], slot[2], slot[3])
	# la scritta sull'insegna gialla sopra la porta, leggibile da fuori (−X)
	var sign_label := Label3D.new()
	sign_label.name = "Insegna"
	sign_label.text = "ARMERIA"
	sign_label.font_size = 64
	sign_label.pixel_size = 0.006
	sign_label.outline_size = 0
	sign_label.modulate = Color(0.1, 0.1, 0.12)
	sign_label.position = Vector3(-4.135, 2.71, 0.0)
	sign_label.rotation.y = -PI / 2.0
	add_child(sign_label)
	# la lampada appesa al centro (nel modello) fa luce davvero: dentro non ci sono finestre grandi
	var lamp := OmniLight3D.new()
	lamp.name = "Lampada"
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 1.6
	lamp.omni_range = 7.5
	lamp.shadow_enabled = true
	lamp.position = Vector3(0.0, 2.3, 0.0)
	add_child(lamp)


func _place(holder: Node3D, item_id: StringName, at: Vector2, top: float, yaw_deg: float) -> void:
	var def := ItemDefinition.find(item_id)
	if def == null or not ResourceLoader.exists(def.scene_path):
		push_warning("Armeria: manca l'oggetto %s" % item_id)
		return
	# senza nominare la classe Pickup: la scena del paese si carica anche nei test, senza autoload
	var body := (load(def.scene_path) as PackedScene).instantiate() as RigidBody3D
	body.set(&"owner_id", OWNER_ID)
	body.freeze = true
	var rot := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	if item_id in LYING:
		# di piatto, con la lama lungo il banco (verso +X)
		rot = Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)
	body.transform = Transform3D(rot, Vector3(at.x, top + _lift(body, rot), at.y))
	holder.add_child(body)


## Di quanto alzare l'oggetto perché il fondo della sua scatola di collisione tocchi il piano.
static func _lift(body: Node3D, rot: Basis) -> float:
	var col := body.get_node_or_null(^"Collisione") as CollisionShape3D
	if col == null or not (col.shape is BoxShape3D):
		return 0.05
	var half := (col.shape as BoxShape3D).size / 2.0
	var lowest := INF
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var corner := rot * (col.position + Vector3(half.x * sx, half.y * sy, half.z * sz))
				lowest = minf(lowest, corner.y)
	return -lowest + 0.005
