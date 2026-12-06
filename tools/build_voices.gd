extends SceneTree
## Genera le voci degli abitanti: un file per abitante in tools/voci/<abitante>.gd
## (`static func voice() -> VoiceProfile`) diventa data/dialogue/voci/<abitante>.tres.
## I file che cominciano con "_" sono aiutanti (sintassi delle chiavi in tools/voci/_base.gd).
## Uso:  godot --headless --path . --script res://tools/build_voices.gd
## Si possono ritoccare nell'editor; rilanciare questo script li riscrive.

const SOURCES := "res://tools/voci"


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
		var err := ResourceSaver.save(v, VoiceProfile.DIR % v.npc_id)
		print("%s: %d frasi, %s" % [v.npc_id, v.book.lines.size(), "ok" if err == OK else "ERRORE %d" % err])
		failed = failed or err != OK
	quit(1 if failed else 0)
