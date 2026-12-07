extends SceneTree
## Porta i testi di un abitante dai file .gd (tools/voci/<id>.gd, tools/voci/altre/<id>.gd,
## tools/argomenti/<id>.gd) ai file di dati che apre l'editor dei dialoghi
## (DialogueSources). Da lanciare una volta per abitante; poi nei .gd si tolgono le frasi
## e gli argomenti (i generatori leggono i dati e ignorerebbero comunque i .gd).
## Uso: godot --headless --path . --script res://tools/editor_dialoghi/converti.gd -- abitante=bill

const V := preload("res://tools/voci/_base.gd")


func _init() -> void:
	var npc := &""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("abitante="):
			npc = StringName(arg.substr(9))
	if npc == &"":
		push_error("manca abitante=<id>")
		quit(1)
		return
	var v: VoiceProfile = (load("res://tools/voci/%s.gd" % npc) as GDScript).call("voice")
	var lines := {}
	for l in v.book.lines:
		_add(lines, line_key(l), l.text)
	var extra := "res://tools/voci/altre/%s.gd" % npc
	if ResourceLoader.exists(extra):
		var more: Dictionary = (load(extra) as GDScript).call("lines")
		for key: String in more:
			for text: String in more[key]:
				_add(lines, key, text)
	var err := DialogueSources.save_lines(npc, lines)
	var n := 0
	for k: String in lines:
		n += (lines[k] as Array).size()
	print("%s: %d frasi in %d situazioni -> %s (%s)" % [npc, n, lines.size(), DialogueSources.voice_path(npc), error_string(err)])
	var topics_gd := "res://tools/argomenti/%s.gd" % npc
	if ResourceLoader.exists(topics_gd):
		var dicts: Array[Dictionary] = []
		for t: DialogueTopic in (load(topics_gd) as GDScript).call("topics"):
			dicts.append(DialogueSources.topic_to_dict(t))
		err = DialogueSources.save_topic_dicts(npc, dicts)
		print("%s: %d argomenti -> %s (%s)" % [npc, dicts.size(), DialogueSources.topic_path(npc), error_string(err)])
	quit(0)


static func _add(lines: Dictionary, key: String, text: String) -> void:
	if not lines.has(key):
		lines[key] = []
	(lines[key] as Array).append({"testo": text, "nota": ""})


## La chiave "situazione[:bisogno][@condizioni]" di una frase (il contrario di _base._line).
static func line_key(l: DialogueLine) -> String:
	var key := String(l.situation)
	if l.need_id != &"":
		key += ":" + String(l.need_id)
	if l.max_satisfaction <= 35.0:
		key += "@bassa"
	if l.min_satisfaction >= 70.0:
		key += "@alta"
	if l.min_affection >= 30.0:
		key += "@amico"
	if l.max_affection <= -15.0:
		key += "@nemico"
	match [l.from_hour, l.to_hour]:
		[21.0, 5.0]: key += "@notte"
		[5.0, 12.0]: key += "@mattina"
		[17.0, 23.0]: key += "@sera"
	if l.role != &"":
		key += "@" + String(l.role)
	if l.about_id != &"":
		key += "@su=" + String(l.about_id) + ("+" if l.min_about_affection >= 15.0 else ("-" if l.max_about_affection <= 0.0 else ""))
	return key
