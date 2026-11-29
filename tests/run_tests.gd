extends SceneTree
## Esegue tutti i test in res://tests/unit/ senza aprire nessuna scena.
## Uso:  godot --headless --script res://tests/run_tests.gd
## Esce con codice 0 se tutto passa, 1 altrimenti (utile per la CI).

const TEST_DIR := "res://tests/unit/"


func _init() -> void:
	var passed := 0
	var failed := 0
	var files := DirAccess.get_files_at(TEST_DIR)
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load(TEST_DIR + file)
		if script == null:
			print("ERRORE  impossibile caricare ", file)
			failed += 1
			continue
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			var t: TestCase = script.new()
			t.call(name)
			if t.failures.is_empty():
				passed += 1
				print("  ok    %s :: %s" % [file, name])
			else:
				failed += 1
				print("  FALLITO %s :: %s" % [file, name])
				for f in t.failures:
					print("        - ", f)
	print("\n%d test passati, %d falliti" % [passed, failed])
	quit(0 if failed == 0 and passed > 0 else 1)
