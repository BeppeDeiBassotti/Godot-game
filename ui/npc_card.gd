class_name NpcCard
extends RefCounted
## Scheda di un NPC per la modalità debug completa (F3): cosa sente, cosa vuole,
## cosa sta facendo e perché, a cosa pensa e cosa pensa di te.
## Solo lettura: non cambia niente nella mente. Non usa gli autoload: luogo e nomi
## arrivano da fuori, così si prova nei test.

const BAR_LEN := 10

## Cosa pensa quando un bisogno è basso (sotto LOW_NEED).
const LOW_NEED := 40.0
const NEED_THOUGHTS := {
	&"fame": "ha fame",
	&"sete": "ha sete",
	&"energia": "è stanco",
	&"igiene": "si sente sporco",
	&"socialita": "vorrebbe compagnia",
	&"divertimento": "si annoia",
	&"scopo": "si sente inutile",
}


## Scheda lunga dell'NPC che guardi (o il più vicino).
## `place`: dove si trova adesso; `names`: id -> nome breve degli NPC (per i ricordi).
static func detailed(lines: PackedStringArray, mind: NpcMind, place: StringName, names: Dictionary, ctx: WorldContext = null) -> void:
	lines.append("== %s ==  umore %s %.0f (tende a %.0f) · %s in tasca" % [mind.display_name, mood_word(mind), mind.satisfaction, mind.satisfaction_target(), Money.text(mind.agent.money if mind.agent != null else 0)])
	lines.append("  sta facendo: %s%s · ruolo: %s" % [doing(mind), "" if place == &"" else "  (ora a %s)" % MemoryText.pretty(place), RoleRules.describe(mind)])
	var why := reasons(mind, 3)
	if why != "":
		# mentre soccorre qualcuno il corpo non segue la scelta di tutti i giorni (Npc._think):
		# i punteggi sono quelli che riprenderà dopo, non il motivo di quello che fa ora
		lines.append(("  dopo, riprenderà: " if mind.rescuing != &"" else "  perché: ") + why)
	var flavor := DayFlavor.describe(mind)
	if flavor != "":
		lines.append("  oggi: " + flavor)
	var agenda := mind.agenda_lines()
	if not agenda.is_empty():
		lines.append("  agenda (prossimo: %s):" % (mind.next_commitment() if mind.next_commitment() != "" else "niente"))
		for row in agenda:
			lines.append("    " + row)
	if ctx != null and ctx.debts != null:
		var now := ctx.total_hours()
		for d in ctx.debts.of_debtor(mind.npc_id):
			lines.append("  deve: %s a %s (%s)" % [Money.text(d.amount), MemoryText.name_of(d.creditor, names), ctx.debts.describe_one(d, now).get_slice("(", 1).trim_suffix(")")])
		for d in ctx.debts.of_creditor(mind.npc_id):
			lines.append("  deve avere: %s da %s (%s)" % [Money.text(d.amount), MemoryText.name_of(d.debtor, names), ctx.debts.describe_one(d, now).get_slice("(", 1).trim_suffix(")")])
	for goal in mind.goal_lines():
		lines.append("  obiettivo: " + goal)
	for want in SocialIntentions.lines(mind, names):
		lines.append("  vuole: " + want)
	var bonds := Bonds.lines(mind, names)
	if not bonds.is_empty():
		lines.append("  legami: " + ", ".join(bonds))
	var loathed := Loathing.lines(mind, names)
	if not loathed.is_empty():
		lines.append("  detesta: " + ", ".join(loathed))
	var would_say := WorldTalk.describe(mind, ctx) if ctx != null else ""
	if would_say != "":
		lines.append("  direbbe: " + would_say)
	if mind.life_goal != "":
		lines.append("  scopo di vita: " + mind.life_goal)
	if mind.pilot != null:
		lines.append("  guida: %s%s" % ["Claude Haiku" if mind.pilot.active else "la mente di sempre (Bill AI non attivo)",
			" · " + mind.pilot.last_why if mind.pilot.active and mind.pilot.last_why != "" else ""])
	var character := CharacterTraits.describe(mind.personality)
	if character != "":
		lines.append("  carattere: " + character)
	if mind.personality != null:
		var p := mind.personality
		lines.append("  coraggio %d · rancore %d · gratitudine %d" % [roundi(p.courage), roundi(p.grudge), roundi(p.gratitude)])
		if not p.fears.is_empty():
			lines.append("  ha paura di: " + Fears.describe(p))
		if p.panic_style != &"":
			lines.append("  nel panico: " + Panic.describe(p))
		if p.wish_small != "":
			lines.append("  vorrebbe: %s · quest'anno: %s" % [p.wish_small, p.wish_medium])
	if not mind.hobbies.is_empty():
		lines.append("  hobby: " + HobbyChooser.describe(mind, HobbyCatalog.load_default()))
	var changed := mind.drift.describe(mind.personality)
	if changed != "":
		lines.append("  cambiato: %s%s" % [changed, "" if mind.drift.history.is_empty() else "  [%s]" % mind.drift.history[-1]])
	lines.append("  pensa: " + thought(mind))
	lines.append("  faccia: " + FaceRules.describe(mind))
	lines.append("  ti chiama: %s" % PlayerNames.describe(mind))
	var story := PlayerStory.debug_lines(mind)
	if not story.is_empty():
		lines.append("  sa di te: " + " · ".join(story))
	if mind.voice != null:
		lines.append("  voce: ti dà del %s (intesa %.0f) · %s" % ["tu" if LineGrammar.uses_tu(mind) else "Lei", LineGrammar.rapport(mind), mind.voice.notes.get_slice(".", 0)])
	if mind.reaction != null:
		lines.append("  ultima reazione: %s" % mind.reaction.describe())
	var status := MoodRules.describe(mind, _now() if ctx == null else ctx.total_hours(), Terror.CAUSE_NAMES)
	if status != "":
		lines.append("  umore forte: " + status)
	if ctx != null and ctx.alarms != null and ctx.alarms.on_guard(mind.npc_id, ctx.total_hours()):
		lines.append("  in guardia dopo l'emergenza (ancora %.0f h): porta a chiave, nervi tesi" % ctx.alarms.guard_left(mind.npc_id, ctx.total_hours()))
	lines.append("  bisogni:")
	for n: Need in mind.needs.values():
		lines.append("    %s %s %3.0f" % [bar(n.value), String(n.id), n.value])
	var memory := recent_memory(mind, names)
	if memory != "":
		lines.append("  ricorda: " + memory)
	var marks := mind.memory.memories.filter(func(m: Memory) -> bool: return MemoryStore.is_mark(m))
	var habits := mind.memory.memories.filter(func(m: Memory) -> bool: return MemoryStore.is_habit(m))
	lines.append("  memoria: %d ricordi, %d segni che non si dimenticano, %d abitudini" % [mind.memory.memories.size(), marks.size(), habits.size()])
	lines.append("  di te: %s (stima %.0f = affetto %.0f %s · fiducia %.0f · sospetto %.0f)" % [opinion(mind), mind.regard_for(AgentState.PLAYER_ID), mind.affection_for(AgentState.PLAYER_ID), _fresh(mind, AgentState.PLAYER_ID, names), mind.trust_for(AgentState.PLAYER_ID), _suspicion(mind)])
	for other in MindMemory.judged_people(mind):
		if other != AgentState.PLAYER_ID:
			lines.append("  di %s: stima %.0f = affetto %.0f %s" % [MemoryText.name_of(other, names), mind.regard_for(other), mind.affection_for(other), _fresh(mind, other, names)])
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	var hostility := mind.hostility_toward(AgentState.PLAYER_ID)
	if aw != null or hostility != Hostility.Level.NONE:
		lines.append("  ti percepisce %.2f%s%s · %s · furti da notare: %d" % [
			aw.level if aw != null else 0.0,
			" (VISTO)" if aw != null and aw.detected else "",
			" · sa che sei in casa" if aw != null and aw.known_in_house != &"" else "",
			Hostility.NAMES[hostility], mind.stolen_items.size()])
	# cosa pensa che tu sia (Offense), se ti deve una domanda, se ti tiene d'occhio in cortile
	var grade := Offense.grade(mind, AgentState.PLAYER_ID)
	if grade != Offense.Grade.NONE or (aw != null and aw.loiter_hours > 0.0) or mind.reporting != &"":
		var stance := Offense.stance(mind, AgentState.PLAYER_ID)
		lines.append("  per lui sei %s (%s)%s%s%s%s" % [
			Offense.label(mind, AgentState.PLAYER_ID) if grade != Offense.Grade.NONE else "uno qualunque", Offense.NAMES[grade],
			" · ti chiederà conto" if ExplainTalk.pending(mind, AgentState.PLAYER_ID) != null else "",
			" · non ti parla più: %s" % Offense.Stance.keys()[stance] if stance != Offense.Stance.NONE else "",
			" · nel suo cortile da %.2f h (%s)" % [aw.loiter_hours, YardRules.Stage.keys()[aw.loiter_stage]] if aw != null and aw.loiter_hours > 0.0 else "",
			" · corre a denunciare la morte di %s" % MemoryText.name_of(mind.reporting, names) if mind.reporting != &"" else ""])
	var cond := mind.agent.condition
	var rel: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
	if cond.health < 100.0 or (rel != null and rel.has_tag(Assault.TAG)):
		lines.append("  salute %.0f%s · fiato %.0f · coraggio contro di te %.0f (mena da %.0f, scappa sotto %.0f)" % [cond.health,
			(" · MORTO" if mind.is_dead() else (" · MORIBONDO (%.1f ore)" % mind.dying_hours_left() if mind.is_dying() else (" · A TERRA" if mind.is_knocked_out() else ""))),
			cond.stamina,
			Assault.courage(mind.personality, mind.regard_for(AgentState.PLAYER_ID), cond.health, false),
			Assault.FIGHT_AT, Assault.FLEE_BELOW])
	if not cond.wounds.is_empty():
		lines.append("  ferite: %s%s" % [cond.wounds.describe(),
			" · striscia a terra" if not cond.wounds.can_stand() else (" · zoppica" if cond.wounds.limps() else "")])
	if ctx != null:
		lines.append("  " + Persuasion.debug_line(mind, ctx).to_lower())
	var drugs := SubstanceRules.describe(cond, cond.last_update())
	if drugs != "":
		lines.append("  sostanze: " + drugs)
	if HomeGuns.owns(mind.npc_id):
		lines.append("  arma in casa: " + HomeGuns.describe(mind, _now() if ctx == null else ctx.total_hours()))
	if Relapse.is_recovering(mind.npc_id):
		lines.append("  ricaduta: " + Relapse.describe(mind))


