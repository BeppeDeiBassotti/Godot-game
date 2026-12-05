class_name AudioSettings
extends RefCounted
## Volumi scelti dal giocatore: uno generale e uno per categoria di suoni.
## Logica pura (nessun nodo): i valori vanno da 0 (muto) a 1 (pieno) e si
## trasformano in decibel per i bus audio. Il salvataggio su file lo fa l'autoload
## Audio (`user://impostazioni_audio.cfg`).

const MASTER := &"Master"
## Categorie con i bus corrispondenti: id, nome a schermo, volume di partenza.
## Le campane partono più basse delle altre: si sentono in tutta la valle. Gli animali
## (versi delle bestie e cinguettii) partono bassi: ripetuti, a lungo stancano.
const CATEGORIES := [
	{"id": &"Generale", "label": "Generale", "default": 1.0},
	{"id": &"Ambiente", "label": "Ambiente", "default": 1.0},
	{"id": &"Effetti", "label": "Effetti", "default": 1.0},
	{"id": &"Campane", "label": "Campane", "default": 0.5},
	{"id": &"Animali", "label": "Animali", "default": 0.35},
	{"id": &"Voci", "label": "Voci (borbottio)", "default": 0.6},
]
## Il bus generale è il Master di Godot.
const BUS_FOR_GENERAL := &"Master"

var _volumes: Dictionary = {}  # StringName -> float 0..1


func _init() -> void:
	reset()


func reset() -> void:
	for c: Dictionary in CATEGORIES:
		_volumes[c["id"]] = float(c["default"])


func get_volume(id: StringName) -> float:
	return float(_volumes.get(id, 1.0))


func set_volume(id: StringName, value: float) -> void:
	if _volumes.has(id):
		_volumes[id] = clampf(value, 0.0, 1.0)


## Decibel per il bus (0 = muto → -80).
func db(id: StringName) -> float:
	var v := get_volume(id)
	return -80.0 if v <= 0.001 else linear_to_db(v)


func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in _volumes:
		out[String(id)] = _volumes[id]
	return out


## Legge un dizionario salvato; chiavi sconosciute o valori strani vengono ignorati.
func from_dict(d: Dictionary) -> void:
	for key: Variant in d:
		var v: Variant = d[key]
		if (v is float or v is int):
			set_volume(StringName(key), float(v))
