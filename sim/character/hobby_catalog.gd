class_name HobbyCatalog
extends Resource
## L'elenco dei passatempi possibili (data/hobbies/catalogo.tres).

const DEFAULT_PATH := "res://data/hobbies/catalogo.tres"

@export var hobbies: Array[HobbyDefinition] = []


## Il catalogo del gioco, o uno vuoto se il file non c'è.
static func load_default() -> HobbyCatalog:
	if ResourceLoader.exists(DEFAULT_PATH):
		return load(DEFAULT_PATH) as HobbyCatalog
	return HobbyCatalog.new()


func find(id: StringName) -> HobbyDefinition:
	for h in hobbies:
		if h.id == id:
			return h
	return null
