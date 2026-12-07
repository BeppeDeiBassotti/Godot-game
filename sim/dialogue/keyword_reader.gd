class_name KeywordReader
extends PhraseReader
## Il lettore di serie: capisce una frase in italiano cercando parole chiave, senza
## nessun modello linguistico. Riconosce cosa sostieni (l'ho trovato, me l'ha dato,
## è mio, lo rendo, non sono affari suoi), dove (i posti del paese e le case), quando
## (poco fa, stamattina, ieri sera, tre giorni fa) e chi (i nomi degli abitanti).
## Non capisce tutto, e va bene: quello che non capisce l'abitante se lo fa ripetere.
## Una parola nuova è una voce in una di queste tabelle.

## Radici di parola per ogni mossa, in ordine di precedenza.
const INTENTS := [
	[Challenge.Move.RETURN, ["rendo", "rendere", "riport", "restitu", "ridò", "rido ", "ridare", "glielo do", "te lo do", "tenga", "tieni", "eccolo", "se lo riprenda", "riprendilo", "riprendetelo"]],
	[Challenge.Move.REFUSE, ["affari", "non rispondo", "non le dico", "non ti dico", "non dico", "fatti suoi", "fatti tuoi", "cosa le importa", "cosa ti importa", "che le importa", "che ti importa", "mi lasci", "lasciami", "non devo spiegazioni"]],
	[Challenge.Move.GIVEN, ["dato", "data ", "regalat", "regalo", "prestat", "prestito", "affidat", "consegnat", "lasciat", "vendut", "comprato da", "comprata da"]],
	[Challenge.Move.FOUND, ["trovat", "per terra", "a terra", "raccolt", "era li", "era la", "abbandonat", "caduto", "caduta", "perso", "persa", "smarrit"]],
	[Challenge.Move.MINE, [" mio", " mia", "comprat", "ereditat", "di famiglia", "sempre avut", "ce l ho da", "mi appartiene"]],
]
## Le altre frasi (quelle che non parlano di una cosa d'altri), in ordine di precedenza.
## È il ripiego quando il mini-modello non c'è: poche parole sicure per atto.
const ACTS := [
	[PhraseActs.THREAT, ["ti ammazzo", "la ammazzo", "ti sparo", "le sparo", "ti spacco", "le spacco", "la pagher", "o sparo", "finisce male", "ti rovino", "la rovino"]],
	[PhraseActs.SORRY, ["chiedo scusa", "mi scuso", "delle scuse", "perdonami", "mi perdoni", "chiedo perdono", "mi dispiace per"]],
	[PhraseActs.CALM, ["si calmi", "calmati", "stia calmo", "stai calmo", "non voglio guai", "con calma", "tranquill"]],
	[PhraseActs.ACCUSE, ["sei stato tu", "e stato lei", "sei un ladro", "e un ladro", "stai mentendo", "sta mentendo", "confess", "ti ho visto", "l ho vista rubare"]],
	[PhraseActs.VERIFY, ["e vero che", "le risulta", "ti risulta", "mi conferm"]],
	[PhraseActs.ASK_WHERE, ["dov e ", "dove trovo", "dove sta ", "dove abita", "sto cercando", "hai visto ", "ha visto "]],
	[PhraseActs.ASK_BOND, ["in che rapporti", "state insieme", "siete amici", "tra te e", "tra lei e"]],
	[PhraseActs.ASK_OPINION, ["cosa pensa", "cosa pensi", "che pensi", "che ne pens", "che tipo e", "ti fidi di", "si fida di", "parlami di", "mi parli di"]],
	[PhraseActs.TELL, ["sai che ", "sa che ", "lo sai che", "dicono che", "ho sentito che", "ho visto ", "senti questa", "pare che"]],
	[PhraseActs.ENTER, ["posso entrare", "fai entrare", "fa entrare", "permesso"]],
	[PhraseActs.FAVOUR, ["un favore", "una mano", "mi serve", "mi servirebbe", "ho bisogno"]],
	[PhraseActs.LIFE_GOAL, ["dalla vita", "il tuo sogno", "il suo sogno", "sei felice", "e felice"]],
	[PhraseActs.INSULT, []],  # le parole stanno in WordLists (data/dialogue/parole.tres)
	[PhraseActs.SWEAR, []],  # idem
	[PhraseActs.FLIRT, ["bellissim", "mi piaci", "ti amo", "la amo", "innamorat", "un bacio", "baciar", "usciamo insieme", "uscire con me", "sei fidanzat", "e fidanzat", "ciao bell", "sposarmi", "la corte"]],
	[PhraseActs.JOKE, ["barzelletta", "battuta", "la sai quella", "la sa quella", "ahah"]],
	[PhraseActs.PRAISE, ["complimenti", "che bella", "che bel ", "brava persona", "molto gentile", "bravissim"]],
	[PhraseActs.BLUNT, ["parliamoci chiaro", "la verita", "senza giri", "al sodo", "sii sincero", "sia sincero"]],
	[PhraseActs.NEWS, ["novita", "si dice in", "di nuovo", "le ultime", "voci in giro"]],
	[PhraseActs.WHAT_DOING, ["cosa fai", "cosa fa ", "che fai", "cosa stai facendo", "cosa sta facendo", "a cosa lavor"]],
	[PhraseActs.HOW_ARE_YOU, ["come va", "come sta", "come stai", "tutto bene", "tutto a posto"]],
	[PhraseActs.GOODBYE, ["arrivederci", "ciao", "a presto", "devo andare", "ci vediamo", "buonanotte", "addio"]],
	[PhraseActs.YES, ["si ", "certo", "volentieri", "va bene", "d accordo", "ci penso io", "ci saro", " ok "]],
	[PhraseActs.NO, [" no ", "non posso", "meglio di no", "non mi va", "un altra volta"]],
]
## Comprare, vendere, trattare (TradeTalk). Vincono sulle altre frasi, non su una mossa
## già capita ("l'ho comprato" resta "è mio").
const TRADE_ACTS := [
	[PhraseActs.SELL, ["ti vendo", "le vendo", "vi vendo", "vendere", "vuoi comprare", "vuole comprare", "quanto mi dai", "quanto mi da ", "quanto mi offr", "compreresti", "comprerebbe", "ti interessa", "le interessa"]],
	[PhraseActs.OFFER, ["ti do ", "le do ", "ti offro", "le offro", "facciamo", "baratt", "scambi", "in cambio", "sconto", "troppo car", "costa troppo", "accetto", "affare fatto", "ci sto", "ultimo prezzo"]],
	[PhraseActs.BUY, ["compr", "quanto costa", "quanto costano", "quanto vuole", "quanto vuoi", "cosa vende", "cosa vendi", "che vende", "che vendi", "me lo vend", "me la vend", "me li vend", "me le vend", "che prezzo", "in vendita"]],
]
const MONEY_WORDS := ["euro", "soldi", "€"]
## Numeri a parole che valgono come cifra solo davanti a "euro".
const MONEY_NUMBERS := {"undici": 11, "dodici": 12, "quindici": 15, "venti": 20, "trenta": 30, "quaranta": 40, "cinquanta": 50, "cento": 100, "mille": 1000}
const FORGOT := ["non ricordo", "non mi ricordo", "non so", "non saprei", "boh", "chi si ricorda", "non ne ho idea"]
## Parole per i posti (oltre al loro nome).
const PLACE_WORDS := {
	&"piazzetta": ["piazza", "piazzetta", "fontana", "panchin"],
	&"osteria": ["osteria", "cervo", "bancone", "locanda", " bar"],
	&"chiesa": ["chiesa", "chiesetta", "campanile", "sagrestia", "altare"],
	&"miniera": ["miniera", "galleria"],
	&"bosco": ["bosco", "boschi", "alberi", "sentiero", "castagn"],
	&"cascina": ["cascina", "stalla", "fienile"],
	&"pascolo": ["pascolo", "prato", "prati"],
	&"fermata": ["fermata", "corriera", "pensilina", "lungo la strada", "sulla strada"],
}
## Altri modi di chiamare qualcuno.
const NICKNAMES := {
	&"don_livio": ["don livio", "livio", "parroco", "prete", "il don"],
	&"pina": ["pina", "la pina", "giuseppina", "la bottegaia"],
	&"aldo": ["aldo", "il sindaco", "il cavaliere"],
	&"chiara": ["chiara", "la maestra"],
}
const TO_LISTENER := ["dato lei", "data lei", "hai dato tu", "hai data tu", "dato tu", "regalato lei", "regalato tu"]
const OWNER_WORDS := ["il padrone", "il proprietario", "la padrona", "la proprietaria"]
const HOME_WORDS := ["casa", "cucina", "camera", "comodino", "credenza", "baule", "cassetto", "cantina"]
const MY_HOME := ["casa mia", "a casa mia", "da me"]
const NUMBERS := {"un": 1, "una": 1, "due": 2, "tre": 3, "quattro": 4, "cinque": 5, "sei": 6, "sette": 7, "otto": 8, "nove": 9, "dieci": 10}


