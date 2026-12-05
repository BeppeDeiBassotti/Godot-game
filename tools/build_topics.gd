extends SceneTree
## Genera gli argomenti dei dialoghi: un file per abitante in tools/argomenti/<abitante>.gd
## diventa data/dialogue/argomenti/<abitante>.tres (un TopicBook). I file che cominciano
## con "_" sono aiutanti. Controlla che gli id siano unici, che i seguiti abbiano un padre
## e che i segreti nominati esistano. Uso:
##   godot --headless --path . --script res://tools/build_topics.gd

const SOURCES := "res://tools/argomenti"
const OUT := "res://data/dialogue/argomenti"


func _init() -> void:
	var failed := false
	var count := 0
	var catalog := SecretCatalog.load_dir(SecretCatalog.DIR)
	for file in DirAccess.get_files_at(SOURCES):
		if not file.ends_with(".gd") or file.begins_with("_"):
			continue
		var npc := file.trim_suffix(".gd")
		var script: GDScript = load("%s/%s" % [SOURCES, file])
		var book := TopicBook.new()
		book.topics.assign(script.call("topics"))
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
