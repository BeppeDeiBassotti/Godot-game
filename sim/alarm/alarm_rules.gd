class_name AlarmRules
extends RefCounted
## L'algoritmo mentale dell'emergenza (scheda 26, regole pure): da quello che un abitante
## SA (AlarmNote) e dal suo carattere esce UNA parte: scappare, restare a guardare, andare
## a vedere, affrontare chi è stato, correre dall'autorità. Ogni parte ha un punteggio;
## vince il più alto. Non c'è un regista: chi sente gridare "ci vado io dall'appuntato"
## non ci va anche lui, e chi non l'ha sentito dire da nessuno ci pensa lui.

enum Role { NONE, FLEE, WATCH, CHECK, CONFRONT, WARN }
const ROLE_NAMES := {
	Role.NONE: "niente", Role.FLEE: "scappa e si chiude in casa", Role.WATCH: "resta a guardare",
	Role.CHECK: "va a vedere", Role.CONFRONT: "lo affronta", Role.WARN: "corre dall'autorità",
}
## Fin dove arriva un grido (metri).
const SHOUT_RADIUS := 30.0
## Quante volte al massimo uno grida per la stessa emergenza.
const MAX_SHOUTS := 3
## Secondi veri tra il fatto e la decisione, e tra la decisione e il grido: mai tutti
## nello stesso istante (scheda 25).
const DECIDE_SECONDS := Vector2(0.5, 1.6)
const SHOUT_SECONDS := Vector2(0.3, 0.9)
## Dopo queste ore di gioco senza che nessuno sia partito per la caserma, chi sa chi è
## stato ci ripensa: "non ci va nessuno? Ci vado io" (20 secondi veri).
const SECOND_THOUGHT_HOURS := 20.0 / GameTime.REAL_SECONDS_PER_GAME_HOUR
## "Ci va lui" vale per tanto: poi, senza notizie, non ci si fida più (4 minuti veri).
const WARNER_TRUST_HOURS := 240.0 / GameTime.REAL_SECONDS_PER_GAME_HOUR
## Oltre questi metri dal fatto, andare a vedere tira la metà.
## Per una scazzottata saputa da altri si mette in mezzo solo chi ha almeno questo affetto per la vittima.
const MINOR_FRIEND := 30.0
const FAR_METERS := 60.0
## Chi ha risposto con le mani va lo stesso a denunciare se è sceso sotto questa salute.
const BEATEN_HEALTH := 50.0
## Chi affronta uno con un'arma da fuoco in mano si ferma a questi metri e non va oltre;
## senza, gli va addosso da questi metri. Dopo STANDOFF_SECONDS a distanza lascia perdere.
const STANDOFF_METERS := 9.0
const CLOSE_IN_METERS := 7.0
const STANDOFF_SECONDS := 20.0
## Chi dorme entro questi metri da uno sparo si sveglia di soprassalto, e per queste ore
## di gioco non si rimette a letto.
const WAKE_METERS := 45.0
const WAKE_HOURS := 1.0
## L'autorità sul posto raccoglie le versioni di chi le sta entro questi metri.
const COLLECT_METERS := 12.0
## Il dopo: chi ha saputo di un'emergenza resta in guardia per queste ore di gioco (porta
## di casa a chiave anche di giorno, nervi tesi come di notte). Le cose da poco no.
const GUARD_HOURS := {&"sparo": 24.0, &"bestia": 24.0, &"ferito": 36.0, &"morto": 72.0}
## I modi di affrontare (confront_mode).
const MODE_STANDOFF := &"a_distanza"
const MODE_CHASE := &"lo_caccia"
const MODE_ATTACK := &"gli_va_addosso"
## Quanto fa paura, per quello che si sa dell'arma; e un colpo senza sapere altro.
const DANGER := {ArmedRules.Threat.NONE: 0.3, ArmedRules.Threat.TOOL: 0.45, ArmedRules.Threat.BLADE: 0.6, ArmedRules.Threat.GUN: 1.0}
const DANGER_UNSEEN_SHOT := 0.6
const DANGER_UNKNOWN := 0.5
## Ogni colpo in più dopo il primo, fino a questo tanto.
const DANGER_PER_SHOT := 0.1
const DANGER_SHOTS_MAX := 0.3
## Peso minimo (negativo) di un ricordo perché passi con il grido.
const FACT_WEIGHT := -15.0

