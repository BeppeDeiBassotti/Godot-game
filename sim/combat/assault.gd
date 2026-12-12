class_name Assault
extends RefCounted
## Regole pure di cosa vuol dire, per la gente del paese, essere picchiati o vedere
## qualcuno che picchia (scheda 2, primo passo). Le chiama solo
## WorldState.report_hit(), la porta unica dei colpi tra persone (R6).
##
## Chi viene colpito perde stima e fiducia e reagisce secondo il carattere: chi ha
## fegato (impulsivo, diffidente, magari ce l'aveva già con te) risponde ai colpi,
## chi è mite scappa chiamando aiuto, gli altri ti cacciano via urlando. Chi
## guarda difende un amico se ha il coraggio, altrimenti scappa o ti avverte.
## Il fatto diventa un ricordo (`hit`, `knocked_out`) che pesa nella stima
## (MindMemory.JUDGED) e gira in paese come ogni voce.

## Verbi dei ricordi e loro peso.
const VERB_HIT := &"hit"
const VERB_KNOCKED_OUT := &"knocked_out"
const HIT_WEIGHT := -55.0
const KNOCKED_OUT_WEIGHT := -85.0
## Il primo colpo lascia il segno (anche nei valori di base), i successivi meno.
const FIRST_HIT_AFFECTION := -25.0
const FIRST_HIT_TRUST := -30.0
const HIT_AFFECTION := -8.0
const HIT_TRUST := -10.0
const WITNESS_AFFECTION := -15.0
const WITNESS_TRUST := -20.0
## Etichetta nella relazione: "mi ha messo le mani addosso" (cambia le battute).
const TAG := &"violent"
## Coraggio (vedi courage()): da qui in su risponde ai colpi, sotto FLEE_BELOW scappa.
const FIGHT_AT := 38.0
const FLEE_BELOW := 25.0
## Con meno salute di così chiunque scappa.
const FLEE_HEALTH := 30.0
## Chi colpisce con un'arma da fuoco fa crollare il coraggio di tutti.
const GUN_FEAR := 40.0
## Stima verso la vittima da cui un testimone la difende.
const DEFEND_REGARD := 20.0

## Battute di ripiego per le situazioni di frasario rissa_<grado>.
const SITUATIONS := {
	Hostility.Level.WARNING: &"rissa_avverte",
	Hostility.Level.HOSTILE: &"rissa_ostile",
	Hostility.Level.FLEEING: &"rissa_fuga",
	Hostility.Level.ATTACKING: &"rissa_attacca",
}
const LINES := {
	&"rissa_avverte": "Ehi! Giù le mani, o chiamo gente!",
	&"rissa_ostile": "Fuori di qui, delinquente! Fuori!",
	&"rissa_fuga": "Aiuto! Aiuto, mi ammazza!",
	&"rissa_attacca": "Ah sì? Adesso te le do io!",
	&"rissa_difende": "Lascialo stare, vigliacco!",
	&"rissa_a_terra": "Ugh...",
}


## Quanto fegato ha `p` contro chi l'ha colpito adesso (circa 0..80): prima di tutto
## il coraggio (Personality.courage), poi l'impulsività e la diffidenza; chi è molto
## socievole cerca aiuto invece di menare, un rancore (stima negativa) dà la carica,
## poca salute e una pistola la tolgono. A carattere tutto 50 vale 40.
static func courage(p: Personality, regard: float, health: float, gun: bool, armed := false) -> float:
	var pp := p if p != null else Personality.new()
	var c := pp.courage * 0.45 + pp.impulsivity * 0.3 + (100.0 - pp.trust) * 0.15 - pp.sociability * 0.1
	c -= minf(regard, 0.0) * 0.2
	c += (health - 100.0) * 0.4
	if gun:
		c -= GUN_FEAR
	if armed:
		c += CombatRules.ARMED_COURAGE
	return c


## Impulsività da cui si tira fuori l'arma anche contro uno a mani nude.
const DRAW_IMPULSIVITY := 70.0


