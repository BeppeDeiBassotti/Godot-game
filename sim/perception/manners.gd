class_name Manners
extends RefCounted
## Come un abitante prende il modo di fare di chi ha vicino (scheda 25, R4): uno che gli
## sta addosso, che gli sbarra la strada, che lo segue, che gli punta un'arma. Cose
## piccole, che un paese vero non ignora. Regole pure: il corpo (actors/npc/npc_manners.gd)
## misura distanze e secondi e chiede qui quando la misura è colma e cosa fare.
## Secondi veri, come Reflex: è roba del momento, non un ricordo. (Un'arma puntata resta
## anche un fatto per il paese, ma quello lo decide ArmedRules.)

enum Event { NONE, TOO_CLOSE, IN_THE_WAY, FOLLOWED, AIMED_AT }

## Addosso: più vicino di così, davanti a lui, per questi secondi (chi lo stima il doppio).
const CLOSE_METERS := 0.9
const CLOSE_SECONDS := 1.5
## In mezzo: lui vuole camminare e ce l'ha davanti entro questi metri, per questi secondi.
const WAY_METERS := 1.3
const WAY_SECONDS := 0.8
## Seguito: gli sta dietro entro questi metri mentre cammina, per questi secondi.
const FOLLOW_METERS := 6.0
const FOLLOW_SECONDS := 18.0
## Sotto la mira: l'arma puntata entro questi gradi e questi metri; ci mette questi
## secondi ad accorgersene (meno di un riflesso lento: è una cosa che gela).
const AIM_DEGREES := 10.0
const AIM_METERS := 20.0
const AIM_SECONDS := 0.35
## Dopo aver reagito, per questi secondi non ripete la stessa cosa.
const AGAIN_SECONDS := {Event.TOO_CLOSE: 8.0, Event.IN_THE_WAY: 6.0, Event.FOLLOWED: 40.0, Event.AIMED_AT: 6.0}
## Stima da cui uno è di casa: gli si perdona di stare vicino (il doppio del tempo) e
## non ci si chiede se ti segue.
const FRIEND_REGARD := 25.0
## Fegato (Assault.courage) da cui davanti alla mira uno sfida invece di supplicare.
const DEFIANT := 55.0

## Situazione di frasario per ogni cosa, con le battute di ripiego.
const SITUATIONS := {
	Event.TOO_CLOSE: &"modi_addosso",
	Event.IN_THE_WAY: &"modi_permesso",
	Event.FOLLOWED: &"modi_seguito",
}
const LINES := {
	&"modi_addosso": ["Oh, piano! Un po' d'aria.", "Mi sta sui piedi.", "Un passo indietro, per piacere."],
	&"modi_addosso_amico": ["Ehi, che c'è? Mi stai addosso.", "Oh, fammi respirare!"],
	&"modi_permesso": ["Permesso!", "Si sposti, devo passare.", "Con permesso, eh."],
	&"modi_seguito": ["Mi sta seguendo?", "Cos'ha da venirmi dietro?", "Ha bisogno di qualcosa, che mi viene dietro?"],
	&"modi_mira_paura": ["Non spari! La prego!", "Oddio, no! Metta giù!", "Calma, calma! Non ho fatto niente!"],
	&"modi_mira_sfida": ["Abbassa quell'arma.", "E adesso? Spari, se hai il coraggio.", "Mettila giù. Subito."],
}


## Secondi di pazienza prima di reagire a `event`, secondo la stima per chi lo fa.
static func patience(event: Event, regard: float) -> float:
	match event:
		Event.TOO_CLOSE:
			return CLOSE_SECONDS * (2.0 if regard >= FRIEND_REGARD else 1.0)
		Event.IN_THE_WAY:
			return WAY_SECONDS
		Event.FOLLOWED:
			return INF if regard >= FRIEND_REGARD else FOLLOW_SECONDS  # un amico che ti viene dietro non è un pedinatore
		Event.AIMED_AT:
			return AIM_SECONDS
	return INF


## Che cosa sta succedendo adesso tra `distance`, angoli e gesti (una cosa sola: la più
## grave). `ahead` = l'altro è davanti a lui (entro 60°), `behind` = alle sue spalle;
## `walking` = lui sta andando da qualche parte; `aimed` = l'altro mira con un'arma da
## fuoco entro AIM_DEGREES verso di lui; `sees` = lui lo vede.
static func happening(distance: float, ahead: bool, behind: bool, walking: bool, other_moving: bool, aimed: bool, sees: bool) -> Event:
	if aimed and sees and distance <= AIM_METERS:
		return Event.AIMED_AT
	if walking and ahead and distance <= WAY_METERS:
		return Event.IN_THE_WAY
	if not walking and ahead and distance <= CLOSE_METERS:
		return Event.TOO_CLOSE
	if walking and behind and other_moving and distance <= FOLLOW_METERS:
		return Event.FOLLOWED
	return Event.NONE


## La situazione di frasario per `event` (per la mira dipende dal fegato, per chi sta
## addosso dalla stima).
static func situation(event: Event, courage: float, regard: float) -> StringName:
	if event == Event.AIMED_AT:
		return &"modi_mira_sfida" if courage >= DEFIANT else &"modi_mira_paura"
	if event == Event.TOO_CLOSE and regard >= FRIEND_REGARD:
		return &"modi_addosso_amico"
	return SITUATIONS.get(event, &"")


## Fa un passo indietro? Chi gli sta addosso sì; davanti alla mira solo chi ha paura.
static func steps_back(event: Event, courage: float) -> bool:
	return event == Event.TOO_CLOSE or (event == Event.AIMED_AT and courage < DEFIANT)


## Cosa prova (per la nuvoletta): fastidio, perplessità, allarme.
static func feeling(event: Event) -> Reaction.Kind:
	match event:
		Event.TOO_CLOSE:
			return Reaction.Kind.PUZZLED
		Event.FOLLOWED:
			return Reaction.Kind.PUZZLED
		Event.AIMED_AT:
			return Reaction.Kind.ALARM
	return Reaction.Kind.NONE


static func fallback(s: StringName, rng: RandomNumberGenerator) -> String:
	var lines: Array = LINES.get(s, [])
	return String(lines[rng.randi() % lines.size()]) if not lines.is_empty() else ""
