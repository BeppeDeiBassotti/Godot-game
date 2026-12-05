class_name Warmth
extends RefCounted
## I gesti gentili del giocatore verso un abitante, e quanto lo scaldano (logica pura).
##
## Prima l'affetto saliva poco e scendeva in fretta: tutti i gesti gentili avevano
## una sola attesa (il saluto la consumava e il complimento subito dopo non contava),
## e il guadagno tornava per metà verso la base in poche ore, mentre un torto è un
## ricordo che pesa per giorni. Adesso:
## - ogni GESTO ha la sua attesa (COOLDOWN): il saluto non mangia il complimento;
## - c'è un TETTO al giorno (DAILY_CAP), così parlare a raffica non compra nessuno (R10);
## - quello che si guadagna resta di più nella base (LASTING);
## - le cose belle diventano RICORDI come i torti (remember_kindness): un complimento
##   riuscito, una battuta, il suo argomento preferito, due belle chiacchiere, un regalo.
##   Rifatte in giorni diversi pesano sempre di più (fino a un tetto), nello stesso giorno
##   rinfrescano soltanto.
## Lo stato sta in NpcMind.warmth (salvato da MindSave). Vedi docs/sistemi/rapporti.md.

## Ore di attesa tra due guadagni dello stesso gesto. Chi non è qui usa DEFAULT_COOLDOWN.
const COOLDOWN := {
	&"saluto": 8.0,        # il primo saluto della mattina o della sera
	&"chiacchiera": 2.0,   # ripassare a fare due parole
	&"compagnia": 6.0,     # una bella conversazione intera
	&"tono_gentile": 4.0, &"tono_scherzo": 3.0, &"tono_diretto": 4.0,
	&"argomento": 0.5,     # ogni tema ha già il suo "una volta al giorno" (Interests)
	&"regalo": 0.0,        # i regali hanno il loro freno (GiftTalk)
	&"offerta": 0.0,       # una volta al giorno di suo (OfferTalk)
}
const DEFAULT_COOLDOWN := 1.0
## Affetto massimo che parole e gesti possono dare in un giorno (prima del carattere).
## I regali ne hanno uno loro, più alto (GIFT_DAILY_CAP).
const DAILY_CAP := 10.0
const GIFT_DAILY_CAP := 20.0
## Parte del guadagno che resta nella base dell'affetto (non torna indietro da sola).
const LASTING := 0.75
## Sotto questa soddisfazione i gesti gentili non scaldano (com'era prima).
const MIN_MOOD := 30.0
## Chiavi di NpcMind.warmth.
const DAY_KEY := &"giorno"
const TODAY_KEY := &"oggi"
const GIFTS_KEY := &"regali_oggi"
## Affetto di una bella conversazione intera (good_chat).
const GOOD_CHAT := 2.0

## I verbi dei ricordi belli, con il peso della prima volta, quanto cresce a ogni giorno
## nuovo e il tetto. Il peso positivo di un ricordo sul giocatore entra nella stima
## (MindMemory.JUDGED) come un torto, ma al contrario.
const KIND_MEMORIES := {
	&"complimented": {"first": 5.0, "step": 3.0, "cap": 15.0},
	&"amused": {"first": 4.0, "step": 3.0, "cap": 12.0},
	&"shared_interest": {"first": 8.0, "step": 4.0, "cap": 24.0},
	&"chatted_nicely": {"first": 4.0, "step": 2.0, "cap": 14.0},
}


