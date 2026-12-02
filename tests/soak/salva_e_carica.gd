extends SceneTree
## Prova del salvataggio sulla scena vera: fa girare il paese per un po', salva,
## ricarica e controlla che lo stato ricaricato sia identico a quello salvato,
## poi lascia girare ancora qualche secondo (gli errori di script li cerca lo script
## che la lancia, tools/ci/prova_salvataggio.sh).
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/salva_e_carica.gd

const SLOT := "prova_ci"
const WARMUP_FRAMES := 600   # 20 secondi a 30 fps, a velocità x20 = qualche ora di gioco
const AFTER_FRAMES := 300

var _frame := 0
var _phase := 0
var _saved_text := ""
var _ok := true


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_frame += 1
	var save: Node = root.get_node("SaveSystem")
	var clock: Node = root.get_node("GameClock")
	match _phase:
		0:
			if _frame == 30:
				clock.set("speed", 20.0)
			if _frame >= WARMUP_FRAMES:
				_phase = 1
				if not save.call("save_game", SLOT):
					_fail("save_game() ha rifiutato di salvare")
				else:
					_saved_text = _sections_text(save.call("_read", SLOT))
					print("Salvato: ", FileAccess.get_file_as_string(save.call("path_for", SLOT)).length(), " caratteri")
					save.connect("loaded", _on_loaded, CONNECT_ONE_SHOT)
					save.call("load_game", SLOT)
		2:
			if _frame >= AFTER_FRAMES:
				print("=== Salva e carica: ", "OK" if _ok else "FALLITO")
				if OS.get_environment("TIENI_SALVATAGGIO") == "":
					DirAccess.remove_absolute(save.call("path_for", SLOT))
				DirAccess.remove_absolute(save.call("path_for", SLOT) + ".bak")
				quit(0 if _ok else 1)
	return false


func _on_loaded(_slot: String) -> void:
	var save: Node = root.get_node("SaveSystem")
	var registry: RefCounted = save.get("registry")
	var again := _sections_text(JSON.parse_string(JSON.stringify(registry.call("collect", {}))))
	if again != _saved_text:
		_fail("lo stato ricaricato è diverso da quello salvato")
		_print_diff(JSON.parse_string(_saved_text), JSON.parse_string(again))
	else:
		print("Ricaricato: stato identico")
	_frame = 0
	_phase = 2


## Le sezioni come testo. Senza i fatti "oggetto_*" del giocatore: dopo il caricamento
## impara di nuovo le cose che ha in tasca (Player._learn_items), cosa giusta ma che
## all'avvio vero non succede per gli oggetti di partenza.
func _sections_text(data: Variant) -> String:
	if not data is Dictionary:
		return ""
	var sections: Dictionary = (data as Dictionary).get("sections", {})
	var facts: Dictionary = sections.get("mondo", {}).get("player_knowledge", {}).get("facts", {})
	for k: String in facts.keys():
		if k.begins_with("oggetto_"):
			facts.erase(k)
	return JSON.stringify(sections)


func _print_diff(a: Variant, b: Variant, path := "") -> void:
	if a is Dictionary and b is Dictionary:
		for k: Variant in a:
			if not (b as Dictionary).has(k):
				print("  manca dopo: ", path, "/", k)
			elif JSON.stringify(a[k]) != JSON.stringify(b[k]):
				_print_diff(a[k], b[k], path + "/" + str(k))
		for k: Variant in b:
			if not (a as Dictionary).has(k):
				print("  in più dopo: ", path, "/", k)
	elif a is Array and b is Array and (a as Array).size() == (b as Array).size():
		for i in (a as Array).size():
			if JSON.stringify(a[i]) != JSON.stringify(b[i]):
				_print_diff(a[i], b[i], path + "/" + str(i))
	else:
		print("  diverso: ", path, "\n    prima: ", JSON.stringify(a).left(300), "\n    dopo:  ", JSON.stringify(b).left(300))


func _fail(msg: String) -> void:
	_ok = false
	print("::error::", msg)
