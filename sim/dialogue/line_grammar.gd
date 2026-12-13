class_name LineGrammar
extends RefCounted
## Dà la voce alle battute: ogni testo che un abitante dice passa da qui prima dei
## segnaposto (PlayerTalk.say, DialogueSession.say_or, Npc.line_for).
## Logica pura, la casualità passa dall'rng.
##
## Nei testi:
##   [[uno|due|tre]]  varianti: ne sceglie una, evitando quelle dette da poco;
##   <<Lei|tu>>       registro: la prima se dà del Lei a chi ascolta, la seconda se dà del tu;
##   ((mio|mia))      genere della cosa di cui si parla ({oggetto} o {arma}): maschile|femminile.
## Poi la VoiceProfile dell'abitante aggiunge i suoi tic.

## Chi ascolta è il giocatore (altrimenti è l'id di un abitante).
const PLAYER := &"giocatore"
## Quanti tic recenti l'abitante evita di ripetere.
const MEMORY_OF_TICS := 4
## Una frase che comincia già con un'interiezione non ne prende un'altra davanti.
## I segnaposto che nominano una cosa: il loro genere decide i ((maschile|femminile)).
const THING_KEYS := ["oggetto", "arma"]
## Saluti che dopo una virgola vanno in minuscolo.
const MID_SENTENCE := ["Buongiorno", "Buonasera", "Buon pomeriggio", "Buonanotte"]
const INTERJECTIONS := ["Oh", "Ah", "Eh", "Mh", "Mah", "Ehi", "Boh", "Ok", "Cioè", "Senti", "Senta",
	"Allora", "Boja", "Uff", "Ugh", "Ehm", "Madonna", "Shh", "Uhm", "Aspetta", "Aspetti", "Dunque",
	"Ecco", "Gesù", "Ma", "No", "Sì", "Bene", "Va", "Zzz"]


## La battuta pronta (ancora con i {segnaposto}, che riempie chi la chiama).
## `crafted` = frase scritta apposta (sua o di ripiego con dentro un fatto): non la taglia.
static func render(text: String, mind: NpcMind, rng: RandomNumberGenerator, listener: StringName = PLAYER, crafted: bool = false) -> String:
	if text == "" or mind == null:
		return text
	var out := variants(text, mind, rng)
	# il rimando "dopo mi trovi {dopo_dove}": qui, così vale in ogni battuta (anche tra
	# abitanti e al passaggio), chiunque la dica (ActionTalk.later_values)
	if out.contains("{dopo_"):
		out = out.format(ActionTalk.later_values(mind))
	out = register(out, uses_tu(mind, listener))
	if mind.voice != null:
		out = voice(out, mind.voice, mind, rng, crafted)
	return out


## L'ultimo passo di ogni battuta, dopo render(): riempie i {segnaposto}, accorda i
## ((maschile|femminile)) con la cosa nominata e sistema maiuscole e spazi. Chi dice
## una battuta chiama questa invece di String.format().
static func finish(text: String, values: Dictionary = {}) -> String:
	return tidy(agree(text.format(values), _thing_is_feminine(values)))


## I valori dei segnaposto possono avere un registro anche loro ("mi <<ha|hai>> mentito"):
## lo risolve qui chi sa a chi sta parlando l'abitante, prima di finish().
static func registered(values: Dictionary, mind: NpcMind, listener: StringName = PLAYER) -> Dictionary:
	var out := values
	for key: Variant in values:
		if values[key] is String and (values[key] as String).contains("<<"):
			if out == values:
				out = values.duplicate()
			out[key] = register(values[key], mind != null and uses_tu(mind, listener))
	return out


## Risolve ogni ((maschile|femminile)).
static func agree(text: String, feminine: bool) -> String:
	var out := text
	var start := out.find("((")
	while start >= 0:
		var end := out.find("))", start)
		if end < 0:
			break
		var parts := out.substr(start + 2, end - start - 2).split("|")
		var chosen: String = parts[1] if feminine and parts.size() > 1 else parts[0]
		out = out.substr(0, start) + chosen + out.substr(end + 2)
		start = out.find("((", start + chosen.length())
	return out


## La cosa di cui parla la battuta ({oggetto}, altrimenti {arma}) è femminile?
static func _thing_is_feminine(values: Dictionary) -> bool:
	for key: String in THING_KEYS:
		if values.has(key) and String(values[key]) != "":
			return MemoryText.is_feminine(String(values[key]))
	return false


