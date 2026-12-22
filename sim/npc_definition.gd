class_name NpcDefinition
extends Resource
## Scheda di un NPC, modificabile nell'editor (data/npcs/*.tres).
## È un "modello": NpcMind.from_definition() ne fa una copia viva.

@export var id: StringName
@export var display_name: String
## Come lo chiamano tutti, se non è la prima parola del nome: "Pina" per Giuseppina
## Rinaldi. Vuoto = la prima parola di `display_name` (NpcMind.first_name()).
@export var short_name: String = ""
@export var age: int
@export_multiline var description: String
@export var personality: Personality
## Il luogo di casa (preferito per bere, lavarsi, dormire).
@export var home_place: StringName
@export var needs: Array[Need] = []
@export var actions: Array[NpcAction] = []
## Gli impegni fissi della sua giornata (l'agenda di ogni giorno nasce da qui).
@export var schedule: Array[Commitment] = []
## Obiettivi a medio termine che può darsi (vedi docs/schede/06_obiettivi.md).
@export var goals: Array[GoalDefinition] = []
## I favori che il giocatore gli può chiedere (GoalDefinition con ask_text): se dice
## di sì diventano un suo obiettivo (GoalTalk).
@export var favours: Array[GoalDefinition] = []
## Lo scopo di vita, a parole: per ora si racconta soltanto (F3, più avanti i dialoghi).
@export var life_goal: String = ""
## La famiglia: altro_id -> ruolo che l'altro ha per lui (&"moglie", &"marito",
## &"padre", &"madre", &"figlio", &"figlia"). Marito e moglie partono in coppia
## (Bonds), i genitori sono quelli da cui corre un bambino (Childhood).
@export var family: Dictionary = {}
## Relazioni iniziali: altro_id -> Vector2(affetto, fiducia).
@export var initial_relationships: Dictionary = {}
## Chi detesta dall'inizio e come lo porta: altro_id -> Loathing.MODE_HIDDEN (di nascosto)
## o Loathing.MODE_OPEN (apertamente). L'affetto basso sta in `initial_relationships`.
@export var loathing: Dictionary = {}
## Dove lavora: place_id -> mestiere da dire ("osteria" -> "ostessa"). Lì il suo ruolo
## è "lavoro" (RoleRules): le battute @lavoro valgono solo lì, e se il posto è una
## bottega (tag &"bottega") è aperta solo quando lui c'è (ShopRules).
@export var workplaces: Dictionary = {}
## Frasi dell'NPC. Se vuoto usa solo il frasario comune (data/dialogue/base_phrases.tres).
@export var phrase_book: PhraseBook
## Oggetti che ha addosso all'inizio (es. le chiavi di casa).
@export var starting_items: Array[ItemDefinition] = []
## Oggetti comuni a cui è attaccato più o meno di quanto direbbero le sue giornate
## (id del tipo -> 0..1; 1 = lo riconosce tra cento, 0 = non sa di averlo). Vedi Ownership.
@export var attachments: Dictionary = {}

@export_group("Casa")
## Abitudine con la porta e le chiavi (vedi Household.KeyHabit).
@export var key_habit: Household.KeyHabit = Household.KeyHabit.OPEN_BY_DAY
## Dove tiene la chiave di scorta: &"cassapanca", &"cassetto", &"sotto_zerbino", ...
@export var spare_key_spot: StringName = &"cassapanca"
## Porzioni di cibo in dispensa all'inizio.
@export var pantry_start: int = 4
@export_group("")

@export_group("Aspetto")
## Colori del corpo low-poly (actors/character/character_model.tscn).
@export var skin_color := Color(0.87, 0.69, 0.56)
@export var shirt_color := Color(0.36, 0.42, 0.33)
@export var pants_color := Color(0.27, 0.24, 0.22)
@export var hair_color := Color(0.25, 0.18, 0.12)
## Barba (stesso colore dei capelli): 0 = niente, 1 = corta, 2 = barbone lungo.
@export_range(0, 2) var beard := 0
@export var shoes_color := Color(0.18, 0.14, 0.11)
## Pettinatura (vedi CharacterOutfit.HAIR_STYLES): &"" = corti (quella dell'omino), &"lunghi",
## &"crocchia", &"codino", &"calvo" (solo ai lati).
@export var hair_style: StringName = &""
## Cosa porta in testa (CharacterOutfit.HEADWEAR): &"" niente, &"coppola", &"kepi", &"lana", &"cappello".
@export var headwear: StringName = &""
## Capi e accessori sopra il corpo (CharacterOutfit.GARMENTS): &"gonna", &"grembiule", &"gilet",
## &"sciarpa", &"tonaca", &"camice", &"fascia", &"occhiali".
@export var outfit: Array[StringName] = []
## Colore dei capi e del copricapo (grembiule, cappello, sciarpa...).
@export var accent_color := Color(0.4, 0.33, 0.25)
## Abiti alternativi: nome (&"lavoro", &"lavoro_grembiule", &"pigiama") -> Dictionary con i campi
## che cambiano: "shirt", "pants", "shoes", "accent" (Color), "headwear" (StringName), "outfit"
## (Array di capi). Quando indossarli lo dice OutfitRules; vuoto = veste sempre lo stesso abito.
@export var looks: Dictionary = {}
## Il guardaroba (ClothingRules): abito (&"" = di tutti i giorni, &"lavoro", &"casa",
## &"pigiama", &"festa") -> id dei capi (ItemDefinition con wear_slot). I capi nascono
## veri, suoi, alla prima partita: addosso quelli di tutti i giorni, gli altri nel baule di
## casa. Vuoto = veste sempre come dicono i colori qui sopra (e `looks`).
@export var clothes: Dictionary = {}
## Colore di ogni pezzo (CharacterOutfit.GARMENTS o copricapo) quando non è `accent_color`:
## lo riempie ClothingRules.compose() con i colori dei capi indossati.
@export var garment_colors: Dictionary = {}
## Statura rispetto a quella di base (circa 1,8 m).
@export_range(0.8, 1.2) var height_scale: float = 1.0


## La scheda con l'abito `look` indosso (una copia: la risorsa condivisa non si tocca).
## Se l'abito non esiste, o è &"", torna la scheda così com'è.
func with_look(look: StringName) -> NpcDefinition:
	if look == &"" or not looks.has(look):
		return self
	var d := looks[look] as Dictionary
	var c := duplicate() as NpcDefinition
	if d.has("shirt"):
		c.shirt_color = d["shirt"]
	if d.has("pants"):
		c.pants_color = d["pants"]
	if d.has("shoes"):
		c.shoes_color = d["shoes"]
	if d.has("accent"):
		c.accent_color = d["accent"]
	if d.has("headwear"):
		c.headwear = StringName(d["headwear"])
	if d.has("outfit"):
		var garments: Array[StringName] = []
		for g: Variant in d["outfit"]:
			garments.append(StringName(g))
		c.outfit = garments
	return c
