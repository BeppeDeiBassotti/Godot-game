class_name NpcAction
extends Resource
## Un'azione che un NPC può scegliere. Generica e guidata dai dati:
## "mangiare all'osteria", "dormire a casa", "intagliare legno" sono tutte
## NpcAction con luogo, durata, bisogni soddisfatti e considerazioni diverse.

@export var id: StringName
@export var display_name: String
## Peso di base: moltiplica tutto il punteggio. Basso per le azioni di ripiego (es. idle).
@export var base_weight: float = 1.0
@export var considerations: Array[Consideration] = []
## Bonus per ora del giorno: x = ora/24, y = bonus 0..1.
## La routine è "gravità", non copione: alza il punteggio, non obbliga.
@export var routine_bonus: Curve
## Quanto pesa la routine: moltiplicatore finale = 1 + routine_strength * bonus.
@export var routine_strength: float = 4.0
## need_id -> punti recuperati per ora di gioco mentre l'azione è in corso.
@export var satisfies: Dictionary = {}
## Luogo fisso dove l'azione si svolge (&"" = ovunque).
@export var target_place: StringName = &""
## In alternativa al luogo fisso: va nel luogo APERTO più vicino con questo tag
## (es. &"acqua": la fontanella di casa, la fontana in piazza, il bancone dell'osteria).
@export var target_tag: StringName = &""
## Con target_tag: la distanza verso casa propria viene moltiplicata per questo valore,
## così l'NPC preferisce casa anche se è un po' più lontana (0.6 = fino a ~1,7 volte la distanza).
@export_range(0.1, 1.0) var home_preference: float = 0.6
## Con target_tag: quali luoghi vanno bene. ANY = quelli pubblici e i propri
## (nessuno beve a casa d'altri senza invito), OWN = solo i propri (il proprio letto),
## OTHERS = solo quelli degli altri (Don Livio che fa visita).
enum OwnerFilter { ANY, OWN, OTHERS }
@export var owner_filter: OwnerFilter = OwnerFilter.ANY
@export_group("Casa")
## Mangiare a casa: prende una porzione dalla dispensa (se è vuota l'azione vale 0).
@export var uses_pantry: bool = false
## Fare la spesa: porzioni che porta a casa nella dispensa.
@export var restocks_pantry: int = 0
## Cucinare per casa: si fa solo se in dispensa c'è qualcosa (non consuma porzioni).
@export var needs_pantry: bool = false
## Intanto si beve (il bicchiere all'osteria, le carte): punti di sete l'ora. Non è in
## `satisfies` perché non è il motivo per cui ci va, e non lo rende una cosa "per vivere"
## (Livelihood.is_essential): chi non ha soldi il bicchiere non lo prende lo stesso.
@export var quenches: float = 0.0
## Un turno di lavoro (il banco, la scuola, il pascolo): finita un'ora se ne fa un'altra
## di fila. Le altre azioni appena finite per un po' non si rifanno (RepeatRules).
@export var shift: bool = false
@export_group("")
@export var duration_hours: float = 1.0
## Se falso, l'azione non si interrompe per parlare col giocatore (es. dormire).
@export var interruptible: bool = true

@export_group("Corpo")
## Animazione del corpo mentre l'azione si svolge sul posto (vedi le animazioni
## di actors/character/character_model.tscn): &"dormire", &"bere", &"lavarsi",
## &"estirpare", &"intagliare", &"mangiare", &"seduto", &"parlare",
## &"guardarsi_intorno", &"accovacciato", ... &"" = in piedi fermo.
@export var animation: StringName = &""
## Tipo di postazione (world/postazione.gd) a cui mettersi per farla: &"cucina",
## &"dietro_banco", &"carte", &"mungere", &"altare"... L'NPC va a quella libera più
## vicina nel luogo e si gira dalla parte giusta. &"" = dove capita nel luogo.
@export var station: StringName = &""
## Oggetto di scena da tenere mentre la si fa (vedi sim/activity_props.gd): &"" =
## quello della sua animazione (il portatile per &"portatile", la zappa per
## &"zappare"...), ActivityProps.NONE = niente.
@export var prop: StringName = &""
## Se non vuoto, arrivato sul posto l'NPC cerca lì vicino un oggetto di questo
## tipo (es. &"legna") e lo raccoglie, con la stessa animazione del giocatore.
@export var pick_up_item: StringName = &""
## Con pick_up_item: non raccoglie se ne porta già almeno questi.
@export var pick_up_limit: int = 2
## Se non vuoto, all'inizio dell'azione sul posto l'NPC usa (e consuma) un
## oggetto di questo tipo, se ce l'ha (es. intagliare consuma &"legna").
@export var consumes_item: StringName = &""
## Quello che l'azione gli fa arrivare in tasca quando comincia sul posto: id
## dell'oggetto -> quanti (li crea il registro, ctx.items), finché di quel tipo ne ha
## meno di `gains_limit`. La roba che Bill ritira da quello della corriera: per chi non
## produce niente con le sue mani; chi raccoglie da terra usa pick_up_item.
@export var gains: Dictionary = {}
@export var gains_limit: int = 4
## Se non vuoto, l'azione si fa con questa bestia con un nome (AnimalRegistry): morta
## la bestia non si fa più (nessuno corre dietro a un cane che non c'è).
@export var needs_animal: StringName = &""


