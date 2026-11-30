class_name DialogueMenu
extends Resource
## L'elenco delle risposte che il giocatore può dare (vedi DialogueChoice).
## Il menu comune sta in data/dialogue/scelte_base.tres; in futuro un NPC
## potrà averne uno suo che si aggiunge, come per i frasari.

@export var choices: Array[DialogueChoice] = []
## Voci che il giocatore può inventare su qualcuno (vedi RumorTemplate).
@export var invented_rumors: Array[RumorTemplate] = []
