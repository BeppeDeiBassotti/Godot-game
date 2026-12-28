class_name PerceptionRules
extends RefCounted
## Regole pure della percezione (vista, luce, udito) usate dal corpo degli NPC
## (actors/npc/perception.gd). Niente nodi: il corpo misura distanze, angoli e
## ostacoli e passa qui i numeri; qui si decide quanto si vede e quanto si sente.
## Gli stessi stimoli si potranno usare per il giocatore, gli animali e l'allerta.

## Distanza massima di vista in pieno giorno, in metri.
const VIEW_DISTANCE := 16.0
## Cono visivo pieno (metà angolo, in gradi) e visione periferica (metà angolo).
const VIEW_HALF_ANGLE := 35.0
const PERIPHERAL_HALF_ANGLE := 75.0
## Con la coda dell'occhio si vede molto meno.
const PERIPHERAL_FACTOR := 0.25
## Raggio d'udito per un rumore pieno (noise_level = 1, corsa), in metri.
const HEARING_RADIUS := 12.0
## Chi dorme sente molto meno (e non vede).
const ASLEEP_HEARING := 0.35
## Accovacciati si è più piccoli: la vista "arriva" meno lontano.
const CROUCH_SIGHT := 0.55
## Luce minima di notte (luna, riflessi): al buio pesto non si vede quasi nulla.
const NIGHT_LIGHT := 0.08
## Dentro casa di giorno entra meno luce; con le luci accese si vede bene.
const INDOOR_DAY_FACTOR := 0.6
const LAMP_LIGHT := 0.85
## Raggio entro cui un luogo con proprietario conta come "la sua casa".
const HOUSE_RADIUS := 7.0
## Oltre questa differenza di quota (m) un luogo è a un altro piano.
const FLOOR_GAP := 1.5
## Al chiuso: oltre al soffitto, il corpo lancia WALL_DIRECTIONS raggi orizzontali lunghi
## WALL_PROBE metri e conta quanti trovano un muro. Sotto la gronda, fuori da una finestra,
## c'è il tetto sopra ma i muri sono solo da una parte: non è "dentro".
const WALL_DIRECTIONS := 8
const WALL_PROBE := 10.0
const ENCLOSED_MIN_WALLS := 5


## Luce del giorno 0..1 all'ora `hour` (stessa curva del sole di world/day_night.gd).
static func daylight(hour: float) -> float:
	var height := sin((fposmod(hour, 24.0) - 6.0) / 24.0 * TAU)
	return clampf(height * 2.0, NIGHT_LIGHT, 1.0)


## Luce sul bersaglio: all'aperto quella del giorno; in casa meno, oppure
## quella delle lampade se sono accese.
static func light_at(hour: float, indoor: bool, lamps_on: bool) -> float:
	var day := daylight(hour)
	if not indoor:
		return day
	if lamps_on:
		return maxf(day * INDOOR_DAY_FACTOR, LAMP_LIGHT)
	return maxf(day * INDOOR_DAY_FACTOR, NIGHT_LIGHT)


## Quanto l'osservatore vede il bersaglio, 0..1. `angle_deg` è l'angolo tra lo
## sguardo e la direzione del bersaglio; `occluded` = c'è un muro in mezzo.
## `attention` (0.5..1.5) viene dal carattere (vedi attention()).
static func sight(distance: float, angle_deg: float, light: float, crouching: bool, occluded: bool, p_attention := 1.0) -> float:
	if occluded:
		return 0.0
	var cone := 1.0
	if angle_deg > PERIPHERAL_HALF_ANGLE:
		return 0.0
	if angle_deg > VIEW_HALF_ANGLE:
		cone = PERIPHERAL_FACTOR
	var reach := VIEW_DISTANCE * clampf(light, 0.0, 1.0) * p_attention
	if crouching:
		reach *= CROUCH_SIGHT
	if reach <= 0.01 or distance >= reach:
		return 0.0
	return clampf(cone * (1.0 - distance / reach) * 1.5, 0.0, 1.0)


## Quanto l'osservatore sente il bersaglio, 0..1. `noise` è Character.noise_level().
static func hearing(distance: float, noise: float, asleep: bool, p_attention := 1.0) -> float:
	var radius := HEARING_RADIUS * clampf(noise, 0.0, 1.0) * p_attention
	if asleep:
		radius *= ASLEEP_HEARING
	if radius <= 0.01 or distance >= radius:
		return 0.0
	return 1.0 - distance / radius


## Attenzione 0.8..1.2 dal carattere: i curiosi notano di più.
static func attention(personality: Personality) -> float:
	if personality == null:
		return 1.0
	return lerpf(0.8, 1.2, personality.curiosity / 100.0)


## Al chiuso = soffitto sopra e muri attorno in almeno ENCLOSED_MIN_WALLS direzioni su
## WALL_DIRECTIONS (i numeri li misura il corpo, `CharacterMotion.update_house`).
static func is_indoor(has_ceiling: bool, walls_hit: int) -> bool:
	return has_ceiling and walls_hit >= ENCLOSED_MIN_WALLS


## Di chi è la casa in cui si trova `pos` (&"" = fuori o luogo pubblico). Il corpo
## dice se è al chiuso (`indoor`, c'è un soffitto sopra); qui si sceglie il luogo
## con proprietario più vicino entro HOUSE_RADIUS (R9: il luogo viene dalla posizione).
## Contano prima i luoghi dello stesso piano (entro FLOOR_GAP di quota): la camera di
## Nino sopra il bancone non fa del negozio casa sua. Una bottega pubblica aperta
## (`hour` = ora di gioco, negativa = non si guarda l'orario) allo stesso piano vale
## come un luogo di nessuno, e così un ufficio pubblico aperto (tag `pubblico`: comune,
## caserma, ambulatorio; la cella è sempre aperta): se è il più vicino, lì non si è in
## casa d'altri (il medico che abita sopra l'ambulatorio non vede intrusi giù in orario;
## alle tre di notte sì). Solo se
## al proprio piano non c'è niente si guarda agli altri piani (un solaio senza luoghi).
static func house_owner_at(pos: Vector3, places: Dictionary, indoor: bool, hour: float = -1.0) -> StringName:
	if not indoor:
		return &""
	var best: StringName = &""
	var best_dist := HOUSE_RADIUS
	var found_here := false
	var other: StringName = &""
	var other_dist := HOUSE_RADIUS
	for p: PlaceInfo in places.values():
		# una bottega aperta o un ufficio pubblico (comune, caserma, ambulatorio): lì non si
		# è in casa di chi abita di sopra
		var shop := p.owner_id == &"" and (p.has_tag(&"pubblico") or p.has_tag(&"bottega")) and (hour < 0.0 or p.is_open(hour))
		if p.owner_id == &"" and not shop:
			continue
		var d := Vector2(p.position.x - pos.x, p.position.z - pos.z).length()
		if absf(p.position.y - pos.y) <= FLOOR_GAP:
			if d < best_dist:
				best_dist = d
				best = p.owner_id
				found_here = true
		elif not shop and d < other_dist:
			other_dist = d
			other = p.owner_id
	return best if found_here else other
