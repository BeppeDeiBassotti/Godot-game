class_name SecretBook
extends RefCounted
## Lo stato vivo dei segreti che non sta nelle menti (scheda 18), in WorldState.secrets:
## i patti con il giocatore (silenzio promesso, ricatto in corso: S5) e le conseguenze
## già scattate (S6). Tiene anche in memoria per un'ora l'esposizione calcolata, che
## non si salva. Sezione di salvataggio `segreti`.

## Ogni quanto si ricalcola l'esposizione di un segreto, in ore di gioco.
const REFRESH_HOURS := 1.0

## id del segreto -> {"kind": nome del patto, "hour": da quando, …}
var pacts: Dictionary = {}
## id del segreto -> [voci di conseguenza già scattate]
var fired: Dictionary = {}
## id del segreto -> {"value": 0..100, "hour": quando è stata calcolata}. Non si salva.
var _exposure: Dictionary = {}


## L'esposizione di `secret`, ricalcolata al massimo una volta all'ora.
func exposure_of(secret: Secret, minds: Dictionary, player_level: SecretRules.Level, now: float, dead: Dictionary = {}) -> float:
	var row: Dictionary = _exposure.get(secret.id, {})
	if not row.is_empty() and now - float(row["hour"]) < REFRESH_HOURS and now >= float(row["hour"]) and int(row["level"]) == player_level:
		return float(row["value"])
	var value := SecretRules.exposure(secret, minds, player_level, dead)
	_exposure[secret.id] = {"value": value, "hour": now, "level": player_level}
	return value


## Dimentica i conti fatti (dopo un caricamento, o quando cambia chi sa).
func forget_cache() -> void:
	_exposure.clear()


func has_fired(secret_id: StringName, entry: StringName) -> bool:
	return (fired.get(secret_id, []) as Array).has(entry)


## Segna una conseguenza come scattata. Restituisce false se lo era già.
func fire(secret_id: StringName, entry: StringName) -> bool:
	if has_fired(secret_id, entry):
		return false
	if not fired.has(secret_id):
		fired[secret_id] = []
	(fired[secret_id] as Array).append(entry)
	return true


func to_dict() -> Dictionary:
	return {"pacts": SaveCodec.plain(pacts), "fired": SaveCodec.plain(fired)}


func load_dict(d: Dictionary) -> void:
	pacts.clear()
	fired.clear()
	_exposure.clear()
	var p: Dictionary = d.get("pacts", {})
	for k: Variant in p:
		pacts[StringName(k)] = (p[k] as Dictionary).duplicate(true)
	var f: Dictionary = d.get("fired", {})
	for k: Variant in f:
		var entries: Array[StringName] = []
		for e: Variant in f[k]:
			entries.append(StringName(e))
		fired[StringName(k)] = entries


## Una riga per F3.
func describe() -> String:
	return "%d patti, %d segreti con conseguenze scattate" % [pacts.size(), fired.size()]
