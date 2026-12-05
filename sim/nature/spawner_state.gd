class_name SpawnerState
extends RefCounted
## Lo stato di una fonte di oggetti (funghi, fiori, frutti, legna: `item_spawner.gd`):
## cosa c'è adesso attorno a lei, quando è nato ogni pezzo (per il marciume) e da
## quante ore aspetta di farne ricomparire uno. Un fungo raccolto quindi resta
## raccolto dopo il caricamento, e il suo ritorno riparte da dove era arrivato.
## Solo dati: il nodo li scrive e li rilegge (`save_system` → sezione `fonti`).

## Ore di gioco da quando la fonte ha fatto nascere qualcosa.
var hours_since_spawn := 0.0
## Un pezzo per riga: scene, pos (locale alla fonte), yaw, born (ore di gioco), frozen.
var items: Array[Dictionary] = []


func add(scene_path: String, pos: Vector3, yaw: float, born: float, frozen: bool) -> void:
	items.append({
		"scene": scene_path, "pos": pos.snappedf(0.001), "yaw": snappedf(yaw, 0.001),
		"born": snappedf(born, 0.01), "frozen": frozen,
	})


func to_dict() -> Dictionary:
	return {"hours": snappedf(hours_since_spawn, 0.01), "items": items.duplicate(true)}


## `now` serve a non far nascere un pezzo "dal futuro" se l'orologio è tornato indietro.
static func from_dict(d: Dictionary, now: float) -> SpawnerState:
	var s := SpawnerState.new()
	s.hours_since_spawn = maxf(0.0, float(d.get("hours", 0.0)))
	for row: Variant in d.get("items", []):
		if not row is Dictionary:
			continue
		var scene := String(row.get("scene", ""))
		if scene == "":
			continue
		s.items.append({
			"scene": scene, "pos": SaveCodec.vec3(row.get("pos"), Vector3.ZERO),
			"yaw": float(row.get("yaw", 0.0)), "born": minf(float(row.get("born", now)), now),
			"frozen": bool(row.get("frozen", false)),
		})
	return s
