class_name Fears
extends RefCounted
## Le paure personali di un abitante (Personality.fears, dalla bibbia dei personaggi):
## ognuno teme cose sue e le teme dappertutto, non solo quando il paese è in allarme.
## Logica pura. Una paura fa una o più di queste cose:
## - rende il terrore più lungo, e con le armi più facile (Terror);
## - gli toglie la voglia di andare in un posto o a un'ora (mai un impegno già preso:
##   vale solo sulle cose che farebbe di sua voglia, NpcMind.choose_action);
## - lo scuote sul momento quando la incontra: un rumore (NpcReflex) o una cosa che il
##   giocatore ha in mano (WorldChecks). Una volta ogni COOLDOWN_HOURS;
## - gli fa pesare di più i torti di quel tipo (CharacterTraits.weight_factor).
## Una paura nuova è una riga in CATALOG e una nelle tabelle qui sotto.

## id -> cosa teme, a parole (F3, taccuino).
const CATALOG := {
	&"armi": "le armi",
	&"morti": "i morti",
	&"zombie": "quelli che camminano nel bosco",
	&"sangue": "il sangue",
	&"fuoco": "il fuoco",
	&"campana": "la campana a martello",
	&"biciclette": "le biciclette",
	&"buio": "il buio",
	&"bosco_di_notte": "il bosco di notte",
	&"freddo": "il freddo",
	&"folla": "la gente tutta insieme",
	&"divise": "le divise",
	&"ladri": "i ladri",
	&"urla": "chi alza la voce",
}

## Causa del terrore (Terror.CAUSE_*) -> le paure che lo fanno durare di più.
const TERROR := {&"spari": [&"armi"], &"morti": [&"morti", &"sangue"], &"zombie": [&"zombie"]}
const LONGER := 1.4
## Rumore (il `kind` di WorldState.noise_made) -> la paura che tocca.
const NOISES := {&"a_terra": &"sangue", &"esplosione": &"fuoco", &"campana": &"campana"}
## Torti che pesano di più a chi ha quella paura.
const WRONGS := {
	&"ladri": [&"stole", &"stole_from", &"missing_item", &"entered_home", &"forced_lock", &"picked_lock", &"climbed_window"],
	&"urla": [&"threatened", &"insulted", &"cursed_at", &"made_a_scene", &"intimidated"],
	&"armi": [&"came_armed", &"threatened", &"shots_fired"],
}
const WRONG_WEIGHT := 1.3

## La stessa paura lo scuote al massimo una volta ogni tante ore.
const COOLDOWN_HOURS := 12.0
const SHAKEN_HOURS := 1.0
const MOOD := -5.0
const BICYCLE := &"bicicletta"

## Quanta voglia resta di andare dove lo aspetta la sua paura.
const UNIFORM := 0.75
const DARK := 0.5
const COLD := 0.6
const CROWDED := 0.6
const NIGHT_WOODS := 0.2
## Da quante persone in un posto comincia la folla.
const CROWD := 4
const WOODS: Array[StringName] = [&"bosco", &"miniera", &"imbocco_miniera", &"alpeggio"]

## Battute di ripiego quando la paura lo scuote (situazione `paura_<id>`).
const LINES := {
	&"paura_fuoco": "Quel fuoco… <<lo tenga|tienilo>> lontano da me.",
	&"paura_campana": "La campana. Quando suona così non porta mai niente di buono.",
	&"paura_sangue": "C'è sangue? Non mi <<dica|dire>> che c'è del sangue.",
	&"paura_biciclette": "Quella bicicletta. La <<porti|porta>> via, per favore.",
}


static func has(mind: NpcMind, fear: StringName) -> bool:
	return mind != null and mind.personality != null and mind.personality.fears.has(fear)


## Quanto dura di più, per lui, un terrore nato da `cause`.
static func terror_factor(mind: NpcMind, cause: StringName) -> float:
	for fear: StringName in TERROR.get(cause, []):
		if has(mind, fear):
			return LONGER
	return 1.0


## Un rumore `kind` lo spaventa in particolare? Torna la paura toccata (&"" = no) e lo
## lascia scosso.
static func on_noise(mind: NpcMind, kind: StringName, now: float) -> StringName:
	return _shake(mind, NOISES.get(kind, &""), now)


