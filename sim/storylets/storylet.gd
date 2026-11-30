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
## I ruoli dell'evento (es. `chi`, `con_chi`): abitanti diversi, scelti tra quelli per
## cui valgono le condizioni che li nominano. Vuoto = un evento senza protagonisti.
@export var roles: Array[StringName] = []
@export var conditions: Array[StoryCondition] = []
@export var effects: Array[StoryEffect] = []


## Vero se tutte le condizioni valgono adesso per qualcuno.
func can_trigger(minds: Dictionary, ctx: WorldContext, state: int) -> bool:
	return try_cast(minds, ctx, state) != null


## Chi fa cosa: ruolo -> id dell'abitante, per la prima combinazione che soddisfa tutte
## le condizioni (in ordine casuale se c'è `rng`). Null se l'evento non può scattare;
## un dizionario vuoto se può e non ha ruoli.
func try_cast(minds: Dictionary, ctx: WorldContext, state: int, rng: RandomNumberGenerator = null) -> Variant:
	for c in conditions:
		if c.role == &"" and not c.holds(minds, ctx, state, {}):
			return null
	if roles.is_empty():
		return {}
	for cast in _casts(minds.keys(), rng):
		if _fits(cast, minds, ctx, state):
			return cast
	return null


## La prima condizione che non vale, detta in parole (per F3); "" se può scattare.
func blocked_by(minds: Dictionary, ctx: WorldContext, state: int) -> String:
	for c in conditions:
		if c.role == &"" and not c.holds(minds, ctx, state, {}):
			return c.label()
	if roles.is_empty() or try_cast(minds, ctx, state) != null:
		return ""
	# la condizione sui ruoli che nessuno soddisfa, o l'ultima se cadono insieme
	var casts := _casts(minds.keys(), null)
	for c in conditions:
		if c.role != &"" and not casts.any(func(cast: Dictionary) -> bool: return c.holds(minds, ctx, state, cast)):
			return c.label()
	return "le persone giuste insieme"


## Applica gli effetti alle menti. Restituisce le cose da far succedere nel mondo
## (un suono, una battuta), che esegue l'autoload Director: qui niente nodi.
func apply(minds: Dictionary, ctx: WorldContext, cast: Dictionary = {}) -> Array[Dictionary]:
	var world: Array[Dictionary] = []
	for e in effects:
		world.append_array(e.apply(minds, ctx, cast))
	return world


func _fits(cast: Dictionary, minds: Dictionary, ctx: WorldContext, state: int) -> bool:
	for c in conditions:
		if c.role != &"" and not c.holds(minds, ctx, state, cast):
			return false
	return true


## Tutti i modi di dare i ruoli ad abitanti diversi.
func _casts(ids: Array, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{}]
	for role in roles:
		var next: Array[Dictionary] = []
		for partial in out:
			for person: StringName in ids:
				if not partial.values().has(person):
					var cast := partial.duplicate()
					cast[role] = person
					next.append(cast)
		out = next
	if rng != null:
		for i in range(out.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t := out[i]
			out[i] = out[j]
			out[j] = t
	return out
