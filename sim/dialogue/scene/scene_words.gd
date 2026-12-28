class_name SceneWords
extends RefCounted
## Le parole con cui si scrivono condizioni e conseguenze di una scena in Ink
## (data/dialogue/ink/*.ink, scheda 19). Chi scrive in Inky mette dei tag in italiano
## semplice ("#serve soldi >= 13", "#stima +30", "#finale sofia") e qui diventano i
## pezzi di sempre: SceneGate, SceneEffect, TalkScene. Così una scena scritta in Ink
## passa dalle stesse regole (SceneBook, SceneApply, Persuasion) di una scritta a mano.
## Logica pura: solo testo dentro, dati fuori.
##
## Condizioni ("quando", "serve", "fattore"), in minuscolo:
##   stima >= 30 · fiducia <= -10 · ora 18-22 · soldi >= 13     numeri (stima, fiducia,
##       intesa, sospetto, umore, ora, giorno, giornomese, soldi), con >=, <=, >, <, = o un intervallo a-b
##   indizio disegni_di_bill · sa ernesto_fa_grappa · ha grappa  elenchi (sa, indizio, ha,
##       ricorda, segno, finale, presente, ruolo, luogo, stato: armato, solo)
##   segreto lattina >= 2 · legame aldo >= 20 · debito pina >= 1 tabelle (segreto, legame, debito)
##   non presente ines                                           al contrario
##   indizio lattina_alla_fermata o stima >= 30                  almeno una delle due
##   sempre                                                      vale sempre
##
## Conseguenze (tag su una battuta o su una riga del giocatore):
##   stima +30 · fiducia -5 · sospetto +10 · umore -10           numeri; con un nome in fondo
##       ("stima +15 don_livio") valgono per quell'abitante invece che per chi parla
##   ricorda helped 6                                            l'abitante ricorda (verbo, peso)
##   impara fatto · indizio id · segno id · obiettivo id · intenzione tipo
##   dà oggetto · prende oggetto · paga -13 (meno = paga il giocatore)
##   voce soggetto verbo oggetto [peso] · patto segreto silenzio|ricatto [abitante]
##   fatto chi verbo cosa peso testimoni…     un fatto del paese ("giocatore" = chi gioca;
##       testimoni: nomi, "presenti" o "paese")
##   svela segreto chi…                       quegli abitanti lo vengono a sapere ("paese" = tutti)
##   legame uno due +15                       la stima tra due abitanti, da tutte e due le parti
##   sospende segreto 4                       niente attività nascosta per quattro giorni
##   nega segreto                             il padrone lo negherà per sempre
##   salda 10                                 il giocatore paga i suoi debiti con lui, più il 10%
##   parte torino                             l'abitante lascia il paese per sempre
##   dopo 3 <conseguenza> · dopo domenica <conseguenza>      la stessa cosa, ma più avanti

const NUMBERS := {
	"stima": SceneGate.REGARD, "fiducia": SceneGate.TRUST, "intesa": SceneGate.RAPPORT,
	"sospetto": SceneGate.SUSPICION, "umore": SceneGate.MOOD, "ora": SceneGate.HOUR,
	"giorno": SceneGate.DAY, "soldi": SceneGate.MONEY, "giornomese": SceneGate.MONTH_DAY,
}
const LISTS := {
	"sa": SceneGate.KNOWS, "indizio": SceneGate.CLUE, "ha": SceneGate.ITEM,
	"ricorda": SceneGate.REMEMBERS, "segno": SceneGate.FLAG, "finale": SceneGate.ENDING,
	"presente": SceneGate.PRESENT, "ruolo": SceneGate.ROLE, "luogo": SceneGate.PLACE,
	"stato": SceneGate.STATE,
}
const TABLES := {"segreto": SceneGate.SECRET, "legame": SceneGate.BOND, "debito": SceneGate.DEBT}

