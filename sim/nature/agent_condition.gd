class_name AgentCondition
extends RefCounted
## Salute e malesseri di un agente (giocatore o NPC): per ora gli avvelenamenti
## da funghi. Sta nell'AgentState (ARCHITETTURA R1, R2). Tempo solo in ore di gioco.
##
## Ogni malessere ha un'incubazione (onset), una durata e un danno totale che
## viene tolto un po' alla volta mentre dura. I funghi mortali tolgono più di 100.
## TODO(0.11): cure (lavanda gastrica dal medico, carbone), che oggi non ci sono.

## Salute ripresa per ogni ora di gioco senza malesseri.
const REGEN_PER_HOUR := 2.0

## Cosa si sente durante ciascun effetto (testo del taccuino / del debug).
const SYMPTOMS := {
	&"gastro": "nausea e crampi",
	&"amaro": "un sapore amarissimo",
	&"allucinazioni": "i colori si muovono",
	&"panterinico": "confusione, vertigini e visioni",
	&"epatico": "vomito, poi un'apparente tregua, poi il fegato cede",
	&"renale": "sete, stanchezza, i reni smettono di funzionare",
}

var health: float = 100.0
## Ogni malessere: {effect, start, end, damage, source}.
var effects: Array[Dictionary] = []
## Cosa l'ha ucciso (&"" = vivo).
var cause_of_death: StringName = &""
## Fino a quando resta a terra, svenuto per i colpi (ore di gioco; −1 = in piedi).
var knocked_out_until: float = -1.0
## Chi l'ha mandato a terra l'ultima volta (&"" = nessuno).
var knocked_out_by: StringName = &""
## Da quando è a terra moribondo (ore di gioco; −1 = no): ferito da lama, arma da
## fuoco o esplosione. Senza soccorso entro CombatRules.DYING_HOURS muore (scheda 2, C4).
var dying_since: float = -1.0
## Chi l'ha ridotto così, o chi l'ha ucciso (&"" = nessuno, o non si sa).
var dying_by: StringName = &""
## Di cosa sta morendo chi è crollato da solo (collapse); vuoto = di ferite. La azzera
## chi fa cominciare un morire per ferite (_bleed, take_damage) e il soccorso, non _die:
## così vale ancora se un salto di tempo lo rimette moribondo (TimeSkip.keep_alive).
var dying_cause: StringName = &""
var killed_by: StringName = &""
## Fiato (0..BlockRules.STAMINA_MAX): parare, colpire e correre lo consumano, e torna in
## pochi secondi. Misurato in secondi reali passati dal corpo (BlockRules).
var stamina: float = BlockRules.STAMINA_MAX
var _stamina_rest := 0.0  # secondi prima che riprenda a tornare
## Dipendenza da ogni sostanza (effetto -> 0..100) e ora dell'ultima dose (effetto -> ore
## di gioco): le regole stanno in SubstanceRules (scheda 16).
var dependence: Dictionary = {}
var last_dose: Dictionary = {}
## Le ferite per parte del corpo (sim/combat/wounds.gd): zoppicare, strisciare, braccio
## che molla la presa, busto che fa morire prima.
var wounds := Wounds.new()
## Vale la modalità Survival (SurvivalRules)? Solo per il giocatore: la rimette a ogni
## fotogramma ui/condition_overlay.gd da WorldState.survival, quindi non si salva.
var harsh := false:
	set(on):
		harsh = on
		wounds.harsh = on
var _last_update: float = -1.0


func add_effect(effect: StringName, now: float, onset: float, duration: float, damage: float, source: StringName) -> void:
	if effect == &"":
		return
	effects.append({
		"effect": effect, "start": now + onset, "end": now + onset + maxf(duration, 0.01),
		"damage": damage, "source": source,
	})
	if _last_update < 0.0:
		_last_update = now


## Fa passare il tempo fino a `now` (ore di gioco totali).
func update(now: float) -> void:
	if _last_update < 0.0:
		_last_update = now
		return
	if knocked_out_until >= 0.0 and now >= knocked_out_until:
		knocked_out_until = -1.0
		health = maxf(health, CombatRules.WAKE_HEALTH)
	if is_dying() and now >= dying_since + dying_hours() and not is_dead():
		_die(dying_cause, dying_by)
	if now <= _last_update or is_dead():
		_last_update = maxf(now, _last_update)
		return
	var from := _last_update
	var sick := false
	for e in effects:
		var a := maxf(from, e.start)
		var b := minf(now, e.end)
		if b > a:
			health -= e.damage * (b - a) / (e.end - e.start)
			if health <= 0.0 and cause_of_death == &"":
				cause_of_death = e.source
		if now < e.end:
			sick = true
	effects = effects.filter(func(e: Dictionary) -> bool: return now < e.end)
	if not is_dying():
		_bleed(now - from, now)
		wounds.mend(now - from)
	sick = sick or wounds.is_bleeding()  # chi perde sangue non si riprende
	if not sick and not is_dead() and not is_dying():
		health = minf(100.0, health + REGEN_PER_HOUR * (now - from))
	health = maxf(health, 0.0)
	_last_update = now


