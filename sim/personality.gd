class_name Personality
extends Resource
## Il carattere di un NPC: i sei assi (0..100) letti direttamente dall'IA, più
## tratti, valori e gusti (vedi docs/schede/10_facce_e_carattere.md).
## Le regole che leggono tratti, valori e gusti stanno in CharacterTraits; la lenta
## deriva degli assi nel tempo in CharacterDrift. Nella mente viva c'è una copia
## (NpcMind.from_definition() la duplica): la risorsa in data/ non cambia mai.

const AXES: Array[StringName] = [&"sociability", &"trust", &"curiosity", &"impulsivity", &"morality", &"courage"]
## Il profilo della memoria (non assi: non derivano col tempo): quanto a lungo tiene i
## torti (grudge, "rancore") e i favori (gratitude, "gratitudine"). 50 = come tutti;
## letti da MindMemory.grudge_factor / gratitude_factor.
const MEMORY_PROFILE: Array[StringName] = [&"grudge", &"gratitude"]

@export_range(0, 100) var sociability: float = 50.0
@export_range(0, 100) var trust: float = 50.0
@export_range(0, 100) var curiosity: float = 50.0
@export_range(0, 100) var impulsivity: float = 50.0
@export_range(0, 100) var morality: float = 50.0
## Coraggio (scheda 24, richiesta dell'utente del 12/12/2026): se affronta o scappa,
## quanto ci mette a spaventarsi e quanto dura il terrore (Assault.courage, Terror).
@export_range(0, 100) var courage: float = 50.0
## Rancore: quanto a lungo si tiene un torto (Ernesto mesi, Nino un giorno).
@export_range(0, 100) var grudge: float = 50.0
## Gratitudine: quanto a lungo si ricorda un favore o una gentilezza.
@export_range(0, 100) var gratitude: float = 50.0

## Tratti (id in CharacterTraits.TRAITS): &"riservato", &"orgoglioso", &"generoso"...
## Ognuno ha un effetto preciso sulle scelte, sulle reazioni o sulla faccia.
@export var traits: Array[StringName] = []
## Valori (id in CharacterTraits.VALUES -> 0..100, 50 = indifferente): quanto gli
## importano famiglia, fede, soldi, verità... Pesano sui torti e sui gesti degli altri.
@export var values: Dictionary = {}
## Gusti: id di azioni, luoghi, animazioni, oggetti o tag che gli piacciono o no.
@export var likes: Array[StringName] = []
@export var dislikes: Array[StringName] = []

## Quello che sta solo nella scheda (bibbia dei personaggi, docs/personaggi/): non cambia
## durante la partita e quindi non si salva, un salvataggio vecchio lo prende da qui.
## Paure personali (id in Fears.CATALOG): la prima è quella che confida.
@export var fears: Array[StringName] = []
## Come va nel panico (id in Panic.STYLES).
@export var panic_style: StringName = &""
## Oggetti (id) che lo fanno felice, e oggetti che è un'offesa regalargli (GiftTalk).
@export var gifts_loved: Array[StringName] = []
@export var gifts_hated: Array[StringName] = []
## Il desiderio di questi giorni e quello di quest'anno, a parole (WishTalk; quello di una
## vita è NpcDefinition.life_goal), e gli oggetti che esaudiscono il primo.
@export var wish_small: String = ""
@export var wish_medium: String = ""
@export var wish_items: Array[StringName] = []


## Valore di un asse per nome (&"sociability", &"curiosity", ...). 50 se l'asse non esiste.
func get_axis(axis: StringName) -> float:
	if axis in AXES:
		return get(axis)
	return 50.0


func set_axis(axis: StringName, value: float) -> void:
	if axis in AXES:
		set(axis, clampf(value, 0.0, 100.0))


## Moltiplicatore 0.5..1.5 usato per modulare il decadimento dei bisogni.
## Esempio: Rosa (socievolezza 90) perde socialità molto più in fretta di Ernesto (25).
func decay_multiplier(axis: StringName) -> float:
	return lerpf(0.5, 1.5, get_axis(axis) / 100.0)


func has_trait(id: StringName) -> bool:
	return traits.has(id)


## Quanto gli importa un valore (0..100); 50 se non l'ha mai detto.
func value_of(id: StringName) -> float:
	return float(values.get(id, values.get(String(id), 50.0)))


## +1 se gli piace almeno uno di `tags`, -1 se non gli piace, 0 se gli è indifferente.
func taste(tags: Array[StringName]) -> int:
	for t in tags:
		if t == &"":
			continue
		if dislikes.has(t):
			return -1
	for t in tags:
		if t != &"" and likes.has(t):
			return 1
	return 0


## Copia viva, con i suoi elenchi (gli Array non restano in comune con la risorsa).
func living_copy() -> Personality:
	var p := Personality.new()
	p.load_dict(to_dict())
	p.fears = fears.duplicate()
	p.panic_style = panic_style
	p.gifts_loved = gifts_loved.duplicate()
	p.gifts_hated = gifts_hated.duplicate()
	p.wish_small = wish_small
	p.wish_medium = wish_medium
	p.wish_items = wish_items.duplicate()
	return p


func to_dict() -> Dictionary:
	var d := {}
	for a in AXES + MEMORY_PROFILE:
		d[String(a)] = get(a)
	d["traits"] = traits.map(func(t: StringName) -> String: return String(t))
	var v := {}
	for k: Variant in values:
		v[String(k)] = float(values[k])
	d["values"] = v
	d["likes"] = likes.map(func(t: StringName) -> String: return String(t))
	d["dislikes"] = dislikes.map(func(t: StringName) -> String: return String(t))
	return d


static func from_dict(d: Dictionary) -> Personality:
	var p := Personality.new()
	p.load_dict(d)
	return p


func load_dict(d: Dictionary) -> void:
	# un salvataggio di prima del coraggio e del profilo della memoria tiene i valori
	# della scheda (o 50 per chi non ne ha)
	for a in AXES + MEMORY_PROFILE:
		set(a, float(d.get(String(a), get(a))))
	traits.clear()
	for t: Variant in d.get("traits", []):
		traits.append(StringName(t))
	values = {}
	var v: Dictionary = d.get("values", {})
	for k: Variant in v:
		values[StringName(k)] = float(v[k])
	likes.clear()
	for t: Variant in d.get("likes", []):
		likes.append(StringName(t))
	dislikes.clear()
	for t: Variant in d.get("dislikes", []):
		dislikes.append(StringName(t))
