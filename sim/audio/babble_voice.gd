class_name BabbleVoice
extends RefCounted
## Il "borbottio" dei dialoghi: niente parole vere, solo sillabe brevi generate
## al volo mentre la battuta compare, come nei giochi alla Animal Crossing.
## Ogni NPC ha un timbro suo (altezza e velocità, ricavati dall'id e dalla
## statura); l'umore lo sposta: contento = più acuto e svelto, giù = più grave e lento.
## Logica pura (R1, R11): restituisce numeri e campioni, la UI li suona.

const MIX_RATE := 22050
## Durata di una sillaba (secondi) a velocità normale.
const SYLLABLE_SECONDS := 0.075
## Una sillaba ogni tanti caratteri che compaiono.
const CHARS_PER_SYLLABLE := 3
## Quante sillabe diverse si preparano per ogni voce.
const BANK_SIZE := 12

## Altezza di base (Hz) e moltiplicatore di velocità.
var pitch: float = 220.0
var speed: float = 1.0


## La voce di un personaggio. `height_scale` (0.8..1.2): chi è più alto ha la
## voce più grave. `satisfaction` 0..100: l'umore.
static func for_speaker(id: StringName, height_scale: float, satisfaction: float) -> BabbleVoice:
	var v := BabbleVoice.new()
	# Un numero stabile per ogni id: la stessa voce a ogni partita.
	var h := absi(hash(String(id))) % 1000 / 1000.0
	v.pitch = lerpf(150.0, 320.0, h) / clampf(height_scale, 0.8, 1.2)
	v.speed = lerpf(0.85, 1.2, fmod(h * 7.0, 1.0))
	var mood := clampf((satisfaction - 50.0) / 50.0, -1.0, 1.0)
	v.pitch *= 1.0 + mood * 0.12
	v.speed *= 1.0 + mood * 0.15
	return v


## Secondi tra una sillaba e l'altra.
func gap_seconds() -> float:
	return SYLLABLE_SECONDS / speed


## Una sillaba: due "formanti" (vocale) su un'onda di base, con attacco e
## coda morbidi. Restituisce campioni mono -1..1.
func syllable(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(MIX_RATE * SYLLABLE_SECONDS / speed)
	var out := PackedFloat32Array()
	out.resize(n)
	var f0 := pitch * rng.randf_range(0.9, 1.15)
	# Formanti a caso tra a/e/i/o/u: fanno sembrare sillabe diverse.
	var formants := [[730.0, 1090.0], [530.0, 1840.0], [270.0, 2290.0], [570.0, 840.0], [300.0, 870.0]]
	var f: Array = formants[rng.randi() % formants.size()]
	var glide := rng.randf_range(-0.15, 0.15)  # l'intonazione sale o scende un po'
	var phase := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var k := float(i) / n
		phase += TAU * f0 * (1.0 + glide * k) / MIX_RATE
		var base := sin(phase) * 0.6 + sin(phase * 2.0) * 0.25
		var vowel := sin(TAU * f[0] * t) * 0.35 + sin(TAU * f[1] * t) * 0.15
		var env := minf(k / 0.15, 1.0) * pow(1.0 - k, 1.5)
		out[i] = clampf((base * (0.7 + 0.3 * vowel)) * env, -1.0, 1.0)
	return out


## Campioni mono -1..1 in PCM a 16 bit (per AudioStreamWAV).
static func to_pcm16(samples: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	return bytes
