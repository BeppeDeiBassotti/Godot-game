class_name OrdinanceBook
extends RefCounted
## Lo stato delle ordinanze (scheda 17): quali sono in vigore e il registro dei patentini
## per i funghi. Sta in WorldState.ordinances e si salva nella sezione `ordinanze`
## (autoload/world_save.gd). Le regole sono in Ordinances.

## id -> OrdinanceDefinition, le ordinanze affisse (anche quelle che varranno da un giorno futuro).
var posted: Dictionary = {}
## id della persona -> ora di gioco fino a cui il suo patentino per i funghi vale.
var permits: Dictionary = {}


func post(def: OrdinanceDefinition) -> void:
	if def != null and def.id != &"":
		posted[def.id] = def


## Le ordinanze che valgono il giorno `day`.
func in_force(day: int) -> Array[OrdinanceDefinition]:
	var out: Array[OrdinanceDefinition] = []
	for id: StringName in posted:
		var d: OrdinanceDefinition = posted[id]
		if day >= d.since_day:
			out.append(d)
	return out


## L'ordinanza `id` vale il giorno `day`.
func is_in_force(id: StringName, day: int) -> bool:
	var d: OrdinanceDefinition = posted.get(id)
	return d != null and day >= d.since_day


## verbo -> multa in euro, per le ordinanze in vigore il giorno `day` (per Justice).
func fines(day: int) -> Dictionary:
	var out := {}
	for d in in_force(day):
		if d.verb != &"" and d.fine > 0:
			out[d.verb] = d.fine
	return out


## `id` ha un patentino valido all'ora `now`.
func has_permit(id: StringName, now: float) -> bool:
	return now < float(permits.get(id, -INF))


func grant_permit(id: StringName, now: float, days: float) -> void:
	permits[id] = now + days * 24.0


## Per F3: "in vigore: patentino_funghi, divieto_orinare · patentini: giocatore (ancora 359 g)".
func describe(day: int, now: float) -> String:
	var ids: Array[String] = []
	for d in in_force(day):
		ids.append(String(d.id))
	ids.sort()
	var text := "in vigore: %s" % (", ".join(ids) if not ids.is_empty() else "nessuna")
	var holders: Array[String] = []
	for id: StringName in permits:
		if has_permit(id, now):
			holders.append("%s (ancora %d g)" % [id, int(ceilf((float(permits[id]) - now) / 24.0))])
	if not holders.is_empty():
		text += " · patentini: %s" % ", ".join(holders)
	return text


## Le ordinanze affisse vengono dai dati a ogni avvio: si salva solo il registro.
func to_dict() -> Dictionary:
	return {"permits": SaveCodec.plain(permits)}


func load_dict(d: Dictionary) -> void:
	permits.clear()
	var saved: Dictionary = d.get("permits", {})
	for k: Variant in saved:
		permits[StringName(String(k))] = float(saved[k])