## Battute di ripiego gridate (situazioni di frasario facoltative, stesso id).
## {colpevole}, {vittima}, {autorita}.
const LINES := {
	&"allarme_fuga": "[[Aiuto! {colpevole} ha un'arma! Via, via!|Scappate! È {colpevole}! Tutti dentro!|Madonna santa! {colpevole}! Scappate!]]",
	&"allarme_fuga_boh": "[[Sparano! Tutti dentro!|Hanno sparato! Via, in casa!|Oddio, sparano! Dentro, dentro!]]",
	&"allarme_avverto": "[[È stato {colpevole}! Corro a chiamare {autorita}!|Vado io da {autorita}! È stato {colpevole}!|{autorita}! Chiamo {autorita}! È {colpevole}!]]",
	&"allarme_affronto": "[[Ehi, {colpevole}! Fermo dove sei!|{colpevole}! Adesso basta!|Fermati, {colpevole}! Ti ho visto!]]",
	&"allarme_vado": "[[Hanno sparato! Vado a vedere!|Cos'è stato? Vado a vedere io.|Uno sparo! Veniva da là, vado.]]",
	&"allarme_guardo": "[[Cos'è stato?!|Avete sentito?|Ma che succede?]]",
	&"allarme_colto": "[[Sei stato tu! Hai ancora l'arma in mano!|{colpevole}! Con l'arma in mano! Sei stato tu!|Assassino! È stato {colpevole}!]]",
	&"allarme_chiede_teso": "[[Fermo lì. Cos'era quello sparo? E quell'arma?|Ehi! Hai sparato tu? Metti giù quell'arma.|Cosa ci fai con quella in mano? Chi ha sparato?]]",
	&"allarme_chiede_calmo": "[[Hai sentito anche tu? Hanno sparato! Hai visto chi è stato?|Ehi! Quello sparo... hai visto qualcosa?|Tu eri qui? Cos'è successo?]]",
	&"allarme_chiama": "[[Ehi! Fermo lì!|Ehi, tu! Aspetta!|Fermo! Devo chiederti una cosa.]]",
	&"allarme_niente": "[[Non c'è nessuno... eppure hanno sparato.|Mah. Qui non vedo niente.|Niente. Ma io uno sparo l'ho sentito.]]",
	&"allarme_scagiona": "[[Dice che non è stato lui! Cercate in giro!|Lui non c'entra! Chi ha sparato è ancora in giro!]]",
	&"allarme_denuncia": "{autorita}! [[Presto|Corra|Venga]]: è stato {colpevole}! [[L'ho visto io|In piazza|Ha un'arma]]!",
	&"allarme_denuncia_boh": "{autorita}! [[Presto|Corra]]: hanno sparato in paese!",
	&"allarme_saputo": "[[Ci penso io. Voi state in casa.|Dov'è adesso? Vado. Nessuno si muova.|{colpevole}, eh? Adesso lo sistemo io.]]",
}
## La battuta gridata per ogni parte presa.
const ROLE_LINES := {Role.FLEE: &"allarme_fuga", Role.WARN: &"allarme_avverto", Role.CONFRONT: &"allarme_affronto", Role.CHECK: &"allarme_vado", Role.WATCH: &"allarme_guardo"}


## Quanto fa paura l'emergenza per quello che `note` ne sa (0..1,3).
static func danger(note: AlarmNote, kind: StringName) -> float:
	var d := DANGER_UNKNOWN
	if note.threat != AlarmNote.UNKNOWN_THREAT:
		d = float(DANGER.get(note.threat, DANGER_UNKNOWN))
	elif kind == Alarm.KIND_SHOT:
		d = DANGER_UNSEEN_SHOT
	return d + minf(DANGER_PER_SHOT * float(maxi(note.shots - 1, 0)), DANGER_SHOTS_MAX)


