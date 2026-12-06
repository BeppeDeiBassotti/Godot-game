class_name PlayerStory
extends RefCounted
## La storia del giocatore: le domande che gli abitanti possono fargli, cosa vuol dire
## ogni risposta, qual è la verità e come le risposte girano per il paese.
##
## La verità (scelta di Giacomo, 05/12/2026: "misto"): un fatto è fisso, il giocatore è
## venuto a sistemare la casa della zia (FIXED_TRUTH). Il resto (da dove viene, il
## lavoro, la famiglia...) lo decide lui con la prima risposta che dà: da lì in poi
## quella è la verità, e dire altro a un altro abitante è una bugia
## (PlayerKnowledge.story). Gli abitanti non conoscono la verità: confrontano quello
## che ha detto a loro con quello che sentono in giro (on_heard).
##
## Le risposte diventano ricordi "il forestiero dice di…" (VERB) che passano di bocca
## in bocca come le altre voci. Logica pura. Quando e come si chiede: CuriousTalk.
## Vedi docs/sistemi/dialoghi.md, "Le domande al giocatore".

## Verbo del ricordo "il forestiero dice di…": object = "chiave|risposta".
const VERB := &"told_story"
## Peso del ricordo: poco, ma abbastanza perché il forestiero sia la novità del paese.
const WEIGHT := 6.0
## Tipi di domanda.
const LIFE := &"vita"           ## la vita del giocatore: la prima risposta diventa la verità
const OPINION := &"opinione"    ## cosa pensa di un altro abitante (la risposta arriva a lui)
const IN_HAND := &"in_mano"     ## la cosa strana che ha in mano
const TASTE := &"gusto"         ## un gusto ("ti piace il formaggio?"): come LIFE, ma muove l'affetto coi gusti di chi chiede
## Le verità fisse: domanda -> risposta.
const FIXED_TRUTH := {&"motivo": &"zia"}
## Le domande che si fanno solo in certi momenti (non a caso nelle chiacchiere).
const SITUATIONAL: Array[StringName] = [&"opinione", &"in_mano"]
## Le risposte uguali per tutte le domande di gusto.
const TASTE_ANSWERS := [
	{"id": &"si", "row": "Sì, mi piace parecchio.", "x": "gli piace", "keys": ["si", "certo", "tanto", "parecchio", "molto", "adoro"], "likes": 1},
	{"id": &"no", "row": "No, per niente.", "x": "non gli piace", "keys": ["no", "per niente", "schifo", "odio", "mai"], "likes": -1},
	{"id": &"cosi", "row": "Così così.", "x": "gli è indifferente", "keys": ["cosi", "insomma", "dipende", "boh", "ogni tanto"], "likes": 0},
]
## Le domande di gusto (domande sciocche, Giacomo 05/12/2026: "dalla risposta si capisce
## se all'abitante piaci"). Le fa chi ha un gusto forte su una delle "tags"
## (Personality.taste: Tóni ama le bestie e la canapa, Rosa odia il bosco). "ask" =
## la domanda, "said" = come gira ({x} = gli piace / non gli piace), "same" e "other" =
## la battuta quando la pensate uguale o diverso (situazioni gusto_<id>_uguale / _diverso).
const TASTES := {
	&"formaggio": {"tags": [&"formaggio", &"bestie", &"alpeggio", &"mungere", &"stalla"],
		"ask": "Ma a <<lei|te>> piace il formaggio? Quello vero, di malga, che puzza.",
		"said": "{s} dice che il formaggio {x}",
		"same": "Ecco! Si vede che <<è|sei>> una persona seria.",
		"other": "Non <<le|ti>> piace il formaggio? E cosa <<ci fa|ci fai>> in montagna, allora?"},
	&"erba": {"tags": [&"canapa"],
		"ask": "E... quella roba lì, che si fuma. A <<lei|te>> piace?",
		"said": "{s} dice che la roba che si fuma {x}",
		"same": "Eh. Allora ci capiamo, noi due.",
		"other": "Ah. Va be'. Fa' finta che non te l'ho chiesto."},
	&"grappa": {"tags": [&"alcol", &"grappa"],
		"ask": "<<Lei|Tu>>, la grappa, la <<beve|bevi>>?",
		"said": "{s} dice che la grappa {x}",
		"same": "Bravo. Uno che non beve, quassù, non si fida nessuno.",
		"other": "Non beve? Mh. Strano, ma rispetto."},
	&"bosco": {"tags": [&"bosco"],
		"ask": "<<Le|Ti>> piace andare per boschi?",
		"said": "{s} dice che il bosco {x}",
		"same": "Eh, il bosco è l'unica chiesa che non chiude mai.",
		"other": "Il bosco non <<le|ti>> piace? Peccato. O forse fa bene: là dentro succedono cose."},
	&"carte": {"tags": [&"carte"],
		"ask": "<<Gioca|Giochi>> a carte? Scopa, briscola, tresette?",
		"said": "{s} dice che le carte {x}",
		"same": "Allora giovedì sera all'osteria c'è un posto anche per <<lei|te>>.",
		"other": "Niente carte? E la sera cosa <<fa|fai>>, guarda il muro?"},
	&"cucina": {"tags": [&"cucinare", &"servire"],
		"ask": "E a <<lei|te>> piace mangiare bene? Cucinare, dico.",
		"said": "{s} dice che cucinare {x}",
		"same": "Si vede! Chi mangia bene ha la faccia buona.",
		"other": "Non <<le|ti>> piace? Madonna, e come <<fa|fai>> a campare?"},
	&"leggere": {"tags": [&"leggere", &"scrivere", &"breviario"],
		"ask": "<<Legge|Leggi>>, <<lei|tu>>? Libri, dico.",
		"said": "{s} dice che leggere {x}",
		"same": "Bene. Qui i libri sono pochi, ma quelli buoni.",
		"other": "Non <<legge|leggi>>? Mah. Ognuno ha i suoi difetti."},
	&"fotografie": {"tags": [&"fotografare"],
		"ask": "<<Le|Ti>> piacciono le fotografie?",
		"said": "{s} dice che le fotografie {x}",
		"same": "Lo sapevo. Uno che guarda le cose.",
		"other": "Non <<le|ti>> piacciono? Strano. Le fotografie restano, la gente no."},
	&"bestie": {"tags": [&"bestie", &"prato_capre", &"stalla"],
		"ask": "<<Le|Ti>> piacciono le bestie?",
		"said": "{s} dice che le bestie {x}",
		"same": "Bene. Chi vuol bene alle bestie non può essere cattivo del tutto.",
		"other": "Non <<le|ti>> piacciono le bestie? Mh. Le bestie se ne accorgono, sa."},
	&"mare": {"tags": [&"mare"],
		"ask": "Il mare, <<le|ti>> piace? A me manca ogni giorno.",
		"said": "{s} dice che il mare {x}",
		"same": "Eh. Il mare. Qui ci sono solo pietre.",
		"other": "Non <<le|ti>> piace il mare? Allora qui <<è|sei>> nel posto giusto."},
}

