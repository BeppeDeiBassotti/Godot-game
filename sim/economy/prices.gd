class_name Prices
extends RefCounted
## I prezzi base del listino (PriceList): quanto vale una cosa per chiunque, prima
## che ci mettano la testa bisogni, carattere e rapporti (Appraisal).

static var _list: PriceList


## Il listino del gioco (caricato una volta).
static func list() -> PriceList:
	if _list == null:
		_list = load(PriceList.PATH) as PriceList
		if _list == null:
			_list = PriceList.new()
	return _list


## Prezzo base di `def`, in euro (almeno 1). `prices` facoltativo per i test.
static func base(def: ItemDefinition, prices: PriceList = null) -> int:
	var l := prices if prices != null else list()
	if def == null:
		return l.default_price
	if l.by_item.has(def.id) or l.by_item.has(String(def.id)):
		return maxi(1, int(l.by_item.get(def.id, l.by_item.get(String(def.id)))))
	var best := -1
	for key: Variant in l.by_tag:
		if def.has_tag(StringName(key)):
			best = maxi(best, int(l.by_tag[key]))
	return maxi(1, best if best >= 0 else l.default_price)


## Si può vendere e comprare? No per chiavi, ricordi, soldi e quello che il listino esclude.
static func tradable(def: ItemDefinition, prices: PriceList = null) -> bool:
	if def == null or def.is_key():
		return false
	var l := prices if prices != null else list()
	for tag: StringName in l.not_for_sale_tags:
		if def.has_tag(tag):
			return false
	return true


## Gli euro di partenza di `id` (abitante o giocatore).
static func starting_purse(id: StringName, prices: PriceList = null) -> int:
	var l := prices if prices != null else list()
	if id == AgentState.PLAYER_ID:
		return l.player_purse
	return int(l.purses.get(id, l.purses.get(String(id), 0)))
