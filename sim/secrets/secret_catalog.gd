class_name SecretCatalog
extends RefCounted
## Tutti i segreti del paese, per id e per padrone. I modelli sono condivisi: nessuno
## li modifica in partita. `shared()` legge data/segreti/ una volta sola.

const DIR := "res://data/segreti"

## id -> Secret
var secrets: Dictionary = {}
## id dell'indizio -> Clue
var clues: Dictionary = {}
## chiave del fatto (Memory.key) -> Secret
var _by_fact: Dictionary = {}

static var _shared: SecretCatalog


## Il catalogo del gioco.
static func shared() -> SecretCatalog:
	if _shared == null:
		_shared = load_dir(DIR)
	return _shared


static func load_dir(dir: String) -> SecretCatalog:
	var cat := SecretCatalog.new()
	var names: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		var file := f.trim_suffix(".remap")  # nel gioco esportato i file si chiamano così
		if file.ends_with(".tres") and not names.has(file):
			names.append(file)
	names.sort()
	for file in names:
		var sheet := load("%s/%s" % [dir, file]) as SecretSheet
		if sheet != null:
			cat.add_sheet(sheet)
	return cat


func add_sheet(sheet: SecretSheet) -> void:
	for s in sheet.secrets:
		add(s)


func add(s: Secret) -> void:
	if s == null or s.id == &"":
		return
	secrets[s.id] = s
	if s.has_fact():
		_by_fact[s.fact_key()] = s
	for c in s.clues:
		clues[c.id] = c


func find(secret_id: StringName) -> Secret:
	return secrets.get(secret_id)


func all() -> Array[Secret]:
	var out: Array[Secret] = []
	for s: Secret in secrets.values():
		out.append(s)
	return out


## I segreti in cui `npc_id` è dentro: da padrone o da complice.
func of(npc_id: StringName) -> Array[Secret]:
	var out: Array[Secret] = []
	for s: Secret in secrets.values():
		if s.owner_id == npc_id or s.involved.has(npc_id):
			out.append(s)
	return out


## I segreti d'altri che `npc_id` sa dall'inizio.
func confided_to(npc_id: StringName) -> Array[Secret]:
	var out: Array[Secret] = []
	for s: Secret in secrets.values():
		if s.known_by.has(npc_id):
			out.append(s)
	return out


## Il segreto che questo ricordo racconta, o null.
func by_fact(key: String) -> Secret:
	return _by_fact.get(key)


func clue(clue_id: StringName) -> Clue:
	return clues.get(clue_id)


## Gli indizi agganciati a `ref` (un oggetto, una cosa vista, un argomento…).
func clues_for(kind: Clue.Kind, ref: StringName) -> Array[Clue]:
	var out: Array[Clue] = []
	for c: Clue in clues.values():
		if c.kind == kind and c.ref == ref:
			out.append(c)
	return out
