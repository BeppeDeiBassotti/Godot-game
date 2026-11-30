class_name PhraseBook
extends Resource
## Un frasario: un elenco di DialogueLine. C'è un frasario comune a tutti gli NPC
## (data/dialogue/base_phrases.tres) e ogni NPC può averne uno suo che si aggiunge.

@export var lines: Array[DialogueLine] = []


## Sceglie una frase adatta da più frasari, evitando quelle dette di recente.
## Restituisce null se nessuna frase va bene.
static func pick(books: Array[PhraseBook], situation: StringName, mind: NpcMind, hour: float, rng: RandomNumberGenerator, about_need: StringName = &"", about_person: StringName = &"") -> DialogueLine:
	var candidates: Array[DialogueLine] = []
	for book in books:
		if book == null:
			continue
		for line in book.lines:
			if line.matches(situation, mind, hour, about_need, about_person):
				candidates.append(line)
	if candidates.is_empty():
		return null
	var fresh := candidates.filter(func(l: DialogueLine) -> bool: return not mind.recent_lines.has(_key(l)))
	if not fresh.is_empty():
		candidates.assign(fresh)
	var total := 0.0
	for l in candidates:
		total += l.effective_weight()
	var roll := rng.randf() * total
	for l in candidates:
		roll -= l.effective_weight()
		if roll <= 0.0:
			return l
	return candidates[-1]


static func _key(line: DialogueLine) -> StringName:
	return StringName(line.text)