func read(text: String, lexicon: PhraseReader.Lexicon) -> Claim:
	var c := Claim.new()
	c.text = text
	var t := " %s " % normalise(text)
	if t.strip_edges() == "":
		return c
	for words: String in FORGOT:
		if t.contains(words):
			c.forgot = true
	for row: Array in INTENTS:
		if _has_any(t, row[1]):
			c.move = row[0]
			break
	c.who = _who(t, lexicon)
	# "me l'ha dato lei", "me l'hai dato tu": chi ascolta
	if c.who == &"" and lexicon.listener != &"" and _has_any(t, TO_LISTENER):
		c.who = lexicon.listener
		c.move = Challenge.Move.GIVEN
	c.place = _place(t, lexicon, c.who)
	_when(t, lexicon.hour, c)
	# "me l'ha dato mio nonno" non è "è mio": chi dà vince su "mio"
	if c.move == Challenge.Move.MINE and _has_any(t, INTENTS[2][1]):
		c.move = Challenge.Move.GIVEN
	c.act = PhraseActs.for_move(c.move)
	c.amount = amount_in(t, text)
	# "te lo do per 3 euro" è un'offerta, non "lo rendo"; "l'ho comprato" resta "è mio"
	if c.move < 0 or c.move == Challenge.Move.RETURN:
		for row: Array in TRADE_ACTS:
			if _has_any(t, row[1]):
				c.act = row[0]
				c.move = -1
				break
		if c.act == PhraseActs.for_move(c.move) and c.amount >= 0 and (_has_any(t, MONEY_WORDS) or text.contains("€")):
			c.act = PhraseActs.OFFER
			c.move = -1
	if c.act == &"":
		for row: Array in ACTS:
			if _has_any(t, _words_for(row)):
				c.act = row[0]
				break
	# "di Rosa", "da Rosa" senza verbo: ha fatto un nome, quindi dice che viene da lì
	if c.move < 0 and c.who != &"" and (t.contains(" da ") or t.contains(" dal ") or t.contains(" dalla ")):
		c.move = Challenge.Move.GIVEN
		c.act = PhraseActs.GIVEN
	return c


