class_name RenovationCatalog
extends RefCounted
## Tutti i lavori della casa della zia (scheda 21), letti da data/casa/. Un elenco di
## modelli: non ha stato. WorldState ne tiene uno (WorldState.house_jobs); i test se lo
## costruiscono con load_all() o a mano con add().

const DIR := "res://data/casa/"

## id -> RenovationJob
var jobs: Dictionary = {}


static func load_all(dir: String = DIR) -> RenovationCatalog:
	var c := RenovationCatalog.new()
	if not DirAccess.dir_exists_absolute(dir):
		return c
	for file in DirAccess.get_files_at(dir):
		var path := dir + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			c.add(load(path) as RenovationJob)
	return c


func add(job: RenovationJob) -> void:
	if job != null and job.id != &"":
		jobs[job.id] = job


func find(id: StringName) -> RenovationJob:
	return jobs.get(id)


## I lavori in ordine: per parte della casa (RenovationRules.AREAS), e dentro la parte
## prima quelli che non aspettano nessuno.
func ordered() -> Array[RenovationJob]:
	var out: Array[RenovationJob] = []
	for job: RenovationJob in jobs.values():
		out.append(job)
	out.sort_custom(func(a: RenovationJob, b: RenovationJob) -> bool:
		var ia := RenovationRules.AREAS.find(a.area)
		var ib := RenovationRules.AREAS.find(b.area)
		if ia != ib:
			return ia < ib
		var da := depth(a)
		var db := depth(b)
		return da < db if da != db else String(a.id) < String(b.id))
	return out


## I lavori di una parte della casa, in ordine.
func in_area(area: StringName) -> Array[RenovationJob]:
	return ordered().filter(func(j: RenovationJob) -> bool: return j.area == area)


## Quanti lavori vengono prima di `job` (0 = si può cominciare subito). Si ferma se i
## dati fanno un giro (lo controlla il test: non deve succedere).
func depth(job: RenovationJob, seen: Array[StringName] = []) -> int:
	if job == null or seen.has(job.id):
		return 0
	var deepest := 0
	var path: Array[StringName] = seen.duplicate()
	path.append(job.id)
	for id in job.requires:
		deepest = maxi(deepest, 1 + depth(find(id), path))
	return deepest


## Tutti i materiali che servono per finire la casa: id -> pezzi.
func all_materials() -> Dictionary:
	var out := {}
	for job: RenovationJob in jobs.values():
		for item_id in job.material_ids():
			out[item_id] = int(out.get(item_id, 0)) + job.needs(item_id)
	return out
