extends RefCounted
## Aiutanti per scrivere gli argomenti di un abitante (DialogueTopic). Un file per
## abitante in questa cartella: `static func topics() -> Array[DialogueTopic]`. Poi
## `godot --headless --path . --script res://tools/build_topics.gd` scrive
## data/dialogue/argomenti/<abitante>.tres.
##
## La storia viene da docs/storia/segreti.md (approvata dall'utente il 05/12/2026): chi
## ha un segreto non lo dice chiaro. In superficie la vita di tutti i giorni, a chi gli
## sta simpatico un accenno (che per il giocatore è un indizio), la verità solo ai segreti
## piccoli e con tanta intesa, e al posto della verità spesso la copertura (`lie`).
## La miniera di notte non si confessa mai in un argomento: si scopre seguendo, guardando
## e mettendo insieme (scheda 18).
##
## Un argomento:
##   T.topic(&"id", "domanda", {
##       "answer_surface": "…", "answer_half": "…", "min_rapport_half": 25.0,
##       "answer_truth": "…", "min_rapport_truth": 60.0, "lie": "…",
##       "teaches_half": [&"fatto"], "secret_id": &"segreto", "sensitivity": 8.0, …
##   })
## Le chiavi sono i nomi dei campi di DialogueTopic. Abbreviazioni: "parent" =
## parent_id, "requires" = requires_knowledge, "clues" = requires_any_clue.

const ALIASES := {"parent": "parent_id", "requires": "requires_knowledge", "clues": "requires_any_clue"}


static func topic(id: StringName, question: String, fields: Dictionary = {}) -> DialogueTopic:
	var t := DialogueTopic.new()
	t.id = id
	t.question = question
	for raw: String in fields:
		var key: String = ALIASES.get(raw, raw)
		var value: Variant = fields[raw]
		if not key in t:
			push_error("Argomento %s: campo sconosciuto '%s'" % [id, raw])
			continue
		var current: Variant = t.get(key)
		if current is Array:
			(current as Array).assign(value)
		else:
			t.set(key, value)
	return t
