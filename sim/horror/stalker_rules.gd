class_name StalkerRules
extends RefCounted
## Il Lungo (logica pura). Una cosa alta e magra che di notte, nel bosco, segue il
## giocatore da lontano. Non attacca e non si lascia avvicinare: sta ferma tra gli
## alberi, si sposta quando non la guardi, sparisce se la fissi o le vai incontro.
## Più resti nel bosco al buio, più sale l'inquietudine (StalkerState.dread) e più si
## fa vicina; a volte chiama con la voce di qualcuno che conosci. In paese ne parlano
## (WorldTalk, situazioni `mondo_lungo_*`): "quelli su al bosco vecchio, prima di
## diventare così, li ha chiamati lui".
## Qui solo numeri e regole; il corpo che le applica è actors/stalker/stalker.gd.

## Ore di buio in cui esce.
const NIGHT_FROM := 21.0
const NIGHT_TO := 5.0
## Zone della valle (TerrainZones.zone_at) che sono bosco.
const WOOD_ZONES: Array[StringName] = [&"bassa", &"media", &"alta"]
## Quanti alberi entro TREE_RADIUS metri servono perché sia bosco vero, e quanto
## lontano dal centro del paese (lì ci sono le luci).
const TREE_RADIUS := 14.0
const MIN_TREES := 4
const VILLAGE_CLEAR := 70.0

## Inquietudine guadagnata per ora di gioco nel bosco di notte, persa fuori.
const DREAD_RISE := 0.55
const DREAD_FALL := 1.2
## Da qui in su comincia a farsi vedere.
const APPEAR_FROM := 0.15
## Quanto sale l'inquietudine ogni volta che lo vedi davvero.
const SEEN_DREAD := 0.12
## Secondi di sguardo perché conti come "visto".
const SEEN_AFTER := 0.15

## Distanza a cui si mette a guardare: lontano all'inizio, vicino con la paura.
const WATCH_FAR := 52.0
const WATCH_NEAR := 15.0
## Se ti avvicini oltre questa frazione della distanza a cui stava, sparisce.
const VANISH_FACTOR := 0.55
const VANISH_MIN := 8.0
## Per quanti secondi si lascia guardare prima di sparire (di più con la paura alta).
const LOOK_SHORT := 0.5
const LOOK_LONG := 1.6
## Secondi reali tra una comparsa e l'altra (meno con la paura alta), più un po' a caso.
const REST_LONG := 35.0
const REST_SHORT := 10.0
const REST_JITTER := 0.35
## Se non lo guardi per tanto, cambia posto (più vicino).
const SHIFT_AFTER := 9.0
## Da quale inquietudine chiama con la voce di un altro, e con che probabilità a comparsa.
const MIMIC_FROM := 0.4
const MIMIC_CHANCE := 0.3
## Da quale inquietudine si fa trovare davanti, vicino, una volta per notte.
const FRONT_FROM := 0.8
const FRONT_CHANCE := 0.35
const FRONT_DISTANCE := 7.0
## Di quanto si apre lo spicchio dietro le spalle in cui ricompare (gradi dal dietro).
const BEHIND_SPREAD_DEG := 70.0

## Quello che dice con la voce rubata ({chi} = un abitante che hai conosciuto).
const MIMIC_LINES: Array[String] = [
	"Dal bosco, con la voce di {chi}: «...vieni. Di qua.»",
	"Tra gli alberi, la voce di {chi}: «Aiutami... mi sono fatto male.»",
	"Qualcuno con la voce di {chi} ti chiama per nome. Da dove non c'è nessuno.",
	"La voce di {chi}, piano: «Non tornare in paese. Resta.»",
]
## Se non conosci ancora nessuno, imita te.
const MIMIC_SELF := "Dal bosco, una voce che è la tua: «...chi c'è?»"


