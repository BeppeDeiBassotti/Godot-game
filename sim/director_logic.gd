class_name DirectorLogic
extends RefCounted
## Il "regista" discreto: misura la tensione del paese e decide quale
## storylet far scattare. Logica pura, la usa l'autoload Director.

const BORED_TENSION := 20.0   # sotto: il paese è piatto, si spinge
const HIGH_TENSION := 70.0    # sopra: si frena
const TENSION_DECAY_PER_HOUR := 1.0

var tension: float = 0.0
var storylets: Array[Storylet] = []


## Chiamata una volta per ora di gioco. Attiva al massimo uno storylet.
func check(minds: Dictionary, ctx: WorldContext) -> Storylet:
	tension = maxf(tension - TENSION_DECAY_PER_HOUR, 0.0)
	if tension > HIGH_TENSION:
		return null
	for s in storylets:
		if s.is_available() and s.can_trigger(minds, ctx):
			# TODO(milestone 5): quando tension < BORED_TENSION preferire gli storylet più dirompenti.
			s.apply(minds, ctx)
			tension += s.tension
			return s
	return null
