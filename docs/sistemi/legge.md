# La legge: l'appuntato, le multe e la cella

Scheda di progetto: [`docs/schede/15_legge.md`](../schede/15_legge.md). Passo N8 della 0.7.

## Chi fa rispettare la legge

L'appuntato **Salvatore Cuccurullo** (`data/npcs/cuccurullo.tres`, da `tools/build_npcs.gd`), sopra la caserma (`casa_cuccurullo`). È l'autorità perché lavora in caserma (`workplaces = {caserma: appuntato}`): `Justice.officer()` sceglie il primo vivo che lavora lì. Il sindaco riceve le denunce dei morti quando l'appuntato non c'è (`LawRules.authority()`), ma non arresta nessuno. Morto l'appuntato, nessuno multa e nessuno arresta.

## Cosa sa

Solo quello che sa la sua mente, come ogni abitante: i ricordi visti o sentiti dire (voci, denunce, chi corre a dirgli di un morto). Per muoversi un fatto deve essere **credibile**: visto, o sentito con affidabilità da `Justice.MIN_RELIABILITY` (0,55) in su. I **sospetti** non contano (`Justice.SUSPICIONS`: `missing_item`, "in giro c'era lui quando è sparita la roba"). Nemmeno la **legittima difesa** (`Justice.self_defense()`): minacciare o picchiare chi ti aveva attaccato per primo, al massimo un'ora prima (`SELF_DEFENSE_HOURS`), non è un fatto da cella; mandarlo a terra o ammazzarlo sì. Chi ha cominciato si vede da `Memory.started()`, la prima volta del fatto (`MemoryStore.add()` tiene l'ora dell'ultima in `game_time` e la prima in `first_time`).

## Il caso (`sim/law/justice.gd`, `Justice`)

`Justice.case_for(mente, colpevole, dopo, età)` mette insieme i fatti ancora da pagare:

| Fatti | Sanzione |
| --- | --- |
| stramberie (`Offense` grado ODD) | niente (c'è `ExplainTalk`) |
| bravate (NUISANCE) | multa di 10 € l'una |
| furti (THEFT) | multa di 25 € l'uno |
| bestie ferite, esplosioni / bestie ammazzate | multa di 40 / 80 € |
| minacce, botte, a terra, quasi ammazzato, ammazzato **una persona** | cella: 3, 6, 10, 24, 72 ore (`ARREST_HOURS`) |
| evasione (`escaped_cell`) | 6 ore in più |

Se la vittima è un bambino le ore raddoppiano e la **cauzione** non c'è; non c'è nemmeno per "quasi ammazzato" e "ammazzato". In una volta al massimo 96 ore. Chi non ha i soldi della multa va in cella per un'ora ogni 10 €. Il giocatore e gli abitanti si possono arrestare; i bambini no, l'appuntato nemmeno.

`Justice.next_culprit()` sceglie chi inseguire: prima gli arresti, poi le multe più alte.

## Lo stato (`sim/law/law_book.gd`, `LawBook`, in `WorldState.law`)

- `pursuit` e `pursuit_since`: chi sta inseguendo e da quando.
- `settled`: fino a che ora ognuno ha già pagato. I fatti di prima non contano più; lo stesso fatto rifatto dopo conta di nuovo (`MemoryStore.add()` tiene l'ora dell'ultima volta).
- `retry_at`: dopo `Justice.GIVE_UP_HOURS` (3) senza raggiungerlo lascia perdere, e ci riprova dopo `RETRY_HOURS` (4).
- `jailed`: chi è in cella, fino a quando, con quanta cauzione all'ora.

Si salva nella sezione `legge` (ordine 55, `autoload/world_save.gd`). In F3: "Legge: insegue giocatore da 0,4 h · in cella: gigi (ancora 3 h)".

## Il giro (`autoload/world_law.gd`, `WorldLaw`, in `WorldState.policing`)

1. `check()` a ogni tick della mente dell'appuntato, se è sveglio, in piedi e non in cella: apre il caso più pesante.
2. Il corpo (`actors/npc/npc_law.gd`, `NpcLaw`) sa dov'è il colpevole **solo se lo vede**: il giocatore con la sua percezione (`Awareness`), un abitante a vista libera entro 16 m, chiunque a meno di 3 m. Se non lo vede va a guardare dove l'ha visto l'ultima volta, poi dove è successo il fatto più grave e a casa sua (`WorldLaw.search_points()`); finiti i posti fa la sua vita finché non rinuncia. Quando lo vede ci va; entro `CALL_DISTANCE` (12 m) grida `legge_alt` e corre.
3. A `REACH` (1,8 m) `confront()`: multa pagata con `Money.pay()` (i soldi vanno allo Stato, ricordo `fined`), oppure `jail()`: il giocatore viene portato al luogo `cella`, un abitante ci va da solo (`NpcLaw.jailed()` ce lo tiene), la porta `cella_caserma` si chiude e la serratura `cella` (`data/locks/cella.tres`) scatta. Ricordo `arrested` (soggetto l'appuntato) per lui, l'arrestato e chi vede.
4. `update()` ogni fotogramma: chi ha finito esce (`release()`: se in cella non resta nessuno la porta si apre, altrimenti l'appuntato lo porta fuori, giocatore o abitante, e lo si ritrova in caserma); se la porta si apre o la serratura cede con qualcuno dentro è un'**evasione**: i conti di prima tornano aperti e nasce il fatto `escaped_cell` (grado NUISANCE, "un evaso"), che l'appuntato sa subito. Una serratura forzata resta rotta (`LockRegistry.break_lock()`): al prossimo arresto l'appuntato la fa aggiustare (`LockRegistry.repair()`) prima di chiudere, così la cella torna a tenere. Le battute `legge_rilascio` e `legge_evaso` le dice solo se è sveglio e in caserma.

## Uscire dalla cella

- aspettare (anche facendo passare il tempo dal menu di pausa);
- la **cauzione**: E sulla porta della cella da dentro, `BAIL_PER_HOUR` (15 €) per ogni ora che resta (`WorldLaw.pay_bail()`, testo `bail_hint()`);
- scassinare la porta (F): si esce, ma si è evasi;
- da fuori, dalla parte dell'ufficio, la serratura si gira a mano: si può far uscire un altro (anche questo è un'evasione per chi era dentro).

## Battute

Situazioni di frasario facoltative con ripiego in `Justice.LINES`: `legge_alt`, `legge_multa` ({fatto}, {multa}), `legge_multa_niente`, `legge_arresto` ({fatto}, {ore}), `legge_rilascio`, `legge_evaso`. L'appuntato le ha tutte nella sua voce (`tools/build_voices.gd`).

## Dopo

Sequestro delle sostanze (scheda 16, S5), interrogatori nel dialogo, un'autorità di valle se l'appuntato muore.
