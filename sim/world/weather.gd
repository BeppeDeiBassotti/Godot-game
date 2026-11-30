class_name Weather
extends RefCounted
## Meteo del giorno: regola pura, deterministica (stesso giorno = stesso tempo), così
## lo leggono allo stesso modo il cielo (world/day_night.gd), la percezione degli NPC
## e in futuro dialoghi e salvataggio. Nessun nodo: solo il numero del giorno.

## sereno = cielo limpido; velato = cielo pallido e nebbia leggera; nebbioso = nebbia fitta.
enum Kind { SERENO, VELATO, NEBBIOSO }


## Meteo di un giorno: circa 45% sereno, 35% velato, 20% nebbioso.
## La prima giornata è sempre serena, così il giocatore arriva col sole.
static func for_day(day: int) -> Kind:
	if day <= 1:
		return Kind.SERENO
	var r: int = (day * 2654435761) % 100
	if r < 45:
		return Kind.SERENO
	if r < 80:
		return Kind.VELATO
	return Kind.NEBBIOSO