## Le domande. Per ognuna: "step" = gradino di confidenza (CuriousTalk.STEP_RAPPORT),
## "kind", "ask" = la domanda (situazione chiede_<id>), "heard" = la domanda di chi
## ha già sentito una risposta in giro ({x}), "said" = come gira la risposta ({s} chi,
## {x} cosa), "free" = si può rispondere scrivendo una cosa qualunque, "answers".
## Una risposta: "id", "row" = la riga del menu, "x" = come la si racconta, "keys" =
## parole che la riconoscono quando il giocatore scrive, "pleases" = valori del
## carattere (CharacterTraits.VALUES) a cui piace (+1) o dispiace (-1), "reply" =
## battuta di ripiego dell'abitante (situazione risposta_<domanda>_<id>), "for" = solo per
## le cose in mano di quel tipo (&"attrezzo": attrezzi e armi; &"cosa": il resto, fiori,
## funghi...). "reflect" = la riflessione che l'abitante fa prima di una domanda profonda
## (Giacomo, 06/12/2026), situazione riflessione_<domanda>.
const QUESTIONS := {
	&"motivo": {"step": 0, "kind": LIFE,
		"ask": "E cosa <<la|ti>> porta quassù, in un posto così?",
		"heard": "Dicono che <<lei è venuto|tu sei venuto>> {x}. È vero?",
		"said": "{s} dice di essere venuto {x}",
		"answers": [
			{"id": &"zia", "row": "Sono venuto a sistemare la casa di mia zia.", "x": "per sistemare la casa della zia", "keys": ["zia", "casa", "eredit"], "pleases": {&"famiglia": 1},
				"reply": "Ah, la casa della zia. Ci sarà da lavorare, <<le|ti>> dico."},
			{"id": &"passaggio", "row": "Sono solo di passaggio.", "x": "solo di passaggio", "keys": ["passaggio", "passo", "passare"]},
			{"id": &"vacanza", "row": "Vacanza: aria buona e funghi.", "x": "in vacanza, per i funghi", "keys": ["vacanz", "fungh", "aria", "riposo"]},
			{"id": &"provincia", "row": "Lavoro per la Provincia.", "x": "per conto della Provincia", "keys": ["provincia", "regione", "comune", "stato"],
				"reply": "La Provincia? Mh. Quassù le carte non piacciono a nessuno."},
		]},
	&"origine": {"step": 0, "kind": LIFE, "free": true,
		"ask": "E <<lei|tu>>, da dove <<viene|vieni>>?",
		"heard": "Dicono che <<lei viene|tu vieni>> {x}. È così?",
		"said": "{s} dice di venire {x}",
		"answers": [
			{"id": &"torino", "row": "Da Torino.", "x": "da Torino", "keys": ["torino"]},
			{"id": &"milano", "row": "Da Milano.", "x": "da Milano", "keys": ["milano"]},
			{"id": &"genova", "row": "Da Genova, dal mare.", "x": "da Genova", "keys": ["genova", "mare", "liguria"]},
			{"id": &"pianura", "row": "Dalla pianura, dalla campagna.", "x": "dalla pianura", "keys": ["pianura", "campagna", "cascina"]},
			{"id": &"estero", "row": "Dall'estero.", "x": "dall'estero", "keys": ["estero", "francia", "svizzera", "germania", "america", "fuori"]},
		]},
	&"quanto_resta": {"step": 0, "kind": LIFE,
		"ask": "E quanto <<si ferma|ti fermi>>, qui da noi?",
		"heard": "Dicono che <<lei si ferma|tu ti fermi>> {x}. Davvero?",
		"said": "{s} dice che si ferma {x}",
		"answers": [
			{"id": &"sempre", "row": "Forse per sempre.", "x": "per sempre", "keys": ["sempre", "restare", "resto", "stabil"], "pleases": {&"comunita": 1}},
			{"id": &"settimane", "row": "Qualche settimana.", "x": "qualche settimana", "keys": ["settiman", "mese", "poco"]},
			{"id": &"boh", "row": "Non lo so ancora.", "x": "chissà quanto", "keys": ["non lo so", "boh", "vedremo", "vediamo"]},
		]},
	&"lavoro": {"step": 1, "kind": LIFE, "free": true,
		"ask": "E di mestiere, cosa <<fa|fai>>?",
		"heard": "Dicono che <<lei fa|tu fai>> {x}. È vero?",
		"said": "{s} dice di fare {x}",
		"answers": [
			{"id": &"fabbrica", "row": "Lavoro in fabbrica.", "x": "l'operaio", "keys": ["fabbrica", "operai", "officina"], "pleases": {&"lavoro": 1}},
			{"id": &"ufficio", "row": "Lavoro in ufficio.", "x": "l'impiegato", "keys": ["ufficio", "impiegat", "banca"]},
			{"id": &"cuoco", "row": "Faccio il cuoco.", "x": "il cuoco", "keys": ["cuoc", "cucin", "ristorant"]},
			{"id": &"artista", "row": "Faccio l'artista.", "x": "l'artista", "keys": ["artist", "pittor", "scritt", "music", "attor"]},
			{"id": &"niente", "row": "Al momento niente.", "x": "il disoccupato", "keys": ["niente", "disoccup", "nessun", "nulla"], "pleases": {&"lavoro": -1}},
		]},
	&"fede": {"step": 1, "kind": LIFE,
		"ask": "<<Lei|Tu>>, a messa ci <<va|vai>>?",
		"heard": "Dicono che <<lei|tu>>, a messa, {x}. Vero?",
		"said": "{s} dice che a messa {x}",
		"answers": [
			{"id": &"si", "row": "Sì, ogni domenica.", "x": "ci va ogni domenica", "keys": ["si", "domenica", "sempre", "credo", "credente"], "pleases": {&"fede": 1}},
			{"id": &"ogni_tanto", "row": "Ogni tanto.", "x": "ci va ogni tanto", "keys": ["ogni tanto", "qualche volta", "natale", "pasqua"]},
			{"id": &"no", "row": "No, non sono credente.", "x": "non ci mette piede", "keys": ["no", "non credo", "ateo", "mai"], "pleases": {&"fede": -1}},
		]},
	&"giornate": {"step": 1, "kind": LIFE,
		"ask": "E tutto il giorno, qui, cosa <<fa|fai>>?",
		"heard": "Dicono che <<lei passa|tu passi>> le giornate {x}. È così?",
		"said": "{s} passa le giornate {x}",
		"answers": [
			{"id": &"casa", "row": "Lavoro alla casa.", "x": "a sistemare la casa", "keys": ["casa", "lavor", "sistem", "aggiust"], "pleases": {&"lavoro": 1}},
			{"id": &"gente", "row": "Giro e conosco gente.", "x": "a girare e conoscere gente", "keys": ["gente", "giro", "conosc", "chiacchier"], "pleases": {&"comunita": 1}},
			{"id": &"bosco", "row": "Vado per boschi.", "x": "per boschi", "keys": ["bosc", "fungh", "cammin", "montagn"]},
			{"id": &"niente", "row": "Niente di che.", "x": "senza fare niente", "keys": ["niente", "nulla", "dormo", "poco"], "pleases": {&"lavoro": -1}},
		]},
	&"famiglia": {"step": 2, "kind": LIFE,
		"reflect": "Una casa senza nessuno dentro fa più freddo della neve, <<sa|sai>>.",
		"ask": "<<Lei è sposato|Tu sei sposato>>?",
		"heard": "Dicono che <<lei|tu>> {x}. È vero?",
		"said": "{s} dice che {x}",
		"answers": [
			{"id": &"sposato", "row": "Sì, sono sposato.", "x": "è sposato", "keys": ["sposat", "moglie", "marito"], "pleases": {&"famiglia": 1}},
			{"id": &"fidanzato", "row": "Ho qualcuno, in città.", "x": "ha qualcuno in città", "keys": ["fidanzat", "qualcuno", "ragazza", "ragazzo"]},
			{"id": &"solo", "row": "No, sono solo.", "x": "è solo", "keys": ["solo", "single", "nessuno", "no"]},
			{"id": &"separato", "row": "Separato.", "x": "è separato", "keys": ["separat", "divorz"], "pleases": {&"famiglia": -1}},
		]},
	&"lasciato": {"step": 2, "kind": LIFE,
		"reflect": "Chi arriva quassù di solito scappa da qualcosa. O cerca qualcosa che giù non c'è più.",
		"ask": "E in città, cosa <<si è lasciato|ti sei lasciato>> dietro?",
		"heard": "Dicono che <<lei|tu>>, in città, {x}. È così?",
		"said": "{s} dice che in città {x}",
		"answers": [
			{"id": &"niente", "row": "Niente: ero stufo.", "x": "non aveva più niente", "keys": ["niente", "stufo", "nulla"]},
			{"id": &"lavoro", "row": "Ho perso il lavoro.", "x": "ha perso il lavoro", "keys": ["lavoro", "licenz", "perso"]},
			{"id": &"storia", "row": "Una storia finita male.", "x": "ha chiuso una storia finita male", "keys": ["storia", "amore", "lasciat", "finit"]},
			{"id": &"guai", "row": "Qualche guaio. Meglio non parlarne.", "x": "ha avuto dei guai", "keys": ["guai", "problem", "scapp", "debit"], "weight": -6.0,
				"reply": "Guai. Mh. Qui di guai ne abbiamo già abbastanza dei nostri."},
		]},
	&"paura": {"step": 3, "kind": LIFE,
		"reflect": "La notte, qui, è lunga. Uno ha tutto il tempo di pensare alle cose che lo spaventano.",
		"ask": "Di cosa <<ha|hai>> paura, <<lei|tu>>? Davvero, dico.",
		"heard": "Dicono che <<lei ha|tu hai>> paura {x}. È vero?",
		"said": "{s} ha confidato di avere paura {x}",
		"answers": [
			{"id": &"bosco", "row": "Del bosco, di notte.", "x": "del bosco di notte", "keys": ["bosco", "buio", "notte"]},
			{"id": &"solitudine", "row": "Di restare solo.", "x": "di restare solo", "keys": ["solo", "solitud"], "pleases": {&"comunita": 1}},
			{"id": &"niente", "row": "Di niente.", "x": "di niente, dice lui", "keys": ["niente", "nulla", "nessuno"]},
			{"id": &"paese", "row": "Di questo paese, a volte.", "x": "di questo paese", "keys": ["paese", "voi", "gente"], "pleases": {&"comunita": -1}},
		]},
	&"opinione": {"step": 1, "kind": OPINION,
		"ask": "E di {chi}, cosa ne <<pensa|pensi>>?",
		"answers": [
			{"id": &"bene", "row": "Mi sembra una brava persona.", "keys": ["brav", "bene", "simpatic", "piace", "gentile"]},
			{"id": &"male", "row": "Non mi piace per niente.", "keys": ["male", "antipatic", "non mi piace", "odio", "stronz"]},
			{"id": &"boh", "row": "Non lo conosco abbastanza.", "keys": ["non lo conosco", "boh", "non so", "poco"]},
		]},
	&"in_mano": {"step": 0, "kind": IN_HAND,
		"ask": "E {oggetto}, a cosa <<le|ti>> serve?",
		"said": "{s} si porta in giro {cosa}: {x}",
		"answers": [
			{"id": &"lavoro", "row": "Mi serve per lavorare.", "x": "dice che gli serve per lavorare", "keys": ["lavor", "casa", "legna", "serve"], "pleases": {&"lavoro": 1}, "for": &"attrezzo"},
			{"id": &"difesa", "row": "Per difendermi.", "x": "dice che è per difendersi", "keys": ["difend", "sicurezza", "zombi", "bestie", "lupi"], "weight": -6.0, "for": &"attrezzo",
				"reply": "Difendersi? E da chi, qui? Mh."},
			{"id": &"trovato", "row": "L'ho trovato in giro.", "x": "dice di averlo trovato in giro", "keys": ["trovat", "per terra", "in giro", "raccolt"]},
			{"id": &"regalo", "row": "È un regalo per qualcuno.", "x": "dice che è un regalo per qualcuno", "keys": ["regalo", "per qualcuno", "per una"], "for": &"cosa", "weight": 4.0},
			{"id": &"piace", "row": "Mi piace, tutto qui.", "x": "dice che gli piace e basta", "keys": ["piace", "bello", "bella"], "for": &"cosa"},
		]},
}
## Parole che, scritte, dicono "non te lo dico".
const REFUSALS: Array[String] = ["non sono affari", "affari miei", "non ti riguarda", "non la riguarda", "non te lo dico",
	"non glielo dico", "preferisco non", "lascia perdere", "lasci perdere", "fatti miei"]
