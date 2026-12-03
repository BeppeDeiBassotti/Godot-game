class_name HomeTheft
extends RefCounted
## Furti di cose che hanno un padrone: dai contenitori di casa sua (frigo,
## comodino, credenza) o raccolte da terra. Regole pure; la porta unica è
## WorldState.report_item_taken(), chiamata dal corpo dopo Inventory.transfer() (R6).
##
## - Se il padrone ti vede prenderla: reagisce secondo il carattere, più arrabbiato
##   che per il borseggio (è roba sua, magari in casa sua).
## - Se ti vede qualcun altro: lo ricorda, si fida meno di te e, se è amico della
##   vittima, ti avverte.
## - Se nessuno ti vede: il padrone se ne accorge quando torna a casa. Sospetta di chi
##   ha visto in casa sua nelle ore prima (quello di cui si fida meno), gli toglie
##   fiducia, lo racconta in giro e per qualche giorno tiene la porta chiusa a chiave.
##   Se l'oggetto torna al suo posto prima che se ne accorga, niente.

## Valore di `from` nei furti annotati in NpcMind.stolen_items.
const FROM_HOME := &"casa"
## Rabbia in più se ti vede prendere roba sua (vedi Hostility.anger()).
const HOME_ANGER := 15.0
## Una cosa portata via sotto i suoi occhi (afferrata, GrabRules): se entro queste ore
## di gioco non è tornata al suo posto, per il padrone è rubata.
const CARRIED_GRACE_HOURS := 1.0
## Si accorge che manca qualcosa dopo almeno quest'ora di gioco passata a casa.
const NOTICE_AT_HOME_AFTER := 1.0
## Sospetta di chi ha visto in casa sua entro queste ore prima del furto.
const SUSPECT_WINDOW_HOURS := 12.0
## Quanto perde il sospettato quando il furto viene scoperto.
const NOTICED_AFFECTION := -10.0
const NOTICED_TRUST := -20.0
## Per quanto tiene la porta chiusa a chiave dopo un furto (ore di gioco: 3 giorni).
const CAUTION_HOURS := 72.0
## Un testimone che vuole bene alla vittima almeno così si arrabbia di più.
const FRIEND_AFFECTION := 30.0
const WITNESS_AFFECTION := -10.0
const WITNESS_TRUST := -20.0
## Peso emotivo del ricordo: con un sospettato è una voce che gira di più.
const RUMOR_WEIGHT := -25.0
const RUMOR_WEIGHT_SUSPECT := -45.0


## Di chi è il furto: l'id dell'NPC padrone dell'oggetto, o &"" se non è un furto
## (oggetto di nessuno, tuo, di un contenitore, o che avevi già preso prima e posato).
## `npc_ids`: gli NPC che esistono (WorldState.minds).
static func victim_of(item: ItemInstance, taker_id: StringName, npc_ids: Dictionary) -> StringName:
	if item == null:
		return &""
	var owner := item.owner_id
	if owner == &"" or owner == taker_id or not npc_ids.has(owner):
		return &""
	# L'ultima riga della storia è il passaggio appena fatto: se prima era già
	# passato da lui, l'ha solo ripreso da terra.
	for i in item.history.size() - 1:
		if item.history[i].get("to", &"") == taker_id:
			return &""
	return owner


## Il padrone ti ha visto prendere la sua roba: reagisce come chi ti scopre a rubare.
static func seen_by_owner(owner: NpcMind, thief_id: StringName) -> Hostility.Level:
	return TheftRules.caught(owner, thief_id, HOME_ANGER)


## Un altro ti ha visto prendere roba di `victim_id`.
static func seen_by_bystander(witness: NpcMind, thief_id: StringName, victim_id: StringName) -> Hostility.Level:
	var rel := witness.relationship_with(thief_id)
	rel.adjust(WITNESS_AFFECTION, WITNESS_TRUST)
	rel.add_tag(&"thief")
	var level := Hostility.Level.WARNING if witness.regard_for(victim_id) >= FRIEND_AFFECTION else Hostility.Level.SUSPICIOUS
	Hostility.raise(rel, level)
	return level


## Nessuno ha visto: il padrone se ne accorgerà più tardi. `seen_taker`: il padrone ha
## visto chi se la portava via (una cosa afferrata): se non torna, sa chi è stato.
static func record(owner: NpcMind, item: ItemInstance, now: float, seen_taker: StringName = &"") -> void:
	owner.stolen_items[item.uid] = {"hour": now, "item": item.item_id, "suspect": &"", "from": FROM_HOME}
	if seen_taker != &"":
		owner.stolen_items[item.uid]["seen"] = seen_taker


## Furti in casa di cui il padrone si accorge adesso. `at_home`: è in casa sua;
## `still_there`: uid delle cose che ha ancora (addosso o nei suoi contenitori).
## Restituisce [{uid, item, suspect}] e applica sospetto, fiducia e prudenza.
static func newly_noticed(owner: NpcMind, now: float, at_home: bool, still_there: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for uid: int in owner.stolen_items.keys():
		var rec: Dictionary = owner.stolen_items[uid]
		if rec.get("from", &"") != FROM_HOME:
			continue
		if still_there.has(uid):
			owner.stolen_items.erase(uid)  # è tornato al suo posto prima che se ne accorgesse
			continue
		# portata via sotto i suoi occhi e non riportata: adesso è un furto, e sa di chi
		var seen := StringName(rec.get("seen", ""))
		if seen != &"":
			if now - float(rec["hour"]) < CARRIED_GRACE_HOURS:
				continue
			owner.stolen_items.erase(uid)
			TheftRules.caught(owner, seen, HOME_ANGER)
			out.append({"uid": uid, "item": rec["item"], "suspect": seen, "seen": true})
			continue
		if not at_home or now - float(rec["hour"]) < NOTICE_AT_HOME_AFTER:
			continue
		owner.stolen_items.erase(uid)
		# una patata, o una zappa che non sapeva nemmeno di avere: non ci fa caso (Ownership)
		if not Ownership.notices_missing(owner, ItemDefinition.find(StringName(rec["item"])), uid):
			continue
		var suspect := suspect_for(owner, float(rec["hour"]), now)
		if suspect != &"":
			var rel := owner.relationship_with(suspect)
			rel.adjust(NOTICED_AFFECTION, NOTICED_TRUST)
			rel.add_tag(&"suspected_thief")
			Hostility.raise(rel, Hostility.Level.SUSPICIOUS)
		if owner.household != null:
			owner.household.become_cautious(CAUTION_HOURS)
		out.append({"uid": uid, "item": rec["item"], "suspect": suspect})
	return out


## Di chi sospetta: fra quelli che ha visto in casa sua da SUSPECT_WINDOW_HOURS
## prima del furto fino ad adesso, quello di cui si fida meno (&"" = nessuno).
static func suspect_for(owner: NpcMind, theft_hour: float, now: float) -> StringName:
	var best: StringName = &""
	var best_trust := INF
	for id: StringName in owner.awareness:
		var seen: float = (owner.awareness[id] as Awareness).last_seen_in_house_hour
		if seen < 0.0 or seen < theft_hour - SUSPECT_WINDOW_HOURS or seen > now:
			continue
		var t := owner.trust_for(id)
		if t < best_trust:
			best_trust = t
			best = id
	return best


static func rumor_weight(suspect: StringName) -> float:
	return RUMOR_WEIGHT_SUSPECT if suspect != &"" else RUMOR_WEIGHT
