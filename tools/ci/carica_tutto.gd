extends SceneTree
## Carica ogni script e ogni scena del progetto, come fa l'editor quando apri
## il progetto. Esce con 1 se qualcosa non si carica (errori di parse, classi o
## autoload mancanti). Uso:
##   godot --headless --path . --script res://tools/ci/carica_tutto.gd

const SKIP_DIRS: Array[String] = ["res://.godot", "res://.git"]

var _bad: Array[String] = []
var _count := 0


func _initialize() -> void:
	_scan("res://")
	if _bad.is_empty():
		print("Caricati %d script e scene senza errori" % _count)
		quit(0)
	else:
		for p in _bad:
			printerr("NON SI CARICA: ", p)
		print("%d file su %d non si caricano" % [_bad.size(), _count])
		quit(1)


func _scan(dir_path: String) -> void:
	if dir_path in SKIP_DIRS:
		return
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if sub.begins_with("."):
			continue
		_scan(dir_path.path_join(sub))
	for file in dir.get_files():
		var path := dir_path.path_join(file)
		if file.ends_with(".gd"):
			_check_script(path)
		elif file.ends_with(".tscn"):
			_check_scene(path)


func _check_script(path: String) -> void:
	_count += 1
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_bad.append(path)


func _check_scene(path: String) -> void:
	_count += 1
	var scene := ResourceLoader.load(path) as PackedScene
	if scene == null or not scene.can_instantiate():
		_bad.append(path)
