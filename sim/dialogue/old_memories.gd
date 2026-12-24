class_name OldMemories
extends RefCounted
## I ricordi lunghi nelle battute (logica pura, aiutante di WorldTalk): quello che il
## giocatore ha fatto giorni o settimane fa e che l'abitante si porta ancora dietro
## (MemoryStore: memoria lunga e segni). I fatti di oggi e di ieri li commenta già
## WorldTalk (`mondo_ricordo_*`); qui si sceglie UN fatto vecchio, e la sua famiglia
## diventa la situazione di frasario `passato_*`. Ogni fatto torna fuori di rado
## (EVERY_DAYS), e mai due fatti vecchi nello stesso giorno.
## Vedi docs/sistemi/dialoghi.md, "I ricordi lunghi".

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"passato_morto": "{quando} {chi} c'era ancora. Adesso no, e lo sappiamo tutti il perché.",
	&"passato_spari": "Da quando <<ha|hai>> sparato, {quando}, a ogni botto mi si ferma il cuore.",
	&"passato_botte": "{quando} mi <<ha|hai>> messo le mani addosso. Me lo ricordo ancora, <<sa|sai>>.",
	&"passato_botte_altri": "Io quello che <<ha|hai>> fatto a {chi}, {quando}, non me lo tolgo dalla testa.",
	&"passato_furto": "{quando} mi è sparita della roba. Quando <<la|ti>> vedo, conto quella che resta.",
	&"passato_minaccia": "{quando} mi <<ha|hai>> minacciato. Non me lo sono scordato.",
	&"passato_tradito": "{quando} mi <<aveva|avevi>> dato la <<sua|tua>> parola. Adesso so quanto vale.",
	&"passato_insulto": "Quello che mi <<ha|hai>> detto {quando} me lo ricordo parola per parola.",
	&"passato_bestia": "Quella bestia, {quando}. Le bestie non dimenticano chi fa loro del male. Io neanche.",
	&"passato_salvato": "Se sono qui a parlare è merito <<suo|tuo>>. È successo {quando}, e ci penso ogni giorno.",
	&"passato_aiuto": "Quello che <<ha|hai>> fatto per me {quando} non l'ho scordato.",
	&"passato_compagnia": "Ripensavo a quando siamo stati in compagnia, {quando}. Bella serata.",
	&"passato_abitudine": "Ormai <<passa|passi>> sempre. Quando non <<la|ti>> vedo, mi manca.",
	&"passato_perdonato": "Quello che è successo tra noi {quando} non conta più. Acqua passata.",
}
## Verbo del ricordo -> famiglia, quando la cosa è stata fatta a chi parla.
const TO_ME := {
	&"hit": &"passato_botte", &"knocked_out": &"passato_botte", &"nearly_killed": &"passato_botte",
	&"stole_from": &"passato_furto", &"entered_home": &"passato_furto", &"took_away": &"passato_furto",
	&"threatened": &"passato_minaccia", &"intimidated": &"passato_minaccia", &"blackmailed": &"passato_minaccia",
	&"betrayed_secret": &"passato_tradito", &"broke_promise": &"passato_tradito", &"stood_up": &"passato_tradito",
	&"insulted": &"passato_insulto", &"cursed_at": &"passato_insulto", &"accused": &"passato_insulto",
	&"hurt_animal": &"passato_bestia", &"killed_animal": &"passato_bestia",
	&"saved": &"passato_salvato", &"cured": &"passato_aiuto",
	&"helped": &"passato_aiuto", &"gave": &"passato_aiuto", &"comforted": &"passato_aiuto", &"lent_money": &"passato_aiuto", &"forgave_debt": &"passato_aiuto", &"did_quest": &"passato_aiuto",
	&"kept_company": &"passato_compagnia", &"chatted_nicely": &"passato_compagnia", &"amused": &"passato_compagnia", &"shared_interest": &"passato_compagnia",
}
## Lo stesso, per quello che ha fatto a qualcun altro o al paese.
const TO_OTHERS := {
	&"killed": &"passato_morto",
	&"nearly_killed": &"passato_botte_altri", &"knocked_out": &"passato_botte_altri",
	&"shot_in_village": &"passato_spari", &"shots_fired": &"passato_spari", &"blew_up": &"passato_spari",
}
## Le famiglie che non si perdonano da sole: niente "acqua passata".
const UNFORGIVEN: Array[StringName] = [&"passato_morto", &"passato_spari", &"passato_botte_altri"]
## Da quanti giorni un ricordo è "vecchio" (prima è ancora la cosa di ieri).
const OLD_DAYS := 3.0
## Ogni quanti giorni al massimo ritira fuori lo stesso fatto, e da che peso.
const EVERY_DAYS := 6
const MIN_WEIGHT := 8.0
## Un'abitudine bella torna fuori anche se ogni volta pesa poco.
const HABIT_MIN_WEIGHT := 3.0
## Con questa stima di oggi un torto vecchio è acqua passata.
const FORGIVES_FROM := 15.0
## Importanza (WorldTalk): sopra il tempo che fa, sotto le cose di oggi. Un segno passa
## la soglia dei riservati (WorldTalk.RESERVED_FROM), un dispetto no.
const IMPORTANCE := 22.0
const IMPORTANCE_PER_WEIGHT := 0.15
const TOLD_PREFIX := "passato|"


