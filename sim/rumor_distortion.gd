class_name RumorDistortion
extends RefCounted
## Come una voce cambia passando di bocca in bocca (logica pura, aiutante di
## RumorExchange). Non cambia a caso: cambia secondo chi la racconta.
##
## - Chi l'ha vista ESAGERA (lo fa già Memory.retold: più grave di com'era), ma solo
##   fino al tetto del suo grado (cap_weight): una bravata non pesa mai come un morto.
## - Chi l'ha solo sentita, oltre a esagerare, può CONFONDERE IL POSTO con un altro
##   che conosce.
## - Chi vuole bene al colpevole e ha poca morale DÀ LA COLPA A UN ALTRO, uno che non
##   sopporta: è una bugia con un motivo, e nasce un innocente accusato.
## Posto e colpevole non si tirano a sorte ogni volta: dipendono da chi racconta, a chi e
## cosa (_roll). Così uno che scarica la colpa lo fa sempre, con la stessa bugia, e la
## casualità del resto del paese non si sposta.
## Il ricordo segna cosa è cambiato (Memory.distorted). Resta vero se cambia solo un
## particolare; diventa falso se cambia il colpevole.
## Vedi docs/schede/18_segreti_e_leve.md, sezione 8.

## Cosa è cambiato (voci di Memory.distorted).
const WEIGHT := &"peso"
const PLACE := &"luogo"
const CULPRIT := &"colpevole"

## Probabilità base che un particolare cambi a ogni passaggio (più alta per gli impulsivi).
const BASE := 0.15
## Quando una voce sentita dire si deforma, quanto spesso è il posto a cambiare.
const PLACE_SHARE := 0.6
## Sopra questa moralità nessuno dà la colpa a un innocente.
const BLAMES_BELOW := 50.0
## Stima da cui in giù uno è un buon capro espiatorio.
const DISLIKED := -20.0
## Probabilità massima di scaricare la colpa (moralità zero).
const BLAME_CHANCE := 0.5
## Solo per bravate e furti: nessuno inventa un assassino per coprire un amico.
const BLAMABLE: Array[int] = [Offense.Grade.NUISANCE, Offense.Grade.THEFT]
## Fatti che non si possono dare a un altro senza dire una cosa assurda: dalla cella è
## evaso chi c'era dentro, la roba addosso ce l'ha chi ce l'ha, una cosa sparita non ha
## ancora un colpevole.
const NEVER_BLAMED: Array[StringName] = [&"escaped_cell", &"carries_item_of", &"missing_item"]
## Fatti legati al posto dove sono successi: una porta forzata o una finestra scavalcata
## non si spostano in piazza.
const PLACE_BOUND: Array[StringName] = [&"entered_home", &"snooped_room", &"entered_forbidden", &"climbed_window", &"opened_window", &"picked_lock", &"forced_lock", &"escaped_cell", &"loitered"]
## Fino a che grado il posto si può confondere: dove hanno picchiato o ammazzato
## qualcuno il paese lo sa bene (e ci corre l'autorità).
const MOVABLE_UP_TO := Offense.Grade.THEFT


## Fin dove si può gonfiare una voce, per grado del fatto (peso in valore assoluto):
## a forza di passaggi una sedia spostata non diventa un fatto grave.
const WEIGHT_CAP := {
	Offense.Grade.ODD: 30.0, Offense.Grade.NUISANCE: 50.0, Offense.Grade.THEFT: 75.0,
	Offense.Grade.VIOLENCE: 95.0, Offense.Grade.GRAVE: 100.0,
}


## Tiene il peso di `heard` (appena esagerata da `source`) sotto il tetto del suo grado.
## Non la fa mai pesare meno di com'era arrivata.
static func cap_weight(heard: Memory, source: Memory) -> void:
	var grade := int(Offense.GRADES.get(heard.verb, Offense.Grade.NONE))
	if not WEIGHT_CAP.has(grade):
		return
	var top := maxf(float(WEIGHT_CAP[grade]), absf(source.emotional_weight))
	heard.emotional_weight = clampf(heard.emotional_weight, -top, top)


