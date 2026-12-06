# Architettura di Pianvecchio: le regole per aggiungere funzioni

Questo documento dice **dove va il codice nuovo e come deve parlare con quello che c'è**, così che le funzioni future (percezione, furti, salvataggio, dialoghi, lavori sulla casa) si possano aggiungere senza riscrivere tutto.

`CLAUDE.md` dice *come* scrivere il codice (stile, test, Git). Questo documento dice *dove* metterlo e *perché*. Se i due sembrano in contrasto, vale questo documento per l'architettura e `CLAUDE.md` per lo stile; poi si sistema il punto in contrasto.

Lo tiene aggiornato il thread di revisione. Chiunque cambi una regola lo scrive qui nella stessa PR.

---

## 1. Il quadro in una figura

```
  data/  (.tres)                 sim/  (RefCounted)                     scene (Node)
  ─────────────                  ──────────────────                     ────────────
  NpcDefinition    ──copia──▶    NpcMind (stato vivo di un NPC)  ◀─legge─  actors/npc  (corpo)
  NpcAction, Need                Inventory, ItemInstance          ◀─legge─  actors/player
  PhraseBook                     Relationship, Memory                     world/  (luoghi, oggetti)
  (in futuro ItemDefinition)     WorldContext (foto del mondo)            ui/     (debug, prompt)
        ▲                                 ▲
        │ modelli condivisi,              │ stato salvabile e testabile
        │ MAI modificati a runtime        │
                                autoload/: GameClock, WorldState, RumorBus, Director, SaveSystem
                                (la colla: tengono il registro, fanno i tick, emettono segnali)
```

Tre strati, con una regola per capire dove va una cosa:

| Domanda | Se la risposta è sì, va in |
| --- | --- |
| È un **modello** che l'editor deve poter modificare (un tipo di oggetto, un NPC, una frase)? | `data/` (`.tres`) + la classe `Resource` in `sim/` |
| Va **salvata** nel salvataggio, oppure un **NPC ci deve ragionare sopra**? | `sim/` (stato vivo) |
| È qualcosa che si **vede, si sente o si tocca** (movimento, animazione, fisica, input, interfaccia)? | `actors/`, `world/`, `ui/` |
| Collega le parti tra loro o tiene un registro globale? | `autoload/` (sottile) |

**La regola più importante:** lo stato di gioco vive in `sim/`. I nodi lo *leggono* e mandano *intenzioni*, ma non ne sono i padroni. Se un dato vive solo dentro un nodo, l'IA non lo vede, il salvataggio non lo trova e i test non lo possono controllare.

---

## 2. Le regole (numerate, per poterle citare nelle revisioni)

### R1. Lo stato vive in `sim/`, i nodi tengono solo un riferimento

Bisogni, soddisfazione, inventario, relazioni, ricordi, azione in corso: tutto in oggetti di `sim/`. Un nodo (`Character`, `Npc`, `Player`) può tenere un **riferimento** a quell'oggetto, ma non lo crea per conto suo in `_ready()` in un modo che il resto del gioco non può raggiungere.

Perché: un NPC deve poter decidere "vado a prendere la legna *se non ne ho già*". Se l'inventario sta solo nel nodo, la mente non lo vede.

### R2. Giocatore e NPC sono lo stesso tipo di "agente"

L'utente ha deciso che giocatore e NPC condividono azioni, bisogni e inventario. Quindi in `sim/` ci deve essere **un'unica parte comune** che entrambi hanno (id, bisogni, soddisfazione, inventario). Per gli NPC ci si aggiunge il cervello (`NpcMind`: utility, memoria, relazioni); per il giocatore il cervello sono tastiera e mouse.

Forma attuale:

```gdscript
# sim/agent_state.gd
class_name AgentState
extends RefCounted
var id: StringName              # &"player", &"ernesto", ...
var needs: Dictionary = {}      # StringName -> Need
var satisfaction: float = 70.0
var inventory: Inventory
```

`NpcMind` ha un `AgentState` (`mind.agent`), il giocatore ne ha uno registrato in `WorldState.agents`, e `Character` riceve quello giusto invece di crearsi un `Inventory` da solo. Bisogni e umore si calcolano lì (`decay_needs()`, `update_satisfaction()`, `satisfaction_target()`, `lowest_need()`); `mind.needs` e `mind.satisfaction` sono scorciatoie verso lo stesso stato, non una copia. Per dare i bisogni al giocatore basta riempire `needs` del suo `AgentState` e chiamare le stesse due funzioni a ogni passo di tempo.

