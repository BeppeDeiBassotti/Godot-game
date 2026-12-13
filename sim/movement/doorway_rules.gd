class_name DoorwayRules
extends RefCounted
## Chi passa per primo da una porta (scheda 24, A2). Due abitanti che arrivano alla
## stessa porta da parti opposte si piantavano a metà, faccia a faccia, finché uno dei
## due non "chiedeva permesso" passando attraverso l'altro. Adesso la porta ha un turno:
## passa chi ci è arrivato per primo (o chi è già dentro il vano), l'altro si fa da parte
## fuori dal vano e aspetta che si liberi, come le persone. Logica pura: il turno lo tiene
## la porta (Door.claim), il corpo si scansa (NpcNavigation).

## Entro questa distanza (m, in pianta) dal centro del vano uno "sta passando".
const PASSING_RADIUS := 1.4
## Oltre questa distanza il turno di chi passava è finito.
const RELEASE_RADIUS := 2.0
## Chi aspetta si mette almeno a questa distanza dal centro del vano.
const WAIT_DISTANCE := 1.9
## Un turno dura al massimo tanto (s): poi la porta lo libera (chi lo teneva si è fermato
## nel vano a chiacchierare o si è incastrato) e chi aspetta passa.
const MAX_TURN_SECONDS := 5.0
## Chi aspetta da più di tanto (s) passa comunque (StuckTracker farà il resto).
const MAX_WAIT_SECONDS := 6.0


## Chi tiene il turno adesso, dato chi lo tiene (`holder`, &"" = nessuno) e chi lo chiede.
## Il turno resta a chi lo tiene finché è vicino al vano e non è scaduto.
static func holder_after(holder: StringName, holder_distance: float, held_for: float, asker: StringName) -> StringName:
	if holder == &"" or holder == asker:
		return asker
	if holder_distance > RELEASE_RADIUS or held_for > MAX_TURN_SECONDS:
		return asker
	return holder


## Chi va nella stessa direzione di chi ha il turno (era dalla stessa parte del vano quando
## il turno è cominciato) non aspetta: gli va dietro, come si esce in fila dall'osteria alla
## chiusura. Il turno serve solo a non piantarsi faccia a faccia tra chi entra e chi esce.
## I lati sono +1 / -1 rispetto al piano della porta; 0 = proprio nel vano, non si sa.
static func may_follow(holder_side: int, asker_side: int) -> bool:
	return holder_side != 0 and holder_side == asker_side


## Deve aspettare il suo turno? Solo chi sta per entrare nel vano (non chi ci è lontano),
## e solo finché non aspetta da troppo.
static func must_wait(asker_distance: float, has_turn: bool, waited: float) -> bool:
	return not has_turn and asker_distance <= WAIT_DISTANCE + 0.4 and waited < MAX_WAIT_SECONDS