## Parole tolte in testa a una risposta scritta ("faccio il cuoco" -> "il cuoco").
const LEADING: Array[String] = ["faccio ", "sono ", "lavoro come ", "lavoro da ", "vengo ", "io ", "beh ", "mah "]


# --- Domande e risposte -------------------------------------------------------------

static func question(q: StringName) -> Dictionary:
	if TASTES.has(q):
		var t: Dictionary = TASTES[q]
		return {"step": 0, "kind": TASTE, "ask": t["ask"], "said": t["said"], "answers": TASTE_ANSWERS, "tags": t["tags"],
			"heard": "Dicono che a <<lei|te>> %s {x}. È vero?" % _taste_subject(q)}
	return QUESTIONS.get(q, {})


## "il formaggio", "la grappa"... per la domanda di chi ha sentito in giro.
static func _taste_subject(q: StringName) -> String:
	var said := String(TASTES[q]["said"])
	return said.replace("{s} dice che ", "").replace(" {x}", "")


## Tutte le domande, quelle della vita e quelle di gusto.
static func all_questions() -> Array[StringName]:
	var out: Array[StringName] = []
	for q: StringName in QUESTIONS:
		out.append(q)
	for q: StringName in TASTES:
		out.append(q)
	return out


## Come ricorda una domanda: della vita del giocatore o di gusto valgono come verità.
static func is_story(q: StringName) -> bool:
	var kind: StringName = question(q).get("kind", &"")
	return kind == LIFE or kind == TASTE


