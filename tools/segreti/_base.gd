extends RefCounted
## Aiutanti per scrivere i segreti di un abitante (scheda 18). Un file per abitante in
## questa cartella: `static func secrets() -> Array[Secret]`. Poi
## `godot --headless --path . --script res://tools/build_secrets.gd` scrive data/segreti/.
##
## Un segreto finito:
##   S.secret(&"id", &"padrone", {
##       "title": "…", "vague_title": "…", "kind": Secret.Kind.SMALL,
##       "description": "…", "fact_verb": &"odd_habit", "fact_object": &"…",
##       "told_as": "…", "vague_as": ["…"], "involved": [&"…"], "known_by": [&"…"],
##       "stake": 60.0, "cover": "…", "aftermath": [&"…"],
##   }, [S.item(&"id_indizio", &"id_oggetto", 40.0, "riga del taccuino", true), …])
## Una bozza (ancora senza fatto e senza strade complete): S.draft(…).


## Campi che si possono scrivere nel dizionario di `secret()`.
const FIELDS: Array[String] = ["title", "vague_title", "kind", "description", "fact_verb", "fact_object",
	"fact_place", "told_as", "stake", "cover", "draft"]
const LISTS: Array[String] = ["vague_as", "involved", "known_by", "aftermath"]


static func secret(id: StringName, owner: StringName, fields: Dictionary, clues: Array = []) -> Secret:
	var s := Secret.new()
	s.id = id
	s.owner_id = owner
	for key: String in fields:
		if FIELDS.has(key):
			s.set(key, fields[key])
		elif LISTS.has(key):
			(s.get(key) as Array).assign(fields[key])
		else:
			push_error("Segreto %s: campo sconosciuto '%s'" % [id, key])
	for c: Clue in clues:
		c.secret_id = id
		s.clues.append(c)
	return s


## Una bozza: titolo, storia e gli oggetti che sono indizi.
static func draft(id: StringName, owner: StringName, title: String, vague_title: String, text: String, clues: Array = []) -> Secret:
	return secret(id, owner, {"title": title, "vague_title": vague_title, "description": text, "draft": true}, clues)


static func clue(kind: Clue.Kind, id: StringName, ref: StringName, strength: float, note: String, proof: bool = false, extra: Dictionary = {}) -> Clue:
	var c := Clue.new()
	c.id = id
	c.kind = kind
	c.ref = ref
	c.strength = strength
	c.note = note
	c.proof = proof
	c.place = extra.get("place", &"")
	c.hours = extra.get("hours", Vector2.ZERO)
	c.needs.assign(extra.get("needs", []))
	return c


## Un oggetto trovato o letto (ref = id dell'oggetto in data/items/).
static func item(id: StringName, item_id: StringName, strength: float, note: String, proof: bool = false, extra: Dictionary = {}) -> Clue:
	return clue(Clue.Kind.ITEM, id, item_id, strength, note, proof, extra)


## Una cosa guardata da vicino in un posto.
static func place(id: StringName, thing: StringName, where: StringName, strength: float, note: String, extra: Dictionary = {}) -> Clue:
	return clue(Clue.Kind.PLACE, id, thing, strength, note, false, extra.merged({"place": where}))


## Una cosa guardata da vicino che non lascia dubbi (un documento letto, una cosa che
## c'è e non dovrebbe esserci): è una prova anche senza portarla via.
static func evidence(id: StringName, thing: StringName, where: StringName, strength: float, note: String, extra: Dictionary = {}) -> Clue:
	return clue(Clue.Kind.PLACE, id, thing, strength, note, true, extra.merged({"place": where}))


## Il padrone visto fare una cosa (ref = id dell'azione).
static func witnessed(id: StringName, action: StringName, where: StringName, strength: float, note: String, extra: Dictionary = {}) -> Clue:
	return clue(Clue.Kind.WITNESSED, id, action, strength, note, false, extra.merged({"place": where}))


## Un discorso origliato (ref = situazione della chiacchiera).
static func overheard(id: StringName, situation: StringName, strength: float, note: String, extra: Dictionary = {}) -> Clue:
	return clue(Clue.Kind.OVERHEARD, id, situation, strength, note, false, extra)


## Una risposta del padrone (ref = id dell'argomento).
static func told(id: StringName, topic: StringName, strength: float, note: String, extra: Dictionary = {}) -> Clue:
	return clue(Clue.Kind.TOLD, id, topic, strength, note, false, extra)


## Un altro abitante che racconta (ref = id di chi parla).
static func testimony(id: StringName, who: StringName, strength: float, note: String, extra: Dictionary = {}) -> Clue:
	return clue(Clue.Kind.TESTIMONY, id, who, strength, note, false, extra)
