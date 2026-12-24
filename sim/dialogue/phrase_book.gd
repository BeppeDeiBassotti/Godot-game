class_name PhraseBook
extends Resource
## Un frasario: un elenco di DialogueLine. C'è un frasario comune a tutti gli NPC
## (data/dialogue/base_phrases.tres) e ogni NPC può averne uno suo che si aggiunge.

@export var lines: Array[DialogueLine] = []

## Con meno frasi da contento di così, quelle di tutti i giorni restano in gioco (se no
## nelle giornate buone ripeterebbe sempre le stesse due).
const BRIGHT_MIN := 3


## Sceglie una frase adatta da più frasari, evitando quelle dette di recente.
## Restituisce null se nessuna frase va bene.
static func pick(books: Array[PhraseBook], situation: StringName, mind: NpcMind, hour: float, rng: RandomNumberGenerator, about_need: StringName = &"", about_person: StringName = &"", state: StringName = &"") -> DialogueLine:
	var candidates: Array[DialogueLine] = []
	for book in books:
		if book == null:
			continue
		for line in book.lines:
			if line.matches(situation, mind, hour, about_need, about_person, state) and not _mourned(line.text, mind):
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
	candidates.assign(precise(candidates, mind))
	candidates.assign(narrow(candidates))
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


## Se ne ha una scritta proprio per quel bisogno o quel segreto ("segreto_ammette:gemello")
## e non l'ha appena detta, restano solo quelle; se no valgono tutte.
static func precise(candidates: Array[DialogueLine], mind: NpcMind) -> Array[DialogueLine]:
	var exact := candidates.filter(func(l: DialogueLine) -> bool: return l.need_id != &"" and not mind.recent_lines.has(_key(l)))
	return candidates if exact.is_empty() else exact


## Lo stato d'animo comanda le parole, in tutte e due le direzioni. Se tra le frasi
## adatte ce n'è una scritta per chi è scosso, restano solo quelle; se no, se ce n'è una
## per chi è giù di morale o ce l'ha con il giocatore (@bassa, @nemico), restano solo
## quelle: chi è furioso non saluta allegro tre volte su quattro perché ha quattro saluti
## allegri e uno solo scuro. Nelle giornate buone, se ha almeno BRIGHT_MIN frasi da
## contento (@alta), dice quelle.
static func narrow(candidates: Array[DialogueLine]) -> Array[DialogueLine]:
	var shaken := candidates.filter(func(l: DialogueLine) -> bool: return l.mood_state != &"")
	if not shaken.is_empty():
		return shaken
	var dark := candidates.filter(func(l: DialogueLine) -> bool: return l.is_dark())
	if not dark.is_empty():
		return dark
	var bright := candidates.filter(func(l: DialogueLine) -> bool: return l.is_bright())
	return bright if bright.size() >= BRIGHT_MIN else candidates


## La frase nomina una bestia che lui sa morta ("Otto ti guarda")? Non la dice più.
static func _mourned(text: String, mind: NpcMind) -> bool:
	for word in mind.mourned_words:
		if text.containsn(word):
			return true
	return false


static func _key(line: DialogueLine) -> StringName:
	return StringName(line.text)
