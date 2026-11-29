extends Node
## Autoload "SaveSystem": salverà solo la parte sim/ (menti, mondo, orologio).
## La scena si ricostruisce al caricamento.
## TODO(milestone 5): serializzare GameClock.time, WorldState.minds e Director.logic in JSON.

const SAVE_PATH := "user://savegame.json"


func save_game() -> void:
	push_warning("SaveSystem.save_game(): non ancora implementato")


func load_game() -> void:
	push_warning("SaveSystem.load_game(): non ancora implementato")
