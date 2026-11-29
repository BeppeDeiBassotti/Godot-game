class_name TimeWindowConsideration
extends Consideration
## 1 dentro una fascia oraria, 0 fuori (es. l'osteria è aperta dalle 11 a mezzanotte).
## Se close_hour < open_hour la fascia scavalca la mezzanotte (es. 22 -> 5).

@export_range(0, 24) var open_hour: float = 0.0
@export_range(0, 24) var close_hour: float = 24.0


func input(_mind: NpcMind, ctx: WorldContext) -> float:
	var h := fposmod(ctx.hour, 24.0)
	if open_hour <= close_hour:
		return 1.0 if h >= open_hour and h < close_hour else 0.0
	return 1.0 if h >= open_hour or h < close_hour else 0.0
