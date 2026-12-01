class_name ZombieScare
extends RefCounted
## Il paese e gli zombie (dopo la release 0.3). Gli zombie non hanno una mente, ma gli
## abitanti sì: chi ne vede uno scendere in paese ha paura, lo grida, corre a casa e
## si chiude dentro a chiave per un giorno e mezzo; chi sente gridare fa lo stesso,
## un po' meno spaventato. Il ricordo `saw_zombie` è un fatto di paese: gira come
## ogni voce e lo raccontano anche al giocatore (WorldTalk.PUBLIC).
## Regola pura: il corpo (actors/npc/npc_zombie_flight.gd) misura la distanza e chiama
## WorldState.report_zombie_seen(), che passa di qui.

## Il "chi" del ricordo: nessuno in particolare, "uno di quelli".
const ZOMBIE := &"zombie"
const VERB := &"saw_zombie"
## Da quanti metri un abitante sveglio vede uno zombie, di giorno, di notte e da dentro
## casa (dalla finestra, solo se è proprio sotto).
const SEE_DAY := 30.0
const SEE_NIGHT := 18.0
const SEE_INDOORS := 5.0
## Fin dove arriva il grido di chi l'ha visto.
const SHOUT_RADIUS := 35.0
## Ore di gioco di paura (corre a casa e non esce), un po' meno per chi ha solo sentito.
const PANIC_HOURS := 2.0
const HEARD_FACTOR := 0.6
## Porta chiusa a chiave per tanto (Household.become_cautious).
const CAUTIOUS_HOURS := 36.0
## Peso del ricordo e colpo all'umore per un carattere medio (chi ha solo sentito: metà).
const WEIGHT := -30.0
const MOOD := -12.0
## Lo stesso spavento non diventa dieci ricordi: uno ogni tanto, finché lo zombie è lì.
const REMEMBER_EVERY_HOURS := 6.0
## Ore notturne (per la vista).
const NIGHT_FROM := 20.0
const NIGHT_TO := 6.0
## Situazione di frasario facoltativa e battuta di ripiego di chi lo vede.
const SHOUT_SITUATION := &"zombie_visto"
const SHOUT_LINE := "[[Uno di quelli!|Madonna santa, è sceso uno di quelli!|Scappate! È sceso dal bosco!]] [[Tutti in casa!|Chiudete le porte!]]"


## Vede lo zombie a `dist` metri? Chi dorme o è a terra no.
static func sees(dist: float, hour: float, indoors: bool, asleep: bool) -> bool:
	if asleep:
		return false
	if indoors:
		return dist <= SEE_INDOORS
	var night := hour >= NIGHT_FROM or hour < NIGHT_TO
	return dist <= (SEE_NIGHT if night else SEE_DAY)


## `mind` ha visto (`saw`) o sentito gridare che c'è uno zombie. Restituisce true se è
## uno spavento nuovo (allora chi l'ha visto lo grida).
static func on_alarm(mind: NpcMind, saw: bool, place: StringName, now: float) -> bool:
	if mind == null or mind.is_knocked_out():
		return false
	var fresh := not is_panicking(mind, now)
	var hours := PANIC_HOURS * (1.0 if saw else HEARD_FACTOR) * _nerve(mind)
	mind.reaction_watch["zombie_until"] = maxf(float(mind.reaction_watch.get("zombie_until", -INF)), now + hours)
	if mind.household != null:
		mind.household.become_cautious(CAUTIOUS_HOURS)
	if now - float(mind.reaction_watch.get("zombie_noted_at", -INF)) >= REMEMBER_EVERY_HOURS:
		mind.reaction_watch["zombie_noted_at"] = now
		var factor := (1.0 if saw else 0.5) * _nerve(mind)
		var m := Memory.new()
		m.id = StringName("%s_%s_%d" % [ZOMBIE, VERB, int(now * 10.0)])
		m.subject = ZOMBIE
		m.verb = VERB
		m.place = place
		m.game_time = now
		m.emotional_weight = WEIGHT * factor
		m.is_true = true
		mind.memory.add(m)
		mind.agent.add_mood(MOOD * factor)
	if fresh:
		ReactionRules.react(mind, Reaction.Kind.ALARM, ZOMBIE, now)
	return fresh and saw


## Ha ancora paura (corre a casa, non esce).
static func is_panicking(mind: NpcMind, now: float) -> bool:
	return now < float(mind.reaction_watch.get("zombie_until", -INF))


## Chi è impulsivo (testa calda) se la fa passare prima, chi è posato e diffidente dopo:
## da 0.7 a 1.3.
static func _nerve(mind: NpcMind) -> float:
	if mind.personality == null:
		return 1.0
	return clampf(1.3 - float(mind.personality.impulsivity) / 100.0 * 0.6, 0.7, 1.3)


## Gli abitanti svegli che sentono il grido (`positions`: npc_id -> Vector3), tranne chi grida.
static func hearers(minds: Dictionary, positions: Dictionary, pos: Vector3, shouter: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in positions:
		var mind: NpcMind = minds.get(id)
		if id == shouter or mind == null or mind.is_asleep() or mind.is_knocked_out():
			continue
		if pos.distance_to(positions[id]) <= SHOUT_RADIUS:
			out.append(id)
	return out
