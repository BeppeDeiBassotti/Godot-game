class_name SubstanceTalk
extends RefCounted
## Le parole di chi è strafatto (metanfetamina, scheda 16): le righe dei menu escono
## storpiate, una scelta su tre parte un'altra riga, e quello che scrivi si ingarbuglia
## prima che l'abitante lo legga. Logica pura: la casualità arriva da fuori.

## Probabilità che la riga scelta non sia quella detta.
const MISFIRE := 0.35
## Probabilità di storpiare ogni parola (righe dei menu / frasi scritte).
const WORD_CHANCE := 0.35
const TYPED_WORD_CHANCE := 0.55
const TICS: Array[String] = ["eh", "cioè", "aspetta", "sì sì", "no", "zzz", "oh"]


## Una riga storpiata: lettere scambiate, sillabe ripetute, parole urlate, tic in mezzo.
static func garble(text: String, rng: RandomNumberGenerator, word_chance: float = WORD_CHANCE) -> String:
	var words := text.split(" ", false)
	var out: PackedStringArray = []
	for w in words:
		if w.length() >= 3 and rng.randf() < word_chance:
			match rng.randi_range(0, 3):
				0:
					var i := rng.randi_range(0, w.length() - 2)
					w = w.substr(0, i) + w[i + 1] + w[i] + w.substr(i + 2)
				1:
					w = w.substr(0, 2) + "-" + w.substr(0, 2) + "-" + w
				2:
					w = w.to_upper()
				3:
					out.append(TICS[rng.randi_range(0, TICS.size() - 1)] + "...")
		out.append(w)
	return " ".join(out)


## La riga che parte davvero, scegliendo `index` tra `count` righe.
static func misfire(index: int, count: int, rng: RandomNumberGenerator) -> int:
	if count <= 1 or rng.randf() >= MISFIRE:
		return index
	var other := rng.randi_range(0, count - 2)
	return other if other < index else other + 1
