class_name CallOut
extends RefCounted
## I dialoghi "forzati" (richiesta dell'utente del 15/12/2026): quelli che apre
## l'abitante, non il giocatore. Lo chiama da qualche metro, nello stesso locale, e la
## finestra si apre anche se non gli sta davanti: Pina dal bancone che lo vede salire le
## scale di casa sua (ThresholdTalk), l'appuntato che gli contesta un fatto (LawTalk), chi
## lo ferma dopo un allarme (AlarmTalk). Il giocatore resta fermo finché risponde, ma può
## sempre rompere il dialogo e passare all'azione (Esc o la riga apposta): è una scelta,
## con le sue conseguenze, non un incidente.
##
## Le regole sono qui; la finestra (ui/dialogue_box.gd) legge le distanze e chiama
## `walked_off` quando il giocatore se ne va senza rispondere. Vedi
## docs/sistemi/dialoghi.md, "Dialoghi forzati".

## Oltre questa distanza (m) un dialogo normale si chiude da solo.
const TALK_DISTANCE := 4.0
## Fin qui un abitante chiama il giocatore nello stesso locale (la voce alzata, un bancone in mezzo).
const CALL_DISTANCE := 9.0
## Un dialogo forzato resta aperto fin qui: le spinte di una rissa non lo chiudono.
const KEEP_DISTANCE := 11.0
## Quante volte l'appuntato riapre un colloquio che si è chiuso senza una risposta
## (non per scelta del giocatore) prima di procedere lo stesso.
const RETRIES := 4


## Può chiamarlo da dove si trova: nello stesso edificio e abbastanza vicino.
static func can_call(distance: float, same_building: bool) -> bool:
	return same_building and distance <= CALL_DISTANCE


## Il dialogo è stato aperto dall'abitante e aspetta ancora una risposta: la domanda
## sulle scale, "cosa ci fai qui?", il colloquio con l'appuntato, il "perché l'hai fatto?" dell'allarme.
static func pending(s: DialogueSession) -> bool:
	if s == null or s.over:
		return false
	return not s.threshold.is_empty() or not s.trespass.is_empty() or not s.alarm_ask.is_empty() \
			or (not s.law_ask.is_empty() and String(s.law_ask.get("outcome", "")) == "")


## Fino a che distanza resta aperta la finestra con questa conversazione.
static func keep_distance(forced: bool) -> float:
	return KEEP_DISTANCE if forced else TALK_DISTANCE


## Il giocatore ha chiuso (Esc) un dialogo forzato senza rispondere: ha tirato dritto.
## Restituisce la situazione della battuta che l'abitante gli grida dietro, o &"".
## - Sulle scale: come la riga "[Fai finta di niente e sali]" (ThresholdTalk.ignore).
## - In una stanza o nel cortile d'altri: come "[Fai finta di niente]" (TrespassTalk.ignore).
## - Con l'appuntato: è resistenza, come "Io con lei non vengo" (LawTalk.walk_off).
## - Dopo un allarme: non ha voluto spiegarsi; lo decide AlarmTalk come un "non rispondo".
static func walked_off(s: DialogueSession, ctx: WorldContext) -> StringName:
	if not pending(s):
		return &""
	if not s.threshold.is_empty():
		return ThresholdTalk.ignore(s, ctx)
	if not s.trespass.is_empty():
		return TrespassTalk.ignore(s, ctx)
	if not s.law_ask.is_empty():
		return LawTalk.walk_off(s)
	return &""


## La battuta di ripiego per una situazione restituita da `walked_off`.
static func fallback(situation: StringName) -> String:
	if ThresholdRules.LINES.has(situation):
		return ThresholdRules.LINES[situation]
	if TrespassTalk.LINES.has(situation):
		return TrespassTalk.LINES[situation]
	return LawTalk.LINES.get(situation, "Ehi!")
