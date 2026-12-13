class_name TheftRules
extends RefCounted
## Regole pure del furto dalle tasche di un NPC (borseggio). Il corpo
## (Character.steal_from) chiede qui se si può tentare e com'è andata; poi
## sposta l'oggetto con Inventory.transfer() e racconta il fatto con RumorBus.report() (R6).
##
## Si ruba solo accovacciati e senza essere stati visti. Chi sa già che sei in
## casa sua non si fa sorprendere. Ogni oggetto preso è un rischio: più l'NPC si
## è insospettito e più l'oggetto pesa, più è facile che si giri. Chi dorme si
## accorge di poco. Se ti scopre reagisce secondo il carattere (Hostility).
## Chi è a terra (rissa) non si accorge di niente: lo si deruba anche in piedi, ma
## quando si riprende e vede che gli manca qualcosa pensa a chi l'ha steso.

enum Result { OK, CAUGHT, NOT_CROUCHING, SEEN, KNOWS_YOU_ARE_HERE, HOSTILE, IN_HAND, NOT_THERE }

## Probabilità di base di farsi scoprire prendendo un oggetto (NPC sveglio, tranquillo).
const BASE_CATCH := 0.08
## Quanto il sospetto (Awareness.level 0..1) aumenta la probabilità.
const AWARENESS_CATCH := 0.7
## Ogni kg dell'oggetto aumenta la probabilità.
const WEIGHT_CATCH := 0.03
## Chi dorme si accorge molto meno.
const ASLEEP_FACTOR := 0.25
## Infilare una mano in tasca fa salire il sospetto.
const TOUCH_ALERT := 0.12
## Ore di gioco dopo cui la vittima si accorge che le manca l'oggetto.
const NOTICE_AFTER_HOURS := 3.0
## Se al momento del furto aveva già un po' di sospetto, poi penserà a te.
const SUSPECT_AWARENESS := 0.2
## Il portafoglio nelle tasche: pesa come un oggetto leggero. Il furto dei soldi si
## ricorda in stolen_items con questa chiave (non è un uid) e l'oggetto &"soldi".
const MONEY_WEIGHT := 0.2
const MONEY_KEY := -1
const MONEY_ITEM := &"soldi"
## Perdita di affetto e fiducia quando ti scopre.
const CAUGHT_AFFECTION := -30.0
const CAUGHT_TRUST := -40.0

## Messaggi a schermo per il giocatore.
const MESSAGES := {
	Result.OK: "",
	Result.CAUGHT: "Ti ha scoperto!",
	Result.NOT_CROUCHING: "Per rubare devi stare accovacciato (Ctrl).",
	Result.SEEN: "Ti sta guardando: non puoi rubare.",
	Result.KNOWS_YOU_ARE_HERE: "Sa che sei in casa sua: non puoi sorprenderlo.",
	Result.HOSTILE: "Non ti si avvicina più: non puoi rubare.",
	Result.IN_HAND: "Ce l'ha in mano o addosso: non si può prendere.",
	Result.NOT_THERE: "Non ce l'ha più.",
}


## Si può tentare? (prima di aprire le tasche e prima di ogni oggetto).
static func can_attempt(victim: NpcMind, thief_id: StringName, thief_crouching: bool) -> Result:
	if victim.is_knocked_out():
		return Result.OK
	if not thief_crouching:
		return Result.NOT_CROUCHING
	var rel: Relationship = victim.relationships.get(thief_id)
	if rel != null and rel.hostility in [Hostility.Level.HOSTILE, Hostility.Level.FLEEING, Hostility.Level.ATTACKING]:
		return Result.HOSTILE
	var aw: Awareness = victim.awareness.get(thief_id)
	if aw != null and aw.known_in_house != &"":
		return Result.KNOWS_YOU_ARE_HERE
	if aw != null and aw.detected:
		return Result.SEEN
	return Result.OK


## Probabilità di farsi scoprire prendendo `item`.
static func catch_chance(awareness_level: float, item_weight: float, asleep: bool) -> float:
	var p := BASE_CATCH + awareness_level * AWARENESS_CATCH + item_weight * WEIGHT_CATCH
	if asleep:
		p *= ASLEEP_FACTOR
	return clampf(p, 0.0, 0.95)


