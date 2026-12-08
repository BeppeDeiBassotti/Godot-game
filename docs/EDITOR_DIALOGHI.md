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
- La **⭐** segna le situazioni che il giocatore sente **molte volte al giorno** (saluto, chiacchiera, congedo, come va, cosa fai, occupato, al passaggio, «gliel'ho già detto»…): meglio averne almeno 4 diverse, se no si sente la ripetizione. Se ne ha meno sono **arancioni**. La spunta **Solo le ⭐** mostra solo quelle.
- **+ Situazione** apre una finestrella: scegli la situazione dall'elenco (sono quelle che il gioco chiede davvero), metti la spunta sulle condizioni che vuoi (di notte, se è di cattivo umore, a casa sua…) e, se vuoi, «Parlando di» un altro abitante. Sotto vedi come si leggerà. Se scrivi una situazione che nessuno ha, ti avvisa: il gioco non la chiederebbe mai.
- **Cambia condizioni** riapre la stessa finestrella sulla situazione scelta: togli o metti le spunte e tutte le sue frasi passano lì (se quella situazione c'è già, si aggiungono alle sue).
- **Sposta**, accanto a ogni frase, fa lo stesso per una frase sola.
- **Togli situazione** cancella la situazione con tutte le sue frasi.

Dentro le frasi puoi usare:

- `{saluto}`, `{npc}`, `{posto}` e gli altri tra graffe: li riempie il gioco (il saluto giusto per l'ora, un nome, un posto). Lasciali come sono.
- In **ogni** frase, qualunque sia la situazione, funzionano: `{npc}` (il suo nome), `{tuo_nome}` (come chiama il giocatore), `{sto}` (cosa sta facendo: «sto spaccando la legna»), `{dopo_dove}` (dove sarà dopo, dal suo prossimo impegno di oggi: «all'osteria», «in chiesa», «a casa»; se oggi non ha più impegni, «dalle mie parti») e `{dopo_ora}` (a che ora: «18:00»). Esempio per «basta»: «Capo, la mia testa è piena. Dopo mi trovi {dopo_dove}, se vuoi fare due chiacchiere.» Un impegno segreto non lo dice mai.
- `[[una|altra]]`: il gioco sceglie una delle parole a caso. Così una frase sola ne vale due.
- `<<Lei|tu>>`: la prima se ti dà del Lei, la seconda se ti dà del tu.

## 4. Pagina «Argomenti»

Sono le **domande che puoi fare a Bill** dal menu del dialogo, ognuna con le sue risposte.

- **A sinistra** le domande, ad albero: una domanda spostata a destra sotto un'altra è un **seguito**, e nel gioco compare solo dopo aver fatto quella sopra.
- **A destra** la scheda della domanda scelta, divisa in riquadri. **Passa con il mouse sui nomi gialli** dei campi per leggere a cosa servono. In breve:
  - **La domanda**: cosa dice il giocatore, a quale domanda segue (si sceglie da un elenco), di quale posto o persona parla (pulsante **Scegli…**).
  - **Tipo di domanda** (in cima alle risposte):
    - **Normale**: Bill non mente mai. Con poca stima risponde **Superficiale**, con un po' di più **Dettagliata**, con tanta **Profonda**.
    - **Scomoda**: c'è qualcosa da nascondere. Con poca stima, se è disonesto di carattere dice la **Bugia**, se è onesto **Svia** («Ma che ne so»); con un po' di stima la **Mezza verità**; con tanta la **Verità**. Detta la bugia, ci resta finché la stima non sale.
    - Chi è **caotico** di carattere (per ora nessuno) può anche dire, ogni tanto, una **bugia per gioco** sulle domande normali.
    - *Vecchio stile*: le domande degli altri abitanti, come prima; per Bill non si usa più.
  - **Le risposte di Bill**: tre livelli. Accanto a ognuna, a destra, la **stima minima** che serve; sotto, **Il giocatore scopre** con le etichette. Bill dà la risposta più sincera che la stima gli permette. Poi il **Rifiuto**: cosa dice quando la stima non basta neanche per la superficie.
  - **Se la richiedi**: sotto ogni risposta c'è un campo piccolo con la **versione corta**, quella che Bill dice quando gli rifai una domanda a cui ha già risposto. Prima dice la sua frase «te l'ho già detto» (pagina **Frasi**, situazione `gia_detto`), poi la versione corta: «Te l'ho già detto! Sapone al formaggio, capo!». Se il campo è vuoto ripete la risposta intera. Nel riquadro della domanda, **Come la richiede il giocatore** (una per riga) sono i modi di rifare la domanda che compaiono in grigio nel menu («Ti ho già detto che sai di formaggio, Bill?»); il gioco li alterna con la domanda di prima preceduta da «Stavo pensando…», «Torno su una cosa…» e simili.
  - **La bugia**: nelle domande scomode sta in cima alle risposte; nelle normali è la bugia per gioco dei caotici, con **Quanto spesso**. Sotto, la versione corta e cosa si mette in testa il giocatore.
  - **Quando compare la domanda**: solo se il giocatore sa certe cose, o sparisce se ne sa altre, o dopo un indizio (pulsante **Scegli…**), o mentre Bill fa una certa cosa.
  - **Segreto ed effetti**: il segreto che la domanda tocca (pulsante **Scegli…**), quanto sale il sospetto, quanto cambiano affetto e fiducia.
  - **Per chi scrive**: il nome interno (non si cambia: le partite salvate lo ricordano) e la nota.
- **+ Argomento** fa una domanda nuova; **+ Seguito** una domanda che segue quella scelta; **Elimina** la toglie (prima vanno tolti i suoi seguiti).

### Le etichette

Le parole come `bill_compra_in_paese` sono **etichette**: il nome breve di una cosa che il giocatore può sapere. Nel taccuino del giocatore diventano una frase (`bill_compra_in_paese` → «Bill compra la sua roba da uno del paese, la domenica mattina»).

- Passa con il mouse su un'etichetta per leggere la sua frase del taccuino. Se è **rossa**, non ha ancora una frase: dimmelo e la aggiungo.
- **Clicca** un'etichetta: si apre l'elenco di **dove si usa** (in quali domande si scopre, quali domande fa comparire, in quali scene). Cliccando una riga ci vai: la domanda si apre, oppure la scena si apre sul riquadro giusto.
- **+** aggiunge un'etichetta: si apre l'elenco di quelle che esistono, con la frase accanto; scrivi per cercare, doppio clic per prenderla. Puoi anche scriverne una nuova.
- **✕** la toglie.

## 5. Pagina «Scene»

Le scene scritte a mano (per ora **"Sei anni"**) disegnate come **riquadri e frecce**.

- Ogni **riquadro** è un pezzo di scena: in alto il nome (★ = da qui comincia, ■ = qui finisce), sotto le prime battute, e in fondo una riga per ogni cosa che **può dire il giocatore**, con un pallino arancione a destra. Il ⚑ vuol dire che la riga ha delle istruzioni (per esempio "si vede spenta se non hai 13 euro").
- Le **frecce** dicono dove porta ogni riga. **Per cambiare dove porta**, trascina dal pallino arancione della riga fino al pallino a sinistra di un altro riquadro. Per staccarla trascina via la freccia dal pallino: la riga allora chiude la scena.
- I riquadri si **spostano** trascinandoli dal titolo; con la rotellina (o i pulsanti − e + in alto a sinistra) ingrandisci e rimpicciolisci. **Riordina** li rimette in colonne.
- **Clicca un riquadro** e a destra compare tutto il suo testo: cambialo e premi **Applica al riquadro**. Le regole per scriverlo sono in breve sopra il testo, e per intero in `docs/INKY.md` (sono le stesse di Inky).
- **+ Riquadro** ne aggiunge uno nuovo, **+ Riga del giocatore** aggiunge una riga al riquadro scelto (poi tira la sua freccia), **Elimina riquadro** toglie quello scelto.

### Esportare per il gioco

Il gioco non legge la scena così come la scrivi: legge una sua copia "esportata". **Ci pensa l'editor quando premi Salva**, e non devi installare niente.

- La prima volta l'editor scarica da solo il programmino che fa l'esportazione (circa 20 MB, gratuito, degli stessi autori di Ink): in alto a destra compare «scarico il compilatore delle scene…» e dopo qualche secondo «esportata per il gioco». Le volte dopo è immediato.
- Se la scena ha un errore te lo dice in alto a destra, e il gioco resta con la versione di prima.
- **Esporta per il gioco** rifà l'esportazione a mano, se mai servisse.

Inky (`docs/INKY.md`) resta comodo per **giocare** una scena mentre la scrivi, ma non è obbligatorio.

## 5b. Pagina «Parole»

Sono le parole che, se il giocatore le **scrive** parlando con un abitante, fanno scattare una reazione. Valgono per **tutti** gli abitanti, non solo per quello scelto in alto. Tre elenchi, una parola per riga:

- **Parolacce**: dette così, non contro chi ascolta («cazzo, che freddo»). Chi è di chiesa o delicato si offende e alla seconda chiude il discorso; chi è sboccato ride; agli altri non fa niente.
- **Insulti**: contro chi ascolta («sei un cretino»). Calano affetto e fiducia.
- **Volgari**: se in un insulto c'è anche una di queste, è un **insulto pesante**: lo ricorda per giorni, la fiducia cala molto, chi è fiero ti caccia. Valgono anche per il nome: se ti presenti con un nome volgare non lo prende.

Una parola vale anche **dentro** una più lunga: «stronz» prende stronzo, stronza, stronzate. Se vuoi la parola intera, metti `_` all'inizio o alla fine: `porco_` non prende «porcospino». Niente accenti né punteggiatura (li toglie lui). In basso, **Prova una frase**: scrivi quello che direbbe il giocatore e vedi subito cosa scatterebbe. Il gioco ha anche un piccolo modello che capisce alcuni insulti scritti in altri modi, ma le parole di questi elenchi valgono sempre. Un elenco vuoto non si salva.

## 6. Cosa succede se sbaglio

L'editor controlla prima di salvare, così un errore non arriva nel gioco:

- **Frasi**: una parentesi lasciata aperta (`[[…`, `<<…`, `{…`) o una condizione scritta male bloccano il Salva, e l'editor ti porta sulla frase sbagliata.
- **Argomenti**: due domande con lo stesso nome, una domanda senza testo o senza nessuna risposta, un seguito di una domanda che non c'è, seguiti in cerchio (A segue B che segue A) bloccano il Salva e te lo dice in alto a destra.
- **Scene**: la scena si salva, ma il gioco la prende solo se si compila e passa tutti i controlli (ogni strada deve arrivare a un finale, ogni riga deve portare a un riquadro che esiste…). Se no, in alto a destra c'è scritto cosa non va, e il gioco continua a usare la versione di prima.
- Togliere frasi non rompe niente: per ogni situazione il gioco ha sempre una frase di riserva.
- Se fai un pasticcio, **Ricarica** butta via tutto quello che non hai salvato. Dopo il Salva, in GitHub Desktop puoi sempre tornare indietro: clic destro sul file → **Discard changes**.

## 7. Cosa non fa (ancora)

- Solo **Bill**. Gli altri abitanti si aggiungono uno alla volta quando mi dici che l'editor va bene.
- Non c'è ancora un pulsante **Prova** che fa partire il gioco già davanti a Bill: per provare premi Play e vai da lui (sotto la tettoia alla fermata).
- Le scene in Ink nuove (un file nuovo) per ora si creano con Inky o chiedendomelo.