## Fa crescere l'affetto verso il giocatore per il gesto `kind`. Restituisce quanto è
## salito davvero (0 se il gesto è ancora in attesa, se è di cattivo umore o se oggi
## ne ha già avuto abbastanza).
static func gain(mind: NpcMind, kind: StringName, amount: float, now: float) -> float:
	if amount <= 0.0 or mind.satisfaction < MIN_MOOD:
		return 0.0
	var last := float(mind.warmth.get(kind, -1000.0))
	if now - last < float(COOLDOWN.get(kind, DEFAULT_COOLDOWN)):
		return 0.0
	_roll_day(mind, now)
	var gift := kind == &"regalo"
	var key := GIFTS_KEY if gift else TODAY_KEY
	var room := (GIFT_DAILY_CAP if gift else DAILY_CAP) - float(mind.warmth.get(key, 0.0))
	var got := minf(amount, room)
	if got <= 0.0:
		return 0.0
	mind.warmth[key] = float(mind.warmth.get(key, 0.0)) + got
	mind.warmth[kind] = now
	# Il caloroso si scalda in fretta, il burbero poco (CharacterTraits).
	got *= CharacterTraits.chat_warmth(mind.personality)
	mind.relationship_with(AgentState.PLAYER_ID).warm(got, LASTING)
	mind.last_player_affection_gain = now
	return got


## Il gesto `kind` sarebbe ancora in attesa adesso?
static func waiting(mind: NpcMind, kind: StringName, now: float) -> bool:
	return now - float(mind.warmth.get(kind, -1000.0)) < float(COOLDOWN.get(kind, DEFAULT_COOLDOWN))


## Quanto affetto da parole e gesti può ancora dare oggi.
static func room_today(mind: NpcMind, now: float) -> float:
	_roll_day(mind, now)
	return maxf(0.0, DAILY_CAP - float(mind.warmth.get(TODAY_KEY, 0.0)))


## Il peso da dare al ricordo bello `verb` adesso: la prima volta "first", poi ogni
## giorno nuovo un po' di più, fino al tetto; lo stesso giorno quello di prima.
## `existing` è il ricordo che ha già (o null).
static func kindness_weight(mind: NpcMind, verb: StringName, existing: Memory, now: float) -> float:
	var spec: Dictionary = KIND_MEMORIES.get(verb, {"first": 4.0, "step": 2.0, "cap": 12.0})
	if existing == null or existing.emotional_weight <= 0.0:
		mind.warmth[_mem_key(verb)] = _day(now)
		return float(spec["first"])
	var key := _mem_key(verb)
	if float(mind.warmth.get(key, -1.0)) >= _day(now):
		return existing.emotional_weight
	mind.warmth[key] = _day(now)
	return minf(float(spec["cap"]), existing.emotional_weight + float(spec["step"]))


## Mette tra i fatti da ricordare della conversazione il gesto bello `verb`, con il
## peso che cresce giorno dopo giorno (kindness_weight). La memoria lo prende da
## RumorBus.report() come tutti gli altri fatti (R6).
static func remember_kindness(s: DialogueSession, verb: StringName, now: float) -> void:
	var existing := s.mind.memory.find_by_key("%s|%s|%s" % [AgentState.PLAYER_ID, verb, s.mind.npc_id])
	s.remember(verb, kindness_weight(s.mind, verb, existing, now))


static func _roll_day(mind: NpcMind, now: float) -> void:
	var day := _day(now)
	if float(mind.warmth.get(DAY_KEY, -1.0)) != day:
		mind.warmth[DAY_KEY] = day
		mind.warmth[TODAY_KEY] = 0.0
		mind.warmth[GIFTS_KEY] = 0.0


static func _day(now: float) -> float:
	return floorf(now / 24.0)


static func _mem_key(verb: StringName) -> StringName:
	return StringName("ricordo_" + String(verb))


## Qualche battuta filata liscia, senza niente di storto: due belle chiacchiere. Scalda
## un poco e resta come ricordo bello (al massimo una volta ogni COOLDOWN["compagnia"]).
static func good_chat(s: DialogueSession, now: float) -> void:
	if s.busy or waiting(s.mind, &"compagnia", now) or s.mind.satisfaction < MIN_MOOD:
		return
	if gain(s.mind, &"compagnia", GOOD_CHAT, now) > 0.0:
		remember_kindness(s, &"chatted_nicely", now)
