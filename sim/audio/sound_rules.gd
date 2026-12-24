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
	"greto": &"ghiaia",
	"terreno": &"erba",
}

## Attività che si sentono da vicino: animazione -> [suono, ogni quanti secondi, dB, metri].
## Un'attività nuova che fa rumore è una riga qui (e il suo suono in tools/audio/genera_suoni.py).
const ACTIVITY_SOUNDS := {
	&"spaccare_legna": [&"spacca_legna", 1.7, -3.0, 45.0],
	&"zappare": [&"zappa", 1.5, -8.0, 25.0],
	&"orto": [&"zappa", 2.4, -12.0, 18.0],
	&"intagliare": [&"intaglio", 1.2, -12.0, 12.0],
	&"bere": [&"bevi", 2.2, -12.0, 10.0],
	&"bere_seduto": [&"bevi", 5.0, -14.0, 10.0],
	&"lavarsi": [&"acqua", 1.8, -10.0, 12.0],
	&"mangiare": [&"mangia", 2.4, -14.0, 9.0],
	&"mangiare_seduto": [&"mangia", 3.0, -14.0, 9.0],
	&"cucinare": [&"pentola", 2.6, -12.0, 14.0],
	&"mungere": [&"mungi", 0.9, -12.0, 10.0],
	&"giocare_carte": [&"carta", 2.8, -12.0, 10.0],
	&"dormire": [&"russa", 4.5, -16.0, 7.0],
	&"orinare": [&"pipi", 2.6, -12.0, 9.0],
}

## Quello che il giocatore fa a un mobile (id dell'attività -> suono all'inizio).
const FIXTURE_SOUNDS := {
	&"bere": &"bevi",
	&"sciacquarsi": &"acqua",
}

## La campana suona le ore dalle 7 alle 21 (di notte il paese dorme).
const BELL_FIRST_HOUR := 7
const BELL_LAST_HOUR := 21


## Il suono di chi fa `animation` sul posto: [suono, periodo, dB, metri], o [] se è silenziosa.
static func activity_sound(animation: StringName) -> Array:
	return ACTIVITY_SOUNDS.get(animation, [])


## Il suono quando il giocatore comincia `activity_id` a un mobile (&"" = niente).
static func fixture_sound(activity_id: StringName) -> StringName:
	return FIXTURE_SOUNDS.get(activity_id, &"")


## Il suono quando smette: lo sciacquone, ma solo dove c'è l'acqua (non nelle latrine).
static func fixture_end_sound(activity_id: StringName, fixture_name: String) -> StringName:
	if activity_id == &"gabinetto" and fixture_name.to_lower().contains("gabinetto"):
		return &"sciacquone"
	return &""


## Il suono di un oggetto usato dalle mani: quello che si beve fa "glu", il resto si mastica.
static func use_sound(tags: Array) -> StringName:
	return &"bevi" if tags.has(&"bevanda") else &"mangia"


## Quanti rintocchi alle ore `hour` (0..23): 0 = silenzio.
static func bell_strokes(hour: int) -> int:
	if hour < BELL_FIRST_HOUR or hour > BELL_LAST_HOUR:
		return 0
	var h := hour % 12
	return 12 if h == 0 else h


## Volume (0..1) di ogni suono d'ambiente all'ora `hour` (0..24, con i minuti).
## Uccelli dall'alba al tramonto, grilli di notte. Niente vento: il fruscio continuo
## sembrava il mare ed è stato tolto su richiesta dell'utente.
## `bird_trees` = alberi intorno a chi ascolta: il coro di fondo degli uccelli è forte
## solo nel bosco (BirdSong.bed_amount); -1 = non contare gli alberi.
static func ambience_mix(hour: float, bird_trees: int = -1) -> Dictionary:
	var day := day_amount(hour)
	var birds := day if bird_trees < 0 else day * BirdSong.bed_amount(bird_trees)
	return {
		&"amb_uccelli": birds,
		&"amb_grilli": 1.0 - day,
	}


## 0 di notte, 1 di giorno, con passaggi morbidi all'alba (5-7) e al tramonto (19-21).
static func day_amount(hour: float) -> float:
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


## Estensioni dei suoni: .ogg (registrazioni CC0, tools/audio/importa_cc0.py) e .wav (generati).
const SOUND_EXTENSIONS: Array[String] = ["ogg", "wav"]


## Nome di un file della cartella dei suoni -> file da caricare, o "" se non è un suono.
## Nel gioco esportato restano solo i .import: "passo_erba_1.ogg.import" -> "passo_erba_1.ogg".
static func sound_file(file_name: String) -> String:
	var f := file_name.trim_suffix(".import")
	return f if f.get_extension() in SOUND_EXTENSIONS else ""


## "passo_erba_2.ogg" -> "passo_erba"; "campana.wav" resta "campana".
static func sound_id(file_name: String) -> StringName:
	var base := file_name.get_basename()
	var cut := base.rfind("_")
	if cut > 0 and base.substr(cut + 1).is_valid_int():
		return StringName(base.substr(0, cut))
	return StringName(base)
