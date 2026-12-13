class_name LawBook
extends RefCounted
## Lo stato della legge (scheda 15): chi l'appuntato sta inseguendo e da quando, fino a
## quando ognuno ha già pagato i suoi conti, chi è in cella e fino a quando. Salvato
## nella sezione `legge` (autoload/world_save.gd). Le regole sono in Justice.

## Chi sta inseguendo (&"" = nessuno) e da che ora di gioco.
var pursuit: StringName = &""
var pursuit_since := 0.0
## id -> ora fino a cui i suoi fatti sono già stati pagati (multa o cella).
var settled: Dictionary = {}
## id -> ora prima della quale non lo cerca di nuovo (ha rinunciato a inseguirlo).
var retry_at: Dictionary = {}
## id -> {until: ora di uscita, bail: euro per ora (0 = niente cauzione), prev: settled di prima}
var jailed: Dictionary = {}
## Il colloquio in corso tra l'appuntato e chi ha raggiunto (LawTalk): {officer, culprit,
## fatto, seen, arrest, asked, outcome, said}. Vuoto = nessuno. Non si salva: dopo un
## caricamento l'appuntato lo riapre quando lo raggiunge.
var hearing: Dictionary = {}
## id -> ora dell'ultimo colloquio: per lo stesso inseguimento se ne fa uno solo.
var heard: Dictionary = {}


func settled_until(id: StringName) -> float:
	return float(settled.get(id, -INF))


func is_jailed(id: StringName) -> bool:
	return jailed.has(id)


## Sta aspettando a riprovarci con `id`? (dopo un inseguimento andato a vuoto)
func waiting(id: StringName, now: float = -INF) -> bool:
	return retry_at.has(id) and (now == -INF or now < float(retry_at[id]))


## L'appuntato deve ancora sentire `id` per l'inseguimento in corso?
func needs_hearing(id: StringName) -> bool:
	return float(heard.get(id, -INF)) < pursuit_since


## Il colloquio è finito (o non c'è stato): per questo inseguimento non si rifà.
func close_hearing(now: float) -> void:
	if hearing.has("culprit"):
		heard[hearing["culprit"]] = now
	hearing = {}


func start_pursuit(id: StringName, now: float) -> void:
	pursuit = id
	pursuit_since = now
	retry_at.erase(id)


func give_up(now: float, retry_hours: float) -> void:
	if pursuit != &"":
		retry_at[pursuit] = now + retry_hours
	pursuit = &""


## Ha pagato (multa): i fatti fino a `now` non contano più.
func settle(id: StringName, now: float) -> void:
	settled[id] = now
	if pursuit == id:
		pursuit = &""


## In cella fino a `now + hours`; i fatti fino a `now` sono pagati (se evade tornano aperti).
func jail(id: StringName, now: float, hours: float, bail_per_hour: int) -> void:
	jailed[id] = {"until": now + hours, "bail": bail_per_hour, "prev": settled_until(id)}
	settle(id, now)


func hours_left(id: StringName, now: float) -> float:
	return maxf(0.0, float(jailed[id]["until"]) - now) if jailed.has(id) else 0.0


func bail_for(id: StringName, now: float) -> int:
	return Justice.bail_now(int(jailed[id]["bail"]), hours_left(id, now)) if jailed.has(id) else 0


## Chi ha finito la pena a `now`.
func due(now: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in jailed:
		if now >= float(jailed[id]["until"]):
			out.append(id)
	return out


func release(id: StringName) -> void:
	jailed.erase(id)


## È scappato: fuori dalla cella, e i conti di prima tornano aperti.
func escape(id: StringName) -> void:
	if not jailed.has(id):
		return
	var prev: float = jailed[id]["prev"]
	jailed.erase(id)
	if prev == -INF:
		settled.erase(id)
	else:
		settled[id] = prev


## Per F3: "insegue giocatore da 0,5 h · in cella: rosa (ancora 3 h)".
func describe(now: float) -> String:
	var parts: Array[String] = []
	if pursuit != &"":
		parts.append("insegue %s da %.1f h" % [pursuit, now - pursuit_since])
	for id: StringName in jailed:
		parts.append("in cella: %s (ancora %.0f h)" % [id, hours_left(id, now)])
	return " · ".join(parts) if not parts.is_empty() else "tutto tranquillo"


func to_dict() -> Dictionary:
	var cells := {}
	for id: StringName in jailed:
		var j: Dictionary = jailed[id]
		cells[String(id)] = {"until": j["until"], "bail": j["bail"], "prev": j["prev"] if j["prev"] != -INF else null}
	return {
		"pursuit": String(pursuit), "pursuit_since": pursuit_since,
		"settled": SaveCodec.plain(settled), "retry_at": SaveCodec.plain(retry_at), "jailed": cells,
	}


func load_dict(d: Dictionary) -> void:
	pursuit = StringName(String(d.get("pursuit", "")))
	pursuit_since = float(d.get("pursuit_since", 0.0))
	hearing = {}
	heard.clear()
	settled.clear()
	retry_at.clear()
	jailed.clear()
	for k: Variant in d.get("settled", {}):
		settled[StringName(String(k))] = float(d["settled"][k])
	for k: Variant in d.get("retry_at", {}):
		retry_at[StringName(String(k))] = float(d["retry_at"][k])
	var saved: Dictionary = d.get("jailed", {})
	for k: Variant in saved:
		var j: Dictionary = saved[k]
		var prev: Variant = j.get("prev")
		jailed[StringName(String(k))] = {
			"until": float(j.get("until", 0.0)), "bail": int(j.get("bail", 0)),
			"prev": float(prev) if prev != null else -INF,
		}
