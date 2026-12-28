class_name OutfitRules
extends RefCounted
## Quale abito indossa un abitante in questo momento: pura regola, senza nodi.
## Il pigiama si mette per dormire e la sera tardi in casa; l'abito da lavoro per i lavori
## sporchi (con il grembiule solo per intagliare); la sera in casa l'abito di casa; la
## domenica quello della festa; altrimenti l'abito di tutti i giorni. Una scheda che non ha
## l'abito richiesto usa quello di sempre. Ci si cambia solo in casa (lo decide NpcLook):
## i capi stanno nel baule (ClothingRules).

const NIGHT_FROM := 22.0
const NIGHT_TO := 6.0
## Dalla sera a casa si mette comodo.
const HOME_FROM := 19.0
## La domenica il vestito buono, dalla mattina alla sera.
const SUNDAY := 6
const FEAST_FROM := 7.0
const FEAST_TO := 20.0
const MESSY_JOBS: Array[StringName] = [&"spaccare_legna", &"zappare", &"mungere"]


## Nome dell'abito (&"" = quello di tutti i giorni) per l'attività in corso (`activity` =
## animazione), l'ora, se è a casa sua e il giorno della settimana (-1 = non conta).
static func look_for(activity: StringName, hour: float, at_home: bool, weekday: int = -1) -> StringName:
	if activity == &"dormire":
		return &"pigiama"
	if at_home and (hour >= NIGHT_FROM or hour < NIGHT_TO):
		return &"pigiama"
	if activity == &"intagliare":
		return &"lavoro_grembiule"
	if MESSY_JOBS.has(activity):
		return &"lavoro"
	if weekday == SUNDAY and hour >= FEAST_FROM and hour < FEAST_TO:
		return &"festa"
	if at_home and hour >= HOME_FROM:
		return &"casa"
	return &""


## Come `look_for`, ma sceglie solo tra gli abiti che la scheda ha davvero (il guardaroba
## `clothes`, o i vecchi `looks`).
static func look_for_def(def: NpcDefinition, activity: StringName, hour: float, at_home: bool, weekday: int = -1) -> StringName:
	var want := look_for(activity, hour, at_home, weekday)
	var has := func(look: StringName) -> bool: return def.clothes.has(String(look)) or def.clothes.has(look) or def.looks.has(look) or def.looks.has(String(look))
	if want == &"lavoro_grembiule" and not has.call(want):
		want = &"lavoro"
	return want if has.call(want) else &""
