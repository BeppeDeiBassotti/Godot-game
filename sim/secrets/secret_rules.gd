class_name SecretRules
extends RefCounted
## Le regole dei segreti (scheda 18): quanto ne sa il giocatore (level), quanto un
## segreto è uscito (exposure, calcolata dalle menti: nessuno la tiene scritta), chi
## lo sa dall'inizio (seed) e chi se lo tiene per sé (keeps). Logica pura.

enum Level { NONE, SUSPECT, KNOWS, PROOF }
const LEVEL_NAMES := {
	Level.NONE: "niente", Level.SUSPECT: "sospetto", Level.KNOWS: "lo so", Level.PROOF: "ho la prova",
}
## Forza degli indizi da cui è un sospetto, e da cui lo si sa.
const SUSPECT_AT := 30.0
const KNOWS_AT := 70.0
## Quanto pesa una mezza verità detta dal padrone, se il segreto non ha un indizio suo.
const HINT_STRENGTH := 30.0
## Quanto conta il giocatore nell'esposizione, per grado (un abitante convinto = 1).
const PLAYER_SHARE := {Level.NONE: 0.0, Level.SUSPECT: 0.3, Level.KNOWS: 0.8, Level.PROOF: 1.0}
## Chi sta a cuore al padrone pesa di più: fino al doppio con affetto 100.
const DEAR_WEIGHT := 1.0
## Sotto questa esposizione un segreto è ancora sepolto.
const BURIED := 15.0
## Da qui in su lo sanno tutti (le conseguenze: S6).
const PUBLIC := 60.0
## Come è stato trovato un indizio (PlayerKnowledge.clues, campo "how").
## Quanto pesa averlo sentito dire in giro.
const HEARD_STRENGTH := 30.0
const HOW_FOUND := "trovato"
const HOW_SEEN := "visto"
const HOW_HEARD := "sentito"
const HOW_SHOWN := "mostrato"
const HOW_TOLD := "detto"


## La forza degli indizi trovati: quelli con `needs` contano solo se i precedenti ci sono.
static func strength(knowledge: PlayerKnowledge, secret: Secret) -> float:
	var total := 0.0
	for c in secret.clues:
		if speaks(knowledge, c):
			total += c.strength
	if knowledge.has_clue(Clue.hinted_id(secret.id)):
		total += HINT_STRENGTH
	if knowledge.has_clue(Clue.heard_id(secret.id)):
		total += HEARD_STRENGTH
	if knowledge.has_clue(Clue.seen_id(secret.id)):
		total += CovertRules.WITNESSED_STRENGTH
	return total


## L'indizio è stato trovato e "parla" (ha tutti quelli che gli servono).
static func speaks(knowledge: PlayerKnowledge, c: Clue) -> bool:
	if not knowledge.has_clue(c.id):
		return false
	for other in c.needs:
		if not knowledge.has_clue(other):
			return false
	return true


## Ha ancora in mano una prova. `carried`: gli id degli oggetti che ha addosso; una
## prova che è un oggetto vale solo finché ce l'ha (rubata, consegnata o bruciata non
## c'è più), le altre restano.
static func has_proof(knowledge: PlayerKnowledge, secret: Secret, carried: Array[StringName]) -> bool:
	for c in secret.clues:
		if not c.proof or not speaks(knowledge, c):
			continue
		if c.kind != Clue.Kind.ITEM or carried.has(c.ref):
			return true
	return false


## Quanto ne sa il giocatore.
static func level(knowledge: PlayerKnowledge, secret: Secret, carried: Array[StringName] = []) -> Level:
	var total := strength(knowledge, secret)
	var knows := total >= KNOWS_AT or knowledge.has_clue(Clue.confessed_id(secret.id))
	if not knows:
		for c in secret.clues:
			# una confidenza del padrone a livello di verità vale come saperlo
			if c.kind == Clue.Kind.TOLD and c.strength >= KNOWS_AT and speaks(knowledge, c):
				knows = true
	if knows:
		return Level.PROOF if has_proof(knowledge, secret, carried) else Level.KNOWS
	return Level.SUSPECT if total >= SUSPECT_AT else Level.NONE


## Gli id degli oggetti che un agente ha addosso (per `level`).
static func carried_ids(agent: AgentState) -> Array[StringName]:
	var out: Array[StringName] = []
	if agent == null or agent.inventory == null:
		return out
	for item in agent.inventory.items:
		if item != null and not out.has(item.item_id):
			out.append(item.item_id)
	return out