## La chiave con cui un abitante ricorda la risposta: la domanda, più la persona per
## le opinioni ("opinione:rosa") e il tipo di oggetto per le cose in mano.
static func key(q: StringName, about: StringName = &"") -> StringName:
	return StringName("%s:%s" % [q, about]) if about != &"" else q


## La domanda di una chiave ("opinione:rosa" -> opinione).
static func question_of(k: StringName) -> StringName:
	var s := String(k)
	return StringName(s.substr(0, s.find(":"))) if s.contains(":") else k


## Di chi o di cosa parla una chiave ("opinione:rosa" -> rosa).
static func about_of(k: StringName) -> StringName:
	var s := String(k)
	return StringName(s.substr(s.find(":") + 1)) if s.contains(":") else &""


static func answer_def(q: StringName, a: String) -> Dictionary:
	for ans: Dictionary in question(q).get("answers", []):
		if String(ans["id"]) == a:
			return ans
	return {}


## La verità su una domanda della vita del giocatore: fissa (la zia) o la prima
## risposta che ha dato a qualcuno. "" se non c'è ancora.
static func truth(knowledge: PlayerKnowledge, q: StringName) -> String:
	if FIXED_TRUTH.has(q):
		return String(FIXED_TRUTH[q])
	return String(knowledge.story.get(q, "")) if knowledge != null else ""


