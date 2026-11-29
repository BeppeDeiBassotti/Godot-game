class_name SoundRules
extends RefCounted
## Regole pure dell'audio (niente nodi): quando suona la campana, quanto si
## sentono uccelli e grilli a una certa ora, che superficie c'è sotto i piedi.
## Le usa l'autoload "Audio"; stanno qui per poterle provare nei test.

## Superfici dei passi. Un nodo può dichiarare la sua con il metadato "superficie".
const SURFACES: Array[StringName] = [&"erba", &"pietra", &"legno", &"ghiaia"]
const DEFAULT_SURFACE := &"erba"

## Parole nel nome di un nodo (o dei suoi genitori) -> superficie.
## Va dal più specifico al più generico: vince la prima che si trova.
const NAME_HINTS := {
	"pavimento": &"legno",
	"scala": &"legno",
	"ponte": &"legno",
	"chiesa": &"pietra",
	"fontana": &"pietra",
	"piazza": &"pietra",
	"strada": &"pietra",
	"miniera": &"ghiaia",
	"sentiero": &"ghiaia",
	"casa": &"legno",
	"osteria": &"legno",
	"stalla": &"legno",
	"terreno": &"erba",
}

## La campana suona le ore dalle 7 alle 21 (di notte il paese dorme).
const BELL_FIRST_HOUR := 7
const BELL_LAST_HOUR := 21


## Quanti rintocchi alle ore `hour` (0..23): 0 = silenzio.
static func bell_strokes(hour: int) -> int:
	if hour < BELL_FIRST_HOUR or hour > BELL_LAST_HOUR:
		return 0
	var h := hour % 12
	return 12 if h == 0 else h


## Volume (0..1) di ogni suono d'ambiente all'ora `hour` (0..24, con i minuti).
## Uccelli dall'alba al tramonto, grilli di notte, vento sempre (più forte di notte).
static func ambience_mix(hour: float) -> Dictionary:
	var day := _day_amount(hour)
	return {
		&"amb_uccelli": day,
		&"amb_grilli": 1.0 - day,
		&"amb_vento": lerpf(0.7, 0.4, day),
	}


## 0 di notte, 1 di giorno, con passaggi morbidi all'alba (5-7) e al tramonto (19-21).
static func _day_amount(hour: float) -> float:
	var h := fposmod(hour, 24.0)
	if h < 5.0 or h >= 21.0:
		return 0.0
	if h < 7.0:
		return (h - 5.0) / 2.0
	if h < 19.0:
		return 1.0
	return 1.0 - (h - 19.0) / 2.0


## Superficie dai nomi dei nodi, dal collisore verso i genitori.
## `meta` è il metadato "superficie" trovato per primo ("" se non c'è): ha la precedenza.
static func surface_from_names(names: PackedStringArray, meta: String = "") -> StringName:
	if meta != "" and StringName(meta) in SURFACES:
		return StringName(meta)
	for n in names:
		var lower := n.to_lower()
		for hint: String in NAME_HINTS:
			if lower.contains(hint):
				return NAME_HINTS[hint]
	return DEFAULT_SURFACE


## Metri tra un passo e l'altro: chi corre fa passi più lunghi.
static func step_length(noise: float) -> float:
	if noise >= 1.0:
		return 1.6
	if noise <= 0.2:
		return 0.9
	return 1.25


## Volume dei passi in decibel: accovacciati quasi non si sentono.
static func step_volume_db(noise: float) -> float:
	return linear_to_db(clampf(0.25 + noise * 0.75, 0.05, 1.0))


## Indice di una variante a caso tra `count`, evitando di ripetere `last` se si può.
static func pick_variant(count: int, rng: RandomNumberGenerator, last: int = -1) -> int:
	if count <= 1:
		return 0
	if last < 0 or last >= count:
		return rng.randi_range(0, count - 1)
	var i := rng.randi_range(0, count - 2)
	if i >= last:
		i += 1
	return i