## La cifra della frase: un numero scritto ("5", "12 €") o a parole davanti a "euro"
## ("cinque euro"). -1 se non ce n'è.
static func amount_in(t: String, raw: String) -> int:
	var digits := ""
	for ch in raw:
		if ch >= "0" and ch <= "9":
			digits += ch
		elif digits != "":
			break
	if digits != "":
		return int(digits)
	var words := t.split(" ", false)
	for i in range(words.size() - 1):
		if words[i + 1] != "euro":
			continue
		if NUMBERS.has(words[i]):
			return int(NUMBERS[words[i]])
		if MONEY_NUMBERS.has(words[i]):
			return int(MONEY_NUMBERS[words[i]])
	return -1


## Minuscole, senza accenti e senza punteggiatura, con gli apostrofi come spazi.
static func normalise(text: String) -> String:
	var t := text.to_lower()
	for pair: Array in [["à", "a"], ["è", "e"], ["é", "e"], ["ì", "i"], ["ò", "o"], ["ù", "u"], ["'", " "], ["’", " "]]:
		t = t.replace(pair[0], pair[1])
	var out := ""
	for ch in t:
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == " " else " "
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()


## Le parole di una riga di ACTS: parolacce e insulti vengono da WordLists.
func _words_for(row: Array) -> Array:
	if row[0] == PhraseActs.INSULT:
		return WordLists.current().insults
	if row[0] == PhraseActs.SWEAR:
		return WordLists.current().swears
	return row[1]


