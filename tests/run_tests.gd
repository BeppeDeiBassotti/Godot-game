extends SceneTree
## Esegue tutti i test in res://tests/unit/ senza aprire nessuna scena.
## Uso:  godot --headless --script res://tests/run_tests.gd
## Un file solo: aggiungi in fondo  -- solo=test_offense  (anche un pezzo del nome).
## In parallelo: -- parte=1/4 (un file ogni quattro; le quattro parti insieme sono la prova intera).
## Esce con codice 0 se tutto passa, 1 altrimenti (utile per la CI).

const TEST_DIR := "res://tests/unit/"
const ErrorLog := preload("res://tests/error_log.gd")


func _init() -> void:
	var passed := 0
	var failed := 0
	# Un test interrotto da un errore di script non registra fallimenti: li conta
	# questo logger, e un test con errori nel log è fallito.
	var errors := ErrorLog.new()
	OS.add_logger(errors)
	var only := ""
	var part := PackedFloat64Array([1.0, 1.0])
	var index := 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("solo="):
			only = arg.trim_prefix("solo=")
		elif arg.begins_with("parte="):
			part = arg.trim_prefix("parte=").split_floats("/")
	var files := DirAccess.get_files_at(TEST_DIR)
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if only != "" and not file.contains(only):
			continue
		index += 1
		if part.size() == 2 and index % maxi(int(part[1]), 1) != int(part[0]) % maxi(int(part[1]), 1):
			continue
		var script: GDScript = load(TEST_DIR + file)
		# un file con un errore di sintassi si carica lo stesso, ma non si può istanziare
		if script == null or not script.can_instantiate():
			print("ERRORE  impossibile caricare ", file)
			failed += 1
			continue
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			errors.take()
			var t: TestCase = script.new()
			t.call(name)
			for e in errors.take():
				t.failures.append("errore durante il test: " + e)
			if t.failures.is_empty():
				passed += 1
				print("  ok    %s :: %s" % [file, name])
			else:
				failed += 1
				print("  FALLITO %s :: %s" % [file, name])
				for f in t.failures:
					print("        - ", f)
	OS.remove_logger(errors)
	print("\n%d test passati, %d falliti" % [passed, failed])
	quit(0 if failed == 0 and passed > 0 else 1)