const EFFECT_NUMBERS := {
	"stima": SceneEffect.REGARD, "fiducia": SceneEffect.TRUST,
	"sospetto": SceneEffect.SUSPICION, "umore": SceneEffect.MOOD, "paga": SceneEffect.PAY,
}
const EFFECT_KEYS := {
	"impara": SceneEffect.LEARN, "indizio": SceneEffect.CLUE, "segno": SceneEffect.FLAG,
	"dà": SceneEffect.GIVE, "da": SceneEffect.GIVE, "prende": SceneEffect.TAKE,
	"obiettivo": SceneEffect.GOAL, "intenzione": SceneEffect.INTENT,
}
## Le conseguenze che si scrivono con più parole (le legge _long_effect).
const LONG_EFFECTS: Array[String] = ["ricorda", "voce", "patto", "fatto", "svela", "legame", "sospende", "nega", "salda", "parte", "dopo"]
const WEEKDAYS: Array[String] = ["lunedì", "martedì", "mercoledì", "giovedì", "venerdì", "sabato", "domenica"]
## Le prove, con i nomi di SceneChoice.
const CHECKS := {"convinci": SceneChoice.CONVINCE, "inganna": SceneChoice.DECEIVE, "intimidisci": SceneChoice.INTIMIDATE}
const STARTS := {"saluto": TalkScene.ON_GREETING, "riga": TalkScene.ON_ROW, "incontro": TalkScene.ON_APPROACH}

## I tag che non sono conseguenze.
const LINE_TAGS: Array[String] = ["finale", "faccia", "libero"]
const CHOICE_TAGS: Array[String] = ["prova", "fattore", "serve", "spenta"]
const HEADER_TAGS: Array[String] = ["scena", "abitante", "titolo", "comincia", "riga", "quando", "priorità", "segreto", "con"]


## "stima +5" -> ["stima", "+5"]; "titolo: Sei anni" -> ["titolo", "Sei anni"].
static func split(tag: String) -> PackedStringArray:
	var t := tag.strip_edges()
	var cut := t.find(" ")
	var word := t if cut < 0 else t.substr(0, cut)
	var rest := "" if cut < 0 else t.substr(cut + 1).strip_edges()
	word = word.trim_suffix(":").to_lower()
	return PackedStringArray([word, rest])


## Una condizione scritta a parole, o null (e il motivo in `errors`).
static func gate(text: String, errors: Array[String] = []) -> SceneGate:
	var t := text.strip_edges().to_lower()
	if t.contains(" o "):
		var parts: Array[SceneGate] = []
		for piece in t.split(" o "):
			var one := gate(piece, errors)
			if one == null:
				return null
			parts.append(one)
		return SceneGate.either(parts)
	var negate := false
	if t.begins_with("non "):
		negate = true
		t = t.substr(4).strip_edges()
	if t == "sempre":
		return SceneGate.always()
	var words := Array(t.split(" ", false))
	if words.is_empty():
		errors.append("condizione vuota")
		return null
	var head: String = words.pop_front()
	var g: SceneGate = null
	if NUMBERS.has(head):
		g = SceneGate.new()
		g.kind = NUMBERS[head]
		if not _bounds(g, words, errors, text):
			return null
	elif LISTS.has(head):
		if words.size() != 1:
			errors.append("«%s»: dopo «%s» ci va una parola sola" % [text, head])
			return null
		g = SceneGate.make(LISTS[head], StringName(words[0]))
	elif TABLES.has(head):
		if words.is_empty():
			errors.append("«%s»: manca di chi o di cosa" % text)
			return null
		g = SceneGate.new()
		g.kind = TABLES[head]
		g.key = StringName(words.pop_front())
		if words.is_empty():
			g.at_least = 1.0
		elif not _bounds(g, words, errors, text):
			return null
	else:
		errors.append("«%s»: non conosco «%s»" % [text, head])
		return null
	g.negate = negate
	return g


## ">= 30", "18-22", "= 2" -> at_least / at_most.
static func _bounds(g: SceneGate, words: Array, errors: Array[String], text: String) -> bool:
	var joined := "".join(PackedStringArray(words))
	for op: String in [">=", "<=", ">", "<", "="]:
		if joined.begins_with(op):
			var n := joined.substr(op.length())
			if not n.is_valid_float():
				break
			var v := n.to_float()
			match op:
				">=": g.at_least = v
				">": g.at_least = v + 0.001
				"<=": g.at_most = v
				"<": g.at_most = v - 0.001
				"=": g.at_least = v; g.at_most = v
			return true
	var dash := joined.find("-", 1)
	if dash > 0 and joined.substr(0, dash).is_valid_float() and joined.substr(dash + 1).is_valid_float():
		g.at_least = joined.substr(0, dash).to_float()
		g.at_most = joined.substr(dash + 1).to_float()
		return true
	errors.append("«%s»: il numero si scrive «>= 30», «<= 10» o «18-22»" % text)
	return false


