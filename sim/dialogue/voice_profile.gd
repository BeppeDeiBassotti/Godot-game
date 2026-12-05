class_name VoiceProfile
extends Resource
## La voce di un abitante: come parla, non cosa dice (piano D1 in docs/schede/11_dialoghi.md).
## Una per abitante in data/dialogue/voci/<npc_id>.tres, scritte in tools/voci/<id>.gd e generate da tools/build_voices.gd.
## La legge LineGrammar.render() su ogni battuta, qualunque sistema l'abbia scelta:
## tic (intercalari in testa, in coda, in mezzo), parole sue, frasi tagliate o ripetute,
## e se dà del tu o del Lei al giocatore. Le frasi sue stanno in `book`.

## Quando dà del tu al giocatore (tra abitanti ci si dà sempre del tu).
enum Address { LEI, TU, TU_FROM_RAPPORT }

@export var npc_id: StringName = &""
@export var address: Address = Address.LEI
## Con TU_FROM_RAPPORT: da questa intesa in su passa al tu (DialogueSession.rapport()).
@export var tu_from_rapport: float = 30.0

## Intercalari in testa ("Mah.", "Boja,"). Quelli che finiscono con la virgola
## si attaccano alla frase con la minuscola.
@export var openers: Array[String] = []
@export_range(0, 1) var opener_chance: float = 0.0
## Intercalari quando è di cattivo umore (soddisfazione sotto LOW_MOOD): sostituiscono gli altri.
@export var low_mood_openers: Array[String] = []
## Code in fondo: con la virgola (", neh.") prendono il posto del punto finale,
## senza (" Boja.") si aggiungono dopo.
@export var closers: Array[String] = []
@export_range(0, 1) var closer_chance: float = 0.0
## Intercalari in mezzo, dopo la prima virgola ("cioè", "tipo").
@export var fillers: Array[String] = []
@export_range(0, 1) var filler_chance: float = 0.0
## Parole sue: parola → sostituta (parola intera, maiuscola rispettata).
@export var swaps: Dictionary = {}
@export_range(0, 1) var swap_chance: float = 1.0
## Laconico: tiene solo la prima frase, se quello che taglia non porta informazioni.
@export_range(0, 1) var cut_chance: float = 0.0
## Ripete l'ultima frase se è corta ("Mi pare. Mi pare.").
@export_range(0, 1) var echo_chance: float = 0.0
## Al massimo quanti tic per battuta.
@export var max_tics: int = 2
## Come saluta al posto di Buongiorno/Buonasera: "" = normale, "corto" = 'Giorno, 'Sera
## (secondo l'ora), altrimenti sempre questa parola ("Cerea", "Ciao").
@export var greeting: String = ""
## Una riga per la scheda F3 e per chi scrive le frasi.
@export_multiline var notes: String = ""
## Le frasi sue, per situazione (pesano più di quelle comuni).
@export var book: PhraseBook

const LOW_MOOD := 35.0
const DIR := "res://data/dialogue/voci/%s.tres"

static var _cache: Dictionary = {}


## Il saluto di questa voce per l'ora (`normal` = quello di tutti).
func greet(normal: String) -> String:
	if greeting == "":
		return normal
	if greeting == "corto":
		match normal:
			"Buongiorno": return "'Giorno"
			"Buon pomeriggio": return "'Sera"
			"Buonasera": return "'Sera"
		return normal
	return greeting


## La voce di un abitante, o null se non ne ha una.
static func for_npc(id: StringName) -> VoiceProfile:
	if _cache.has(id):
		return _cache[id]
	var path := DIR % id
	var v: VoiceProfile = load(path) as VoiceProfile if ResourceLoader.exists(path) else null
	_cache[id] = v
	return v
