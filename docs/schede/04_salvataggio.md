# Scheda 4 — Salvataggio

Stato: **fatta la prima parte** (01/12/2026, release 0.6 semplice): S2 e S3 con un registro di sezioni (`sim/save/`, regola in `CLAUDE.md`, sezione "Salvataggio"), F5/F9, salvataggio automatico ogni 6 ore e menu iniziale. Restano: salva/carica nel menu di pausa, porte (S-b), munizioni nel caricatore, natura e animali, migrazioni vere. Sotto la proposta originale.

## In breve

- Si salva **solo la simulazione** (`sim/`): menti, oggetti, case, orologio. Il paese (modelli, luci, navmesh) si ricarica dalla scena e poi ci si "versa sopra" lo stato salvato. È la regola R8.
- Un file di testo (JSON) per salvataggio, in `user://salvataggi/`, con un **numero di versione** per poter leggere i salvataggi vecchi dopo un aggiornamento.
- Si salva da soli quando si dorme, ogni tanto, e all'uscita.
- Il salvataggio arriva per ultimo, ma **costa poco solo se ci si prepara da subito**: ogni classe nuova delle altre tre schede nasce già capace di salvarsi.

## Cosa c'è già

| Classe | `to_dict()` | `from_dict()` |
| --- | --- | --- |
| `ItemInstance`, `ItemRegistry`, `LockRegistry`, `Awareness` | sì | sì |
| `Household`, `AgentCondition` | sì | **no** |
| `NpcMind`, `Need`, `MemoryStore`, `Memory`, `Relationship`, `Secret`, `Inventory`, `AgentState`, `FirearmState`, `DirectorLogic`, `GameTime`, `AnimalBrain` | **no** | **no** |

## 1. Cosa si salva

| Pezzo | Contenuto | Note |
| --- | --- | --- |
| Intestazione | versione del formato, versione del gioco, data vera, giorno e ora di gioco, minuti giocati | mostrata nell'elenco dei salvataggi |
| Orologio | ore di gioco totali | `GameClock` / `GameTime` |
| Casualità | `seed` e `state` di `WorldState.rng` | così dopo il caricamento il mondo prosegue uguale |
| Oggetti | tutto `ItemRegistry`: id, tipo, padrone, condizione, storia, prossimo id | c'è già |
| **Dove sta** ogni oggetto | "nell'inventario di X", "nel contenitore Y", "in braccio a Z", "per terra a (x, y, z) girato così" | vedi debito S-a |
| Agenti (giocatore e NPC) | inventario, mani e schiena, `arms`, `condition` (salute, ferite, fiato), posizione, direzione | la posizione è del corpo, ma si copia in `AgentState` al momento di salvare |
| Menti | carattere vivo (`Personality.to_dict()`, che la deriva sposta) e la sua deriva (`CharacterDrift.to_dict()`), ultima reazione (`Reaction.to_dict()`), bisogni, soddisfazione, azione in corso (id, tempo passato, luogo scelto), ricordi, relazioni (con ostilità), percezione, allerta, segreti, furti da notare | l'azione si salva per **id** (`NpcAction.id`), non come oggetto (R7) |
| Case | `Household` intero | |
| Serrature | `LockRegistry` | c'è già |
| Contenitori | l'inventario di ciascuno, per id | |
| Porte | aperta o chiusa, per `door_id` | vedi debito S-b |
| Regista | storylet già scattati, tempi di attesa | `DirectorLogic` |
| Voci | tempi di attesa delle conversazioni | `RumorBus` |
| Natura | cosa è nato dove e quando, animali (posizione, salute, stato del cervello) | |
| Armi | colpi nel caricatore, per id dell'oggetto | `FirearmState` |
| Morti | chi, quando, come | scheda 2 |

**Non si salva**: modelli, navmesh, suoni, interfaccia, gesti a metà (un colpo o uno scasso in corso si annulla), oggetti in volo (si salvano dove sono, fermi).

## 2. Formato

