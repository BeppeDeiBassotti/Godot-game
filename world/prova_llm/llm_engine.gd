class_name LlmEngine
extends Node
## Il motore del modello dentro il gioco (prova della voce): la prima volta scarica
## llama.cpp (il server, versione Vulkan: va su schede NVIDIA, AMD e Intel) e il
## modello Gemma 4 E2B nella cartella dei dati del gioco (user://llm/), poi accende
## il server sulla porta 8080 e lo spegne quando si esce. Il giocatore non installa
## niente. Le volte dopo trova tutto già scaricato e lo accende soltanto.
##
## Solo Windows, per ora: è il PC dell'utente. Le versioni sono fisse e ogni file
## scaricato si controlla con la sua impronta SHA-256 prima di usarlo.

signal progress(text: String, fraction: float)
signal ready_to_talk
signal failed(text: String)

const PORT := 8080
const DIR := "user://llm"
const ENGINE_DIR := "user://llm/motore"
const MODEL_DIR := "user://llm/modelli"
## Quanto aspettare che il server abbia caricato il modello.
const START_TIMEOUT := 180.0

## Il motore: una versione fissa di llama.cpp dal repository ufficiale (ggml-org,
## licenza MIT), con la sua impronta SHA-256 come la pubblica GitHub. Se il file
## scaricato ha un'impronta diversa si butta e non si accende niente.
## Per cambiare versione: nuovo indirizzo + impronta (campo "digest" dell'asset).
const ENGINE_TAG := "b12814"
const ENGINE_URL := "https://github.com/ggml-org/llama.cpp/releases/download/b12814/llama-b12814-bin-win-vulkan-x64.zip"
const ENGINE_SHA256 := "0611e4e4c9d5fccd1a4a58efde59062dc3859458b15e851b577589cb02e20dc8"
## Il modello: Gemma 4 E2B di Google (licenza Apache 2.0) nella versione Q4_K_M
## pubblicata da Unsloth su Hugging Face, a una revisione fissa del repository, con
## l'impronta SHA-256 del file (campo lfs.oid dell'elenco dei file).
const MODEL_FILE := "gemma-4-E2B-it-Q4_K_M.gguf"
const MODEL_URL := "https://huggingface.co/unsloth/gemma-4-E2B-it-GGUF/resolve/0314792d7f1f7e229411f620751375812bb9faf2/gemma-4-E2B-it-Q4_K_M.gguf"
const MODEL_SHA256 := "740185b21d22ceb83a11c3aa62ad5842ef32c70f6096d756bbee85a1e4ec34b8"
## Il segno lasciato accanto a un file già controllato, per non ricontrollarlo a ogni avvio.
const VERIFIED_SUFFIX := ".verificato"

## Si possono cambiare per le prove (un server finto al posto di GitHub e Hugging Face).
var engine_url := ENGINE_URL
var engine_sha256 := ENGINE_SHA256
var model_url := MODEL_URL
var model_sha256 := MODEL_SHA256

var busy := false
var _pid := -1


## Vero se motore e modello sono già sul disco e controllati.
func is_installed() -> bool:
	return _engine_ok() and _model_path() != ""


## Vero se il server che abbiamo acceso è ancora vivo.
func is_running() -> bool:
	return _pid > 0 and OS.is_process_running(_pid)


## Scarica quello che manca, poi accende il server e aspetta che risponda.
func install_and_start() -> void:
	if busy:
		return
	busy = true
	var ok := await _install()
	if ok:
		ok = await _start()
	busy = false
	if ok:
		ready_to_talk.emit()


func stop() -> void:
	if _pid > 0:
		OS.kill(_pid)
	_pid = -1


func _exit_tree() -> void:
	stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		stop()


# --- scaricare e controllare ---------------------------------------------------------

