# Roadmap di Pianvecchio

Aggiornata il **05/12/2026**. La tiene il thread di regia ("Pianificare il gioco fino alla 1.0"). Dice a che punto siamo, cosa viene dopo, in che ordine unire le PR e dove i lavori paralleli si pestano i piedi.

- **Dove andiamo e perché**: `docs/PIANO_1_0.md` (versioni fino alla 1.0, cosa vuol dire "finita", cosa si rimanda, come ci si organizza).
- **Come si fa un sistema**: le schede in `docs/schede/`.
- Questa pagina dice **a che punto siamo oggi**.

## 1. Le versioni

| Versione | Nome | Stato | Cosa porta |
| --- | --- | --- | --- |
| 0.1 | Il paese vive | uscita | Cinque abitanti con routine, obiettivi, ricordi, intenzioni, regista |
| 0.2 | Parole | uscita | Dialoghi col mondo vivo, voci, taccuino, frasi scritte |
| 0.3 | Ferro e polvere | uscita | Armi, armeria, parata, morte con soccorso, zombie (+ fix 0.3) |
| 0.4 | Bisogni | uscita | Fame, sete, sonno, igiene e bagno per il giocatore; gabinetti per tutti |
| 0.5 | Economia | uscita | Euro, prezzi, comprare, vendere, contrattare, mestieri e paghe |
| 0.6 | Salvataggi | uscita | F5/F9, salvataggio automatico, menu iniziale; poi la revisione completa (#123–#127) |
| **0.7** | Nuovi abitanti | **in chiusura** | Quindici abitanti, legge, sostanze, ordinanze (#128–#160), Bill, Bianchina che sparisce, bacheca e suono della pipì (#168). Mancano solo i passi di versione chiusa |
| 0.8 | Segreti | prossima | Storia della miniera, 45 segreti, indizi, ricatto, denuncia, percentuale di riuscita, voci che si deformano |
| 0.9 | Parole | in parallelo alla 0.10 | Dialoghi ricchi e reattivi, scene scritte a mano |
| 0.10 | Case e stanze | in parallelo alla 0.9 | Mappa intermedia, stanze e allerta, oggetti nella simulazione, armeria e arena degli zombie a nord |
| 0.11 | Cose da fare | | Casa della zia, cucinare, debiti, lancio e trascinare, tanti oggetti e attività |
| 0.12 | La voce | sperimentale | LLM locale e gratuito, solo come voce |
| 1.0 | Arrivo e partenza | | Corriera e cartolina, game over, storia su 30 giorni, atmosfera, revisione finale |

Scopo e criterio di "finita" di ognuna: `docs/PIANO_1_0.md`, sezione 2.

### Cosa manca per chiudere la 0.7

| Passo | Chi |
| --- | --- |
| Bill, Bianchina che sparisce, bacheca, suono della pipì, `test_village_social.gd` con 15 menti | fatti (#168, 05/12/2026) |
| Controllo notturno completo, sezione 0.7 in `CHANGELOG.md`, registro online, sguardo dello stile | Revisione, Registro, Stile |

## 2. PR aperte e ordine di unione

Nessuna PR di codice aperta. Quando ce ne sono più di una, l'ordine si scrive qui.

**Versione 0.8, codice dei segreti** (scheda 18, sezione 11; parte quando la 0.7 è in `main`): S1 dati e conoscenza (fatta) → S3 indizi nel mondo (fatta) → S4 attività nascoste e pedinamento (fatta) → S5 leve → S6 quando un segreto esce. **S2** (la percentuale di riuscita) può andare in parallelo a S1; **S7** (voci che si deformano) in parallelo da S1 in poi; S8 (segreti dinamici, incastrare qualcuno) solo se avanza tempo. I dati veri dei 45 segreti entrano dopo S1 (formato) e dopo S4 (miniera di notte), con la lista approvata dall'utente.

**Versione 0.10, case e stanze** (scheda 20, sezione 13): H0 scheda e regole pure (fatta: `RoomInfo`, `RoomMap`, `RoomRules`, `Alertness`, `WorldItems`, senza agganci) → H1 piante nuove e `stanze.json` (generatore, dopo il thread del campanile) → H2 agganci delle stanze (**dopo S5–S6** della scheda 18: stessi file) → H3 dialogo "cosa ci fai qui?" (fatto, PR #353). In parallelo a H2: H4 agganci dell'allerta, H5 oggetti per terra nel salvataggio. Poi H6 vedere abitanti, oggetti e corpi → H7 assenza notata; H8 armeria e arena a nord e H9 gli altri edifici, in fila sul generatore; H10 chiusura.

Ordine di principio: prima `sim/` e dati, poi corpi e interfaccia, per ultima la documentazione. I file generati non si uniscono a mano: si unisce il generatore e si rigenera (R12).

## 3. File contesi e dipendenze

| File | Regola |
| --- | --- |
| `tools/modelli/genera_paese.py`, `world/paese.tscn`, `data/terreno/valle.json` | Un solo thread per versione. Nella 0.7 è il thread di Bill (riparo, bacheca); nella 0.10 quello della mappa intermedia. Nessun altro lo tocca nel frattempo |
| `tools/build_npcs.gd` e i `.tres` degli abitanti | Un solo thread per versione. Nella 0.7 Bill; nella 0.8 chi mette in agenda la miniera di notte |
| `tools/voci/<abitante>.gd` (voci, un file per abitante dalla 0.9) | Thread diversi possono scrivere voci insieme se toccano abitanti diversi; `tools/voci/_base.gd` e `build_voices.gd` solo un thread |
| `sim/dialogue/dialogue_session.gd`, `ask_about.gd`, `chatter.gd` | Nella 0.8 sono dei segreti (S5, S6). I passi P3–P5 della scheda 19 (luoghi e fatti nelle battute, scene nel gioco, non ripetersi) partono dopo S6 |
| `tools/ci/copertura_voci.sh` (il numero `MINIMO`) | Lo alza chi unisce una PR di voci, alla misura nuova meno un punto. Due PR di voci insieme: la seconda prende `main` e lo rialza |
| `data/dialogue/argomenti/*.tres`, `sim/dialogue/notebook_titles.gd` | Bozza della vecchia storia: li riscrive il thread dei dati dei segreti (0.8), dopo l'approvazione della lista |
| `tools/segreti/<abitante>.gd` → `data/segreti/*.tres` (dalla S1 della scheda 18) | Un file per abitante: i segreti non passano più da `tools/build_npcs.gd`. Lì restano solo gli impegni nascosti (la miniera di notte), che tocca un thread solo |
| `sim/dialogue/dialogue_session.gd`, `ui/dialogue_box.gd`, `sim/perception/offense.gd`, `sim/law/justice.gd` | Li toccano S2, S5 e S6 della scheda 18: in fila, non insieme |
| `actors/npc/perception.gd`, `sim/perception/awareness.gd`, `actors/character/character.gd` | Li toccano H2, H4 e H6 della scheda 20: H2 per primo, gli altri si adattano |
| `tools/build_quests.gd` → `data/missioni/*.tres` | Le missioni (dal 28/12/2026 sei: i porcini e le cinque sui segreti). Chi ne aggiunge una aggiunge una funzione e rigenera; chi cambia una scena in Ink nominata da una missione (finali, segni) rilancia `test_quest_endings.gd`, che controlla che esistano ancora |
| `sim/agent_state.gd`, `sim/save/mind_save.gd` | Ogni stato nuovo nasce salvabile con il suo test di andata e ritorno; se cambia la forma del file, `SaveRegistry.FORMAT` sale |

| Lavoro | Aspetta |
| --- | --- |
| Codice dei segreti e delle leve (0.8) | La 0.7 unita (stessi file della legge e dei dialoghi) |
| Dati dei segreti (0.8) | La lista approvata dall'utente |
| Parole (0.9) | La 0.8 chiusa |
| Case e stanze (0.10) | La 0.7 unita (stesso generatore) |
| Cose da fare (0.11) | La 0.10 chiusa |
| La voce (0.12) | La 0.9 chiusa e la prova di fattibilità sul PC dell'utente |

### Rischi da tenere d'occhio

- **Salvataggi vecchi.** Ogni versione che aggiunge stato sa leggere il file precedente. Con la mappa intermedia (0.10) le posizioni salvate cambiano: decidere lì se i salvataggi vecchi si caricano o si dichiarano scaduti.
- **Prestazioni.** 0,15 ms a tick con 16 menti, circa 2 ms al secondo, tick più lungo 2,5–4 ms (misura del 13/12/2026). `costo_dei_tick` è in CI con un limite relativo alla macchina: da rimisurare quando gli abitanti percepiscono altri abitanti e oggetti (0.10).
- **Prove fragili.** `test_village_social.gd` dipende dal seme casuale: se un'azione nuova lo fa fallire, prima si guarda se il difetto è vero.
- **Tanto testo.** Con la 0.9 le voci crescono molto: la tabella di copertura e il giro del giocatore devono trovare da soli battute mancanti e ripetizioni, non lo sguardo di chi rilegge.
- **LLM locale.** Dipende dal PC dell'utente: per questo la prova di fattibilità viene prima del lavoro vero.

## 4. Il metodo

### Chi coordina

| Ruolo | Thread | Quando si sveglia |
| --- | --- | --- |
| Regia | Pianificare il gioco fino alla 1.0 | A inizio e fine versione; tiene questa pagina e il piano |
| Revisione | Revisionare codice e architettura (Fable) | A ogni PR; controllo completo di notte |
| Stile | Definire la direzione artistica | Solo a versione chiusa |
| Registro | Tenere il registro degli aggiornamenti | Solo a versione chiusa |

Modelli, numero di thread e regole per spendere poco: `docs/PIANO_1_0.md`, sezione 4.

### Cosa vuol dire "versione chiusa"

1. Tutte le PR della versione sono in `main` e il criterio di "finita" del piano è soddisfatto.
2. Controllo notturno completo pulito (tutti gli script di `tools/ci/`, prova di 72 ore).
3. Un salvataggio della versione prima si carica ancora, o è scritto chiaro che non si può.
4. `CHANGELOG.md` ha la sezione della versione con la data; il registro online è aggiornato.
5. Questa pagina e `docs/PASSAGGIO.md` sono aggiornati.
6. La direzione artistica ha guardato le schermate nuove.

Lo ZIP o il promemoria di aggiornare la cartella si danno **quando l'utente chiede la versione**, non a ogni chiusura.

### Regole per i thread paralleli

- Un thread, un argomento, un ramo. Il titolo della PR dice la versione tra parentesi.
- Prima di aprire una PR si prende `main`. Chi arriva dopo si adatta.
- Una scheda nuova prende il primo numero libero; lo si controlla qui sotto.
- Uno stato nuovo in `sim/` nasce salvabile e si vede in F3.
- All'utente arrivano solo le scelte vere. Il resto si decide, si scrive e si va avanti.

### Numeri delle schede

1–17 in `main`; **18** scritta (segreti, indizi e leve); **19** scritta (copertura dei dialoghi e scene scritte a mano, con il primo passo P1 di codice); **20** scritta (case, stanze e allerta); **21** scritta (la casa della zia; primo passo C1 fatto: regole, dati, salvataggio). Riservati dal piano: **22** la voce (LLM), **23** arrivo e partenza. **24** scritta (un'intelligenza seria: stato del momento, priorità, movimento, memoria lunga, scene recitate; primo passo A1 fatto). **25** scritta (reattività: il primo riflesso, vedersi tra abitanti, curiosità, il modo di fare del giocatore, gesti, il mondo; primo passo R1 fatto). **26** scritta (l'allarme di paese: ognuno sa quello che sa, decide la sua parte, grida, qualcuno avverte sempre l'appuntato; primo passo G1 fatto). Prossimo libero: **27**.

## 5. Cosa resta delle prime schede

| Scheda | Manca | Dove va |
| --- | --- | --- |
| 1 Proprietà, allerta, fiducia | Stanze con livelli di accesso, `Alertness`, percepire altri abitanti e corpi (regole pure fatte, agganci nella scheda 20), prestiti, incastrare qualcuno | 0.10 con la **scheda 20** (stanze, allerta, percezione), 0.11 (prestiti), 0.8 (incastrare qualcuno, con le leve) |
| 2 Combattimento | Assenza notata, cure e bende | 0.10 (assenza), 0.11 (cure). Abitanti con armi da fuoco: dopo la 1.0 |
| 3 Ingombranti e lancio | Lancio che fa male e rumore, due mani, trascinare | 0.11 |
| 4 Salvataggio | Natura, più caselle | Natura nella 1.0; più caselle dopo |
