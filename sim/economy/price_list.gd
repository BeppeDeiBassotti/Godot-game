class_name PriceList
extends Resource
## Il listino del paese (data/economia/prezzi.tres): quanto vale "di solito" ogni
## cosa, in euro interi, e quanti soldi ha in tasca ognuno all'inizio. È un dato, non
## codice: un prezzo nuovo è una riga qui. Quanto la vuole davvero un abitante lo
## dice Appraisal, partendo da questo prezzo.

const PATH := "res://data/economia/prezzi.tres"

## id dell'oggetto -> prezzo in euro (vince su tutto).
@export var by_item: Dictionary = {}
## tag -> prezzo in euro (se un oggetto ha più tag, vale il più alto).
@export var by_tag: Dictionary = {}
## Il prezzo di una cosa che non è in nessuna delle due tabelle.
@export var default_price: int = 2
## Le cose con questi tag non si vendono e non si comprano (ricordi, chiavi, soldi).
@export var not_for_sale_tags: Array[StringName] = []
## id dell'abitante -> euro in tasca all'inizio.
@export var purses: Dictionary = {}
## Euro in tasca al giocatore all'inizio.
@export var player_purse: int = 25

@export_group("Mestieri")
## id dell'azione -> quanto costa a chi la fa (il pranzo all'osteria, la spesa).
@export var action_costs: Dictionary = {}
## id dell'azione -> chi incassa (&"rosa" per l'osteria). Se manca, i soldi escono
## dal paese (la spesa giù a valle).
# TODO(milestone 0.7): la spesa va alla bottega quando arriva chi la tiene.
@export var action_payees: Dictionary = {}
## id dell'abitante -> {id dell'azione -> euro guadagnati ogni volta che la fa}.
@export var wages: Dictionary = {}