func _install() -> bool:
	if OS.get_name() != "Windows" and engine_url == ENGINE_URL:
		failed.emit("Per ora il motore dentro il gioco c'è solo per Windows.")
		return false
	DirAccess.make_dir_recursive_absolute(ENGINE_DIR)
	DirAccess.make_dir_recursive_absolute(MODEL_DIR)
	if not _engine_ok():
		# un motore senza il segno (scaricato prima dei controlli) si riscarica: è piccolo
		_remove_tree(ProjectSettings.globalize_path(ENGINE_DIR))
		DirAccess.make_dir_recursive_absolute(ENGINE_DIR)
		var zip := DIR + "/motore.zip"
		if not await _download(engine_url, zip, "Scarico il motore"):
			return false
		if not await _verify(zip, engine_sha256, "il motore"):
			return false
		progress.emit("Estraggo il motore…", 1.0)
		if not _unzip(zip, ENGINE_DIR):
			failed.emit("Non riesco a estrarre il motore.")
			return false
		DirAccess.remove_absolute(ProjectSettings.globalize_path(zip))
		if _find_server_exe() == "":
			failed.emit("Il motore scaricato non contiene llama-server.")
			return false
		_write_mark(ENGINE_DIR + "/" + ENGINE_TAG + VERIFIED_SUFFIX, engine_sha256)
	var model := MODEL_DIR + "/" + MODEL_FILE
	if _model_path() == "":
		if FileAccess.file_exists(model):
			# scaricato prima dei controlli: lo si controlla adesso, una volta sola
			if not await _verify(model, model_sha256, "il modello già scaricato", false):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(model))
		if not FileAccess.file_exists(model):
			var part := model + ".part"
			if not await _download(model_url, part, "Scarico il modello (circa 3 GB, una volta sola)"):
				return false
			if not await _verify(part, model_sha256, "il modello"):
				return false
			DirAccess.rename_absolute(ProjectSettings.globalize_path(part), ProjectSettings.globalize_path(model))
		_write_mark(model + VERIFIED_SUFFIX, model_sha256)
	return true


## Controlla l'impronta SHA-256 di un file (in un thread a parte: per 3 GB ci vogliono
## una ventina di secondi). Se non torna, il file si cancella.
func _verify(path: String, expected: String, what: String, report := true) -> bool:
	progress.emit("Controllo che %s sia quello originale…" % what, 1.0)
	var t := Thread.new()
	t.start(func() -> String: return FileAccess.get_sha256(path))
	while t.is_alive():
		await get_tree().create_timer(0.25).timeout
	var got: String = t.wait_to_finish()
	if sha_matches(got, expected):
		return true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if report:
		failed.emit("Il file scaricato (%s) non è quello originale: l'ho cancellato e non lo uso. Riprova; se succede ancora, dimmelo." % what)
	return false


static func sha_matches(got: String, expected: String) -> bool:
	return got != "" and got.to_lower() == expected.to_lower().trim_prefix("sha256:")


