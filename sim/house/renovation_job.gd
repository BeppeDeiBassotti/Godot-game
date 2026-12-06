class_name RenovationJob
extends Resource
## Un lavoro sulla casa della zia (scheda 21): "rimettere le piode", "mettere i vetri".
## Contenuto, non codice: i lavori li scrive tools/build_renovation.gd in
## data/casa/<id>.tres. È un modello condiviso e non cambia durante il gioco: a che
## punto è ogni lavoro lo tiene HouseState, le regole sono in RenovationRules.

## In italiano minuscolo: &"tetto_piode", &"letto_telaio".
@export var id: StringName = &""
## Come si legge nel taccuino, in F3 e sul cantiere: "Rimettere le piode".
@export var label: String = ""
## La parte della casa: RenovationRules.AREAS (&"tetto", &"finestre", &"stufa", &"letto", &"acqua").
@export var area: StringName = &""
## Com'è adesso, prima del lavoro (quello che il giocatore legge guardando il cantiere).
@export_multiline var before_text: String = ""
## Com'è a lavoro finito.
@export_multiline var after_text: String = ""
## I lavori che vanno finiti prima di questo (id).
@export var requires: Array[StringName] = []
## Cosa serve e si consuma: id dell'oggetto -> quanti pezzi. Si portano al cantiere un
## po' alla volta (HouseState.delivered).
@export var materials: Dictionary = {}
## Gli attrezzi che bisogna avere addosso per lavorarci (id degli oggetti). Non si consumano.
@export var tools: Array[StringName] = []
## Ore di lavoro in tutto (di gioco).
@export var hours: float = 2.0
## Di queste, quante devono venire da un abitante che dà una mano (0 = si fa da soli):
## una pioda sul tetto qualcuno te la deve passare.
@export var min_help_hours: float = 0.0
## Chi è del mestiere: id dell'abitante -> quanto rende un'ora sua (1,5 = una e mezza).
## Gli altri adulti danno una mano lo stesso, a RenovationHelp.UNSKILLED.
@export var skilled: Dictionary = {}
## Come il giocatore chiede una mano per questo lavoro.
@export var ask_help: String = ""
## Intesa minima (DialogueSession.rapport()) perché uno dica di sì.
@export var help_rapport: float = 10.0
## Quante ore resta chi viene a dare una mano, in una volta.
@export var help_session: float = 2.0
## Cosa dà alla casa a lavoro finito: RenovationRules.EFFECTS (&"riparo", &"tepore",
## &"riposo", &"acqua") -> quanto (la somma di tutti i lavori di un effetto fa 1).
@export var effects: Dictionary = {}


## Quanti pezzi di `item_id` chiede (0 se non serve).
func needs(item_id: StringName) -> int:
	for key: Variant in materials:
		if StringName(key) == item_id:
			return int(materials[key])
	return 0


## Gli id dei materiali, in ordine alfabetico (le chiavi di un .tres possono essere String).
func material_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for key: Variant in materials:
		out.append(StringName(key))
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


## Quanto rende un'ora di `npc_id` su questo lavoro, se è del mestiere (0 se non lo è).
func skill_of(npc_id: StringName) -> float:
	for key: Variant in skilled:
		if StringName(key) == npc_id:
			return float(skilled[key])
	return 0.0


## Le ore che il giocatore può metterci di suo.
func solo_hours() -> float:
	return maxf(hours - min_help_hours, 0.0)
