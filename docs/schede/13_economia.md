# Scheda 13 — L'economia del paese (release 0.5)

Scritta il 01/12/2026. L'economia serve alla vita degli abitanti, non a fare del gioco un gestionale: i soldi sono un'altra cosa che un abitante pesa con il suo carattere e i suoi rapporti, come i ricordi e gli obiettivi.

## Decisioni dell'utente

- **Soldi = euro interi in tasca** (`AgentState.money`), non monete come oggetti. Il baratto resta possibile accanto ai soldi.
- Tre tipi di oggetti (scheda 11, 2g): chi compra roba unica o riconoscibile d'altri lo capisce; la roba anonima si vende senza domande.

## E1 — Soldi, prezzi e affari col giocatore (fatto)

| Pezzo | Dove | Cosa fa |
| --- | --- | --- |
| Listino | `data/economia/prezzi.tres` (`PriceList`) | Prezzo per oggetto o per tag, cose che non si vendono (ricordi, chiavi, soldi), soldi di partenza di ognuno |
| `Prices` | `sim/economy/prices.gd` | Prezzo base, `tradable()`, `starting_purse()` |
| `Money` | `sim/economy/money.gd` | `pay(da, a, euro)`: **l'unica porta dei soldi** (R6); `give_start()` alla registrazione in `WorldState` |
| `Appraisal` | `sim/economy/appraisal.gd` | Quanto vale per lui: fame, obiettivo fermo (`needed_for_goal`), roba che usa, roba che ha già, gusti; tirchio o generoso (`greed`); sconto agli amici e rincaro a chi non piace (`regard_factor`); niente affari sotto `MindMemory.GRUDGE`; non vende quello che gli serve né l'ultimo boccone; nessuno compra funghi velenosi |
| `Deal` | `sim/economy/deal.gd` | La trattativa: prezzo detto, limite che non dice (`give_room` dal carattere e dalla stima), pazienza (`patience_of`), controfferta a metà strada, offerte da ridere, baratto come offerta |
| `Trade` | `sim/economy/trade.gd` | Chiude l'affare con `Inventory.transfer()` e `Money.pay()`, passa la proprietà (`owner_id`), il resto in soldi se il baratto vale di più e lui è onesto, un po' di buonumore |
| `TradeTalk` | `sim/dialogue/trade_talk.gd` | Le righe "Cosa vende?…" / "Le vendo una cosa…", la merce col prezzo, offerte, baratto, "Lascia stare"; frasi scritte (`PhraseActs.BUY` / `SELL` / `OFFER`, cifra in `Claim.amount`); roba d'altri rifiutata, la sua fa partire la sfida; ricordi `traded_with` e `lowballed` |

Vende dalle tasche e dai suoi mobili nel luogo dove si trova (`WorldState.stock_of()`). I soldi si vedono nell'inventario (Tab) e in F3.

Il mini-modello delle frasi non conosce ancora i tre atti del commercio: li riconoscono le parole chiave e `ModelReader` non li sovrascrive. Da fare al prossimo riaddestramento: modelli di frase in `tools/frasi/genera_frasi.py`, righe in `prova_a_mano.tsv`, poi togliere l'eccezione in `ModelReader`.

## E2 — I mestieri (fatto, dopo lo 0.4)

Fatto senza toccare `tools/build_npcs.gd` (lo modifica anche il thread degli abitanti nuovi, 0.7): spese e guadagni sono **righe del listino**, cercate per id dell'azione.

- **Spese** (`PriceList.action_costs`, `action_payees`): il pranzo all'osteria (8 €), un bicchiere o la briscola (3 €), le carte del giovedì (2 €) vanno a Rosa; la spesa (10 €) esce dal paese (andrà alla bottega quando arriva chi la tiene, 0.7). Rosa all'osteria sua non paga.
- **Mestieri** (`PriceList.wages`, abitante → azione → euro ogni volta che la fa): Ottavio munge (latte e formaggio), Ernesto spacca legna e intaglia, Giulia lavora da remoto, Don Livio dice messa (le offerte), Rosa cucina, serve e porta la posta. In una settimana di prova (`test_village_day.gd`) nessuno resta al verde e l'osteria incassa.
- **Chi paga** lo decide `Livelihood` (`sim/economy/livelihood.gd`): `NpcAction.is_available()` chiede `affordable()` (senza soldi niente extra; il mangiare e la spesa si fanno lo stesso), `NpcAction.start()` chiama `settle()` (paga con `Money.pay()`, incassa il mestiere; se mancano soldi dà quello che ha e perde umore, `BROKE_MOOD`). I soldi vanno all'`AgentState` di chi incassa, da `WorldContext.agents`.
- **Soldi di partenza**: gli abitanti li ricevono in `NpcMind.from_definition()`, il giocatore in `WorldState.register_agent()`.
- **Lavoretti pagati**: portare a un abitante l'oggetto che gli manca per un obiettivo (`GoalTalk`, riga "Ti ho portato questo") adesso si paga: `Livelihood.pay_for_errand()` dà quanto lo pagherebbe comprandolo (`Appraisal.bid`), se ha i soldi e non ce l'ha con te. Situazione facoltativa `obiettivo_aiuto_pagato` (`{soldi}`).
- **Borseggio dei soldi**: nelle tasche aperte c'è "Prendi i soldi (X €)" (`ui/inventory_screen.gd`). Regole in `TheftRules.attempt_money()` (come un oggetto leggero, `MONEY_WEIGHT`), il furto da notare ha chiave `MONEY_KEY` e oggetto `soldi`; il corpo passa da `Character.steal_money()` → `Money.pay()`.

Ancora da fare:
- ~~Debiti tra abitanti e prestiti; "segnare sul conto" all'osteria per chi è al verde.~~ Fatto il 06/12/2026 (0.11): vedi `docs/sistemi/oggetti_ed_economia.md`, "Debiti e prestiti". Restano le righe del dialogo per il giocatore.
- I soldi nel salvataggio (0.6, #110): fatto. `AgentState.money` si salva con l'agente (giocatore e menti), il furto dei soldi da notare con `stolen_items` (prova in `test_livelihood.gd`).
- Il mini-modello delle frasi riaddestrato con gli atti del commercio (oggi solo parole chiave).
