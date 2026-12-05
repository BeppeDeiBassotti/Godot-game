class_name Clue
extends Resource
## Un indizio di un segreto (scheda 18): una cosa che il giocatore trova, vede, sente o
## si sente dire. È solo un modello: quali indizi ha trovato sta in PlayerKnowledge.clues.

enum Kind {
	ITEM,       ## un oggetto trovato o letto (ref = id dell'oggetto)
	PLACE,      ## una cosa guardata da vicino in un posto (ref = PlayerKnowledge.thing_id)
	OVERHEARD,  ## un discorso origliato (ref = situazione della chiacchiera)
	WITNESSED,  ## il padrone visto fare una cosa (ref = id dell'azione)
	TOLD,       ## una risposta o una confidenza del padrone (ref = id dell'argomento)
	TESTIMONY,  ## un altro abitante che racconta (ref = id di chi parla)
}
## Nomi a schermo (taccuino, F3).
const KIND_NAMES := {
	Kind.ITEM: "oggetto", Kind.PLACE: "posto", Kind.OVERHEARD: "origliato",
	Kind.WITNESSED: "visto", Kind.TOLD: "detto da lui", Kind.TESTIMONY: "detto da altri",
}

@export var id: StringName
@export var secret_id: StringName
@export var kind: Kind = Kind.ITEM
## A cosa si aggancia nel mondo (vedi Kind).
@export var ref: StringName
## Il luogo, quando serve (PLACE, WITNESSED); vuoto = ovunque.
@export var place: StringName
## Fascia oraria in cui vale (x = da, y = a, può passare la mezzanotte); 0,0 = sempre.
@export var hours: Vector2 = Vector2.ZERO
## Quanto pesa, 0–100 (SecretRules.level).
@export_range(0, 100) var strength: float = 30.0
## È una prova: si può mostrare, consegnare, rubare, distruggere.
@export var proof: bool = false
## Indizi che bisogna avere prima perché questo "parli".
@export var needs: Array[StringName] = []
## La riga che compare nel taccuino.
@export var note: String = ""


## Vale a quest'ora del giorno (0..24).
func valid_at(hour: float) -> bool:
	if hours == Vector2.ZERO:
		return true
	if hours.x <= hours.y:
		return hour >= hours.x and hour < hours.y
	return hour >= hours.x or hour < hours.y


## L'indizio "me l'ha fatto capire lui" di un segreto che non ne ha uno scritto.
static func hinted_id(secret: StringName) -> StringName:
	return StringName("accennato@%s" % secret)


## L'indizio "l'ho sentito dire" (una voce, o uno a cui è scappato).
static func heard_id(secret: StringName) -> StringName:
	return StringName("sentito@%s" % secret)


## L'indizio "l'ho visto io fare" di un segreto che non ne ha uno scritto per quell'azione.
static func seen_id(secret: StringName) -> StringName:
	return StringName("visto@%s" % secret)


## L'indizio "me l'ha detto lui" (una confessione vale sempre come saperlo).
static func confessed_id(secret: StringName) -> StringName:
	return StringName("confessato@%s" % secret)