## I punteggi di ogni parte per `mind`. `sit`: "authority" (chi è l'autorità, o &""),
## "distance" (metri dal fatto), "armed" (ha un'arma sua), "regard_victim" (affetto per la
## vittima, -100..100), "now" (ore di gioco).
static func scores(mind: NpcMind, note: AlarmNote, kind: StringName, sit: Dictionary) -> Dictionary:
	if Childhood.is_child(mind):
		return {Role.FLEE: 9.0}  # un bambino scappa, sempre
	if note.silenced:
		return {Role.FLEE: 9.0}  # minacciato: a casa, e zitto
	var p := mind.personality
	var c := (p.courage if p != null else 50.0) / 100.0
	var q := (p.curiosity if p != null else 50.0) / 100.0
	var imp := (p.impulsivity if p != null else 50.0) / 100.0
	var moral := (p.morality if p != null else 50.0) / 100.0
	var d := danger(note, kind)
	var authority: StringName = sit.get("authority", &"")
	var is_authority := authority != &"" and mind.npc_id == authority
	var now: float = sit.get("now", 0.0)
	var out := {Role.WATCH: 0.35}
	# scappare: più paura che fegato; averlo visto con i propri occhi pesa
	out[Role.FLEE] = 0.0 if is_authority else d * (1.0 - c) * 1.5 + (0.2 if note.source == AlarmNote.Source.SAW else 0.0)
	# andare a vedere: solo chi non sa chi è stato e non c'è già andato
	if not note.knows_who() and not note.checked:
		var check := 0.3 + c * 0.7 + q * 0.5 - d * 0.25 + (1.0 if is_authority else 0.0)
		if float(sit.get("distance", 0.0)) > FAR_METERS and not is_authority:
			check *= 0.5
		out[Role.CHECK] = check
	# affrontarlo: solo chi sa chi è; il fegato contro l'arma, l'affetto per la vittima,
	# un'arma propria contro un'arma da fuoco. Per l'autorità è il mestiere.
	if note.knows_who():
		var own := 0.5 if bool(sit.get("armed", false)) and d >= 1.0 else 0.0
		out[Role.CONFRONT] = c * 1.3 - d * 0.9 + imp * 0.2 + clampf(float(sit.get("regard_victim", 0.0)) / 100.0, 0.0, 1.0) * 0.4 + own + (2.0 if is_authority else 0.0)
	# una scazzottata non terrorizza nessuno (la paura di chi le ha prese la fa Assault), e
	# chi l'ha solo saputa si mette in mezzo solo se alla vittima vuole bene
	if bool(sit.get("minor", false)):
		out[Role.FLEE] = 0.0
		if note.source == AlarmNote.Source.TOLD and not is_authority and float(sit.get("regard_victim", 0.0)) < MINOR_FRIEND:
			out.erase(Role.CONFRONT)
	# avvertire l'autorità: se c'è, non lo sa già, e nessuno ha gridato che ci va lui; chi
	# sta menando o scappando ha altro da fare (sit "hold_warn", vedi holds_warn)
	if authority != &"" and not is_authority and not note.knows_warned and not bool(sit.get("hold_warn", false)):
		var someone_going := note.warner != &"" and note.warner != mind.npc_id and now - note.warner_hour <= WARNER_TRUST_HOURS
		if not someone_going:
			# un colpo e basta, senza sapere chi: l'appuntato l'avrà sentito anche lui
			out[Role.WARN] = (1.0 if note.knows_who() or note.victim != &"" else 0.3) + moral * 0.15
	return out


## La parte che `mind` si prende. Un pizzico di caso (`rng`) perché due caratteri uguali
## non facciano sempre la stessa cosa.
static func choose(mind: NpcMind, note: AlarmNote, kind: StringName, sit: Dictionary, rng: RandomNumberGenerator) -> Role:
	var all := scores(mind, note, kind, sit)
	var best := Role.WATCH
	var best_score := -INF
	for role: Role in all:
		var s := float(all[role]) + (rng.randf_range(-0.05, 0.05) if rng != null else 0.0)
		if s > best_score:
			best_score = s
			best = role
	return best


## Quanto `mind` è adatto a correre in caserma quando nessuno ci è andato (il
## ripensamento): prima chi non è nel panico, poi chi ha più fegato e più senso del dovere.
static func errand_fitness(mind: NpcMind, note: AlarmNote) -> float:
	var p := mind.personality
	var c := (p.courage if p != null else 50.0) / 100.0
	var moral := (p.morality if p != null else 50.0) / 100.0
	if note.silenced:
		return -INF
	return (1.0 if note.role != Role.FLEE else 0.0) + (0.5 if note.role != Role.CONFRONT else 0.0) + c * 0.3 + moral * 0.3


## Ha altro da fare che correre in caserma? Chi sta menando chi è stato (qualunque
## emergenza); per una cosa da poco (`minor`) anche chi gli sta ancora scappando (la
## fuga fresca di Assault.keeps_fleeing) e chi ha risposto con le mani senza prenderle di
## brutto: i conti li ha regolati lui. Regola dell'utente (13/12/2026): l'aggressivo
## ricambia, il timido scappa, oppure va a denunciare.
static func holds_warn(mind: NpcMind, note: AlarmNote, culprit: StringName, minor: bool) -> bool:
	var rel: Relationship = mind.relationships.get(culprit)
	var level := (rel.hostility as Hostility.Level) if rel != null else Hostility.Level.NONE
	if level == Hostility.Level.ATTACKING:
		return true
	if not minor:
		return false
	if level == Hostility.Level.FLEEING and Assault.keeps_fleeing(rel, false, false):
		return true
	return note.fought and mind.agent.condition.health >= BEATEN_HEALTH


