class_name SceneBeat
extends Resource
## Un momento di una scena scritta a mano (scheda 19): chi parla, cosa dice, e poi o le
## righe tra cui il giocatore sceglie, o il momento che segue, o la fine.

## Chi parla al posto dell'abitante della scena.
const NARRATOR := &"narratore"  ## una riga di scena, in corsivo: cosa fa, cosa si vede

@export var id: StringName
## &"" = l'abitante della scena; un altro abitante presente; NARRATOR.
@export var speaker: StringName = &""
## La battuta, scritta a mano nella voce di chi parla. Valgono <<Lei|tu>>, {tuo_nome},
## ((maschile|femminile)); niente [[a|b]]: una scena si sente una volta sola.
@export_multiline var text: String
## La faccia che fa (Reaction: &"" = quella che ha).
@export var face: StringName = &""
## Le righe del giocatore. Vuoto = si va a `next`, o è un finale.
@export var choices: Array[SceneChoice] = []
## Senza righe: il momento che segue.
@export var next: StringName = &""
## Cosa succede arrivando qui.
@export var effects: Array[SceneEffect] = []
## Non vuoto = la scena finisce qui, con questo finale (SceneBook lo ricorda).
@export var ending: StringName = &""


static func make(beat_id: StringName, line: String, who: StringName = &"") -> SceneBeat:
	var b := SceneBeat.new()
	b.id = beat_id
	b.text = line
	b.speaker = who
	return b


func is_ending() -> bool:
	return ending != &""
