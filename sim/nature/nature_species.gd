class_name NatureSpecies
extends Resource
## Una specie che si raccoglie in natura (fungo, fiore, frutto del bosco):
## DOVE nasce (quota, alberi ospiti, fiume, pascolo), QUANDO (mesi) e cosa
## succede a mangiarla. È un modello condiviso in data/natura/<id>.tres,
## generato da tools/modelli/genera_natura.py insieme all'oggetto (ItemDefinition
## in data/items/<item_id>.tres) che la rappresenta nel mondo.

const DIR := "res://data/natura/"

enum River { ANY, NEAR, FAR }

## Uguale all'id del suo ItemDefinition: &"porcino", &"tignosa_verdognola", ...
@export var item_id: StringName
@export var scientific_name: String
@export var common_name: String
## &"fungo", &"fiore", &"frutto".
@export var kind: StringName = &"fungo"
## &"commestibile", &"non_commestibile", &"tossico", &"mortale", &"psicoattivo".
@export var edibility: StringName = &"commestibile"

@export_group("Dove e quando")
## Mesi in cui nasce (1 = gennaio).
@export var months: Array[int] = []
## Quota in metri sul livello del mare (TerrainZones.altitude_slm).
@export var min_altitude: float = 0.0
@export var max_altitude: float = 3000.0
## Alberi con cui vive (id di TerrainZones.trees_near). Vuoto = non serve un albero.
@export var hosts: Array[StringName] = []
## Se vero cresce solo nei pascoli concimati (TerrainZones.is_pasture).
@export var needs_pasture: bool = false
## Se vero non nasce nei pascoli concimati (troppo azoto, troppo calpestio).
@export var avoids_pasture: bool = false
@export var river: River = River.ANY
## Metri dal torrente entro cui è "vicino" (o oltre cui è "lontano").
@export var river_distance: float = 40.0
## Peso nella scelta: 1 = comune, 0.05 = molto raro.
@export var abundance: float = 1.0
## Quanti ne nascono insieme (i chiodini fanno cespi).
@export var cluster_min: int = 1
@export var cluster_max: int = 1
## Se non è vuoto non nasce da solo: lo trova solo questo animale (&"maiale_tartufo").
@export var found_by: StringName = &""

@export_group("Se lo mangi")
## &"" = niente; &"gastro", &"amaro", &"allucinazioni", &"panterinico",
## &"epatico" (Amanita phalloides), &"renale" (Cortinarius orellanus).
## AgentCondition sa cosa fa ogni effetto.
@export var effect: StringName = &""
## Ore di gioco tra il pasto e i primi sintomi.
@export var onset_hours: float = 0.0
## Ore di gioco in cui i sintomi durano.
@export var duration_hours: float = 0.0
## Salute tolta in tutto (su 100). Oltre 100 è mortale se nessuno interviene.
@export var damage: float = 0.0

static var _catalog: Dictionary = {}  # StringName (item_id) -> NatureSpecies


## "Boletus edulis - porcino": come si mostra a schermo.
func label() -> String:
	return "%s - %s" % [scientific_name, common_name]


func grows_in_month(month: int) -> bool:
	return months.has(month)


## Tutte le specie di data/natura/.
static func all() -> Array[NatureSpecies]:
	_load()
	var out: Array[NatureSpecies] = []
	for s: NatureSpecies in _catalog.values():
		out.append(s)
	return out


## La specie di un oggetto (null se l'oggetto non viene dalla natura).
static func for_item(id: StringName) -> NatureSpecies:
	_load()
	return _catalog.get(id)


static func _load() -> void:
	if not _catalog.is_empty() or not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		var path := DIR + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var s := load(path) as NatureSpecies
			if s != null:
				_catalog[s.item_id] = s
