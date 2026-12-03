class_name OrdinanceDefinition
extends Resource
## Un'ordinanza del sindaco (scheda 17): un manifesto alla bacheca del municipio che dice
## cosa l'appuntato multa. Contenuto, non codice: le scrive tools/build_ordinances.gd in
## data/ordinanze/<id>.tres. Lo stato vivo (quali sono in vigore, i patentini) è in
## OrdinanceBook; le regole in Ordinances.

@export var id: StringName = &""
## Il titolo sul manifesto.
@export var title: String = ""
## Il testo del manifesto, come lo scrive il sindaco.
@export_multiline var text: String = ""
## Il verbo del ricordo di chi la viola (es. &"peed_in_public").
@export var verb: StringName = &""
## La multa, in euro.
@export var fine: int = 0
## Dove vale: Ordinances.AREA_VILLAGE (nell'abitato) o Ordinances.AREA_ANYWHERE.
@export var area: StringName = &"abitato"
## Da che giorno di gioco vale (0 = da sempre).
@export var since_day: int = 0
