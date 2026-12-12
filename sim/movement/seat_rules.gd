class_name SeatRules
extends RefCounted
## Le attività da seduti e cosa fa chi non trova da sedersi (logica pura; il corpo è
## actors/npc/npc_spot.gd). Scheda 24, A2: chi voleva sedersi e non trova una sedia
## libera, o non ci arriva, NON si siede per terra in mezzo alla stanza (l'utente lo vedeva
## come un abitante seduto sul nulla): resta in piedi, e mangia o beve in piedi.

const SEATED: Array[StringName] = [&"seduto", &"intagliare", &"giocare_carte", &"leggere", &"scrivere", &"portatile", &"mangiare_seduto", &"bere_seduto", &"mungere"]
## Cosa fa in piedi chi non ha trovato da sedersi (il resto: sta in piedi e basta).
## Chi non ha la sedia per intagliare armeggia in piedi (l'appuntato, che in casa non
## ha sedie, restava fermo e vuoto in cima alla sua scala per un'ora).
const STANDING_INSTEAD := {&"mangiare_seduto": &"mangiare", &"bere_seduto": &"bere", &"intagliare": &"armeggiare"}


## L'animazione di chi non ha un posto per `animation`: le attività in piedi si fanno lo
## stesso sul posto, quelle da seduti diventano in piedi.
static func without_seat(animation: StringName) -> StringName:
	if SEATED.has(animation):
		return STANDING_INSTEAD.get(animation, &"")
	return animation
