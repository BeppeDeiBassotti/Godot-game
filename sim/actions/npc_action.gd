class_name NpcAction
extends Resource
## Un'azione che un NPC può scegliere. Generica e guidata dai dati:
## "mangiare all'osteria", "dormire a casa", "intagliare legno" sono tutte
## NpcAction con luogo, durata, bisogni soddisfatti e considerazioni diverse.

@export var id: StringName
@export var display_name: String
## Peso di base: moltiplica tutto il punteggio. Basso per le azioni di ripiego (es. idle).
@export var base_weight: float = 1.0
@export var considerations: Array[Consideration] = []
## Bonus per ora del giorno: x = ora/24, y = bonus 0..1.
## La routine è "gravità", non copione: alza il punteggio, non obbliga.
@export var routine_bonus: Curve
## Quanto pesa la routine: moltiplicatore finale = 1 + routine_strength * bonus.
@export var routine_strength: float = 4.0
## need_id -> punti recuperati per ora di gioco mentre l'azione è in corso.
@export var satisfies: Dictionary = {}
## Luogo dove l'azione si svolge (&"" = ovunque).
@export var target_place: StringName = &""
@export var duration_hours: float = 1.0


func score(mind: NpcMind, ctx: WorldContext) -> float:
	var s := base_weight
	for c in considerations:
		s *= c.evaluate(mind, ctx)
		if s <= 0.0:
			return 0.0
	if routine_bonus != null:
		s *= 1.0 + routine_strength * routine_bonus.sample(fposmod(ctx.hour, 24.0) / 24.0)
	return s * ctx.rng.randf_range(0.95, 1.05)  # rumore anti-robot


## Chiamata a ogni tick mentre l'azione è in corso e l'NPC è sul posto.
func perform(mind: NpcMind, delta_hours: float, _ctx: WorldContext) -> void:
	for key: Variant in satisfies:
		# Le chiavi possono arrivare dal .tres come String: normalizziamo.
		var need: Need = mind.needs.get(StringName(key))
		if need != null:
			need.satisfy(float(satisfies[key]) * delta_hours)
