# L'editor dei dialoghi dentro Godot

Una scheda **Dialoghi** in alto nell'editor di Godot, accanto a 2D, 3D, Script e AssetLib. Serve a cambiare, aggiungere e togliere i testi di un abitante **senza toccare il codice**: le frasi di tutti i giorni, le domande del menu con le risposte, e le scene scritte a mano come riquadri collegati da frecce.

Per ora è una **prova solo con Bill**: gli altri abitanti si aggiungono quando l'editor ti va bene.

## 1. Aprirlo

1. In **GitHub Desktop** premi **Fetch origin** e poi **Pull origin**, come sempre.
2. Apri il progetto in **Godot 4.7.2**. Se chiede di ricaricare, scegli **Ricarica**.
3. In alto al centro, accanto a **2D**, **3D**, **Script**, **AssetLib**, c'è **Dialoghi**: cliccalo.
4. In alto a sinistra c'è **Abitante:** con **Bill** già scelto.

Se la scheda non c'è: menu **Progetto → Impostazioni del progetto… → Plugin**, e metti la spunta su **Editor dei dialoghi**.

## 2. Il pulsante Salva

Le modifiche restano nell'editor finché non premi **Salva** (in alto, accanto ad Abitante). Salva scrive i file e aggiorna subito i dati che usa il gioco: premi **Play** e le frasi nuove ci sono già. **Ctrl+S non basta**: usa il pulsante Salva della scheda.

**Ricarica** butta via quello che non hai salvato e rilegge i file.

Poi porti tutto su GitHub con GitHub Desktop, come per ogni altra modifica: scrivi una riga nel riquadro **Summary** in basso a sinistra, premi **Commit to …** e poi **Push origin**. Se preferisci, dimmi "ho cambiato i dialoghi di Bill" e ci penso io.

## 3. Pagina «Frasi»

Sono le battute di tutti i giorni: il saluto, la chiacchiera, cosa dice quando ha fame, quando lo minacci, quando gli regali qualcosa… Il gioco, quando gli serve una frase per una situazione, ne sceglie **una a caso** tra quelle che vanno bene in quel momento.

- **A sinistra** l'elenco delle situazioni. Tra parentesi quante frasi ci sono. Dopo il punto ci sono le condizioni dette a parole: «saluto · di notte», «chiacchiera · se ti vuole bene». In alto puoi **cercare** una situazione o una parola dentro le frasi.
- **A destra** le frasi della situazione scelta. **Per cambiarne una**, clicca nel testo e scrivi. Accanto c'è la **Nota**: è per te, il gioco non la usa (per esempio «da rivedere», «questa la dice solo a Rosa»). **Togli** cancella la frase.
- **+ Frase** in basso ne aggiunge una vuota da scrivere.
- **+ Situazione** apre una finestrella: scegli la situazione dall'elenco (sono quelle che il gioco chiede davvero), metti la spunta sulle condizioni che vuoi (di notte, se è di cattivo umore, a casa sua…) e, se vuoi, «Parlando di» un altro abitante. Sotto vedi come si leggerà. Se scrivi una situazione che nessuno ha, ti avvisa: il gioco non la chiederebbe mai.
- **Togli situazione** cancella la situazione con tutte le sue frasi.

Dentro le frasi puoi usare:

