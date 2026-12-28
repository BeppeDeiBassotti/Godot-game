class_name Panic
extends RefCounted
## Il modo di andare nel panico di ognuno (Personality.panic_style, dalla bibbia dei
## personaggi). Il terrore lo fa nascere Terror; qui si decide dove uno si rifugia e
## come ci sta: Rosa raduna tutti all'osteria, Don Livio prega in chiesa, Michele
## sparisce nel bosco, Ernesto fa la guardia in casa. Logica pura: il rifugio è solo la
## meta di "stare al riparo" (MoodRules.HIDE_ID), la sceglie la mente e il corpo segue.
## Il rifugio fuori casa vale REFUGE_HOURS ore, poi va a casa come tutti. Sta in
## mind.reaction_watch["refuge"] (salvato con la mente).

const FLEE := &"scappa"
const LOCK_IN := &"si_chiude"
const HIDE := &"si_nasconde"
const VANISH := &"sparisce"
const SCREAM := &"urla"
const GATHER := &"raduna"
const PRAY := &"prega"
const PROTECT := &"protegge"
const STAND := &"fa_muro"
const ORDER := &"ordina_e_scappa"
const TREMBLE := &"affronta_tremando"
const RECOVER := &"panico_poi_soccorre"

## stile -> cosa fa, a parole (F3) e cosa gli si legge sopra la testa mentre sta al riparo.
const STYLES := {
	&"scappa": ["scappa a casa senza guardarsi indietro", "Stare chiuso in casa"],
	&"si_chiude": ["corre a casa e dà due mandate", "Stare chiuso in casa"],
	&"si_nasconde": ["si rannicchia in un angolo e aspetta", "Stare nascosto"],
	&"sparisce": ["sparisce nel bosco, non a casa", "Nascondersi nel bosco"],
	&"urla": ["urla, poi si chiude in casa con i suoi", "Stare chiuso in casa"],
	&"raduna": ["raduna tutti all'osteria e sbarra la porta", "Tenere tutti dentro l'osteria"],
	&"prega": ["corre in chiesa a pregare", "Pregare in chiesa"],
	&"protegge": ["si porta dietro i bambini e li tiene al sicuro", "Tenere i bambini al sicuro"],
	&"fa_muro": ["si pianta in casa a fare la guardia", "Fare la guardia in casa"],
	&"ordina_e_scappa": ["dà ordini a tutti e si chiude dentro per primo", "Stare chiuso in casa"],
	&"affronta_tremando": ["trema, ma va verso il pericolo", ""],
	&"panico_poi_soccorre": ["scappa, ma si riprende presto e torna da chi ha bisogno", "Stare chiuso in casa"],
}
## L'atteggiamento mentre sta al riparo (gli altri stanno come capita).
const POSES := {&"si_nasconde": &"accovacciato", &"sparisce": &"accovacciato", &"prega": &"pregare", &"fa_muro": &"guardarsi_intorno", &"raduna": &"guardarsi_intorno"}
const FOLLOWING := "Stare al riparo con gli altri"

const TAVERN := &"osteria"
const CHURCH := &"chiesa"
const WOODS := &"bosco"
## Per quante ore resta nel rifugio fuori casa.
const REFUGE_HOURS := 3.0
## All'osteria si raduna solo a queste ore: di notte ognuno è già a casa sua.
const TAVERN_FROM := 8.0
const TAVERN_TO := 23.5
## Entro questi metri chi è terrorizzato va dietro a chi raduna o protegge.
const FOLLOW_METERS := 18.0
## Chi va dietro a chi raduna: chi da solo scapperebbe a casa.
const FOLLOWERS: Array[StringName] = [FLEE, LOCK_IN, SCREAM, RECOVER]
## Chi si riprende presto ha paura per questa parte del tempo degli altri.
const RECOVER_SHARE := 0.4

const LINES := {
	&"panico_inizio": "[[Via! Via di qui!|Aiuto! Tutti dentro!|Scappate!]]",
}


static func style(mind: NpcMind) -> StringName:
	return mind.personality.panic_style if mind != null and mind.personality != null else &""