```json
{
  "format": 1,
  "game_version": "0.3",
  "saved_at": "2026-12-05T21:14:00",
  "clock": { "total_hours": 187.5 },
  "rng": { "seed": 1234, "state": 987654321 },
  "items": { "next_uid": 412, "items": [ ... ] },
  "world_items": [ { "uid": 57, "pos": [12.5, 0.4, -3.0], "rot": [0, 1.57, 0] } ],
  "agents": { "player": { ... }, "ernesto": { ... } },
  "minds": { "ernesto": { ... } },
  "households": { "casa_ernesto": { ... } },
  "locks": { ... },
  "containers": { "comodino_rosa": { ... } },
  "doors": { "porta_casa_rosa": true },
  "director": { ... },
  "nature": { ... }
}
```

Regole per scrivere `to_dict()` (valgono da oggi per ogni classe nuova):

| Tipo | Come si scrive | Perché |
| --- | --- | --- |
| `StringName` | stringa | JSON non lo conosce; al ritorno `StringName(...)` |
| `Vector3` | `[x, y, z]` | |
| `enum` | **il nome** come stringa, non il numero | se un domani si aggiunge un grado in mezzo (es. "Aggredisce"), i vecchi salvataggi non si sfasano |
| Chiavi di `Dictionary` numeriche | JSON le rende stringhe: riconvertire con `int(k)` | errore tipico e silenzioso |
| Numeri interi | JSON li rilegge come decimali: riconvertire con `int()` | idem (`uid`, contatori) |
| Riferimento a un altro oggetto | il suo **id** (R7) | mai annidare lo stesso oggetto due volte |
| Risorse di `data/` | solo l'id; al caricamento si ricarica il `.tres` | i modelli non hanno stato (R5) |
| Valori derivati | non si salvano | es. la capacità dell'inventario si ricalcola dallo zaino |

`from_dict()` usa sempre `d.get("campo", valore_predefinito)`: un salvataggio vecchio a cui manca un campo deve caricarsi lo stesso.

## 3. Chi fa cosa

- **Ogni classe di `sim/`** sa salvare se stessa (`to_dict` / `from_dict`).
- **`WorldState`** raccoglie: `to_dict()` chiama i registri e le menti; `from_dict()` li ricostruisce nell'ordine giusto.
- **`SaveSystem`** (autoload, sottile) fa solo i file: elenco dei salvataggi, scrittura, lettura, versione, migrazioni, salvataggio automatico. Nessuna regola di gioco.
- **Le scene** non salvano niente. Dopo il caricamento ogni nodo si riallinea leggendo lo stato: l'NPC si sposta dove dice il suo `AgentState`, la porta si apre se `doors` dice aperta, la stufa si accende.

### Scrittura sicura

Si scrive prima `nome.json.tmp`, poi si rinomina sopra il file vero, tenendo il precedente come `nome.json.bak`. Se il gioco si chiude a metà scrittura, il salvataggio vecchio resta intero.

### Caricamento, in ordine

1. Carica la scena del paese come per una partita nuova (i corpi e i contenitori si registrano da soli).
2. Legge il file, controlla `format`, applica le migrazioni.
3. Orologio e casualità.
4. Oggetti (`ItemRegistry`), poi serrature.
5. Inventari: agenti, braccia, contenitori (sostituiscono il contenuto iniziale messo dalla scena).
6. Oggetti per terra: **toglie tutti i `Pickup` della scena** e ricrea quelli del file. Le fonti che si riformano (`item_spawner.gd`) ripartono dai loro tempi salvati.
7. Menti (bisogni, ricordi, relazioni, azione in corso), case, regista, natura.
8. Corpi: ogni personaggio e animale viene spostato dove dice lo stato; chi è morto non viene creato (o viene creato a terra).
9. Segnale `WorldState.loaded`: porte, luci, stufe, interfaccia si riallineano.

"Nuova partita" passa dal punto 1 e basta: è lo stesso percorso, senza file.

### Versioni

`format` sale di 1 ogni volta che cambia la forma del file. Per ogni salto, una piccola funzione `migrate_1_to_2(data)` in `autoload/save_migrations.gd`. Un salvataggio più **nuovo** del gioco viene rifiutato con un messaggio chiaro.

## 4. Quando si salva