## Il giocatore risponde `a` alla domanda `q`: se la verità non c'è ancora, adesso c'è.
## Restituisce true se la risposta è una bugia.
static func settle(knowledge: PlayerKnowledge, q: StringName, a: String) -> bool:
	if not is_story(q) or a == "":
		return false
	var t := truth(knowledge, q)
	if t == "":
		if knowledge != null:
			knowledge.story[q] = a
		return false
	return t != a


## Come si racconta la risposta `a` (anche quella scritta a mano, "=testo").
static func x_of(q: StringName, a: String) -> String:
	if a.begins_with("="):
		var text := a.substr(1)
		return "da %s" % text if q == &"origine" and not text.begins_with("da") else text
	return String(answer_def(q, a).get("x", a))


## La risposta scritta: una delle risposte note se la riconosce, altrimenti (per le
## domande "free") il testo stesso come "=testo"; "" se non ci si capisce niente.
static func read_answer(q: StringName, text: String) -> String:
	var t := " %s " % KeywordReader.normalise(text)
	# prima le parole più lunghe: "non mi piace" vince su "piace"
	var pairs: Array = []
	for ans: Dictionary in question(q).get("answers", []):
		for word: String in ans.get("keys", []):
			pairs.append([word, String(ans["id"])])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]).length() > String(b[0]).length())
	for pair: Array in pairs:
		var word := String(pair[0])
		# le parole corte ("si", "no") valgono solo intere
		if t.contains(" %s " % word if word.length() <= 3 else " %s" % word):
			return String(pair[1])
	if not bool(question(q).get("free", false)):
		return ""
	var clean := text.strip_edges().trim_suffix(".").trim_suffix("!")
	for lead in LEADING:
		if clean.to_lower().begins_with(lead):
			clean = clean.substr(lead.length())
	clean = clean.strip_edges()
	return "=%s" % clean.left(40) if clean.length() >= 2 else ""


