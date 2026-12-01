class_name ArmedRules
extends RefCounted
## Cosa vuol dire, per un abitante, vedere qualcuno con un'arma in mano (logica pura).
## Conta quello che si vede: gli oggetti impugnati e, un gradino sotto, le armi vere
## portate alla cintura (i posti della barra rapida). Quello che sta solo nello zaino non
## si vede.
## Un attrezzo (pala, martello) è un'arma solo nel posto sbagliato: in casa d'altri o
## di notte. Chi ha fegato lo dice a muso duro, chi ne ha poco non parla finché
## l'arma è lì; a un amico si perdona il coltello, non la pistola.
## Vedi docs/schede/11_dialoghi.md, sezione 2.

enum Threat { NONE, TOOL, BLADE, GUN }
enum Stance { CALM, WARY, AFRAID }

const TAG_WEAPON := &"arma"
const TAG_GUN := &"arma_da_fuoco"
const TAG_TOOL := &"attrezzo"
## Di notte un attrezzo in mano non è più un attrezzo.
const NIGHT_FROM := 21.0
const NIGHT_TO := 6.0
## Da questa stima in su un'arma bianca in mano a quella persona non fa paura.
const TRUSTED := 30.0
## Sospetto che sale quando se la trova davanti armata, per minaccia.
const SUSPICION := {Threat.BLADE: 6.0, Threat.GUN: 15.0}
## Peso del ricordo "girava armato" (verbo `came_armed`).
const WEIGHT := {Threat.BLADE: -8.0, Threat.GUN: -20.0}
const VERB := &"came_armed"


## Quanto è un'arma questo tipo di oggetto, da solo.
static func threat_of(def: ItemDefinition) -> Threat:
	if def == null or not def.has_tag(TAG_WEAPON):
		return Threat.NONE
	if def.has_tag(TAG_GUN):
		return Threat.GUN
	if def.has_tag(TAG_TOOL):
		return Threat.TOOL
	return Threat.BLADE


## L'oggetto più minaccioso che `agent` ha in mano, o null.
static func carried(agent: AgentState) -> ItemInstance:
	if agent == null:
		return null
	var worst: ItemInstance = null
	for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
		var item := agent.equipped_in(slot)
		if item != null and threat_of(item.definition) > (threat_of(worst.definition) if worst != null else Threat.NONE):
			worst = item
	return worst


## L'arma vera (da fuoco o bianca) più minacciosa che `agent` porta alla cintura senza
## averla in mano, o null. Un attrezzo alla cintura è solo un attrezzo.
static func worn(agent: AgentState) -> ItemInstance:
	if agent == null or agent.hotbar == null:
		return null
	var worst: ItemInstance = null
	for item in agent.hotbar.slots:
		if item == null or agent.slot_of(item) != &"" or threat_of(item.definition) < Threat.BLADE:
			continue
		if worst == null or threat_of(item.definition) > threat_of(worst.definition):
			worst = item
	return worst


## Quello che un abitante vede addosso a `agent`: {"threat", "item", "drawn"}.
## `drawn` = ce l'ha in mano. Un attrezzo in mano diventa un'arma bianca in casa sua
## (`in_my_home`) o di notte; un'arma in mano conta più di una alla cintura.
static func sight(agent: AgentState, in_my_home: bool, hour: float) -> Dictionary:
	var held := carried(agent)
	var held_threat := threat_of(held.definition) if held != null else Threat.NONE
	if held_threat == Threat.TOOL and (in_my_home or is_night(hour)):
		held_threat = Threat.BLADE
	var belt := worn(agent)
	var belt_threat := threat_of(belt.definition) if belt != null else Threat.NONE
	if belt_threat > held_threat:
		return {"threat": belt_threat, "item": belt, "drawn": false}
	return {"threat": held_threat, "item": held, "drawn": held != null}


static func is_night(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	return h >= NIGHT_FROM or h < NIGHT_TO


## Come la prende `mind` davanti a `other_id` armato: dal fegato (Assault.courage, lo
## stesso della rissa) e dalla stima. Un attrezzo al posto giusto non fa niente; a un
## amico si perdona il coltello; un'arma alla cintura (`drawn` falso) mette a disagio ma
## non fa scappare nessuno, e un coltello alla cintura dà fastidio solo in casa propria.
static func stance(mind: NpcMind, other_id: StringName, t: Threat, drawn: bool = true, in_my_home: bool = false) -> Stance:
	if t <= Threat.TOOL:
		return Stance.CALM
	var regard := mind.regard_for(other_id)
	var gun := t == Threat.GUN
	if not gun and (regard >= TRUSTED or (not drawn and not in_my_home)):
		return Stance.CALM
	if not drawn:
		return Stance.WARY
	var c := Assault.courage(mind.personality, regard, mind.agent.condition.health, gun)
	# un amico con il fucile mette a disagio, non in fuga
	if c < Assault.FLEE_BELOW and regard < TRUSTED:
		return Stance.AFRAID
	return Stance.WARY