## Dopo aver interrogato chi ha colto sul fatto (AlarmTalk), cosa fa `mind`, dal carattere
## (regola dell'utente del 13/12/2026: "prima di decidere se picchiarti o scappare o
## chiamare l'appuntato"). Se gli ha creduto lascia perdere, ma chi ha il senso del
## dovere lo dirà lo stesso all'autorità. Se no: l'impulsivo coraggioso gli va addosso,
## il pauroso scappa, gli altri vanno a chiamare l'autorità.
const JUDGE_DUTY := 60.0     ## moralità da cui lo dice comunque all'autorità
const JUDGE_ATTACK := 115.0  ## coraggio + impulsività da cui passa alle mani
const JUDGE_FLEE := 40.0     ## coraggio sotto cui scappa

static func judge(mind: NpcMind, believed: bool) -> Role:
	var p := mind.personality if mind.personality != null else Personality.new()
	if believed:
		return Role.WARN if p.morality >= JUDGE_DUTY else Role.WATCH
	if p.courage + p.impulsivity >= JUDGE_ATTACK:
		return Role.CONFRONT
	if p.courage < JUDGE_FLEE:
		return Role.FLEE
	return Role.WARN


## Come lo affronta chi si è preso quella parte, in proporzione (`gun_in_hand`: adesso ha
## un'arma da fuoco in mano): contro un'arma da fuoco nessuno gli va addosso a mani nude,
## lo tiene d'occhio da lontano e gli grida; per una scazzottata lo caccia; contro una
## lama o dopo un morto gli va addosso (con le mani, o con quello che ha: lo decide
## Assault.draws_weapon). Le armi da fuoco restano all'autorità.
static func confront_mode(minor: bool, gun_in_hand: bool) -> StringName:
	if gun_in_hand:
		return MODE_STANDOFF
	return MODE_CHASE if minor else MODE_ATTACK


## In proporzione anche le mani (G3): chi è andato ad affrontare il colpevole per una cosa
## fatta a un altro mena a mani nude, anche se ha un'accetta in mano o una lama in tasca:
## pugni contro pugni e contro le lame, le armi da fuoco restano all'autorità (NpcGun). Chi
## le ha prese lui (`npc_id` è la vittima) si difende come decide Assault. Vale anche per
## strada, prima di arrivargli davanti, e per chi lo teneva d'occhio da lontano: se la rissa
## comincia lì, la lama resta in tasca lo stesso.
static func bare_handed(note: AlarmNote, npc_id: StringName) -> bool:
	return note != null and (note.confronted or note.role == Role.CONFRONT) and note.victim != npc_id


## Per quante ore di gioco resta in guardia chi ha saputo di un'emergenza di questo tipo.
static func guard_hours(kind: StringName, minor: bool) -> float:
	return 0.0 if minor else float(GUARD_HOURS.get(kind, 0.0))


## Può fare qualcosa adesso (sveglio, in piedi, vivo, adulto per le parti da adulto).
static func is_able(mind: NpcMind) -> bool:
	return mind != null and not mind.is_dead() and not mind.is_asleep() and not mind.is_knocked_out()


static func hours(seconds: float) -> float:
	return seconds / GameTime.REAL_SECONDS_PER_GAME_HOUR


## Cosa trova chi è andato a vedere (`found`: "who" = chi vede sul posto o &"", "gun" =
## ha un'arma da fuoco in mano, "blade" = una lama, "victim_down" = c'è qualcuno a terra):
## &"colto" (arma in mano e uno a terra, o arma da fuoco in mano dopo uno sparo con un
## ferito: è stato lui), &"teso" (arma in mano: domanda tesa), &"calmo" (niente arma:
## "hai visto qualcosa?"), &"niente" (non c'è nessuno).
static func verdict(kind: StringName, found: Dictionary) -> StringName:
	if StringName(found.get("who", &"")) == &"":
		return &"niente"
	var gun: bool = found.get("gun", false)
	var blade: bool = found.get("blade", false)
	if bool(found.get("victim_down", false)) and (gun or (blade and kind != Alarm.KIND_SHOT)):
		return &"colto"
	return &"teso" if gun or blade else &"calmo"