### R3. Tre livelli di "azione", ognuno al suo posto

| Livello | Esempi | Dove | Chi lo usa |
| --- | --- | --- | --- |
| **Azione fisica** | camminare, saltare, raccogliere, posare, impugnare | `Character` (`actors/character/`) | giocatore e NPC |
| **Attività** | bere, dormire, intagliare, mangiare all'osteria | `NpcAction` (`data/` + `sim/actions/`): luogo, durata, cosa soddisfa, animazione | oggi solo NPC; in futuro anche il giocatore |
| **Decisione** | "ho sete e la fontana è vicina, vado" | `Consideration`, `NpcMind.choose_action()` | solo NPC |

Una nuova azione fisica va in `Character`. Una nuova attività è un nuovo `NpcAction` in un `.tres`, non codice. Quando il giocatore dovrà bere alla fontana, la fontana gli offrirà **la stessa attività** che usano gli NPC (stesso `satisfies`, stessa animazione) applicata al suo `AgentState`. Non si scrive un "bere del giocatore" separato.

### R4. I tipi stanno in `data/`, le istanze in `sim/`

- **Tipo**: "la mela", "la legna", "Ernesto". È un `.tres` condiviso: nome, peso, scena, tag. Non cambia mai durante il gioco.
- **Istanza**: "questa mela, raccolta da Rosa alle 10". Vive in `sim/`, ha un id unico, un proprietario e una storia.

Per gli oggetti serve quindi un `ItemDefinition` (`data/items/*.tres`) e `ItemInstance` deve riferirsi al suo tipo per id, invece di copiarsi nome e peso. `Pickup` esporta solo il tipo. Così aggiungere un oggetto = aggiungere un `.tres` e una scena, e un domani si potrà dire "la mela soddisfa la fame" in un solo posto.

### R5. Le risorse condivise non hanno stato

`NpcAction`, `Need` (il modello), `DialogueLine`, `PhraseBook`, `NpcDefinition` sono condivisi tra tutti. **Non si scrive mai un campo su di loro a runtime.** Tutto ciò che riguarda un NPC preciso (luogo scelto, tempo passato, oggetto da prendere) va nella mente o nel corpo di quell'NPC.

Esempio corretto già nel codice: `NpcMind.current_target` tiene il luogo scelto, invece di scriverlo dentro l'`NpcAction`. Se una risorsa deve diventare "viva", la si duplica come fa `NpcMind.from_definition()` per i `Need`.

### R6. Ogni tipo di cambiamento passa da una sola porta

