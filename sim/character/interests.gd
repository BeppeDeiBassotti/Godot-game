class_name Interests
extends RefCounted
## I temi di cui si può chiacchierare con un abitante, e i giochi (logica pura).
## Ogni abitante ne ha due o tre che gli piacciono (tra cui un gioco preferito) e uno
## che detesta: stanno nei suoi gusti (Personality.likes / dislikes) con questi stessi
## id, scritti in tools/build_npcs.gd. Un tema nuovo = una riga in TOPICS (e, se è un
## gioco, il suo oggetto in tools/modelli/genera_oggetti.py con il tag del tema).
## I giochi non si giocano davvero: esistono come argomento e come oggetto da trovare,
## comprare e regalare. Vedi docs/sistemi/rapporti.md, "Affetto e argomenti preferiti".
##
## Confidenza (progressione): i temi personali si aprono solo quando l'abitante si fida
## un po' del giocatore (LineGrammar.rapport() da `rapport` in su).

const TOPICS := {
	&"carte": {"row": "…di carte: briscola, scopa, tresette", "label": "le carte", "game": true, "item": &"mazzo_carte"},
	&"scacchi": {"row": "…di scacchi", "label": "gli scacchi", "game": true, "item": &"scacchiera"},
	&"dama": {"row": "…di dama", "label": "la dama", "game": true, "item": &"dama"},
	&"bocce": {"row": "…di bocce", "label": "le bocce", "game": true, "item": &"bocce"},
	&"tombola": {"row": "…di tombola", "label": "la tombola", "game": true, "item": &"tombola"},
	&"funghi": {"row": "…di funghi", "label": "i funghi"},
	&"cucina": {"row": "…di cucina e di ricette", "label": "la cucina"},
	&"bestie": {"row": "…di bestie", "label": "le bestie"},
	&"montagna": {"row": "…di montagna e di sentieri", "label": "la montagna"},
	&"libri": {"row": "…di libri", "label": "i libri"},
	&"fotografia": {"row": "…di fotografia", "label": "la fotografia"},
	&"vino": {"row": "…di vino", "label": "il vino", "rapport": 10.0},
	&"vecchi_tempi": {"row": "…dei vecchi tempi", "label": "i vecchi tempi", "rapport": 20.0},
}
## Righe al massimo nell'elenco dei temi (più "Indietro").
const MAX_ROWS := 8


static func is_topic(id: StringName) -> bool:
	return TOPICS.has(id)


static func label(id: StringName) -> String:
	return String((TOPICS.get(id, {}) as Dictionary).get("label", String(id)))


static func row(id: StringName) -> String:
	return String((TOPICS.get(id, {}) as Dictionary).get("row", "…di %s" % label(id)))


static func is_game(id: StringName) -> bool:
	return bool((TOPICS.get(id, {}) as Dictionary).get("game", false))


## La confidenza che serve per parlarne.
static func min_rapport(id: StringName) -> float:
	return float((TOPICS.get(id, {}) as Dictionary).get("rapport", -100.0))


## +1 se gli piace, -1 se lo detesta, 0 se gli è indifferente.
static func taste(mind: NpcMind, id: StringName) -> int:
	return mind.personality.taste([id])


## I temi che gli piacciono, nell'ordine del catalogo.
static func favourites(mind: NpcMind) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in TOPICS:
		if taste(mind, id) > 0:
			out.append(id)
	return out


## Il suo gioco preferito, o &"" se non ne ha.
static func favourite_game(mind: NpcMind) -> StringName:
	for id in favourites(mind):
		if is_game(id):
			return id
	return &""


## Il tema a cui appartiene un oggetto (il mazzo di carte -> carte), o &"".
static func topic_of_item(item_id: StringName) -> StringName:
	for id: StringName in TOPICS:
		if StringName((TOPICS[id] as Dictionary).get("item", &"")) == item_id:
			return id
	return &""
