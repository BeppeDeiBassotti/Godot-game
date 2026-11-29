class_name LockDefinition
extends Resource
## Una serratura del paese (data/locks/*.tres): la porta di una casa, una
## cantina, un baule. Le chiavi che la aprono sono ItemDefinition con
## `opens_lock` uguale a `id`. Lo stato vivo (chiusa, forzata) sta in LockRegistry.

## Stesso id usato da porte e contenitori (`lock_id`): &"casa_ernesto", &"cantina_ernesto".
@export var id: StringName
## Come la si nomina a schermo: "la porta di casa di Ernesto".
@export var display_name: String
## Di chi è (id dell'NPC o &"player"): è lui che si accorge se una chiave sparisce.
@export var owner_id: StringName
## Luogo in cui si trova (place_id), per i ricordi e le voci.
@export var place_id: StringName
## Chiusa a chiave all'inizio della partita.
@export var starts_locked: bool = false
## Quanto è difficile scassinarla (0 = un lucchetto da niente, 1 = una porta blindata).
@export_range(0.0, 1.0) var difficulty: float = 0.5