## Una riga per gli altri NPC.
static func short(lines: PackedStringArray, mind: NpcMind) -> void:
	var next := mind.next_commitment()
	lines.append("%s: %s · umore %.0f · %s%s" % [mind.first_name(), doing(mind), mind.satisfaction, thought(mind), "" if next == "" else " · poi " + next])


static func doing(mind: NpcMind) -> String:
	if mind.is_dead():
		return "morto"
	if mind.is_dying():
		return "a terra, moribondo"
	if mind.rescuing != &"":
		return "corre a soccorrere %s" % mind.rescuing
	if mind.is_knocked_out():
		return "a terra, svenuto"
	if mind.current == null:
		return "niente"
	var where := "" if mind.current_target == &"" else " → %s" % MemoryText.pretty(mind.current_target)
	return mind.current.display_name + where


## "fame 0.82, spesa 0.40": le azioni con il punteggio più alto, la prima è quella scelta.
static func reasons(mind: NpcMind, count: int) -> String:
	var ids: Array = mind.last_scores.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return float(mind.last_scores[a]) > float(mind.last_scores[b]))
	var parts: PackedStringArray = []
	for id: StringName in ids.slice(0, count):
		parts.append("%s %.2f" % [id, mind.last_scores[id]])
	return ", ".join(parts)