| Cambiamento | Unica porta |
| --- | --- |
| Una serratura si chiude, si apre o si rompe | `LockRegistry.set_locked()` / `break_lock()` (in `WorldState.locks`), con le regole di `LockRules` |
| Una porta si apre o si chiude, una stufa si accende | il nodo (`world/porta.gd`, `world/stufa.gd`) lo scrive in `WorldState.fixtures` (`FixtureStates`, `sim/world/fixture_states.gd`), che si salva nella sezione `mobili`; un mobile nuovo con uno stato fa lo stesso |
| Un rumore che gli NPC possono sentire | `WorldState.make_noise()` (ricordo via `RumorBus.report()` per chi è nel raggio) |
| Dei soldi passano da una tasca a un'altra | `Money.pay()` (`sim/economy/money.gd`); un affare intero (oggetto + soldi + proprietà) passa da `Trade.close()` |
| Un debito nasce, cresce o viene saldato | `DebtRules.put_on_tab()` / `lend()` / `repay()` / `forgive()` sul `DebtBook` (`WorldState.debts`); i soldi li muove comunque `Money.pay()`. I fatti (`left_unpaid`, `paid_back`, `lent_money`) li riporta `WorldDebts` |
| Un oggetto cambia mano o finisce per terra | `Inventory.transfer()` (o `Inventory.consume()` se viene distrutto: mangiato, bruciato, intagliato) |
| Un personaggio impugna un oggetto o si mette lo zaino | `AgentState.equip()` / `AgentState.unequip()` |
| Succede un fatto che qualcuno può ricordare | `RumorBus.report()` |
| Qualcuno bussa o viene trovato in casa d'altri | `WorldState.knock_on_door()` / `WorldState.report_intrusion()` (regole in `VisitRules`) |
| Qualcuno prende roba di un NPC (da terra o da un contenitore) | `Character.took_item()` → `WorldState.report_item_taken()` (regole in `HomeTheft`) |
| Qualcuno ruba dalle tasche di un NPC | `Character.steal_from()` (regole in `TheftRules`, poi `Inventory.transfer()`) |
| Un personaggio viene colpito (pugno, arma, carica di un animale) | `Character.take_hit()` (zona e danno in `CombatRules`, salute in `AgentCondition.take_damage()`) → `WorldState.report_hit()` (reazioni in `Assault`, ricordo con `RumorBus.report()`) |
| Uno sparo o un'esplosione | `WorldState.report_shot()` (segnale `noise_made` come ogni rumore; chi vedeva il tiratore ricorda lui, gli altri "qualcuno"; una raffica è un fatto solo una volta, regole in `Gunfire`). Il danno di un'esplosione passa da `Explosion.at()` (`world/combat/esplosione.gd`) → `take_hit()` di ognuno nel raggio, quanto in `BlastRules` |
| Una bestia viene ferita o uccisa | `Animal.take_hit()` → `WorldState.report_animal_hit()` (fatto contro il padrone con `AnimalHarm`; un animale con nome morto resta morto in `AnimalRegistry.kill()`) |
| Un abitante muore (per sempre) | `WorldState.kill()` (aiutante `WorldCombat`: la mente esce da `minds` e va in `dead_minds`, `DeathRegistry`, lutto e piani cancellati con `Mortality.on_death()`); ci arrivano sia `report_hit()` (colpo mortale) sia le ferite non curate (`AgentCondition.update()`, controllate da `WorldCombat.watch_the_fallen()`) |
| Un moribondo viene soccorso | `Character.rescue()` (giocatore e NPC) → `WorldState.rescue()` (chi accorre lo sceglie `Mortality.rescuer_for()`, in `mind.rescuing`) |
| Un NPC si accorge di qualcuno | `Awareness.update()` / `alert()` nella sua mente (`mind.awareness_of(id)`) |
| Un NPC non riesce a raggiungere la meta | `NpcNavigation` (rimedi di `StuckTracker`), poi `WorldState.report_stuck()` + `NpcMind.path_blocked()` |
| Un NPC cambia luogo | `WorldState.set_npc_place()`, col luogo ricavato dalla posizione (R9) |
| Un NPC reagisce a qualcosa (nuvoletta e faccia) | `ReactionRules.react()` (o `after()` / `watch()`), che sceglie anche cosa mostrare |
| Il carattere di un NPC cambia | `CharacterDrift.update()` (una volta al giorno, dentro il `tick`) |
| Un bisogno del corpo arriva a zero (fame, sete, vescica) | `NeedRules.hardship()` (da `AgentState.decay_needs()`, per giocatore e abitanti) |
| Il giocatore usa un mobile per un bisogno (letto, rubinetto, gabinetto) | `UsableFixture.interact()` (`world/mobile_uso.gd`) → `WorldState.player_doing` = la stessa `NpcAction` degli abitanti, applicata da `NeedRules.step()` |
| La casa della zia avanza (materiali posati, ore di lavoro, aiuto di un abitante) | `RenovationRules.deliver()` / `work()` / `add_help()` (`sim/house/`), chiamate da `WorldState.house_works` (`autoload/world_house.gd`); i materiali escono dalle tasche con `Inventory.consume()` |
| Il tempo scorre | `GameClock` |

Perché: quando arriverà la percezione (milestone 3), basterà agganciarla a queste porte per sapere *chi ha visto cosa*. Se un oggetto si sposta con `items.append()` diretto, il furto non verrà mai notato. Mai modificare `inventory.items` o `mind.memory` dall'esterno.

### R7. Riferimenti per id, non per oggetto, in tutto ciò che si salva

Dentro `sim/`, un'informazione che va salvata indica le altre cose **per id** (`StringName` o `int`), non tenendo l'oggetto o il nodo: relazioni per `npc_id`, proprietario di un oggetto per id, luogo per `place_id`. Mai un `Node` dentro `sim/`.