## È buio abbastanza perché esca?
static func is_night(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	return h >= NIGHT_FROM or h < NIGHT_TO


## La notte a cui appartiene un'ora di gioco: dalle 21 di un giorno alle 5 del
## successivo è la stessa notte (il numero del giorno in cui è cominciata).
static func night_of(total_hours: float) -> int:
	return floori((total_hours - NIGHT_TO) / 24.0)


## Il giocatore è in un posto dove il Lungo lo segue? Di notte, in una zona di bosco
## con abbastanza alberi intorno e lontano dalle luci del paese.
static func haunts(hour: float, zone: StringName, trees: int, from_village: float) -> bool:
	return is_night(hour) and WOOD_ZONES.has(zone) and trees >= MIN_TREES and from_village >= VILLAGE_CLEAR


## Fa passare `hours` ore di gioco: l'inquietudine sale nel bosco e scende fuori.
## Conta una notte nuova la prima volta che sale in una notte.
static func tick(state: StalkerState, hours: float, haunting: bool, now: float) -> void:
	if hours <= 0.0:
		return
	if haunting:
		state.dread = minf(1.0, state.dread + DREAD_RISE * hours)
		var night := night_of(now)
		if night != state.last_night:
			state.last_night = night
			state.nights += 1
	else:
		state.dread = maxf(0.0, state.dread - DREAD_FALL * hours)


## Si fa vedere, con questa inquietudine?
static func may_appear(state: StalkerState) -> bool:
	return state.dread >= APPEAR_FROM


## A che distanza si mette a guardare.
static func watch_distance(dread: float) -> float:
	return lerpf(WATCH_FAR, WATCH_NEAR, clampf(dread, 0.0, 1.0))


## Se ti avvicini oltre questa distanza sparisce.
static func vanish_distance(watching_from: float) -> float:
	return maxf(VANISH_MIN, watching_from * VANISH_FACTOR)


## Per quanti secondi si lascia guardare.
static func look_limit(dread: float) -> float:
	return lerpf(LOOK_SHORT, LOOK_LONG, clampf(dread, 0.0, 1.0))


## Secondi reali prima di ricomparire.
static func rest_seconds(dread: float, rng: RandomNumberGenerator) -> float:
	var base := lerpf(REST_LONG, REST_SHORT, clampf(dread, 0.0, 1.0))
	return base * (1.0 + rng.randf_range(-REST_JITTER, REST_JITTER))


## L'hai guardato per `looked` secondi: conta come visto?
static func counts_as_seen(looked: float) -> bool:
	return looked >= SEEN_AFTER


## L'hai visto davvero: sale la paura e resta scritto quando.
static func on_seen(state: StalkerState, now: float) -> void:
	state.sightings += 1
	state.last_seen_hour = now
	state.dread = minf(1.0, state.dread + SEEN_DREAD)


## Ore da quando l'hai visto l'ultima volta (INF se mai).
static func hours_since_seen(state: StalkerState, now: float) -> float:
	if state == null or state.last_seen_hour <= StalkerState.NEVER * 0.5:
		return INF
	return now - state.last_seen_hour


## Questa volta chiama con la voce di un altro?
static func wants_mimic(state: StalkerState, rng: RandomNumberGenerator) -> bool:
	return state.dread >= MIMIC_FROM and rng.randf() < MIMIC_CHANCE


static func note_mimic(state: StalkerState) -> void:
	state.mimicked += 1


## La frase da far leggere: la voce di uno che conosci (nomi brevi), o la tua.
static func mimic_line(names: Array[String], rng: RandomNumberGenerator) -> String:
	if names.is_empty():
		return MIMIC_SELF
	var who := names[rng.randi() % names.size()]
	return MIMIC_LINES[rng.randi() % MIMIC_LINES.size()].replace("{chi}", who)


## Questa volta si fa trovare davanti, vicino? Una volta per notte, a paura alta.
static func wants_front(state: StalkerState, now: float, rng: RandomNumberGenerator) -> bool:
	return state.dread >= FRONT_FROM and state.front_night != night_of(now) and rng.randf() < FRONT_CHANCE


static func note_front(state: StalkerState, now: float) -> void:
	state.front_night = night_of(now)


## Un punto a `dist` metri dietro le spalle di chi guarda verso `forward` (solo in
## pianta, y = quello di `from`), girato a caso nello spicchio BEHIND_SPREAD_DEG.
static func spot_behind(from: Vector3, forward: Vector3, dist: float, rng: RandomNumberGenerator) -> Vector3:
	var back := Vector3(-forward.x, 0.0, -forward.z)
	if back.length_squared() < 0.0001:
		back = Vector3.BACK
	back = back.normalized().rotated(Vector3.UP, deg_to_rad(rng.randf_range(-BEHIND_SPREAD_DEG, BEHIND_SPREAD_DEG)))
	return from + back * dist


## Un punto a `dist` metri davanti, appena di lato.
static func spot_ahead(from: Vector3, forward: Vector3, dist: float, rng: RandomNumberGenerator) -> Vector3:
	var ahead := Vector3(forward.x, 0.0, forward.z)
	if ahead.length_squared() < 0.0001:
		ahead = Vector3.FORWARD
	ahead = ahead.normalized().rotated(Vector3.UP, deg_to_rad(rng.randf_range(-12.0, 12.0)))
	return from + ahead * dist


## `target` sta nel cono di vista (mezzo angolo `half_fov_deg`) di chi è in `eye` e
## guarda verso `forward`? I muri e gli alberi li controlla il corpo.
static func in_view(eye: Vector3, forward: Vector3, target: Vector3, half_fov_deg: float) -> bool:
	var to := target - eye
	if to.length_squared() < 0.0001:
		return true
	return forward.normalized().dot(to.normalized()) >= cos(deg_to_rad(half_fov_deg))
