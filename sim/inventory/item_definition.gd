class_name ItemDefinition
extends Resource
## Il TIPO di un oggetto ("la mela", "la legna"): data/items/*.tres.
## È un modello condiviso e non cambia mai durante il gioco. Le singole
## mele del mondo sono ItemInstance che puntano a questo tipo.

const ITEMS_DIR := "res://data/items/"

## In italiano minuscolo: &"mela", &"legna", &"martello", ...
@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Peso in kg.
@export var weight: float = 0.5
## Scena da usare per mettere l'oggetto nel mondo (RigidBody3D + world/items/pickup.gd).
## È un percorso e non un PackedScene per evitare il riferimento circolare
## (la scena punta già a questo .tres).
@export_file("*.tscn") var scene_path: String
## Categorie: &"cibo", &"attrezzo", &"arma", &"combustibile", ...
@export var tags: Array[StringName] = []

static var _catalog: Dictionary = {}  # StringName -> ItemDefinition


func has_tag(tag: StringName) -> bool:
	return tags.has(tag)


## Trova un tipo per id cercandolo in data/items/ (null se non esiste).
## Serve a ricostruire gli oggetti dal salvataggio, che li indica per id.
static func find(item_id: StringName) -> ItemDefinition:
	if _catalog.is_empty():
		for file in DirAccess.get_files_at(ITEMS_DIR):
			var path := ITEMS_DIR + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var def := load(path) as ItemDefinition
				if def != null:
					_catalog[def.id] = def
	return _catalog.get(item_id)