## Recupera salute (mangiando, NeedRules.eat): fino a 100. Non rialza chi è morto,
## moribondo o a terra svenuto: quelli hanno bisogno di soccorso, non di un panino.
func heal(amount: float) -> void:
	if amount <= 0.0 or is_dead() or is_dying() or knocked_out_until >= 0.0:
		return
	health = minf(100.0, health + amount)


## Ore di gioco dell'ultimo aggiornamento (−1 = mai).
func last_update() -> float:
	return _last_update


func is_dead() -> bool:
	return cause_of_death != &""


## A terra moribondo: respira ancora, ma senza soccorso muore.
func is_dying() -> bool:
	return dying_since >= 0.0 and not is_dead()


## Consuma fiato (non sotto zero). False se non ce n'era abbastanza: il gesto si fa lo
## stesso, ma male (guardia rotta, fendente fiacco). Il fiato riparte dopo REGEN_DELAY.
func spend_stamina(amount: float) -> bool:
	var enough := stamina >= amount
	stamina = maxf(0.0, stamina - maxf(amount, 0.0))
	_stamina_rest = BlockRules.REGEN_DELAY
	return enough


## Fa passare `seconds` secondi reali: correndo il fiato cala, altrimenti torna.
func breathe(seconds: float, sprinting: bool) -> void:
	if sprinting:
		stamina = maxf(0.0, stamina - BlockRules.SPRINT_PER_SECOND * seconds)
		_stamina_rest = BlockRules.REGEN_DELAY
		return
	if _stamina_rest > 0.0:
		_stamina_rest -= seconds
		return
	stamina = minf(BlockRules.STAMINA_MAX, stamina + BlockRules.REGEN_PER_SECOND * seconds)


## Ore che restano a un moribondo senza soccorso (0 se non lo è).
func dying_hours_left(now: float) -> float:
	return maxf(0.0, dying_since + dying_hours() - now) if is_dying() else 0.0


## Il sangue delle ferite (Wounds.bleed_rate) per `hours` ore: a zero non si muore
## subito, si resta a terra moribondi (soccorso possibile), come per un colpo.
func _bleed(hours: float, now: float) -> void:
	var rate := wounds.bleed_rate()
	if rate <= 0.0 or is_dead() or health <= 0.0:
		return
	health = maxf(health - rate * hours, 0.0)
	if health <= 0.0:
		knocked_out_until = -1.0
		dying_since = now
		dying_by = wounds.by
		dying_cause = &""  # da qui muore di ferite, anche se prima era crollato d'altro


## Crolla da solo e resta a terra moribondo di `cause` (il bere di chi ha toccato il
## fondo, Relapse): come per un colpo, c'è DYING_HOURS per soccorrerlo. False se è già
## a terra moribondo o morto.
func collapse(now: float, cause: StringName) -> bool:
	if is_dead() or is_dying():
		return false
	if _last_update < 0.0:
		_last_update = now
	knocked_out_until = -1.0
	dying_since = now
	dying_by = &""
	dying_cause = cause
	return true


## Muore adesso (il giocatore che si dissangua non resta moribondo: ui/condition_overlay.gd).
func die_now(cause: StringName, killer: StringName) -> void:
	if not is_dead():
		_die(cause, killer)


## Ha bisogno di qualcuno: moribondo, o vivo ma con le gambe che non lo reggono.
func needs_rescue() -> bool:
	return is_dying() or (not is_dead() and (not wounds.can_stand() or wounds.helpless()))


## Chi l'ha ridotto così (per chi soccorre e ha paura di lui).
func hurt_by() -> StringName:
	return dying_by if is_dying() else wounds.by


## Quante ore regge un moribondo: meno se è ferito al busto (Wounds.dying_factor).
func dying_hours() -> float:
	return CombatRules.DYING_HOURS * wounds.dying_factor()


## Manda a terra svenuto per `hours` (un colpo caricato alla testa, Wounds): non
## accorcia uno svenimento già più lungo e non tocca moribondi e morti.
func knock_out(now: float, hours: float, by: StringName) -> bool:
	if is_dead() or is_dying():
		return false
	knocked_out_until = maxf(knocked_out_until, now + hours)
	knocked_out_by = by
	return true


