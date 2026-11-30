extends Logger
## Conta gli errori che Godot scrive mentre gira un test (errori di script come
## "Invalid access", push_error, errori del motore). Un test che si interrompe a
## metà per un errore di script non lascia fallimenti in TestCase.failures: senza
## questo contatore il runner lo darebbe per passato. Lo usa tests/run_tests.gd.

var _mutex := Mutex.new()
var _errors: Array[String] = []


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var text := rationale if rationale != "" else code
	_mutex.lock()
	_errors.append("%s (%s:%d, %s)" % [text, file.get_file(), line, function])
	_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass


## Restituisce gli errori raccolti finora e svuota l'elenco.
func take() -> Array[String]:
	_mutex.lock()
	var out := _errors.duplicate()
	_errors.clear()
	_mutex.unlock()
	return out
