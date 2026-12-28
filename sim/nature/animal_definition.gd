class_name AnimalDefinition
extends Resource
## Il TIPO di un animale (data/animali/<id>.tres): come si muove, di chi ha
## paura, chi segue, cosa lascia (bottino). Un animale nuovo = un nuovo .tres.

@export var id: StringName
@export var display_name: String
## Modello .glb (generato da tools/modelli/genera_natura.py).
@export_file("*.glb") var model_path: String
## Dimensioni del corpo (m) per la collisione: larghezza, altezza, lunghezza.
@export var body_size: Vector3 = Vector3(0.4, 0.5, 0.8)

@export_group("Comportamento")
@export var walk_speed: float = 1.2
@export var run_speed: float = 5.0
@export var health: float = 40.0
## Se qualcuno (giocatore o NPC) si avvicina più di così, scappa. 0 = non scappa mai.
@export var flee_distance: float = 0.0
## Quanto si allontana da casa (o dal padrone) quando gironzola.
@export var wander_radius: float = 10.0
## Id del Character da seguire (&"ernesto", &"ottavio"). &"" = nessuno.
@export var owner_id: StringName = &""
## Lo segue sempre, a pochi metri (la capra del margaro, scheda 14): dorme quando dorme
## lui (davanti a casa), aspetta fuori dalle case private, entra nei posti pubblici.
@export var follows_owner: bool = false
## Quanto gli resta lontano al massimo, se segue sempre (m).
@export var follow_distance: float = 2.5
## Ore di sonno (stanno fermi): da sleep_from a sleep_to.
@export var sleep_from: int = 22
@export var sleep_to: int = 6
## Se ferito, invece di scappare carica chi l'ha colpito (il cinghiale).
@export var charges_when_hurt: bool = false
@export var charge_damage: float = 15.0
## Se vero cerca tartufi dove ce ne sono (il maiale di Ernesto).
@export var truffle_finder: bool = false

## Si può montare, con la sella (RideRules): il cavallo.
@export var rideable: bool = false

## Verso (id di autoload/audio.gd, docs/AUDIO.md). &"" = muto.
@export var sound: StringName = &""

@export_group("Carezze")
## Come si chiama nel suggerimento: "E: accarezza il gatto".
@export var pet_name: String = ""
## Cosa fa quando lo accarezzi ("fa le fusa"). Vuoto = selvatico, non si lascia toccare.
@export var pet_reaction: String = ""
## Il verso mentre lo accarezzi (&"" = il suo `sound`).
@export var pet_sound: StringName = &""

@export_group("Bottino")
## Cosa lascia se muore: item_id -> quanti.
@export var loot: Dictionary = {}
