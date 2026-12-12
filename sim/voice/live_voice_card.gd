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
