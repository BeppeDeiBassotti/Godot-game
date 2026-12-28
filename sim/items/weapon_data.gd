class_name WeaponData
extends Resource
## I numeri di un'arma, o di un attrezzo con cui si può colpire.
## Un file per oggetto: data/armi/<item_id>.tres (generati da tools/modelli/genera_oggetti.py,
## ma si possono ritoccare a mano dall'editor).

const KIND_MELEE := &"corpo_a_corpo"
const KIND_FIREARM := &"fuoco"
## Si lancia (granata): l'oggetto stesso è il colpo e si consuma.
const KIND_THROWN := &"lancio"
## Proiettili che non sono un raggio istantaneo.
const PROJECTILE_ROCKET := &"razzo"
const PROJECTILE_GRENADE := &"granata"

@export var item_id: StringName
## &"corpo_a_corpo" oppure &"fuoco".
@export var kind: StringName = KIND_MELEE
## Danno per colpo (per le armi a pallini: per ogni pallino).
@export var damage := 10.0
## Secondi minimi tra due colpi o due fendenti.
@export var fire_interval := 0.5
## Spinta data agli oggetti fisici colpiti.
@export var impulse := 4.0

## Moltiplicatore del danno alla testa (CombatRules.damage_for): 2 di solito, di più
## per le armi precise (cecchino, katana).
@export var head_factor := 2.0
## Metri entro cui gli abitanti sentono il colpo (WorldState.report_shot); 0 = silenziosa.
@export var noise_radius := 0.0

## Ci vogliono due mani (fucili, spade lunghe, attrezzi dal manico lungo): con un braccio
## fuori uso non si tiene (modalità Survival, AgentState.can_hold).
@export var two_handed := false

@export_group("Corpo a corpo")
## Portata in metri dal centro della vista.
@export var reach := 1.6
## Ampiezza del fendente in gradi: le lame lunghe prendono anche chi non è proprio al centro.
@export var sweep_deg := 0.0
## Secondi tra il clic e il colpo che arriva (le armi pesanti si caricano).
@export var windup := 0.12
## Ha il filo o la punta (coltello, accetta, katana): può uccidere, mentre bastoni e
## attrezzi senza lama lasciano solo a terra (CombatRules.is_lethal).
@export var edged := false
## Quanto para tenendola davanti (0..1, BlockRules): una spada molto, un coltello poco.
@export var block := 0.6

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
## Tenendo premuto continua a sparare (AK-47).
@export var automatic := false
## Campo visivo mirando con il tasto destro (gradi); 0 = non si mira.
@export var aim_fov := 0.0
## Mirando la dispersione si moltiplica per questo (il cecchino a vista è preciso solo col mirino).
@export var aim_spread_factor := 0.4
## Gradi di dispersione in più correndo (a piena velocità).
@export var move_spread_deg := 2.0
## Mirino ottico: mirando si vede attraverso il cannocchiale.
@export var scope := false
## Tacca di mira dietro, nelle coordinate del modello (la linea di mira va dritta verso −Z,
## parallela alla canna): mirando, l'arma si sposta perché questo punto stia al centro della
## vista. ZERO = nessuna tacca (si usa solo il cannocchiale o niente).
@export var iron_sight := Vector3.ZERO
## A che distanza dall'occhio sta la tacca mirando (m): la pistola a braccio teso, i fucili vicini.
@export var sight_relief := 0.15
## Colpi a raggio istantaneo (vuoto) o un proiettile che vola (&"razzo", &"granata").
@export var projectile: StringName
## Velocità del proiettile o del lancio (m/s).
@export var projectile_speed := 30.0

@export_group("Esplosione")
## Raggio dell'esplosione (m) e danno al centro: cala con la distanza (BlastRules).
@export var blast_radius := 0.0
@export var blast_damage := 0.0
## Secondi tra il lancio e lo scoppio (granate).
@export var fuse := 3.0


func is_firearm() -> bool:
	return kind == KIND_FIREARM


func is_thrown() -> bool:
	return kind == KIND_THROWN


func explodes() -> bool:
	return blast_radius > 0.0 and blast_damage > 0.0


func can_aim() -> bool:
	return aim_fov > 0.0


## La dispersione in gradi ora: mirando si stringe, correndo si allarga
## (`move_ratio` = velocità / velocità di corsa, 0..1).
func spread_now(aiming: bool, move_ratio: float) -> float:
	var s := spread_deg * (aim_spread_factor if aiming else 1.0)
	return s + move_spread_deg * clampf(move_ratio, 0.0, 1.0)


## I dati dell'arma per un oggetto, o null se l'oggetto non colpisce (es. il cibo).
static func for_item(id: StringName) -> WeaponData:
	var path := "res://data/armi/%s.tres" % id
	if not ResourceLoader.exists(path):
		return null
	return load(path) as WeaponData
