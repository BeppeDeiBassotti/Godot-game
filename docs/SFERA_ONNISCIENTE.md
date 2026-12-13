# La sfera onnisciente (strumento di debug)

Una piccola sfera luminosa che ti fluttua accanto e ti segue mentre giochi. Premi **F2**
e si apre una finestra a destra: scrivi una domanda in italiano su quello che succede nel
paese e la sfera ti risponde guardando i dati del gioco in quel momento.

Esempi di domande:

- "Perché Rosa è scappata?"
- "Cosa ha sentito dire Ernesto su di me?"
- "Dov'è l'appuntato e cosa sta facendo?"
- "Chi mi ha visto entrare in casa di Pina?"
- "Questo qui cosa pensa di me?" (la sfera sa chi hai vicino e chi stai guardando)
- "Qualcuno è bloccato sul cammino?"

La sfera **guarda soltanto**: non cambia niente nel gioco. Il gioco non si ferma mentre
scrivi. Mentre pensa diventa dorata; se qualcosa va storto lampeggia di rosso.

## Dove resta scritta la chat

Per incollare la chat da un'altra parte (per esempio qui nella chat con Claude) premi
**Copia chat** in basso nella finestra della sfera: tutta la conversazione va negli appunti,
come testo semplice ("Tu: …", "Sfera: …"), e la incolli con **Ctrl+V**.

Ogni partita salva tutto, così dopo si può sistemare quello che non va:

- nel **registro della partita** (F4, file `registri/partita_<data>_<ora>.txt`) una riga
  `SFERA` per ogni domanda e risposta;
- nello stesso posto, con lo stesso orario nel nome, il file **`registri/sfera_<data>_<ora>.md`**
  con la chat intera: domande, cosa ha guardato la sfera, risposte, errori e quanto è costata.

La cartella `registri/` sta nella cartella del progetto (`Documenti\GitHub\Godot-game-bk\registri`)
ed è fuori da GitHub. Claude la può leggere dal PC quando è collegato; altrimenti basta
trascinare i due file nella chat. La chiave API non viene mai scritta lì.

## Cosa guarda

La sfera fa ragionare **Claude Haiku** (un modello di Anthropic, via internet) e gli dà
sei "strumenti" per leggere il gioco:

| Strumento | Cosa legge |
| --- | --- |
| panoramica | ora, meteo, polso del paese, morti, legge, debiti, una riga per abitante |
| scheda abitante | la scheda completa come in F3 (cosa fa e perché, agenda, umore, bisogni, cosa pensa di te e degli altri, segreti, punteggi delle azioni) |
| ricordi abitante | i suoi ricordi, da chi li ha saputi, quando e quanto pesano |
| registro | il registro di gioco (cosa vede e sente ognuno, voci, errori, blocchi), se c'è |
| giocatore | dove sei, salute, bisogni, inventario, chi ti sta percependo |
| animali | gli animali con nome e padrone (Otto, la Contessa, Bianchina, Ginevra, il cavallo) e quelli senza nome: vivo o morto, chi l'ha ucciso, se il padrone lo sa, cosa fa, dove è |

Il codice è in `ui/debug_sphere/`: `debug_sphere.gd` (la pallina), `sphere_window.gd` (la
finestra), `claude_link.gd` (la rete), `claude_chat.gd` (la conversazione) e
`sphere_tools.gd` (gli strumenti di sola lettura; uno nuovo è una voce in `SphereToolList.DEFINITIONS`
più un ramo in `run()`; le descrizioni stanno in `sphere_tool_list.gd`).

## La chiave API: come averla (una volta sola)

1. Vai su **console.anthropic.com** e accedi (o crea un account: è diverso da quello di
   claude.ai).
2. Nel menu a sinistra apri **Billing** e aggiungi un po' di credito (bastano 5 $: con
   Claude Haiku ogni domanda costa circa un terzo di centesimo).
3. Apri **API Keys** → **Create Key**, dagli un nome (per esempio "Pianvecchio sfera") e
   premi **Create**.
4. Premi **Copy** per copiare la chiave (comincia con `sk-ant-`). Si vede una volta sola.
5. Nel gioco premi **F2**: in basso c'è il campo per la chiave. Incollala con **Ctrl+V** e
   premi **Salva chiave**.

Fatto: da ora la sfera risponde.

## Dove finisce la chiave

La chiave resta **solo sul tuo PC**, nel file `sfera_onnisciente.cfg` dentro la cartella
dei dati di Godot (su Windows: `%APPDATA%\Godot\app_userdata\` e poi la cartella del
gioco). È fuori dalla cartella del progetto, quindi **non finisce mai su GitHub**. Per
cambiarla: F2 → **Cambia chiave**. Per toglierla: cancella quel file.

Non incollare mai la chiave in una chat, in un file del progetto o su GitHub: chi la ha
può spendere il tuo credito. Se succede, cancellala su console.anthropic.com → API Keys e
creane un'altra.

## Quanto costa

Ogni domanda legge qualche pagina di dati: in genere 20.000–40.000 "token" letti e poche
centinaia scritti. Con Claude Haiku (0,10 $ per milione di token letti, 0,50 $ per milione
scritti) fa circa **0,002–0,005 $ a domanda**. La finestra mostra in basso quanto è
costata la conversazione. **Nuova conversazione** ricomincia da capo (le domande lunghe di
fila costano un po' di più perché la sfera rilegge quello che vi siete detti).

## Se non funziona

- "Manca la chiave API" → incollala (vedi sopra).
- "La chiave API non è valida" → ricopiala tutta, senza spazi.
- "Il credito dell'account Anthropic è finito" → ricarica su console.anthropic.com → Billing.
- "Niente connessione con Anthropic" → il PC è offline: il gioco va avanti normalmente,
  la sfera risponde quando torna la rete.
- Non vuoi vedere la pallina: F2 → togli la spunta a **Mostra la sfera** (F2 continua a
  funzionare).