## Il bisogno più basso, detto a parole; se va tutto bene, dice com'è l'umore.
static func thought(mind: NpcMind) -> String:
	var worst: Need = null
	for n: Need in mind.needs.values():
		if worst == null or n.value < worst.value:
			worst = n
	if worst != null and worst.value < LOW_NEED:
		return NEED_THOUGHTS.get(worst.id, "pensa a %s" % worst.id)
	return "è %s" % mood_word(mind)


## La parola dell'umore (MoodRules: la scala o un umore forte come "terrorizzato").
static func mood_word(mind: NpcMind) -> String:
	return MoodRules.word(mind, _now())


## L'ora del gioco. L'autoload si cerca a mano: questo script si carica anche nei test,
## dove gli autoload non sono noti al compilatore (prima la CI di main falliva qui).
static func _now() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	var clock: Node = tree.root.get_node_or_null(^"GameClock") if tree != null else null
	return float(clock.get(&"time").total_hours) if clock != null else 0.0


## Il ricordo più interessante, come frase.
static func recent_memory(mind: NpcMind, names: Dictionary) -> String:
	var best := mind.memory.most_interesting(1)
	if best.is_empty():
		return ""
	return MemoryText.describe(best[0], names)


static func opinion(mind: NpcMind) -> String:
	var a := mind.regard_for(AgentState.PLAYER_ID)
	if mind.hostility_toward(AgentState.PLAYER_ID) != Hostility.Level.NONE or a < -30.0:
		return "non ti sopporta"
	if a < -5.0:
		return "diffida di te"
	if a < 15.0:
		return "non ti conosce ancora"
	if a < 45.0:
		return "gli stai simpatico"
	return "ti vuole bene"


## "███████░░░"
static func bar(value: float) -> String:
	var full := clampi(roundi(value / 100.0 * BAR_LEN), 0, BAR_LEN)
	return "█".repeat(full) + "░".repeat(BAR_LEN - full)


## Il giudizio fresco su qualcuno e il ricordo da cui viene: "-24 per i ricordi (il
## forestiero ha insultato Ernesto)". Senza ricordi che pesano: "+0".
static func _fresh(mind: NpcMind, other: StringName, names: Dictionary) -> String:
	var why := MindMemory.reasons(mind, other)
	if why.is_empty():
		return "+0"
	return "%+.0f per i ricordi (%s)" % [MindMemory.fresh(mind, other), MemoryText.describe(why[0], names)]


static func _suspicion(mind: NpcMind) -> float:
	var rel: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
	return rel.suspicion if rel != null else 0.0
