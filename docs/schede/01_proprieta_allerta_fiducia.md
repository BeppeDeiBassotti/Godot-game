# Scheda 1 — Proprietà, allerta e fiducia

Stato: **proposta** (30/11/2026). Si costruisce sulla percezione della PR #23 (`sim/perception/`, sezione 6 di `docs/ARCHITETTURA.md`).

## In breve

- **Proprietà**: ogni casa, stanza, contenitore e oggetto ha un padrone e un *livello di accesso*. Entrare, aprire o prendere dove non si può è un'**offesa**, ma solo se qualcuno lo vede o se ne accorge dopo.
- **Allerta**: ogni NPC ha uno stato generale "sono tranquillo / in guardia / sto cercando / allarme" che sale con rumori, porte forzate, cose sparite, sconosciuti in casa. Un NPC in allerta vede meglio, chiude a chiave, va a controllare.
- **Fiducia**: il numero che già esiste nella relazione (`Relationship.trust`) decide quanto un NPC ti lascia fare in casa sua e quanto ti tiene d'occhio. Vale anche tra NPC.

Niente di tutto questo rifà raggi o distanze: si legge `Awareness` e si alza `Hostility` (regola della sezione 6).

## Cosa c'è già

| Pezzo | Dove | Cosa manca |
| --- | --- | --- |
| Bussare, ospiti, intrusi in casa | `VisitRules` (`sim/property/`), `NpcMind.knocks` / `guests`, `Relationship.intrusions`, `NpcDoorVisit` | le stanze (oggi conta tutta la casa), avvertimento con qualche secondo per uscire |
| Padrone di un luogo | `PlaceInfo.owner_id` | livello di accesso, stanze |
| Padrone di una casa, porta, chiave | `Household`, `LockRegistry` | |
| Padrone di un contenitore | `WorldState.containers` | reazione a chi lo apre |
| Padrone di un oggetto | `ItemInstance.owner_id`, `history` | "è un furto?" in un posto solo |
| Casa dalla posizione | `Character.current_house`, `is_indoor` | la stanza |
| "Mi sono accorto di te" | `Awareness` per bersaglio | stato generale di allerta |
| Reazione a gradi | `Hostility`, solo per il borseggio | tutte le altre offese |
| Furto notato dopo ore | `NpcMind.stolen_items`, `TheftRules.newly_noticed()`, `HomeTheft` (casa e contenitori, sospetto su chi era in casa, porta chiusa per 3 giorni) | il campo `from` dice da dove; manca "chi era in zona" fuori casa |
| Fiducia | `Relationship.trust` (−100..100) | usata solo dalle voci |

## 1. Proprietà

### Dati

Nuova cartella `sim/property/`.

```gdscript
# sim/property/access.gd
class_name Access
enum Level {
	PUBLIC,     ## piazza, osteria in orario, chiesa
	GUESTS,     ## ingresso e cucina di una casa: ci entri se il padrone ti fa entrare
	PRIVATE,    ## camera da letto: solo con molta fiducia
	FORBIDDEN,  ## la cantina di Ernesto: mai, nemmeno gli amici
}
```

**Stanze.** Oggi `genera_paese.py` conosce già la pianta di ogni casa. Deve scrivere anche `data/terreno/stanze.json` (come fa `valle.py` con `valle.json`): per ogni stanza un id (`casa_rosa_camera`), la casa, il padrone, il livello di accesso e una scatola (centro + misure). In `sim/world/rooms.gd` una classe pura `Rooms` risponde a `room_at(position) -> RoomInfo` con un semplice "il punto è dentro la scatola?". Così è testabile senza scena (R1, R11) e segue la casa se la si sposta (R12, R13).

Il corpo aggiunge `Character.current_room` accanto a `current_house`, calcolato nello stesso controllo periodico (R9).

**Contenitori e oggetti** non cambiano: hanno già il padrone. Si aggiunge solo `access` al contenitore (il comodino è `PRIVATE`, la credenza `GUESTS`).

### Regole pure: `sim/property/property_rules.gd`

```gdscript
## Può stare qui senza che sia un'offesa?
static func may_enter(room: RoomInfo, agent_id: StringName, trust: float, hour: float, owner_home: bool, invited: bool) -> bool
## Prendere questo oggetto è un furto per chi guarda?
static func is_theft(item: ItemInstance, taker_id: StringName, from_owner: StringName) -> bool
## Può aprire questo contenitore senza offendere?
static func may_open(container_owner: StringName, access: Access.Level, agent_id: StringName, trust: float) -> bool
```

Soglie di fiducia (numeri di partenza, da regolare giocando):

| Cosa | Fiducia minima del padrone verso di te |
| --- | --- |
| Entrare nelle stanze `GUESTS` col padrone in casa e la porta aperta | 0 |
| Restare in casa `GUESTS` quando il padrone esce | 40 |
| Entrare nelle stanze `PRIVATE` | 60 |
| Aprire un contenitore `GUESTS` (credenza, frigo) | 50 |
| Aprire un contenitore `PRIVATE` | 80 |
| Qualsiasi cosa `FORBIDDEN` | mai |