## Maiuscola a inizio battuta e dopo un punto (non dopo i puntini), un saluto in mezzo
## alla frase torna minuscolo ("Oh, buongiorno!"), niente spazi doppi.
static func tidy(text: String) -> String:
	var out := text
	while out.contains("  "):
		out = out.replace("  ", " ")
	for greeting: String in MID_SENTENCE:
		out = out.replace(", " + greeting, ", " + greeting.to_lower())
	if out.length() > 0 and _is_letter(out[0]):
		out = out[0].to_upper() + out.substr(1)
	var i := 0
	while i < out.length() - 2:
		var c := out[i]
		if (c == "." or c == "!" or c == "?") and out[i + 1] == " " and (i == 0 or out[i - 1] != "."):
			var next := out[i + 2]
			if _is_letter(next) and next != next.to_upper():
				out = out.substr(0, i + 2) + next.to_upper() + out.substr(i + 3)
		i += 1
	return out


## Il giocatore che parla all'abitante: stesso registro che usa lui, niente tic.
static func player_line(text: String, mind: NpcMind) -> String:
	if mind == null:
		return register(text, false)
	return register(text, uses_tu(mind, PLAYER))


## Dà del tu a chi ascolta? Tra abitanti sempre; al giocatore lo dice la voce.
static func uses_tu(mind: NpcMind, listener: StringName = PLAYER) -> bool:
	if listener != PLAYER and listener != AgentState.PLAYER_ID and listener != &"":
		return true
	if mind.voice == null:
		return false
	match mind.voice.address:
		VoiceProfile.Address.TU:
			return true
		VoiceProfile.Address.TU_FROM_RAPPORT:
			return rapport(mind) >= mind.voice.tu_from_rapport
	return false


## Intesa con il giocatore: fiducia + stima/2 − sospetto/2 (la usa anche DialogueSession).
static func rapport(mind: NpcMind) -> float:
	var r: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
	if r == null:
		return 0.0
	# chi ha bevuto o fumato si apre di più (SubstanceRules.loose_tongue, scheda 16)
	return r.trust + mind.regard_for(AgentState.PLAYER_ID) * 0.5 - r.suspicion * 0.5 + SubstanceRules.loose_tongue(mind.agent.condition)


## Sceglie una variante per ogni [[a|b|c]].
static func variants(text: String, mind: NpcMind, rng: RandomNumberGenerator) -> String:
	var out := text
	var start := out.find("[[")
	while start >= 0:
		var end := out.find("]]", start)
		if end < 0:
			break
		var options := split_options(out.substr(start + 2, end - start - 2))
		var chosen := _pick_fresh(options, mind, rng)
		out = out.substr(0, start) + chosen + out.substr(end + 2)
		start = out.find("[[", start + chosen.length())
	return out


## Divide "a|b|c" alle sbarre, ma non a quelle dentro un <<Lei|tu>> o un ((o|a)):
## così una variante può avere il suo registro e il suo genere.
static func split_options(text: String) -> Array:
	var out: Array = []
	var depth := 0
	var from := 0
	var i := 0
	while i < text.length():
		var two := text.substr(i, 2)
		if two == "<<" or two == "((":
			depth += 1
			i += 2
			continue
		if two == ">>" or two == "))":
			depth = maxi(0, depth - 1)
			i += 2
			continue
		if text[i] == "|" and depth == 0:
			out.append(text.substr(from, i - from))
			from = i + 1
		i += 1
	out.append(text.substr(from))
	return out


## Risolve ogni <<Lei|tu>>.
static func register(text: String, tu: bool) -> String:
	var out := text
	var start := out.find("<<")
	while start >= 0:
		var end := out.find(">>", start)
		if end < 0:
			break
		var parts := out.substr(start + 2, end - start - 2).split("|")
		var chosen: String = parts[1] if tu and parts.size() > 1 else parts[0]
		out = out.substr(0, start) + chosen + out.substr(end + 2)
		start = out.find("<<", start + chosen.length())
	return out


