class_name GrabRules
extends RefCounted
## Afferrare un oggetto del mondo e portarlo davanti a sé (tenendo premuto E), come
## nei giochi in prima persona: le regole pure. Il gesto fisico sta in
## actors/character/character_grab.gd (CharacterGrab), così lo sanno fare giocatore e NPC.
##
## - Un tocco di E raccoglie in tasca come sempre; tenuto premuto afferra.
## - Gli oggetti ingombranti (ItemDefinition.carry = CARRY_BULKY: sedie, casse,
##   damigiane) non entrano in tasca: si possono solo spostare così.
## - La roba di un altro, a gradi (Offense): prenderla in mano davanti a qualcuno è una
##   stramberia (un rimprovero: "mettila giù"); portarla lontano dal suo posto o fuori
##   dalla casa del padrone è una bravata (un avvertimento: "riportala"); diventa un
##   furto solo se non torna al suo posto (HomeTheft.CARRIED_GRACE_HOURS). Rimessa a
##   posto, chi era in allarme si calma.
## Logica pura: niente nodi.

## Secondi di E tenuto premuto prima che diventi "afferra" (sotto è un tocco).
const HOLD_SECONDS := 0.35
## Oltre questo peso (kg) non si solleva da soli.
const MAX_WEIGHT := 40.0
## Fino a questo peso si porta senza rallentare.
const LIGHT_WEIGHT := 4.0
## Il passo con il peso massimo, rispetto a quello normale.
const HEAVY_SPEED_FACTOR := 0.5
## A che distanza dagli occhi si tiene (m): le cose piccole più vicine.
const HOLD_DISTANCE := 1.3
const HOLD_DISTANCE_BULKY := 1.7
## Se l'oggetto resta più lontano di così dal punto in cui lo si tiene (incastrato
## contro un muro), la presa si perde.
const LOSE_DISTANCE := 1.6
## Velocità di lancio (m/s): le cose leggere volano, quelle pesanti si spingono appena.
const THROW_SPEED_MAX := 10.0
const THROW_SPEED_MIN := 2.0
## Oltre questi metri dal suo posto, la roba di un altro è "portata via".
const TAKEN_DISTANCE := 12.0
## Spostata di almeno questi metri dal suo posto, chi vede dice qualcosa ("mettila giù").
const MEDDLE_DISTANCE := 0.6
## Rimessa entro questi metri dal suo posto (e nella casa giusta) è "tornata".
const RETURNED_DISTANCE := 4.0

## Valori di ItemDefinition.carry.
const CARRY_POCKET := &"tasca"
const CARRY_BULKY := &"ingombrante"

## Messaggi a schermo.
const LINES := {
	&"troppo_pesante": "È troppo pesante da sollevare.",
	&"ingombrante": "È troppo ingombrante per metterlo in tasca: tieni premuto E per spostarlo.",
	&"occupato": "C'è qualcuno seduto sopra.",
}


## Si può afferrare? (peso; chi è seduto sopra lo dice il corpo).
static func can_grab(def: ItemDefinition) -> bool:
	return def != null and def.weight <= MAX_WEIGHT


## Si può mettere in tasca (inventario, contenitori)? Gli ingombranti no.
static func can_pocket(def: ItemDefinition) -> bool:
	return def != null and not def.is_bulky()


## A che distanza davanti agli occhi lo si tiene.
static func hold_distance(def: ItemDefinition) -> float:
	return HOLD_DISTANCE_BULKY if def != null and def.is_bulky() else HOLD_DISTANCE


## Quanto si rallenta portandolo (1 = passo normale): niente sotto LIGHT_WEIGHT,
## fino a HEAVY_SPEED_FACTOR al peso massimo.
static func speed_factor(weight: float) -> float:
	if weight <= LIGHT_WEIGHT:
		return 1.0
	var t := clampf((weight - LIGHT_WEIGHT) / (MAX_WEIGHT - LIGHT_WEIGHT), 0.0, 1.0)
	return lerpf(1.0, HEAVY_SPEED_FACTOR, t)


## Con in mano una cosa ingombrante o pesante non si corre e non si salta.
static func may_run(def: ItemDefinition) -> bool:
	return def == null or (not def.is_bulky() and def.weight <= LIGHT_WEIGHT)


## Velocità con cui parte lanciandolo: più pesa, meno va lontano.
static func throw_speed(weight: float) -> float:
	var t := clampf(weight / MAX_WEIGHT, 0.0, 1.0)
	return lerpf(THROW_SPEED_MAX, THROW_SPEED_MIN, sqrt(t))


## La roba di `owner_id` portata da `carrier_id` è "portata via"? Sì se è lontana più
## di TAKEN_DISTANCE dal suo posto, o se il suo posto era in casa del padrone e ora non
## è più lì (`home_house` = di chi è la casa dov'era, `now_house` = dov'è adesso).
static func is_taken_away(owner_id: StringName, carrier_id: StringName, home: Vector3, now: Vector3, home_house: StringName, now_house: StringName) -> bool:
	if owner_id == &"" or owner_id == carrier_id:
		return false
	if home_house == owner_id and now_house != owner_id:
		return true
	return _flat_distance(home, now) > TAKEN_DISTANCE


## La roba di un altro tenuta in mano e mossa dal suo posto, ma non ancora portata via:
## chi guarda lo trova strano e lo dice, niente di più (Offense.on_meddling).
static func is_meddling(home: Vector3, now: Vector3) -> bool:
	return _flat_distance(home, now) >= MEDDLE_DISTANCE


## Rimessa al suo posto: abbastanza vicina e, se era in casa del padrone, di nuovo lì.
static func is_back_home(owner_id: StringName, home: Vector3, now: Vector3, home_house: StringName, now_house: StringName) -> bool:
	if home_house == owner_id and now_house != owner_id:
		return false
	return _flat_distance(home, now) <= RETURNED_DISTANCE


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() + absf(a.y - b.y) * 0.5