static func is_refusal(text: String) -> bool:
	var t := KeywordReader.normalise(text)
	for word in REFUSALS:
		if t.contains(word):
			return true
	return false


# --- Voci --------------------------------------------------------------------------

## Il ricordo "il forestiero dice di…" sulla risposta `a` alla chiave `k`.
static func memory_object(k: StringName, a: String) -> StringName:
	return StringName("%s|%s" % [k, a])


## Come si racconta un ricordo VERB (MemoryText.describe).
static func describe(m: Memory, names: Dictionary) -> String:
	var parts := String(m.object).split("|", true, 1)
	if parts.size() < 2:
		return "%s ha raccontato qualcosa di sé" % MemoryText.name_of(m.subject, names)
	var k := StringName(parts[0])
	var q := question_of(k)
	var template := String(question(q).get("said", "{s} ha raccontato qualcosa di sé"))
	var cosa := MemoryText.pretty(about_of(k))
	return template.format({"s": MemoryText.name_of(m.subject, names), "x": x_of(q, parts[1]), "cosa": cosa})


## Un abitante ha sentito in giro una risposta del giocatore: se la ricorda, e se a lui
## il giocatore aveva detto un'altra cosa gliene chiederà conto. Vero se lo ha colto
## in contraddizione. La chiama RumorExchange.tell.
static func on_heard(listener: NpcMind, heard: Memory, _now: float) -> bool:
	if heard.verb != VERB or heard.subject != AgentState.PLAYER_ID:
		return false
	var parts := String(heard.object).split("|", true, 1)
	if parts.size() < 2 or parts[1] == "":
		return false
	var k := StringName(parts[0])
	var story := listener.story
	story.heard[k] = parts[1]
	if not is_story(question_of(k)):
		return false
	if story.has_answer(k) and story.answer(k) != parts[1] and not story.doubts.has(k):
		story.doubts.append(k)
		listener.relationship_with(AgentState.PLAYER_ID).add_suspicion(CuriousTalk.DOUBT_SUSPICION)
		return true
	return false


## Le righe per F3: "motivo: zia (bugia)".
static func debug_lines(mind: NpcMind) -> PackedStringArray:
	var out := PackedStringArray()
	for k: StringName in mind.story.told:
		var row: Dictionary = mind.story.told[k]
		var a := String(row.get("a", ""))
		out.append("%s: %s%s" % [k, a if a != "" else "(non ha voluto dire)", " (bugia)" if bool(row.get("lie", false)) else ""])
	for k: StringName in mind.story.heard:
		if not mind.story.told.has(k):
			out.append("%s: %s (sentito)" % [k, mind.story.heard[k]])
	for k in mind.story.doubts:
		out.append("%s: versioni diverse, da chiarire" % k)
	return out