## I tic della voce: parole sue, taglio o eco, poi al massimo max_tics intercalari.
static func voice(text: String, v: VoiceProfile, mind: NpcMind, rng: RandomNumberGenerator, crafted: bool = false) -> String:
	if text.strip_edges().length() < 3 or text.begins_with("...") or text.begins_with("Zzz"):
		return text
	var out := _swap(text, v, rng)
	if not crafted and v.cut_chance > 0.0 and rng.randf() < v.cut_chance:
		out = _cut(out)
	var tics := 0
	var openers := v.openers
	if mind.satisfaction < VoiceProfile.LOW_MOOD and not v.low_mood_openers.is_empty():
		openers = v.low_mood_openers
	if tics < v.max_tics and not v.fillers.is_empty() and rng.randf() < v.filler_chance:
		var f := _pick_fresh(Array(v.fillers), mind, rng, true)
		var with_filler := _fill(out, f)
		if with_filler != out:
			out = with_filler
			tics += 1
	if tics < v.max_tics and not openers.is_empty() and rng.randf() < v.opener_chance:
		var o := _pick_fresh(Array(openers), mind, rng, true)
		var with_opener := _open(out, o)
		if with_opener != out:
			out = with_opener
			tics += 1
	var closers := _fitting_closers(Array(v.closers), out, mind)
	if tics < v.max_tics and not closers.is_empty() and rng.randf() < v.closer_chance:
		var c := _pick_fresh(closers, mind, rng, true)
		var with_closer := _close(out, c)
		if with_closer != out:
			out = with_closer
			tics += 1
	if tics < v.max_tics and v.echo_chance > 0.0 and rng.randf() < v.echo_chance:
		out = _echo(out)
	return out


# --- i pezzi ---------------------------------------------------------------------

## Sceglie tra le opzioni evitando quelle in mind.recent_tics (se `remember`, la ricorda).
## Le chiuse che stanno bene in coda a `text`: non quella che nomina una bestia che sa
## morta, e non una che dà una fonte ("Lo dice Ginevra") a una frase che ne ha già una
## ("L'ho sentito alla fermata: …"), se no la voce di paese sembra detta dalla capra.
const SOURCE_CLOSER := "dice"
const SOURCED: Array[String] = ["sentito", "dicono", "detto", "racconta", "dice"]


static func _fitting_closers(closers: Array, text: String, mind: NpcMind) -> Array:
	var sourced := false
	for w in SOURCED:
		if _has_word(text.to_lower(), w):
			sourced = true
	var out := []
	for c: String in closers:
		if sourced and _has_word(c.to_lower(), SOURCE_CLOSER):
			continue
		if PhraseBook._mourned(c, mind):
			continue
		out.append(c)
	return out


static func _pick_fresh(options: Array, mind: NpcMind, rng: RandomNumberGenerator, remember: bool = false) -> String:
	if options.is_empty():
		return ""
	var fresh := options.filter(func(o: String) -> bool: return not mind.recent_tics.has(o))
	if fresh.is_empty():
		fresh = options
	var chosen: String = fresh[rng.randi_range(0, fresh.size() - 1)]
	if remember or options.size() > 1:
		mind.recent_tics.append(chosen)
		while mind.recent_tics.size() > MEMORY_OF_TICS:
			mind.recent_tics.pop_front()
	return chosen


## Intercalare in testa. "Mah." si mette davanti; "Boja," si attacca con la minuscola.
static func _open(text: String, opener: String) -> String:
	if opener == "" or text.begins_with(opener.trim_suffix(",").trim_suffix(".")):
		return text
	var first := text.get_slice(" ", 0).rstrip(".,!?")
	if first in INTERJECTIONS:
		return text
	if opener.ends_with(","):
		if text.begins_with("{") or text.begins_with("«") or text.begins_with("<"):
			return text
		return opener + " " + _lower_first(text)
	return opener + " " + text


## Intercalare dopo la prima virgola: "Eh, sto lavorando" → "Eh, cioè, sto lavorando".
static func _fill(text: String, filler: String) -> String:
	var at := text.find(", ")
	if text.to_lower().contains(filler.to_lower()):
		return text
	if at < 0 or at > 60 or text.substr(at + 2).begins_with("{"):
		return text
	# Solo se dopo la virgola c'è un pezzo di frase vero, non un "figliolo." in coda.
	var rest := text.substr(at + 2)
	var stop := rest.length()
	for mark: String in [".", ",", "!", "?"]:
		var p := rest.find(mark)
		if p >= 0 and p < stop:
			stop = p
	if rest.substr(0, stop).split(" ", false).size() < 3:
		return text
	return text.substr(0, at + 2) + filler + ", " + text.substr(at + 2)


## Coda: ", neh." e ". Basta." prendono il posto del punto finale; " Boja." si aggiunge.
static func _close(text: String, closer: String) -> String:
	var t := text.strip_edges()
	if t.split(" ", false).size() < 3:
		return text  # "Mh." resta "Mh."
	var core := closer.strip_edges().lstrip(",. ").rstrip(".!? ")
	if core != "" and t.to_lower().contains(core.to_lower()):
		return text
	if closer.begins_with(",") or closer.begins_with("."):
		if not t.ends_with(".") or t.ends_with("..."):
			return text
		return t.substr(0, t.length() - 1) + closer
	var last := t.right(1)
	if last != "." and last != "!" and last != "?":
		return text
	return t + " " + closer.strip_edges()


