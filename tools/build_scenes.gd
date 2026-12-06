extends SceneTree
## Scrive le scene scritte a mano in data/dialogue/scene/<id>.tres (TalkScene, scheda 19).
## Uso:  godot --headless --path . --script res://tools/build_scenes.gd
##
## Le scene si scrivono in tools/scene/<abitante>.gd, un file per abitante, con una
## funzione `static func scenes() -> Array[TalkScene]`. Come si scrive una scena è
## spiegato in docs/schede/19_copertura_e_scene.md, sezione 6, con un esempio intero.
## Una scena con un errore (SceneCheck) non viene salvata e lo script esce con 1.

const SOURCES := "res://tools/scene"
const OUT := "res://data/dialogue/scene"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var npcs: Array[StringName] = []
	for file in DirAccess.get_files_at("res://data/npcs"):
		if file.ends_with(".tres"):
			npcs.append(StringName(file.get_basename()))
	var bad := 0
	var written := {}
	for file in DirAccess.get_files_at(SOURCES):
		if not file.ends_with(".gd"):
			continue
		var script: GDScript = load("%s/%s" % [SOURCES, file]) as GDScript
		if script == null or not _has_scenes(script):
			print("%s: manca `static func scenes() -> Array[TalkScene]`" % file)
			bad += 1
			continue
		var scenes: Array = script.call(&"scenes")
		for s: TalkScene in scenes:
			var problems := SceneCheck.problems(s, npcs)
			if written.has(s.id):
				problems.append("c'è già una scena con questo id in %s" % written[s.id])
			if not problems.is_empty():
				bad += 1
				print("%s, scena '%s': NON SALVATA" % [file, s.id])
				for p in problems:
					print("    - %s" % p)
				continue
			written[s.id] = file
			var err := ResourceSaver.save(s, "%s/%s.tres" % [OUT, s.id])
			var m := SceneCheck.measure(s)
			print("%s: %s, %d momenti, %d righe, %d prove, %d finali, %s" % [s.npc_id, s.id, m["beats"], m["choices"], m["checks"], m["endings"], "ok" if err == OK else "ERRORE %d" % err])
			if err != OK:
				bad += 1
	# una scena tolta dai sorgenti non deve restare nei dati
	for file in DirAccess.get_files_at(OUT):
		if file.ends_with(".tres") and not written.has(StringName(file.get_basename())):
			DirAccess.remove_absolute("%s/%s" % [OUT, file])
			print("tolta %s (non è più nei sorgenti)" % file)
	print("%d scene scritte, %d con errori." % [written.size(), bad])
	quit(1 if bad > 0 else 0)


func _has_scenes(script: GDScript) -> bool:
	for m in script.get_script_method_list():
		if m["name"] == "scenes":
			return true
	return false