func _has_any(t: String, words: Array) -> bool:
	for w: String in words:
		# uno spazio davanti o dietro nella tabella vuol dire "parola intera da quel lato"
		var n := normalise(w)
		if t.contains((" " if w.begins_with(" ") else "") + n + (" " if w.ends_with(" ") else "")):
			return true
	return false


## La persona nominata: un abitante per nome o soprannome, oppure "il padrone".
func _who(t: String, lexicon: PhraseReader.Lexicon) -> StringName:
	for id: StringName in lexicon.names:
		var calls: Array = [String(lexicon.names[id])]
		calls.append_array(NICKNAMES.get(id, []))
		for n: String in calls:
			if t.contains(" %s " % normalise(n)):
				return id
	if lexicon.owner != &"" and _has_any(t, OWNER_WORDS):
		return lexicon.owner
	return &""


## Il luogo nominato. "A casa di Rosa", "sul comodino" (di chi è stato nominato o del
## padrone), "a casa mia", oppure uno dei posti del paese.
func _place(t: String, lexicon: PhraseReader.Lexicon, who: StringName) -> StringName:
	for words: String in MY_HOME:
		if t.contains(" %s " % words):
			return &"casa_giocatore"
	if _has_any(t, HOME_WORDS):
		var whose := who if who != &"" else lexicon.owner
		if whose != &"":
			return StringName("casa_%s" % whose)
	for id: StringName in PLACE_WORDS:
		if not lexicon.places.is_empty() and not lexicon.places.has(id):
			continue
		if _has_any(t, PLACE_WORDS[id]):
			return id
	if t.contains(" qui ") or t.contains(" qua ") or t.contains(" proprio qui "):
		return &"qui"
	return &""


## Quando: riempie hours_ago e when_text.
func _when(t: String, hour: float, c: Claim) -> void:
	var rows := [
		[["l altro ieri", "altroieri", "ieri l altro"], 24.0 + hour + 10.0, "l'altro ieri"],
		[["ieri sera", "ieri notte"], hour + 3.0, "ieri sera"],
		[["ieri mattina"], hour + 15.0, "ieri mattina"],
		[["ieri"], hour + 10.0, "ieri"],
		[["stanotte", "questa notte", "nella notte"], maxf(hour - 2.0, 1.0), "stanotte"],
		[["stamattina", "stamani", "questa mattina", "all alba"], maxf(hour - 9.0, 1.0), "stamattina"],
		[["poco fa", "adesso", "or ora", "un attimo fa", "appena", "proprio ora"], Claim.JUST_NOW, "poco fa"],
		[["oggi", "stasera", "questo pomeriggio", "oggi pomeriggio"], maxf(hour - 13.0, 1.0), "oggi"],
		[["settimana scorsa", "una settimana"], 168.0, "una settimana fa"],
		[["anni fa", "da sempre", "da anni", "tanto tempo", "tempo fa", "mesi fa", "da una vita"], Claim.LONG_AGO, "tanto tempo fa"],
	]
	var words := t.strip_edges().split(" ")
	for i in words.size() - 1:
		var n := int(words[i]) if words[i].is_valid_int() else int(NUMBERS.get(words[i], 0))
		if n <= 0 or i + 2 >= words.size() or words[i + 2] != "fa":
			continue
		if words[i + 1].begins_with("giorn"):
			c.hours_ago = n * 24.0
			c.when_text = "%d giorni fa" % n if n > 1 else "un giorno fa"
			return
		if words[i + 1] == "ora" or words[i + 1] == "ore":
			c.hours_ago = float(n)
			c.when_text = "%d ore fa" % n if n > 1 else "un'ora fa"
			return
	for row: Array in rows:
		if _has_any(t, row[0]):
			c.hours_ago = row[1]
			c.when_text = row[2]
			return
