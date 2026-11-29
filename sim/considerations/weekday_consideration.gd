class_name WeekdayConsideration
extends Consideration
## 1 nei giorni indicati, 0 negli altri (0 = lunedì ... 6 = domenica).
## Es. la messa grande solo la domenica, il lavoro di Giulia solo dal lunedì al venerdì.

@export var days: Array[int] = []


func input(_mind: NpcMind, ctx: WorldContext) -> float:
	return 1.0 if ctx.weekday() in days else 0.0