## Quanto dura il suo terrore per via dello stile.
static func hours_factor(mind: NpcMind) -> float:
	return RECOVER_SHARE if style(mind) == RECOVER else 1.0


## È appena andato nel panico per `cause` (lo chiama Terror.terrify): sceglie il rifugio.
static func begin(mind: NpcMind, cause: StringName, now: float) -> void:
	mind.reaction_watch.erase("refuge")
	mind.reaction_watch["panic_new"] = true
	var place := &""
	match style(mind):
		GATHER:
			var hour := fposmod(now, 24.0)
			if hour >= TAVERN_FROM and hour < TAVERN_TO and not mind.is_asleep():
				place = TAVERN
		PRAY:
			place = CHURCH
		VANISH:
			if cause != Terror.CAUSE_ZOMBIE:  # nel bosco ci sono proprio loro
				place = WOODS
	if place != &"":
		_take_refuge(mind, place, now, false)


## Vero una volta sola, subito dopo l'inizio del panico (WorldChecks: il grido, e chi va
## dietro a chi).
static func take_new(mind: NpcMind) -> bool:
	return mind.reaction_watch.erase("panic_new")


## Dove si rifugia adesso: il suo rifugio se ne ha uno, se no casa sua.
static func refuge(mind: NpcMind, now: float) -> StringName:
	var row: Dictionary = mind.reaction_watch.get("refuge", {})
	if not row.is_empty() and now < float(row.get("until", -INF)) and Terror.is_terrified(mind, now):
		return StringName(row["place"])
	return mind.home_place


## Il rifugio non è casa sua: finché dura la mente sceglie solo quello (choose_action).
static func is_away(mind: NpcMind, now: float) -> bool:
	return refuge(mind, now) != mind.home_place


## Ha trovato chiuso: ripiega su casa sua.
static func give_up_refuge(mind: NpcMind) -> void:
	mind.reaction_watch.erase("refuge")


## `other`, terrorizzato lì vicino, va dietro a `leader`? Se sì prende il suo rifugio.
## Chi raduna si porta dietro chi scapperebbe da solo; chi protegge i bambini, se non
## hanno un genitore accanto (`with_parent`).
static func follow(other: NpcMind, leader: NpcMind, now: float, with_parent := false) -> bool:
	if other == leader or not Terror.is_terrified(other, now) or not Terror.is_terrified(leader, now) or is_away(other, now):
		return false
	var goal := refuge(leader, now)
	if goal == &"" or goal == other.home_place:
		return false
	match style(leader):
		GATHER:
			if goal != TAVERN or not FOLLOWERS.has(style(other)):
				return false
		PROTECT:
			if with_parent or not Childhood.is_child(other):
				return false
		_:
			return false
	_take_refuge(other, goal, now, true)
	return true


static func leads(mind: NpcMind) -> bool:
	return style(mind) in [GATHER, PROTECT]


static func _take_refuge(mind: NpcMind, place: StringName, now: float, following: bool) -> void:
	mind.reaction_watch["refuge"] = {"place": String(place), "until": now + REFUGE_HOURS, "following": following}


## "Stare al riparo" a modo suo: la meta, le parole e l'atteggiamento.
static func hide_action(mind: NpcMind, now: float) -> NpcAction:
	var a := MoodRules.hide_action(refuge(mind, now))
	var how := style(mind)
	if bool((mind.reaction_watch.get("refuge", {}) as Dictionary).get("following", false)) and is_away(mind, now):
		a.display_name = FOLLOWING
		return a
	var at_home := not is_away(mind, now)
	if at_home and how in [GATHER, PRAY, VANISH]:
		return a  # il suo rifugio non c'è più: in casa, come tutti
	if STYLES.has(how) and STYLES[how][1] != "":
		a.display_name = STYLES[how][1]
		a.animation = POSES.get(how, &"")
	return a


## In casa sale fino al letto, lontano dalla porta? Chi fa la guardia resta di sotto.
static func goes_to_bed(mind: NpcMind, now: float) -> bool:
	return Terror.is_terrified(mind, now) and not is_away(mind, now) and style(mind) != STAND


static func describe(p: Personality) -> String:
	return String(STYLES[p.panic_style][0]) if p != null and STYLES.has(p.panic_style) else ""