Gli id devono essere **stabili tra un salvataggio e l'altro**. Un contatore `static var` che riparte da 1 a ogni avvio non va bene: l'id va dato da un registro che lo salva insieme al resto (per gli oggetti: `WorldState.items`, un `ItemRegistry`).

L'id del giocatore è `&"player"`: usarlo sempre dalla costante `AgentState.PLAYER_ID` invece di riscriverlo a mano in ogni file.

### R8. Ogni classe di `sim/` deve potersi salvare

Dal 30/11/2026 (regola S0 della scheda 4): **ogni classe nuova di `sim/` nasce con `to_dict()` / `from_dict()`** e un test di andata e ritorno, seguendo il formato della scheda (enum per nome, riferimenti per id, `d.get(campo, predefinito)`).

Il salvataggio (milestone 5) salverà solo `sim/` e ricostruirà le scene. Quindi chi aggiunge una classe con stato in `sim/` pensa subito a come trasformarla in un `Dictionary` e ritorno (`to_dict()` / `from_dict()`). Non è obbligatorio scriverle subito, ma è obbligatorio **non rendere impossibile scriverle**: niente nodi, niente `Callable` salvate come stato, niente dati che esistono solo nella scena.

### R9. Il luogo di un personaggio si ricava da dove si trova

Il luogo attuale si calcola dalla **posizione**, non da dove il personaggio *vuole* andare: `PlaceLocator.place_at()` (`sim/world/`, chiamato da `WorldState.place_at()`) dà la meta se ci è arrivato, altrimenti il luogo più vicino entro il raggio, altrimenti nessuno. Così chi fa un'azione senza luogo in piazza risulta in piazza, e chi si allontana per raccogliere un oggetto non risulta più sul posto. `npc.gd` lo scrive a ogni passo con `WorldState.set_npc_place()`. Vale anche per il giocatore, quando servirà (per la casa c'è già `Character.current_house`).

### R10. I tick non sono eventi

La mente "pensa" ogni 0,5–2 secondi reali. Tutto ciò che deve succedere **una volta** (una conversazione, una voce raccontata, un saluto) non va scatenato a ogni tick: serve un tempo di attesa in ore di gioco (es. "con la stessa persona al massimo una chiacchierata ogni ora"). Allo stesso modo, un'azione del giocatore che si può ripetere premendo un tasto (parlare, regalare) deve avere un effetto che non cresce all'infinito se si preme di continuo.

### R11. Casualità e tempo solo da fonti controllate

In `sim/`: casualità solo da un `RandomNumberGenerator` passato come argomento (`ctx.rng`), tempo solo in ore di gioco (`ctx.hour`, `ctx.total_hours()`). Mai `randf()`, `Time.get_ticks_msec()` o `OS` in `sim/`. Così i test simulano giornate intere in modo ripetibile.

### R12. I file generati non si toccano a mano

Sono generati da uno strumento: `assets/modelli/*.glb` (da `tools/modelli/*.py`) e `actors/character/character_model.tscn` (da `tools/build_character_model.gd`). Per cambiarli si cambia il generatore e si rigenera, e si fanno entrare **generatore e risultato nella stessa PR**. Un ritocco fatto nell'editor si perde alla prossima rigenerazione.

### R13. I luoghi e gli oggetti si mettono nelle scene con i loro mattoncini

- Un luogo = `Marker3D` + `world/place_marker.gd` (`place_id`, `tags`, orari).
- Un oggetto raccoglibile = scena con `RigidBody3D` + `world/items/pickup.gd`.
- Un edificio = istanza del `.glb` (che ha già la sua collisione) + i `Marker3D` dei luoghi che offre (letto, tavolo, fontanella), così gli NPC sanno dove andare. Nel paese lo fa `tools/modelli/genera_paese.py`: i punti interni vengono da `arreda_casa()` e seguono la casa se la sposti.
- Ogni cosa con una collisione statica che gli NPC devono aggirare va **sotto il nodo `Navigazione`** di `world/paese.tscn`: la navmesh si cuoce da lì all'avvio.

Niente logica di gioco dentro i modelli importati.

---

## 3. File "caldi": come lavorare in più thread senza pestarsi i piedi

Alcuni file li toccano quasi tutti. Sono la prima causa di conflitti:

