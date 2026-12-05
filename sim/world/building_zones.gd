class_name BuildingZones
extends RefCounted
## Dove finiscono i muri degli edifici: una scatola orientata per edificio, presa dal
## modello all'avvio (world/navigazione.gd). Serve a dire "sei dentro" solo a chi è
## davvero tra i muri: sotto la gronda, nell'orto o sotto un albero accanto a casa c'è
## qualcosa sopra la testa e muri tutto attorno, ma non si è in casa di nessuno.
## Logica pura: niente nodi. Vedi docs/sistemi/percezione_e_proprieta.md.

## Quanto si stringe la scatola del modello in pianta (m): la gronda sporge dai muri.
const EAVE_MARGIN := 0.7

## Attorno a una casa, entro questi metri dai muri, si è "nel suo cortile".
const YARD_MARGIN := 2.5
## E entro questi metri da una postazione all'aperto di quella casa (l'orto, il ceppo
## della legna, il banco sotto la tettoia).
const SPOT_RADIUS := 2.2

## id dell'edificio -> {"inverse": Transform3D (dal mondo all'edificio), "box": AABB}.
var boxes: Dictionary = {}
## Le postazioni: [{"place": luogo a cui appartengono, "pos": Vector3}].
var spots: Array[Dictionary] = []


## Registra un edificio: `to_world` è la sua trasformazione, `model_box` la scatola del
## modello nelle sue coordinate (tetto e gronde compresi). `exact` = la scatola è già
## la pianta dei muri (dal generatore): non si stringe.
func add(id: StringName, to_world: Transform3D, model_box: AABB, exact := false) -> void:
	var box := model_box
	if exact:
		boxes[id] = {"inverse": to_world.affine_inverse(), "box": box}
		return
	var cut := Vector3(minf(EAVE_MARGIN, box.size.x * 0.25), 0.0, minf(EAVE_MARGIN, box.size.z * 0.25))
	box.position += cut
	box.size -= cut * 2.0
	boxes[id] = {"inverse": to_world.affine_inverse(), "box": box}


func is_empty() -> bool:
	return boxes.is_empty()


## L'edificio tra i cui muri sta `pos` (&"" = all'aperto).
func building_at(pos: Vector3) -> StringName:
	for id: StringName in boxes:
		var b: Dictionary = boxes[id]
		if (b["box"] as AABB).has_point((b["inverse"] as Transform3D) * pos):
			return id
	return &""


## Registra una postazione (world/postazione.gd): quelle all'aperto fanno "cortile".
func add_spot(place_id: StringName, pos: Vector3) -> void:
	for s: Dictionary in spots:
		if s["place"] == place_id and (s["pos"] as Vector3).distance_to(pos) < 0.05:
			return
	spots.append({"place": place_id, "pos": pos})


## Il luogo nel cui cortile sta `pos`, all'aperto: accanto a una postazione esterna
## (restituisce il luogo della postazione) o a ridosso dei muri di un edificio
## (restituisce l'id dell'edificio). &"" = da nessuna parte, o al chiuso. Di chi è il
## cortile lo dice chi chiama, dal luogo: una bottega o la chiesa non ne hanno.
func yard_at(pos: Vector3) -> StringName:
	var chest := pos + Vector3(0.0, 1.0, 0.0)
	if building_at(chest) != &"":
		return &""
	for s: Dictionary in spots:
		var at: Vector3 = s["pos"]
		if absf(at.y - pos.y) < 1.5 and Vector2(at.x - pos.x, at.z - pos.z).length() <= SPOT_RADIUS and building_at(at + Vector3(0.0, 1.0, 0.0)) == &"":
			return s["place"]
	for id: StringName in boxes:
		var b: Dictionary = boxes[id]
		var wide := (b["box"] as AABB).grow(YARD_MARGIN + EAVE_MARGIN)
		if wide.has_point((b["inverse"] as Transform3D) * chest):
			return id
	return &""