## Una conseguenza scritta a parole, o null se il tag non è una conseguenza
## (e il motivo in `errors` se sembrava esserlo ma è scritta male).
static func effect(tag: String, errors: Array[String] = []) -> SceneEffect:
	var parts := split(tag)
	var word := parts[0]
	var rest := parts[1]
	var words := Array(rest.split(" ", false))
	if EFFECT_NUMBERS.has(word):
		if words.is_empty() or words.size() > 2 or not String(words[0]).is_valid_float() or (words.size() == 2 and word == "paga"):
			errors.append("«%s»: ci va un numero, come «%s +5»" % [tag, word])
			return null
		var n := SceneEffect.make(EFFECT_NUMBERS[word], String(words[0]).to_float())
		if words.size() == 2:
			n.subject = _who(words[1])
		return n
	if EFFECT_KEYS.has(word):
		if words.size() != 1:
			errors.append("«%s»: dopo «%s» ci va una parola sola" % [tag, word])
			return null
		return SceneEffect.make(EFFECT_KEYS[word], StringName(words[0]))
	return _long_effect(word, words, tag, errors) if LONG_EFFECTS.has(word) else null


## "giocatore" è chi gioca; gli altri nomi sono id di abitanti.
static func _who(word: String) -> StringName:
	return AgentState.PLAYER_ID if word == "giocatore" else StringName(word)


static func _names_in(words: Array) -> String:
	return " ".join(PackedStringArray(words.map(func(w: String) -> String: return String(_who(w)))))


static func _long_effect(word: String, words: Array, tag: String, errors: Array[String]) -> SceneEffect:
	match word:
		"ricorda":
			if words.size() != 2 or not String(words[1]).is_valid_float():
				errors.append("«%s»: si scrive «ricorda verbo peso», come «ricorda helped 6»" % tag)
				return null
			return SceneEffect.make(SceneEffect.REMEMBER, StringName(words[0]), String(words[1]).to_float())
		"voce":
			if words.size() < 3:
				errors.append("«%s»: si scrive «voce chi verbo cosa»" % tag)
				return null
			var e := SceneEffect.make(SceneEffect.RUMOR, StringName(words[1]), String(words[3]).to_float() if words.size() > 3 else 0.0)
			e.subject = StringName(words[0])
			e.object = StringName(words[2])
			return e
		"patto":
			if words.size() < 2 or words.size() > 3 or not ["silenzio", "ricatto"].has(words[1]):
				errors.append("«%s»: si scrive «patto segreto silenzio» o «patto segreto ricatto»" % tag)
				return null
			var p := SceneEffect.make(SceneEffect.PACT, StringName(words[0]))
			p.text = words[1]
			if words.size() == 3:
				p.subject = _who(words[2])
			return p
		"fatto":
			if words.size() < 5 or not String(words[3]).is_valid_float():
				errors.append("«%s»: si scrive «fatto chi verbo cosa peso testimoni»" % tag)
				return null
			var f := SceneEffect.make(SceneEffect.FACT, StringName(words[1]), String(words[3]).to_float())
			f.subject = _who(words[0])
			f.object = _who(words[2])
			f.text = _names_in(words.slice(4))
			return f
		"svela":
			if words.size() < 2:
				errors.append("«%s»: si scrive «svela segreto chi»" % tag)
				return null
			var r := SceneEffect.make(SceneEffect.REVEAL, StringName(words[0]))
			r.text = _names_in(words.slice(1))
			return r
		"legame":
			if words.size() != 3 or not String(words[2]).is_valid_float():
				errors.append("«%s»: si scrive «legame uno due +15»" % tag)
				return null
			var b := SceneEffect.make(SceneEffect.BETWEEN, String(words[2]).to_float())
			b.subject = StringName(words[0])
			b.object = StringName(words[1])
			return b
		"sospende":
			if words.size() != 2 or not String(words[1]).is_valid_float():
				errors.append("«%s»: si scrive «sospende segreto giorni»" % tag)
				return null
			return SceneEffect.make(SceneEffect.PAUSE, StringName(words[0]), String(words[1]).to_float())
		"nega":
			if words.size() != 1:
				errors.append("«%s»: si scrive «nega segreto»" % tag)
				return null
			return SceneEffect.make(SceneEffect.DENY, StringName(words[0]))
		"salda":
			if words.size() > 1 or (words.size() == 1 and not String(words[0]).is_valid_float()):
				errors.append("«%s»: si scrive «salda 0», o la percentuale in più" % tag)
				return null
			return SceneEffect.make(SceneEffect.SETTLE, String(words[0]).to_float() if words.size() == 1 else 0.0)
		"parte":
			if words.is_empty():
				errors.append("«%s»: si scrive «parte dove»" % tag)
				return null
			var d := SceneEffect.make(SceneEffect.DEPART)
			d.text = " ".join(PackedStringArray(words))
			return d
		"dopo":
			var when := String(words[0]) if not words.is_empty() else ""
			if words.size() < 3 or not (when.is_valid_float() or WEEKDAYS.has(when)):
				errors.append("«%s»: si scrive «dopo 3 conseguenza» o «dopo domenica conseguenza»" % tag)
				return null
			var then := effect(" ".join(PackedStringArray(words.slice(1))), errors)
			if then == null:
				if errors.is_empty():
					errors.append("«%s»: dopo il giorno ci va una conseguenza" % tag)
				return null
			var l := SceneEffect.make(SceneEffect.LATER, when.to_float() if when.is_valid_float() else 0.0)
			l.text = "" if when.is_valid_float() else when
			l.later = then
			return l
	return null