| File | Rischio | Come comportarsi |
| --- | --- | --- |
| `CLAUDE.md` | ogni PR aggiorna tabella e "Stato attuale" | Aggiungere righe, non riscrivere quelle degli altri. Le regole di architettura nuove vanno qui in `docs/ARCHITETTURA.md`, in `CLAUDE.md` solo un rimando. |
| `world/test_scene.tscn` | file lungo, ogni modifica sposta gli id | Mettere i gruppi nuovi in una **sotto-scena** (es. `world/piazzetta.tscn`, `world/oggetti_prova.tscn`) e istanziarla, invece di aggiungere decine di nodi alla scena principale. |
| `data/npcs/ernesto.tres` | bisogni, azioni, animazioni e aspetto nello stesso file | Una PR alla volta su Ernesto. Se due thread devono cambiarlo, uno aspetta il merge dell'altro. |
| `project.godot` | mappa dei tasti, autoload | Aggiungere i tasti nuovi nella stessa PR della funzione e scriverli nella sezione "Comandi" della descrizione della PR. |
| `autoload/world_state.gd` | registro di tutto | Aggiungere funzioni, non cambiare la firma di quelle esistenti senza aggiornare tutti i chiamanti. |
| `CHANGELOG.md` | ogni PR aggiunge righe in cima | Aggiungere sempre in cima sotto "In arrivo": i conflitti sono banali da risolvere (tenere entrambe le righe). |

**Branch impilati.** Se un lavoro parte dal branch di un'altra PR ancora aperta (es. il corpo degli NPC parte dalla PR degli NPC), va scritto nella descrizione della PR ("da unire **dopo** la #N") e la PR si apre solo quando la base è unita, oppure si apre puntando al branch base.

**Ordine di merge.** Prima le PR che cambiano `sim/` e i dati, poi quelle che ci costruiscono sopra (corpi, interfaccia), per ultime quelle di sola documentazione.

---

## 4. Checklist per una funzione nuova

Prima di scrivere codice:

1. Rileggi la sezione del GDD e questo documento.
2. Decidi per ogni dato nuovo: è un **tipo** (`data/`), uno **stato** (`sim/`) o **presentazione** (scena)? (sezione 1)
3. Se cambia qualcosa che un NPC dovrebbe notare, passa dalla porta giusta (R6).
4. Se è un'azione: è fisica, un'attività o una decisione? (R3)

Prima di aprire la PR:

5. Test in `tests/unit/` per ogni cambiamento in `sim/`, deterministici (R11).
6. Import headless + test verdi + caricamento della scena (`CLAUDE.md`, sezione Test).
7. La modalità debug (F3) mostra il sistema nuovo.
8. `CHANGELOG.md`, la pagina del sistema in `docs/sistemi/`, `CLAUDE.md` ("Stato attuale") e, se cambia una regola, questo documento.
9. Descrizione in italiano con "Come provarla" e, se serve, "Da unire dopo la #N".

---

## 5. Debiti tecnici noti (in ordine di priorità)

Problemi che non bloccano le PR aperte, ma vanno sistemati **prima** delle funzioni indicate, altrimenti quelle funzioni sbattono contro un muro. I debiti D1–D10 della revisione del 29/11/2026 sono tutti sistemati. Quelli sotto vengono dalla revisione del 30/11/2026 e dalla scheda del salvataggio (`docs/schede/04_salvataggio.md`, PR S1).

| # | Problema | Dove | Va sistemato prima di | Regola |
| --- | --- | --- | --- | --- |
| S-a | Gli oggetti per terra esistono solo come nodi `Pickup`: il salvataggio li raccoglie dalla scena (`SaveSystem._save_pickups`), ma la simulazione non sa dove sono. Serve un registro (`WorldState.world_items`, id → posizione). Il registro c'è (`WorldItems`, `sim/items/world_items.gd`, scheda 20): manca collegarlo a `Pickup` e al salvataggio (H5) | `world/items/pickup.gd`, `autoload/world_state.gd` | NPC che cercano oggetti, proprietà | R1, R8 |

Quando un debito viene sistemato, la PR lo toglie da questa tabella.

---

## 6. Percezione: la base per allerta, fiducia e proprietà

La percezione è divisa come il resto (R1, R11):