## Quello che serve per deformare senza dire assurdità, preparato da chi conosce il
## paese (RumorBus): se le voci si deformano (opzione del menu di pausa), chi non può
## essere accusato (morti, bambini) e dove abita ognuno.
class Setup extends RefCounted:
	var enabled := true
	var off_limits: Array[StringName] = []
	var home_of: Dictionary = {}

	## `goat` abita dove è successo il fatto, o con chi l'ha subito: accusarlo di essere
	## entrato o di aver rubato in casa sua non sta in piedi.
	func lives_there(goat: StringName, m: Memory) -> bool:
		var home: StringName = home_of.get(goat, &"")
		return home != &"" and (home == m.place or home == home_of.get(m.object, &""))


## Il Setup del paese: `minds` (id -> NpcMind), i morti in `dead`. I bambini non si
## accusano (l'appuntato non mette in cella un bambino per una bugia altrui).
static func setup(minds: Dictionary, dead: Array[StringName] = [], enabled := true) -> Setup:
	var out := Setup.new()
	out.enabled = enabled
	out.off_limits = dead.duplicate()
	for id: Variant in minds:
		var mind := minds[id] as NpcMind
		out.home_of[StringName(id)] = mind.home_place
		if Childhood.is_child(mind):
			out.off_limits.append(StringName(id))
	return out


## Probabilità (0..1) che `speaker` cambi un particolare raccontando.
static func chance(speaker: NpcMind) -> float:
	return BASE * (0.5 + speaker.personality.impulsivity / 100.0)


## `heard` è la copia di `source` appena raccontata da `speaker` (Memory.retold), già
## esagerata se la deformazione è scattata. Se chi racconta l'aveva solo sentita può
## cambiare anche il posto. Restituisce cosa è cambiato: PLACE, WEIGHT o &"" (niente).
## Mai in una casa, e mai dove chi ascolta abita o lavora: lì saprebbe che non è vero,
## e un fatto "in casa mia" il padrone lo prenderebbe come fatto a lui, anche quando la
## voce gli arriva dopo altri passaggi (Offense.is_personal). `homes`: le case di tutti
## (i `home_place` delle menti), che non sempre si riconoscono dal nome.
static func detail(heard: Memory, source: Memory, speaker: NpcMind, listener: NpcMind, homes: Array[StringName] = []) -> StringName:
	if not heard.just_distorted:
		return &""  # non è scattata adesso
	if source.source != Memory.Source.HEARD or source.place == &"":
		return WEIGHT
	if not can_move(source, homes):
		return WEIGHT
	var others: Array[StringName] = []
	for p in known_places(speaker, source.place):
		if not is_home(p) and not homes.has(p) and p != speaker.home_place and p != listener.home_place and not listener.workplaces.has(p) and not listener.workplaces.has(String(p)):
			others.append(p)
	if others.is_empty() or _roll([speaker.npc_id, listener.npc_id, source.key(), "posto"]) >= PLACE_SHARE:
		return WEIGHT
	heard.place = others[int(_roll([speaker.npc_id, source.key(), "quale"]) * others.size()) % others.size()]
	if not heard.distorted.has(PLACE):
		heard.distorted.append(PLACE)
	return PLACE


## Il posto di `m` si può confondere? No se il fatto è successo in una casa o è legato
## al posto (una serratura, una finestra), e no per violenze e fatti gravi.
static func can_move(m: Memory, homes: Array[StringName] = []) -> bool:
	if is_home(m.place) or homes.has(m.place) or m.object == m.place or PLACE_BOUND.has(m.verb) or is_secret(m):
		return false
	return int(Offense.GRADES.get(m.verb, Offense.Grade.NONE)) <= MOVABLE_UP_TO


## `m` è il fatto di un segreto (SecretCatalog): dice chi è una persona, non si può
## spostare né dare a un altro. Come si annacqua lo dice il segreto (Secret.vague_as).
static func is_secret(m: Memory) -> bool:
	return SecretCatalog.shared().by_fact(m.key()) != null


## `place` è la casa di qualcuno, a giudicare dal nome (casa_…, baita_…, il suo letto,
## il suo riparo). Chi ha
## l'elenco vero delle case lo passa a detail() in `homes`.
static func is_home(place: StringName) -> bool:
	var id := String(place)
	return id.begins_with("casa_") or id.begins_with("baita_") or id.begins_with("letto_") or id.begins_with("riparo_")


