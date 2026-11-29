class_name Consideration
extends Resource
## Un fattore dell'utility di un'azione. input() dà un valore 0..1,
## la Curve (modificabile nell'Inspector) lo trasforma nel punteggio finale.
## Se il punteggio è 0, l'azione è esclusa.

## Curva di risposta. Se vuota, il punteggio è l'input così com'è.
@export var curve: Curve


func evaluate(mind: NpcMind, ctx: WorldContext) -> float:
	var x := clampf(input(mind, ctx), 0.0, 1.0)
	if curve != null:
		return maxf(curve.sample(x), 0.0)
	return x


## Da sovrascrivere nelle sottoclassi.
func input(_mind: NpcMind, _ctx: WorldContext) -> float:
	return 1.0
