class_name TalkFact
extends RefCounted
## Un "fatto di conversazione": una cosa vera del mondo che un abitante potrebbe dire
## adesso (ha un impegno tra poco, c'è nebbia, stanotte ha suonato la campana, hai un'arma
## in mano). Li raccoglie WorldTalk dalla simulazione; qui non c'è testo: `situation` è la
## situazione di frasario e `values` i segnaposto, le parole le sceglie il frasario
## (PlayerTalk.say). Vedi docs/schede/11_dialoghi.md.

## Il genere: &"arma", &"evento", &"ricordo", &"impegno", &"meteo", &"notte".
var kind: StringName = &""
## Quanto preme dirlo (0..100): l'abitante apre con il più importante.
var importance: float = 0.0
## Situazione di frasario (facoltativa: c'è una battuta di ripiego in WorldTalk.LINES).
var situation: StringName = &""
## Segnaposto per la battuta ({arma}, {ora}, {impegno}, {voce}, {motivo}).
var values: Dictionary = {}
## Chiave per non ridirlo: lo stesso fatto si dice al giocatore una volta al giorno.
var key: String = ""
## Il ricordo da cui viene, se è una voce che il giocatore impara sentendola.
var memory: Memory


static func make(p_kind: StringName, p_importance: float, p_situation: StringName, p_key: String, p_values: Dictionary = {}) -> TalkFact:
	var f := TalkFact.new()
	f.kind = p_kind
	f.importance = p_importance
	f.situation = p_situation
	f.key = p_key
	f.values = p_values
	return f


## Per F3: "evento 42".
func describe() -> String:
	return "%s %.0f" % [situation if situation != &"" else kind, importance]


func to_dict() -> Dictionary:
	return {"kind": String(kind), "importance": importance, "situation": String(situation), "key": key, "values": values.duplicate()}


static func from_dict(d: Dictionary) -> TalkFact:
	return make(StringName(d.get("kind", "")), float(d.get("importance", 0.0)), StringName(d.get("situation", "")), String(d.get("key", "")), (d.get("values", {}) as Dictionary).duplicate())
