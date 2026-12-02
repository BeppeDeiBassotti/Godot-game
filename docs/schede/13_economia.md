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

## E2 — I mestieri (dopo che lo 0.4 è in main)

Tocca le azioni e le giornate degli abitanti (`tools/build_npcs.gd`), gli stessi file dei bisogni dello 0.4: per questo viene dopo.

- `NpcAction.cost` / `earns`: un bicchiere all'osteria costa a chi beve e va a Rosa; la spesa (`restocks_pantry`) costa; Ottavio vende formaggio, Ernesto la legna, Giulia le foto. Chi resta senza soldi rinuncia (una `Consideration` sui soldi) e ci sta male.
- Lavoretti pagati per il giocatore: un favore (`NpcDefinition.favours`) può avere una paga.
- Borseggiare i soldi (le tasche mostrano anche gli euro, `TheftRules` come per gli oggetti).
- Debiti tra abitanti (il ricordo `debts` esiste già) e prestiti, come intenzione sociale.
- I soldi nel salvataggio (0.6): `AgentState.money` è un intero, si salva con l'agente.