- `{saluto}`, `{npc}`, `{posto}` e gli altri tra graffe: li riempie il gioco (il saluto giusto per l'ora, un nome, un posto). Lasciali come sono.
- `[[una|altra]]`: il gioco sceglie una delle parole a caso. Così una frase sola ne vale due.
- `<<Lei|tu>>`: la prima se ti dà del Lei, la seconda se ti dà del tu.

## 4. Pagina «Argomenti»

Sono le **domande che puoi fare a Bill** dal menu del dialogo, ognuna con le sue risposte.

- **A sinistra** le domande, ad albero: una domanda spostata a destra sotto un'altra è un **seguito**, e nel gioco compare solo dopo aver fatto quella sopra.
- **A destra** la scheda della domanda scelta. Passa con il mouse sul nome giallo di un campo per leggere a cosa serve. I più importanti:
  - **Domanda del giocatore**: la riga del menu.
  - **Risposta in superficie**, **Mezza verità**, **Verità**: cosa risponde, secondo quanto ti stima. Sotto ognuna, la **stima** che serve (da -100 a 100).
  - **Bugia (copertura)**: cosa racconta per coprire un segreto.
  - **Cosa impara…**: le cose che il giocatore viene a sapere (finiscono nel taccuino e aprono altre domande), separate da virgola.
  - **Compare se sai**: la domanda si vede solo se sai già certe cose.
  - **Segreto** e **Delicatezza**: se la domanda tocca un segreto, e quanto è delicata.
  - **Nota per chi scrive**, in fondo: per te, il gioco non la usa.
- **+ Argomento** fa una domanda nuova; **+ Seguito** una domanda che segue quella scelta; **Elimina** la toglie (prima vanno tolti i suoi seguiti).

Un campo lasciato vuoto (o al suo valore di partenza) vuol dire "niente di speciale".

## 5. Pagina «Scene»

Le scene scritte a mano (per ora **"Sei anni"**) disegnate come **riquadri e frecce**.

- Ogni **riquadro** è un pezzo di scena: in alto il nome (★ = da qui comincia, ■ = qui finisce), sotto le prime battute, e in fondo una riga per ogni cosa che **può dire il giocatore**, con un pallino arancione a destra. Il ⚑ vuol dire che la riga ha delle istruzioni (per esempio "si vede spenta se non hai 13 euro").
- Le **frecce** dicono dove porta ogni riga. **Per cambiare dove porta**, trascina dal pallino arancione della riga fino al pallino a sinistra di un altro riquadro. Per staccarla trascina via la freccia dal pallino: la riga allora chiude la scena.
- I riquadri si **spostano** trascinandoli dal titolo; con la rotellina (o i pulsanti − e + in alto a sinistra) ingrandisci e rimpicciolisci. **Riordina** li rimette in colonne.
- **Clicca un riquadro** e a destra compare tutto il suo testo: cambialo e premi **Applica al riquadro**. Le regole per scriverlo sono in breve sopra il testo, e per intero in `docs/INKY.md` (sono le stesse di Inky).
- **+ Riquadro** ne aggiunge uno nuovo, **+ Riga del giocatore** aggiunge una riga al riquadro scelto (poi tira la sua freccia), **Elimina riquadro** toglie quello scelto.

### Esportare per il gioco

Il gioco non legge la scena così come la scrivi: legge una sua copia "esportata". L'editor la rifà da solo quando premi **Salva**, se trova **Inky** sul PC (il compilatore sta dentro Inky). Come installare Inky: `docs/INKY.md`, punto 1.

- La prima volta, se non lo trova, premi **Esporta per il gioco**: si apre una finestra, scegli la cartella dove hai estratto Inky (quella con dentro `Inky.exe`). Se lo ricorda per le volte dopo.
- In alto a destra c'è scritto «esportata per il gioco» quando è andata bene. Se invece la scena ha un errore te lo dice, e il gioco resta con la versione di prima.
- In alternativa: apri la scena in Inky e fai **File → Export to JSON**, salvando sopra `sei_anni.json`.

Se ti dimentichi di esportare, nessun problema grave: il controllo automatico su GitHub se ne accorge e me lo dice.

## 6. Cosa non fa (ancora)

- Solo **Bill**. Gli altri abitanti si aggiungono uno alla volta quando mi dici che l'editor va bene.
- Non c'è ancora un pulsante **Prova** che fa partire il gioco già davanti a Bill: per provare premi Play e vai da lui (sotto la tettoia alla fermata).
- Le scene in Ink nuove (un file nuovo) per ora si creano con Inky o chiedendomelo.
