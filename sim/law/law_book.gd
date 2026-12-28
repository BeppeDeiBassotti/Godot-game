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
## Chi ha visto il giocatore, dove e quando: per controllare alibi e testimoni (Defense).
var trail := Sightings.new()
## id -> l'accusa dell'ultimo colloquio (Defense.charge_from): serve all'interrogatorio in cella.
var charges: Dictionary = {}
## La verifica in corso di un alibi o di un testimone: {culprit, holds, by, due, since,
## in_cell}. Vuoto = nessuna. Finché dura l'appuntato non lo insegue.
var check: Dictionary = {}
## id -> ora in cui è stato colto a mentire: la pena dei fatti ancora aperti cresce
## (Defense.LIE_FACTOR) e l'appuntato non ascolta più difese.
var lied: Dictionary = {}
## id -> true: ha fatto resistenza, l'interrogatorio si fa in cella.
var cell_pending: Dictionary = {}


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


## È stato colto a mentire per i fatti ancora aperti?
func is_liar(id: StringName) -> bool:
	return float(lied.get(id, -INF)) > settled_until(id)


## L'appuntato va a verificare la versione di `id` (alibi o testimone): per `hours` ore
## non lo insegue. `holds`: se alla fine regge (lo sanno i fatti, lui ancora no).
func start_check(id: StringName, holds: bool, by: StringName, now: float, hours: float, in_cell := false) -> void:
	check = {"culprit": id, "holds": holds, "by": by, "due": now + hours, "since": now, "in_cell": in_cell}
	if not in_cell:
		if pursuit == id:
			pursuit = &""
		retry_at[id] = now + hours


## La verifica è finita? Restituisce {culprit, holds, by, in_cell} e chiude i conti (se
## regge i fatti fino al colloquio non contano più; se no è colto a mentire e l'inseguimento
## riparte), o {} se non è ancora ora.
func resolve_check(now: float) -> Dictionary:
	if check.is_empty() or now < float(check["due"]):
		return {}
	var done := check
	check = {}
	var id: StringName = done["culprit"]
	if bool(done["holds"]):
		if not bool(done["in_cell"]):
			settle(id, float(done["since"]))
	else:
		lied[id] = now
	retry_at.erase(id)
	return done


## Colto a mentire in cella: la pena che resta cresce di `factor`.
func extend_jail(id: StringName, now: float, factor: float) -> void:
	if jailed.has(id):
		jailed[id]["until"] = now + hours_left(id, now) * factor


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
	cell_pending.erase(id)


## È scappato: fuori dalla cella, e i conti di prima tornano aperti.
func escape(id: StringName) -> void:
	if not jailed.has(id):
		return
	var prev: float = jailed[id]["prev"]
	jailed.erase(id)
	cell_pending.erase(id)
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
		"trail": trail.to_dict(), "check": SaveCodec.plain(check), "lied": SaveCodec.plain(lied),
		"cell_pending": SaveCodec.plain(cell_pending), "charges": SaveCodec.plain(charges),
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
	trail.load_dict(d.get("trail", {}))
	lied.clear()
	for k: Variant in d.get("lied", {}):
		lied[StringName(String(k))] = float(d["lied"][k])
	cell_pending.clear()
	for k: Variant in d.get("cell_pending", {}):
		cell_pending[StringName(String(k))] = true
	check = {}
	var c: Dictionary = d.get("check", {})
	if c.has("culprit"):
		check = {
			"culprit": StringName(String(c["culprit"])), "holds": bool(c.get("holds", false)),
			"by": StringName(String(c.get("by", ""))), "due": float(c.get("due", 0.0)),
			"since": float(c.get("since", 0.0)), "in_cell": bool(c.get("in_cell", false)),
		}
	charges.clear()
	for k: Variant in d.get("charges", {}):
		charges[StringName(String(k))] = _charge(d["charges"][k])


## Un'accusa riletta dal salvataggio (Defense.charge_from).
static func _charge(raw: Dictionary) -> Dictionary:
	return {
		"verb": StringName(String(raw.get("verb", ""))), "victim": StringName(String(raw.get("victim", ""))),
		"place": StringName(String(raw.get("place", ""))), "hour": float(raw.get("hour", 0.0)),
		"seen": bool(raw.get("seen", false)), "source": StringName(String(raw.get("source", ""))),
		"arrest": bool(raw.get("arrest", false)), "fatto": String(raw.get("fatto", "")),
		"hours": float(raw.get("hours", 0.0)), "fine": int(raw.get("fine", 0)), "bail": bool(raw.get("bail", true)),
	}
