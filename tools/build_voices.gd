extends SceneTree
## Genera le voci degli abitanti: un file per abitante in tools/voci/<abitante>.gd
## (`static func voice() -> VoiceProfile`) diventa data/dialogue/voci/<abitante>.tres.
## I file che cominciano con "_" sono aiutanti (sintassi delle chiavi in tools/voci/_base.gd).
## Le battute in più di un abitante stanno in tools/voci/altre/<abitante>.gd
## (`static func lines() -> Dictionary`, stesse chiavi): si aggiungono al suo frasario.
## Stanno in un file a parte perché il file principale lo toccano anche altri lavori.
## Se un abitante ha i testi come dati (tools/voci/testi/<abitante>.json, li scrive l'editor
## dei dialoghi, scheda "Dialoghi" di Godot) le frasi vengono da lì (DialogueSources).
## Uso:  godot --headless --path . --script res://tools/build_voices.gd
## Si possono ritoccare nell'editor; rilanciare questo script li riscrive.

const V := preload("res://tools/voci/_base.gd")
const SOURCES := "res://tools/voci"
const EXTRA := "res://tools/voci/altre/%s.gd"
## Le battute degli stati d'animo (paura, fretta, scosso, giù di morale, rancore): un
## file per abitante, a parte per lo stesso motivo.
const MOODS := "res://tools/voci/stati/%s.gd"
## Le battute delle reazioni (controlli, modi, bestie, risse, allarme, porte, banco): un
## file per abitante, a parte per lo stesso motivo.
const REACTIONS := "res://tools/voci/reazioni/%s.gd"
## Le battute in più per gli incontri tra abitanti (saluti, congedi, il tempo): un file
## per abitante, a parte per lo stesso motivo.
const MEETINGS := "res://tools/voci/incontri/%s.gd"
## Le battute sui ricordi lunghi e su ognuno dei suoi segreti (ricatti, denunce): un file
## per abitante, a parte per lo stesso motivo.
const MEMORIES := "res://tools/voci/ricordi/%s.gd"
## Le battute dell'indole (desideri, paure, regali che toccano nel vivo, il grido del
## panico): un file per abitante, a parte per lo stesso motivo.
const NATURE := "res://tools/voci/indole/%s.gd"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/dialogue/voci")
	var files := Array(DirAccess.get_files_at(SOURCES))
	files.sort()
	var failed := false
	for file: String in files:
		if not file.ends_with(".gd") or file.begins_with("_"):
			continue
		var script: GDScript = load("%s/%s" % [SOURCES, file])
		var v: VoiceProfile = script.call("voice")
		if v.npc_id != StringName(file.trim_suffix(".gd")):
			push_error("%s: l'id della voce è %s" % [file, v.npc_id])
			failed = true
		var extra := EXTRA % v.npc_id
		if FileAccess.file_exists(DialogueSources.voice_path(v.npc_id)):
			# testi come dati (editor dei dialoghi): valgono loro, non le frasi nei .gd
			v.book = V.book(v.npc_id, DialogueSources.plain_lines(DialogueSources.load_lines(v.npc_id)))
		elif ResourceLoader.exists(extra):
			var more: Dictionary = (load(extra) as GDScript).call("lines")
			v.book.lines.append_array(V.book(v.npc_id, more).lines)
		var moods := MOODS % v.npc_id
		if ResourceLoader.exists(moods) and not FileAccess.file_exists(DialogueSources.voice_path(v.npc_id)):
			var dark: Dictionary = (load(moods) as GDScript).call("lines")
			v.book.lines.append_array(V.book(v.npc_id, dark).lines)
		var reactions := REACTIONS % v.npc_id
		if ResourceLoader.exists(reactions) and not FileAccess.file_exists(DialogueSources.voice_path(v.npc_id)):
			var more_lines: Dictionary = (load(reactions) as GDScript).call("lines")
			v.book.lines.append_array(V.book(v.npc_id, more_lines).lines)
		var meetings := MEETINGS % v.npc_id
		if ResourceLoader.exists(meetings) and not FileAccess.file_exists(DialogueSources.voice_path(v.npc_id)):
			var met: Dictionary = (load(meetings) as GDScript).call("lines")
			v.book.lines.append_array(V.book(v.npc_id, met).lines)
		var memories := MEMORIES % v.npc_id
		if ResourceLoader.exists(memories) and not FileAccess.file_exists(DialogueSources.voice_path(v.npc_id)):
			var remembered: Dictionary = (load(memories) as GDScript).call("lines")
			v.book.lines.append_array(V.book(v.npc_id, remembered).lines)
		var nature := NATURE % v.npc_id
		if ResourceLoader.exists(nature) and not FileAccess.file_exists(DialogueSources.voice_path(v.npc_id)):
			var inner: Dictionary = (load(nature) as GDScript).call("lines")
			v.book.lines.append_array(V.book(v.npc_id, inner).lines)
		var err := ResourceSaver.save(v, VoiceProfile.DIR % v.npc_id)
		print("%s: %d frasi, %s" % [v.npc_id, v.book.lines.size(), "ok" if err == OK else "ERRORE %d" % err])
		failed = failed or err != OK
	quit(1 if failed else 0)
