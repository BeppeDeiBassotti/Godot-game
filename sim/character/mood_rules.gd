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
const NAMES := {&"terrorizzato": "terrorizzato", &"scosso": "scosso", &"in_lutto": "in lutto", &"arrabbiato": "arrabbiato"}
## In lutto (prova di gioco del 13/12/2026: Ottavio restava "contento" dopo che gli avevi
## ammazzato il cane): per un morto a cui voleva bene o una sua bestia ammazzata. Cammina
## piano, la compagnia gli dice poco. Lo mette mourn().
const MOURNING := &"in_lutto"
const MOURNING_HOURS := 48.0
const MOURNING_SOCIAL := 0.5
## Quante ore resta scosso dopo la fine del terrore.
const SHAKEN_HOURS := 6.0
## Soddisfazione sotto cui è arrabbiato (l'ultima soglia di WORDS).
const ANGRY_BELOW := 20.0
## Le spinte all'umore (AgentState.mood_bonus) da cui la soddisfazione bassa è rabbia.
const ANGRY_MOOD := -10.0
## Andatura per stato: velocità rispetto al passo normale; terrorizzato corre.
const PACE := {&"scosso": 0.75, &"in_lutto": 0.8, &"arrabbiato": 1.1}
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
	if has(mind, MOURNING, now):
		return MOURNING
	# arrabbiato per quello che è successo (un colpo all'umore), non per la sola fame
	# o il sonno (revisione 13/12/2026, M6)
	if has(mind, ANGRY, now) or (mind.satisfaction < ANGRY_BELOW and mind.agent.mood_bonus <= ANGRY_MOOD):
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
	elif has(mind, MOURNING, now) and action.satisfies.has(&"socialita"):
		factor = MOURNING_SOCIAL
	if action.target_place == &"":
		# un posto scelto per etichetta (l'acqua, la panca): chi ha paura ci va solo se
		# ce n'è uno in casa sua
		if action.target_tag != &"" and has(mind, TERRIFIED, now) and not _home_has_tag(mind, action.target_tag, ctx):
			factor *= TERRIFIED_AWAY
		return factor
	var place: PlaceInfo = ctx.places.get(action.target_place)
	var home := place != null and Household.same_home(place.owner_id, mind.npc_id, ctx.households)
	factor *= MindMemory.place_factor(mind, action.target_place, home)
	# nelle ore dopo un'emergenza, col buio si sta più volentieri in casa (AlarmAftermath)
	factor *= AlarmAftermath.night_factor(mind, ctx, home, now)
	# l'orto o il cortile di casa sono fuori: chi ha paura sta tra i muri (revisione, I4)
	if has(mind, TERRIFIED, now) and not shelters(mind, place, ctx.households, ctx.buildings):
		factor *= TERRIFIED_AWAY
	return factor


static func _home_has_tag(mind: NpcMind, tag: StringName, ctx: WorldContext) -> bool:
	for p: PlaceInfo in ctx.places.values():
		if p.tags.has(tag) and shelters(mind, p, ctx.households, ctx.buildings):
			return true
	return false


## `place` è casa sua E tra i muri (non l'orto, non il cortile). Senza pianta
## (`buildings` null, nei test) basta che sia casa sua. Vale anche il rifugio che si è
## scelto nel panico (Panic.refuge: l'osteria, la chiesa, il bosco).
static func shelters(mind: NpcMind, place: PlaceInfo, households: Dictionary, buildings: BuildingZones) -> bool:
	if place == null:
		return false
	if Panic.is_away(mind, mind._now):
		return place.id == Panic.refuge(mind, mind._now)
	if not Household.same_home(place.owner_id, mind.npc_id, households):
		return false
	if place.id == mind.home_place:
		return true  # la sua casa, anche se è un riparo all'aperto (Bill)
	return buildings == null or buildings.is_empty() or buildings.building_at(place.position + Vector3.UP * 0.5) != &""


## `mind` è in lutto per `cause` (un morto, una bestia) per MOURNING_HOURS ore.
static func mourn(mind: NpcMind, now: float, cause: StringName) -> void:
	if mind != null and not mind.is_dead():
		set_for(mind, MOURNING, now + MOURNING_HOURS, cause)


## Da terrorizzato c'è sempre una scelta: stare chiuso in casa (revisione 13/12/2026, C1).
## Un'azione fatta qui e non nei dati perché vale per tutti e solo da terrorizzati: la
## sceglie choose_action con HIDE_SCORE, che vince sulle azioni fuori casa (moltiplicate
## per TERRIFIED_AWAY) e perde contro quelle in casa che servono davvero (dormire, mangiare).
const HIDE_ID := &"rintanarsi"
const HIDE_SCORE := 0.5


static func hide_action(home_place: StringName) -> NpcAction:
	var a := NpcAction.new()
	a.id = HIDE_ID
	a.display_name = "Stare chiuso in casa"
	a.target_place = home_place
	a.duration_hours = 1.0
	a.interruptible = true
	return a


## Gli umori forti attivi, per F3 ("" se nessuno). `causes`: causa -> parole.
static func describe(mind: NpcMind, now: float, causes: Dictionary = {}) -> String:
	var parts: PackedStringArray = []
	for key: String in (mind.reaction_watch.get("status", {}) as Dictionary):
		var status := StringName(key)
		if has(mind, status, now):
			var why := cause_of(mind, status)
			parts.append("%s (%s, ancora %.1f h)" % [NAMES.get(status, key), causes.get(why, String(why)), until_of(mind, status) - now])
	return " · ".join(parts)