## Incassa un colpo (CombatRules) e dice com'è finita (CombatRules.Outcome):
## - a salute zero un colpo che non uccide (pugni, bastoni, attrezzi) lascia a terra
##   svenuti per `knockout_hours`;
## - uno che uccide (`lethal`: lame, armi da fuoco, esplosioni) lascia moribondi,
##   o morti subito se `outright` (arma da fuoco alla testa);
## - chi è già moribondo, o svenuto e colpito da un'arma che uccide, viene finito.
## Uno svenuto preso a pugni non perde altro.
func take_damage(amount: float, now: float, attacker_id: StringName, knockout_hours: float, lethal := false, outright := false) -> CombatRules.Outcome:
	if is_dead():
		return CombatRules.Outcome.NONE
	if _last_update < 0.0:
		_last_update = now
	if is_dying():
		_die(CombatRules.CAUSE_KILLED, attacker_id if attacker_id != &"" else dying_by)
		return CombatRules.Outcome.DEAD
	if knocked_out_until >= 0.0 and now < knocked_out_until:
		if not lethal:
			return CombatRules.Outcome.NONE
		health = 0.0
	else:
		health = maxf(health - maxf(amount, 0.0), 0.0)
		if health > 0.0:
			return CombatRules.Outcome.HURT
	if lethal and outright:
		_die(CombatRules.CAUSE_KILLED, attacker_id)
		return CombatRules.Outcome.DEAD
	if lethal:
		knocked_out_until = -1.0
		dying_since = now
		dying_by = attacker_id
		dying_cause = &""
		return CombatRules.Outcome.DYING
	knocked_out_until = now + knockout_hours
	knocked_out_by = attacker_id
	return CombatRules.Outcome.KNOCKED_OUT


## Un malessere che consuma piano (fame, sete): toglie salute e a zero si muore
## di `cause`. Non lascia a terra come un colpo.
func suffer(amount: float, cause: StringName) -> void:
	if is_dead() or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		_die(cause, &"")


## Soccorso in tempo: smette di morire, resta a terra ancora `rest_hours` e si
## rialza con poca salute. Chi non era moribondo ma non stava in piedi per le gambe
## (Wounds.can_stand) riceve solo il primo soccorso e riparte zoppicando.
## False se non c'era niente da soccorrere.
func rescue(now: float, rest_hours: float) -> bool:
	if not is_dying():
		return needs_rescue() and wounds.first_aid()  # rimesso in piedi, zoppo
	wounds.first_aid()
	dying_since = -1.0
	dying_cause = &""
	health = CombatRules.WAKE_HEALTH
	knocked_out_until = now + rest_hours
	knocked_out_by = dying_by
	return true


func _die(cause: StringName, killer: StringName) -> void:
	cause_of_death = cause if cause != &"" else CombatRules.CAUSE_WOUNDS
	killed_by = killer
	health = 0.0
	dying_since = -1.0


## A terra: svenuto per i colpi, moribondo o morto. Chi è a terra non vede, non
## sente e non sceglie niente (lo leggono la mente, il corpo, i furti e i testimoni).
func is_knocked_out(now: float) -> bool:
	return (knocked_out_until >= 0.0 and now < knocked_out_until) or dying_since >= 0.0 or is_dead()


## Gli effetti che si sentono adesso.
func active_effects(now: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for e in effects:
		if now >= e.start and now < e.end and not out.has(e.effect):
			out.append(e.effect)
	return out


func has_effect(effect: StringName, now: float) -> bool:
	return active_effects(now).has(effect)


## Vero se c'è qualcosa in incubazione (mangiato ma non ancora sentito).
func incubating(now: float) -> bool:
	for e in effects:
		if now < e.start:
			return true
	return false


## Dopo la morte (o per il debug): torna in salute, malesseri spariti.
## Per gli abitanti la morte è permanente (non si chiama mai); il giocatore si risveglia.
func revive(p_health: float = 50.0) -> void:
	health = p_health
	effects.clear()
	cause_of_death = &""
	killed_by = &""
	dying_since = -1.0
	knocked_out_until = -1.0
	wounds = Wounds.new()
	wounds.harsh = harsh


func to_dict() -> Dictionary:
	return {"health": health, "effects": effects.duplicate(true), "cause_of_death": cause_of_death,
		"knocked_out_until": knocked_out_until, "knocked_out_by": knocked_out_by,
		"dying_since": dying_since, "dying_by": dying_by, "dying_cause": dying_cause, "killed_by": killed_by, "stamina": stamina,
		"dependence": dependence.duplicate(), "last_dose": last_dose.duplicate(),
		"wounds": wounds.to_dict()}


static func from_dict(d: Dictionary) -> AgentCondition:
	var c := AgentCondition.new()
	c.health = float(d.get("health", 100.0))
	for e: Dictionary in d.get("effects", []):
		c.effects.append(e.duplicate())
	c.cause_of_death = StringName(d.get("cause_of_death", ""))
	c.knocked_out_until = float(d.get("knocked_out_until", -1.0))
	c.knocked_out_by = StringName(d.get("knocked_out_by", ""))
	c.dying_since = float(d.get("dying_since", -1.0))
	c.dying_by = StringName(d.get("dying_by", ""))
	c.dying_cause = StringName(d.get("dying_cause", ""))
	c.killed_by = StringName(d.get("killed_by", ""))
	c.stamina = float(d.get("stamina", BlockRules.STAMINA_MAX))
	c.wounds = Wounds.from_dict(d.get("wounds", {}))
	var dep: Dictionary = d.get("dependence", {})
	for k: Variant in dep:
		c.dependence[StringName(k)] = float(dep[k])
	var last: Dictionary = d.get("last_dose", {})
	for k: Variant in last:
		c.last_dose[StringName(k)] = float(last[k])
	return c
