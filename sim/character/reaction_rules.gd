class_name ReactionRules
extends RefCounted
## Da cosa nasce una reazione e cosa si sceglie di mostrare (logica pura). Il
## dialogo fotografa il rapporto prima e dopo ogni battuta (snapshot() + after());
## fuori dal dialogo watch() guarda a ogni tick se l'ostilità è salita o se ha
## sentito qualcosa di strano. Vedi docs/schede/10_facce_e_carattere.md, sezione 3.

## Soglie sui cambiamenti del rapporto in una battuta.
const LIKE_AFFECTION := 0.5
const ANGER_AFFECTION := -3.0
const ALARM_SUSPICION := 5.0
const TRUST_STEP := 1.0
## Ore di gioco entro cui la stessa reazione non si ripete fuori dal dialogo.
const WATCH_REPEAT_HOURS := 0.5


## Il rapporto con `other` adesso: quello che serve per capire come l'ha presa.
static func snapshot(mind: NpcMind, other: StringName) -> Dictionary:
	var r: Relationship = mind.relationships.get(other)
	return {
		"affection": r.affection if r != null else 0.0,
		"trust": r.trust if r != null else 0.0,
		"suspicion": r.suspicion if r != null else 0.0,
		"hostility": Hostility.rank(r.hostility) if r != null else 0,
	}


## Cosa prova, da quanto è cambiato il rapporto. `lied`: ha appena detto una bugia
## (chi mente prova allarme, anche se non lo dà a vedere).
static func felt_from(before: Dictionary, now_rel: Dictionary, lied: bool = false) -> Reaction.Kind:
	if lied:
		return Reaction.Kind.ALARM
	var d_aff := float(now_rel["affection"]) - float(before["affection"])
	var d_trust := float(now_rel["trust"]) - float(before["trust"])
	var d_susp := float(now_rel["suspicion"]) - float(before["suspicion"])
	if int(now_rel["hostility"]) > int(before["hostility"]) or d_aff <= ANGER_AFFECTION:
		return Reaction.Kind.ANGER
	if d_susp >= ALARM_SUSPICION:
		return Reaction.Kind.ALARM
	if d_trust <= -TRUST_STEP:
		return Reaction.Kind.TRUST_DOWN
	if d_aff >= LIKE_AFFECTION:
		return Reaction.Kind.LIKE
	if d_trust >= TRUST_STEP:
		return Reaction.Kind.TRUST_UP
	return Reaction.Kind.NONE


## Cosa sceglie di mostrare chi prova `felt`. Chi maschera (calcolatore, ambiguo,
## freddo e retto poco) mostra quello che gli conviene: un sorriso quando è in
## allarme, niente quando è arrabbiato o non si fida più. L'orgoglioso, ferito,
## fa finta di niente. Gli altri mostrano quello che provano.
static func shown_for(p: Personality, felt: Reaction.Kind) -> Reaction.Kind:
	if CharacterTraits.masks_feelings(p):
		match felt:
			Reaction.Kind.ALARM:
				return Reaction.Kind.LIKE
			Reaction.Kind.ANGER, Reaction.Kind.TRUST_DOWN:
				return Reaction.Kind.NONE
	if CharacterTraits.hides_hurt(p) and felt in [Reaction.Kind.ANGER, Reaction.Kind.TRUST_DOWN]:
		return Reaction.Kind.NONE
	return felt


## Registra una reazione nella mente (cosa prova; cosa mostra lo decide il carattere).
## Una reazione NONE non cancella quella di prima. Con `plain` il carattere non la copre:
## serve per gli spaventi del corpo (vedi `fright()`).
static func react(mind: NpcMind, felt: Reaction.Kind, toward: StringName, now: float, plain: bool = false) -> Reaction:
	if felt == Reaction.Kind.NONE:
		return null
	var r := Reaction.new()
	r.felt = felt
	r.shown = felt if plain else shown_for(mind.personality, felt)
	r.toward = toward
	r.at = now
	r.serial = (mind.reaction.serial if mind.reaction != null else 0) + 1
	mind.reaction = r
	return r


## Uno spavento del corpo: un colpo, uno sparo, un morto, un'arma puntata, la fuga.
## Qui nessuno riesce a fare il sorriso di comodo: anche chi di solito copre quello che
## prova (`CharacterTraits.masks_feelings`) mostra l'allarme. Il sorriso finto resta
## per le situazioni di parola (una bugia, una domanda scomoda).
static func fright(mind: NpcMind, toward: StringName, now: float) -> Reaction:
	return react(mind, Reaction.Kind.ALARM, toward, now, true)


## Dopo una battuta del dialogo: confronta il rapporto con la foto di prima.
static func after(mind: NpcMind, other: StringName, before: Dictionary, now: float, lied: bool = false) -> Reaction:
	return react(mind, felt_from(before, snapshot(mind, other), lied), other, now)


## A ogni tick, fuori dal dialogo: l'ostilità verso il giocatore è salita (un furto
## visto, un intruso) → rabbia o allarme; ha sentito qualcosa e si chiede chi c'è → ?.
## Lo stato di prima sta in `mind.reaction_watch`.
static func watch(mind: NpcMind, now: float) -> void:
	var player := AgentState.PLAYER_ID
	var w := mind.reaction_watch
	# I gradi si confrontano con `Hostility.rank()`: l'ordine dell'enum non è la gravità.
	var level: Hostility.Level = mind.hostility_toward(player)
	var hostility := Hostility.rank(level)
	# Chi passa a scappare (anche da "ostile", che vale di più) si spaventa: allarme.
	var starts_fleeing := level == Hostility.Level.FLEEING and int(w.get("level", 0)) != Hostility.Level.FLEEING
	if hostility > int(w.get("hostility", 0)) or starts_fleeing:
		var anger := level in [Hostility.Level.WARNING, Hostility.Level.HOSTILE, Hostility.Level.ATTACKING]
		if anger:
			react(mind, Reaction.Kind.ANGER, player, now)
		else:
			fright(mind, player, now)
	w["hostility"] = hostility
	w["level"] = int(level)
	var aw: Awareness = mind.awareness.get(player)
	var suspicious := aw != null and not aw.detected and aw.state() == Awareness.State.SUSPICIOUS
	if suspicious and not bool(w.get("suspicious", false)) and now - float(w.get("puzzled_at", -99.0)) >= WATCH_REPEAT_HOURS:
		react(mind, Reaction.Kind.PUZZLED, player, now)
		w["puzzled_at"] = now
	w["suspicious"] = suspicious
