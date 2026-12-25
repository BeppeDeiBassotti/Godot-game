class_name TalkScene
extends Resource
## Una scena scritta a mano (scheda 19): un pezzo di dialogo con un abitante, scritto
## riga per riga, con scelte che pesano, strade diverse e finali che restano nel paese.
## È un dato (data/dialogue/scene/<id>.tres, scritto da tools/build_scenes.gd dai file
## in tools/scene/): per aggiungerne una non serve codice.
##
## Le scene non sostituiscono la simulazione: stanno sopra. Cominciano quando la
## simulazione dice che è il momento (`opens`), leggono solo quello che la simulazione
## sa (SceneGate), e tutto quello che cambiano passa dalle porte di sempre (SceneEffect).

## Come comincia.
const ON_GREETING := &"saluto"   ## al posto del saluto, quando il giocatore gli parla
const ON_ROW := &"riga"          ## una riga in più nel menu (`row`), quando vale `opens`
const ON_APPROACH := &"incontro" ## l'abitante viene incontro al giocatore (NpcApproach)
const STARTS: Array[StringName] = [ON_GREETING, ON_ROW, ON_APPROACH]

@export var id: StringName
## L'abitante della scena: è lui che parla dove `speaker` è vuoto.
@export var npc_id: StringName
## Gli altri abitanti che ci parlano: devono esserci anche loro perché cominci, e
## finché dura stanno fermi ad ascoltare.
@export var with: Array[StringName] = []
## Come la chiama il taccuino dopo che è successa.
@export var title: String
@export var starts: StringName = ON_GREETING
## Con ON_ROW: il testo della riga nel menu.
@export var row: String = ""
## Quando può cominciare: valgono tutte.
@export var opens: Array[SceneGate] = []
## Tra due scene pronte insieme comincia quella con il numero più alto.
@export var priority: int = 0
## Il primo momento.
@export var start: StringName
@export var beats: Array[SceneBeat] = []
## Il segreto attorno a cui gira (&"" = nessuno): serve alla tabella di copertura.
@export var secret_id: StringName = &""
## Non vuoto = la scena è scritta in Ink: battute e righe vengono da questo JSON
## (esportato da Inky), non da `beats` (InkSceneRun, SceneWords).
@export var ink_path: String = ""


func is_ink() -> bool:
	return ink_path != ""


func beat(beat_id: StringName) -> SceneBeat:
	for b in beats:
		if b != null and b.id == beat_id:
			return b
	return null


## I finali della scena, nell'ordine in cui sono scritti.
func endings() -> Array[StringName]:
	var out: Array[StringName] = []
	for b in beats:
		if b != null and b.is_ending() and not out.has(b.ending):
			out.append(b.ending)
	return out


## Può cominciare adesso? `values` come in SceneGate.holds(); una scena già finita
## (SceneGate.ENDING con la sua chiave) non ricomincia: lo dice SceneBook.can_open().
func is_open(values: Dictionary) -> bool:
	for who in with:
		if not SceneGate.make(SceneGate.PRESENT, who).holds(values):
			return false
	return SceneGate.all_hold(opens, values)
