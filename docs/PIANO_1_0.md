# Piano fino alla 1.0

Scritto il **05/12/2026** dopo l'intervista con l'utente (thread "Pianificare il gioco fino alla 1.0"). Dice **dove andiamo**: le versioni fino alla 1.0, cosa vuol dire "finita" per ognuna, cosa si rimanda e come ci si organizza. Il *quando* e l'ordine di unione giorno per giorno restano in `docs/ROADMAP.md`; il *come* di ogni sistema nelle schede di `docs/schede/`.

Se questo piano e un altro documento non concordano sulla direzione, vale questo piano (è il più recente e viene dalle risposte dell'utente).

## 1. La direzione, in breve

Decisioni dell'utente del 05/12/2026 (da rispettare come quelle di `docs/PASSAGGIO.md`, sezione 9):

**Il gioco**
- **Sandbox libero e segreti da scoprire**, insieme: il giocatore va in giro, fa quello che vuole, disturba; scoprire i segreti del paese è una parte importante del gioco.
- **Non finisce mai**, a meno che il giocatore non scelga di andarsene con la corriera (si trasferisce in un altro paese: cartolina finale). **Game over** se muore o se prende l'ergastolo.
- La **storia è dosata su 25–30 ore** di gioco (circa un mese d'autunno) per la 1.0; dopo si continua a giocare.
- Rigiocabilità: non è un obiettivo, per ora.

**Storia e segreti**
- **La miniera si lavora ancora, di notte**: **dentro c'è un grande laboratorio che produce metanfetamina** (stile *Breaking Bad*; decisione dell'utente del 06/12/2026, che **sostituisce** i cristalli di contrabbando verso la Svizzera scelti il 05/12). Niente cristalli. Il laboratorio vero e proprio si costruisce più avanti, con la mappa definitiva. Sono coinvolti **solo Don Livio, il sindaco Aldo ed Ernesto**, non tutto il paese. La vecchia bozza dell'incidente del 1974 è scartata come storia principale.
- **I segreti delle persone e la miniera si scoprono fino in fondo. Le cose strane no**: il Lungo, gli zombie, la campana e Michele restano senza spiegazione.
- Segreti **di ogni tipo**, dal più scemo al più sconvolgente (piccoli e umani, assurdi, scuri). **Tre per abitante**, proposti da Claude in una lista sola che l'utente approva, cambia o scarta.
- Con un segreto in mano il giocatore può fare **tutto**: ricattare, dirlo in giro, tenerlo per guadagnare fiducia, denunciare all'appuntato.

**Priorità**
1. **Vita degli NPC** (già deciso) e **dialoghi molto più ricchi**, "quasi alla Baldur's Gate 3". Vuol dire due cose: **quantità e reattività** (ognuno ha qualcosa da dire su tutto quello che succede, su ogni persona, su ogni cosa fatta dal giocatore, senza ripetersi) e **scene scritte a mano con scelte che pesano**. Non vuol dire regia della camera, sistema di prove a dadi o voci recitate. Unica eccezione: quando il giocatore prova a **ingannare, intimidire o convincere**, a destra della riga compare la **percentuale di riuscita**, calcolata dalla simulazione (stima, carattere, cosa sa).
2. **Cose da fare**: tanti oggetti e tante attività in giro per la mappa; la **casa della zia** da sistemare pezzo per pezzo con materiali e aiuto degli abitanti (senza la storia della zia).
3. Poi atmosfera e rifinitura.

**Mappa**
- Una **mappa intermedia**: stessa valle, case più grandi con le stanze, più oggetti. La **mappa definitiva** si fa quando l'utente ha raccolto abbastanza foto di riferimento: è un capitolo a parte, dopo la 1.0, e non blocca niente.
- **Armeria e zombie si spostano a nord**, lontano, lungo il sentiero: la vecchia armeria con le armi e, poco più in là, una zona infossata, un'**arena** dove si può far partire un'**orda di zombie a ondate**. Ogni tanto uno zombie scende ancora in paese e semina il panico. Armi e creature non si ampliano oltre questo.

**Abitanti**
- Ci si ferma a **quindici** (con Bill). Si fa una **valutazione dei doppioni**: dove due abitanti si somigliano, si diversificano; le figure che mancano si ottengono cambiando o sovrapponendo un personaggio esistente, non aggiungendone.

**LLM**
- **Sì, tra non molto** (sostituisce il "non ora" del 30/11): **sul PC del giocatore, gratis, senza internet**; fino a circa 5 GB da scaricare va bene; deve funzionare bene sul PC dell'utente (GTX 1050 Ti). Niente servizi a pagamento.
- Regola di Claude, accettata: l'LLM è **solo la voce**. Cosa dire e cosa decidere resta alla simulazione; le battute scritte a mano restano come esempi di voce e come ripiego; si può spegnere.

**Pubblicazione e ritmo**
- Il gioco **verrà pubblicato** (gratis o a pagamento: da decidere). **Solo materiale libero** (CC0 o fatto da noi). **Niente censura adesso**: eventuali smussature per le regole dei negozi solo alla fine. Il gioco è libero e applica le giuste conseguenze a chi infrange la legge.
- La 1.0 la vuole **tra qualche settimana**.
- **Ritmo e crediti: chiederlo all'utente a ogni sessione di lavoro** (medio = due o tre thread; a tutto gas = di più e ogni notte).
- **Versioni da provare: solo quando le chiede l'utente.** Non si propongono a scadenza.

## 2. Le versioni

Ogni versione ha uno scopo solo e un criterio di "finita" che si può controllare. I passi di chiusura comuni sono quelli di `docs/ROADMAP.md` ("Cosa vuol dire versione chiusa").

| Versione | Nome | Scopo | È finita quando |
| --- | --- | --- | --- |
| **0.7** | Nuovi abitanti | Chiudere il paese a quindici | Bill vive per strada, vende, fa pipì e non paga le multe; Bianchina sparisce e Tóni la cerca; bacheca delle ordinanze e suono della pipì; controllo notturno pulito con 15 menti |
| **0.8** | Segreti | Dare al paese una storia vera e al giocatore le leve per usarla | Lista dei 45 segreti approvata dall'utente; ogni segreto ha almeno una strada per essere scoperto (indizi, argomenti, origliare, pedinare) e una prova automatica lo dimostra; la miniera di notte si può scoprire seguendo uno dei tre; ricatto, rivelazione, silenzio e denuncia funzionano e lasciano conseguenze; chi ha un segreto esposto si comporta di conseguenza; percentuale di riuscita sulle righe di inganno, intimidazione e convinzione; le voci si deformano davvero |
| **0.9** | Parole | Dialoghi ricchi e reattivi | Tabella di copertura piena: ogni abitante ha battute sue per ogni situazione, per ogni altro abitante, per ogni luogo e per ogni tipo di fatto; nel giro di prova nessuno ripete la stessa battuta nello stesso giorno; almeno una scena scritta a mano per abitante (di più per i tre della miniera), con strade diverse e conseguenze che restano |
| **0.10** | Case e stanze | La mappa intermedia | Case più grandi con stanze e livelli di accesso; latrine con muri e porta; allerta degli abitanti; gli oggetti per terra esistono nella simulazione; gli abitanti vedono altri abitanti, oggetti e corpi; armeria e arena degli zombie a nord con le ondate; prove di movimento, zone e case verdi sulla mappa nuova |
| **0.11** | Cose da fare | Riempire le giornate del giocatore | La casa della zia si sistema in più passi con materiali e aiuto; cucinare; debiti e prestiti (il quaderno della Pina); lanciare, portare a due mani, trascinare; cure; abitanti che vanno a funghi; almeno 40 oggetti nuovi e 15 attività nuove, ognuna con animazione, suono e battute |
| **0.12** | La voce | LLM locale, sperimentale | Un interruttore nelle impostazioni; acceso, le battute decise dalla simulazione vengono dette con parole nuove nella voce dell'abitante, senza cambiare i fatti; spento o assente, il gioco è identico a prima; sul PC dell'utente la risposta arriva in un tempo che lui giudica accettabile |
| **1.0** | Arrivo e partenza | Un gioco che comincia, finisce e regge | Partire con la corriera e cartolina finale; game over per morte ed ergastolo; la storia tiene per 30 giorni di gioco senza buchi né ripetizioni (prova lunga di 30 giorni); atmosfera (nebbia, luce, più mistero); i suoni ancora generati sostituiti; revisione completa del codice; natura nel salvataggio; nessun difetto noto che blocca |

Note sull'ordine:
- **I segreti prima delle parole**: senza la storia, i dialoghi nuovi andrebbero riscritti.
- **Parole e Case e stanze si lavorano in parallelo**: toccano file diversi (voci e frasari da una parte, generatori del paese dall'altra). Si uniscono nell'ordine della tabella.
- **Cose da fare dopo la mappa intermedia**: le attività hanno bisogno delle stanze e dei posti dove farle. Ogni attività nuova porta già le sue battute, così la 0.9 non va rifatta.
- **La voce dopo le parole**: le battute scritte sono gli esempi che il modello imita. Una **prova di fattibilità** sul PC dell'utente si fa prima, durante la 0.9, ed è piccola: se il modello locale non regge, la 0.12 esce dal piano e si dice subito.
- La **valutazione dei doppioni** tra abitanti si fa insieme alla lista dei segreti (0.8): è lo stesso lavoro di scrittura.

Tempi: con ritmo medio, **indicativamente da quattro a sei settimane**. È una stima, non una promessa: si aggiorna a ogni versione chiusa in `docs/ROADMAP.md`.

## 3. Rimandato a dopo la 1.0

Neve e stagioni; mappa definitiva dalle foto; più caselle di salvataggio; inglese; gamepad; abitanti con armi da fuoco; ampliare armi e creature; rigiocabilità (carte rimescolate); storia della zia; Bruno e altri abitanti; smussature per i negozi; compressione dei ricordi, se non serve prima per le prestazioni.

### Sviluppo probabile: il trekking fino alla miniera (idea dell'utente, 06/12/2026)

Non parte ora: arriva **con la mappa definitiva**. Si scrive qui perché chi tocca la miniera, Ernesto o la mappa lo tenga presente.

- Accanto al gioco in paese, una parte **più survival**: un **trekking lungo, complesso e impegnativo** che porta alla miniera, che nella mappa definitiva sta **molto lontana** dal paese.
- **Ernesto lo fa spesso e sempre da solo**: non vuole mai nessuno con sé. Va a prendere **il pacco di droga prodotta dentro la miniera** e lo riporta in paese per venderla.
- **Deciso il 06/12**: la droga **sostituisce** i cristalli. Nella miniera c'è un **mega laboratorio di metanfetamina**; niente contrabbando di cristalli verso la Svizzera. Il laboratorio come luogo si fa più avanti ("lo faremo poi").
- **Da riscrivere** (lavoro di storia, da far approvare all'utente prima di toccare i dati): la sezione 1 di `docs/storia/segreti.md` e i segreti che ne dipendono. Domande che la riscrittura deve proporre: chi cucina nel laboratorio, che parte hanno Don Livio e Aldo, a chi vende Ernesto in paese, che legame c'è con Bill (che si fa di metanfetamina ed è il figlio di Aldo) e con l'appuntato. Poi i dati: `tools/segreti/ernesto.gd` e `ottavio.gd`, `tools/argomenti/` di Aldo, Ottavio, Rosa, Don Livio e Pina, `sim/dialogue/notebook_titles.gd`, `sim/social/player_story.gd`, gli oggetti dei cristalli in `tools/modelli/genera_oggetti.py`, l'attività `pulire_cristalli`, e i test che li nominano.
- Cosa vuol dire per i lavori di adesso: la miniera di oggi, in cima ai tornanti, è un posto provvisorio; non investire in rifiniture lì. Il pedinamento di Ernesto (scheda 18, S4) è la base su cui il trekking si appoggerà. Fame, sete, fiato, meteo, notte e il Lungo ci sono già: il trekking li userà, non servono sistemi nuovi prima della mappa.

Tagliato: voci recitate, regia della camera nei dialoghi, prove a dadi, LLM online a pagamento, strumenti esterni per i dialoghi, Terrain3D.

## 4. Come ci si organizza

### Chi fa cosa

| Modello | Lavori |
| --- | --- |
| **Fable** | Schede, `sim/`, salvataggio, prove automatiche, revisioni, controllo notturno |
| **Opus** | Storia, segreti, voci degli abitanti, scene scritte a mano |
| **Sonnet** | Generatori Python (paese, modelli, oggetti, suoni), interfaccia, foto, documentazione, registro, lavori ripetitivi |

Se Fable non è disponibile, le revisioni **restano in sospeso** e si fanno appena torna: non si saltano e non si passano a un altro modello.

### I thread

- **Regia** (questo piano e `docs/ROADMAP.md`): prende il posto di "Pianificare i sistemi principali". Parla solo a inizio e fine versione.
- **Revisione** ("Revisionare codice e architettura", Fable): decide l'unione, come da istruzioni del progetto.
- **Stile** e **Registro**: si svegliano **solo a versione chiusa**, non a ogni PR.
- **Thread di lavoro**: al massimo **due o tre insieme** a ritmo medio. Uno per argomento, compiti piccoli, una PR alla volta.

### Regole per spendere poco

1. **Un padrone per file conteso.** In ogni versione un solo thread tocca `tools/modelli/genera_paese.py`, uno solo `tools/build_npcs.gd`, uno solo le voci. Gli altri gli passano le richieste.
2. **(Fatto) Dividere `tools/build_voices.gd`** (oggi un file solo da 300 KB) in un file per abitante, come primo lavoro della 0.9: chi scrive la voce di Rosa non deve leggere quella degli altri quattordici, e due thread possono scrivere voci insieme.
3. **Ogni thread legge solo**: `CLAUDE.md`, le sezioni 9–11 di `docs/PASSAGGIO.md`, la sua scheda e la sua pagina in `docs/sistemi/`. Non tutto il repository.
4. **Scheda prima del codice** per ogni sistema nuovo (Fable, breve), poi il codice a pezzi piccoli. Numeri riservati: **18** segreti e leve, **19** copertura dei dialoghi e scene, **20** case e stanze, **21** cose da fare e casa della zia, **22** la voce (LLM), **23** arrivo e partenza.
5. **Scrittura prima, codice dopo**: storia, segreti e scene passano dall'utente come documento da approvare in blocco; solo dopo diventano dati. Niente lore scritta due volte.
6. **Controlli**: di giorno il minimo (revisione del diff, test, controllo di avvio, CI). Le PR di **soli dati** (voci, modelli, oggetti) hanno una revisione leggera: CI verde, giro del giocatore e uno sguardo al diff. Il **controllo completo** (tutte le prove, 72 ore alla fine) si fa **di notte**, nelle notti dopo giornate con tre o più PR unite e a ogni versione chiusa; la prova dei 30 giorni solo per la 1.0.
7. **Di notte** vanno anche i lavori lunghi e ripetitivi: riempire la tabella di copertura delle battute, rigenerare modelli e foto, riaddestrare il mini-modello delle frasi.
8. **All'utente arrivano solo**: le scelte di storia e di tono, cosa tagliare, la domanda sul ritmo a inizio sessione, e una versione quando la chiede (con due righe su cosa provare e il promemoria di Fetch origin e Pull origin in GitHub Desktop).

### Primi thread da lanciare (dopo il via dell'utente)

| # | Thread | Modello | Quando |
| --- | --- | --- | --- |
| 1 | Chiudere la 0.7: Bill, Bianchina, bacheca, suono | Fable | Subito |
| 2 | Storia della miniera, 45 segreti e doppioni tra abitanti (documento per l'utente, niente codice) | Opus | Subito, in parallelo |
| 3 | Scheda 18 e meccanica di segreti e leve (indizi, esposizione, ricatto, denuncia, percentuale, voci che si deformano) | Fable | Subito la scheda; il codice dopo l'unione del thread 1 |
| 4 | Dati dei segreti: argomenti, indizi nel mondo, la miniera di notte | Opus + Fable | Quando l'utente ha approvato la lista del thread 2 |
| 5 | Dividere le voci per abitante, tabella di copertura (0.9) | Fable, poi Opus | A 0.8 chiusa |
| 6 | Progetto della mappa intermedia: piante delle case con le stanze, armeria e arena a nord (0.10) | Sonnet, scheda Fable | Insieme al 5 |
| 7 | Prova di fattibilità dell'LLM locale sul PC dell'utente | Sonnet | Durante la 0.9, una sera |