Di notte (padrone a letto) le stanze `GUESTS` valgono come `PRIVATE`.

### Le offese: un elenco solo

Oggi `Hostility.reaction_to_theft()` conosce solo il borseggio. Si generalizza con un elenco di offese e la loro **gravità** (0..100), che si somma alla rabbia già calcolata da `Hostility.anger()`:

```gdscript
# sim/property/offense.gd
class_name Offense
const SEVERITY := {
	&"trespass_guests": 10,   # in casa senza permesso
	&"trespass_private": 25,
	&"trespass_forbidden": 45,
	&"open_container": 20,
	&"carry_owned_item": 30,  # visto con in mano una cosa non tua
	&"steal": 35,             # visto mentre la prendi (il borseggio di oggi)
	&"pick_lock": 40,
	&"force_lock": 50,
	&"throw_at": 40,          # scheda 3
	&"draw_weapon": 45,       # scheda 2
	&"assault": 70,
	&"shoot": 90,
	&"kill": 100,
}
```

`Hostility.reaction_to_theft(p, affection, thefts_seen)` diventa `Hostility.reaction_to(offense, p, affection, repeats)`; la vecchia funzione resta come scorciatoia per non rompere i chiamanti.

**Unica porta (R6):** `WorldState.report_offense(offender_id, offense, victim_id, place, item_uid)`. Fa tre cose:

1. per ogni NPC che in quel momento ha `Awareness.detected` sul colpevole (i testimoni): calcola la reazione e chiama `Hostility.raise()`;
2. chiama `RumorBus.report()` con il fatto, così diventa ricordo e poi voce;
3. alza l'allerta dei testimoni (punto 2).

Chi non è la vittima reagisce in base all'affetto per la vittima: un amico si arrabbia quasi quanto lei, un estraneo si limita a ricordare e raccontare.

Le violazioni di domicilio non scattano al primo passo: prima l'NPC **avverte** ("Cosa ci fai qui?", situazione di frasario `intruso`, con battuta di ripiego) e dà qualche secondo per uscire. Solo dopo diventa un'offesa. È un tempo di attesa in ore di gioco, non un evento per tick (R10).

### Cose che spariscono da casa

Si estende il meccanismo dei furti dalle tasche. `Inventory.transfer()` è già l'unica porta degli oggetti: quando un oggetto con padrone esce da un contenitore o da una casa di quel padrone per mano di un altro, `WorldState` lo annota in `mind.stolen_items` del padrone (stessa struttura di oggi, più il campo `from`). Il padrone se ne accorge quando torna a casa e passa del tempo vicino a quel contenitore, come già fa per le chiavi (`LockRules.missing_keys`). Se in quel periodo ha visto qualcuno in casa (`Awareness.last_seen_hour` + `known_in_house`), sospetta di lui; altrimenti di chi ha meno fiducia tra quelli visti in zona.

Questo apre una possibilità da sandbox: **mettere un oggetto rubato nelle tasche o in casa di un altro** per farlo accusare. Tecnicamente è `Inventory.transfer()` nel verso opposto, con le stesse regole di rischio di `TheftRules`.

## 2. Allerta

`Awareness` risponde a "mi sono accorto di *te*?". L'allerta risponde a "quanto sono in guardia *in generale*?".

```gdscript
# sim/perception/alertness.gd
class_name Alertness
enum State { CALM, WARY, SEARCHING, ALARMED }
var level: float = 0.0            # 0..1, scende da sola in ore di gioco
var cause: StringName = &""       # &"noise", &"missing_item", &"forced_lock", &"intruder", &"gunshot", &"body"
var stimulus_place: Vector3       # dove andare a guardare
var stimulus_hour: float = -1.0
func raise(amount: float, why: StringName, where: Vector3, now: float) -> void
func tick(delta_hours: float) -> void
func to_dict() -> Dictionary      # R8
```

Vive in `NpcMind.alertness`. La alzano, tutte passando da porte che esistono già:

| Stimolo | Da dove arriva | Quanto |
| --- | --- | --- |
| Rumore di scasso o forzatura | `WorldState.make_noise()` | medio / alto |
| Sparo | `make_noise()` con raggio su tutto il paese | massimo |
| Oggetto lanciato che cade | `make_noise()` (scheda 3) | basso: è il modo di distrarre |
| Sconosciuto visto in una stanza dove non può stare | `report_offense()` | medio |
| Si accorge che manca qualcosa | `newly_noticed()` | medio, dura un giorno |
| Trova una serratura rotta | `LockRegistry.is_broken()` passando | alto |
| Sente la voce "c'è un ladro in paese" | `RumorExchange` | basso, ma dura giorni |
| Vede un corpo a terra | percezione di un altro bersaglio (scheda 2) | massimo |

Effetti:

