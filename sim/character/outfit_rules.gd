class_name OutfitRules
extends RefCounted
## Quale abito indossa un abitante in questo momento: pura regola, senza nodi.
## Il pigiama si mette per dormire e la sera tardi in casa; l'abito da lavoro per i lavori
## sporchi (con il grembiule solo per intagliare); altrimenti l'abito di tutti i giorni.
## Una scheda che non ha l'abito richiesto (NpcDefinition.looks) usa quello di sempre.

const NIGHT_FROM := 22.0
const NIGHT_TO := 6.0
const MESSY_JOBS: Array[StringName] = [&"spaccare_legna", &"zappare"]


## Nome dell'abito (&"" = quello di tutti i giorni) per l'attività in corso (`activity` =
## animazione), l'ora e se è a casa sua.
static func look_for(activity: StringName, hour: float, at_home: bool) -> StringName:
	if activity == &"dormire":
		return &"pigiama"
	if at_home and (hour >= NIGHT_FROM or hour < NIGHT_TO):
		return &"pigiama"
	if activity == &"intagliare":
		return &"lavoro_grembiule"
	if MESSY_JOBS.has(activity):
		return &"lavoro"
	return &""


## Come `look_for`, ma sceglie solo tra gli abiti che la scheda ha davvero.
static func look_for_def(def: NpcDefinition, activity: StringName, hour: float, at_home: bool) -> StringName:
	var want := look_for(activity, hour, at_home)
	if want == &"lavoro_grembiule" and not def.looks.has(want):
		want = &"lavoro"
	return want if def.looks.has(want) else &""