## È un tag che queste regole conoscono (in quella posizione)?
static func is_known(tag: String, on_choice: bool) -> bool:
	var word := split(tag)[0]
	if LINE_TAGS.has(word) or (on_choice and CHOICE_TAGS.has(word)):
		return true
	return EFFECT_NUMBERS.has(word) or EFFECT_KEYS.has(word) or LONG_EFFECTS.has(word)


## La scena descritta dai tag in cima al file .ink (i "tag globali" di Ink).
## `errors` raccoglie quello che non va; la scena torna comunque, per i messaggi.
static func header(tags: Array, errors: Array[String] = []) -> TalkScene:
	var s := TalkScene.new()
	for tag: Variant in tags:
		var parts := split(String(tag))
		var rest := parts[1]
		match parts[0]:
			"scena": s.id = StringName(rest)
			"abitante": s.npc_id = StringName(rest)
			"titolo": s.title = rest
			"riga": s.row = rest
			"segreto": s.secret_id = StringName(rest)
			"con":
				for who in rest.split(" ", false):
					s.with.append(StringName(who))
			"priorità", "priorita":
				s.priority = rest.to_int()
			"comincia":
				if not STARTS.has(rest):
					errors.append("comincia: si scrive saluto, riga o incontro (non «%s»)" % rest)
				else:
					s.starts = STARTS[rest]
			"quando":
				var g := gate(rest, errors)
				if g != null:
					s.opens.append(g)
			_:
				errors.append("tag in cima non conosciuto: «%s»" % tag)
	if s.id == &"":
		errors.append("manca «# scena: id»")
	if s.npc_id == &"":
		errors.append("manca «# abitante: id»")
	if s.title == "":
		errors.append("manca «# titolo: …»")
	if s.starts == TalkScene.ON_ROW and s.row == "":
		errors.append("comincia con una riga ma manca «# riga: testo»")
	return s


## Il valore da dare alla variabile Ink `name`, dai valori della simulazione (SceneFacts),
## o null se il nome non dice niente. Così in Ink si scrive {stima >= 30} o {indizio_disegni_di_bill}.
##   stima, fiducia, … (numeri)          -> intero
##   sa_x, indizio_x, ha_x, segno_x, …    -> vero/falso
##   segreto_x, legame_x                 -> intero (grado del segreto, stima per x)
##   finale_scena                        -> il nome del finale, "" se non è successa
static func ink_value(name: String, values: Dictionary) -> Variant:
	if NUMBERS.has(name):
		return int(roundf(float(values.get(NUMBERS[name], 0.0))))
	for word: String in TABLES:
		if name.begins_with(word + "_"):
			var table: Variant = values.get(TABLES[word], {})
			var key := name.substr(word.length() + 1)
			return int(roundf(float((table as Dictionary).get(StringName(key), (table as Dictionary).get(key, 0.0))))) if table is Dictionary else 0
	if name.begins_with("finale_"):
		var scene_id := name.substr(7)
		for e: Variant in values.get(SceneGate.ENDING, []):
			var s := String(e)
			if s.begins_with(scene_id + ":"):
				return s.substr(scene_id.length() + 1)
		return ""
	for word: String in LISTS:
		if word != "finale" and name.begins_with(word + "_"):
			return SceneGate.make(LISTS[word], StringName(name.substr(word.length() + 1))).holds(values)
	return null
