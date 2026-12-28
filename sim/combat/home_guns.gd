class_name HomeGuns
extends RefCounted
## Le armi che tre abitanti tengono in casa (richiesta dell'utente del 12/12/2026, schede in
## docs/personaggi/): la doppietta di Ernesto, il fucile di Tóni, la pistola di Don Livio.
## Ognuno la va a prendere per i suoi motivi, la punta a modo suo e, se serve, spara.
## L'arma è un oggetto vero in un mobile: se il giocatore gliel'ha portata via, resta senza.
## Logica pura: il corpo è actors/npc/npc_home_gun.gd, la colla autoload/world_home_guns.gd.
## Lo stato sta in mind.reaction_watch["home_gun"], salvato con la mente.

## Perché la prende: uno zombie vicino; una violenza contro i suoi o vicino a casa; un
## intruso in casa di notte; una sua bestia ferita; un segreto che sta per saltare fuori.
enum Motive { NONE, ZOMBIE, VIOLENCE, INTRUDER, BEAST, SECRET }
## Come la usa: avverte una volta; un colpo in aria e poi sul serio; trema e mira male.
enum Manner { WARN, AIR, TREMBLE }

const MOTIVE_NAMES := {
	Motive.NONE: "", Motive.ZOMBIE: "uno zombie", Motive.VIOLENCE: "difende i suoi",
	Motive.INTRUDER: "un intruso in casa", Motive.BEAST: "difende le bestie", Motive.SECRET: "difende un segreto",
}
## Di chi, che arma, in che mobile (container_id), come la usa, per quali motivi.
const GUNS := {
	&"ernesto": {"item": &"fucile", "kept": &"baule_ernesto", "manner": Manner.WARN,
		"motives": [Motive.ZOMBIE, Motive.VIOLENCE, Motive.INTRUDER]},
	&"toni": {"item": &"fucile", "kept": &"baule_toni", "manner": Manner.AIR,
		"motives": [Motive.ZOMBIE, Motive.VIOLENCE, Motive.INTRUDER, Motive.BEAST, Motive.SECRET]},
	&"don_livio": {"item": &"pistola", "kept": &"comodino_chiesa", "manner": Manner.TREMBLE,
		"motives": [Motive.SECRET]},
}
## Per quante ore di gioco resta sul chi vive dopo l'ultimo segno di pericolo (75 s veri).
const HOLD_HOURS := 0.5
## Non l'ha trovata al suo posto: per tante ore non torna a cercarla.
const MISSING_HOURS := 12.0
## Una violenza conta se è successa da meno di tanto, e così vicino a casa (metri).
const FRESH_HOURS := 1.0
const HOME_METERS := 45.0
## Di notte chi è in casa sua senza invito è un intruso.
const NIGHT_FROM := 22.0
const NIGHT_TO := 6.0
## Dopo l'avvertimento aspetta tanto (secondi veri), poi spara; chi gli viene addosso
## (metri) ne ha molto meno.
const WARN_SECONDS := 4.0
const RUSH_METERS := 3.5
const RUSH_SECONDS := 1.0
## Oltre questi metri non spara a una persona; a uno zombie sì, fin qui.
const PERSON_RANGE := 20.0
const ZOMBIE_RANGE := 25.0
## Un colpo ogni tanto (secondi veri).
const SHOT_EVERY := 1.6
## Chi si allontana di almeno tanto (metri al secondo) se ne sta andando: non gli spara.
const LEAVING_SPEED := 0.5
## Dispersione del colpo (gradi) a 0 metri e a PERSON_RANGE; chi trema molto di più.
const SPREAD_NEAR := 1.5
const SPREAD_FAR := 4.0
const TREMBLE_SPREAD := 3.0
## Il fatto di chi ha sparato per difendersi: si racconta, ma non è una colpa (peso 0).
const VERB_FIRED := &"fired_defending"

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"arma_prende": "[[Adesso basta. Vado a prendere quello che serve.|Aspettate qui. So io cosa ci vuole.]]",
	&"arma_avverte": "[[Fermo lì! <<Se ne vada|Vattene>>, o sparo!|Un altro passo e sparo!]]",
	&"arma_zombie": "[[Indietro, bestiaccia!|State dentro! A questo ci penso io!]]",
	&"arma_ripone": "[[È passata. La rimetto al suo posto.|Per oggi basta così.]]",
	&"arma_sparita": "[[Non c'è più! Me l'hanno portata via!|Dov'è? Era qui! Chi l'ha presa?]]",
}


static func owns(npc_id: StringName) -> bool:
	return GUNS.has(npc_id)


static func info(npc_id: StringName) -> Dictionary:
	return GUNS.get(npc_id, {})


static func manner(npc_id: StringName) -> Manner:
	return info(npc_id).get("manner", Manner.WARN) as Manner


## Il motivo per cui adesso `mind` andrebbe a prenderla. `sit`: "zombie" (ce n'è uno
## vicino a lui o a casa), "home" (posizione di casa), "player_home" (il giocatore è tra i
## suoi muri senza invito), "hour" (0..24), "secret" (il giocatore sta scoprendo la cosa
## che difende), "alarm" (Alarm che conosce, o null).
static func motive(mind: NpcMind, sit: Dictionary, now: float) -> Motive:
	if mind == null or not owns(mind.npc_id):
		return Motive.NONE
	var mine: Array = info(mind.npc_id)["motives"]
	if bool(sit.get("zombie", false)) and mine.has(Motive.ZOMBIE):
		return Motive.ZOMBIE
	if bool(sit.get("secret", false)) and mine.has(Motive.SECRET):
		return Motive.SECRET
	var hour := float(sit.get("hour", 12.0))
	if bool(sit.get("player_home", false)) and (hour >= NIGHT_FROM or hour < NIGHT_TO) and mine.has(Motive.INTRUDER):
		return Motive.INTRUDER
	var alarm: Alarm = sit.get("alarm")
	var from_alarm := _alarm_motive(mind, alarm, sit.get("home", Vector3.INF), now)
	return from_alarm if mine.has(from_alarm) else Motive.NONE