- **Vede e sente meglio**: `PerceptionRules.attention()` moltiplicata fino a ×1,5.
- **Va a controllare**: negli stati `SEARCHING` e `ALARMED` la mente sceglie un'attività `controllare` verso `stimulus_place` (un `NpcAction` normale con una `AlertConsideration`, R3: niente codice speciale). Chi è poco coraggioso (impulsività bassa) invece si chiude in casa.
- **Cambia abitudini**: finché l'allerta è sopra una soglia, la casa si comporta come `KeyHabit.ALWAYS_LOCKED` e la chiave sotto lo zerbino viene ritirata. Torna normale dopo qualche giorno tranquillo.
- **Meno pazienza**: il tempo di avvertimento prima che una violazione diventi offesa si accorcia.

**Percepire altri NPC e i corpi.** `actors/npc/perception.gd` oggi misura solo il giocatore. Si aggiunge un giro più lento (1 volta al secondo) sugli altri personaggi vicini, che chiama lo stesso `mind.awareness_of(id)`. Serve perché un NPC possa essere testimone di ciò che fa un altro NPC e possa trovare qualcuno a terra.

## 3. Fiducia

Il numero c'è già e resta uno solo (`Relationship.trust`). Cambia cosa lo muove e cosa sblocca.

**Cosa sblocca** (oltre alla tabella degli accessi sopra):

- quanto ti **tiene d'occhio**: sotto 0 ti segue con lo sguardo e ti viene dietro in casa sua (stimolo di attenzione più alto); sopra 40 si rimette a fare le sue cose;
- fiducia ≥ 70: ti **presta** oggetti suoi (portarli via non è furto finché li riporti entro qualche giorno);
- fiducia ≥ 85: ti dice dov'è la **chiave di scorta**.

Le confidenze e i segreti a voce sono del thread dei dialoghi: qui si espone solo una funzione `TrustRules.allows(what, trust)` che anche loro possono leggere.

**Cosa la muove** (in `sim/property/trust_rules.gd`, valori di partenza):

| Fatto | Fiducia |
| --- | --- |
| Riporti un oggetto che gli mancava | +15 |
| Restituisci un prestito in tempo | +8 |
| Sei rimasto solo in casa sua e non manca niente (una volta al giorno) | +3 |
| Ti trova dove non dovevi essere | −10 |
| Ti scopre a rubare (c'è già) | −40 |
| Sente una voce credibile su un tuo furto | −(affidabilità × 20) |
| Prestito non restituito | −25 |
| Lo aggredisci | −80 |

Gli aumenti hanno un tetto giornaliero (R10), come `PlayerTalk.gain_affection()`.

**Tra NPC**: le stesse funzioni, con id diversi. Rosa che perde il portafoglio dopo una visita di Giulia abbassa la fiducia verso Giulia. È questo che permette al giocatore di cambiare il paese senza parlare.

## Modalità debug (F3)

Pannello completo: stanza in cui sei e se puoi starci, stato di allerta di ogni NPC con la causa, fiducia verso di te, offese viste nelle ultime ore.

## Test (in `tests/unit/`)

- `test_rooms.gd`: punto dentro/fuori dalle scatole, stanza giusta per i luoghi noti.
- `test_property_rules.gd`: tabella degli accessi per fiducia, ora e padrone in casa.
- `test_offense.gd`: stessa offesa, caratteri diversi, reazioni diverse; il testimone amico della vittima.
- `test_alertness.gd`: sale, scende in ore di gioco, sceglie di controllare, cambia l'abitudine con la chiave.
- `test_trust_rules.gd`: tetto giornaliero, prestito restituito e no.
- `test_village_day.gd` resta verde: una settimana senza giocatore non deve produrre offese tra NPC.

## Come si spezza in PR

| PR | Contenuto | Tocca i file caldi |
| --- | --- | --- |
| A1 | Stanze (`stanze.json`, `Rooms`, `current_room`), `Access`, `PropertyRules`, F3 | `genera_paese.py`, `character.gd` |
| A2 | `Offense`, `Hostility.reaction_to()`, `WorldState.report_offense()`, avvertimento all'intruso, cose che spariscono da casa | `hostility.gd`, `world_state.gd`, `npc.gd` |
| A3 | `Alertness`, attività `controllare`, abitudini con la chiave, percezione degli altri NPC | `npc_mind.gd`, `perception.gd`, i 5 `.tres` degli NPC |
| A4 | `TrustRules`: prestiti, chiave di scorta, quanto ti tiene d'occhio, fiducia tra NPC, incastrare qualcuno | `relationship.gd`, `theft_rules.gd` |

Ogni classe nuova nasce con `to_dict()` / `from_dict()` (vedi scheda 4).

## Da decidere più avanti (non blocca)

- Il GDD dice "nessun indicatore di sospetto"; la PR #23 ne ha aggiunto uno su richiesta. L'allerta si aggancia a quello stesso indicatore o resta solo nelle reazioni?
- Esiste un'autorità fuori dal paese (carabinieri a valle) o il paese si fa giustizia da solo? Per ora: da solo.
