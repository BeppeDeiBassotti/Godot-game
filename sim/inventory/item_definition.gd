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
## Volume in litri (la scatola che contiene il modello): dice quanti ne stanno in una
## casella e se va in tasca (ItemSize). 0 = stimato dal peso. Lo scrivono i generatori.
@export var volume: float = 0.0
## Scena da usare per mettere l'oggetto nel mondo (RigidBody3D + world/items/pickup.gd).
## È un percorso e non un PackedScene per evitare il riferimento circolare
## (la scena punta già a questo .tres).
@export_file("*.tscn") var scene_path: String
## Categorie: &"cibo", &"attrezzo", &"arma", &"combustibile", ...
@export var tags: Array[StringName] = []
## Come si porta: &"tasca" (in inventario, il solito) o &"ingombrante" (sedie, casse,
## damigiane: non entra in tasca né nei contenitori, si sposta solo afferrandolo con E
## tenuto premuto). Vedi GrabRules.
@export var carry: StringName = &"tasca"
@export_group("Zaino")
## Se > 0 l'oggetto si indossa sulla schiena (AgentState.SLOT_BACK) e aggiunge
## queste caselle all'inventario.
@export var extra_slots: int = 0
## Peso in più (kg) che si può portare indossandolo.
@export var extra_weight: float = 0.0
@export_group("Capo")
## Se non è vuoto l'oggetto è un capo da indossare e va in questo posto del corpo
## (ClothingRules.SLOTS: &"testa", &"busto", &"gambe", &"piedi"). Chiunque lo può mettere.
@export var wear_slot: StringName = &""
## Colore del capo: la maglia (busto), i pantaloni (gambe), le scarpe (piedi).
@export var wear_color := Color(0.5, 0.5, 0.5)
## Colore dei pezzi sopra (gilet, grembiule, sciarpa, copricapo).
@export var wear_accent := Color(0.4, 0.33, 0.25)
## I pezzi che disegna sul corpo (CharacterOutfit.GARMENTS: &"gilet_v", &"gonna", &"stivali"...).
@export var wear_parts: Array[StringName] = []
## Per la testa: quale copricapo (CharacterOutfit.HEADWEAR).
@export var wear_headwear: StringName = &""
@export_group("Chiave")
## Se non è vuoto, l'oggetto è una chiave e apre la serratura con questo id
## (vedi data/locks/ e LockRegistry). Più copie = più ItemInstance dello stesso tipo.
@export var opens_lock: StringName = &""

static var _catalog: Dictionary = {}  # StringName -> ItemDefinition


func has_tag(tag: StringName) -> bool:
	return tags.has(tag)


## Vero se si indossa sulla schiena (uno zaino, una gerla...).
func is_backpack() -> bool:
	return extra_slots > 0 or extra_weight > 0.0


## Vero se è ingombrante: si sposta afferrandolo, non si mette in tasca (GrabRules).
func is_bulky() -> bool:
	return carry == &"ingombrante"


## Vero se è un capo da indossare (ClothingRules).
func is_garment() -> bool:
	return wear_slot != &""


## Vero se è una chiave (apre una serratura).
func is_key() -> bool:
	return opens_lock != &""


## Tutti i tipi di data/items/.
static func all() -> Array[ItemDefinition]:
	find(&"")  # riempie il catalogo
	var out: Array[ItemDefinition] = []
	for def: ItemDefinition in _catalog.values():
		out.append(def)
	return out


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