- **Da solo**: quando il giocatore va a dormire, ogni 6 ore di gioco (6 minuti reali), e all'uscita dal menu. Un file `automatico.json`.
- **A mano**: 3 caselle dal menu di pausa (il menu di pausa non c'è ancora: nel frattempo F5 salva e F9 carica, solo in sviluppo).
- Non si salva durante un dialogo, con una finestra aperta o a mezz'aria.

## 5. Debiti da chiudere prima (da aggiungere alla tabella di `docs/ARCHITETTURA.md`)

| # | Problema | Regola |
| --- | --- | --- |
| D1 | Bisogni e soddisfazione ancora in `NpcMind`, non in `AgentState` (già in tabella) | R1, R2 |
| D8 | `relationship_with()` crea relazioni vuote anche solo leggendo (già in tabella) | R7 |
| D11 | `world/stufa.gd` tiene il fuoco acceso nel nodo | R1 |
| S-a | Gli oggetti per terra esistono solo come nodi `Pickup`: la simulazione non sa dove sono. Serve un registro `WorldState.world_items` (id → posizione) aggiornato da `Pickup` quando si ferma | R1, R8 |
| S-b | `world/porta.gd` tiene "aperta" nel nodo (`_open`). Va in `sim/`, accanto alle serrature (`LockRegistry` o un piccolo `DoorRegistry`) | R1 |
| S-c | `Character._after_busy` è una `Callable`: va bene perché è nel corpo, ma nessun gesto lungo deve lasciare stato in `sim/` a metà | R8 |
| S-d | `enum` salvati come numero (`Household.key_habit`, `Relationship.hostility`): passare al nome | scheda, punto 2 |
| S-e | Stato nato con i dialoghi e i legami (schede 11 e 12), ancora senza `to_dict()`: `Relationship.attraction`, `chemistry`, `evenings`; `NpcMind.told_player`, `challenged`, `seen_clues`, `bonds_day`; le voci sentite dal giocatore (`PlayerKnowledge.rumors`, serve `Memory.to_dict()`); `recent_tics` delle voci | R8 |

## Test

- `test_save_roundtrip.gd` (il più importante): costruisce un paese a mano, simula 3 giorni, `to_dict()`, crea un mondo nuovo, `from_dict()`, `to_dict()` di nuovo: i due dizionari devono essere **identici**.
- `test_save_determinism.gd`: dopo il caricamento, 24 ore di simulazione nei due mondi con lo stesso seme danno lo stesso risultato.
- `test_save_json.gd`: passaggio da testo JSON vero (scopre chiavi numeriche e interi diventati decimali).
- `test_save_migration.gd`: un file vecchio in `tests/fixtures/save_v1.json` si carica ancora.
- Un test per ogni classe che riceve `to_dict` / `from_dict`, nella PR che li aggiunge.
- `tools/ci/controlla_avvio.sh`: aggiungere un giro salva → carica → controlla che non ci siano errori.

## Come si spezza in PR

| PR | Contenuto | Quando |
| --- | --- | --- |
| S0 | **Regola, non codice**: ogni classe nuova di `sim/` ha `to_dict`/`from_dict` con le regole del punto 2 e un test di andata e ritorno | da subito, in tutte le PR delle schede 1–3 |
| S1 | Debiti: D1, D8, D11, S-a, S-b, S-d | appena possibile, anche in parallelo: lo può fare il thread di revisione |
| S2 | `to_dict`/`from_dict` per le classi che mancano + `WorldState.to_dict()` + i test di andata e ritorno, **senza file** | dopo S1; si può fare a pezzi |
| S3 | `SaveSystem`: file, versione, scrittura sicura, salvataggio automatico, F5/F9, caricamento in ordine, segnale `loaded` | dopo S2 |
| S4 | Natura e animali, caselle manuali, migrazioni, giro in CI | dopo S3 e quando c'è un menu di pausa |

## Da decidere più avanti (non blocca)

- **Salvataggi liberi o uno solo?** In un gioco dove le azioni hanno conseguenze (e forse morti definitive), poter ricaricare a piacere le svuota. Proposta: automatico + 3 caselle manuali adesso; una "modalità paese vero" con un solo salvataggio si aggiunge in un pomeriggio.