## Il fatto vecchio da tirare fuori adesso, o null.
static func talk_fact(mind: NpcMind, ctx: WorldContext, names: Dictionary = {}) -> TalkFact:
	for key: String in mind.told_player:
		if key.begins_with(TOLD_PREFIX) and int(mind.told_player[key]) == ctx.day:
			return null  # per oggi ha già ricordato abbastanza
	var best: Memory = null
	for m in mind.memory.memories:
		if not _worth_recalling(mind, m, ctx):
			continue
		if best == null or absf(m.emotional_weight) > absf(best.emotional_weight):
			best = m
	if best == null:
		return null
	var values := {"quando": when(ctx.total_hours() - best.game_time), "chi": MemoryText.name_of(best.object, names)}
	return TalkFact.make(&"passato", IMPORTANCE + IMPORTANCE_PER_WEIGHT * absf(best.emotional_weight), situation(mind, best), told_key(best), values)


## La famiglia del ricordo, com'è oggi: un torto per cui ha chiesto scusa, o di uno a cui
## adesso vuole bene, è acqua passata; una cosa bella rifatta tante volte è un'abitudine.
static func situation(mind: NpcMind, m: Memory) -> StringName:
	var family := family_of(m, mind.npc_id)
	if m.emotional_weight < 0.0 and not UNFORGIVEN.has(family) and not MemoryStore.is_mark(m) \
			and (m.apologized or mind.regard_for(AgentState.PLAYER_ID) >= FORGIVES_FROM):
		return &"passato_perdonato"
	if family == &"passato_compagnia" and MemoryStore.is_habit(m):
		return &"passato_abitudine"
	return family


static func family_of(m: Memory, npc_id: StringName) -> StringName:
	return TO_ME.get(m.verb, &"") if m.object == npc_id else TO_OTHERS.get(m.verb, &"")


static func told_key(m: Memory) -> String:
	return TOLD_PREFIX + m.key()


## "qualche giorno fa", "la settimana scorsa"… per quante ore sono passate.
static func when(hours: float) -> String:
	var days := hours / 24.0
	if days < 7.0:
		return "qualche giorno fa"
	if days < 14.0:
		return "la settimana scorsa"
	if days < 45.0:
		return "qualche settimana fa"
	return "mesi fa"


static func _worth_recalling(mind: NpcMind, m: Memory, ctx: WorldContext) -> bool:
	if m.subject != AgentState.PLAYER_ID or family_of(m, mind.npc_id) == &"":
		return false
	if ctx.total_hours() - m.game_time < OLD_DAYS * 24.0 and not (MemoryStore.is_habit(m) and m.emotional_weight > 0.0):
		return false
	if absf(m.emotional_weight) < (HABIT_MIN_WEIGHT if MemoryStore.is_habit(m) else MIN_WEIGHT):
		return false
	# chi maschera o nasconde quando è ferito non lo dice, a meno che sia un segno
	if m.emotional_weight < 0.0 and not MemoryStore.is_mark(m) \
			and (CharacterTraits.hides_hurt(mind.personality) or CharacterTraits.masks_feelings(mind.personality)):
		return false
	# con chi oggi gli sta sullo stomaco non fa il nostalgico
	if m.emotional_weight > 0.0 and mind.regard_for(AgentState.PLAYER_ID) < 0.0 and not MemoryStore.is_mark(m):
		return false
	var said: int = mind.told_player.get(told_key(m), -EVERY_DAYS)
	return ctx.day - said >= EVERY_DAYS
