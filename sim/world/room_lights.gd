class_name RoomLights
extends RefCounted
## Le lampade del paese, una per stanza (RoomInfo): quali sono accese adesso. Quando è buio
## chi è sveglio accende la stanza in cui sta e la spegne quando esce o si addormenta; il
## giocatore può accendere e spegnere a mano qualunque lampada. Sta in WorldState.lights,
## la aggiorna WorldState due volte al secondo, i corpi sono in world/luci_stanze.gd.
## Logica pura: il tempo è in ore di gioco totali. Vedi docs/sistemi/vita_quotidiana.md.

## Tra queste ore (0..24) dentro serve la lampada.
const DARK_FROM := 18.0
const DARK_UNTIL := 7.0
## Ore di gioco in cui la lampada resta accesa dopo che l'ultimo sveglio è uscito o si è
## addormentato (circa sei secondi veri): chi passa un momento di là la ritrova accesa.
const LEAVE_HOURS := 0.04
## Dopo quanto un abitante riaccende la luce che il giocatore gli ha spento.
const RELIGHT_HOURS := 0.03
## Qui la luce la accende anche il giocatore entrando, come a casa sua: di notte un
## gabinetto al buio non si trova.
const PLAYER_KINDS: Array[StringName] = [&"bagno", &"latrina"]

## id delle stanze accese -> true.
var lit: Dictionary = {}
## Accese a mano dal giocatore: restano così finché non le spegne o fa giorno.
var by_hand: Dictionary = {}
## Spente a mano dal giocatore -> ora in cui l'ha fatto.
var put_out: Dictionary = {}
## Stanza accesa -> ultima ora in cui c'era qualcuno sveglio.
var _last_awake: Dictionary = {}
var _was_dark := false


static func is_dark(hour: float) -> bool:
	return hour >= DARK_FROM or hour < DARK_UNTIL


func is_lit(room_id: StringName) -> bool:
	return lit.has(room_id)


## Il giocatore è uno che in questa stanza la luce la accende entrando?
static func lights_for_player(room: RoomInfo) -> bool:
	return room != null and (room.owner_id == AgentState.PLAYER_ID or room.kind in PLAYER_KINDS)


## Un giro: `residents` e `player_rooms` sono room_id -> true, le stanze dove c'è un abitante
## sveglio e quella dove il giocatore accende entrando.
func update(hour: float, now: float, residents: Dictionary, player_rooms: Dictionary) -> void:
	var dark := is_dark(hour)
	if not dark:
		if _was_dark:  # fa giorno: si spegne tutto; di giorno una lampada si accende solo a mano
			by_hand.clear()
		put_out.clear()
		_last_awake.clear()
		lit = by_hand.duplicate()
		_was_dark = false
		return
	_was_dark = true
	for id: StringName in put_out.keys():
		if residents.has(id):
			if now - float(put_out[id]) >= RELIGHT_HOURS:
				put_out.erase(id)
		elif not player_rooms.has(id):
			put_out.erase(id)  # il giocatore è uscito: la prossima volta si riaccende
	for present: Dictionary in [residents, player_rooms]:
		for id: StringName in present:
			if not put_out.has(id):
				lit[id] = true
				_last_awake[id] = now
	for id: StringName in lit.keys():
		if by_hand.has(id) or residents.has(id) or player_rooms.has(id):
			continue
		if now - float(_last_awake.get(id, -INF)) > LEAVE_HOURS:
			lit.erase(id)
			_last_awake.erase(id)


## Il giocatore preme l'interruttore: restituisce com'è adesso la lampada.
func toggle(room_id: StringName, now: float) -> bool:
	if lit.has(room_id):
		lit.erase(room_id)
		by_hand.erase(room_id)
		_last_awake.erase(room_id)
		put_out[room_id] = now
		return false
	lit[room_id] = true
	by_hand[room_id] = true
	put_out.erase(room_id)
	return true


func to_dict() -> Dictionary:
	return {"lit": lit.keys(), "by_hand": by_hand.keys()}


func load_dict(d: Dictionary) -> void:
	lit.clear()
	by_hand.clear()
	put_out.clear()
	_last_awake.clear()
	_was_dark = false
	for id: Variant in d.get("lit", []):
		lit[StringName(id)] = true
	for id: Variant in d.get("by_hand", []):
		by_hand[StringName(id)] = true
