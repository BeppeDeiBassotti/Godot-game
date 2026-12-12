# Ernesto parla con Claude

Con Ernesto puoi scrivere quello che vuoi: risponde **Claude Haiku**, con il carattere di Ernesto, il suo modo di parlare, il suo umore e quello che ricorda di te. Cosa dice, e cosa succede dopo (se gli stai simpatico, se si offende, se ti fa un prezzo), lo decide sempre il gioco: Claude sceglie solo le parole. I segreti di Ernesto non vengono mai mandati a Claude, quindi non li può lasciar scappare.

## La prima volta: la chiave

Serve la stessa chiave API della sfera onnisciente (F2). Se l'hai già messa lì, non devi fare niente.

Se non l'hai ancora messa:

1. Vai da Ernesto e parlagli (E).
2. Sotto le risposte c'è un campo che dice "incolla qui la chiave API di Claude". Premi **T**.
3. Incolla la chiave (comincia con `sk-ant-`) con **Ctrl+V** e premi **Invio**.
4. In basso compare "Chiave salvata sul tuo PC". La chiave resta solo sul tuo computer, fuori dalla cartella del gioco: non finisce mai su GitHub.

## Come si usa

1. Parla con Ernesto (E).
2. Premi **T**, scrivi quello che vuoi dire, premi **Invio**.
3. Per un paio di secondi vedi «…» ed "Ernesto ci pensa…", poi arriva la risposta.
4. Le righe numerate funzionano come sempre (quelle restano le battute scritte del gioco).

Se Claude non risponde (niente internet, chiave sbagliata, troppo lento) Ernesto risponde con la battuta scritta del gioco, e in alto a destra c'è scritto perché.

## Quanto costa

Ogni frase è una richiesta a Claude Haiku: qualche decimo di centesimo.

## Spegnerla

Nel file `sfera_onnisciente.cfg` (in `%APPDATA%\Godot\app_userdata\` nella cartella del gioco) aggiungi:

```
[voce_ai]
attiva=false
```