## Il padrone ha risposto a un argomento vicino al segreto: mezza verità (livello 2) o
## verità (3). Segna l'indizio TOLD di quell'argomento se il segreto ne ha uno,
## altrimenti quello generico. Restituisce true se il giocatore ha imparato qualcosa.
static func told(knowledge: PlayerKnowledge, secret: Secret, topic: StringName, answer_level: int, hour: float) -> bool:
	if answer_level < 2:
		return false
	var learned := false
	var written := secret.clue_for(Clue.Kind.TOLD, topic)
	if written != null:
		learned = knowledge.find_clue(written.id, hour, HOW_TOLD)
	if answer_level >= 3:
		return knowledge.find_clue(Clue.confessed_id(secret.id), hour, HOW_TOLD) or learned
	if written == null:
		learned = knowledge.find_clue(Clue.hinted_id(secret.id), hour, HOW_TOLD)
	return learned


## Quanto `mind` crede al fatto del segreto, 0..1 (0 = non ne sa niente).
static func belief(mind: NpcMind, secret: Secret) -> float:
	if not secret.has_fact():
		return 0.0
	var m := mind.memory.find_by_key(secret.fact_key())
	if m == null or not Offense.believes(m):
		return 0.0
	return clampf(m.reliability, 0.0, 1.0)


## Gli abitanti (non il padrone né i complici) che ci credono.
static func believers(secret: Secret, minds: Dictionary, dead: Dictionary = {}) -> Array[StringName]:
	var out: Array[StringName] = []
	var inside := secret.holders()
	for id: StringName in minds:
		if inside.has(id) or dead.has(id):
			continue
		if belief(minds[id], secret) > 0.0:
			out.append(id)
	return out


## Quanto è uscito, 0–100: quanti abitanti vivi ci credono, pesati per quanto contano
## per il padrone, più il giocatore per quello che ne sa. `minds`: id -> NpcMind.
static func exposure(secret: Secret, minds: Dictionary, player_level: Level = Level.NONE, dead: Dictionary = {}) -> float:
	var owner: NpcMind = minds.get(secret.owner_id)
	var inside := secret.holders()
	var total := 1.0  # il giocatore
	var knowing: float = PLAYER_SHARE[player_level]
	for id: StringName in minds:
		if inside.has(id) or dead.has(id):
			continue
		var w := 1.0
		if owner != null:
			w += DEAR_WEIGHT * clampf(owner.affection_for(id), 0.0, 100.0) / 100.0
		total += w
		knowing += w * belief(minds[id], secret)
	return clampf(100.0 * knowing / total, 0.0, 100.0)


## A inizio partita: ogni mente prende i suoi segreti dal catalogo, e chi sa un segreto
## d'altri dall'inizio parte con il ricordo già in testa. Si può richiamare: non
## raddoppia niente (dopo un caricamento rimette solo gli elenchi, che non si salvano).
static func seed(catalog: SecretCatalog, minds: Dictionary, now: float) -> void:
	for id: StringName in minds:
		attach(minds[id], catalog, now)


## Lo stesso per una mente sola (NpcMind.from_definition).
static func attach(mind: NpcMind, catalog: SecretCatalog, now: float) -> void:
	mind.secrets = catalog.of(mind.npc_id)
	mind.confided = catalog.confided_to(mind.npc_id)
	for s in mind.confided:
		if s.has_fact() and not mind.memory.knows(s.fact_key()):
			mind.memory.add(s.fact_memory(now))


## `speaker` questo ricordo non lo racconta in giro: è un segreto suo, o uno che gli
## è stato affidato. (Chi lo tradisce, quando e perché: S6.)
static func keeps(speaker: NpcMind, m: Memory) -> bool:
	var key := m.key()
	for s in speaker.secrets:
		if s.has_fact() and s.fact_key() == key:
			return true
	for s in speaker.confided:
		if s.has_fact() and s.fact_key() == key:
			return true
	return false


## Ha un segreto che il giocatore non sa ancora: un'accusa lo tocca sul vivo.
static func hides_from_player(mind: NpcMind, knowledge: PlayerKnowledge) -> bool:
	for s in mind.secrets:
		if s != null and (knowledge == null or level(knowledge, s) < Level.KNOWS):
			return true
	return false


## Niente giri in `needs`: restituisce gli id degli indizi che si aspettano a vicenda.
static func needs_cycles(secret: Secret) -> Array[StringName]:
	var bad: Array[StringName] = []
	for c in secret.clues:
		var seen: Array[StringName] = []
		var todo: Array[StringName] = c.needs.duplicate()
		while not todo.is_empty():
			var n: StringName = todo.pop_back()
			if n == c.id:
				bad.append(c.id)
				break
			if seen.has(n):
				continue
			seen.append(n)
			var other := secret.clue(n)
			if other != null:
				todo.append_array(other.needs)
	return bad


## La forza più alta che si può mettere insieme con tutti gli indizi (prove del catalogo).
static func max_strength(secret: Secret) -> float:
	var total := 0.0
	for c in secret.clues:
		total += c.strength
	return total
