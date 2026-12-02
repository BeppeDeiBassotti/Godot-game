# Oggetti ed economia

Regole di design già decise e dove sta il codice: oggetti e inventario, barra rapida, mani, chiavi e serrature, i tre tipi di oggetti, soldi e commercio.
Spostato qui da `CLAUDE.md` (revisione dopo la 0.6). Chi cambia uno di questi sistemi aggiorna questo file nella stessa PR.

## Oggetti

Il tipo è un `ItemDefinition` in `data/items/<id>.tres` (nome, peso, scena, tag); ogni oggetto del mondo è un'istanza unica (`ItemInstance`) con id dato da `WorldState.items` (`ItemRegistry`), proprietario, stato e storia. Si spostano solo con `Inventory.transfer()` / `Inventory.consume()`. Un oggetto nel mondo è un `RigidBody3D` con `world/items/pickup.gd` e `definition` impostata. L'inventario sta nell'`AgentState` (in `sim/`, registrato in `WorldState.agents`): il corpo `Character` ne tiene solo il riferimento, la mente dell'NPC lo vede (`mind.agent`). Le azioni possono usare oggetti: `pick_up_item` + `pick_up_limit`, `consumes_item` (Ernesto intaglia la legna che raccoglie).

## Barra rapida

Dove: `sim/inventory/hotbar.gd`, `Hotbar` in `AgentState.hotbar`.

6 posti che indicano oggetti dell'inventario (non li contengono: peso e caselle li conta l'`Inventory`). Un oggetto nuovo va da solo nel primo posto libero (gli zaini no), uno che esce lascia il posto a un altro dello stesso tipo; `assign()` scambia i posti. Tasti 1–6 e rotellina/Q in `actors/player/hands.gd` (`select_hotbar`, `cycle`); la disegnano `ui/hud.gd` e l'inventario.

## Inventario a caselle e mani

Senza zaino si hanno `AgentState.BASE_SLOTS` caselle e `BASE_WEIGHT` kg; uno zaino (`ItemDefinition.extra_slots` / `extra_weight`, es. `data/items/zaino.tres`) indossato sulla schiena li aumenta. Tre posti (`AgentState.SLOT_MAIN`, `SLOT_OFF`, `SLOT_BACK`): un oggetto sta in un posto solo, solo gli zaini vanno sulla schiena, uno zaino pieno non si toglie. Si impugna con `Character.equip(item, slot)` (vale per giocatore e NPC); il modello mostra l'oggetto nei punti d'aggancio `Presa`, `PresaL`, `Schiena`. Il giocatore lo fa dalla finestra Tab (`ui/inventory_screen.gd`), che blocca i comandi con `player.lock_controls(&"inventario", true)`.

## Chiavi e serrature

Ogni serratura è un `LockDefinition` in `data/locks/<id>.tres` (proprietario, luogo, chiusa all'inizio, difficoltà); lo stato vivo è in `WorldState.locks` (`LockRegistry`: `is_locked`, `set_locked`, `can_unlock(agent, id)`, `is_broken`). Un id mai registrato è una porta senza serratura. Una chiave è un `ItemDefinition` con `opens_lock` (`data/items/chiave_<lock_id>.tres`); una copia l'ha il proprietario (`NpcDefinition.starting_items` / `Character.starting_items`), l'altra è in un contenitore di casa. Porte e contenitori (scene del thread dei modelli) hanno `lock_id`; i contenitori si registrano con `WorldState.register_container(id, inventory, place_id, owner_id)` (l'`Inventory` ha owner_id = id del contenitore) e si aprono con `Player.show_container()`. Le azioni sono in `Character` (valgono per tutti): `use_lock(target)` (tasto F) chiude/apre con la chiave, scassina con un attrezzo di `LockRules.PICK_TOOLS` o forza con uno di `LockRules.FORCE_TOOLS`; `copy_key()` vicino a un luogo con tag `&"fabbro"`. Scasso e forzatura fanno rumore (`WorldState.make_noise`): chi è nel raggio ricorda "qualcuno ha forzato la serratura". Un NPC a casa si accorge delle sue chiavi mancanti (`LockRules.missing_keys`, verbo `&"missing_key"`).

## Tre tipi di oggetti

Dove: `sim/property/ownership.gd`, `Ownership`, scheda 11 sezione 2g.

`Ownership.kind(def)` dai tag: `UNIQUE` (`UNIQUE_TAGS` o una chiave: tutti capiscono di chi è), `ANONYMOUS` (`ANONYMOUS_TAGS`: nessuno lo reclama, salvo chi sa già del furto), `COMMON` (il resto: dipende da `Ownership.attachment(owner, def)`, ricavato da quello che il padrone fa, `uses()`, o scritto in `NpcDefinition.attachments`). Chi deve sapere se qualcuno riconosce una cosa chiede `Ownership.recognises(asker, item)` (lo fa `Challenge.recognises()`); se il padrone si accorge che manca, `Ownership.notices_missing()` (lo fa `HomeTheft.newly_noticed()`). Un oggetto nuovo prende il tipo dai suoi tag: un tag nuovo va in una delle due liste.

## Economia

Dove: `sim/economy/`, scheda `docs/schede/13_economia.md`.

Soldi = euro interi in `AgentState.money` (scelta dell'utente), mossi solo da `Money.pay()`; i soldi di partenza li dà `WorldState.register_agent()` dal listino `data/economia/prezzi.tres` (`PriceList`: prezzi per oggetto e per tag, `not_for_sale_tags`, `purses`). Il prezzo base è `Prices.base()`; quanto vale per un abitante lo dice solo `Appraisal` (`want`, `greed`, `regard_factor`, `will_deal`, `sells`, `ask`, `bid`), la trattativa è un `Deal` (limite e pazienza dal carattere) e l'affare lo chiude `Trade.close()` (oggetto, soldi, proprietà). Nel dialogo passa da `TradeTalk` (aiutante di `DialogueSession`, righe `DialogueOption.Kind.TRADE` con `trade_op`; frasi scritte con `PhraseActs.BUY` / `SELL` / `OFFER` e `Claim.amount`; vende anche dai suoi mobili lì, `WorldState.stock_of()`: la dispensa dell'osteria è `credenza_osteria`, di Rosa, riempita da `CONTENUTI["osteria"]` in `genera_paese.py`; un mobile fuori casa con un padrone va in `PADRONI`). Ricordi `traded_with`, `lowballed`. Situazioni facoltative `commercio_*` con ripiego in `TradeTalk.LINES`. Un prezzo nuovo è una riga nel listino; una cosa nuova che cambia quanto vale un oggetto per qualcuno è un caso in `Appraisal.want()`. **Mestieri** (E2): quanto costa o rende un'azione lo dice il listino (`action_costs`, `action_payees`, `wages`, per id dell'azione) e lo applica solo `Livelihood` (`sim/economy/livelihood.gd`): `affordable()` in `NpcAction.is_available()` (senza soldi niente extra, il mangiare sì), `settle()` in `NpcAction.start()` (i soldi vanno all'`AgentState` di chi incassa, da `WorldContext.agents`), `pay_for_errand()` quando il giocatore porta quello che manca per un obiettivo. Un mestiere nuovo è una riga in `wages`, non codice. Un bambino non paga niente e tra marito e moglie non ci si paga (Gigi all'osteria di Rosa): `cost_of()` torna zero. Borseggio dei soldi: `TheftRules.attempt_money()` → `Character.steal_money()`.
