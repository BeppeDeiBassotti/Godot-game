# Pianvecchio: riepilogo completo per Claude Code

Aggiornato al **24 dicembre 2026**. `main` è alla PR **#364**, con oltre **1.700 test** unitari. Il 05/12 l'utente ha deciso la direzione fino alla 1.0: **leggi `docs/PIANO_1_0.md`**.

Questo documento è il passaggio di consegne per chi riprende il lavoro (Claude Code o un'altra sessione). Riassume idea, personaggi, sistemi già fatti, cosa funziona e cosa no, le decisioni prese dall'utente e quello che resta da fare. I dettagli tecnici stanno nel repository: qui ci sono i rimandi giusti e soprattutto le cose che **non** stanno nel codice (decisioni, preferenze, regole di lavoro).

---

## 0. Istruzioni del Project (testuali)

> Merge delle PR: l'utente autorizza in modo permanente a unire le PR in main quando è il momento giusto, cioè dopo la revisione del thread "Revisionare codice e architettura", con i test verdi e nell'ordine corretto, senza chiedere conferma.

---

## 1. Da leggere prima di toccare il codice

| File | Perché |
| --- | --- |
| `CLAUDE.md` | Regole del repository: versione di Godot, comandi, cartelle, convenzioni, test, Git, stato attuale. **Vincolante.** |
| `docs/ARCHITETTURA.md` | Dove va il codice nuovo: regole R1–R13 (citale per numero nelle revisioni), "una porta sola" per ogni cambiamento (R6), debiti tecnici aperti |
| `docs/sistemi/*.md` | Una pagina per gruppo di sistemi già fatti (11 pagine): regole decise e dove sta il codice. **Chi cambia un sistema aggiorna la sua pagina nella stessa PR** |
| `docs/PIANO_1_0.md` | **La direzione fino alla 1.0** (decisioni dell'utente del 05/12/2026): versioni, cosa vuol dire "finita", cosa si rimanda, modelli e regole per spendere poco |
| `docs/schede/*.md` | Schede tecniche scritte prima del codice (1–17). 18–23 riservati dal piano; prossimo libero: **24** |
| `docs/ROADMAP.md` | A che punto siamo: stato delle versioni, ordine di unione, file contesi tra thread, numeri delle schede |
| `docs/GDD.md` | Game design (bozza 0.1). La fonte di verità è il documento online: https://claude.ai/artifact/TJkPVEDDWpwoU9k6aYdeP9 |
| `docs/STILE.md`, `docs/MODELLI.md`, `docs/AUDIO.md` | Direzione artistica, modelli generati da codice, audio |
| `CHANGELOG.md` | Una riga per novità, tutto sotto "In arrivo". Registro online per sistema: https://claude.ai/artifact/GVw2NydtohzizCYVFdWNHw |

---

## 2. L'idea

**Pianvecchio** è un gioco **Godot 4 (GDScript), low-poly, in prima persona**, ambientato in una frazione di montagna del nord Italia (circa 1.300 m, una valle laterale delle Alpi, una sola strada a tornanti). Un tempo ci vivevano duecento persone; all'inizio del progetto cinque, oggi quattordici.

Frase di sintesi del GDD: *"Un paese di cinque persone, un segreto per ciascuno, e tutti si ricordano di te."*

**Obiettivo vero del progetto** (decisione dell'utente, 30/11/2026): **la vita e l'intelligenza degli NPC sono LO scopo principale; tutto il resto è contorno.** Pochi abitanti simulati in profondità: bisogni, Utility AI, agenda, obiettivi, ricordi, opinioni, relazioni, voci che girano e si deformano, segreti, eventi di un regista.

Pilastri (dal GDD):
1. **Pochi NPC, profondissimi.** Ogni sistema si giudica da quanto rende credibile un singolo abitante.
2. **Il paese parla.** Ogni azione diventa un fatto, ogni fatto una voce. L'informazione è la vera risorsa.
3. **Il mondo non aspetta.** Tempo reale, routine, eventi che succedono anche senza il giocatore.
4. **Mistero e assurdo, senza spiegare tutto.** Le cose strane sono normali per chi ci vive.
5. **Tre modi di stare al mondo.** Osservatore, membro della comunità o forza destabilizzante: non si scelgono, emergono dalle azioni.

Tono: misterioso, assurdo, sandbox sociale (Twin Peaks, Kentucky Route Zero, Untitled Goose Game, Dwarf Fortress in miniatura). Visivamente: valle alpina fredda e quieta, palette fredde, poligoni pieni senza texture, il caldo è raro e significa qualcosa.

**Il giocatore** arriva come **forestiero**: non conosce nessuno, e ogni primo incontro è una presentazione. Sceglie il nome che vuole dire a ognuno (anche nomi diversi, e il paese se ne accorge). Lo scopo di base deciso dall'utente è **sistemare la casa ereditata da una vecchia zia** (con l'aiuto e i materiali degli abitanti), ma l'utente ha chiesto di **non sviluppare per ora la storia della zia**. La casa del giocatore c'è (`casa_giocatore`: materasso lercio, rubinetto arrugginito, secchio).

**Tempo**: 2,5 minuti reali = 1 ora di gioco (`GameTime.REAL_SECONDS_PER_GAME_HOUR`), una giornata dura circa un'ora reale. Il giorno 1 è lunedì 1° ottobre, anno di 360 giorni. Si può far passare il tempo e accelerare (x1–x8) dal menu di pausa.

---

## 3. Il paese e i luoghi

Generato da codice (`tools/modelli/genera_paese.py` → `world/paese.tscn`; valle da `tools/modelli/valle.py` → `data/terreno/valle.json`). Tutti gli edifici sono **visitabili dentro** (insistenza dell'utente), ognuno con **1–2 ingressi alternativi** (cantina, scala esterna, finestra).

- **Piazza** con fontana, lampioni, panchine, mobili spostabili. Attorno ci sono gli edifici di tutti; le case private stanno lungo la strada e in fondo ai vialetti (disposizione approvata dall'utente il 23/12/2026, PR #350; come si cambia: `docs/MODELLI.md`).
- **Osteria "Al Cervo"** (Rosa e Gigi), **negozio** alimentari (Pina), **municipio** con la **scuoletta** (sindaco e maestra), **caserma** con la **cella** (appuntato), **ambulatorio** con la casa del medico, **casa della maestra**.
- Case di Ernesto (con cantina nel sottoscala e botola sigillata), Rosa, Don Livio, Giulia, Ottavio (con stalla), casa del giocatore.
- **Chiesetta** con campanile (la campana a volte suona da sola di notte).
- **Cascina** con pascoli, mucche e capre; **prato delle capre** di Ottavio.
- **Baita del margaro** fuori paese, verso l'alpeggio, con le piante di canapa di Tóni.
- **Miniera** in cima ai tornanti del sentiero nord (con il banco del fabbro).
- **Fermata della corriera**; **armeria** abbandonata con armi gratis (resta così per sempre, decisione dell'utente; nella 0.10 si sposta a nord con gli zombie).
- **Bosco** a zone per quota e distanza dal torrente: in basso betulle, faggi, castagni; in alto abeti rossi e bianchi, larici. Più cespugli.
- **Zona degli zombie** nel bosco a nord-ovest, oltre il cartello "NON PROSEGUIRE".
- Di notte, nel bosco fitto lontano dal paese: **il Lungo** (vedi sotto).

Riferimenti fotografici per il futuro rifacimento della mappa: `/mnt/project-files/riferimenti/mappa/` (`chiesa.png`: facciata barocca crema/gialla, lesene, rosone blu, orologio nel timpano, zoccolo in pietra; `municipio.png`: villa alpina con cantonali in pietra, portico ad archi con balcone della bandiera, tetti rossi e gronde in legno intagliato). Borgate reali suggerite: Chiappera, Chianale, Paraloup, Marmora (CN).

---

## 4. Personaggi e famiglie

Quindici abitanti (con Bill, dal 05/12), ognuno un `.tres` in `data/npcs/` generato da `tools/build_npcs.gd` (un nuovo abitante è un `.tres`, mai una classe). Voci in `tools/voci/<id>.gd` (generate in `data/dialogue/voci/<id>.tres` da `tools/build_voices.gd`), argomenti in `tools/argomenti/<id>.gd` (generati in `data/dialogue/argomenti/<id>.tres` da `tools/build_topics.gd`).

> **Dal 09/12/2026 la fonte su chi sono gli abitanti è `docs/personaggi/`** (bibbia dei personaggi: passato, carattere, gusti, paure, memoria, rapporti; approvata dall'utente il 28/12/2026). Le righe qui sotto restano come riassunto.

### Famiglia Bonfanti (casa di Ernesto)
- **Ernesto Bonfanti**, 74, ex minatore. Burbero, leale, orgoglioso, riservato, **geloso**. Barbone bianco. Orto, intaglio sul ceppo, legna, osteria la sera. Grappa clandestina nel baule (il martedì e il sabato sera se ne beve una, ogni tanto esagera). Parla "Cerea", "neh", "boja"; dà del Lei, poi del tu da intesa 60. Ha un maiale da tartufi.
- **Ines**, 33, sua moglie. Cucina, rammenda in piazzetta, va a messa. Finisce le frasi del marito, "Madonna santa".
- **Michele** ("Michelino"), 11, loro figlio. Silenzioso e schivo, "Mh.", "No.". Scuola, poi bosco e torrente. **Di notte gira per il bosco, e il perché non si sa e non si saprà mai** (decisione dell'utente). I genitori lo sanno, ma se gli chiedi sviano e fanno finta che sia un bambino normale; il paese preferisce non parlarne.

### Famiglia dell'osteria (casa di Rosa)
- **Rosa Pedrazzini**, 58, ostessa. Calorosa, pettegola, calcolatrice: l'**hub delle voci**. "Tesoro", dà del tu subito.
- **Gigi**, 63, suo marito, dietro il banco. Barzellette che non fanno ridere, la storia della trota. **È il padre segreto di Nino**: Rosa non lo sa, la Pina sì. Ha la chiave dell'osteria.

### Il negozio (sopra il negozio)
- **La Pina** (Giuseppina Rinaldi), 44, bottegaia. Conta a voce alta, diminutivi, sa cosa ha comprato ognuno; dà del Lei. Ha il quaderno dei debiti (dal 06/12 funziona: `docs/sistemi/oggetti_ed_economia.md`, "Debiti e prestiti").
- **Nino**, 9, suo figlio. Allegro, chiede "perché?", ripete le voci dei grandi senza capirle. Non sa chi è suo padre.
- **Bruno**, marito della Pina, autista della corriera: **esiste solo nel design, non va aggiunto per ora**. Se la Pina muore, il negozio resta chiuso finché Bruno non esiste.

### Gli altri
- **Don Livio Ferrari**, 66, parroco. Gentile, ansioso, ambiguo; "ehm", "cioè", latino; dà sempre del Lei ("figliolo"). Messa, visite, campana.
- **Giulia Moretti**, 31, tornata da Milano. Brillante, inquieta, idealista; "tipo", "cioè". Lavora al portatile in piazza (unico segnale), fotografa i larici, fuma sigarette. Molto morale (si offende se le offri droga).
- **Ottavio Zanetti**, 45, portalettere (dal 06/12: alle 8 ritira il sacco alla corriera, poi il giro osteria, municipio, negozio; il pomeriggio porta Ginevra al prato; il gregge è di Tóni, ma le capre sul prato sono ancora lì: le sposta chi rifà la mappa). Taciturno, stralunato, generoso; "'Giorno". Parla con la capra **Ginevra** (che "gli dice delle cose"), ha un cane. Fuma la pipa col trinciato.
- **Cav. Aldo Ferraris**, 64, sindaco (sopra il municipio). Burocratese, "primo, secondo, terzo", fascia tricolore in tasca. Riceve le denunce dei morti se l'appuntato non c'è.
- **Chiara Rovere**, 33, la maestra (single, carina). Corregge l'italiano di tutti, cita i poeti, insegna a Michele e Nino la mattina.
- **Dott. Ettore Benvenuti**, 56, medico (sopra l'ambulatorio). Latinorum, prognosi cupe, ipocondriaco. Ambulatorio martedì e venerdì mattina, visite a casa; cura il giocatore sul lettino (15 €); è il primo a soccorrere un moribondo.
- **Tóni Gallo**, 70, margaro (baita fuori paese). Proverbi, dialetto, grugniti; parla più alla capra **Bianchina** (che lo segue ovunque, anche all'osteria, e lo aspetta fuori dalle case private). Munge, fa la toma, va all'alpeggio. **Fuma molta canapa** (canne all'alpeggio, pipa con le cime la sera, coltiva le piante alla "canapaia"). Rivale di pascolo di Ottavio, vecchio amico di poche parole di Ernesto.
- **App. Salvatore Cuccurullo**, 31, carabiniere napoletano (sopra la caserma). Parla come un verbale ("si dà atto che", "favorisca i documenti"), ha sempre freddo, telefona a mammà. Fuma e, di nascosto, **si fa la cocaina** dell'armadio dei reperti. Arresta chi fa del male a bambini o adulti.

### In arrivo (ultimo abitante della 0.7)
- **Bill** (nome scelto dall'utente il 04/12/2026; "Dario detto Scheggia" scartato; **in `main` dal 05/12, PR #168**): il **tossico** che vive per strada (tettoia `riparo_bill` sul sentiero dietro la fermata, sacco a pelo `letto_bill`; gira di notte e dorme dalle 3 alle 10 circa, perché la roba lo tiene sveglio; la roba gli arriva con la corriera tutti i giorni tranne la domenica; le dosi prese per abitudine dagli abitanti non tolgono salute, `SubstanceHabits.HABIT_DAMAGE`), metanfetamina e tutto il resto, parla male e strambo, chiama tutti "capo", vende droga al giocatore, ruba per dispetto. Don Livio prova a salvarlo, l'appuntato lo tiene d'occhio. Piano: `docs/schede/16_sostanze.md`, sezione 3, e `docs/schede/17_ordinanze.md`, sezione 6 (fa pipì per strada e si prende le multe che non paga).

### Rapporti di partenza notevoli
Marito e moglie partono in coppia (Ernesto e Ines, Rosa e Gigi); genitori e figli hanno il legame di famiglia. La maestra piace all'appuntato e al medico (lei non se ne accorge). Nino segue Michele, Michele lo scansa. Il sindaco e l'appuntato si danno del Lei e si sopportano. Il medico e Don Livio discutono di anima e corpo alle carte del giovedì. Ernesto e Giulia partono freddi; Ottavio stima molto Ernesto. **Si detestano** (22/12/2026): apertamente Ottavio e Tóni, Ernesto verso Aldo, Bill e Aldo; di nascosto Don Livio e Aldo, Rosa verso Chiara, Pina verso Gigi (`DETESTA` in `tools/build_npcs.gd`).

### La storia della miniera e i segreti: DECISA LA DIREZIONE (05/12/2026)
- **La miniera si lavora ancora, di notte: dentro c'è un grande laboratorio di metanfetamina** (stile *Breaking Bad*). Decisione dell'utente del **06/12/2026**, che **sostituisce** i cristalli di contrabbando verso la Svizzera del 05/12: niente cristalli. **Storia e dati parlano ancora dei cristalli e vanno riscritti** (elenco in `docs/PIANO_1_0.md`, sezione 3); il laboratorio come luogo e il trekking per arrivarci vengono con la mappa definitiva. Ernesto fa il cammino sempre da solo, prende il pacco e lo vende in paese. Sono coinvolti **solo Don Livio, il sindaco Aldo ed Ernesto**, non tutto il paese.
- **I segreti delle persone e la miniera si scoprono fino in fondo; le cose strane no**: il Lungo, gli zombie, la campana e Michele restano senza spiegazione.
- Segreti **di ogni tipo**, dal più scemo al più sconvolgente, **tre per abitante**: li propone Claude in una lista sola e l'utente approva, cambia o scarta. **Finché la lista non è approvata non si scrivono dati di lore.**
- Con un segreto il giocatore può **ricattare, dirlo in giro, tenerlo per guadagnare fiducia, denunciare**.
- La **vecchia bozza** (incidente del 17 ottobre 1974, Pietro Moretti, la lampada di Ottavio, Rosa che vende l'osteria ai turisti, Giulia nipote che indaga) è **tolta** dagli argomenti dei dialoghi e dal taccuino (05/12, thread "Riscrivere i dialoghi sulla nuova storia"). Restano da sistemare solo le descrizioni di alcuni oggetti vecchi (vedi la nota della scheda 18 più sotto) e lo scopo di vita di Giulia in `tools/build_npcs.gd` ("verità sulla miniera del '74").

---

## 5. Comandi del giocatore

WASD, mouse, Maiusc corsa (col fiato), Ctrl accovacciato, Spazio salto. **E sulla corda del campanile**: ti aggrappi (W sale, S scende, Spazio lascia); in cima **E sulla campana** la suona a martello e allarma tutto il paese. **E**: raccogliere, parlare, aprire, usare mobili, soccorrere, accarezzare gli animali; **E tenuto**: afferrare e portare (clic sinistro lancia, E o G posa). Clic sinistro usa l'oggetto in mano (anche carica il colpo con le lame); clic destro mira o para. 1–6 / rotellina / Q: barra rapida. R ricarica, G posa. **F** guardando una serratura: chiavi, scasso, forzare; altrove scambia mano destra e sinistra (come in Minecraft). **B** bussare. **U** fare pipì all'aperto. **E da accovacciati**: frugare nelle tasche. Nel dialogo 1–9 e **T** per scrivere (solo quando l'abitante fa una domanda precisa). **Tab** inventario, **J** taccuino, **M** missioni, **T** (fuori dal dialogo) il riquadro "far passare il tempo", **F10** impostazioni ed elenco dei tasti (`KEYS` in `ui/audio_settings_panel.gd`: un tasto nuovo va aggiunto lì), **F5/F9** salva e carica, **F3** debug (all'avvio nascosto; poi compatta, completa), **F2** sfera onnisciente di debug (domande sul gioco a Claude Haiku, sola lettura, chiave API dell'utente solo sul suo PC: `docs/SFERA_ONNISCIENTE.md`), **Esc** pausa (le regole di gioco, creatura horror e voci che si deformano, nel sottomenu **Gameplay**).

---

## 6. Versioni uscite

| Versione | Nome | Cosa porta |
| --- | --- | --- |
| 0.1 | Il paese vive | Cinque abitanti con routine, obiettivi, ricordi, intenzioni, regista |
| 0.2 | Parole | Dialoghi col mondo vivo, voci, taccuino, frasi scritte |
| 0.3 | Ferro e polvere | Armi, armeria, parata, morte con soccorso, zombie (+ fix 0.3, #106) |
| 0.4 | Bisogni | Fame, sete, sonno, igiene, bagno per il giocatore; gabinetti per tutti (#116, #121) |
| 0.5 | Economia | Euro, prezzi, comprare/vendere/contrattare/barattare, mestieri e paghe (#108, #120) |
| 0.6 | Salvataggi | F5/F9, automatico ogni 6 ore, menu iniziale (#110) |
| Revisione completa | | #123–#127 dopo la 0.6 |
| **0.7** | Nuovi abitanti | **In chiusura**: N1–N8 (#128–#158) e ordinanze del sindaco, patentino, pipì e pistola dell'appuntato (#160, scheda 17 O1–O3) in `main`. Bill, Bianchina che sparisce, bacheca e suono della pipì con la PR #168 (05/12). Restano solo i passi di "versione chiusa" |

Fuori numerazione, entrati tra la 0.6 e la 0.7: il Lungo (#140), sostanze (#139), afferrare e lanciare (#143), uccelli e carezze (#137), nomi scelti dal giocatore (#135), botteghe con padrone (#138), salto di tempo e velocità (#146, #147), reazioni proporzionate (#155), coerenza dei dialoghi (#152, #154, #157).

---

## 7. Meccaniche già fatte (per sistema)

Per ogni voce la pagina di `docs/sistemi/` ha regole e file.

### Vita quotidiana (`vita_quotidiana.md`)
- **Bisogni** 0..100: fame, sete, energia, igiene, bagno, socialità, divertimento, scopo (+ sicurezza, curiosità dove servono). **Soddisfazione** = media lenta pesata, fa da umore generale. Gli NPC non muoiono di fame (salute minima 15), il giocatore sì.
- **Utility AI**: `NpcAction` generiche guidate dai dati (`target_place`, `satisfies`, `considerations`, `routine_bonus`), `NpcMind.choose_action()`.
- **Acqua**: la fonte più vicina, prima quella di casa; fontana pubblica; acqua gratis all'osteria.
- **Case e famiglie**: `Household` con più membri, dispensa comune, luce accesa finché qualcuno è sveglio, porta chiusa da chi va a letto per ultimo; chiavi per abitudine.
- **Posti a sedere e postazioni** (`Seat`, `NpcAction.station`): orto, banco d'intaglio, tavolo delle carte, mungitura, cucina, lettino, lavagna, ecc., ognuna con la sua animazione e il suo oggetto di scena.
- **Hobby** scelti dal carattere (`data/hobbies/catalogo.tres`).
- **Bisogni del giocatore** visibili (`NeedsHud`), mobili d'uso (`world/mobile_uso.gd`) che applicano la stessa `NpcAction` degli abitanti (regola R3). Il cibo ridà salute.

### Agenda e obiettivi (`agenda_e_obiettivi.md`)
- **Agenda**: impegni fissi morbidi con orario, tolleranza ed esito; saltarne uno pesa sull'umore. Carte all'osteria il giovedì alle 21, messa la domenica, scuola la mattina, giornate tipo per ognuno. Un sistema che vuole far fare qualcosa a un NPC **aggiunge una voce d'agenda**, non forza `mind.current`.
- **Giornate diverse** (13/12/2026): tipo di giornata per abitante (`DayFlavor`), voglie del giorno, meteo, domenica, impegni da poco spostati o saltati, un'uscita in più, passeggiate per tutti. **Vestiti intercambiabili** (13/12/2026, voluti dall'utente): capi veri con padrone (`data/items/capo_*.tres` da `tools/abiti/guardaroba.gd`), armadio in ogni casa (`WorldClothes`), abitanti che si cambiano dall'armadio solo in casa (lavoro, casa, pigiama, festa), il giocatore che li indossa dalla riga VESTITI di Tab, chi lo vede con roba d'altri addosso che la riconosce. Resta da fare: venderli al negozio, regali di vestiti, chi si accorge che gli manca un capo dall'armadio solo quando lo cerca; il giocatore non vede i propri vestiti in prima persona.
- **Obiettivi a più passi** (O1–O4): la legna per l'inverno di Ernesto, la cena del sabato di Rosa, obiettivi che nascono da soli (Don Livio visita chi sta male, Giulia fotografa i larici, Ottavio si rimette in pari), scopo di vita di ognuno, favori chiesti dal giocatore che diventano obiettivi dell'NPC, riservatezza sui fallimenti.

### Rapporti (`rapporti.md`)
- **Ricordi** (`Memory`, `MemoryStore`) con fonte, affidabilità, peso emotivo, salienza che decade. **Stima** = affetto + giudizio fresco dai ricordi (`mind.regard_for(id)`), residuo quando un ricordo forte si dimentica, perdono secondo il carattere.
- **Affetto che si guadagna** (`Warmth`, 05/12/2026, richiesta dell'utente): gesti con attese separate, tetto al giorno, guadagno che resta, cose belle come ricordi che crescono giorno dopo giorno; "Parliamo di…" sugli argomenti e giochi preferiti (`Interests`, 13 temi, 5 giochi con oggetto), "Regala…" (`GiftTalk`), chi ha fretta si scoccia se lo fermi di nuovo (`Hurry`). **Regola dell'utente: certe righe si aprono solo con abbastanza confidenza, come una progressione** (vedi `rapporti.md`). Numeri da tarare con le revisioni dell'utente: non perderci tempo prima.
- **Intenzioni sociali** (I1–I5): fare pace, scusarsi, sparlare, invitare a bere, aiutare, difendere gli amici; con il giocatore: ti dicono per primi cosa avevano in mente, ti chiedono una mano, ricordano le promesse, ti vengono incontro.
- **Legami** (`Bonds`): amicizie, cotte, coppie, gelosie (vere tra sposati, secondo il carattere), rotture; nascono da chiacchiere, serate, caso e voci. Cotte anche per il giocatore (niente coppia col giocatore).
- **Carattere** (scheda 10): tratti, valori, gusti che pesano su perdono, favori, aiuto, chiacchiere, voci, attività; il carattere cambia piano (`CharacterDrift`).
- **Facce e reazioni**: viso che segue umore e carattere, sguardi, nuvoletta di reazione per tre secondi dopo ogni interazione; chi mente mostra la reazione finta ma la faccia lo tradisce per un attimo.

### Il regista (`regista.md`)
- **Polso del paese** (`VillagePulse`: tensione, coesione, umore; stati piatto, vivo, teso) e `DirectorLogic` che sceglie al massimo un evento all'ora con un motivo vero.
- **Storylet** dichiarativi (`tools/build_storylets.gd` → `data/storylets/`): la campana di notte, la lite in piazza, il giro offerto, la buona parola, la castagnata del sabato d'autunno, Ginevra che sparisce per un giorno, uno zombie che scende in paese. Ruoli solo per adulti.
- **Animali con un nome** (`AnimalRegistry`), Bianchina che segue Tóni.

### Movimento e corpo (`movimento_e_corpo.md`)
- Navmesh cotta all'avvio, scale con `NavigationLink3D`, porte che si aprono al passaggio, aggiramento tra personaggi, punti personali nei luoghi, rimedi a gradi quando uno è bloccato (`StuckTracker`) fino alla richiesta d'aiuto.
- 13/12/2026 (revisione C3, I10): Gigi non resta più appeso tra lavello e frigo di Rosa (frigo accostato in tutte le cucine), caduta con un tetto, si esce in fila dalle porte; in CI la prova corta `prova_mattina.sh` fallisce per un solo `RESCUE`. Resta da capire: Giulia e Chiara incastrate scappando dopo uno sparo nella prova dell'utente (non riprodotto con `spari=0.1`), Tóni fermo 5 s contro la sua credenza andando a bere di sera.
- **Corpo condiviso** giocatore/NPC (`Character`), omino low-poly animato con decine di animazioni (elenco in `tools/build_character_model.gd`, galleria F6), oggetti di scena per attività, bambini più piccoli, barbe.

### Dialoghi (`dialoghi.md`, il sistema più grande)
- **Finestra di dialogo** compatta, argomenti con tre livelli di sincerità secondo l'intesa, seguiti, sblocchi da conoscenze e oggetti, bugie smascherabili, sospetto, opinioni, voci raccontate e inventate.
- **Voci per abitante** (`LineGrammar` + `VoiceProfile`): caricaturali, ognuno con i suoi tic, Lei/tu coerente, saluti secondo l'ora, battute secondo il ruolo e il luogo (`RoleRules`: lavoro, casa, ospite, fuori).
- **Il mondo nelle battute** (`WorldTalk`): eventi, impegni, ricordi su di te, meteo, notte, armi addosso.
- **Sfida per le cose d'altri** (anche tra abitanti), **Spiegarsi** (`ExplainTalk`), **Chiedi di…**, **Mostra…** (solo oggetti speciali), **tono**, **fine naturale**, **battute al passaggio**, **chiacchiere tra abitanti** che si leggono sopra le teste e si origliano.
- **Risposte scritte senza LLM**: parole chiave + **mini-modello offline** (classificatore lineare in GDScript, addestrato con `tools/frasi/`); decide sempre la simulazione (`ClaimJudge`). Il campo T compare **solo** alle domande precise (sfida, invito o richiesta sì/no, il nome). Minacce, accuse, calma e corteggiamento sono righe dei menu ("Cambia registro…"). Parolacce e insulti pesanti.
- **Conoscenze**: si chiede solo di chi si è conosciuto o sentito nominare; "???" sopra chi non conosci.
- **Nome del giocatore** scelto a ogni presentazione; chi scopre due nomi se ne ricorda e lo dice in giro.
- **Taccuino** (J): voci, persone, indizi, promesse, bugie.
- **Coerenza** con quello che succede: chi dorme dorme, a messa si sussurra, attività dette in prima persona, domande sull'attività in corso, domande già fatte in grigio, voci che non tornano indietro al giocatore come conferma.
- Babbling vocale (sillabe, bus "Voci").
- **Editor dei dialoghi** (scheda «Dialoghi» di Godot, `docs/EDITOR_DIALOGHI.md`, prova del 07/12/2026 solo con Bill): frasi, argomenti e scene in Ink si cambiano senza codice. **Le frasi e gli argomenti di Bill ora sono in `tools/voci/testi/bill.json` e `tools/argomenti/testi/bill.json`**: chi aggiunge frasi a Bill le scrive lì, non nei `.gd`. Gli altri abitanti si portano con `tools/editor_dialoghi/converti.gd` quando l'utente dice che l'editor va bene.

### Percezione e proprietà (`percezione_e_proprieta.md`)
- **Vista** (cono, luce, muri) e **udito** (passi), indicatore visto/nascosto, "sa che sei in casa". "In casa" vuol dire tra i muri (`BuildingZones`), non sotto la gronda.
- **Borseggio** da accovacciati, **furti in casa** notati anche dopo, **case in guardia** dopo un furto, **bussare** e farsi far entrare (24/12/2026: chi è in giardino risponde da fuori senza rientrare, uno di famiglia che apre dice dov'è il padrone, dopo il sì la porta resta aperta finché sei entrato; prova `tests/soak/chi_bussa.gd`), **intrusi**, **cortile** (restarci a lungo fa chiedere e poi mandare via).
- **Reazioni proporzionate** (`Offense.GRADES`): stramberia, bravata, furto, violenza, fatto grave. Etichette: "tipo strambo", teppista, ladro, molestatore. Chi ti vede con la roba d'altri lo dice nel modo giusto; chi è arrabbiato **convince chi ha vicino** secondo la stima; solo i fatti gravi tolgono la parola (aggressivi, terrorizzati o in fuga, secondo il carattere).
- **Botteghe** aperte solo con il padrone al banco.
- **Allarme di paese** (scheda 26, 12/12/2026, primo pezzo G1): per uno sparo in paese o uno colpito dal giocatore ognuno sa quello che ha visto, sentito o saputo da un grido (`sim/alarm/`), sceglie la sua parte dal carattere (scappa, guarda, va a vedere, affronta, corre dall'appuntato), la grida, e chi sente decide a sua volta. L'appuntato viene avvertito sempre. Prova breve `tests/soak/sparo_a_giulia.gd`. Fatto anche G2 (13/12/2026): "sei stato tu?" come dialogo (`AlarmTalk`: negare, confessare, minacciare, non rispondere) e le aggressioni a mani nude denunciate all'appuntato senza mettere in piedi il paese (`Alarm.is_minor`); prove `tools/ci/sparo_a_giulia.sh godot pugno` e `katana`. Dal rapporto delle prove e dalla revisione del 13/12: `ArmedRules.situation_for` (`arma_fuga`, `arma_ostile` al posto di «Al ladro!»), `LawForce.hours_since_violence` dalla memoria dell'appuntato (via il registro globale di `WorldLaw`), voci `allarme_*` per tutti in `tools/voci/altre/`. L'utente ha confermato (13/12): un pugno non terrorizza, e chi lo prende reagisce dal carattere (ricambia, se ne va, denuncia): da fare in G3, con la bestia con un nome uccisa che fa scattare l'allarme. Fatta la prima parte di G3 (13/12/2026): chi affronta lo fa in proporzione (`AlarmRules.confront_mode`, `NpcAlarm._confront`: a distanza da un'arma da fuoco, caccia chi ha menato, va addosso a chi ha una lama), chi prende un pugno denuncia solo se non ricambia e quando ha smesso di scappare (`AlarmRules.holds_warn`), una bestia con un nome ammazzata apre un'emergenza e qualcuno corre dall'appuntato (`Alarm.KIND_ANIMAL`). Fatta anche la seconda parte (13/12/2026): il messaggero si ferma con E una volta (minacciarlo o lasciarlo andare, `AlarmTalk.stoppable`), l'appuntato raccoglie le versioni di chi ha vicino (`AlarmBook._collect`), chi dorme vicino a uno sparo si sveglia (`NpcMind.wake`). Fatto il primo pezzo del dopo (13/12/2026): chi ha saputo resta in guardia per 24–72 ore (`AlarmBook.guard`: porta a chiave, riflessi tesi). Le risse tra abitanti aspettano la scelta dell'utente (scheda in chat: oggi gli abitanti non si picchiano tra loro, il dramma lo porta il giocatore). **Regole dell'utente del 13/12/2026 (ferme)**: con un sospettato la ricerca dell'appuntato parte subito, interrompe la routine, anche di notte; l'arresto solo faccia a faccia, mai attraverso porte o muri; a una porta chiusa si bussa, si chiama, e la sfonda solo chi ha l'attrezzo adatto (fatto: `BreakIn`, `NpcLaw`, prova `tools/ci/porta_sfondata.sh`). L'utente trova il modo di discolparsi "troppo elementare": proposta più ricca (alibi, prove, testimoni, contraddizioni) fatta in chat, **non costruirla prima della sua risposta**.

### Oggetti ed economia (`oggetti_ed_economia.md`)
- Inventario a caselle e peso, mani principale e secondaria, zaino, barra rapida, ispezione 3D. Oggetti come istanze uniche con padrone e storia, mossi solo da `Inventory.transfer()`.
- **Pile e misure** (05/12/2026): ogni tipo ha il volume in litri (`ItemDefinition.volume`, dai generatori); `ItemSize` dice quanti per casella (1/2/4/8, decisione dell'utente: "seguire il volume cubico", mela 8) e la classe tasca / ingombrante / fisso. Mano sinistra alla Minecraft (casellina a sinistra della barra, F scambia), torcia. L'utente rivedrà a occhio le taglie: sono valori di prima mano, si cambiano in `ItemSize` (`CELL_LITRES`, soglie). Restano da convertire in oggetti veri le altre cose piccole disegnate dentro i modelli delle case (statuine e coltellino sul banco di Ernesto, attrezzi della cantina, sacchi): vanno fatte come il ceppo, `punti["oggetti"]` in `genera_case.py`.
- **Tre tipi di oggetti**: unici (padrone evidente), anonimi (patata, munizioni), riconoscibili (dipende da quanto il padrone ci tiene).
- **Afferrare** (E tenuto) e **lanciare**, **ingombranti** (sedie, casse, damigiane) solo spostabili; portare via roba d'altri diventa furto solo se non la rimetti a posto entro un'ora.
- **Chiavi** in due copie per casa, porte e contenitori chiusi, scasso e forzatura rumorosi.
- **Debiti e prestiti** (06/12, primo passo della 0.11): `DebtBook` in `WorldState.debts`, regole in `DebtRules`, dati in `data/economia/quaderni.tres`. Conto sul quaderno (Pina, Rosa) e prestiti tra chiunque, con confidenza e limiti; scadenza, solleciti, credito perso, ricordo `left_unpaid` che gira; chi salda, chi no (Bill mai); eredità; debiti di partenza.
- **Economia**: euro interi in `AgentState.money` (`Money.pay()` unica porta), listino `data/economia/prezzi.tres`, stima del valore secondo bisogni, obiettivi, carattere e rapporti; comprare, vendere, contrattare, barattare (righe nei menu); osteria e spesa costano, mestieri e lavoretti rendono, paghe alzate; ognuno compra solo quello che gli serve.

### Combattimento (`combattimento.md`)
- Rissa a pugni, zone del corpo, **a terra** invece che morti con i pugni; dieci armi (lame, pistola, fucili, AK, cecchino, razzo, granate) con mira, raffica, cannocchiale, esplosioni, particelle a pixel; spari sentiti dal paese; **parata e fiato**.
- **Morte permanente con soccorso**: moribondo per qualche ora, si salva se soccorso; arma da fuoco alla testa uccide subito. Lutto, piani cancellati. Abitanti che tirano fuori la loro arma bianca (Ernesto accetta, Ottavio coltello).
- **Bambini non feribili**: il colpo si vede, il bambino scappa dal genitore, il paese lo sa come aggressione grave.
- **Ferite per zona, zoppia e morti realistiche** (13/12/2026, PR #288, richiesta dell'utente): testa, busto, braccia e gambe con graffio, ferita, grave (`Wounds`); una gamba ferita fa zoppicare, una grave o tutte e due fanno strisciare a terra vivi e chiedere aiuto (primo soccorso di un abitante o del giocatore con E); un braccio ferito molla l'arma; **regola dell'utente: alla testa si sviene solo con un colpo caricato**, un colpo normale stordisce, lo sparo alla testa uccide. Reazioni ai colpi per zona, crollo a terra, agonia del moribondo, attimo della morte (testa all'indietro, in ginocchio, gamba che cede) prima del fantoccio con la spinta nel punto colpito. Seconda parte (22/12/2026, richiesta dell'utente): sangue che si perde col tempo, bende e stecca in casa del giocatore e nell'armadietto del medico, il giocatore a terra soccorso dagli abitanti. **Resta**: bende e stecca usate dagli abitanti su altri, venderle anche dalla Pina, un tasto per chiamare aiuto.
- **Modalità Survival e Highlander** (24/12/2026, richiesta dell'utente): si scelgono in Esc, Gameplay; di base Highlander. Highlander = com'era, con più resistenza agli spari e senza morire di fame o sete. Survival = solo per il giocatore: braccio ferito fuori uso, gamba ferita lentissima, tutte e due quasi fermo, sparo in testa mortale, busto secondo arma e punto, sangue da fermare in pochi minuti, fame e sete che uccidono in qualche giorno e rallentano da basse. **Scelta nostra, da confermare**: in Survival la morte non ha risveglio, si carica una partita. I numeri sono in `SurvivalRules`, l'utente li ritocca provando.
- **Un morto in paese**: chi lo trova grida e corre ad avvertire l'autorità (appuntato, o il sindaco se l'appuntato non c'è), facendo il nome del colpevole se l'ha visto.
- **Zombie** nella zona lontana, duri contro le armi da fuoco; ogni tanto uno scende in paese di notte (porte chiuse, fughe, chiacchiere).
- **Arena degli zombie a ondate** (06/12, prima parte della 0.10; al suo posto il 22/12, H8 della scheda 20): regole in `WaveRules` (ondate che crescono, corridori e bruti, pausa, premio, primati salvati). Sulla mappa è nella cava a nord, sul lato ovest della strada, con la vecchia armeria un centinaio di metri prima; zona degli zombie e scorridore oltre la cava. Posizioni in `tools/modelli/terreno.py` (`ARMERIA`, `ARENA`): l'utente rifarà la mappa, per spostarle si cambiano lì e si rigenera (vedi `docs/sistemi/combattimento.md`). Scena di prova `world/arena_zombie.tscn` (F6) ancora lì.
- **Il Lungo**: creatura horror originale (quasi tre metri, teschio da cervo, pelle non sua sulle spalle, occhi chiari), di notte nel bosco fitto ti segue, ricompare alle spalle, sparisce se lo fissi, imita le voci di chi conosci, una notte si fa trovare davanti e strilla. Non attacca. Gli abitanti ti avvertono e ti leggono in faccia se l'hai visto. Di base è spento e si accende dal menu di pausa (Esc, "Creatura horror"; spento di base per decisione dell'utente del 05/12/2026 sera; richiesta dell'utente del 05/12/2026 per un'amica a cui non piace l'horror): la scelta vale per tutte le partite.

### Legge (`legge.md`, scheda 15)
- L'appuntato sa solo quello che sa la sua mente (visto o sentito con affidabilità ≥ 0,55; i sospetti non contano; la legittima difesa non si punisce).
- Multe per bravate (10 €), furti (25 €), bestie ferite o uccise (40/80 €); **cella** per chi fa del male a una persona (3–72 ore, doppio se la vittima è un bambino, niente cauzione per i casi gravissimi).
- Inseguimento (ti trova solo se ti vede), cauzione 15 €/ora, evasione con lo scasso (è un reato), far uscire un altro.
- **Cella vivibile** (13/12/2026, richiesta dell'utente): si dorme sulla branda, si incidono le tacche sul muro (un'ora a tacca), e la finestrella accanto alla branda ha le sbarre da forzare a strattoni (rumore; l'appuntato sveglio in caserma se ne accorge) per evadere: evasione + sbarre rotte, il paese ne parla, l'appuntato le rimette a posto al prossimo arresto. Idee per dopo, se l'utente le vuole: un abitante in cella che fa lo stesso, scavare con un cucchiaio, battute d'appuntato scritte nella sua voce per `legge_sbarre`.
- **Ordinanze del sindaco** (scheda 17): patentino per i funghi (si fa in municipio dal sindaco, 30 €, un anno; senza, multa 40 €), divieto di pipì per strada (20 €), divieto di girare armati in paese (arma in mano o pistola alla cintura, 50 €). Valgono nell'abitato (50 m dalla fontana), il patentino ovunque. Il sindaco le spiega, finiscono nel taccuino, l'appuntato multa e dice quale ordinanza.
- **La pistola dell'appuntato**: a chi ha una pistola in mano la punta e avverte senza sparare; a chi ha appena colpito o sparato in paese e tiene un'arma in mano spara dopo l'avvertimento. Rinfodera quando l'arma è giù. I colpi in servizio non tolgono stima.

### La casa della zia (`casa_della_zia.md`, scheda 21)
- **Primo passo (C1, 06/12)**: dieci lavori in cinque parti (tetto, finestre, stufa, letto, acqua) come dati in `data/casa/` (da `tools/build_renovation.gd`); materiali che si posano un pezzo alla volta e si consumano, attrezzi addosso, ore di lavoro, lavori che da soli non si finiscono; l'aiuto di un abitante è un favore con un obiettivo "dare una mano" a casa del giocatore; riparo, tepore, riposo e acqua calcolati; stato salvato (sezione `casa`) e riga in F3.
- **Materiali (C2, 06/12)**: i 14 materiali sono oggetti veri con prezzo, ma non sono ancora in nessun posto del paese.
- **Si gioca a metà**: il cantiere (cavalletto in casa, E), la domanda d'aiuto nel dialogo e la pagina Casa del taccuino ci sono (C3); dal 22/12 anche i materiali sono in giro per il paese e gli attrezzi in casa (C2b); dal 28/12 ogni lavoro finito si vede e fa vivere meglio (C4).

### Missioni (`missioni.md`, 12/12/2026)
- Menu con **M**; missioni come dati (`data/missioni/`, da `tools/build_quests.gd`), proposte nel dialogo da chi le dà quando l'affetto per il giocatore arriva alla soglia, passi fatti/da fare, consegna e ricompensa, stato salvato (sezione `missioni`).
- **I porcini di Tóni** (affetto +5), a consegna: guida ai funghi nella biblioteca del municipio (senza, i funghi sono "Fungo sconosciuto"), patentino facoltativo, tre porcini veri di qualunque tipo, ricompensa una toma intera.
- **Cinque missioni sui segreti, con più finali** (28/12/2026, l'utente: "quattro o cinque, legate ai segreti del paese, con scelte che pesano e più modi di finirle"): la posta di Tóni (O2), la lettera della maestra (Ch1), le carte del giovedì (Et3, G2), il ditale d'argento (Mi1), "Troppo pulita" dell'appuntato (la miniera). Si chiudono dicendo la cosa a persone diverse o per come finisce una scena scritta a mano; conseguenze dalle porte delle scene (`WorldQuests`). Tabella e regole in `docs/sistemi/missioni.md`. Premi, soglie e numeri sono scelte mie, da ritoccare quando l'utente le prova. Inizio e fine del gioco: "non ancora" (utente, 28/12), quindi nessuna missione ne dipende.
- Mancano: le voci per abitante delle battute delle missioni (ora ognuna ha la battuta scritta nella missione, già nella sua parlata), righe spente con il motivo come nelle scene, una missione che usi il laboratorio come posto (aspetta la mappa nuova).

### Sostanze (scheda 16)
- **Grappa** (oltre una soglia la visuale si rovescia), vino, **sigarette**, **pipa e trinciato**, **canapa** (velocità ×0,5 e schermo verde), **cocaina** (×2), **metanfetamina** (×3, perde salute, parole storpiate). Chi ti vede ubriaco o fatto se ne accorge.
- **Dipendenza**, voglia e astinenza; **"Offri…"** nel dialogo (offrire droga costa stima ai morali); abitanti che esagerano. Abitudini di Ernesto, Ottavio, Giulia, Tóni, appuntato.

### Natura e animali (`animali.md`)
- 26 funghi piemontesi + castagne, mirtilli, fragoline, fiori d'alta quota, che nascono per mese, quota, albero ospite, torrente, pascolo; nome "Nome scientifico - nome comune"; porcino nero rarissimo; tartufo solo col maiale di Ernesto. Effetti se mangiati (avvelenamenti).
- Animali con cervello semplice (gatto, cane, maiale, mucche, capre, pecore, cavallo, cinghiali, lepri), **carezze**, **uccelli** che cantano dagli alberi veri e si alzano quando ti avvicini.
- Decisione dell'utente (07/12/2026): dei modelli gratuiti di Kenney e Quaternius si prendono **solo i 4 animali di Quaternius** (mucca, maiale, pecora, cavallo, con animazioni); il resto (alberi, attrezzi, mobili, personaggi, Kenney) è bocciato. Foto del confronto in `asset-cc0/` dei file del progetto.

### Mondo, interfaccia, strumenti
- Giorno/notte, meteo deterministico (sereno, nebbia, notti blu), lampioni, vetri accesi di notte, porte e stufe con stato salvato.
- HUD (barra rapida, salute, fiato, avvisi, ora), bisogni, **"Il paese adesso"** come prima colonna del Tab (`ui/village_panel.gd`: cosa fa ognuno, umore, cosa pensa di te; il giocatore l'ha voluto lì e non sempre a schermo, 05/12/2026), bacheche leggibili in piazza e al municipio (`NoticeBoard`), cursore audio **Animali** (parte basso), mirino che si apre con la dispersione, taccuino, inventario, menu di pausa, impostazioni F10, **F3 debug** (strumento di design: ogni sistema nuovo ci si fa vedere).
- **Salvataggio**: `SaveSystem` con sezioni registrate (`orologio` 10, `lungo` 22, `mondo` 20, `agenti` 30, `contenitori` 40, `mobili` 45, `menti` 50, `legge` 55, `ordinanze` 56, `regista` 60, `corpi` 90, `oggetti_a_terra` 95); casella manuale + automatica ogni 6 ore; un salvataggio della 0.6 si carica nella 0.7.
- **Audio** cartoon: tutti CC0 registrati (`tools/audio/importa_cc0.py`), tranne lo sparo della doppietta, generato di proposito (`genera_suoni.py`). Mai rumori continui di vento o acqua in sottofondo (utente, 12/12/2026).
- **Modelli** tutti generati da Python (`tools/modelli/`, un'unica `palette.png`).

---

## 8. Cosa funziona e cosa no

### Funziona (verificato)
- **1021 test unitari** su `main` (#160; controllo di avvio, giro del giocatore e reazioni umane verdi in locale il 04/12). In CI con Godot 4.7.2: test, controllo di avvio (tratta gli avvisi GDScript come errori), prova lunga di movimento, giro del giocatore, prova di salvataggio, reazioni umane, case dalla posizione, zone raggiungibili (47 posti), legge in paese.
- Ultimo "mega controllo" notturno su `main` `7ede8c7` (notte del 3/12, dopo #146–#157): tutto pulito, prova di 72 ore compresa (solo Tóni ha saltato una "toma alla Pina" ed Ettore una passeggiata).
- Prestazioni: 0,15 ms per tick con 16 menti, circa 2 ms al secondo, tick più lungo 2,5–4 ms (13/12/2026); `costo_dei_tick` in CI con un limite relativo alla macchina.
- Prestazioni del corpo (12/12/2026): con tutto il paese in panico il fotogramma in headless era 26 ms contro 19 da calmo; dopo la correzione 16 contro 14 (`tests/soak/panico_in_piazza.gd`, regole in `docs/sistemi/movimento_e_corpo.md` "Prestazioni del corpo"). Prossimo passo possibile, non fatto: fisica a 30 passi al secondo con l'interpolazione di Godot, se sul PC dell'utente resta lento.
- Salvataggi vecchi: la 0.6 si carica nella 0.7 (matrimoni, rapporti con i nuovi, id degli oggetti rinumerati).

### Non funziona o manca (dai documenti, dalle revisioni e dal codice)
**Debito tecnico aperto in `docs/ARCHITETTURA.md`** (D1–D10 e D11, D12, S-b, S-d sono tutti chiusi):
- **S-a**: gli oggetti per terra esistono solo come nodi `Pickup`; il salvataggio li raccoglie dalla scena ma la simulazione non sa dove sono. Serve `WorldState.world_items` prima di NPC che cercano oggetti.

**Note aperte delle revisioni** (da verificare, non bloccanti):
- **Bill di notte** (24/12/2026): ogni tanto uno zombie lo terrorizza mentre va alla piazzetta a sciacquarsi. Il corpo corre a casa, giusto, ma la mente resta su "sciacquarsi" per un'ora e mezza. Ipotesi non verificata: il bisogno urgente la fa riscegliere anche nel terrore (`NpcMind._interrupt_for_urgent_need`). La prova lunga del movimento non lo conta più come viaggio perso.
- **Luci della notte** (24/12/2026): all'osteria di notte i triangoli da disegnare passano da 2,2 a 4,2 milioni, mai provato sulla scheda dell'utente (GTX 1050 Ti). Se va a scatti si parte da `world/luci_stanze.gd` (distanza della luce, ombre).
- Edifici `pubblico` (municipio, caserma, ambulatorio): entrarci alle 3 di notte non conta come intrusione; andrebbero gli orari di apertura come per le botteghe (`perception_rules.gd`).
- Piccole della legge: `legge_rilascio` e `legge_evaso` si sentono anche se l'appuntato dorme di sopra; la cauzione mostra due avvisi; un NPC arrestato da seduto tiene il posto prenotato; `confront()` non ricontrolla che il colpevole sia vivo.
- `test_village_social.gd` è fragile rispetto al seme casuale (spostato al seme 4); il ritmo del regista con 14 abitanti a volte supera "un evento ogni due o tre giorni". Il 04/12 dare a Tóni l'azione "pipì dietro il recinto" lo faceva fallire con i semi 4 e 5 (Rosa che a tre settimane vuole ancora sparlare di Ottavio): l'azione è stata tolta. Con Bill (15° abitante, 05/12) il seme resta il 4 (passano il 4 e il 9, non il 6 e il 10: a Rosa resta la voglia di sparlare di Ottavio, oppure la tensione rientra di poco meno della metà). Bill che chiacchierava in piazza e all'osteria faceva da megafono alle voci e il torto non si ricuciva più con nessun seme: per questo le sue azioni `bighellonare` e `osteria` non sono chiacchiere (solo `elemosina` lo è). La prova resta fragile: da rendere robusta (media su più semi) nel prossimo controllo notturno. Con la miniera di notte di Ernesto (05/12 sera) il seme è passato al 9 (il 4 non passa più: a Rosa resta un conto aperto con Ottavio per un torto nuovo e piccolo); con 5, 6, 10 e 11 falliscono anche le prove sul ritmo del regista, come prima.
- `NpcMind.choose_action` rifà a mano il controllo della porta chiusa che c'è già in `_is_shut_out_for()`.
- Punti deboli delle prove lunghe: il letto di Giulia (8.1, -12.5), Don Livio verso `casa_giulia` a 48 h; 5 giocatori di carte per 4 postazioni il giovedì; Ernesto e Ines condividono il catino alle 6:45.
- `FeelParams` in `sim/` fa I/O con `ConfigFile`; `told_off` può far nascere faide (attesa 5 giorni).
- La sonda del giocatore non prova mai le righe `GIVE_ITEM`, `COLLECT_FAVOUR`, `PROMISE_YES/NO`.
- `character.gd` è oltre 500 righe (delegatori di parata e fiato da spostare in un aiutante).

**Sistemi rimasti a metà (stub o TODO nel codice):**
- **Deformazione delle voci**: fatta il 05/12 (S7 della scheda 18, `sim/rumor_distortion.gd`): peso, posto e colpevole. Manca la versione annacquata dei segreti (arriva con i dati dei segreti). Protezione dei propri segreti nelle chiacchiere (`rumor_exchange.gd`).
- **Segreti**: dal 05/12 (S1 della scheda 18) i segreti stanno in `tools/segreti/<abitante>.gd` → `data/segreti/`, il giocatore li scopre a gradi dagli indizi (`SecretRules.level`) e l'esposizione si calcola dalle menti (`docs/sistemi/segreti.md`). I quindici di oggi sono bozze. Fatti anche gli indizi nel mondo (S3: oggetti, posti, voci, testimonianze, pagina "Segreti" del taccuino). **Dal 13/12 (regola dell'utente) gli indizi non si scoprono passando vicino**: ognuno è un oggetto vero (`ClueSpot` + `ClueShapes`, 46 forme) da guardare col mirino ed esaminare con E, che apre la pagina dell'indizio; quelli nei mobili si tirano fuori aprendo il mobile. Dal 15/12 dentro casa ognuno si cerca da solo il mobile più vicino (bancone, scrivania, comò, scaffale: `ClueSpot.search`), le cose da terra restano a terra. Fatte le attività nascoste (S4: impegni nascosti, prudenza, copertura, vederlo fare, chiacchiere riservate; nessun abitante ne ha ancora una: la miniera di notte la scrive il thread dei dati). Fatte le leve nel dialogo (S5, 06/12: "Quello che so…" con metterglielo davanti, promessa del silenzio, ricatto; `SecretTalk`). Fatta la prima parte delle conseguenze (S6a, 06/12, `SecretAftermath`: la promessa rotta arriva al padrone; a segreto pubblico sollievo, vergogna, smette, rompe la coppia). Fatti anche (S6b, 06/12) la denuncia all'appuntato e il pensiero del padrone, che sospende l'attività nascosta. Mancano: il resto di S6 (evitare chi sa (le prove che spariscono sono fatte dal 06/12), venire incontro al giocatore per sondarlo (l'offerta di soldi per il silenzio c'è dal 06/12, quando gli parli); `gelosia` e `nega_per_sempre` fatte il 06/12; `rimedia` e `scena` (solo l'avviso al regista) fatte il 06/12; `perde_posto` deciso dall'utente il 06/12 e fatto: **chi viene scoperto tiene il posto ma è screditato** (stima e fiducia giù presso tutti), niente sostituti e niente posti vuoti; le voci `gelosia`, `perde_posto`, `rimedia`, `nega_per_sempre`, `scena`, il regista che legge l'esposizione), le battute per abitante delle leve, segreti dinamici (S8). Compressione dei ricordi solo stub.
- **Percezione**: gli NPC non percepiscono altri NPC, oggetti e corpi in generale (solo il giocatore, più i casi speciali: furti, morti); `perception.saw/heard` non va ancora in `RumorBus`.
- **Soglia della parte privata** (06/12, PR #199): chi sale verso la casa sopra negozio, caserma, comune o ambulatorio viene fermato da chi ci abita con il dialogo "Dove vai?" (`ThresholdRules`, `ThresholdTalk`). Decisione dell'utente: con gli edifici nuovi ogni bottega avrà una porta verso la parte privata (scritto nella scheda 20).
- **Allerta e stanze** (scheda 20, 05/12): le regole pure ci sono (`RoomInfo`, `RoomMap`, `RoomRules`, `RoomWatch`, `Alertness`, `WorldItems`, con i test) ; **le stanze sono collegate dal 22/12** (H2: `WorldState.rooms`, `Character.current_room`, avvertimenti a gradini), allerta e oggetti per terra no. **H1 fatta il 22/12**: le sei case sono di circa 8×9,5 m con tramezzi, porte interne, bagno con la porta, camera di Michele; latrine con quattro pareti e porta; `data/terreno/stanze.json` (96 stanze) scritto da `genera_paese.py` con `tools/modelli/stanze_paese.py`. Divisione col thread della grafica delle case: le piante e le misure sono di questo lavoro (kit: `House.vani`, `House.aperture`, `House.dopo_build`), l'aspetto è loro. Il **municipio** è 16×12 m con le stanze secondo l'uso (richiesta dell'utente, 22/12: "molto più grosso", e tutti gli edifici "con diverse stanze in base all'uso"), tra chiesa e canonica. **Fatte lo stesso giorno le stanze di tutti gli altri edifici** (negozio, caserma, ambulatorio, maestra, osteria, sacrestia, casera) e l'arredo delle stanze di dietro. H8 (arena a nord) è passata al thread dell'arena. **H3 fatto il 24/12** (PR #353): il dialogo "cosa ci fai qui?" nelle stanze e nel cortile. Restano H4–H7, di H9 le luci nelle stanze e le serrature delle parti private, H10.
- **Lancio che fa male e fa rumore** (scheda 3, L1), portare a due mani, trascinare corpi; NPC che spostano mobili; sedie dentro le case ancora parte del modello.
- **NPC con armi da fuoco** (oltre all'appuntato, che dal 04/12 ha la pistola), assenza notata, cure e bende (oltre al lettino del medico), mettere oggetti nelle tasche altrui, mano secondaria (lanterna).
- **Natura non salvata**; stato dei cervelli degli animali non salvato (voluto per carezze e calma).
- **Debiti e prestiti**: dal 06/12 c'è il sistema tra abitanti (registro, quaderni di Pina e Rosa, solleciti, credito perso, voci, salvataggio, F3). **Mancano le righe del dialogo per il giocatore** ("Segna sul conto", "Mi presti…", saldare, sollecitare, condonare), le battute per abitante e la pagina "Conti" del taccuino: seconda PR, dopo S6 dei segreti e la divisione delle voci. Le regole per il giocatore sono già in `DebtRules` e provate. La dispensa dell'osteria non si rifornisce.
- **Bianchina che sparisce** e Tóni che la cerca (TODO 0.7); amici che aiutano Ottavio a cercare Ginevra.
- Mini-modello delle frasi da riaddestrare con le mosse del commercio (oggi solo parole chiave).
- Regali veri, storylet "La confessione" e "L'offerta": aspettano la lore.
- Lo stile è ancora "sereno e luminoso" più che misterioso (poca nebbia: `docs/STILE.md`).
- Finale a cartolina, stagioni, neve: non iniziati.

---

## 9. Decisioni prese dall'utente (da rispettare)

### Direzione
- **La vita degli NPC è la priorità.** Scaletta: 1) routine solida → 2) obiettivi → 3) ricordi → opinioni → 4) intenzioni sociali → 5) regista → 6) LLM solo come "voce". **1–5 fatti. Al 6 l'utente ha detto sì il 05/12/2026**: LLM **locale, gratuito, senza internet**, solo come voce (versione 0.12 del piano, dopo una prova sul suo PC). Niente servizi a pagamento.
- **Niente è vietato, tutto ha conseguenze proporzionate.** Nessuna azione del giocatore verso bambini o adulti viene bloccata; ogni azione ha conseguenze (scandalo, ricordi, opinioni, l'appuntato). I bambini restano non feribili. Un fatto nuovo che il paese giudica prende un grado in `Offense.GRADES`, non una reazione scritta a mano. Gli abitanti danno **sempre un'occasione di spiegarsi**; rifiutano di parlare solo per fatti gravi o ripetuti (uccidere una persona o un animale).
- Offrire cocaina abbassa la stima dei morali (Giulia). Chi trova un morto corre dal carabiniere, a meno che sappia che è già stato avvertito.
- **Il dopo l'emergenza (13/12/2026)**: l'utente ha scelto "il dopo" tra le tre strade (il dopo / risse tra abitanti / fermarsi). Fatto: guardia, chiacchiere sul fatto, racconto al giocatore, meno uscite col buio (`AlarmAftermath`). Le risse tra abitanti NON sono state scelte: non farle senza che lo chieda. Mancano le voci per abitante di `dopo_non_si_sa`, `tra_allarme`, `tra_allarme_risposta` (lavoro sui dialoghi).
- **L'appuntato e le denunce (13/12/2026, dalla prova di gioco)**: l'utente vuole almeno una conversazione con l'appuntato prima di finire in cella (fatto: `LawTalk`, accettare / spiegarsi / rifiutarsi); chi vede un torto lo deve denunciare presto (fatto per le bestie ferite, che prima giravano solo con le chiacchiere); un ricordo sentito deve dire quando è stato sentito (`Memory.learned_time`). Da fare se l'utente lo chiede: il colloquio anche quando l'appuntato arresta un abitante, e una risposta "pago subito" con lo sconto.
- **Interrogatorio (13/12/2026, approvato dall'utente con due aggiunte)**: l'utente trovava "troppo elementare" il modo di discolparsi. Fatto: difese verificate sui fatti (`Defense`, `Sightings`), verifica della versione, bugie punite di più, interrogatorio in cella se fai resistenza ("più esaustivo e professionale" quello dell'appuntato), e gli abitanti coraggiosi che ti colgono sul fatto quando l'appuntato non è disponibile ti interrogano prima di decidere se menarti, scappare o chiamarlo. Resta: conseguenze per chi ti copre, bustarella rifiutata come reato, colpevoli che non sono il giocatore, prova in scena per l'interrogatorio degli abitanti. Vedi `docs/sistemi/legge.md`.
- **Emergenze (12/12/2026)**: chi vede sparare scappa terrorizzato; se nessuno vede ma si sente lo sparo la gente viene a vedere e chiede spiegazioni al giocatore (conta se ha il fucile in mano); chi è in allarme decide secondo il carattere e in ogni caso grida e allerta chi lo sente; si scambiano le informazioni e decidono da soli; **qualcuno deve sempre avvertire il carabiniere**. Vale anche per i fatti meno gravi (una katana e un ferito: lo affrontano a pugni, l'appuntato lo arresta). Gli abitanti devono avere sensi sviluppati, e nel registro si deve vedere cosa vede e sente ognuno e cosa si passano.
- **Giocatore e NPC fanno le stesse cose**: stessi bisogni, inventario, azioni fisiche (R2, R3).
- Il ruolo del giocatore (osservatore, membro, destabilizzante) emerge dalle scelte.

### Mondo e stile
- **Ogni oggetto in gioco è raccoglibile** (22/12/2026, "MOLTO IMPORTANTE"): niente cose sciolte disegnate nei modelli, solo `Pickup` veri (`docs/sistemi/oggetti_ed_economia.md`). Le case con le piante nuove sono fatte, e anche quadri, specchi, gerani in vaso, ciocchi delle cataste, botti, balle di fieno e bicicletta. Restano fissi i mobili grandi, le fioriere della piazza e le piante radicate.
- Modelli **generati da codice**, case **visitabili dentro**, ogni casa con 1–2 ingressi alternativi, si bussa alle porte.
- Terreno: valle a terrazze fatta a mano e migliorata in codice, facce piatte. **Terrain3D rifiutato**: non riproporlo.
- Meteo: sole, nebbia, notti blu. Flora per quota e distanza dal torrente.
- Suoni: **stile cartoon, solo CC0** (Kenney per primo). Oculus Audio Pack è CC BY 4.0: chiedere prima.
- **Niente rifiniture premature** (es. luci di riempimento negli interni) che i tanti aggiornamenti in arrivo rovinerebbero.
- **Rinviato al rifacimento delle case**: la latrina deve avere muri e porta.
- Armeria: capanno abbandonato con armi gratis, per sempre.
- **Bussare** (24/12/2026): chi è in giardino non rientra in casa per aprire, dice "sono qua fuori" e viene incontro; oppure apre chi è in casa (moglie, figlio) e dice dov'è il padrone ("papà è in giardino"). Dopo il sì a "Posso entrare?" la porta deve restare aperta il tempo di entrare, senza dover bussare di nuovo. Le battute proprie (`porta_fuori`, `porta_apro`, `porta_altro_*`) stanno in `tools/voci/reazioni/`; manca solo Bill, che ha i testi nell'editor dei dialoghi.

### Bill AI (13/12/2026)
- Esperimento voluto dall'utente: **Bill guidato da Claude Haiku** (scelte, posti, con chi parla, cosa racconta, domande e risposte). Va bene anche non al 100%: conta che le decisioni le prenda l'IA, che le battute le scriva lei o le scelga tra quelle tipiche di Bill, e che veda tutto quello che sa il Bill normale. Interruttore nel menu Esc → Gameplay. Guida `docs/BILL_AI.md`. Non ancora provato con una chiave vera: aspetta la prima prova dell'utente. Gli altri abitanti non si toccano.

### Dialoghi
- Personaggi **diversi e caricaturali**, ognuno col suo modo di parlare; reagiscono alle armi.
- Strumenti esterni per i dialoghi (Dialogic e simili) **rifiutati**.
- Il giocatore parte senza conoscere nessuno; si chiede solo di chi si conosce o si è sentito nominare.
- Frasi scritte **senza LLM**: classificatore offline, decide la simulazione. Il campo T solo alle domande precise.
- **Alcune righe del dialogo compaiono solo con abbastanza confidenza, ed è una progressione** (06/12/2026). Per i debiti: prima "Segna sul conto" (stima 8), poi "Mi presti…" (stima 25): `DebtRules.unlocked()`.
- La sfida per le cose d'altri vale per **ogni** oggetto con padrone diverso da chi lo porta, anche tra NPC. "Mostra…" solo per pochi oggetti speciali. Le scuse possono fallire.

### Personaggi
- Morte degli NPC **permanente, con soccorso**.
- Michele: mistero mai spiegato. Ines 33 anni, Ernesto 74. Padre di Nino = Gigi. Pina 44. Bruno solo nel design.
- Gelosie vere tra sposati, secondo il carattere (Ernesto geloso), anche quando il giocatore corteggia uno sposato.
- **Detestarsi** (22/12/2026): alcuni abitanti si detestano davvero, sia di nascosto sia apertamente (`Loathing`, vedi `rapporti.md`; le coppie le ha scelte Claude dalla bibbia dei personaggi, si possono cambiare). I ricordi di partenza degli abitanti sono **rimandati**: servirebbero solo a dare colore ai dialoghi.
- Paghe alzate (le famiglie restavano al verde).
- Il tossico si chiama **Bill** (04/12).
- **Ordinanze** (04/12): a funghi si va sempre, ma prima si fa il **patentino** in municipio pagando **30 €**; fare pipì per strada si può ed è contro un'ordinanza; girare armati è contro un'ordinanza; **il carabiniere ha un'arma e la usa se necessario**. Scelte prese da Claude (non dell'utente, si possono cambiare): multe 40/20/50 €, patentino valido un anno, abitato = 50 m dalla fontana, pistola puntata senza sparare a chi ha solo un'arma in mano, sparo solo dopo violenza recente e avvertimento.
- Droghe (02/12): miscuglio di sostanze "di paese" e droghe reali (niente sostanza inventata della miniera); sì a dipendenza, offrire agli NPC, NPC che esagerano. I bambini restano fuori da tutto.

### Segreti (05/12/2026)
- **Lista dei 45 segreti e storia della miniera approvate** in `docs/storia/segreti.md`: fonte unica della storia. Don Livio può innamorarsi (della Pina); Ottavio diventa il portalettere e l'unico pastore è Tóni; segreti scuri e svolte (Bill figlio del sindaco, Don Livio gemello) approvati.

### Direzione fino alla 1.0 (05/12/2026, dettagli in `docs/PIANO_1_0.md`)
- Sandbox libero **e** segreti da scoprire. Il gioco **non finisce** se il giocatore non parte con la corriera (cartolina finale); **game over** se muore o prende l'ergastolo. Storia dosata su 25–30 ore. Rigiocabilità: non ora.
- **Dialoghi "quasi alla Baldur's Gate 3"**: tantissime battute coerenti e reattive, più scene scritte a mano con scelte che pesano. Niente regia della camera, niente prove a dadi, niente voci recitate. **Percentuale di riuscita** a destra della riga quando il giocatore inganna, intimidisce o convince.
- Dopo NPC e dialoghi viene **"cose da fare"** (tanti oggetti e attività, la casa della zia come sistema, senza la sua storia); poi atmosfera e rifinitura.
- **Mappa intermedia** (case più grandi, stanze) nel piano; la **mappa definitiva** quando l'utente ha le foto, dopo la 1.0.
- **Armeria e zombie a nord**, lontano lungo il sentiero, con un'**arena infossata per le ondate a turni**; ogni tanto uno zombie scende ancora in paese. Armi e creature non si ampliano oltre. Le armi restano gratis.
- **Fermi a quindici abitanti**; valutare i doppioni e coprire le figure mancanti cambiando personaggi esistenti.
- Rimandati a dopo la 1.0: neve e stagioni, più salvataggi, inglese, gamepad, abitanti con armi da fuoco.
- Il gioco **verrà pubblicato** (gratis o a pagamento: da decidere). Solo materiale libero. **Niente censura adesso**: smussature per i negozi solo alla fine.
- La 1.0 **tra qualche settimana**. **Ritmo e crediti: chiederlo all'utente a ogni sessione** (medio = due o tre thread). **Versioni da provare: solo quando le chiede lui.**

### Domande ancora senza risposta (non bloccano)
- Scheda 18 (segreti e leve, 05/12), tre domande in fondo alla scheda: la percentuale su tutte le righe dove si convince o solo su inganno, minaccia e segreti; se un ricattato con fegato può aggredire; se i bambini possono lasciarsi scappare i segreti dei grandi. Si procede con le proposte della scheda.
- Armi viste solo in mano o anche nella barra rapida.
- Scheda 20 (case e stanze, 05/12), quattro domande in fondo alla scheda. Si procede con le proposte.
- Gratis o a pagamento, e dove pubblicare.
- **Candele (24/12/2026)**: si accendono (L) solo con una fiamma: accendino, fiammiferi, pietra focaia o un'altra fiamma accesa in mano; la torcia elettrica no. Regole in `docs/sistemi/oggetti_ed_economia.md`, "Accendere una fiamma".

---

## 10. Cosa resta da fare

**Vita degli abitanti (28/12/2026, thread "Controllare la vita degli abitanti").** L'utente ha chiesto un controllo di tutta l'attività degli abitanti ("azioni coerenti e sensate, da simulatore di vita realistica"), poi di correggere tutto: gravi, medi e piccoli. Rapporto leggibile: https://claude.ai/artifact/Se9AmHK2x58chdH37uvxpY. Fatto nella PR #369 (regole in `docs/sistemi/vita_quotidiana.md`, "Buon senso di tutti i giorni"): porte incontrate per strada, sonno secondo l'età, niente azione rifatta subito, pasti secondo la fame, dispensa di famiglia, messa insieme, voci che non tornano al soggetto, compagnia per chi è solo, e una decina di cose piccole. **Resta**: le tre postazioni che chiedono la mappa (sacrestia, panchina alla fermata, sgabello all'alpeggio), le visite a case rimaste vuote durante il tragitto, i ripensamenti a metà strada, la notte di terrore di Bill (causa non trovata), il venerdì e le reazioni al giocatore mai guardati col diario. Lo strumento per rifare il controllo è `tests/soak/diario_abitanti.gd` (un'ora di gioco al minuto in cloud: è una prova lunga, si lancia solo se l'utente la chiede o per mezza giornata mirata).

**Luce (24/12/2026, thread "Migliorare l'illuminazione del gioco").** L'utente, giocando, ha detto che l'illuminazione in generale non gli piace e che di notte gli abitanti stanno in casa a luce spenta. Fatto: una lampada per stanza (`RoomLights`), finestre accese per stanza, sole basso, tramonto lungo, notte meno nera (`docs/STILE.md`, sezione 5). Da sapere da lui: se i fotogrammi reggono sulla sua GTX 1050 Ti e se la notte è ancora troppo scura o troppo chiara (`NIGHT_AMBIENT` in `world/day_night.gd`).

**Stile cartoon della grafica (22/12/2026).** L'utente ha scelto sulle foto lo stile dei pack "justcreate3d": natura cartoon low-poly ed erba a "cornetto" (PR #335, vedi `docs/MODELLI.md`, "Stile cartoon della natura"). Sue richieste, rispettate: niente erba su pietre e sentieri, filo d'erba tondo e curvo, erba che all'ombra non resti chiara. Resta: le **case** (alpine con colori da cartone, thread "Migliorare la grafica delle case"; la luce del giorno sereno è già quella nuova in `world/day_night.gd`, chi tocca le case parta da lì), provare il peso sulla GTX 1050 Ti dell'utente (se va piano: accorciare le distanze indicate in `docs/MODELLI.md`), un interruttore "erba" nel menu se servisse, uccelli che si posano ancora alle altezze dei vecchi alberi.

### Dialoghi forzati e legge proporzionata (thread "Far fermare il giocatore con dialoghi a distanza", 15/12)
Regole dell'utente del 15/12/2026: certi dialoghi li apre l'abitante e ti fermano anche da qualche metro (Pina dal bancone sulle scale; l'appuntato), con righe chiare per rompere il dialogo e passare all'azione, scusarsi, inventarsi una scusa; nessuno ti picchia attraverso le sbarre; **senza prove l'appuntato non arresta** (diffida), salvo fatti gravissimi come un morto; "Parla, o finisce male" a mani vuote non è una minaccia vera. Fatto nella PR di `CallOut` (vedi `docs/sistemi/dialoghi.md`, "Dialoghi forzati", e `legge.md`). Seconda PR (fatta): legittima difesa senza testimoni a percentuale (`Defense.self_defense_chance`; se ci crede il caso si gira sull'altro, in cella se l'appuntato l'aveva visto menarti), righe "(Insulta)" (chi ha fegato e impulsività ≥ 55 ti mena) e "(Minaccia sul serio) Ti ammazzo" (minaccia vera anche a mani vuote) in "Cambia registro…". Non c'è ancora un colloquio dell'appuntato con l'abitante colpevole (lo prende e basta). **Ultima parola** (utente, 24/12, fatta): ogni colloquio in cui l'appuntato ti porterebbe in cella finisce sempre con farsi arrestare, tentare la fuga o resistere con la forza (`LawTalk.STEP_FINAL`, `legge.md`). Altri dialoghi forzati possibili: Pina che grida "Non ha pagato!", il padrone che ti vede toccare la sua roba dall'altra parte della stanza.

### Per chiudere la 0.7
1. Ordinanze, bacheca, suono della pipì, Bill e Bianchina che sparisce: **fatti** (#160, #168). Di Bill restano per dopo: rubare per dispetto solo a chi lo tratta male (oggi vale la regola di tutti, `NpcTheft`), l'appuntato che forse compra da lui, il legame con il sindaco Aldo proposto nei segreti (PR #164, da approvare).
2. Passi di "versione chiusa" (`docs/ROADMAP.md`, punto 4): sezione 0.7 con data in `CHANGELOG.md` e registro online, `docs/ROADMAP.md` aggiornata, giro della direzione artistica sulle schermate nuove, ZIP della versione per l'utente.

### Personaggi (thread "Rivedere a fondo i personaggi", dal 09/12)
La bibbia in `docs/personaggi/` è **approvata** (28/12/2026) e i caratteri sono nel gioco con la PR #242: tratti corretti (anche i sei nuovi), paure (`Fears`), modo di andare nel panico (`Panic`), desideri (`WishTalk`), regali graditi e odiati (`GiftTalk`). I dati stanno in `tools/caratteri/indole.gd`, i valori veri in fondo a ogni scheda ("Nel gioco di oggi"). Scelte di Claude che l'utente può cambiare: chi teme cosa, i regali, le soglie di confidenza. **Per ora no** (utente, 22/12): i ricordi di partenza. **Da fare**: i fucili di Ernesto e Tóni e la pistola di Don Livio (chiesti dall'utente il 12/12; `NpcGun` va allargato oltre l'appuntato), Ottavio che si paralizza davanti al fuoco, cibo e bere preferiti, tic. La ricaduta di Gigi nel vino la fa il suo thread.

### Ernesto parla con Claude (thread "Far parlare Ernesto con Haiku", dal 12/12)
Richiesta dell'utente del 12/12/2026 sera: collegare Ernesto a Claude Haiku "con il suo carattere e tutto quanto" (prima aveva detto no a dare l'intelligenza vera agli abitanti con Haiku, poi ha chiesto di provarla su Ernesto). Fatto il primo passo: `LiveVoice` + scheda `data/voce_ai/ernesto.tres` + `DialogueAiVoice` nella finestra di dialogo (`docs/sistemi/dialoghi.md`, "Voce con Claude"). Il gioco decide cosa, Claude come; segreti mai inviati. **Non ancora provato con la chiave vera** (il cloud non ce l'ha): aspetta la prima prova dell'utente. Prossimi passi possibili, se l'utente li vuole: anche le righe del menu dette da Claude, altri abitanti (una scheda ciascuno), la chiacchierata salvata, le schede del carattere prese dalla bibbia quando sarà approvata (PR #242).

### Un'intelligenza seria per gli abitanti (thread "Rendere seria l'intelligenza degli abitanti", dal 10/12)
Dopo una prova dell'utente (abitanti che si incastrano nei percorsi, che tremano di terrore ma chiacchierano, che dimenticano presto) c'è la **scheda 24** (`docs/schede/24_intelligenza_seria.md`): cinque pilastri (stato del momento che comanda tutto, cervello a priorità che interrompe anche il dialogo, movimento robusto, memoria lunga con i "segni", scene recitate in CI), la verifica onesta di dove siamo e il piano A1–A7. **Fatte**: A1 (#243: chi è terrorizzato o di fretta non apre il dialogo, battuta sopra la testa; prova `scene_recitate` in CI), A2 e A3a (#245: porte uno alla volta, niente seduti sul nulla, chi gira in tondo è bloccato, diario `user://blocchi.txt`; **gioco punitivo**: sparare in paese è un fatto grave, chi ti rivede torna terrorizzato e lo grida, ti affronta solo chi ha fegato), A5 e A3 primo passo (memoria lunga con i segni che non si dimenticano; la mente terrorizzata resta a casa da sé, chi è in ritardo corre). Poi nella #246 anche A4 primo passo (soccorso, denuncia e finire a terra chiudono il dialogo) e A6 primo passo (luoghi segnati evitati); dopo, lo stato del momento unico `MoodRules.state` (terrorizzato, scosso, arrabbiato) per andatura e scelte. Poi (#247) lo stato del momento unico e (A7) i ricordi ripetuti che diventano abitudini (`Memory.times`). Porte che si richiudono e abitanti chiusi dentro a chiave la sera (#251). Coraggio (sesto asse), rancore e gratitudine per ognuno (decisione dell'utente del 12/12, valori in `TEMPRA` di `tools/build_npcs.gd`). Prossime: A4 tabella delle priorità del corpo, A6 persone segnate e segni nelle battute. Regola dell'utente del 10/12: il gioco è punitivo e va rivisto tutto il sistema di intelligenza perché sia realistico. Decisione dell'utente: i dialoghi nuovi in grande si scrivono dopo la revisione dei personaggi e con Fable; qui solo struttura e ripieghi brevi.

**Registro della partita** (12/12/2026, richiesta dell'utente: "un sistema di log, così puoi vedere e sistemare quello che non funziona"; e vuole vedere dal vivo cosa vede, sente e si passa ogni abitante): `GameLog` scrive in `registri/partita_<data>.txt` nella cartella del progetto sul suo PC (fuori da Git); F4 la finestra "Cosa succede" a sinistra, Maiusc+F4 un abitante alla volta, F8 segna un problema con foto. Per leggerlo: con il PC dell'utente collegato, la cartella `C:\Users\Giacomo\Documents\GitHub\Godot-game-bk\registri` (strumenti del dispositivo), altrimenti chiedere di trascinare il file nella chat. Vedi `docs/sistemi/registro_partita.md`. I thread che costruiscono reazioni nuove emettono `WorldState.npc_event(npc_id, kind, detail)` e il registro le mostra da solo.

### Revisione di tutti i dialoghi (thread "Revisionare tutti i dialoghi", dal 12/12)
Fable ha passato al setaccio le 16.250 battute e gli argomenti. Trovato: l'umore non comandava le battute (un saluto scuro su cinque, pescato a caso), la paura aveva una frase sola per tutti, Ottavio parla ancora da pastore (circa 60 battute, e gli altri parlano delle "capre di Ottavio"), doppioni tra Michele e Ottavio (circa 40), tra Chiara, Ines e la Pina, tra l'appuntato e il dottore, una trentina di "Buongiorno" detti a ogni ora, date sbagliate (Ernesto: 22 anni di miniera, non 32; Gigi e Bill "pari da vent'anni"), scivoloni di registro. La storia della miniera è rispettata.
- **Regole dell'utente (12/12)**: chi è terrorizzato non fa due chiacchiere, e come parla dipende dal carattere; esistono anche giornate particolarmente felici e si devono sentire; approvati un sesto numero del carattere, il **coraggio**, e **rancore e gratitudine per persona** (li costruisce il thread dell'intelligenza: scheda 24).
- **Giro 1, fatto** (`docs/sistemi/dialoghi.md`, "Lo stato d'animo comanda le parole"): `PhraseBook.narrow()`, condizione `@scosso`, cartella `tools/voci/stati/`, 830 battute di paura, fretta, scosso, giù, rancore e contento per i 16.
- **Giro 2, fatto** (stessa PR #258): `{saluto}` riempito anche nelle battute dette per strada e tra abitanti (`PlayerTalk.with_greeting()` in `Npc.line_for`: prima usciva scritto "{saluto}"), i "Buongiorno" fissi diventati `{saluto}`; Ottavio parla da portalettere che tiene solo Ginevra e il cane (non "le capre"), e gli altri non parlano più delle sue capre o del suo formaggio; frasi identiche tra abitanti da 151 a 60 (restano i monosillabi: "Mh.", "Ciao!", "{chi}."); Ernesto 22 anni di miniera (non 32), Gigi e Bill, registro di Pina e Rosa. Non letti a fondo: gli argomenti di Chiara, Ettore, Tóni, Cuccurullo e Bill.
- **Coerenza con le ultime aggiunte, fatto** (PR #264, 12/12 sera): Ines nata in paese (argomenti, segreto I2 "a vent'anni", taccuino), Gigi sobrio dal 2017 (le sue battute in cui beveva), Otto e la Contessa (dati degli animali e battute). Controllati e a posto: armi di Ernesto, Tóni e Don Livio, Marisa, Rosa e Gigi senza figli, missione dei porcini, paura secondo il coraggio della PR #256. Le battute di riflesso della scheda 25 (`riflesso_sparo`, `riflesso_rumore`, `riflesso_caduta`, `riflesso_a_terra`) hanno la voce di ognuno in `tools/voci/stati/<abitante>.gd` (Bill nel suo JSON). **Da fare quando la PR #267 è unita**: le voci per le sue battute brevi nuove (saluto con la mano, "Vado a vedere", "Permesso!", mani in alto, indicare).
- **Giro 3, fatto** (PR #357, 24/12; l'utente: "puoi procedere anche su tutti i dialoghi con le revisioni, con i miglioramenti che avevamo in sospensione"): 834 battute per i 16 in `tools/voci/ricordi/` (Bill nel JSON). Ricordi lunghi (`OldMemories`, situazioni `passato_*`), una battuta per ognuno dei 46 segreti in bocca a chi c'è dentro (ammette, nega, ringrazia, paga, non paga), due risposte dell'appuntato per ogni reato denunciabile, chi si detesta e il banco fuori turno. Copertura 100%. Per Bill solo battute sui segreti già approvati: storia e argomenti non toccati. **Restano non letti a fondo** gli argomenti di Chiara, Ettore, Tóni, Cuccurullo e Bill.
- **Battute delle reazioni, fatto** (thread "Scrivere le battute delle reazioni", 13/12): ~600 battute per i 16 in `tools/voci/reazioni/` (Bill nel JSON): controlli, modi, bestie, risse, allarme, porte, banco. La copertura conta ora anche le tabelle a più ripieghi ed è al 100% (`MINIMO` 99).
- **Frasi ripetute, fatto** (thread "Ridurre le frasi ripetute degli abitanti", 22/12): l'88% misurato dal giro del giocatore era un errore dello strumento (non voltava le pagine delle battute lunghe); nella finestra di dialogo il dato vero è circa 12%. Il problema erano gli incontri tra abitanti: 75% di battute già dette quel giorno. Ora saluto e congedo si fanno una volta al giorno per coppia, le battute ad alta voce si ricordano, e ci sono 572 battute nuove in `tools/voci/incontri/` (`docs/sistemi/dialoghi.md`, "Non ripetersi").

### Abitanti che reagiscono al mondo (thread "Rendere gli abitanti reattivi al mondo", dal 12/12)
L'utente trova gli abitanti ancora poco reattivi ("continuano a sembrarmi stupidi"). La **scheda 25** (`docs/schede/25_reattivita.md`) ha la misura sulla scena vera (`tests/soak/reattivita.gd`: a un rumore, a una cosa che cade, a un altro abitante a terra non reagiva nessuno), le quattro cause (vedono solo il giocatore, manca il primo riflesso, vista lenta, poco leggibili), i trucchi dei giochi di riferimento e il piano R1–R6, **approvato tutto dall'utente il 12/12** ("portiamo tutto"). **Fatta** R1: il primo riflesso (`Reflex` + `NpcReflex`: occhiata, si gira, sobbalzo, una parola, con ritardo e carattere), vista ai tempi giusti, niente «Chi c'è?» a chi è in vista. **Fatte** nella #267 anche R2 (occhiate tra abitanti, cenni, uno a terra visto con gli occhi), R3 (uno va a vedere, gli altri guardano), R4 (addosso, in mezzo, seguito, sotto mira), R5 (gesti `mani_alzate`, `indicare`, `coprirsi`), R6 in parte (porte, notte). **Restano**: la pioggia (non esiste nel gioco: `Weather` ha solo sereno e nebbia), cose fuori posto e porte trovate aperte (con le stanze della scheda 20), correre o saltare in casa d'altri, le voci di ognuno per le situazioni `riflesso_*`, `controllo_*`, `modi_*` (oggi ripieghi corti), e che l'utente provi giocando e dica cosa sembra ancora finto. Ogni PR rilancia la misura e aggiorna la tabella della scheda.

### Grafica (thread "Rifare la grafica del gioco", dal 05/12)
L'utente ha detto che dopo le PR asset #165–#171 la grafica non era migliorata abbastanza e ha permesso di rifare i modelli da zero. Il controllo con foto vere (`tools/foto/foto_resa.gd`, cartella `/mnt/project-files/grafica/`) ha mostrato due problemi: abitanti a scatole e **luce che schiaccia tutto nel grigio-azzurro** (pelle grigia, intonaci blu, poco contrasto). Obiettivo concordato con la direzione artistica: low-poly illustrato a facce piene; di giorno sole d'autunno caldo e basso contro ombre e ambiente freddi; notte blu con i lampioni caldi; facce piatte; abitanti caricaturali e diversi (Ernesto col barbone bianco); SSAO spento di default (GTX 1050 Ti); dal 22/12/2026 si accende da Esc, Gameplay, "Ombre negli angoli" (`world/ombra_angoli.gd`, scelta dell'utente). Piano a piccole PR: 1) corpi degli abitanti rifatti (`BodyMesh`, #176 unita); 2) luce, tonemap e ambiente (fatta, valori in `docs/STILE.md` sezione 5; **niente luci dentro le case**, l'utente le ha rimandate alla 0.10); 3) varietà dei visi (nasi, orecchie, corporature). Edifici e mappa non si toccano: si rifanno nella 0.10. **Case rifatte il 22/12/2026** (Opus 5.6, aspetto approvato dall'utente): `tools/modelli/vestito_casa.py`, vedi `docs/MODELLI.md` "Struttura e vestito"; i tetti restano di lastre di pietra in 3D; resta il municipio molto più grande, con la pianta del thread delle stanze. Il paese costa circa 1 milione di triangoli e 700–1.500 chiamate di disegno per inquadratura: il grosso è il bosco, non gli abitanti.

### Strada, sentieri e piazza (thread "Migliorare terreno e strada", 22/12)
L'utente: la strada era brutta e bisognava saltare per salirci. Rifatte in `tools/modelli/strade.py`: niente gradini (prova `tools/ci/strada_senza_gradini.sh`), terra battuta, lastre in paese, piazza lastricata. Seguono le linee centrali: se la pianta del paese cambia si toccano solo `PATHS` / `_road_line` in `terreno.py`. Resta da fare, se l'utente lo chiede: i versanti e le rocce, ancora a grandi facce.

### Terreno (thread "Migliorare fiume, terreno e strada", 28/12)
L'utente voleva un terreno più sfaccettato e realistico **senza texture**, per mettere meno erba. Tra due prove in foto ha scelto "Terreno più marcato" (28/12). Fatto in `tools/modelli/suolo.py` (vedi `docs/MODELLI.md`, "Suolo attorno al paese"), fino a 120 m dalla piazza; più lontano resta com'era. Da sentire: se gli piace giocando, e se adesso vuole ancora meno erba (non è stata toccata). Non misurato sul suo PC: nelle foto i triangoli crescono al massimo del 5%.

### Torrente (thread "Migliorare fiume, terreno e strada", 24/12)
L'utente: "il fiume fa ancora veramente schifo". Rifatto in `tools/modelli/fiume.py` (letto, sponde, massi) e `world/nature/torrente.gd` (acqua che scorre, rumore): vedi `docs/MODELLI.md`, "Torrente". Aspetta il suo parere. Versanti e rocce lontani dal fiume non sono stati toccati.

### Domande degli abitanti al giocatore (thread "Far fare domande agli abitanti sul giocatore", 06/12)
Fatti: fondamenta (#196), domande di gusti, interesse di ogni abitante per le cose in mano, riflessione prima delle domande profonde (vedi `docs/sistemi/dialoghi.md`). Deciso da Giacomo: storia vera "misto" (casa della zia fissa, il resto dalla prima risposta); domande personali solo con confidenza; domande sciocche e di gusti che muovono l'affetto; gli abitanti ricordano tutto e se lo raccontano. Restano: bugie sui fatti con la percentuale, battute che ricordano le risposte, pagina del taccuino "Cosa ho detto a chi", fermarti per strada. Quando arriva il catalogo dei temi del lavoro sull'affetto (`Interests`), le domande di gusto possono leggere anche quello.

### La voce con un LLM locale (thread "Provare un NPC con LLM locale", 06/12, notte)
Fatta la **prova di fattibilità** della 0.12: scena a parte `world/prova_llm/prova_llm.tscn` con Bill, guida per l'utente in `docs/PROVA_LLM.md`. Scelta dell'utente (07/12): **motore dentro il gioco**, niente LM Studio: `world/prova_llm/llm_engine.gd` scarica llama.cpp (Vulkan) e Gemma 4 E2B Q4_K_M in `user://llm/` e accende `llama-server`. La simulazione decide cosa entra nelle istruzioni (argomenti al livello dell'intesa: le verità sopra il livello non arrivano al modello), il modello dice solo come (`sim/voice/voice_prompt.gd`). C'è già il parametro `situation` per i rami di scena lasciati al modello, chiesti dall'utente il 06/12. **Aspetta il risultato della prova sul PC dell'utente** (tempi, italiano, voce, fughe di segreti) prima della scheda 22.

### Dopo la 0.7
**Scheda 19 scritta, passo P1 fatto (05/12, notte)**: `docs/schede/19_copertura_e_scene.md` è il progetto della 0.9 "Parole". C'è già lo strumento: `tests/soak/copertura_voci.gd` (in CI con `tools/ci/copertura_voci.sh`) legge le voci e stampa per abitante caselle mancanti, sottili, doppioni, opinioni, luoghi, fatti e scene; `solo=<abitante>` per chi scrive. Prima misura: 4,8% di caselle piene (quasi ovunque una frase sola per situazione); Ernesto non ha un'opinione sua su Ines e Michele, Rosa su Gigi, Gigi su Nino. C'è anche il formato delle scene scritte a mano (`sim/dialogue/scene/`, `tools/build_scenes.gd`), con i test ma **non collegato al gioco**. **P2 fatto (06/12)**: circa 9.300 battute nuove in `tools/voci/altre/<abitante>.gd`, copertura 90,7% (86,8% dopo le situazioni nuove di #193), `MINIMO` 80. Ottavio portalettere anche nella voce di base (la scheda e il giro della posta li ha fatti #211). Indizi troppo chiari ammorbiditi, e tolti i cenni a cristalli e Svizzera in attesa della nuova storia della miniera (PR #202). Restano senza battute per abitante le situazioni nuove di domande al giocatore (`curioso_*`), debiti (`debito_*`, `prestito_*`) e stanze (`stanza_*`): le scrivono i loro lavori. **Aggiornamento 06/12 sera**: scritte anche queste (`curioso_*`, `regalo_*`, `fretta_*`, `soglia_*`, `stanza_*`, `banco_*`, `debito_*`, `prestito_*`), circa 1.500 frasi, copertura 100%, `MINIMO` 97. **Resta**: P3 luoghi e fatti chiesti dal codice, P4 scene nel gioco, P5 non ripetersi nello stesso giorno (tutti e tre toccano `dialogue_session.gd`: **dopo S6**); P6 il documento delle scene per l'utente. Tre domande aperte per l'utente in fondo alla scheda (quante scene, righe spente con il motivo, scene tra abitanti).

**Scene scritte a mano, bozza (06/12, P6)**: `docs/storia/scene.md`, 22 scene (3 per Ernesto, Don Livio, Aldo; 1 per gli altri), **approvate dall'utente il 06/12 ("ok tutto")**. Valgono le proposte della scheda (22 scene, righe spente con il motivo, due scene con due abitanti). Le scene 3, 4 e 7 seguono la miniera-laboratorio della PR #202: se l'utente la cambia, vanno riallineate. Decisioni dell'utente (06/12): si può fare tutto, ogni cosa ha conseguenze; Chiara e Giulia possono partire per sempre (serve la partenza di un abitante), i ricatti restano tutti. **Resta**: i dati in `tools/scene/<abitante>.gd` dopo P4.

**Tutte le scene scritte a mano sono nel gioco (24/12, PR #361)**: le 22 scene di `docs/storia/scene.md` in Ink, più tre brevi seguiti. Partono al saluto, con una riga del menu o perché l'abitante ti viene incontro; le conseguenze passano dalle porte di sempre, anche giorni dopo; Chiara e Giulia possono lasciare il paese per sempre (`Departures`). Come funziona e cosa manca: `docs/sistemi/dialoghi.md`, "Scene in Ink". **Resta**: gli sconti veri dopo un ricatto (osteria, visite, multe), i turni di notte per chi entra nel giro, il "secondo mese" della busta di Gigi. L'utente non le ha ancora provate giocando.

**Scene in Ink (06/12, notte, thread "Provare Ink per le scene di dialogo")**: l'utente ha chiesto di provare **Ink** (inkle) per le scene scritte a mano, e di farlo **sulla scena di Bill** ("falla su Bill, non su Ernesto"). Fatto: motore `addons/inkgd` (GDScript puro, autoload `__InkRuntime`), la scena 22 "Sei anni" in `data/dialogue/ink/sei_anni.ink` + `.json`, `InkSceneRun` / `InkSceneCheck` in `autoload/`, `SceneWords` (tag in italiano → condizioni e conseguenze), e la **prima parte di P4b**: la finestra di dialogo fa partire le scene "al saluto" (`ui/dialogue_scene_view.gd`). Ink **non è un sistema parallelo**: le scene in Ink sono `TalkScene` con `ink_path` e passano da `SceneBook`, `SceneApply`, `Persuasion` come le altre; le battute di tutti i giorni restano nei frasari. C'è l'aggancio per la voce libera dell'LLM (`#libero argomento`, `WorldScenes.free_voice`, oggi null). Guida per l'utente: `docs/INKY.md`. **Da decidere con l'utente dopo la prova**: se scrivere in Ink anche le altre 21 scene (proposta: sì, al posto di `tools/scene/<abitante>.gd`). Restano di P4b: scene "con una riga" (`DialogueSession`), "incontro" (`NpcApproach`), taccuino, porte di patti e intenzioni. Nota: nei dati dei segreti la bambina di Bill è "Sara, 7 anni" (`tools/segreti/bill.gd`), nella scena approvata "Sofia, sei anni": da allineare.

**Scheda 19, P5 e prima parte di P4 (06/12)**: gli abitanti ricordano 40 frasi dette invece di 4 (`PlayerTalk.note_said()`), il giro del giocatore conta le battute tornate uguali nello stesso giorno (`ripetute=N` per farlo fallire: da accendere in CI quando le voci sono piene). Le scene hanno la colla col mondo senza toccare `dialogue_session.gd`: `SceneFacts`, `SceneApply`, `WorldScenes` (`WorldState.scene_works`), registro `WorldState.scenes` salvato nella sezione `scene` (59), riga "Scene" in F3. **Resta**: P4b (chiamare `WorldScenes.ready()` dalla sessione, finestra, taccuino, patti e intenzioni) e P3, tutti e due **dopo S6**; P2 e P6 sono scrittura (Opus). L'utente non ha risposto alle tre domande: valgono le proposte (22 scene: tre a testa per Don Livio, Aldo, Ernesto e una per gli altri; riga spenta con il motivo dove l'autore lo scrive; scene tra abitanti più avanti).

**Scheda 18, fatti S7 e S2 (05/12)**: le voci che si deformano (`RumorDistortion`) e la percentuale di riuscita (`Persuasion`, soglia del giorno al posto dei dadi). Mancano S1 e S3–S6, che aspettano la 0.7 in `main`. Deciso dall'utente (05/12, sera): il numero va anche su scuse, "posso entrare?" e favori (fatto, con 0 e 100 quando l'esito è sicuro); un ricattato con fegato può aggredire; i bambini possono lasciarsi scappare i segreti dei grandi; le voci che si deformano vanno trattate con molta attenzione e devono avere un'opzione sì/no nel menu (fatto: menu di pausa, di partenza accese, con i limiti contro le assurdità descritti in `docs/sistemi/rapporti.md`).

**Scheda 18, dati (05/12, sera)**: i 46 segreti di `docs/storia/segreti.md` sono in `tools/segreti/<abitante>.gd` con fatti, verbi, coperture e indizi (vedi `docs/sistemi/segreti.md`). **Resta da fare per vederli nel gioco**: (1) i `ClueSpot` e gli oggetti-indizio nel mondo (`genera_paese.py`, `genera_oggetti.py`: gli id sono quelli degli indizi `S.place` / `S.evidence`); (2) la miniera di notte: Ernesto è fatto (impegno `miniera_notte`, vedi `docs/sistemi/segreti.md`); Don Livio in sacrestia (`pesare_bustine`, lunedì notte) e Aldo il primo lunedì del mese (`caricare_scatole`) fatti il 06/12; manca il viaggio vero di Aldo fuori mappa; (3) ~~gli argomenti dei dialoghi riscritti sulla storia nuova~~ fatto il 05/12 sera: 174 domande in `tools/argomenti/`, le sei vecchie bozze tolte, ogni `S.told` ha il suo argomento, le testimonianze di chi sa passano dagli argomenti, gli indizi trovati aprono domande (`requires_any_clue`); (4) Ottavio portalettere (mestiere, agenda, luoghi) e le capre a Tóni; (5) le descrizioni degli oggetti vecchi (`lettera_ines`, `taccuino_giulia`, `diario_parroco`, `busta_offerte`, `barattolo_monete`…) che parlano ancora della storia scartata.

**Scheda 18 scritta (05/12)**: `docs/schede/18_segreti_e_leve.md` è il progetto tecnico della 0.8 (dati di segreti e indizi, gradi di conoscenza, attività nascoste e pedinamento, le leve nel dialogo, la percentuale di riuscita con la "soglia del giorno" al posto dei dadi, cosa succede quando un segreto esce, voci che si deformano) con il piano delle PR S1–S8 e, alla sezione 10, cosa deve consegnare il thread di scrittura per ogni segreto. Il codice parte quando la 0.7 è in `main`.

Vale `docs/PIANO_1_0.md`: **0.8 Segreti** (storia, 45 segreti, indizi, leve, percentuale, voci che si deformano, segreti dinamici) → **0.9 Parole** e **0.10 Case e stanze** in parallelo (dialoghi ricchi e scene; mappa intermedia, stanze, allerta, debito S-a, percezione di altri abitanti e oggetti, armeria e arena a nord) → **0.11 Cose da fare** (casa della zia, cucinare, debiti e prestiti, lancio, due mani, trascinare, cure, abitanti a funghi, dispensa dell'osteria) → **0.12 La voce** (LLM locale) → **1.0 Arrivo e partenza** (corriera e cartolina, game over, atmosfera, natura nel salvataggio, revisione finale).

**Scheda 20 scritta (05/12, sera)**: `docs/schede/20_case_e_stanze.md` è il progetto della 0.10: stanze con livelli di accesso, "in casa" solo tra i muri (regola dell'utente del 05/12: nell'orto e nel cortile il padrone al più viene a chiedere cosa ci fai, col dialogo), reazione a gradini, allerta e inquietudine, vedere altri abitanti, oggetti e corpi, oggetti per terra nella simulazione, latrine con muri e porta, armeria e arena a nord, salvataggi, piano delle PR H0–H10. H0 (scheda e regole pure) è fatta. In fondo alla scheda quattro domande per l'utente che non bloccano (quanto più grandi le case, salvataggi vecchi sulla mappa nuova, latrina occupata, indicatore dell'allerta): si procede con le proposte.

**Casa della zia (scheda 21, 0.11), C1 fatto il 06/12**: regole e dati in `sim/house/` e `data/casa/`. **C2 fatto il 06/12**: i 14 materiali sono oggetti (`asse`, `chiodi`, `pioda`, `vetro`, `mastice`, `cardine`, `tubo_stufa`, `mattone`, `calce`, `tubo`, `guarnizione`, `rubinetto`, `paglia`, `tela`) con i prezzi nel listino. **C2b fatto il 22/12**: materiali nel mondo con `genera_paese.py` (dispensa della Pina, assi di Ernesto, miniera, cascina, piode dietro la casa) e attrezzi nella credenza della zia; **C3 fatto il 06/12**: cantiere con E (`world/cantiere_casa.gd`, finestra `ui/house_works_screen.gd`), "Mi darebbe una mano?" tra i favori (`WorldHouse.refresh_favours`), pagina Casa del taccuino; resta **C3b** (un punto per parte della casa, animazione, aiuto pagato, battute per abitante); **C4 fatto il 28/12**: modello prima/dopo per ogni lavoro (`world/aspetto_casa.gd`, `tools/modelli/casa_zia.py`) ed effetti su sonno, acqua e stufa (`HouseComfort`); **C5** il paese che ne parla.

Piccole cose della legge rimaste (S5 della scheda 16: sequestro, verbale e cella; interrogatori; un'autorità di valle se l'appuntato muore; l'**ergastolo** come game over) vanno con la 0.8 dove toccano la denuncia, il resto con la 1.0.

---

## 11. Come lavorare con questo utente

- **Scrive in italiano** ed è **alle prime armi con GitHub**: rispondi in italiano, con istruzioni passo passo. Odia aprire GitHub.
- **Descrizioni delle PR in italiano**, con "Come provarla" per principianti (aprire Godot, importare, Play, cosa guardare). Ogni PR aggiorna `CHANGELOG.md` (in cima sotto "In arrivo", sezione giusta, numero della PR) e la pagina in `docs/sistemi/`. Ricorda all'utente il registro online; lui preferisce che si aggiorni in blocco quando i thread finiscono, non a ogni unione.
- **Godot 4.7.2** (lo usa da ZIP, Vulkan, GTX 1050 Ti). Se vede errori di parsing, quasi sempre ha copiato lo ZIP sopra la cartella vecchia: dirgli di chiudere Godot, estrarre lo ZIP in una **cartella nuova e vuota**, importare `project.godot` e scegliere sempre "Ricarica". Il numero di poligoni della navmesh è il controllo rapido che la cartella è aggiornata.
- **Link per scaricare**: quando chiede "la release" o il pacchetto, rispondi **solo con il link diretto allo ZIP**, niente pagine GitHub. Vuole la versione nel nome: etichetta su `main` (es. `v0.7`) e link `https://github.com/BeppeDeiBassotti/godot-game/archive/refs/tags/<tag>.zip`; ripiego `https://github.com/BeppeDeiBassotti/godot-game/archive/refs/heads/main.zip`. Le sessioni cloud **non possono creare etichette** (push dei tag e API refs danno 403): o si dà lo ZIP di `main`, o si chiede all'utente di creare l'etichetta da GitHub Releases. **Dal 05/12 le versioni da provare si danno solo quando le chiede lui**, con due righe su cosa provare e il promemoria di Fetch origin e Pull origin in GitHub Desktop.
- **Unione delle PR**: vedi le istruzioni del Project in cima. Ordine: prima `sim/` e dati, poi corpi e interfaccia, per ultima la documentazione. I file generati (`paese.tscn`, `.tres` degli abitanti, `character_model.tscn`, `valle.json`, `.glb`, voci) **non si uniscono a mano: si unisce il generatore e si rigenera** (R12).
- **Quante prove prima di unire**: di giorno, con l'utente sveglio, il minimo (revisione del diff, controllo di avvio e test unitari sul ramo unito a `main`, fidarsi della CI). Il **"mega controllo"** di tutto (tutti gli script di CI, prova di 72 ore, zone, giro, salvataggio) si fa **di notte**, e la prova di 72 ore solo alla fine della notte, dopo che le PR della notte sono unite. PR di soli dialoghi possono saltare la prova lunga.
- **Ruoli di coordinamento** (thread fissi): "Pianificare il gioco fino alla 1.0" (regia: piano e roadmap), "Revisionare codice e architettura" (revisione e ordine di unione, a ogni PR), "Definire la direzione artistica" e "Tenere il registro degli aggiornamenti" (solo a versione chiusa).
- **Ripartizione dei modelli**: Fable per schede, simulazione e revisioni; Opus per storia, segreti, voci e scene; Sonnet per generatori, arte, interfaccia, documenti e lavori ripetitivi. Se Fable non c'è, le revisioni aspettano. **Il ritmo (quanti thread insieme) si chiede all'utente a ogni sessione.** Regole per spendere poco: `docs/PIANO_1_0.md`, sezione 4.
- Nomina sempre **la versione in corso** quando parli di un aggiornamento.
- All'utente arrivano solo le scelte vere; il resto si decide, si scrive e si va avanti.

### Trappole pratiche
- L'import headless di Godot 4.7.2 riscrive circa 115 file `.import` (`*.glb.import`, `icon.svg.import`): **prima di ogni commit** `git checkout -- assets icon.svg.import`. I file `.uid` accanto agli script invece si committano. Mai committare `.godot/`.
- Foto in headless: Vulkan con `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` + `xvfb-run` (OpenGL viene slavato). Salti di orologio grandi negli script delle foto svuotano i bisogni (massimo +4 h).
- Altezza del terreno: usare `tools/modelli/terreno.height`, non le quote di `valle.json`.
- Nelle sessioni cloud il force-push è bloccato: dopo uno squash-merge, unire `main` nel ramo (o `git merge -s ours` del ramo remoto vecchio) invece di riscrivere la storia.
- Dalle sessioni cloud si scaricano solo cose da GitHub (kenney.nl, opengameart, freesound danno 403): i suoni CC0 si prendono da mirror GitHub fissati per commit.
- **Sessione locale sul PC dell'utente** (04/12): Godot è `C:\Users\Giacomo\Desktop\Godot.exe` (funziona headless da PowerShell, l'output si legge con `2>&1 | ForEach-Object { "$_" }`); git è quello di GitHub Desktop (`%LOCALAPPDATA%\GitHubDesktop\app-*\resources\app\git\cmd\git.exe`), **senza credenziali**: `pull` e `push` falliscono, il ramo lo pubblica l'utente con "Publish branch" / "Push origin" in GitHub Desktop. **Niente Python** (generatori dei modelli, del paese e dei suoni solo in cloud) e niente Git Bash (gli script `tools/ci/*.sh` si rifanno a mano con gli stessi comandi di Godot). Non modificare file con `Get-Content`/`Set-Content` di PowerShell 5.1: rovinano le lettere accentate (UTF-8 letto come ANSI).
- L'editor di Godot aperto da prima che esistesse una classe nuova può non saperne il tipo: `var x := ctx.campo_nuovo` dà "Cannot infer the type" nell'editor anche se in headless passa. Con le classi nuove scrivere il tipo per esteso (`var x: OrdinanceBook = ...`) e dire all'utente "Progetto → Ricarica progetto corrente".
- Mai `((..))` dentro `<<..>>` nei testi delle voci; le battute passano sempre da `DialogueSession.say_or(...)` e `LineGrammar.finish()`.

### Come aggiungere un abitante (lista imparata nella 0.7)
- `tools/build_npcs.gd`: funzione + elenco in `_init` + `RELATIONS_Nx`; `short_name` se il nome comincia con un titolo; le azioni di riempimento hanno `base_weight > 0`; niente saluti scritti lì (solo `chiacchiera`).
- Case sopra le botteghe: `(id, edificio)` in `CASE_NPC` di `genera_paese.py` + `HOME_ABOVE` in `tests/unit/test_new_buildings.gd`; poi `ABITANTI`, `CONTENUTI`.
- Nodo in `test_scene.tscn`, `HOMES` in `tests/test_places.gd`, id nelle liste dei test, borsellino e paga in `prezzi.tres`.
- Voce in un file nuovo `tools/voci/<id>.gd`, con `static func voice()` (almeno 120 righe, `{saluto}`, `<<Lei|tu>>`, `@lavoro`, `mondo_arma_*`, `sfida_*`, `chiedi_*`, `intento_*`, `mondo_lungo_*`, `ripetuto`, `cosa_fai_privato`, `mondo_impegno_ritardo`, `dorme`, `attivita_<azione>`); azioni in `ActionTalk.SAYS` e `QUESTIONS`; nome in `LineGrammar` `PROPER`; argomenti in `tools/argomenti/<id>.gd` (poi `tools/build_topics.gd`) + titoli in `notebook_titles.gd`.
- Lanciare `tests/soak/routine_abitanti.gd`; foto in `tools/foto/foto_edifici.gd`, in `/mnt/project-files/foto_0.7/nX/`.

---

## 12. Comandi essenziali

```bash
# Godot 4.7.2 (se nell'ambiente ce n'è un'altra)
curl -sSL -o godot.zip https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip && unzip -q godot.zip

godot --headless --path . --import                                  # prima volta: cache delle classi
godot --headless --path . --script res://tests/run_tests.gd         # test (0 = tutto verde); -- solo=nome per un file
tools/ci/controlla_avvio.sh percorso/di/godot                       # carica ogni script e scena, fa partire il paese
tools/ci/prova_movimento.sh  (ORE_PROVA=72 per tre giorni)           # prova lunga del movimento
tools/ci/giro_del_giocatore.sh  (stampa=1 per leggere i dialoghi)    # il giocatore parla con tutti, salva e ricarica
tools/ci/prova_salvataggio.sh | reazioni_umane.sh | case_dalla_posizione.sh | zone_raggiungibili.sh | legge_in_paese.sh
godot --path .                                                       # gioco (scena: res://world/test_scene.tscn)
```

Repository: https://github.com/BeppeDeiBassotti/godot-game (ramo principale `main`).
