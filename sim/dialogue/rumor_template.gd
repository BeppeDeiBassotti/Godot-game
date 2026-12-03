class_name RumorTemplate
extends Resource
## Una voce che il giocatore può inventare su qualcuno: "<persona> <verbo> <oggetto>".
## Diventa un ricordo falso (Memory.is_true = false) che gira per il paese.

const LISTENER := &"tu"

@export var verb: StringName
## Di solito una cosa o un luogo; `RumorTemplate.LISTENER` = chi ascolta ("ha un debole per lei").
@export var object: StringName
## Come la dice il giocatore. Segnaposto: {persona}.
@export var text: String
## Quanto è grave (peso emotivo del ricordo, -100..100).
@export_range(-100, 100) var emotional_weight: float = -40.0
## Per queste persone la "voce inventata" è in realtà vera (es. Ernesto va
## davvero di notte alla miniera): il ricordo nasce vero.
@export var true_for: Array[StringName] = []
## Non si può dire di un bambino (debiti, amori, l'osteria in vendita).
@export var adults_only: bool = false
## Solo di queste persone ha senso dirlo (vuoto = di chiunque): l'osteria la vende chi ce l'ha.
@export var only_for: Array[StringName] = []


## Ha senso dire questa cosa di `person` a `listener`? `ages`: id -> età (0 = non si sa).
func fits(person: StringName, listener: NpcMind, ages: Dictionary) -> bool:
	if not only_for.is_empty() and not only_for.has(person):
		return false
	if adults_only and Childhood.is_child_age(int(ages.get(person, 30))):
		return false
	if object == LISTENER:
		# "ha un debole per te" non si dice a un bambino, né di uno di famiglia
		if Childhood.is_child(listener) or listener.family.has(person):
			return false
	return true