- **Scena** (`actors/npc/perception.gd`): ogni 0,1 s misura angolo, distanza e muri (raggio fisico) e la luce sul bersaglio (`Character.is_indoor`, luci della casa). Non decide niente.
- **Regole pure** (`sim/perception/perception_rules.gd`): da quei numeri uno stimolo di vista e uno di udito 0..1. Il carattere entra con `attention()` (curiosità).
- **Stato** (`Awareness` in `NpcMind.awareness`, per id): un misuratore che sale con gli stimoli e scende da solo, in ore di gioco. Col solo udito arriva al massimo a "sospettoso". `detected` ha un'isteresi; `known_in_house` dice che sa che sei in casa sua e si cancella quando esci (la casa viene dalla posizione: `Character.current_house`, R9).
- **Reazioni** (`Hostility`): gradi nella `Relationship` (`hostility`, `hostility_hours_left`, `thefts_seen`), che calano nel `tick` della mente. Il corpo (`npc.gd`, `_react_to_player`) li traduce in movimento: fuga, inseguimento, avvertimento, girarsi a guardare.

Chi aggiunge allerta, proprietà o fiducia: legge `Awareness` e `Hostility` invece di rifare raggi e distanze, e alza l'ostilità con `Hostility.raise()`. Per percepire altri NPC o oggetti, la scena misura un altro bersaglio e chiama lo stesso `awareness_of(id)`.

---

## 7. Spostamenti: chi fa cosa

- **Mente** (`NpcMind`): decide *dove* (`current_target`). Non sa niente di percorsi. Se il corpo le dice che la strada è bloccata (`path_blocked()`), lascia perdere quel luogo per un po' e sceglie altro.
- **Regole pure** (`sim/movement/stuck_tracker.gd`): da "vuole camminare" e "posizione" ricava se è fermo e quale rimedio tocca, in ordine. Testabile senza scena.
- **Corpo** (`actors/npc/npc_navigation.gd`): chiede il percorso alla navmesh, lo segue misurando in pianta, gira attorno agli altri (RVO), esegue i rimedi. È l'unico posto dove un NPC può passare attraverso un altro personaggio o essere rimesso sul sentiero.
- **Mondo**: tutto ciò che ha una collisione statica sta sotto `Navigazione` (R13); le porte no (la navmesh ci passa, la porta si apre al passaggio); gli oggetti raccoglibili stanno sullo strato 3 e non fermano nessuno.

Chi aggiunge mobili, porte o luoghi lancia la prova lunga (`tools/ci/prova_movimento.sh`): è lei che dice se gli NPC ci passano davvero.

## 8. Agenda e routine: chi fa cosa

La routine è la base su cui si appoggeranno obiettivi a più passi, ricordi che cambiano le scelte e intenzioni sociali (vedi `docs/schede/05_vita_npc.md`). Per questo l'agenda è un elenco di **voci semplici** che chiunque può allungare, non un copione.

- **Dati** (`Commitment` in `NpcDefinition.schedule`, scritti in `tools/build_npcs.gd`): l'impegno fisso, con azione, alternative, giorni, ora, durata, tolleranza e importanza. È un modello condiviso: non si modifica a runtime.
- **Agenda** (`sim/schedule/agenda.gd`, in `NpcMind.agenda`): le voci di oggi come `Dictionary` salvabili. Dice quanto un'azione "chiama" adesso (`pull()`), tiene il conto del tempo dedicato (`note_progress()`) e chiude le voci con un esito (`resolve()`). Una voce si aggiunge anche al volo con `add()`: è il punto d'ingresso per appuntamenti presi parlando, favori promessi e passi di un piano.
- **Mente** (`NpcMind`): in `choose_action()` l'azione di un impegno aperto prende il punteggio dell'agenda; un bisogno basso passa davanti; all'ora dell'impegno interrompe l'azione in corso. Alla chiusura applica l'esito: `AgentState.add_mood()`, bisogno `scopo`, ricordo `missed`, segnale `commitment_resolved`.
- **Corpo** (`actors/npc/npc_spot.gd`): porta l'NPC alla postazione o al posto a sedere dell'azione (`NpcAction.station`) e lo gira dalla parte giusta. Non decide niente.

Regole: un sistema nuovo che vuole far fare qualcosa a un NPC a una certa ora **aggiunge una voce all'agenda**, non forza `mind.current`. Un sistema nuovo che tocca l'umore usa `add_mood()`, non scrive `satisfaction`.
