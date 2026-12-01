class_name ZombieData
extends Resource
## I numeri degli zombie della zona lontana (release 0.3): salute, passo, vista, il
## loro colpo e quanto incassano per tipo d'arma. Un file in data/zombie/; lo legge il
## corpo (actors/zombie/zombie.gd) e la conta dei danni (CombatRules.resist_factor).
## Gli zombie non hanno una mente (niente NpcMind, niente WorldState.minds): non sono
## abitanti, non ricordano e non si raccontano.

@export var id: StringName = &"zombie"
## Salute piena (un abitante ne ha 100).
@export var health := 160.0
## Metri al secondo: quando vagano e quando ti hanno visto.
@export var walk_speed := 0.9
@export var run_speed := 2.9
## Da quanti metri ti vedono, e da quanti ti sentono sparare (in più alla vista).
@export var sight := 26.0
@export var hearing := 60.0
## Il loro colpo: l'arma in data/armi/ (WeaponData, item_id del colpo).
@export var attack_id: StringName = &"morso_zombie"

@export_group("Resistenza")
## Quanto del danno passa, per tipo d'arma (1 = tutto). Molto duri contro le armi da
## fuoco: a pallottole ci vuole un caricatore, con una lama pochi colpi.
@export var firearm_factor := 0.3
@export var explosion_factor := 0.5
@export var melee_factor := 1.0
@export var fist_factor := 0.5

@export_group("Zona")
## Secondi reali prima che un corpo sparisca e prima che uno nuovo prenda il suo posto.
@export var corpse_seconds := 40.0
@export var respawn_seconds := 120.0


static func load_default() -> ZombieData:
	return load("res://data/zombie/zombie.tres") as ZombieData


## L'id di un corpo zombie: quello del tipo più un numero (zombie_3).
func body_id(n: int) -> StringName:
	return StringName("%s_%d" % [id, n])


## Questo id è di uno zombie? (chi ti ha ucciso, nell'overlay: il corpo può non esserci più)
static func is_zombie_id(who: StringName) -> bool:
	return String(who).begins_with(String(load_default().id) + "_") or who == load_default().id


func attack() -> WeaponData:
	return WeaponData.for_item(attack_id)