## Tiene solo la prima frase, se il resto non ha segnaposto (le informazioni restano).
static func _cut(text: String) -> String:
	var at := _first_sentence_end(text)
	if at < 0 or at >= text.length() - 1:
		return text
	var rest := text.substr(at + 1)
	if rest.contains("{"):
		return text
	var first := text.substr(0, at + 1)
	if first.split(" ", false).size() < 2:
		return text
	return first


## Ripete l'ultima frase se è corta: "Mi pare." → "Mi pare. Mi pare."
static func _echo(text: String) -> String:
	var t := text.strip_edges()
	if not t.ends_with(".") or t.ends_with("..."):
		return text
	var body := t.substr(0, t.length() - 1)
	var at := maxi(body.rfind(". "), maxi(body.rfind("! "), body.rfind("? ")))
	var last := body.substr(at + 2) if at >= 0 else body
	if last.contains("{") or last.split(" ", false).size() > 4 or last.length() < 3:
		return text
	if at >= 0 and body.substr(0, at).to_lower().contains(last.to_lower()):
		return text  # si ripete già da sola
	return t + " " + last + "."


## Parole sue, intere e con la maiuscola rispettata.
static func _swap(text: String, v: VoiceProfile, rng: RandomNumberGenerator) -> String:
	if v.swaps.is_empty():
		return text
	var out := text
	for key: Variant in v.swaps:
		var word := String(key)
		if not _has_word(out, word) and not _has_word(out, word.capitalize()):
			continue
		if rng.randf() >= v.swap_chance:
			continue
		var repl := String(v.swaps[key])
		out = _replace_word(out, word, repl)
		out = _replace_word(out, word.left(1).to_upper() + word.substr(1), repl.left(1).to_upper() + repl.substr(1))
	return out


static func _has_word(text: String, word: String) -> bool:
	return _word_at(text, word, 0) >= 0


static func _replace_word(text: String, word: String, repl: String) -> String:
	var out := text
	var at := _word_at(out, word, 0)
	while at >= 0:
		out = out.substr(0, at) + repl + out.substr(at + word.length())
		at = _word_at(out, word, at + repl.length())
	return out


## Posizione di `word` come parola intera (non dentro un'altra, non in un segnaposto).
static func _word_at(text: String, word: String, from: int) -> int:
	var at := text.find(word, from)
	while at >= 0:
		var before := text.substr(at - 1, 1) if at > 0 else " "
		var after := text.substr(at + word.length(), 1) if at + word.length() < text.length() else " "
		if not _is_letter(before) and not _is_letter(after) and before != "{" and before != "'":
			return at
		at = text.find(word, at + 1)
	return -1


static func _is_letter(c: String) -> bool:
	if c == "":
		return false
	var u := c.unicode_at(0)
	return (u >= 65 and u <= 90) or (u >= 97 and u <= 122) or u >= 192 or c == "_"


static func _first_sentence_end(text: String) -> int:
	var best := -1
	for mark: String in [". ", "! ", "? "]:
		var at := text.find(mark)
		if at >= 0 and (best < 0 or at < best):
			best = at
	return best


## Parole che tengono la maiuscola anche a metà frase: i nomi di chi abita in paese e i
## pochi nomi propri delle battute. Un abitante nuovo aggiunge qui il suo nome.
const PROPER := ["Don", "Rosa", "Ernesto", "Giulia", "Ottavio", "Ginevra", "Milano", "Dio", "Gesù", "Livio",
	"Ines", "Michele", "Gigi", "Luigi", "Pina", "Giuseppina", "Nino", "Aldo", "Chiara", "Tóni", "Bianchina",
	"Pianvecchio", "Madonna", "Signore", "Natale", "Pasqua", "Ettore", "Bill"]


## L'etichetta di un impegno detta a metà frase: "Pranzo con Nino" -> "pranzo con Nino"
## (solo la prima lettera: i nomi dentro restano maiuscoli).
static func lower_label(text: String) -> String:
	return _lower_first(text)


## Minuscola alla prima lettera, ma non a "Lei", ai nomi propri noti o a "Don".
static func _lower_first(text: String) -> String:
	if text.length() < 2:
		return text
	var first_word := text.get_slice(" ", 0).rstrip(".,!?:;")
	if first_word in ["Lei", "Le", "La"] or PROPER.has(first_word):
		if first_word in ["Le", "La"] and text.length() > 3:
			return text.left(1).to_lower() + text.substr(1)
		return text
	var second := text.substr(1, 1)
	if second == second.to_upper() and _is_letter(second):
		return text  # sigla o parola tutta maiuscola
	return text.left(1).to_lower() + text.substr(1)
