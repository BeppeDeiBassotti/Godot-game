class_name LlmEngine
extends Node
## Il motore del modello dentro il gioco (prova della voce): la prima volta scarica
## llama.cpp (il server, versione Vulkan: va su schede NVIDIA, AMD e Intel) e il
## modello Gemma 4 E2B nella cartella dei dati del gioco (user://llm/), poi accende
## il server sulla porta 8080 e lo spegne quando si esce. Il giocatore non installa
## niente. Le volte dopo trova tutto già scaricato e lo accende soltanto.
##
## Solo Windows, per ora: è il PC dell'utente. Su Linux usa la versione per Ubuntu.

signal progress(text: String, fraction: float)
signal ready_to_talk
signal failed(text: String)

const PORT := 8080
const DIR := "user://llm"
const ENGINE_DIR := "user://llm/motore"
const MODEL_DIR := "user://llm/modelli"
## Dove cercare il motore: le ultime uscite di llama.cpp su GitHub.
const RELEASES_URL := "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=6"
## Il modello: l'elenco dei file del repository, da cui si prende il Q4_K_M.
const MODEL_REPO := "unsloth/gemma-4-E2B-it-GGUF"
const MODEL_QUANT := "Q4_K_M"
const HF := "https://huggingface.co"
## Quanto aspettare che il server abbia caricato il modello.
const START_TIMEOUT := 180.0

## Si possono cambiare per le prove (un server finto al posto di GitHub e Hugging Face).
var releases_url := RELEASES_URL
var hf_base := HF

var busy := false
var _pid := -1


## Vero se motore e modello sono già sul disco.
func is_installed() -> bool:
	return _find_server_exe() != "" and _find_model() != ""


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


# --- scaricare -------------------------------------------------------------------

func _install() -> bool:
	DirAccess.make_dir_recursive_absolute(ENGINE_DIR)
	DirAccess.make_dir_recursive_absolute(MODEL_DIR)
	if _find_server_exe() == "":
		progress.emit("Cerco il motore (llama.cpp)…", 0.0)
		var url := await _engine_url()
		if url == "":
			failed.emit("Non trovo il motore da scaricare su GitHub. Sei collegato a internet?")
			return false
		var zip := DIR + "/motore.zip"
		if not await _download(url, zip, "Scarico il motore"):
			return false
		progress.emit("Estraggo il motore…", 1.0)
		if not _unzip(zip, ENGINE_DIR):
			failed.emit("Non riesco a estrarre il motore.")
			return false
		DirAccess.remove_absolute(ProjectSettings.globalize_path(zip))
		if _find_server_exe() == "":
			failed.emit("Il motore scaricato non contiene llama-server.")
			return false
	if _find_model() == "":
		progress.emit("Cerco il modello (Gemma 4 E2B)…", 0.0)
		var file := await _model_file()
		if file == "":
			failed.emit("Non trovo il modello da scaricare. Sei collegato a internet?")
			return false
		var part := MODEL_DIR + "/" + file + ".part"
		var url := "%s/%s/resolve/main/%s" % [hf_base, MODEL_REPO, file.uri_encode().replace("%2F", "/")]
		if not await _download(url, part, "Scarico il modello (circa 3 GB, una volta sola)"):
			return false
		DirAccess.rename_absolute(ProjectSettings.globalize_path(part), ProjectSettings.globalize_path(MODEL_DIR + "/" + file.get_file()))
	return true


## L'indirizzo dello zip del motore adatto a questo sistema, dalle ultime uscite.
func _engine_url() -> String:
	var res := await _get_text(releases_url)
	var data: Variant = JSON.parse_string(res)
	if not (data is Array):
		return ""
	for rel: Variant in data:
		if not (rel is Dictionary):
			continue
		for a: Variant in (rel as Dictionary).get("assets", []):
			if a is Dictionary and engine_asset_matches(str((a as Dictionary).get("name", "")), OS.get_name()):
				return str((a as Dictionary).get("browser_download_url", ""))
	return ""


## Il nome dello zip giusto: Windows → la versione Vulkan a 64 bit (una sola cartella,
## niente CUDA da installare); Linux → la versione Vulkan per Ubuntu.
static func engine_asset_matches(asset: String, os_name: String) -> bool:
	var n := asset.to_lower()
	if not n.ends_with(".zip") or n.contains("cudart"):
		return false
	if os_name == "Windows":
		return n.contains("win") and n.contains("vulkan") and n.contains("x64")
	return n.contains("ubuntu") and n.contains("vulkan") and n.contains("x64")


## Il nome del file del modello nel repository (quello Q4_K_M, non i pezzi a parte).
func _model_file() -> String:
	var res := await _get_text("%s/api/models/%s" % [hf_base, MODEL_REPO])
	var data: Variant = JSON.parse_string(res)
	if not (data is Dictionary):
		return ""
	var names: Array[String] = []
	for s: Variant in (data as Dictionary).get("siblings", []):
		if s is Dictionary:
			names.append(str((s as Dictionary).get("rfilename", "")))
	return pick_model_file(names, MODEL_QUANT)


static func pick_model_file(names: Array[String], quant: String) -> String:
	for n in names:
		var low := n.to_lower()
		if low.ends_with(".gguf") and n.contains(quant) and not low.contains("mmproj") and not low.contains("mtp") and not n.contains("UD-"):
			return n
	return ""


func _get_text(url: String) -> String:
	var http := HTTPRequest.new()
	http.timeout = 30.0
	add_child(http)
	var err := http.request(url, PackedStringArray(["User-Agent: Pianvecchio", "Accept: application/json"]))
	if err != OK:
		http.queue_free()
		return ""
	var r: Array = await http.request_completed
	http.queue_free()
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS or int(r[1]) != 200:
		return ""
	return (r[3] as PackedByteArray).get_string_from_utf8()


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
	var model := _find_model()
	progress.emit("Accendo il motore e carico il modello nella scheda video…", 1.0)
	var args := PackedStringArray([
		"-m", model,
		"--host", "127.0.0.1",
		"--port", str(PORT),
		"-ngl", "99",  # tutto il modello nella scheda video, se ci sta
		"-c", "4096",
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


func _find_model() -> String:
	var dir := ProjectSettings.globalize_path(MODEL_DIR)
	var d := DirAccess.open(dir)
	if d == null:
		return ""
	for f in d.get_files():
		if f.ends_with(".gguf"):
			return dir.path_join(f)
	return ""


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
