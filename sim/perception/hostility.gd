class_name Hostility
extends RefCounted
## Ostilità a gradi di un NPC verso un altro personaggio: sospetto, avvertimento,
## ostile, fuga. Lo stato vive nella Relationship (hostility, hostility_hours_left,
## thefts_seen); qui ci sono le regole pure. "Ostile" vuol dire che ti segue, ti
## minaccia e non ti parla più; "ti aggredisce" (ATTACKING, dopo essere stato
## picchiato: vedi Assault) vuol dire che ti mena.

## ATTACKING è in fondo perché i gradi si salvano come numeri.
enum Level { NONE, SUSPICIOUS, WARNING, HOSTILE, FLEEING, ATTACKING }

## Ore di gioco che ogni grado dura prima di scendere di uno (se non succede altro).
const DURATION_HOURS := {
	Level.SUSPICIOUS: 24.0,
	Level.WARNING: 12.0,
	Level.HOSTILE: 6.0,
	Level.FLEEING: 3.0,
	Level.ATTACKING: 1.0,
}
## Dove si scende quando il tempo finisce.
const NEXT_LEVEL := {
	Level.SUSPICIOUS: Level.NONE,
	Level.WARNING: Level.SUSPICIOUS,
	Level.HOSTILE: Level.WARNING,
	Level.FLEEING: Level.SUSPICIOUS,
	Level.ATTACKING: Level.HOSTILE,
}
## Soglie di rabbia (vedi anger()).
const HOSTILE_AT := 65.0
const WARNING_AT := 45.0
## La prima volta che ti scopre non va oltre l'avvertimento ("ridammelo"), a meno che
## la rabbia non arrivi qui: a tutti si dà un'occasione di rimediare. Dalla seconda no.
const FURIOUS_AT := 95.0
## Chi è poco impulsivo e non abbastanza arrabbiato scappa (e lo racconta in giro).
const FLEE_MAX_IMPULSIVITY := 25.0
## Ogni furto già visto aggiunge rabbia.
const REPEAT_ANGER := 20.0

## Nomi a schermo (debug, indicatore).
const NAMES := {
	Level.NONE: "tranquillo",
	Level.SUSPICIOUS: "sospettoso",
	Level.WARNING: "ti avverte",
	Level.HOSTILE: "ostile",
	Level.FLEEING: "scappa se ti vede",  # un atteggiamento verso di te, non quello che fa adesso
	Level.ATTACKING: "ti aggredisce",
}
## Battute di ripiego quando il frasario non ha la situazione (hostility_<grado>).
const DEFAULT_LINES := {
	Level.SUSPICIOUS: "Mh. Ti tengo d'occhio.",
	Level.WARNING: "Ehi! Ridammelo subito, o lo sapranno tutti!",
	Level.HOSTILE: "Ladro! Sparisci da qui!",
	Level.FLEEING: "Aiuto! Al ladro!",
	Level.ATTACKING: "Adesso te le do io!",
}


## Quanto si arrabbia `personality` scoprendo un furto (0..~120): impulsivi e
## morali si arrabbiano di più, chi si fida e ti vuole bene di meno.
## `extra` è la gravità in più dell'offesa (es. rubare in casa sua, HomeTheft.HOME_ANGER).
static func anger(personality: Personality, affection: float, thefts_seen: int, extra := 0.0) -> float:
	var p := personality if personality != null else Personality.new()
	return p.impulsivity * 0.5 + p.morality * 0.3 + (100.0 - p.trust) * 0.2 \
		- affection * 0.3 + thefts_seen * REPEAT_ANGER + extra


## Il grado di reazione a un furto scoperto, secondo il carattere.
static func reaction_to_theft(personality: Personality, affection: float, thefts_seen: int, extra := 0.0) -> Level:
	var a := anger(personality, affection, thefts_seen, extra)
	if a >= HOSTILE_AT and (thefts_seen > 0 or a >= FURIOUS_AT):
		return Level.HOSTILE
	if a >= WARNING_AT:
		return Level.WARNING
	var imp := personality.impulsivity if personality != null else 50.0
	if imp <= FLEE_MAX_IMPULSIVITY:
		return Level.FLEEING
	return Level.SUSPICIOUS


## Porta la relazione almeno al grado `level` (un grado più alto non si abbassa;
## la fuga sostituisce sospetto e avvertimento ma non l'ostilità).
static func raise(rel: Relationship, level: Level) -> void:
	if level == Level.NONE:
		return
	var current: Level = rel.hostility as Level
	if level == current or rank(level) > rank(current) or (level == Level.FLEEING and rank(current) < rank(Level.HOSTILE)):
		rel.hostility = level
		rel.hostility_hours_left = DURATION_HOURS[level]


## Il tempo passa: ogni grado, finito il suo tempo, scende di uno.
static func tick(rel: Relationship, delta_hours: float) -> void:
	if rel.hostility == Level.NONE:
		return
	rel.hostility_hours_left -= delta_hours
	while rel.hostility != Level.NONE and rel.hostility_hours_left <= 0.0:
		var spare := -rel.hostility_hours_left
		rel.hostility = NEXT_LEVEL[rel.hostility]
		rel.hostility_hours_left = DURATION_HOURS.get(rel.hostility, 0.0) - spare


## Chi è ostile, in fuga o ti sta menando non si ferma a chiacchierare. Chi è solo
## ostile o spaventato ti lascia però spiegare, una volta per torto (ExplainTalk): lo
## decide chi apre il dialogo (Npc.interact).
static func refuses_talk(level: Level) -> bool:
	return level == Level.HOSTILE or level == Level.FLEEING or level == Level.ATTACKING


## Scende di un gradino adesso (le scuse prese a metà, ExplainTalk).
static func lower(rel: Relationship) -> void:
	if rel.hostility == Level.NONE:
		return
	rel.hostility = NEXT_LEVEL[rel.hostility]
	rel.hostility_hours_left = DURATION_HOURS.get(rel.hostility, 0.0)


## Gli passa del tutto (scuse accettate, roba rimessa a posto).
static func clear(rel: Relationship) -> void:
	rel.hostility = Level.NONE
	rel.hostility_hours_left = 0.0


## Quanto è grave un grado (la fuga vale come un avvertimento).
static func rank(level: Level) -> int:
	match level:
		Level.SUSPICIOUS: return 1
		Level.WARNING: return 2
		Level.FLEEING: return 2
		Level.HOSTILE: return 3
		Level.ATTACKING: return 4
	return 0