## Quello che sa dell'emergenza basta? Solo se sa chi è stato, è fresca, e tocca lui, i
## suoi, le sue bestie o casa sua. Una scazzottata tra altri no.
static func _alarm_motive(mind: NpcMind, alarm: Alarm, home: Vector3, now: float) -> Motive:
	if alarm == null or now - alarm.hour > FRESH_HOURS:
		return Motive.NONE
	var note := alarm.note_of(mind.npc_id)
	if note == null or note.culprit != AgentState.PLAYER_ID:
		return Motive.NONE
	if alarm.kind == Alarm.KIND_ANIMAL:
		return Motive.BEAST if note.victim == mind.npc_id or alarm.victim == mind.npc_id else Motive.NONE
	if note.victim != &"" and mind.family.has(note.victim):
		return Motive.VIOLENCE
	if alarm.is_minor():
		return Motive.NONE
	return Motive.VIOLENCE if note.victim == mind.npc_id or alarm.pos.distance_to(home) <= HOME_METERS else Motive.NONE


## C'è un pericolo adesso: resta sul chi vive (o ci si mette). Vero se è cominciato ora.
static func raise(mind: NpcMind, why: Motive, now: float) -> bool:
	if why == Motive.NONE or is_missing(mind, now):
		return false
	var fresh := active(mind, now) == Motive.NONE
	mind.reaction_watch["home_gun"] = {"motive": int(why), "until": now + HOLD_HOURS}
	return fresh


## Il motivo ancora vivo (NONE = tutto tranquillo).
static func active(mind: NpcMind, now: float) -> Motive:
	if mind == null:
		return Motive.NONE
	var row: Dictionary = mind.reaction_watch.get("home_gun", {})
	if row.is_empty() or now >= float(row.get("until", -INF)):
		return Motive.NONE
	return int(row.get("motive", 0)) as Motive


static func calm(mind: NpcMind) -> void:
	mind.reaction_watch.erase("home_gun")


## È andato a prenderla e non c'era.
static func not_found(mind: NpcMind, now: float) -> void:
	calm(mind)
	mind.reaction_watch["home_gun_missing"] = now + MISSING_HOURS


static func is_missing(mind: NpcMind, now: float) -> bool:
	return now < float(mind.reaction_watch.get("home_gun_missing", -INF))


## La sua arma, se ce l'ha addosso (null se è ancora nel mobile, o gliel'hanno presa).
static func carried(agent: AgentState, npc_id: StringName) -> ItemInstance:
	return find_in(agent.inventory, npc_id) if agent != null else null


static func find_in(inventory: Inventory, npc_id: StringName) -> ItemInstance:
	if inventory == null or not owns(npc_id):
		return null
	for item in inventory.items:
		if item != null and item.definition != null and item.definition.id == info(npc_id)["item"]:
			return item
	return null


## Spara adesso? `warned_for`: secondi dall'avvertimento; `leaving`: l'altro se ne va.
## A uno zombie subito. A una persona solo dopo l'avvertimento, e mai a chi se ne va.
static func may_fire(why: Motive, warned_for: float, distance: float, leaving: bool) -> bool:
	if why == Motive.NONE:
		return false
	if why == Motive.ZOMBIE:
		return distance <= ZOMBIE_RANGE
	if warned_for < 0.0 or leaving or distance > PERSON_RANGE:
		return false
	return warned_for >= (RUSH_SECONDS if distance <= RUSH_METERS else WARN_SECONDS)


## Il primo colpo lo tira in aria? Solo Tóni, e non per il segreto (il larice è lì vicino).
static func first_in_air(npc_id: StringName, why: Motive) -> bool:
	return manner(npc_id) == Manner.AIR and why not in [Motive.ZOMBIE, Motive.SECRET]


static func spread(npc_id: StringName, distance: float) -> float:
	var s := lerpf(SPREAD_NEAR, SPREAD_FAR, clampf(distance / PERSON_RANGE, 0.0, 1.0))
	return s * TREMBLE_SPREAD if manner(npc_id) == Manner.TREMBLE else s


## Sparare così è difendersi (il paese non gliene fa una colpa)? Per un segreto no.
static func is_defence(why: Motive, victim := &"") -> bool:
	if victim != &"" and victim != AgentState.PLAYER_ID:
		return false  # il colpo ha preso un altro: è un colpo come gli altri
	return why != Motive.NONE and why != Motive.SECRET


## Rimessa nel mobile, la ricarica con le cartucce che tiene lì (mai meno di quante ne aveva).
static func refill(gun: ItemInstance) -> void:
	var weapon := WeaponData.for_item(gun.definition.id)
	var fs := gun.firearm_for(weapon) if weapon != null else null
	if fs != null:
		fs.reserve = maxi(fs.reserve, weapon.start_reserve)


## Una riga per F3.
static func describe(mind: NpcMind, now: float) -> String:
	if not owns(mind.npc_id):
		return ""
	var place := "addosso" if carried(mind.agent, mind.npc_id) != null else "al suo posto"
	if is_missing(mind, now):
		place = "non la trova più"
	var why := active(mind, now)
	return "%s (%s)%s" % [info(mind.npc_id)["item"], place, " · la usa: " + String(MOTIVE_NAMES[why]) if why != Motive.NONE else ""]
