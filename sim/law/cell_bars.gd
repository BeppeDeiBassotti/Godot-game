class_name CellBars
extends RefCounted
## Le sbarre della finestrella della cella e il muro delle tacche (logica pura). Il corpo
## è world/sbarre_cella.gd e world/tacche_cella.gd; lo stato (quanto sono forzate, quante
## tacche) sta in WorldState.fixtures (FixtureStates.levels) e si salva con i mobili.
## La colla con la legge (chi sente, l'evasione) è in autoload/world_law.gd.
##
## Le sbarre si forzano a strattoni (E): a mani nude ce ne vogliono tanti, con un
## attrezzo adatto in mano pochi. Ogni strattone fa rumore. Rotte, la finestrella si
## scavalca: chi era in cella è evaso. Vedi docs/sistemi/legge.md.

## Quanto vale uno strattone a mani nude (1 = sbarre divelte).
const BARE_HANDS := 1.0 / 14.0
## Con un attrezzo in mano: id dell'oggetto -> quanto vale uno strattone.
const TOOLS := {
	&"piccone": 0.25, &"mazza": 0.25, &"martello": 0.2, &"sega": 0.2, &"chiave_inglese": 0.15,
	&"accetta": 0.15, &"pala": 0.15, &"cacciavite": 0.12, &"tubo": 0.12, &"randello": 0.1,
	&"roncola": 0.1, &"machete": 0.1, &"coltello": 0.09,
}
## Secondi reali tra uno strattone e l'altro (il fiato).
const TUG_COOLDOWN := 0.6
## Da quanto sono forzate in su si vede che ballano.
const LOOSE := 0.35

## Il muro delle tacche: ogni tacca è un'ora di gioco passata a incidere e pensare.
const HOURS_PER_NOTCH := 1.0
## Più di così il muro non ne tiene (il disegno si ferma: le tacche contano lo stesso).
const MAX_DRAWN_NOTCHES := 40

## I pensieri di chi incide (a turno, dalla tacca): niente di utile, ma qualcosa da fare.
const THOUGHTS := [
	"Incidi una tacca col bordo di una moneta. Fuori qualcuno passa e non si ferma.",
	"Un'altra tacca. Conti le crepe del soffitto: diciassette, forse diciotto.",
	"Incidi una tacca e fischietti. L'eco della cella stona peggio di te.",
	"Una tacca. Ti chiedi chi ci è stato prima di te: sotto l'intonaco ce ne sono di vecchie.",
	"Un'altra tacca. Fuori dalla finestrella passa una nuvola a forma di pecora.",
	"Incidi una tacca storta. La rifai dritta. Il tempo passa lo stesso.",
]
## Il pensiero che fa notare la finestrella, la prima volta.
const FIRST_THOUGHT := "Incidi la prima tacca. Alzando gli occhi noti che le sbarre della finestrella sono arrugginite alla base."


## Quanto vale uno strattone con `item_id` in mano (&"" = mani nude).
static func tug_strength(item_id: StringName) -> float:
	return float(TOOLS.get(item_id, BARE_HANDS))


## Quanto sono forzate dopo uno strattone (mai sopra 1).
static func after_tug(level: float, item_id: StringName) -> float:
	return minf(1.0, level + tug_strength(item_id))


static func is_broken(level: float) -> bool:
	return level >= 1.0 - 0.0001


## Il suggerimento sulle sbarre.
static func hint(level: float, item_name: String) -> String:
	if is_broken(level):
		return "E: scavalca la finestrella"
	var with := " con %s" % item_name if item_name != "" else ""
	if level >= LOOSE:
		return "E: forza le sbarre%s (ballano: %d%%)" % [with, int(level * 100.0)]
	return "E: forza le sbarre%s" % with


## Quanti strattoni mancano con `item_id` in mano.
static func tugs_left(level: float, item_id: StringName) -> int:
	return int(ceilf(maxf(0.0, 1.0 - level) / tug_strength(item_id) - 0.0001))


## Il pensiero della tacca numero `n` (dalla prima, n = 1).
static func thought(n: int) -> String:
	if n <= 1:
		return FIRST_THOUGHT
	return THOUGHTS[(n - 2) % THOUGHTS.size()]


## "Sul muro ci sono 12 tacche." (o niente, se non ce ne sono).
static func notches_text(n: int) -> String:
	if n <= 0:
		return ""
	return "Sul muro c'è una tacca." if n == 1 else "Sul muro ci sono %d tacche." % n
