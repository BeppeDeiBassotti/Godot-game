class_name MemoryStore
extends RefCounted
## Memoria episodica di un NPC: inserimento, decadimento, oblio, ricerca.

## Salienza persa per ora di gioco da un ricordo emotivamente neutro.
const SALIENCE_DECAY_PER_HOUR := 0.02
## Sotto questa salienza un ricordo viene dimenticato.
const FORGET_THRESHOLD := 0.05

## Memoria lunga (scheda 24, A5; l'utente: "tanta memoria"). La salienza resta quanto è
## vivo un ricordo, e quindi quanto pesa sulla stima e sull'umore: cala come prima. Ma
## sbiadito non vuol dire dimenticato: un ricordo resta saputo (si racconta, si chiede,
## si riconosce) per RETAIN_HOURS ore di gioco, di più se pesa (RETAIN_HOURS_PER_WEIGHT
## ore per ogni punto di peso). Solo dopo, e sotto FORGET_THRESHOLD, se ne va.
const RETAIN_HOURS := 168.0           # un fatto qualunque: una settimana
const RETAIN_HOURS_PER_WEIGHT := 7.2  # un fatto da peso 100: un mese in più
## I segni: i fatti fortissimi (un morto, uno sparo in paese, un pestaggio, una vita
## salvata) non si dimenticano mai. La salienza scende fino a MARK_FLOOR e lì resta:
## il dolore cala, il segno no. MARK_FLOOR sta sopra Offense.MIN_SALIENCE, quindi un fatto
## grave non si perdona da solo (gioco punitivo, regola dell'utente del 10/12/2026).
const MARK_WEIGHT := 65.0
const MARK_FLOOR := 0.2
## Ricordi tenuti al massimo da ognuno: oltre, se ne va il meno interessante (mai un segno).
const MAX_MEMORIES := 600
## Compressione (scheda 24, A7): lo stesso fatto (stessa chiave) rifatto almeno
## REPEAT_GAP_HOURS dopo l'ultima volta conta come un'altra volta (Memory.times) invece
## di restare un doppione; un racconto dello stesso episodio (stessa ora) no. Da
## HABIT_TIMES volte è un'abitudine; ogni volta in più allunga la memoria lunga di
## RETAIN_PER_TIME, fino a RETAIN_TIMES_MAX volte tanto.
const REPEAT_GAP_HOURS := 1.0
const HABIT_TIMES := 5
const RETAIN_PER_TIME := 0.5
const RETAIN_TIMES_MAX := 4.0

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
	if m.game_time - existing.game_time >= REPEAT_GAP_HOURS:
		existing.times += m.times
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
		if existing.source != Memory.Source.SEEN and existing.learned_time >= 0.0:
			m.learned_time = existing.learned_time  # l'aveva già sentito prima: conta la prima volta
		m.salience = 1.0
		m.times = existing.times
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
## sbiadire dei ricordi brutti (carattere: vedi MindMemory.forgiveness). `now` = ore di
## gioco adesso (negativo: senza memoria lunga, come una volta). Restituisce quelli
## appena dimenticati, per chi vuole tenerne il segno.
## `grudge` e `gratitude` (MindMemory.grudge_factor / gratitude_factor) allungano o
## accorciano la memoria lunga dei torti e dei favori; la gratitudine fa anche sbiadire
## più piano i ricordi belli.
func decay(delta_hours: float, forgive: float = 1.0, now: float = -1.0, grudge: float = 1.0, gratitude: float = 1.0) -> Array[Memory]:
	var forgotten: Array[Memory] = []
	version += 1
	for m in memories:
		var resistance := 1.0 + absf(m.emotional_weight) / 25.0
		var speed := forgive if m.emotional_weight < 0.0 else 1.0 / maxf(gratitude, 0.01)
		m.salience -= SALIENCE_DECAY_PER_HOUR * delta_hours * speed / resistance
		if is_mark(m):
			m.salience = maxf(m.salience, MARK_FLOOR)
		elif m.salience < FORGET_THRESHOLD:
			if now >= 0.0 and now - m.game_time < retain_hours(m) * (grudge if m.emotional_weight < 0.0 else gratitude):
				m.salience = FORGET_THRESHOLD  # sbiadito ma ancora saputo
			else:
				forgotten.append(m)
	if memories.size() - forgotten.size() > MAX_MEMORIES:
		forgotten.append_array(_overflow(forgotten))
	if not forgotten.is_empty():
		memories = memories.filter(func(m: Memory) -> bool: return not forgotten.has(m))
	return forgotten


## Un segno: un fatto così forte che non si dimentica mai.
static func is_mark(m: Memory) -> bool:
	return absf(m.emotional_weight) >= MARK_WEIGHT


## Per quante ore di gioco un ricordo resta saputo anche quando è sbiadito.
static func retain_hours(m: Memory) -> float:
	var base := RETAIN_HOURS + absf(m.emotional_weight) * RETAIN_HOURS_PER_WEIGHT
	return base * minf(1.0 + RETAIN_PER_TIME * float(m.times - 1), RETAIN_TIMES_MAX)


## Un'abitudine: un fatto successo tante volte (lo stesso saluto, lo stesso dispetto).
static func is_habit(m: Memory) -> bool:
	return m.times >= HABIT_TIMES


## I meno interessanti oltre MAX_MEMORIES (mai un segno), da lasciar andare.
func _overflow(already: Array[Memory]) -> Array[Memory]:
	var pool: Array[Memory] = []
	for m in memories:
		if not is_mark(m) and not already.has(m):
			pool.append(m)
	pool.sort_custom(func(a: Memory, b: Memory) -> bool: return interest(a) < interest(b))
	return pool.slice(0, memories.size() - already.size() - MAX_MEMORIES)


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
