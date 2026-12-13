class_name LiveVoiceCard
extends Resource
## La scheda del carattere che va al modello quando un abitante parla con Claude
## (LiveVoice). Solo fatti che il personaggio direbbe a chiunque: **mai i segreti**.
## Quello che l'abitante sa dire sui segreti lo decide la simulazione, turno per
## turno (argomenti al livello concesso, battuta decisa dal gioco), non questa scheda.
## Una scheda = un abitante: data/voce_ai/<id>.tres.

## Chi è, la sua storia pubblica, la famiglia, i gusti, le paure dette.
@export_multiline var character: String = ""
## Cose su cui chiude il discorso (senza dire perché): le domande che lo mettono in difficoltà.
@export_multiline var closes_on: String = ""
## Solo per un abitante guidato per intero dal modello (MindPilot, esperimento con Bill):
## quello che sa e tiene per sé. Lì è il modello a decidere se e a chi dirlo; con la
## voce normale (LiveVoice) questo campo non parte mai.
@export_multiline var inner: String = ""
## Vero se la scheda vale solo quando l'abitante è guidato per intero dal modello
## (interruttore "Bill AI"): spento, parla con le battute scritte come tutti.
@export var pilot_only: bool = false