## Tenta di prendere `item` dalle tasche di `victim`. Aggiorna la mente della
## vittima (sospetto, relazione, ostilità, furti da notare) ma NON sposta l'oggetto:
## se il risultato è OK lo sposta il chiamante con Inventory.transfer().
static func attempt(victim: NpcMind, thief_id: StringName, thief_crouching: bool, item: ItemInstance, now: float, rng: RandomNumberGenerator) -> Result:
	var pre := can_attempt(victim, thief_id, thief_crouching)
	if pre != Result.OK:
		return pre
	if victim.agent == null or not victim.agent.inventory.has(item):
		return Result.NOT_THERE
	if victim.agent.slot_of(item) != &"":
		return Result.IN_HAND
	if victim.is_knocked_out():
		victim.stolen_items[item.uid] = {"hour": now, "item": item.item_id, "suspect": thief_id}
		return Result.OK
	var aw := victim.awareness_of(thief_id)
	var weight := item.definition.weight if item.definition != null else 1.0
	var chance := catch_chance(aw.level, weight, victim.is_asleep())
	aw.alert(TOUCH_ALERT * (ASLEEP_FACTOR if victim.is_asleep() else 1.0))
	if rng.randf() < chance:
		caught(victim, thief_id)
		return Result.CAUGHT
	victim.stolen_items[item.uid] = {"hour": now, "item": item.item_id, "suspect": thief_id if aw.level >= SUSPECT_AWARENESS else &""}
	return Result.OK


## Tenta di prendere i soldi dalle tasche di `victim` (tutti: il portafoglio è uno).
## Come attempt(), ma pesa poco; il furto da notare ha la chiave MONEY_KEY e l'oggetto
## &"soldi". Non sposta niente: se è OK il chiamante passa da Money.pay() (R6).
static func attempt_money(victim: NpcMind, thief_id: StringName, thief_crouching: bool, now: float, rng: RandomNumberGenerator) -> Result:
	var pre := can_attempt(victim, thief_id, thief_crouching)
	if pre != Result.OK:
		return pre
	if victim.agent == null or victim.agent.money <= 0:
		return Result.NOT_THERE
	if victim.is_knocked_out():
		victim.stolen_items[MONEY_KEY] = {"hour": now, "item": MONEY_ITEM, "suspect": thief_id}
		return Result.OK
	var aw := victim.awareness_of(thief_id)
	var chance := catch_chance(aw.level, MONEY_WEIGHT, victim.is_asleep())
	aw.alert(TOUCH_ALERT * (ASLEEP_FACTOR if victim.is_asleep() else 1.0))
	if rng.randf() < chance:
		caught(victim, thief_id)
		return Result.CAUGHT
	victim.stolen_items[MONEY_KEY] = {"hour": now, "item": MONEY_ITEM, "suspect": thief_id if aw.level >= SUSPECT_AWARENESS else &""}
	return Result.OK


## Chi, oltre alla vittima, si è accorto del ladro (Awareness.detected), sveglio e in
## piedi: sono i testimoni di un borseggio o di chi fruga nelle tasche di uno a terra.
static func bystanders(minds: Array, victim: NpcMind, thief_id: StringName, now: float = -1.0) -> Array[StringName]:
	var out: Array[StringName] = []
	for other: NpcMind in minds:
		if other == victim or other.npc_id == thief_id or other.is_asleep() or other.is_knocked_out():
			continue
		var aw: Awareness = other.awareness.get(thief_id)
		if aw != null and aw.watching(now):
			out.append(other.npc_id)
	return out


## La vittima ha visto il ladro con le mani nelle sue tasche: perde affetto e
## fiducia e reagisce secondo il carattere. Restituisce il grado di ostilità.
## `extra_anger`: gravità in più (rubare in casa sua vale di più del borseggio).
static func caught(victim: NpcMind, thief_id: StringName, extra_anger := 0.0) -> Hostility.Level:
	var aw := victim.awareness_of(thief_id)
	aw.alert(1.0)
	var rel := victim.relationship_with(thief_id)
	var level := Hostility.reaction_to_theft(victim.personality, rel.affection, rel.thefts_seen, extra_anger)
	rel.thefts_seen += 1
	rel.adjust(CAUGHT_AFFECTION, CAUGHT_TRUST)
	rel.add_tag(&"thief")
	Hostility.raise(rel, level)
	return level


## Furti di cui la vittima si accorge adesso (ore dopo): li toglie da quelli da
## notare e li restituisce ({uid, item, suspect}). Se aveva un sospetto su qualcuno,
## verso di lui diventa almeno sospettosa.
static func newly_noticed(victim: NpcMind, now: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for uid: int in victim.stolen_items.keys():
		var rec: Dictionary = victim.stolen_items[uid]
		if rec.get("from", &"") == HomeTheft.FROM_HOME:
			continue  # i furti in casa li nota HomeTheft, quando torna a casa
		if now - float(rec["hour"]) < NOTICE_AFTER_HOURS:
			continue
		victim.stolen_items.erase(uid)
		var suspect: StringName = rec["suspect"]
		if suspect != &"":
			Hostility.raise(victim.relationship_with(suspect), Hostility.Level.SUSPICIOUS)
		out.append({"uid": uid, "item": rec["item"], "suspect": suspect})
	return out