## Le case di tutti: i `home_place` delle menti in `minds` (id -> NpcMind).
static func homes_of(minds: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: Variant in minds:
		var home: StringName = (minds[id] as NpcMind).home_place
		if home != &"" and not out.has(home):
			out.append(home)
	return out


## I posti che `mind` conosce (casa, lavoro, dove sono successe le cose che ricorda),
## tranne `except`, in ordine stabile.
static func known_places(mind: NpcMind, except: StringName = &"") -> Array[StringName]:
	var out: Array[StringName] = []
	var all: Array[StringName] = [mind.home_place]
	for w: Variant in mind.workplaces:
		all.append(StringName(w))
	for m: Memory in mind.memory.memories:
		all.append(m.place)
	for p in all:
		if p != &"" and p != except and not out.has(p):
			out.append(p)
	return out


## A chi `speaker` darebbe la colpa di `m` parlando con `listener`, o &"". Solo se il
## vero colpevole è uno che stima (se no la racconta com'è), se ha poca morale, se il
## fatto è una bravata o un furto, e se ha sotto mano uno che non sopporta.
## Mai un morto o un bambino, mai uno che abita lì, mai per i fatti di NEVER_BLAMED
## (vedi Setup): la bugia deve stare in piedi.
static func scapegoat(speaker: NpcMind, listener: NpcMind, m: Memory, rules: Setup = null) -> StringName:
	if rules != null and not rules.enabled:
		return &""
	if speaker.personality.morality >= BLAMES_BELOW or not SocialTalk.protects(speaker, m):
		return &""
	if not BLAMABLE.has(int(Offense.GRADES.get(m.verb, Offense.Grade.NONE))) or NEVER_BLAMED.has(m.verb) or is_secret(m):
		return &""
	var best := &""
	var worst := DISLIKED
	for id: StringName in speaker.relationships:
		if id == listener.npc_id or id == m.subject or id == m.object or id == speaker.npc_id:
			continue
		if rules != null and (rules.off_limits.has(id) or rules.lives_there(id, m)):
			continue
		var regard := speaker.regard_for(id)
		if regard <= worst:
			worst = regard
			best = id
	if best == &"":
		return &""
	var p := BLAME_CHANCE * (1.0 - speaker.personality.morality / BLAMES_BELOW)
	return best if _roll([speaker.npc_id, best, m.key(), "colpa"]) < p else &""


## La voce `m` come la racconta `speaker` dando la colpa a `goat`: un fatto falso,
## messo in giro da lui.
static func blame(m: Memory, speaker_id: StringName, goat: StringName, rng: RandomNumberGenerator, now: float = -1.0) -> Memory:
	var heard := m.retold(speaker_id, 0.0, rng, now)
	heard.subject = goat
	heard.is_true = false
	heard.origin = speaker_id
	if not heard.distorted.has(CULPRIT):
		heard.distorted.append(CULPRIT)
	return heard


## Un numero tra 0 e 1 che dipende solo da `parts`: sempre lo stesso per le stesse cose.
static func _roll(parts: Array) -> float:
	return float(absi(hash("|".join(PackedStringArray(parts)))) % 10000) / 10000.0


## Due versioni parlano dello stesso fatto solo se è successo nello stesso momento
## (ore di gioco): due furti allo stesso derubato in giorni diversi sono due fatti.
const SAME_MOMENT_HOURS := 1.0


## Le altre versioni dello stesso fatto in `store`: stessa cosa fatta alla stessa
## persona o roba, nello stesso momento, ma da un altro (chi dice che è stato uno, chi
## un altro). Una versione nata da blame() tiene l'ora del fatto vero (Memory.retold).
static func other_versions(store: MemoryStore, m: Memory) -> Array[Memory]:
	var out: Array[Memory] = []
	if m.object == &"":
		return out
	for other: Memory in store.memories:
		if other != m and other.verb == m.verb and other.object == m.object and other.subject != m.subject \
				and absf(other.started() - m.started()) <= SAME_MOMENT_HOURS:
			out.append(other)
	return out
