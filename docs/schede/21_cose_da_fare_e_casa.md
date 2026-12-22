# Scheda 21 — Cose da fare: la casa della zia

Versione **0.11** del piano (`docs/PIANO_1_0.md`): "la casa della zia si sistema in più passi con materiali e aiuto". Decisione dell'utente (05/12/2026): la casa è un **sistema**, senza la storia della zia. Il giocatore ha ereditato una casa in rovina (`casa_giocatore`: tetto aperto, finestre senza vetri, materasso lercio, rubinetto arrugginito) e la rimette a posto **pezzo per pezzo**, con i **materiali** che trova, compra o si fa dare, e con l'**aiuto degli abitanti**, chiesto come favore.

Questa scheda copre solo la casa. Le altre "cose da fare" della 0.11 (cucinare, debiti e prestiti, lanciare e trascinare, cure, abitanti a funghi) hanno le loro schede o le avranno; qui c'è solo dove si incastrano con la casa (sezione 8).

Decisioni prese qui (non chieste all'utente perché non sono scelte vere): i dieci lavori, i materiali, le ore, chi è del mestiere, cosa dà ogni lavoro. Sono dati: si cambiano in `tools/build_renovation.gd` e si rigenerano.

## 1. L'idea in tre righe

- Un **lavoro** ("rimettere le piode") chiede **materiali** che si consumano, **attrezzi** che restano, **ore** di lavoro, e a volte **due mani in più**.
- Tutto si fa a pezzi: i materiali si portano un po' alla volta, si lavora un'ora oggi e una domani, l'aiuto arriva quando chi ha promesso trova il tempo.
- Ogni lavoro finito dà qualcosa alla casa: **riparo**, **tepore**, **riposo**, **acqua**. A casa finita valgono tutti 100%.

Niente è obbligatorio e niente è vietato: si può vivere nella casa in rovina per tutta la partita. Sistemarla è lo scopo di base che dà una direzione alle giornate e un motivo per conoscere il paese (servono le cose e le mani degli altri).

## 2. I pezzi (dove sta il codice)

| Pezzo | Dove | Cos'è |
| --- | --- | --- |
| `RenovationJob` | `sim/house/renovation_job.gd` (`Resource`), dati in `data/casa/<id>.tres` | Il modello di un lavoro. Non cambia mai durante il gioco (R5) |
| `RenovationCatalog` | `sim/house/renovation_catalog.gd` | Tutti i lavori, in ordine. In `WorldState.house_jobs` |
| `HouseState` | `sim/house/house_state.gd` | Lo stato vivo: materiali posati, ore del giocatore, ore di ogni aiutante, quando un lavoro è finito. In `WorldState.house`, salvato nella sezione `casa` (ordine 58) |
| `RenovationRules` | `sim/house/renovation_rules.gd` | Le regole pure, e l'**unica porta** da cui cambia `HouseState` (R6): `deliver()`, `work()`, `add_help()` |
| `RenovationHelp` | `sim/house/renovation_help.gd` | L'aiuto degli abitanti: chi può, quanto rende, il favore da chiedere |
| `WorldHouse` | `autoload/world_house.gd` (aiutante di `WorldState`, in `WorldState.house_works`) | La colla: il giocatore posa e lavora, un abitante promette, il suo obiettivo riuscito diventa ore |
| generatore | `tools/build_renovation.gd` | Scrive `data/casa/`. Tiene anche l'elenco dei materiali che aspettano il loro oggetto (`AWAITED_ITEMS`) |

## 3. Un lavoro

Campi di `RenovationJob`: `id`, `label`, `area` (la parte della casa), `before_text` e `after_text` (com'è prima e dopo, per chi guarda il cantiere), `requires` (i lavori da finire prima), `materials` (oggetto → pezzi), `tools`, `hours`, `min_help_hours`, `skilled` (abitante → quanto rende un'ora sua), `ask_help` (come si chiede una mano), `help_rapport`, `help_session`, `effects`.

Lo **stato** di un lavoro si calcola, non si salva (`RenovationRules.status()`):

| Stato | Vuol dire |
| --- | --- |
| `LOCKED` | aspetta un altro lavoro (i materiali si possono già posare lì) |
| `MATERIALS` | mancano materiali |
| `READY` | c'è tutto, si può cominciare |
| `UNDERWAY` | cominciato |
| `NEEDS_HELP` | il giocatore ha fatto la sua parte: il resto chiede un aiuto |
| `DONE` | fatto, per sempre |

### I tre gesti

1. **Posare i materiali** (`deliver()`): quello che il giocatore ha addosso di utile esce dalle tasche con `Inventory.consume()` (la porta unica degli oggetti che spariscono) e resta contato nel lavoro. Mai più di quello che serve. Una pioda pesa: otto piode sono più viaggi, ed è voluto.
2. **Lavorare** (`work()`): servono tutti i materiali posati e gli attrezzi **addosso** (non si consumano). Le ore vanno nel lavoro fino a dove il giocatore può arrivare da solo.
3. **Farsi aiutare** (`add_help()`): le ore di un abitante valgono secondo il mestiere e contano per chi le ha date (`HouseState.help_hours`: il gioco sa chi ti ha aiutato e a cosa).

### Lavori che da soli non si finiscono

`min_help_hours` sono le ore che **devono** venire da un aiuto: le piode qualcuno te le deve passare, la canna fumaria uno la infila dal tetto e uno la tiene da sotto. Il giocatore può fare al massimo `hours − min_help_hours`; poi il lavoro resta in `NEEDS_HELP` finché qualcuno non viene. L'aiuto in più del minimo toglie lavoro al giocatore: chi è benvoluto finisce prima.

## 4. I dieci lavori

| Parte | Lavoro (`id`) | Materiali | Attrezzi | Ore (di cui aiuto) | Dopo | Dà | Del mestiere |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Tetto | Rinforzare i travetti (`tetto_travi`) | 4 assi, 2 chiodi | martello, sega | 6 (2) | — | riparo 30% | Ernesto ×1,5, Tóni e Ottavio ×1,2 |
| Tetto | Rimettere le piode (`tetto_piode`) | 8 piode, 1 calce | martello | 8 (3) | travetti | riparo 70% | Tóni ×1,5, Ottavio ×1,3, Ernesto ×1,2 |
| Finestre | Raddrizzare gli scuri (`finestre_scuri`) | 2 assi, 1 chiodi, 4 cardini | martello, cacciavite | 3 | — | tepore 10% | Ernesto ×1,3 |
| Finestre | Mettere i vetri (`finestre_vetri`) | 4 vetri, 1 mastice | cacciavite | 4 | — | tepore 30% | Don Livio ×1,3 (le finestre della chiesa le stucca lui) |
| Stufa | Rifare la canna fumaria (`stufa_canna`) | 2 tubi da stufa, 1 calce | secchio, martello | 3 (1) | travetti | tepore 20% | Gigi ×1,3, Tóni ×1,2 |
| Stufa | Rifare il focolare (`stufa_focolare`) | 6 mattoni, 1 calce | martello | 4 | canna | tepore 40% | Tóni e Gigi ×1,2 |
| Letto | Costruire il telaio (`letto_telaio`) | 4 assi, 1 chiodi | sega, martello | 3 | — | riposo 40% | Ernesto ×1,5 |
| Letto | Fare un pagliericcio nuovo (`letto_materasso`) | 4 paglia, 2 tela | — | 2 | telaio | riposo 60% | Ines ×1,4, Rosa e Ottavio ×1,2 |
| Acqua | Cambiare i tubi marci (`acqua_tubi`) | 3 tubi, 2 guarnizioni | chiave inglese | 4 (1) | — | acqua 60% | Gigi ×1,4 |
| Acqua | Montare il rubinetto nuovo (`acqua_rubinetto`) | 1 rubinetto, 1 guarnizione | chiave inglese, cacciavite | 2 | tubi | acqua 40% | Gigi ×1,4 |

In tutto 39 ore di lavoro, di cui almeno 7 da un aiuto, e 55 pezzi di 14 materiali. Chi non è del mestiere rende 0,6 (`RenovationHelp.UNSKILLED`); i bambini (sotto i 14 anni) non danno una mano.

### I materiali

Gli attrezzi ci sono già tutti (`martello`, `sega`, `cacciavite`, `chiave_inglese`, `secchio`). I **14 materiali** sono oggetti col tag `materiale` (dal 06/12/2026): `asse`, `chiodi`, `pioda`, `vetro`, `mastice`, `cardine`, `tubo_stufa`, `mattone`, `calce`, `tubo`, `guarnizione`, `rubinetto`, `paglia`, `tela`. Li crea `tools/modelli/genera_oggetti.py` (una riga per oggetto in `CATALOGO`, categoria "materiale", con il suo modello); i prezzi sono in `data/economia/prezzi.tres` (da 1 € la guarnizione a 15 € il rubinetto, 237 € per tutta la casa a prezzo di listino). Vanno tutti in tasca; quelli piccoli si impilano (chiodi, cardini, guarnizioni), assi, piode e tubi da stufa occupano una casella l'uno. Foto con `tools/foto/materiali.tscn`. Un lavoro nuovo che chiede un oggetto non ancora fatto lo scrive in `AWAITED_ITEMS` di `tools/build_renovation.gd`: il test fallisce se un lavoro chiede un oggetto che non c'è e non è in quell'elenco.

Dove si trovano (da mettere nel mondo con `tools/modelli/genera_paese.py`, quando tocca a lui):

| Dove | Cosa |
| --- | --- |
| Negozio della Pina | chiodi, vetro, mastice, cardini, calce, guarnizioni, rubinetto, tela, tubi (le cose grosse arrivano con la corriera: un favore, come le patate) |
| Ernesto | assi (le sega lui dalla legna: gliele compri, te le fa per favore, o gli porti la legna) |
| Ottavio, Tóni | paglia |
| Banco del fabbro alla miniera | tubi da stufa, mattoni |
| Attorno alla casa | quattro piode cadute (ci sono già nel modello: diventano oggetti); le altre dalla pietraia sul sentiero della miniera o da Tóni |

Così per finire la casa bisogna passare da quasi tutto il paese, comprare, barattare, chiedere favori. O rubare: le assi di Ernesto sono nel suo cortile, e il paese se ne accorge come di ogni altro furto.

## 5. L'aiuto degli abitanti

Chiedere una mano è un **favore** come quelli che ci sono già (scheda 6): niente comanda il corpo dall'alto.

1. Si può chiedere solo quando serve: materiali tutti posati e lavoro non finito (`RenovationHelp.askable()` mette in cima i lavori che da soli non si finiscono).
2. L'abitante dice sì o no come per ogni favore: intesa minima `help_rapport` e la percentuale di `Persuasion.favour_chance()`; chi ce l'ha con te no (`GrudgeTalk`). I bambini no.
3. Se dice sì gli nasce un **obiettivo** (`RenovationHelp.favour()`, id `aiuto_casa_<lavoro>`, `about` = giocatore): un passo solo, l'azione `visita` che tutti hanno, per `help_session` ore tra le 8 e le 18, **a casa del giocatore** (campo nuovo `GoalStep.at_place`). L'agenda lo mette nel primo buco libero; ha tre giorni di tempo.
4. Se ci va e ci resta, l'obiettivo riesce: `WorldHouse.on_goal()` conta le sue ore (`help_session` × quanto rende) nel lavoro. Se ha avuto di meglio da fare, un bisogno urgente o la **porta chiusa a chiave** (un abitante non entra in una casa chiusa: va lasciata aperta), il favore scade e il lavoro resta dov'era.
5. Ogni mente conosce i dieci favori dalla nascita (`WorldHouse.teach()`): così un aiuto promesso sopravvive a un salvataggio.

Più avanti (sezione 7, C3): chi ha poca intesa può venire **a pagamento** (`Money.pay()`), chi ti ha aiutato se lo ricorda e se lo aspetta ricambiato, e l'aiuto vale di più se anche il giocatore è lì a lavorare.

## 6. Cosa dà una casa sistemata

Quattro effetti da 0 a 1 (`RenovationRules.level()`), somma dei lavori finiti; `comfort()` è la media ("casa sistemata al 45%").

| Effetto | Viene da | A cosa servirà (C4) |
| --- | --- | --- |
| `riparo` | tetto | con la pioggia dentro non ci si bagna; gli oggetti lasciati in casa non si rovinano |
| `tepore` | finestre, stufa | la stufa si può accendere; di notte e d'inverno il sonno rende di più |
| `riposo` | letto | quanto rende un'ora di sonno a casa |
| `acqua` | tubi, rubinetto | acqua pulita: bere e lavarsi a casa rendono come alla fontana |

Oggi gli effetti si **calcolano e si vedono in F3**, ma non cambiano ancora i bisogni: il materasso e il rubinetto di oggi funzionano come prima. Collegarli è il passo C4, insieme ai mobili, per non cambiare l'equilibrio dei bisogni del giocatore due volte.

Quando un lavoro finisce `WorldState` emette `house_job_done(job_id)`: è l'aggancio per il modello della casa che cambia, il suono, l'avviso a schermo e la voce in paese.

## 7. Pezzi e ordine

| Sigla | Cosa | Stato |
| --- | --- | --- |
| C1 | Regole, dati, stato salvato, aiuto come favore, F3, test (questa PR) | fatto (06/12/2026) |
| C2 | I 14 materiali come oggetti (`genera_oggetti.py`) con i prezzi | fatto (06/12/2026) |
| C2b | **Fatto (22/12)**: i materiali nel paese (dispensa della Pina, assi di Ernesto, mattoni e tubi alla miniera, paglia in cascina, piode dietro la casa) e gli attrezzi della zia nella sua credenza (`genera_paese.py`) | fatto |
| C3 | **Fatto (06/12)**: il cantiere nel gioco (cavalletto in casa, E apre la finestra dei lavori: posa i materiali, lavora un'ora col tempo che passa); "Mi darebbe una mano?" tra le chiacchiere come favore, con la percentuale; pagina **Casa** nel taccuino. Senza toccare i file dei dialoghi | fatto |
| C3b | Un punto per ogni parte della casa al posto del cavalletto unico, l'animazione del lavoro, aiuto pagato, battute per abitante sull'aiuto | dopo S6 dei segreti e con le piante nuove (0.10) |
| C4 | Gli effetti sui bisogni (sonno, acqua, freddo, pioggia), stufa accendibile; il modello della casa che cambia a ogni lavoro (varianti di tetto, scuri, vetri in `genera_case.py`) | con la 0.10 (case e stanze): stesso generatore |
| C5 | Il paese che ne parla: un lavoro finito è un fatto (`RumorBus.report()`), chi ha aiutato lo racconta, il regista conta la casa nel polso (coesione) | dopo C3 |
| poi | Lavori in più (cantina, orto, porta, imbiancare), mobili da costruire, aiutare gli altri con le loro case | dopo la 1.0, se piace |

## 8. Agganci con il resto della 0.11

- **Debiti e prestiti** (il quaderno della Pina): i materiali cari (rubinetto, vetri) sono il primo motivo per comprare a credito.
- **Due mani e trascinare** (scheda 3): assi, piode e tubi da stufa sono lunghi o pesanti; se diventano ingombranti si portano uno alla volta, e il conto dei pezzi non cambia.
- **Favori ricambiati** (schede 6 e 8): chi ti ha aiutato sul tetto ha un motivo per chiederti qualcosa.
- **Segreti**: il ricatto è una leva anche qui ("mi dai una mano col tetto, e io non ho visto niente").

## 9. Salvataggio e debug

- Sezione `casa` (ordine 58): `HouseState.to_dict()`. Un salvataggio senza la sezione si carica con la casa com'era all'inizio. I modelli non si salvano: vengono dai dati. Un lavoro tolto dai dati lascia righe orfane che nessuno legge; uno nuovo parte da zero.
- F3: "Casa della zia: 3/10 lavori · riparo 30% · tepore 10% · riposo 100% · acqua 0% · prossimo: … · hanno dato una mano: ernesto, gigi".
- Test: `tests/unit/test_renovation.gd` (dati ben formati e uguali a quelli su disco, materiali a pezzi, attrezzi, lavori che aspettano, lavori che da soli non si finiscono, aiuto che passa dall'agenda, porta chiusa, salvataggio via JSON).
