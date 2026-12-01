class_name PhraseModel
extends Resource
## Il mini-modello che capisce le frasi scritte dal giocatore: un classificatore
## lineare su parole e pezzi di parola, addestrato fuori dal gioco
## (tools/frasi/addestra.py) e salvato in data/dialogue/modello_frasi.tres. Gira qui
## in GDScript puro: niente rete, niente estensioni, pochi centesimi di millisecondo.
## Dice solo che TIPO di frase è (l'atto) e con che tono: non decide niente.

## Numero di caselle (deve essere quello dell'addestramento).
@export var dim: int = 8192
## Gli atti, nell'ordine delle colonne dei pesi (vedi PhraseActs).
@export var acts: PackedStringArray = []
## Pesi a 8 bit con segno, riga per casella: dim × acts.size() byte.
@export var act_weights: PackedByteArray = []
@export var act_scale: float = 1.0
@export var act_bias: PackedFloat32Array = []
@export var tones: PackedStringArray = []
@export var tone_weights: PackedByteArray = []
@export var tone_scale: float = 1.0
@export var tone_bias: PackedFloat32Array = []


func is_ready() -> bool:
	return not acts.is_empty() and act_weights.size() == dim * acts.size()


## FNV-1a a 32 bit sui byte del testo (uguale a quella di addestra.py).
static func fnv1a(text: String) -> int:
	var h := 2166136261
	for b in text.to_ascii_buffer():
		h ^= b
		h = (h * 16777619) & 0xFFFFFFFF
	return h


## Le caselle accese da una frase già normalizzata (minuscole, senza accenti, con
## "xnome" al posto dei nomi): parole, coppie di parole, gruppi di 3 e 4 lettere.
func features(normalised: String) -> PackedInt32Array:
	var seen := {}
	var words := normalised.split(" ", false)
	for i in words.size():
		var w := words[i]
		seen[fnv1a("w:" + w) % dim] = true
		if i + 1 < words.size():
			seen[fnv1a("b:" + w + " " + words[i + 1]) % dim] = true
		var closed := "^" + w + "$"
		for n: int in [3, 4]:
			for k in closed.length() - n + 1:
				seen[fnv1a("c:" + closed.substr(k, n)) % dim] = true
	var out := PackedInt32Array()
	for cell: int in seen:
		out.append(cell)
	return out


## {"act", "confidence" (0..1), "second" (l'atto dopo), "tone", "tone_confidence"}.
func classify(normalised: String) -> Dictionary:
	var out := {"act": &"", "confidence": 0.0, "second": &"", "tone": &"", "tone_confidence": 0.0}
	if not is_ready() or normalised.strip_edges() == "":
		return out
	var cells := features(normalised)
	var a := _best(cells, act_weights, act_scale, act_bias, acts.size())
	out["act"] = StringName(acts[a[0]])
	out["confidence"] = a[1]
	out["second"] = StringName(acts[a[2]])
	if tone_weights.size() == dim * tones.size() and not tones.is_empty():
		var t := _best(cells, tone_weights, tone_scale, tone_bias, tones.size())
		out["tone"] = StringName(tones[t[0]])
		out["tone_confidence"] = t[1]
	return out


## [indice del migliore, la sua probabilità, indice del secondo].
func _best(cells: PackedInt32Array, weights: PackedByteArray, scale: float, bias: PackedFloat32Array, classes: int) -> Array:
	var sums := PackedFloat32Array()
	sums.resize(classes)
	for cell in cells:
		var at := cell * classes
		for c in classes:
			var v := weights[at + c]
			sums[c] += float(v - 256 if v > 127 else v)
	var best := 0
	var second := -1
	var top := -INF
	for c in classes:
		sums[c] = sums[c] * scale + bias[c]
		if sums[c] > top:
			top = sums[c]
	var total := 0.0
	for c in classes:
		total += exp(sums[c] - top)
	for c in classes:
		if sums[c] > sums[best]:
			best = c
	for c in classes:
		if c != best and (second < 0 or sums[c] > sums[second]):
			second = c
	return [best, 1.0 / total, maxi(second, 0)]
