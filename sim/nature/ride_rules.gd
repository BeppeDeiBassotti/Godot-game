class_name RideRules
extends RefCounted
## Cavalcare (scheda "cavallo cavalcabile"): cosa succede premendo E su una bestia e a che
## velocità va chi la monta. Logica pura: il corpo sta in actors/animal/animal.gd (la
## cavalcata) e in actors/player/player.gd (il giocatore che sta in sella).
##
## Regola scelta dall'utente: il cavallo si monta solo con la sella, che si trova soltanto
## nella cascina. La sella si mette una volta (E sul cavallo avendola con sé: sparisce
## dalle tasche e resta sul cavallo, anche nel salvataggio); poi basta E per montare.

## Id dell'oggetto sella (data/items/sella.tres).
const SADDLE_ID := &"sella"
## Passo e galoppo (m/s): Maiusc per galoppare.
const TROT_SPEED := 3.4
const GALLOP_SPEED := 8.5
## Quanto in fretta la bestia prende velocità e frena (m/s²).
const ACCEL := 9.0
## Dove sta il giocatore: i suoi piedi sopra il punto a terra del cavallo (m).
const SEAT_HEIGHT := 0.85
## Un po' indietro rispetto al centro del cavallo (m, verso la coda).
const SEAT_BACK := 0.1
## Di quanto si scende di lato (m).
const DISMOUNT_SIDE := 1.4

## Le cose che E può fare su una bestia.
const MOUNT := &"monta"
const SADDLE_AND_MOUNT := &"sella_e_monta"
const NEEDS_SADDLE := &"serve_la_sella"
const PET := &"accarezza"


## Cosa fa E: `rideable` = il tipo si può cavalcare; `saddled` = la sella è già sul cavallo;
## `has_saddle` = chi preme la porta con sé.
static func action(rideable: bool, saddled: bool, has_saddle: bool) -> StringName:
	if not rideable:
		return PET
	if saddled:
		return MOUNT
	return SADDLE_AND_MOUNT if has_saddle else NEEDS_SADDLE


## Il suggerimento sotto il mirino per quell'azione.
static func hint(act: StringName, pet_hint: String, name: String) -> String:
	match act:
		MOUNT:
			return "E: monta %s" % name
		SADDLE_AND_MOUNT:
			return "E: metti la sella a %s e montala" % name
		_:
			return pet_hint


## Velocità voluta da chi sta in sella: `dir` è la direzione dei tasti nel mondo (lunghezza
## fino a 1). Indietro si va piano, come un cavallo che fa marcia indietro.
static func target_velocity(dir: Vector3, backwards: bool, gallop: bool) -> Vector3:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() > 1.0:
		flat = flat.normalized()
	var speed := GALLOP_SPEED if gallop and not backwards else TROT_SPEED
	if backwards:
		speed *= 0.4
	return flat * speed
