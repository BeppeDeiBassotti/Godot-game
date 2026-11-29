class_name WeaponData
extends Resource
## I numeri di un'arma, o di un attrezzo con cui si può colpire.
## Un file per oggetto: data/armi/<item_id>.tres (generati da tools/modelli/genera_oggetti.py,
## ma si possono ritoccare a mano dall'editor).

const KIND_MELEE := &"corpo_a_corpo"
const KIND_FIREARM := &"fuoco"

@export var item_id: StringName
## &"corpo_a_corpo" oppure &"fuoco".
@export var kind: StringName = KIND_MELEE
## Danno per colpo (per le armi a pallini: per ogni pallino).
@export var damage := 10.0
## Secondi minimi tra due colpi o due fendenti.
@export var fire_interval := 0.5
## Spinta data agli oggetti fisici colpiti.
@export var impulse := 4.0

@export_group("Corpo a corpo")
## Portata in metri dal centro della vista.
@export var reach := 1.6

@export_group("Arma da fuoco")
@export var magazine_size := 0
@export var reload_time := 1.5
## Pallini per colpo: 1 per la pistola, molti per il fucile da caccia.
@export var pellets := 1
## Apertura del cono di dispersione, in gradi.
@export var spread_deg := 1.0
@export var range_m := 50.0
## Oggetto che contiene le munizioni giuste (es. &"scatola_cartucce").
@export var ammo_id: StringName
## Colpi di scorta quando si trova l'arma.
@export var start_reserve := 0
## Quanto si alza la vista a ogni colpo, in gradi.
@export var recoil_deg := 3.0


func is_firearm() -> bool:
	return kind == KIND_FIREARM


## I dati dell'arma per un oggetto, o null se l'oggetto non colpisce (es. il cibo).
static func for_item(id: StringName) -> WeaponData:
	var path := "res://data/armi/%s.tres" % id
	if not ResourceLoader.exists(path):
		return null
	return load(path) as WeaponData
