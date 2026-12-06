class_name MemoryStore
extends RefCounted
## Memoria episodica di un NPC: inserimento, decadimento, oblio, ricerca.

## Salienza persa per ora di gioco da un ricordo emotivamente neutro.
const SALIENCE_DECAY_PER_HOUR := 0.02
## Sotto questa salienza un ricordo viene dimenticato.
const FORGET_THRESHOLD := 0.05

var memories: Array[Memory] = []
## Cambia a ogni modifica dei ricordi: chi tiene conti derivati (MindMemory) sa quando rifarli.
var version := 0


## Aggiunge un ricordo. Se l'NPC conosce già lo stesso fatto, lo rinfresca
## tenendo la versione più affidabile.
func add(m: Memory) -> void:
	version += 1
	var existing := find_by_key(m.key())
	if existing == null:
		memories.append(m)
		return
	existing.salience = 1.0
	# rifatto più forte (lo stesso verso): pesa di più. Così un gesto gentile ripetuto
	# giorno dopo giorno lascia un ricordo che cresce (Warmth), come un torto ripetuto.
	if signf(m.emotional_weight) == signf(existing.emotional_weight) and absf(m.emotional_weight) > absf(existing.emotional_weight):
		existing.emotional_weight = m.emotional_weight
	existing.apologized = false  # l'ha rifatto: le scuse di prima non valgono più
	# Conta l'ultima volta, e si ricorda la prima (scheda 15: multe pagate, chi ha cominciato).
	var first := minf(existing.started(), m.started())
	var latest := maxf(existing.game_time, m.game_time)
	existing.game_time = latest
	existing.first_time = first if first < latest else -1.0
	if m.reliability > existing.reliability:
		m.game_time = latest
		m.first_time = existing.first_time
		m.salience = 1.0
		memories.erase(existing)
		memories.append(m)


func find_by_key(k: String) -> Memory:
	for m in memories:
		if m.key() == k:
			return m
	return null


func knows(k: String) -> bool:
	return find_by_key(k) != null


func about(subject: StringName) -> Array[Memory]:
	return memories.filter(func(m: Memory) -> bool: return m.subject == subject)


## I ricordi forti emotivamente decadono più lentamente. `forgive` moltiplica lo
## sbiadire dei ricordi brutti (carattere: vedi MindMemory.forgiveness). Restituisce
## quelli appena dimenticati, per chi vuole tenerne il segno.
func decay(delta_hours: float, forgive: float = 1.0) -> Array[Memory]:
	var forgotten: Array[Memory] = []
	version += 1
	for m in memories:
		var resistance := 1.0 + absf(m.emotional_weight) / 25.0
		var speed := forgive if m.emotional_weight < 0.0 else 1.0
		m.salience -= SALIENCE_DECAY_PER_HOUR * delta_hours * speed / resistance
		if m.salience < FORGET_THRESHOLD:
			forgotten.append(m)
	if not forgotten.is_empty():
		memories = memories.filter(func(m: Memory) -> bool: return m.salience >= FORGET_THRESHOLD)
	return forgotten


## Quanto è "interessante da raccontare" un ricordo (0..~2).
static func interest(m: Memory) -> float:
	return m.salience * (0.5 + absf(m.emotional_weight) / 100.0) * (0.5 + m.reliability * 0.5)


func most_interesting(count: int) -> Array[Memory]:
	var sorted := memories.duplicate()
	sorted.sort_custom(func(a: Memory, b: Memory) -> bool: return interest(a) > interest(b))
	return sorted.slice(0, count)


func to_dict() -> Dictionary:
	return {"memories": memories.map(func(m: Memory) -> Dictionary: return m.to_dict())}


func load_dict(d: Dictionary) -> void:
	memories.clear()
	for row: Variant in d.get("memories", []):
		if row is Dictionary:
			memories.append(Memory.from_dict(row))
	version += 1
