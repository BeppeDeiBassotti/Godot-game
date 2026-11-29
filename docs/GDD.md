# Game Design Document — Frazione (bozza 0.1)

> Esportato dal documento originale su Claude (https://claude.ai/artifact/TJkPVEDDWpwoU9k6aYdeP9) il 29 novembre 2026.
> **La fonte di verità è il documento online**: se lo modifichi lì, riesporta questo file.

## Concept e pilastri

**Titolo di lavoro: *Pianvecchio*.** Un gioco in prima persona, low-poly, ambientato in una frazione di montagna del nord Italia dove vivono cinque abitanti. Il giocatore arriva come forestiero e, con le sue azioni, decide se restare a guardare, entrare nella comunità o scardinarla. Il mondo scorre in tempo reale e gli NPC vivono, ricordano e si parlano anche quando il giocatore non c'è.

**Frase di sintesi:** *"Un paese di cinque persone, un segreto per ciascuno, e tutti si ricordano di te."*

### Pilastri di design

1. **Pochi NPC, profondissimi.** Cinque personaggi con bisogni, memoria, opinioni e segreti propri valgono più di cinquanta comparse. Ogni sistema si giudica da quanto rende credibile un singolo abitante.
2. **Il paese parla.** Ogni azione del giocatore diventa un fatto, ogni fatto può diventare una voce, e le voci si deformano passando di bocca in bocca. L'informazione è la vera risorsa del gioco.
3. **Il mondo non aspetta.** Tempo reale, routine quotidiane, eventi che accadono anche senza il giocatore. Tornare dopo un giorno significa trovare un paese cambiato.
4. **Mistero e assurdo, senza spiegare tutto.** Il tono è quello di un paese dove le cose strane sono normali per chi ci vive: una campana che suona da sola, una capra che sembra sapere troppo. Il gioco suggerisce, non risolve.
5. **Tre modi di stare al mondo.** Osservatore, membro o forza destabilizzante non sono classi da scegliere: emergono da come il giocatore si comporta, e il paese reagisce di conseguenza.

### Riferimenti di tono

Il mistero rurale di *Twin Peaks*, il realismo magico di *Kentucky Route Zero* incontra l'assurdo quieto di *Untitled Goose Game* e la simulazione sociale di *Dwarf Fortress* o *The Sims*, in scala minuscola. Sul piano visivo, palette fredde e sature, nebbia volumetrica, poligoni pieni senza texture.

## Core loop e ruoli del giocatore

Il ciclo base è **osservare, agire, vedere le conseguenze propagarsi**. Il giocatore non ha punti, livelli o missioni obbligatorie: ha la sua reputazione presso ciascun abitante e il peso delle informazioni che possiede.

### Il ciclo, minuto per minuto

1. **Osserva.** Segue le routine, origlia conversazioni, nota oggetti fuori posto, legge diari e biglietti.
2. **Scopre.** Ogni osservazione aggiunge un *fatto* al suo taccuino (per esempio "Ernesto esce di notte verso il bosco").
3. **Agisce.** Parla, regala, aiuta, ruba, sposta oggetti, racconta (o inventa) qualcosa a qualcuno.
4. **Il paese reagisce.** Gli NPC che hanno visto o saputo aggiornano memoria e opinioni, e possono riferire ad altri.
5. **Il mondo evolve.** Bisogni, relazioni e voci producono nuovi eventi: un litigio, un'alleanza, una festa, una partenza.

### Il ciclo, giorno per giorno

Una giornata di gioco dura circa **24 minuti reali** (1 minuto reale = 1 ora di gioco, da tarare). Ogni sera il paese "digerisce" la giornata: le voci girano all'osteria, le opinioni si consolidano, i segreti si avvicinano o si allontanano dalla superficie.

### I tre ruoli emergenti

Il ruolo non si sceglie: è una lettura che il gioco dà del comportamento del giocatore, tracciata con tre indicatori nascosti.

| Ruolo | Come ci si arriva | Come reagisce il paese |
| --- | --- | --- |
| **Osservatore** | Poche interazioni, molto tempo a guardare, nessuna voce diffusa | Gli NPC ti ignorano o ti trattano come "quello strano"; vedi la vita del paese senza filtri |
| **Membro** | Aiuti, favori, presenza costante alle routine comuni, segreti mantenuti | Fiducia, inviti, confidenze; accesso ai segreti più profondi; il paese ti coinvolge nei suoi conflitti |
| **Forza destabilizzante** | Voci false, furti, segreti rivelati, oggetti spostati | Sospetto, alleanze contro di te, ma anche crepe nelle relazioni tra gli NPC che fanno emergere verità nascoste |

I tre indicatori possono coesistere: un giocatore può essere membro stimato per tre abitanti e la minaccia principale per gli altri due.

## Ambientazione: la frazione

**Pianvecchio** è una frazione immaginaria a circa 1.300 metri, in una valle laterale delle Alpi lombarde o trentine. Ci si arriva da un'unica strada a tornanti che d'inverno a volte si chiude. Un tempo ci vivevano duecento persone, oggi cinque.

### Luoghi principali (vertical slice)

| Luogo | Funzione nel gioco |
| --- | --- |
| **La piazzetta con la fontana** | Punto d'incontro, scambio di voci, centro della mappa |
| **L'osteria "Al Cervo"** | Ritrovo serale; qui le voci si diffondono più in fretta |
| **La chiesetta di San Rocco** | Campana che a volte suona da sola; luogo dei segreti e delle confessioni |
| **Le case degli abitanti** | Spazi privati, con oggetti e indizi; entrarci senza invito è un'azione sociale forte |
| **La stalla e il pascolo** | Lavoro quotidiano, animali che reagiscono al giocatore |
| **Il bosco e la vecchia miniera** | Margine del mondo, luogo del mistero principale |
| **La fermata della corriera** | Unico legame con l'esterno: arrivi, partenze, posta |

### Il mistero di fondo

Sotto la superficie c'è un filo comune: **la vecchia miniera di talco chiusa nel 1974**, dopo un incidente di cui nessuno parla volentieri. Ogni abitante ne conosce un pezzo diverso, e nessuno ha il quadro completo. Il gioco non deve risolverlo per forza: può restare ambiguo, con elementi assurdi (la miniera "respira", la capra ci entra ogni notte) che il paese accetta come normali.

### Tempo e stagioni

Ciclo giorno/notte continuo, meteo variabile (nebbia, neve, sole), e in seguito le stagioni. Nel vertical slice basta una sola stagione, l'**autunno**, con nebbia frequente e la prima neve come evento.

## Schede NPC

Cinque abitanti, scelti perché ognuno tira il paese in una direzione diversa e ognuno ha bisogno di almeno un altro. I tratti di personalità usano cinque assi (0–100) che l'IA legge direttamente.

### 1. Ernesto Bonfanti, 74 anni, ex minatore

- **Personalità:** burbero, leale, orgoglioso. Socievolezza 25, Fiducia 30, Curiosità 40, Impulsività 35, Moralità 70.
- **Bisogni dominanti:** routine, rispetto, solitudine.
- **Routine:** alba alla fontana, mattina nell'orto, pomeriggio a intagliare legno, sera all'osteria (sempre lo stesso tavolo), notte: a volte esce verso il bosco.
- **Segreto:** era il caposquadra il giorno dell'incidente in miniera e ha coperto la verità. Di notte porta qualcosa all'ingresso della miniera.
- **Cosa vuole:** che nessuno riapra la miniera.

### 2. Rosa Pedrazzini, 58 anni, ostessa

- **Personalità:** calorosa, pettegola, calcolatrice. Socievolezza 90, Fiducia 55, Curiosità 85, Impulsività 50, Moralità 45.
- **Bisogni dominanti:** compagnia, informazioni, soldi (l'osteria non rende).
- **Routine:** apre l'osteria a metà mattina, va alla corriera per la posta, serata al bancone.
- **Segreto:** apre la posta degli altri prima di consegnarla. Sta trattando di nascosto la vendita dell'osteria a una società che vuole riaprire la miniera come attrazione turistica.
- **Cosa vuole:** sapere tutto di tutti, e andarsene con qualche soldo.
- **Ruolo sistemico:** è l'**hub delle voci**, chi parla con lei parla con il paese.

### 3. Don Livio Ferrari, 66 anni, parroco

- **Personalità:** gentile, ansioso, ambiguo. Socievolezza 60, Fiducia 65, Curiosità 50, Impulsività 20, Moralità 60.
- **Bisogni dominanti:** senso, approvazione, ordine.
- **Routine:** messa del mattino (spesso deserta), visite alle case, pomeriggio in canonica, la sera suona la campana.
- **Segreto:** non crede più in Dio da anni. E sa che la campana che suona da sola non è opera sua, ma lascia che il paese pensi a un miracolo.
- **Cosa vuole:** che il paese resti unito, anche a costo di bugie.
- **Ruolo sistemico:** custode delle **confessioni**, conosce segreti che non può (o non vuole) usare.

### 4. Giulia Moretti, 31 anni, tornata da Milano

- **Personalità:** brillante, inquieta, idealista. Socievolezza 55, Fiducia 40, Curiosità 90, Impulsività 70, Moralità 75.
- **Bisogni dominanti:** scopo, verità, appartenenza.
- **Routine:** lavora da remoto quando c'è segnale (solo sulla piazzetta), fotografa il paese, fa domande a tutti.
- **Segreto:** non è tornata per lavoro: suo nonno morì nell'incidente in miniera e lei sta indagando. Ha perso il lavoro a Milano e non lo dice.
- **Cosa vuole:** la verità sul nonno.
- **Ruolo sistemico:** l'**alleata naturale** del giocatore curioso, e il motore del conflitto con Ernesto.

### 5. Ottavio Zanetti, 45 anni, pastore

- **Personalità:** taciturno, stralunato, imprevedibile. Socievolezza 20, Fiducia 70, Curiosità 30, Impulsività 60, Moralità 55.
- **Bisogni dominanti:** cura degli animali, quiete, cibo.
- **Routine:** alba in stalla, giorno al pascolo con le capre, sera da solo, a volte parla con la capra Ginevra ad alta voce.
- **Segreto:** sostiene che Ginevra gli dice delle cose, e le cose che dice sono spesso vere. Ha trovato un oggetto nella miniera (una lampada con un nome inciso) e lo tiene nascosto in stalla.
- **Cosa vuole:** che lo lascino in pace, e che Ginevra stia bene.
- **Ruolo sistemico:** la **fonte dell'assurdo**, e il detentore inconsapevole della prova chiave.

### Relazioni iniziali

Il valore va da −100 a +100 su due assi: **affetto** (mi piace / non mi piace) e **fiducia** (credo a quello che dice).

| Da → A | Ernesto | Rosa | Don Livio | Giulia | Ottavio |
| --- | --- | --- | --- | --- | --- |
| **Ernesto** | — | +20 / −10 | +40 / +50 | −30 / −20 | +50 / +60 |
| **Rosa** | +30 / +20 | — | +10 / +30 | +40 / +10 | −10 / +20 |
| **Don Livio** | +50 / +40 | +20 / −20 | — | +30 / +30 | +40 / +50 |
| **Giulia** | −10 / −40 | +30 / −10 | +20 / +10 | — | +50 / +40 |
| **Ottavio** | +60 / +70 | 0 / −30 | +20 / +20 | +40 / +30 | — |

Ogni cella è affetto / fiducia, letta come "quanto la riga pensa della colonna". Le relazioni non sono simmetriche: Rosa si fida di Ernesto più di quanto lui si fidi di lei.

## Architettura IA degli NPC

**Scelta consigliata: Utility AI per decidere *cosa* fare, più una piccola libreria di azioni concatenate (stile GOAP leggero) per decidere *come* farlo.** Con cinque NPC il costo di calcolo non è un problema, quindi conviene puntare su leggibilità e facilità di debug. Un GOAP completo si può aggiungere in seguito, se servono piani lunghi.

Ogni NPC ripete lo stesso ciclo a ogni "tick cognitivo" (circa ogni 0,5–2 secondi reali, sfalsati tra NPC): **percepisce, ricorda, valuta, sceglie, agisce, comunica.**

*(Nel documento originale qui c'è un diagramma: il ciclo cognitivo di un NPC in 6 passi, percepisce → ricorda → valuta → sceglie → agisce → comunica, che poi ricomincia.)*

La scelta è il punto dove personalità, bisogni e routine si incontrano; la comunicazione è il punto dove un NPC cambia la mente degli altri.

### 1. Bisogni

Ogni NPC ha 6–8 bisogni con valore 0–100 che decadono nel tempo a velocità diverse:

| Bisogno | Decade quando | Si soddisfa con |
| --- | --- | --- |
| Fame | Sempre, più in fretta lavorando | Mangiare a casa o all'osteria |
| Energia | Sveglio, lavoro fisico | Dormire, riposare |
| Socialità | Da solo | Conversare, stare in compagnia |
| Scopo | Ozio | Lavoro, progetti personali |
| Sicurezza | Minacce, sospetti, segreti a rischio | Proteggere i segreti, alleati fidati |
| Curiosità | Routine monotona | Scoprire fatti nuovi, indagare |
| Bisogno personale | Specifico per NPC | Es. Ernesto: "visita alla miniera"; Ottavio: "Ginevra sta bene" |

La personalità modula la velocità di decadimento: Rosa perde socialità tre volte più in fretta di Ernesto.

### 2. Utility: come si sceglie un'azione

Ogni azione disponibile ha un punteggio calcolato come prodotto di fattori (curve di risposta), così un solo fattore a zero esclude l'azione:

```
U(a) = w_routine · ∏ C_i(x_i) · (1 + bonus personalità) · rumore
```

Esempi di fattori: urgenza del bisogno che l'azione soddisfa, distanza, ora del giorno, presenza di qualcuno che piace o non piace, rischio per un segreto. Il rumore (±5%) evita comportamenti robotici. L'NPC sceglie tra le prime 2–3 azioni con una scelta pesata, non sempre la migliore.

### 3. Routine come "gravità", non come copione

La routine giornaliera non è un orario rigido: è un **bonus di utility** per certe azioni in certe fasce orarie. Ernesto alle 20 ha un forte bonus per "andare all'osteria", ma se ha appena litigato con Rosa il fattore relazionale può vincere e lui resta a casa. Così la routine è prevedibile abbastanza da essere osservata, e rompibile abbastanza da raccontare qualcosa.

### 4. Memoria

Ogni NPC ha una memoria episodica fatta di **fatti** (struct `Memory`):

- **chi, cosa, dove, quando** (es. *giocatore* / *ha preso la lampada* / *stalla* / *giorno 3, 22:10*)
- **fonte:** visto di persona, sentito da X, dedotto
- **affidabilità** (0–1): alta se visto, più bassa a ogni passaggio di bocca
- **peso emotivo** (−100 / +100): quanto l'ha colpito
- **salienza:** decade nel tempo, ma i ricordi emotivamente forti decadono più lentamente

I ricordi con salienza sotto soglia vengono "dimenticati" (o compressi in un'opinione generica: "il forestiero è uno che ruba"). Questo tiene la memoria piccola e rende gli NPC umanamente imprecisi.

### 5. Relazioni e opinioni

Ogni NPC tiene, per ogni altro personaggio (giocatore compreso), **affetto** e **fiducia** (−100/+100) più una lista di etichette ("mi deve un favore", "mi ha mentito", "sa del mio segreto"). Le relazioni cambiano in base a:

- azioni subite o viste (un regalo, un furto, un aiuto)
- voci ricevute, pesate per la fiducia nella fonte
- conversazioni (piccole variazioni a ogni chiacchierata riuscita)
- lento ritorno verso un valore di base, se non succede niente

### 6. Voci e propagazione dell'informazione

Questo è il cuore del gioco. Quando due NPC conversano, ciascuno può condividere un ricordo. La scelta di *cosa* dire usa ancora l'utility:

- **interesse** del fatto (peso emotivo, novità, riguarda qualcuno che entrambi conoscono)
- **personalità** (Rosa condivide quasi tutto, Ernesto quasi niente)
- **relazione** con l'interlocutore e con la persona di cui si parla
- **protezione** dei propri segreti e di chi si ama

A ogni passaggio il fatto può **deformarsi**: l'affidabilità scende, e con una certa probabilità un dettaglio cambia (luogo, oggetto, colpevole) o si esagera. Una voce falsa messa in giro dal giocatore entra nel sistema esattamente come un fatto vero, solo con un flag nascosto `is_true = false`. Gli NPC possono confrontare versioni diverse e accorgersi delle contraddizioni, risalendo a chi l'ha messa in giro.

### 7. Segreti

Un segreto è un fatto speciale con un **livello di esposizione** (0 = sepolto, 100 = lo sanno tutti) e un elenco di **indizi** fisici nel mondo. Più un segreto è esposto, più cresce il bisogno di Sicurezza del suo proprietario, che può reagire nascondendo prove, mentendo, cercando alleati o, al limite, confessando.

### 8. Conversazioni

Due livelli:

- **Tra NPC:** simulate (scambio di fatti e variazioni di relazione) e rese con frasi brevi da template o "bolle" udibili se il giocatore è vicino. Origliare è una meccanica.
- **Con il giocatore:** dialogo a scelta multipla costruito dinamicamente in base a cosa l'NPC sa e pensa del giocatore. Opzionalmente, in futuro, un LLM per riformulare le battute mantenendo lo stato deciso dal sistema (vedi domande aperte).

## Evoluzione del mondo ed emergenza

**Il paese evolve su tre scale di tempo, e l'emergenza nasce dall'incrocio tra bisogni, relazioni e segreti, non da una trama scritta.** Lo sceneggiatore scrive gli ingredienti e qualche evento possibile; la simulazione decide se, quando e come accadono.

### Tre scale di tempo

| Scala | Cosa cambia | Esempio |
| --- | --- | --- |
| **Minuti** | Bisogni, posizione, conversazioni | Rosa nota il giocatore uscire dalla casa di Ernesto |
| **Giorni** | Relazioni, voci, esposizione dei segreti | Entro sera tutta l'osteria sa che "il forestiero fruga nelle case" |
| **Settimane** | Stato del paese, archi personali, partenze e arrivi | Rosa vende l'osteria; Giulia se ne va o resta; arriva qualcuno dall'esterno |

### Eventi a condizione (storylets)

Invece di una trama lineare, un set di **storylet**: piccoli eventi con condizioni d'innesco ed effetti. Esempi:

- **"Lite in piazza"** — se affetto(Giulia→Ernesto) < −50 e si trovano nello stesso luogo: litigio pubblico, tutti i presenti ricordano.
- **"La campana"** — di notte, con nebbia, a caso: la campana suona. Ogni NPC la interpreta secondo la sua personalità (miracolo, scherzo, minaccia).
- **"La confessione"** — se l'esposizione del segreto di Ernesto > 70 e fiducia(Ernesto→Don Livio) > 50: Ernesto va a confessarsi.
- **"L'offerta"** — al giorno 7, se Rosa ha bisogno di soldi > 80: arriva la lettera della società turistica.
- **"Ginevra sparisce"** — se qualcuno entra nella stalla di notte: la capra scompare per un giorno, Ottavio va nel panico e accusa chi ritiene più sospetto.

Un **"regista" discreto** (sul modello dell'AI Director di *Left 4 Dead* o del narratore di *RimWorld*) misura la tensione del paese e, se tutto è piatto per troppo tempo, alza la probabilità degli storylet più dirompenti. Se la tensione è già alta, li frena.

### Stati del paese

In ogni momento il paese ha alcuni indicatori aggregati, utili sia al regista sia al giocatore (resi in modo diegetico, per esempio quanta gente c'è all'osteria la sera):

- **Coesione:** media dell'affetto tra NPC
- **Paranoia:** media della Sicurezza insoddisfatta
- **Verità emersa:** somma dell'esposizione dei segreti
- **Stranezza:** quanti eventi assurdi sono accaduti di recente

### Finali aperti

Non c'è un finale unico. Dopo un certo numero di giorni (o quando lo decide il giocatore, prendendo la corriera) il gioco mostra lo **stato del paese** come una cartolina finale: chi è rimasto, chi se n'è andato, cosa è venuto a galla, cosa pensa ciascuno di te.

## Interazione del giocatore

**Il giocatore interagisce con il mondo in tre modi: con il corpo (muoversi, prendere, spostare), con la parola (dialoghi e voci) e con la presenza (dove si trova e chi lo vede).** Ogni azione è un fatto potenziale nella memoria di chi assiste.

### Controlli base (prima persona)

- Movimento WASD, sguardo col mouse, corsa, accovacciarsi (si fa meno rumore e si è meno visibili)
- **Interagisci** (E) su oggetti e persone, con un prompt contestuale
- **Raccogli / posa / lancia** oggetti con un semplice sistema fisico
- **Taccuino** (Tab): fatti scoperti, persone, luoghi, voci sentite (con fonte e affidabilità stimata)

### Verbi sociali

| Verbo | Effetto nel sistema |
| --- | --- |
| **Chiacchierare** | Piccolo aumento di affetto, possibile scambio di un fatto |
| **Chiedere di qualcuno/qualcosa** | L'NPC sceglie se e cosa rivelare in base a fiducia e protezione dei segreti |
| **Raccontare un fatto** | Il fatto entra nella memoria dell'NPC con il giocatore come fonte |
| **Inventare una voce** | Come sopra, ma il fatto è falso; se scoperto, crollo della fiducia |
| **Regalare / aiutare** | Affetto e debito ("mi deve un favore") |
| **Chiedere un favore** | Consuma debito o fiducia |
| **Minacciare / ricattare** | Usa un segreto come leva; cambia radicalmente la relazione |

### Percezione e testimoni

Gli NPC hanno un cono visivo e un raggio d'udito, influenzati da luce, nebbia e rumore. Il giocatore può agire di nascosto, ma un'azione vista da un testimone diventa un ricordo ad alta affidabilità. Non c'è un "indicatore di sospetto" esplicito: il giocatore lo capisce dalle reazioni (sguardi, frasi, porte chiuse a chiave).

### Feedback senza interfaccia invadente

Principio: **mostrare, non misurare**. Niente barre di relazione a schermo. Il giocatore legge lo stato del paese da come lo salutano, da chi si siede vicino a lui all'osteria, dalle voci che sente su di sé. Una modalità debug (solo sviluppo) mostra invece tutto: bisogni, utility, memorie, grafo delle relazioni.

## Scope del vertical slice

**Obiettivo: in circa 3 giorni di gioco (≈75 minuti reali) dimostrare che una voce messa in giro dal giocatore può cambiare il paese in modo visibile e non scritto a mano.** Se questo funziona, tutto il resto è contenuto.

### Dentro

- Mappa piccola: piazzetta, osteria, chiesa, 3 case, stalla, ingresso della miniera (nessun interno della miniera)
- **3 NPC completi** (Ernesto, Rosa, Giulia), con gli altri due come presenze semplici o assenti
- Bisogni (5), utility, routine come bonus orario, memoria, relazioni, propagazione delle voci con deformazione
- Un segreto completo con indizi (Ernesto e la miniera)
- 3–4 storylet (Lite in piazza, La campana, L'offerta, La confessione)
- Dialogo a scelta multipla con i verbi Chiacchierare, Chiedere, Raccontare, Inventare
- Ciclo giorno/notte, nebbia, salvataggio e caricamento
- Modalità debug con bisogni, utility e grafo delle relazioni sopra la testa degli NPC

### Fuori (per ora)

- Stagioni, meteo complesso, neve
- Don Livio e Ottavio completi, Ginevra
- Ricatto, furti avanzati, combattimento (probabilmente mai)
- Doppiaggio, LLM per i dialoghi, finale a cartolina

### Criteri di successo

- [ ] Due partite con le stesse azioni iniziali divergono in modo leggibile entro il giorno 3
- [ ] Un tester riesce a spiegare *perché* un NPC ha fatto qualcosa guardando la modalità debug
- [ ] Una voce inventata dal giocatore torna indietro deformata, detta da un altro NPC
- [ ] Il gioco gira a 60 fps su un PC medio con tutti gli NPC attivi

### Milestone indicative

1. **Fondamenta:** controller in prima persona, mappa greybox, ciclo giorno/notte, orologio di gioco.
2. **NPC che vivono:** bisogni, utility, navigazione, routine. Un NPC che passa una giornata credibile da solo.
3. **NPC che si ricordano:** percezione, memoria, relazioni. Reazioni alle azioni del giocatore.
4. **NPC che parlano:** conversazioni tra NPC, voci, deformazione, dialogo con il giocatore.
5. **Il paese che cambia:** segreti, storylet, regista, salvataggio.
6. **Rifinitura:** arte low-poly definitiva, audio ambientale, tuning dei parametri.

## Architettura del codice GDScript

**Principio: la simulazione sociale vive in dati e classi `RefCounted`/`Resource` separate dai nodi 3D.** I nodi (`CharacterBody3D`, animazioni, navigazione) sono solo il "corpo" che esegue. Così la simulazione si può testare, salvare e accelerare senza la scena.

### Struttura delle cartelle

```
res://
  autoload/
    game_clock.gd        # ora del giorno, giorni, velocità del tempo, segnali hour_changed
    world_state.gd       # registro NPC, luoghi, oggetti, indicatori del paese
    rumor_bus.gd         # crea e smista fatti e voci
    director.gd          # tensione e scelta degli storylet
    save_system.gd
  sim/
    npc_mind.gd          # cervello: bisogni + memoria + relazioni + decisione
    need.gd              # Resource: nome, valore, decadimento, curva
    personality.gd       # Resource: i 5 assi
    memory.gd            # RefCounted: un fatto ricordato
    memory_store.gd      # inserimento, decadimento, ricerca, compressione
    relationship.gd      # affetto, fiducia, etichette
    secret.gd            # Resource: fatto, esposizione, indizi
    actions/
      npc_action.gd      # base: considerazioni, durata, effetti
      eat_action.gd, sleep_action.gd, talk_action.gd, go_to_action.gd, ...
    considerations/
      consideration.gd   # base: input normalizzato + Curve
    storylets/
      storylet.gd        # Resource: condizioni + effetti
  actors/
    npc/npc.tscn         # CharacterBody3D + NavigationAgent3D + Perception + NpcBody
    npc/perception.gd    # cono visivo, udito, raycast
    player/player.tscn
  data/
    npcs/ernesto.tres, rosa.tres, ...   # personalità, bisogni, routine, segreti
    storylets/*.tres
  world/
    pianvecchio.tscn
  ui/
    notebook.tscn, dialogue.tscn, debug_overlay.tscn
```

### Classi chiave (schizzo)

```gdscript
# sim/memory.gd
class_name Memory extends RefCounted

enum Source { SEEN, HEARD, DEDUCED }

var id: StringName
var subject: StringName      # chi
var verb: StringName         # cosa: &"took", &"lied_about", &"went_to"
var object: StringName       # cosa/chi è coinvolto
var place: StringName
var game_time: float
var source: Source
var heard_from: StringName
var reliability := 1.0       # 0..1
var emotional_weight := 0.0  # -100..100
var salience := 1.0          # decade nel tempo
var is_true := true          # nascosto agli NPC

func retold(by: StringName, distortion: float) -> Memory:
	var copy := Memory.new()
	# ...copia i campi, abbassa reliability, applica distorsione casuale...
	copy.source = Source.HEARD
	copy.heard_from = by
	return copy
```

```gdscript
# sim/npc_mind.gd
class_name NpcMind extends RefCounted

var npc_id: StringName
var personality: Personality
var needs: Dictionary = {}           # StringName -> Need
var memory := MemoryStore.new()
var relationships: Dictionary = {}   # StringName -> Relationship
var actions: Array[NpcAction] = []
var current: NpcAction

func tick(delta_hours: float, ctx: WorldContext) -> void:
	for n in needs.values():
		n.decay(delta_hours, personality)
	memory.decay(delta_hours)
	if current == null or current.is_done() or current.can_interrupt():
		current = _choose_action(ctx)

func _choose_action(ctx: WorldContext) -> NpcAction:
	var scored := []
	for a in actions:
		var s := a.score(self, ctx)
		if s > 0.0:
			scored.append([s, a])
	scored.sort_custom(func(x, y): return x[0] > y[0])
	return _weighted_pick(scored.slice(0, 3))
```

```gdscript
# sim/actions/npc_action.gd
class_name NpcAction extends Resource

@export var id: StringName
@export var considerations: Array[Consideration] = []
@export var routine_bonus: Curve       # bonus per ora del giorno (0..24)
@export var satisfies: Dictionary = {} # need_id -> quantità per ora

func score(mind: NpcMind, ctx: WorldContext) -> float:
	var s := 1.0
	for c in considerations:
		s *= c.evaluate(mind, ctx)
		if s <= 0.0:
			return 0.0
	s *= 1.0 + routine_bonus.sample(ctx.hour / 24.0)
	return s * randf_range(0.95, 1.05)
```

### Flusso a runtime

1. `GameClock` avanza e, a intervalli sfalsati, chiama `NpcMind.tick()` per ogni NPC.
2. Il nodo `Npc` legge `mind.current` e lo esegue col corpo (navigazione, animazione, interazione).
3. `Perception` emette segnali (`saw(event)`, `heard(event)`) che diventano `Memory` nella mente.
4. Quando due NPC sono vicini e liberi, `TalkAction` chiama `RumorBus.exchange(a, b)`, che sceglie i fatti da condividere e applica la deformazione.
5. `Director` controlla gli storylet ogni ora di gioco e ne attiva al massimo uno.
6. `SaveSystem` serializza solo la parte `sim/` (menti, mondo, orologio) in JSON o `.tres`; la scena si ricostruisce.

### Consigli pratici per Godot 4

- Usa **`Resource` + file `.tres`** per definire NPC, azioni e storylet dall'editor senza codice.
- Usa **`Curve`** per le considerazioni dell'utility: si tarano visivamente nell'Inspector.
- **`NavigationRegion3D` + `NavigationAgent3D`** per gli spostamenti; con 5 NPC non serve altro.
- Separa i **tick cognitivi** (lenti, sfalsati) dal `_physics_process` (movimento), per stabilità e prestazioni.
- Prepara presto la **modalità debug**: è lo strumento di design più importante del progetto.
- Scrivi **test della simulazione senza scena** (es. con GUT o gdUnit4): "dopo 3 giorni simulati, la voce X è arrivata a Rosa?"

## Domande aperte e prossimi passi

### Domande aperte

- **Durata della giornata:** 24 minuti reali sono giusti, o serve una giornata più lunga per seguire le routine con calma? Si può aggiungere un "dormi / aspetta" per saltare il tempo?
- **LLM per i dialoghi:** utile per varietà, ma introduce costi, latenza e incoerenze. Proposta: sistema a template nel vertical slice, valutare un LLM locale solo per riformulare battute già decise dalla simulazione.
- **Chi è il giocatore?** Un forestiero anonimo, un erede di una casa in paese, un geometra mandato dalla società turistica? Ognuna di queste opzioni cambia il rapporto iniziale con gli NPC.
- **Quanto spiegare il mistero:** finale sempre ambiguo, o una verità "canonica" che si può ricostruire?
- **Dialetto:** inserire espressioni in dialetto lombardo/trentino per colore locale?

### Prossimi passi

- [ ] Creare la repo GitHub e il progetto Godot 4 con la struttura di cartelle proposta
- [ ] Greybox della piazzetta e dell'osteria, controller in prima persona
- [ ] Implementare `GameClock`, `Need`, `NpcAction` e un primo NPC (Ernesto) con 4 azioni
- [ ] Aggiungere la modalità debug fin dal primo NPC
- [ ] Rivedere questo documento dopo la milestone 2
