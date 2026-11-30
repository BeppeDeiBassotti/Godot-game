class_name Storylet
extends Resource
## Un piccolo evento del paese (es. "La campana"): dati, non codice. Dice quando può
## scattare (`conditions`) e cosa lascia (`effects`); se e quando scatta davvero lo
## decide il regista (DirectorLogic) guardando lo stato del paese. Un evento non comanda
## i corpi: lascia ricordi, umore, obiettivi, impegni. Lo stato vivo (quando è scattato)
## sta nel regista, non qui: la risorsa è un modello condiviso.
## Si scrivono in tools/build_storylets.gd, che genera data/storylets/*.tres.

## Divide = scuote il paese; unisce = ricuce; strano = né l'uno né l'altro, fa parlare.
enum Kind { DIVIDES, UNITES, STRANGE }

@export var id: StringName
@export var display_name: String
@export var kind: Kind = Kind.STRANGE
## Probabilità per ora di gioco che scatti quando le condizioni valgono, prima che il
## regista la pesi secondo lo stato del paese.
@export_range(0.0, 1.0) var chance: float = 0.2
## Scatta una volta sola nella partita.
@export var once: bool = false
## Giorni prima che possa scattare di nuovo.
@export var cooldown_days: float = 7.0
## Ore in cui il regista non fa scattare nient'altro dopo questo evento.
@export var rest_hours: float = 24.0
@export var conditions: Array[StoryCondition] = []
@export var effects: Array[StoryEffect] = []


## Vero se tutte le condizioni valgono adesso.
func can_trigger(minds: Dictionary, ctx: WorldContext, state: int) -> bool:
	return blocked_by(minds, ctx, state) == ""


## La prima condizione che non vale, detta in parole (per F3); "" se può scattare.
func blocked_by(minds: Dictionary, ctx: WorldContext, state: int) -> String:
	for c in conditions:
		if not c.holds(minds, ctx, state):
			return c.label()
	return ""


## Applica gli effetti alle menti. Restituisce le cose da far succedere nel mondo
## (un suono, per esempio), che esegue l'autoload Director: qui niente nodi.
func apply(minds: Dictionary, ctx: WorldContext) -> Array[Dictionary]:
	var world: Array[Dictionary] = []
	for e in effects:
		world.append_array(e.apply(minds, ctx))
	return world
