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
	# Chi ha frasi sue per questa situazione dice quelle: le frasi comuni sono scritte per
	# "un paesano qualunque" e in bocca a un bambino o al margaro stonano ("le gambe non
	# sono più quelle di una volta", "mangerei la capra di Ottavio"). Restano le comuni
	# legate a un ricordo preciso, che nessuna voce copre.
	var own := candidates.filter(func(l: DialogueLine) -> bool: return l.npc_id != &"" or l.remembers_verb != &"")
	# con una frase sua sola la ripeterebbe all'infinito: allora valgono anche le comuni
	if own.size() >= 2 or (own.size() == 1 and not mind.recent_lines.has(_key(own[0]))):
		candidates.assign(own)
	var fresh := candidates.filter(func(l: DialogueLine) -> bool: return not mind.recent_lines.has(_key(l)))
	if not fresh.is_empty():
		candidates.assign(fresh)
	else:
		# le ha dette tutte da poco: quella detta da più tempo, mai l'ultima due volte di fila
		var oldest: DialogueLine = candidates[0]
		for l in candidates:
			if mind.recent_lines.find(_key(l)) < mind.recent_lines.find(_key(oldest)):
				oldest = l
		return oldest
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
