class_name MoodRules
extends RefCounted
## L'umore generale di un abitante, suo e non verso una persona. Di solito è la scala
## della soddisfazione (contento, così così, scontento, arrabbiato: bisogni + colpi
## all'umore dagli eventi). Sopra la scala ci sono gli umori forti, che durano qualche
## ora, hanno una causa e la scavalcano finché durano: per ora TERRIFIED (Terror; in
## futuro altri). Chi li fa nascere chiama set_for(); chi ne tiene conto chiede has().
## Stanno in mind.reaction_watch["status"] (salvato con la mente):
## nome dell'umore -> {"until": ora di gioco, "cause": perché}.

## Soglie di soddisfazione (0..100) delle parole dell'umore; sotto l'ultima: arrabbiato.
const WORDS := [[65.0, "contento"], [40.0, "così così"], [20.0, "scontento"]]

const TERRIFIED := &"terrorizzato"
## Stati calcolati, non salvati (scheda 24, A3). Scosso: le ore dopo che il terrore è
## passato (cammina piano, sta alla larga dalla compagnia). Arrabbiato: la soddisfazione
## in fondo alla scala (passo nervoso).
const SHAKEN := &"scosso"
const ANGRY := &"arrabbiato"
## Scosso e arrabbiato possono anche essere messi per qualche ora con set_for() (un
## pugno preso: Assault.mood_after_hit), oltre che calcolati.
const NAMES := {&"terrorizzato": "terrorizzato", &"scosso": "scosso", &"arrabbiato": "arrabbiato"}
## Quante ore resta scosso dopo la fine del terrore.
const SHAKEN_HOURS := 6.0
## Soddisfazione sotto cui è arrabbiato (l'ultima soglia di WORDS).
const ANGRY_BELOW := 20.0
## Andatura per stato: velocità rispetto al passo normale; terrorizzato corre.
const PACE := {&"scosso": 0.75, &"arrabbiato": 1.1}
## Da scosso le azioni in compagnia valgono così.
const SHAKEN_SOCIAL := 0.4


## La parola dell'umore adesso: un umore forte se c'è, poi scosso, altrimenti la scala.
static func word(mind: NpcMind, now: float) -> String:
	var s := state(mind, now)
	return NAMES.get(s, String(s)) if s != &"" else scale_word(mind.satisfaction)


## Lo stato del momento, uno solo, quello che conta di più: terrorizzato, scosso,
## arrabbiato o &"" (tranquillo). È la porta che leggono corpo e scelte (pilastro 1).
static func state(mind: NpcMind, now: float) -> StringName:
	if mind == null:
		return &""
	if has(mind, TERRIFIED, now):
		return TERRIFIED
	if is_shaken(mind, now):
		return SHAKEN
	if has(mind, ANGRY, now) or mind.satisfaction < ANGRY_BELOW:
		return ANGRY
	return &""


## Il terrore è passato da meno di SHAKEN_HOURS ore, o qualcosa l'ha lasciato scosso
## per qualche ora (set_for SHAKEN).
static func is_shaken(mind: NpcMind, now: float) -> bool:
	var until := until_of(mind, TERRIFIED)
	return (now >= until and now < until + SHAKEN_HOURS) or (has(mind, SHAKEN, now) and not has(mind, TERRIFIED, now))


## L'andatura dello stato: {"sprint": corre, "pace": moltiplica la velocità}.
static func gait(status: StringName) -> Dictionary:
	return {"sprint": status == TERRIFIED, "pace": float(PACE.get(status, 1.0))}


static func scale_word(satisfaction: float) -> String:
	for row: Array in WORDS:
		if satisfaction >= float(row[0]):
			return row[1]
	return "arrabbiato"


## Mette lo stato `status` fino all'ora `until` per `cause` (se dura già di più, resta).
static func set_for(mind: NpcMind, status: StringName, until: float, cause: StringName) -> void:
	var all: Dictionary = mind.reaction_watch.get("status", {})
	var row: Dictionary = all.get(String(status), {})
	if until > float(row.get("until", -INF)):
		all[String(status)] = {"until": until, "cause": String(cause)}
	mind.reaction_watch["status"] = all


static func has(mind: NpcMind, status: StringName, now: float) -> bool:
	return mind != null and now < until_of(mind, status)


static func until_of(mind: NpcMind, status: StringName) -> float:
	var row: Dictionary = (mind.reaction_watch.get("status", {}) as Dictionary).get(String(status), {})
	return float(row.get("until", -INF))


static func cause_of(mind: NpcMind, status: StringName) -> StringName:
	var row: Dictionary = (mind.reaction_watch.get("status", {}) as Dictionary).get(String(status), {})
	return StringName(str(row.get("cause", "")))


## Quanto lo stato del momento pesa su un'azione (scheda 24, A3: è la mente che sceglie,
## non il corpo che la scavalca). Terrorizzato: fuori casa non ci vuole andare (quasi
## zero, anche se l'agenda lo chiama: la messa la salta); a casa sua tutto come al solito.
const TERRIFIED_AWAY := 0.02


## Anche i luoghi segnati (MindMemory.place_factor, A6): dove ha visto un morto ci va
## malvolentieri, per sempre un po'.
static func action_factor(mind: NpcMind, action: NpcAction, ctx: WorldContext, now: float) -> float:
	var factor := 1.0
	if is_shaken(mind, now) and action.satisfies.has(&"socialita"):
		factor = SHAKEN_SOCIAL  # le ore dopo lo spavento: niente compagnia
	if action.target_place == &"":
		return factor
	var place: PlaceInfo = ctx.places.get(action.target_place)
	var home := place != null and Household.same_home(place.owner_id, mind.npc_id, ctx.households)
	factor *= MindMemory.place_factor(mind, action.target_place, home)
	if has(mind, TERRIFIED, now) and not home:
		factor *= TERRIFIED_AWAY
	return factor


## Gli umori forti attivi, per F3 ("" se nessuno). `causes`: causa -> parole.
static func describe(mind: NpcMind, now: float, causes: Dictionary = {}) -> String:
	var parts: PackedStringArray = []
	for key: String in (mind.reaction_watch.get("status", {}) as Dictionary):
		var status := StringName(key)
		if has(mind, status, now):
			var why := cause_of(mind, status)
			parts.append("%s (%s, ancora %.1f h)" % [NAMES.get(status, key), causes.get(why, String(why)), until_of(mind, status) - now])
	return " · ".join(parts)
