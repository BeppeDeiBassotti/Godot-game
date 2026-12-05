extends SceneTree
## Genera i segreti (scheda 18): un file per abitante in tools/segreti/<abitante>.gd
## diventa data/segreti/<abitante>.tres (una SecretSheet). I file che cominciano con
## "_" sono aiutanti. Uso:  godot --headless --path . --script res://tools/build_secrets.gd

const SOURCES := "res://tools/segreti"


func _init() -> void:
	var failed := false
	var written: Array[String] = []
	for file in DirAccess.get_files_at(SOURCES):
		if not file.ends_with(".gd") or file.begins_with("_"):
			continue
		var owner := file.trim_suffix(".gd")
		var script: GDScript = load("%s/%s" % [SOURCES, file])
		var sheet := SecretSheet.new()
		sheet.owner_id = StringName(owner)
		sheet.secrets.assign(script.call("secrets"))
		for s in sheet.secrets:
			if s.owner_id != sheet.owner_id:
				push_error("%s: il segreto %s ha un altro padrone (%s)" % [file, s.id, s.owner_id])
				failed = true
		var err := ResourceSaver.save(sheet, "%s/%s.tres" % [SecretCatalog.DIR, owner])
		if err != OK:
			push_error("Non riesco a scrivere i segreti di %s (%d)" % [owner, err])
			failed = true
		written.append("%s.tres" % owner)
	# un abitante che non ha più il suo file non deve lasciare segreti vecchi in giro
	for old in DirAccess.get_files_at(SecretCatalog.DIR):
		if old.ends_with(".tres") and not written.has(old):
			DirAccess.remove_absolute("%s/%s" % [SecretCatalog.DIR, old])
	print("Segreti scritti: %d abitanti" % written.size())
	quit(1 if failed else 0)