## Tira fuori l'arma che ha addosso? Se l'altro ne ha una in mano sì; contro uno a
## mani nude solo chi è molto impulsivo (gli altri rispondono con i pugni).
static func draws_weapon(p: Personality, other: AgentState) -> bool:
	var t := ArmedRules.Threat.NONE
	var held := ArmedRules.carried(other)
	if held != null:
		t = ArmedRules.threat_of(held.definition)
	if t != ArmedRules.Threat.NONE:
		return true
	return p != null and p.impulsivity >= DRAW_IMPULSIVITY


## Ha addosso un'arma da tirare fuori in una rissa (CombatRules.fighting_weapon).
static func is_armed(mind: NpcMind) -> bool:
	return mind != null and CombatRules.fighting_weapon(mind.agent.inventory) != null


## Il grado con cui reagisce chi è stato colpito.
static func reaction(p: Personality, regard: float, health: float, gun: bool, armed := false) -> Hostility.Level:
	if health < FLEE_HEALTH:
		return Hostility.Level.FLEEING
	var c := courage(p, regard, health, gun, armed)
	if c >= FIGHT_AT:
		return Hostility.Level.ATTACKING
	if c < FLEE_BELOW:
		return Hostility.Level.FLEEING
	return Hostility.Level.HOSTILE


## `victim` è stato colpito da `attacker_id`: stima, fiducia e grado di ostilità.
## Restituisce il grado che ha adesso (chi sta già menando non si calma per un colpo).
static func on_hit(victim: NpcMind, attacker_id: StringName, gun: bool) -> Hostility.Level:
	var rel := victim.relationship_with(attacker_id)
	if rel.has_tag(TAG):
		rel.adjust(HIT_AFFECTION, HIT_TRUST)
	else:
		rel.adjust_lasting(FIRST_HIT_AFFECTION, FIRST_HIT_TRUST)
		rel.add_tag(TAG)
	victim.awareness_of(attacker_id).alert(1.0)
	var level := reaction(victim.personality, victim.regard_for(attacker_id), victim.agent.condition.health, gun, is_armed(victim))
	set_level(rel, level)
	return rel.hostility as Hostility.Level


## `witness` ha visto `attacker_id` colpire `victim_id`.
static func on_witness(witness: NpcMind, attacker_id: StringName, victim_id: StringName, gun: bool) -> Hostility.Level:
	var rel := witness.relationship_with(attacker_id)
	if not rel.has_tag(TAG):
		rel.adjust_lasting(WITNESS_AFFECTION, WITNESS_TRUST)
		rel.add_tag(TAG)
	witness.awareness_of(attacker_id).alert(1.0)
	var c := courage(witness.personality, witness.regard_for(attacker_id), witness.agent.condition.health, gun, is_armed(witness))
	var level := Hostility.Level.WARNING
	if c < FLEE_BELOW or witness.agent.condition.health < FLEE_HEALTH:
		level = Hostility.Level.FLEEING
	elif witness.regard_for(victim_id) >= DEFEND_REGARD:
		level = Hostility.Level.ATTACKING if c >= FIGHT_AT else Hostility.Level.HOSTILE
	set_level(rel, level)
	return rel.hostility as Hostility.Level


## Chi ce l'aveva con `loser_id` lo vede a terra: smette di menare (resta ostile).
static func on_down(mind: NpcMind, loser_id: StringName) -> void:
	var rel: Relationship = mind.relationships.get(loser_id)
	if rel != null and rel.hostility == Hostility.Level.ATTACKING:
		rel.hostility = Hostility.Level.HOSTILE
		rel.hostility_hours_left = Hostility.DURATION_HOURS[Hostility.Level.HOSTILE]


## Imposta il grado di una rissa: sale sempre, e la paura (fuga) vince anche su
## ostile e aggressione. Il tempo riparte.
static func set_level(rel: Relationship, level: Hostility.Level) -> void:
	var current := rel.hostility as Hostility.Level
	if level == Hostility.Level.FLEEING or Hostility.rank(level) >= Hostility.rank(current):
		rel.hostility = level
		rel.hostility_hours_left = Hostility.DURATION_HOURS[level]


## Situazione di frasario per un grado (o &"" se non è un grado da rissa).
static func situation_for(level: Hostility.Level) -> StringName:
	return SITUATIONS.get(level, &"")
