class_name AlarmAftermath
extends RefCounted
## Il dopo di un'emergenza (scheda 26, G4 seconda parte): per le ore in cui resta in
## guardia (AlarmBook.guard) un abitante ne parla. Con gli altri al posto del tempo che fa
## (Chatter: `tra_allarme`), con il giocatore se non sa chi è stato (WorldTalk:
## `dopo_non_si_sa`; chi sa che è stato lui ha già Offense, ExplainTalk e la paura), e col
## buio esce meno volentieri di casa (MoodRules.action_factor). Qui non c'è stato: quello
## che è successo lo tiene AlarmBook.after (npc_id -> {kind, place, hour}); le battute di
## ripiego stanno in WorldTalk.LINES e Chatter.LINES.

## Col buio, per chi è in guardia, quanto vale un'azione fuori da casa sua.
const NIGHT_OUT := 0.55
const DARK_FROM := 20.0
const DARK_TO := 6.0
## Quanto preme dirlo al giocatore (TalkFact.importance): più di un impegno, meno di
## un'arma in mano.
const IMPORTANCE := 48.0

const WHAT := {
	Alarm.KIND_SHOT: "hanno sparato in paese",
	Alarm.KIND_ANIMAL: "hanno ammazzato una bestia",
	Alarm.KIND_WOUND: "hanno ferito uno, in paese",
	Alarm.KIND_DEATH: "hanno ammazzato uno, in paese",
}


## Quello che `npc_id` si porta dietro adesso: {kind, place, hour}, o {} se è tranquillo.
static func record(book: AlarmBook, npc_id: StringName, now: float) -> Dictionary:
	if book == null or not book.on_guard(npc_id, now):
		return {}
	return book.after.get(npc_id, {})


## I segnaposto delle battute: {cosa} e {quando} ("oggi", "ieri", "l'altro giorno").
static func values(rec: Dictionary, now: float) -> Dictionary:
	var days := int(floorf(now / 24.0)) - int(floorf(float(rec.get("hour", now)) / 24.0))
	var when := "oggi" if days <= 0 else ("ieri" if days == 1 else "l'altro giorno")
	return {"cosa": String(WHAT.get(rec.get("kind", Alarm.KIND_SHOT), WHAT[Alarm.KIND_SHOT])), "quando": when}


## Sa (o crede di sapere) che è stato `who`: ne ha un ricordo pesante da quando è successo.
static func blames(mind: NpcMind, who: StringName, rec: Dictionary) -> bool:
	var since := float(rec.get("hour", 0.0)) - 0.05
	for m: Memory in mind.memory.about(who):
		if m.emotional_weight <= AlarmRules.FACT_WEIGHT and m.game_time >= since:
			return true
	return false


## Il fatto da dire al giocatore (WorldTalk.collect), o null: solo chi è in guardia e non
## pensa che sia stato lui.
static func talk_fact(mind: NpcMind, ctx: WorldContext) -> TalkFact:
	var now := ctx.total_hours()
	var rec := record(ctx.alarms, mind.npc_id, now)
	if rec.is_empty() or blames(mind, AgentState.PLAYER_ID, rec):
		return null
	return TalkFact.make(&"allarme", IMPORTANCE, &"dopo_non_si_sa", "dopo|%s" % rec.get("hour", 0.0), values(rec, now))


## Di cosa parla `a` con un altro abitante al posto del tempo che fa: {} se è tranquillo.
static func chatter_values(a: NpcMind, ctx: WorldContext) -> Dictionary:
	var now := ctx.total_hours()
	var rec := record(ctx.alarms, a.npc_id, now)
	return values(rec, now) if not rec.is_empty() else {}


## Col buio chi è in guardia sta più volentieri in casa: quanto vale per lui un'azione in
## `place` (1 = come sempre). `home`: il posto è casa sua.
static func night_factor(mind: NpcMind, ctx: WorldContext, home: bool, now: float) -> float:
	if home or ctx.alarms == null or not ctx.alarms.on_guard(mind.npc_id, now) or Terror.on_duty(mind):
		return 1.0
	var h := fposmod(ctx.hour, 24.0)
	return NIGHT_OUT if h >= DARK_FROM or h < DARK_TO else 1.0
