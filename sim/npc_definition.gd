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
@export var secrets: Array[Secret] = []
## La famiglia: altro_id -> ruolo che l'altro ha per lui (&"moglie", &"marito",
## &"padre", &"madre", &"figlio", &"figlia"). Marito e moglie partono in coppia
## (Bonds), i genitori sono quelli da cui corre un bambino (Childhood).
@export var family: Dictionary = {}
## Relazioni iniziali: altro_id -> Vector2(affetto, fiducia).
@export var initial_relationships: Dictionary = {}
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
## Statura rispetto a quella di base (circa 1,8 m).
@export_range(0.8, 1.2) var height_scale: float = 1.0