func _write_mark(path: String, sha: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_line(sha)
		f.close()


func _engine_ok() -> bool:
	return _find_server_exe() != "" and FileAccess.file_exists(ENGINE_DIR + "/" + ENGINE_TAG + VERIFIED_SUFFIX)


## Il modello, solo se controllato.
func _model_path() -> String:
	var model := MODEL_DIR + "/" + MODEL_FILE
	if FileAccess.file_exists(model) and FileAccess.file_exists(model + VERIFIED_SUFFIX):
		return ProjectSettings.globalize_path(model)
	return ""


static func _remove_tree(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_remove_tree(dir.path_join(sub))
	for f in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func _download(url: String, path: String, label: String) -> bool:
	var http := HTTPRequest.new()
	http.download_file = path
	http.download_chunk_size = 1 << 20
	http.max_redirects = 10
	add_child(http)
	var err := http.request(url, PackedStringArray(["User-Agent: Pianvecchio"]))
	if err != OK:
		http.queue_free()
		failed.emit("Non riesco a cominciare a scaricare (%s)." % label)
		return false
	var done := [false, 0, 0]
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		done[0] = true
		done[1] = result
		done[2] = code)
	while not done[0]:
		await get_tree().create_timer(0.25).timeout
		var total := http.get_body_size()
		var got := http.get_downloaded_bytes()
		var frac := float(got) / float(total) if total > 0 else 0.0
		progress.emit("%s: %d / %s MB" % [label, int(got / 1048576.0), str(int(total / 1048576.0)) if total > 0 else "?"], frac)
	http.queue_free()
	if int(done[1]) != HTTPRequest.RESULT_SUCCESS or int(done[2]) != 200:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		failed.emit("Scaricamento interrotto (%s, codice %d). Riprova." % [label, int(done[2])])
		return false
	return true


func _unzip(zip_path: String, dest: String) -> bool:
	var z := ZIPReader.new()
	if z.open(zip_path) != OK:
		return false
	var root := ProjectSettings.globalize_path(dest)
	for f in z.get_files():
		var target := root.path_join(f)
		if f.ends_with("/"):
			DirAccess.make_dir_recursive_absolute(target)
			continue
		DirAccess.make_dir_recursive_absolute(target.get_base_dir())
		var out := FileAccess.open(target, FileAccess.WRITE)
		if out == null:
			z.close()
			return false
		out.store_buffer(z.read_file(f))
		out.close()
	z.close()
	if OS.get_name() != "Windows":
		var exe := _find_server_exe()
		if exe != "":
			OS.execute("chmod", ["+x", exe])
	return true


# --- accendere ---------------------------------------------------------------------

func _start() -> bool:
	if is_running():
		return true
	var exe := _find_server_exe()
	var model := _model_path()
	progress.emit("Accendo il motore e carico il modello nella scheda video…", 1.0)
	var args := PackedStringArray([
		"-m", model,
		"--host", "127.0.0.1",
		"--port", str(PORT),
		"-ngl", "99",  # tutto il modello nella scheda video, se ci sta
		"-c", "4096",
		"--log-file", ProjectSettings.globalize_path(DIR + "/motore.log"),
	])
	_pid = OS.create_process(exe, args)
	if _pid <= 0:
		failed.emit("Il motore non parte.")
		return false
	var waited := 0.0
	while waited < START_TIMEOUT:
		await get_tree().create_timer(1.0).timeout
		waited += 1.0
		if not OS.is_process_running(_pid):
			_pid = -1
			failed.emit("Il motore si è chiuso da solo mentre caricava il modello. Forse la scheda video non ce la fa: dimmelo.")
			return false
		if await _health_ok():
			progress.emit("Motore acceso.", 1.0)
			return true
		progress.emit("Carico il modello… %d s" % int(waited), 1.0)
	failed.emit("Il motore ci mette troppo ad accendersi.")
	stop()
	return false


func _health_ok() -> bool:
	var http := HTTPRequest.new()
	http.timeout = 2.0
	add_child(http)
	if http.request("http://127.0.0.1:%d/health" % PORT) != OK:
		http.queue_free()
		return false
	var r: Array = await http.request_completed
	http.queue_free()
	return int(r[0]) == HTTPRequest.RESULT_SUCCESS and int(r[1]) == 200


# --- trovare i file ------------------------------------------------------------------

func _find_server_exe() -> String:
	var want := "llama-server.exe" if OS.get_name() == "Windows" else "llama-server"
	return _find_file(ProjectSettings.globalize_path(ENGINE_DIR), want, 4)


static func _find_file(dir: String, file_name: String, depth: int) -> String:
	var d := DirAccess.open(dir)
	if d == null:
		return ""
	if d.file_exists(file_name):
		return dir.path_join(file_name)
	if depth <= 0:
		return ""
	for sub in d.get_directories():
		var found := _find_file(dir.path_join(sub), file_name, depth - 1)
		if found != "":
			return found
	return ""