## Il giocatore ha in mano una cosa che lo spaventa? Torna la paura (&"" = no). Una candela
## no: in chiesa e in casa ci sono sempre state. `dragged`: la cosa ingombrante che si sta
## portando dietro (CharacterGrab), null = niente.
static func on_sight(mind: NpcMind, other: AgentState, dragged: ItemDefinition, now: float) -> StringName:
	if other == null or mind == null or mind.personality == null or mind.personality.fears.is_empty():
		return &""
	if dragged != null and dragged.id == BICYCLE:
		var bike := _shake(mind, &"biciclette", now)
		if bike != &"":
			return bike
	for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
		var item := other.equipped_in(slot)
		if item == null or item.definition == null:
			continue
		if FireRules.can_burn(item) and not FireRules.is_candle(item) and FireRules.is_lit(item, now):
			var fire := _shake(mind, &"fuoco", now)
			if fire != &"":
				return fire
	return &""


static func situation(fear: StringName) -> StringName:
	return StringName("paura_%s" % fear)


static func _shake(mind: NpcMind, fear: StringName, now: float) -> StringName:
	if fear == &"" or not has(mind, fear) or mind.is_asleep() or mind.is_knocked_out() or mind.is_dead():
		return &""
	var felt: Dictionary = mind.reaction_watch.get("fear_at", {})
	if now - float(felt.get(String(fear), -INF)) < COOLDOWN_HOURS:
		return &""
	felt[String(fear)] = now
	mind.reaction_watch["fear_at"] = felt
	MoodRules.set_for(mind, MoodRules.SHAKEN, now + SHAKEN_HOURS, fear)
	mind.agent.add_mood(MOOD)
	return fear


## Quanta voglia gli resta di `action`, con le sue paure (1 = nessuna paura c'entra). A
## casa sua niente paure; un'attività nascosta la fa lo stesso (se no non avrebbe segreti).
static func action_factor(mind: NpcMind, action: NpcAction, ctx: WorldContext) -> float:
	if mind.personality == null or mind.personality.fears.is_empty() or action.target_place == &"":
		return 1.0
	var place: PlaceInfo = ctx.places.get(action.target_place)
	if place == null or place.id == mind.home_place or ctx.lives_at(mind.npc_id, place) or CovertRules.is_covert_action(mind, action.id):
		return 1.0
	var night := ArmedRules.is_night(ctx.hour)
	var f := 1.0
	for fear: StringName in mind.personality.fears:
		match fear:
			&"divise":
				var officer := Justice.officer(ctx.minds)
				if officer != &"" and officer != mind.npc_id and ctx.npc_places.get(officer, &"") == place.id:
					f *= UNIFORM
			&"folla":
				if _people_at(place.id, mind.npc_id, ctx) >= CROWD:
					f *= CROWDED
			&"bosco_di_notte":
				if night and WOODS.has(place.id):
					f *= NIGHT_WOODS
			&"buio":
				if night and _outdoors(place, ctx):
					f *= DARK
			&"freddo":
				if (night or GameTime.season_of_day(ctx.day) == &"inverno") and _outdoors(place, ctx):
					f *= COLD
	return f


## Quanto gli pesa di più un torto `verb` per via delle sue paure.
static func wrong_factor(p: Personality, verb: StringName) -> float:
	for fear: StringName in p.fears:
		if (WRONGS.get(fear, []) as Array).has(verb):
			return WRONG_WEIGHT
	return 1.0


static func _people_at(place: StringName, me: StringName, ctx: WorldContext) -> int:
	var n := 0
	for id: StringName in ctx.npc_places:
		if id != me and ctx.npc_places[id] == place:
			n += 1
	return n


static func _outdoors(place: PlaceInfo, ctx: WorldContext) -> bool:
	if ctx.buildings == null or ctx.buildings.is_empty():
		return false
	return ctx.buildings.building_at(place.position + Vector3.UP * 0.5) == &""


## "ha paura di: il fuoco, le divise", per F3.
static func describe(p: Personality) -> String:
	if p == null:
		return ""
	return ", ".join(p.fears.map(func(f: StringName) -> String: return String(CATALOG.get(f, f))))