## Vero se l'azione si può fare adesso: c'è un luogo adatto e ci si può entrare,
## e se serve la dispensa non è vuota. Non guarda la voglia (considerazioni).
func is_available(mind: NpcMind, ctx: WorldContext) -> bool:
	if target_tag != &"" and choose_target(mind, ctx) == &"":
		return false  # nessun luogo adatto aperto
	if target_tag == &"" and target_place != &"" and not _can_enter(mind, ctx, target_place):
		return false  # porta chiusa a chiave o appena trovata chiusa
	if uses_pantry or needs_pantry:
		var home := ctx.household_of(mind.npc_id)
		if home != null and home.pantry <= 0:
			return false  # dispensa vuota: prima bisogna fare la spesa
	if needs_animal != &"" and ctx.animals != null and ctx.animals.is_dead(needs_animal):
		return false  # la bestia è morta
	if not Livelihood.affordable(self, mind, null, ctx):
		return false  # costa e non ha i soldi (il cibo invece si prende lo stesso)
	return true


## L'ora del giorno `hour` (0..24) è dentro la fascia della sua routine.
func in_routine(hour: float) -> bool:
	return routine_bonus != null and routine_bonus.sample(fposmod(hour, 24.0) / 24.0) >= 0.95


func score(mind: NpcMind, ctx: WorldContext) -> float:
	if not is_available(mind, ctx):
		return 0.0
	var s := base_weight
	for c in considerations:
		s *= c.evaluate(mind, ctx)
		if s <= 0.0:
			return 0.0
	if routine_bonus != null:
		s *= 1.0 + routine_strength * routine_bonus.sample(fposmod(ctx.hour, 24.0) / 24.0)
	if consumes_item != &"" and mind.agent != null and SubstanceHabits.still_on(mind.agent.condition, consumes_item, ctx.total_hours()):
		return 0.0  # ne ha ancora in corpo: non ne prende un'altra subito
	if consumes_item != &"" and mind.agent != null and not mind.agent.condition.dependence.is_empty():
		s *= Dependence.pull(mind.agent.condition, consumes_item, ctx.total_hours())  # la voglia (scheda 16)
	return s * ctx.rng.randf_range(0.95, 1.05)  # rumore anti-robot


## Dove andare per questa azione. &"" = ovunque (o nessun luogo disponibile, con target_tag).
func choose_target(mind: NpcMind, ctx: WorldContext) -> StringName:
	if target_tag == &"":
		return target_place
	var here: Vector3 = ctx.npc_positions.get(mind.npc_id, Vector3.ZERO)
	var best: StringName = &""
	var best_cost := INF
	for p in ctx.open_places_with_tag(target_tag):
		if not _suits(p, mind, ctx):
			continue
		var cost := here.distance_to(p.position)
		if p.id == mind.home_place:
			cost *= home_preference
		else:
			var crowd := MindMemory.place_cost(mind, ctx.people_at(p.id, mind.npc_id), p.id)
			if crowd > 1.0:  # c'è qualcuno con cui ce l'ha, o un brutto ricordo: gli sembra più lontano
				cost = (cost + MindMemory.DETOUR_BASE) * crowd
		if cost < best_cost:
			best_cost = cost
			best = p.id
	return best


