extends SceneTree
## Controllo delle routine: sulla scena vera del paese guarda, per ogni abitante, se ha
## tutto quello che le sue giornate chiedono. Non fa girare il tempo: legge le schede
## (data/npcs/*.tres) e le confronta con luoghi, postazioni, letti, serrature e chiavi
## della scena. Vedi tests/soak/README.md.
##
## Per ogni abitante controlla:
## - casa, letto suo (o del coniuge), acqua e gabinetto raggiungibili;
## - ogni azione: il luogo esiste, la postazione c'è in quel luogo, il luogo è aperto
##   nelle ore in cui l'azione la chiama;
## - ogni impegno dell'agenda: l'azione esiste, e così le alternative;
## - le porte chiuse a chiave dei posti dove va: ha la chiave, o chi gliela apre;
## - le postazioni contese: più abitanti nello stesso posto alla stessa ora di quante ce ne sono;
## - gli obiettivi: i passi usano azioni che ha, gli oggetti che servono esistono.
##
## Uso: godot --headless --path . --script res://tests/soak/routine_abitanti.gd [-- json=percorso]
## Esce con 1 se trova un errore (cosa che manca davvero); gli avvisi non fanno fallire.

var _json_path := ""
var _frames := 0
var _errors: Array[String] = []
var _warnings: Array[String] = []
var _dump: Dictionary = {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("json="):
			_json_path = arg.substr(5)
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_frames += 1
	if current_scene == null or _frames < 10:
		return false
	_audit()
	quit(0 if _errors.is_empty() else 1)
	return true


func _audit() -> void:
	var world := root.get_node(^"WorldState")
	var places: Dictionary = world.get(&"places")
	var locks: LockRegistry = world.get(&"locks")
	var stations := {}  # "luogo/tipo" -> quante
	for node in get_nodes_in_group(&"postazioni"):
		var w := node as Workstation
		var key := "%s/%s" % [w.place_id, w.kind]
		stations[key] = int(stations.get(key, 0)) + 1
	var defs: Array[NpcDefinition] = []
	for file in DirAccess.get_files_at("res://data/npcs"):
		if file.ends_with(".tres"):
			defs.append(load("res://data/npcs/" + file) as NpcDefinition)
	var use := {}  # "luogo/tipo" -> [[npc, da, a, giorni]] per le postazioni contese
	print("=== Routine degli abitanti: %d schede ===" % defs.size())
	for d in defs:
		_audit_npc(d, places, locks, stations, use)
	_check_contention(stations, use)
	print("")
	for e in _errors:
		print("ERRORE  " + e)
	for w in _warnings:
		print("avviso  " + w)
	print("=== %d errori, %d avvisi ===" % [_errors.size(), _warnings.size()])
	if _json_path != "":
		var f := FileAccess.open(_json_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(_dump, "\t"))


func _audit_npc(d: NpcDefinition, places: Dictionary, locks: LockRegistry, stations: Dictionary, use: Dictionary) -> void:
	var id := d.id
	var keys: Array[StringName] = []
	for item in d.starting_items:
		if item != null and item.id.begins_with("chiave_"):
			keys.append(item.id)
	var actions := {}
	for a in d.actions:
		actions[a.id] = a
	var home: PlaceInfo = places.get(d.home_place)
	if home == null:
		_errors.append("%s: la casa %s non esiste" % [id, d.home_place])
	else:
		for tag: StringName in [&"casa", &"acqua", &"bagno"]:
			if not home.has_tag(tag) and not (tag != &"casa" and home.has_tag(&"riparo")):
				_warnings.append("%s: la casa %s non ha il tag %s" % [id, d.home_place, tag])
	# il letto: suo o del coniuge
	var bed := &""
	for p: PlaceInfo in places.values():
		if p.has_tag(&"letto") and (p.owner_id == id or d.family.get(p.owner_id, &"") in Childhood.SPOUSES):
			bed = p.id
	if bed == &"" and actions.has(&"dormire"):
		_errors.append("%s: non ha un letto (né suo né del coniuge)" % id)
	# le postazioni di casa che servono a tutti (chi vive sotto una tettoia, Bill, si
	# lava alla fontana e la fa per strada: gli bastano quelle due azioni)
	var homeless := home != null and home.has_tag(&"riparo")
	if homeless:
		for needed: StringName in [&"sciacquarsi", &"pipi_fuori"]:
			if not actions.has(needed):
				_errors.append("%s: vive per strada ma non ha l'azione \"%s\"" % [id, needed])
	for kind: StringName in [&"lavarsi", &"gabinetto"]:
		if homeless:
			break
		if not stations.has("%s/%s" % [d.home_place, kind]):
			_errors.append("%s: in casa (%s) manca la postazione \"%s\"" % [id, d.home_place, kind])
	var row := {"nome": d.display_name, "eta": d.age, "casa": String(d.home_place), "letto": String(bed),
		"chiavi": keys.map(func(k: StringName) -> String: return String(k)), "mestieri": d.workplaces.keys().map(func(k: Variant) -> String: return String(k)),
		"azioni": [], "agenda": [], "obiettivi": []}
	var visited := {d.home_place: true}
	for a in d.actions:
		var place := a.target_place
		var spans := _spans(a.routine_bonus)
		var window := _window(a)
		var day_list := _days(a)
		row["azioni"].append({"id": String(a.id), "nome": a.display_name, "luogo": String(place) if place != &"" else ("(" + String(a.target_tag) + ")" if a.target_tag != &"" else ""),
			"postazione": String(a.station), "animazione": String(a.animation), "fasce": spans, "finestra": window, "giorni": day_list,
			"oggetto": String(ActivityProps.for_action(a)), "consuma": String(a.consumes_item)})
		if place == &"":
			continue
		visited[place] = true
		var info: PlaceInfo = places.get(place)
		if info == null:
			_errors.append("%s: l'azione \"%s\" va in %s, che non esiste" % [id, a.id, place])
			continue
		if a.station != &"" and not stations.has("%s/%s" % [place, a.station]):
			_errors.append("%s: \"%s\" vuole la postazione \"%s\" in %s, che non c'è (la fa in piedi in mezzo alla stanza)" % [id, a.id, a.station, place])
		for s: Array in spans:
			if not info.is_open(s[0]) or not info.is_open(maxf(s[0], s[1] - 0.01)):
				_warnings.append("%s: \"%s\" alle %s-%s, ma %s è aperto %s-%s" % [id, a.id, _hh(s[0]), _hh(s[1]), place, _hh(info.open_hour), _hh(info.close_hour)])
		if a.station != &"":
			var key := "%s/%s" % [place, a.station]
			for s: Array in spans:
				use.get_or_add(key, []).append([id, s[0], s[1], day_list])
	for c in d.schedule:
		var a: NpcAction = actions.get(c.action_id)
		row["agenda"].append({"id": String(c.id), "nome": c.label, "azione": String(c.action_id), "ora": c.start_hour, "durata": c.duration_hours,
			"giorni": Array(c.days), "importanza": c.importance, "luogo": String(_place_of(a, bed)), "postazione": String(a.station) if a != null else ""})
		if a == null:
			_errors.append("%s: l'impegno \"%s\" chiama l'azione %s, che non ha" % [id, c.id, c.action_id])
			continue
		for alt in c.alternatives:
			if not actions.has(alt) and alt != &"pranzo_sacco":  # il pranzo al sacco ce l'ha solo chi lavora fuori
				_warnings.append("%s: l'impegno \"%s\" ha l'alternativa %s, che non ha" % [id, c.id, alt])
		var info: PlaceInfo = places.get(a.target_place)
		if info != null and (not info.is_open(c.start_hour) or not info.is_open(c.start_hour + c.duration_hours - 0.01)):
			_errors.append("%s: l'impegno \"%s\" alle %s è in %s, chiuso a quell'ora (%s-%s)" % [id, c.id, _hh(c.start_hour), a.target_place, _hh(info.open_hour), _hh(info.close_hour)])
	for g in d.goals + d.favours:
		var steps := []
		for s in g.steps:
			steps.append(s.label)
			for step: GoalStep in [s, s.fallback]:
				if step == null:
					continue
				if not actions.has(step.action_id) and step.action_id not in [&"visita"]:
					_errors.append("%s: l'obiettivo \"%s\" ha un passo con l'azione %s, che non ha" % [id, g.id, step.action_id])
				if step.needs_item != &"" and not ResourceLoader.exists("res://data/items/%s.tres" % step.needs_item):
					_errors.append("%s: l'obiettivo \"%s\" vuole l'oggetto %s, che non esiste" % [id, g.id, step.needs_item])
		row["obiettivi"].append({"id": String(g.id), "nome": g.label, "passi": steps})
	# le serrature dei posti dove va
	for place: StringName in visited:
		for lock_id in _locks_of(locks, place):
			var def := locks.definition(lock_id)
			if not def.starts_locked or lock_id == &"cantina_ernesto":
				continue
			var key := StringName("chiave_" + String(lock_id))
			if keys.has(key):
				continue
			var mine: bool = place == d.home_place or d.workplaces.has(place)
			var msg := "%s: va in %s ma la porta (%s) è chiusa a chiave e non ha la chiave: entra solo se %s gli apre" % [id, place, lock_id, def.owner_id]
			if mine:
				_errors.append(msg)
			else:
				_warnings.append(msg + " (posto non suo: va bene se ci va quando è aperto)")
	_dump[String(id)] = row


## Quanti abitanti usano la stessa postazione alla stessa ora (fasce di routine), contro quante ce ne sono.
func _check_contention(stations: Dictionary, use: Dictionary) -> void:
	for key: String in use:
		var rows: Array = use[key]
		var have := int(stations.get(key, 0))
		for h in range(0, 48):
			var hour := h * 0.5 + 0.25
			var who := {}
			for r: Array in rows:
				if hour >= float(r[1]) and hour < float(r[2]):
					who[r[0]] = true
			if who.size() > have and have > 0:
				_warnings.append("postazione %s: %d posti, ma alle %s la vogliono %s" % [key, have, _hh(hour), ", ".join(who.keys())])
				break


func _locks_of(locks: LockRegistry, place: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for lock_id: StringName in locks.to_dict():
		var def := locks.definition(lock_id)
		if def != null and def.place_id == place:
			out.append(lock_id)
	return out


func _place_of(a: NpcAction, bed: StringName) -> StringName:
	if a == null:
		return &""
	if a.target_place != &"":
		return a.target_place
	if a.target_tag == &"letto":
		return bed
	if a.target_tag != &"":
		return StringName("(" + String(a.target_tag) + ")")
	return &""


## Le fasce [da, a] in cui la curva della routine vale 1.
func _spans(c: Curve) -> Array:
	var out: Array = []
	if c == null:
		return out
	var start := -1.0
	var last := 0.0
	for i in range(0, 24 * 4 + 1):
		var h := i / 4.0
		var on := c.sample(h / 24.0) >= 0.99
		if on and start < 0.0:
			start = h
		elif not on and start >= 0.0:
			out.append([start, last])
			start = -1.0
		if on:
			last = h
	if start >= 0.0:
		out.append([start, 24.0])
	return out


func _window(a: NpcAction) -> Array:
	for c in a.considerations:
		if c is TimeWindowConsideration:
			return [(c as TimeWindowConsideration).open_hour, (c as TimeWindowConsideration).close_hour]
	return []


func _days(a: NpcAction) -> Array:
	for c in a.considerations:
		if c is WeekdayConsideration:
			return Array((c as WeekdayConsideration).days)
	return []


static func _hh(h: float) -> String:
	var hh := fposmod(h, 24.0)
	return "%02d:%02d" % [int(hh), int(round((hh - int(hh)) * 60.0)) % 60]
