extends SceneTree
## Genera gli argomenti dei dialoghi: un file per abitante in tools/argomenti/<abitante>.gd
## diventa data/dialogue/argomenti/<abitante>.tres (un TopicBook). I file che cominciano
## con "_" sono aiutanti. Controlla che gli id siano unici, che i seguiti abbiano un padre
## e che i segreti nominati esistano. Chi ha gli argomenti come dati
## (tools/argomenti/testi/<abitante>.json, editor dei dialoghi) li prende da lì. Uso:
##   godot --headless --path . --script res://tools/build_topics.gd

const SOURCES := "res://tools/argomenti"
const OUT := "res://data/dialogue/argomenti"


func _init() -> void:
	var failed := false
	var count := 0
	var catalog := SecretCatalog.load_dir(SecretCatalog.DIR)
	var npcs: Array[String] = []
	for file in DirAccess.get_files_at(SOURCES):
		if file.ends_with(".gd") and not file.begins_with("_"):
			npcs.append(file.trim_suffix(".gd"))
	for id in DialogueSources.editable_npcs():
		if FileAccess.file_exists(DialogueSources.topic_path(id)) and not npcs.has(String(id)):
			npcs.append(String(id))
	for npc in npcs:
		var book := TopicBook.new()
		if FileAccess.file_exists(DialogueSources.topic_path(StringName(npc))):
			# testi come dati (editor dei dialoghi)
			book.topics.assign(DialogueSources.load_topics(StringName(npc)))
		else:
			book.topics.assign((load("%s/%s.gd" % [SOURCES, npc]) as GDScript).call("topics"))
		var ids := {}
		for t in book.topics:
			if ids.has(t.id):
				push_error("%s: argomento doppio %s" % [npc, t.id])
				failed = true
			ids[t.id] = true
		for t in book.topics:
			if t.parent_id != &"" and not ids.has(t.parent_id):
				push_error("%s: %s segue %s, che non c'è" % [npc, t.id, t.parent_id])
				failed = true
			if t.secret_id != &"" and catalog.find(t.secret_id) == null:
				push_error("%s: %s nomina il segreto %s, che non c'è" % [npc, t.id, t.secret_id])
				failed = true
			for c in t.requires_any_clue:
				if not catalog.clues.has(c):
					push_error("%s: %s aspetta l'indizio %s, che non c'è" % [npc, t.id, c])
					failed = true
		var err := ResourceSaver.save(book, "%s/%s.tres" % [OUT, npc])
		if err != OK:
			push_error("Non riesco a scrivere gli argomenti di %s (%d)" % [npc, err])
			failed = true
		count += book.topics.size()
	print("Argomenti scritti: %d" % count)
	quit(1 if failed else 0)