## Tutti i luoghi dove questa azione si può fare adesso (per chi sceglie da fuori:
## MindPilot). Con un luogo fisso è quello; senza luogo, vuoto.
func target_options(mind: NpcMind, ctx: WorldContext) -> Array[StringName]:
	var out: Array[StringName] = []
	if target_tag == &"":
		if target_place != &"":
			out.append(target_place)
		return out
	for p in ctx.open_places_with_tag(target_tag):
		if _suits(p, mind, ctx):
			out.append(p.id)
	return out


## Vero se il luogo `p` (aperto, con il tag giusto) va bene a `mind` per questa azione.
func _suits(p: PlaceInfo, mind: NpcMind, ctx: WorldContext) -> bool:
	var mine := ctx.lives_at(mind.npc_id, p)  # suo o di chi abita con lui
	if owner_filter == OwnerFilter.ANY and p.owner_id != &"" and not mine:
		return false
	# OWN (il letto): il suo, o quello di chi sta con lui; non quello del figlio
	if owner_filter == OwnerFilter.OWN and p.owner_id != mind.npc_id and not (mind.family.get(p.owner_id, &"") in Childhood.SPOUSES):
		return false
	if owner_filter == OwnerFilter.OTHERS and (p.owner_id == &"" or mine):
		return false
	if owner_filter == OwnerFilter.OTHERS and not ctx.owner_at_home(p.owner_id):
		return false  # una visita a casa vuota non ha senso
	return _can_enter(mind, ctx, p.id)


static func _can_enter(mind: NpcMind, ctx: WorldContext, place: StringName) -> bool:
	return not ctx.is_shut_out(mind.npc_id, place) and not mind.is_shut_out_of(place, ctx.total_hours())


## Chiamata una volta, al primo tick in cui l'NPC è sul posto.
func start(mind: NpcMind, ctx: WorldContext) -> void:
	Livelihood.settle(self, mind, ctx)  # quello che costa e quello che rende (listino)
	if uses_pantry or restocks_pantry > 0:
		var home := ctx.household_of(mind.npc_id)
		if home != null:
			if uses_pantry:
				home.take_portion()
			if restocks_pantry > 0:
				home.restock(restocks_pantry)
	if consumes_item != &"" and mind.agent != null:
		var item := mind.agent.inventory.find(consumes_item)
		if item != null:
			Inventory.consume(item, mind.agent.inventory, mind.npc_id, ctx.total_hours())
			# la grappa, il trinciato: l'effetto è lo stesso del giocatore, e a volte
			# esagera con una dose in più (SubstanceHabits, scheda 16)
			SubstanceHabits.consume(mind, consumes_item, ctx)
	_gain(mind, ctx)


## Quello che l'azione gli fa arrivare in tasca (gains), finché c'è posto.
func _gain(mind: NpcMind, ctx: WorldContext) -> void:
	if gains.is_empty() or mind.agent == null or ctx.items == null:
		return
	var inv := mind.agent.inventory
	for key: Variant in gains:
		var def := ItemDefinition.find(StringName(key))
		if def == null:
			continue
		for i in int(gains[key]):
			if inv.count(def.id) >= gains_limit:
				break
			var item := ctx.items.create(def, mind.npc_id)
			if not Inventory.transfer(item, null, inv, mind.npc_id, ctx.total_hours()):
				break


## Vero se, per questa azione, ha senso andare a raccogliere qualcosa.
func wants_to_pick_up(mind: NpcMind) -> bool:
	if pick_up_item == &"":
		return false
	return mind.agent == null or mind.agent.inventory.count(pick_up_item) < pick_up_limit


## Chiamata a ogni tick mentre l'azione è in corso e l'NPC è sul posto.
func perform(mind: NpcMind, delta_hours: float, _ctx: WorldContext) -> void:
	for key: Variant in satisfies:
		# Le chiavi possono arrivare dal .tres come String: normalizziamo.
		var need: Need = mind.needs.get(StringName(key))
		if need != null:
			need.satisfy(float(satisfies[key]) * delta_hours)
	if quenches > 0.0:
		var thirst: Need = mind.needs.get(&"sete")
		if thirst != null:
			thirst.satisfy(quenches * delta_hours)
