# Scheda 3 — Oggetti ingombranti e lancio

Stato: **proposta** (30/11/2026). **Aggiornata il 02/12/2026**: su richiesta dell'utente gli ingombranti si spostano "alla Bethesda", afferrandoli con E tenuto e portandoli davanti a sé come oggetti fisici, non in un inventario `arms` da un posto. È fatto (vedi `docs/sistemi/oggetti_ed_economia.md`, "Afferrare e spostare"): `ItemDefinition.carry = &"ingombrante"`, `GrabRules`, `CharacterGrab`, `AgentState.carrying`, sedie e casse spostabili, roba d'altri portata via = presa, un lancio semplice col clic. Restano da fare il lancio che fa male e fa rumore (L1), le dimensioni dei contenitori (`size`) e il trascinare (L3).

## In breve

- **Lanciare**: tieni premuto il tasto con cui oggi posi un oggetto, e più lo tieni più lontano va. Un oggetto che cade fa **rumore**: serve a distrarre. Uno che colpisce qualcuno fa male ed è un'offesa.
- **Ingombranti**: alcune cose non stanno in tasca. Le **porti a due mani** (cassa, damigiana, sacco) camminando piano e sotto gli occhi di tutti, oppure le **trascini** (un tronco, un mobile, un corpo).
- Tutto resta un `ItemInstance` che si sposta dalle solite porte, così percezione, furti e salvataggio non hanno casi speciali.

## Cosa c'è già

- `Character.drop(item)` posa l'oggetto in mano come `Pickup` (`RigidBody3D`) passando da `Inventory.transfer()`.
- `ItemDefinition` ha peso, scena e tag; `Inventory` ha limiti di peso e caselle.
- `WorldState.make_noise()` avvisa chi è nel raggio.
- `Character.take_hit()` arriverà con la scheda 2.

## 1. Lancio

### Tasto

`drop` (G) cambia così: **tocco breve = posa** come oggi; **tenuto = carica** (fino a 1 secondo) e al rilascio lancia. Nessun tasto nuovo. Una piccola tacca sul mirino mostra la carica.

### Azione fisica (R3) e regole pure

```gdscript
# actors/character/character.gd
func throw_item(item: ItemInstance, charge: float) -> Pickup   # charge 0..1

# sim/items/throw_rules.gd
const MAX_WEIGHT := 8.0                       # kg: oltre, si posa e basta
static func speed(charge: float, weight: float) -> float          # m/s: leggero e carico = lontano
static func impact_damage(weight: float, speed: float, sharp: bool) -> float
static func noise_radius(weight: float, speed: float, loud: bool) -> float
static func breaks(def: ItemDefinition, speed: float) -> bool
```

`throw_item()` fa ciò che fa `drop()` (stessa porta `Inventory.transfer()` verso il mondo), poi dà la spinta al `Pickup` e gli lascia due appunti: chi l'ha lanciato e che è "in volo". L'appunto è temporaneo e vive nel nodo; la traccia duratura è una riga in `ItemInstance.history` (`thrown`, da chi, quando).

### All'impatto (in `world/items/pickup.gd`)

Al primo urto di un oggetto "in volo":

1. **Rumore**: `WorldState.make_noise(punto, ThrowRules.noise_radius(...), &"impact")`. Gli NPC nel raggio alzano l'allerta **verso il punto di caduta**, non verso di te (`Alertness.stimulus_place`, scheda 1): è così che si distrae qualcuno. Se però ti stavano guardando mentre lanciavi, lo sanno.
2. **Se ha colpito un personaggio o un animale**: `take_hit()` con il danno di `impact_damage()` e l'id di chi ha lanciato (scheda 2), più `report_offense(..., &"throw_at", ...)`. Un sasso stordisce, una bottiglia taglia; non è un'arma seria.
3. **Se è fragile e andava abbastanza forte**: si rompe. `Inventory.consume()` lo toglie dal mondo (R6), suono di vetro, rumore doppio. Se conteneva qualcosa (bottiglia di vino) è perso.

### Campi nuovi in `ItemDefinition`

| Campo | Esempio | A cosa serve |
| --- | --- | --- |
| `fragile: bool` | bottiglia, lampada, uova | si rompe all'impatto |
| tag `&"tagliente"` | coltello, cocci | più danno se colpisce |
| tag `&"rumoroso"` | pentola, campanaccio | raggio di rumore più largo |

Gli oggetti sono generati da `tools/modelli/genera_oggetti.py`: i campi si aggiungono lì e si rigenera (R12).

Gli NPC non lanciano, per ora. L'azione è comunque in `Character`, quindi potranno.

## 2. Ingombranti

### Tre modi di portare

Campo nuovo `ItemDefinition.carry`:

| Valore | Esempi | Come si porta |
| --- | --- | --- |
| `&"tasca"` (predefinito) | tutto quello che c'è oggi | inventario a caselle |
| `&"due_mani"` | cassa, damigiana, sacco di patate o di cemento, sedia, secchio pieno, fascina | in braccio, davanti a sé |
| `&"trascina"` | tronco, mobile, carriola, un corpo | si tira per terra |

Più un campo `size` (piccolo / medio / grosso) e `Inventory.max_size`: una damigiana non entra in un comodino, entra in un baule o in cantina.

Servono presto: la casa della zia da sistemare vuole materiali (sacchi, assi, mattoni) che sono tutti di questo tipo.

### A due mani

**Dove sta l'oggetto nella simulazione.** Ogni agente riceve un secondo, piccolo inventario: `AgentState.arms`, un `Inventory` da **un posto solo**, con peso massimo `CARRY_MAX` (40 kg). Prendere in braccio una cassa è `Inventory.transfer(mondo → arms)`, posarla è il contrario. Così:

- resta **una sola porta** per gli spostamenti (R6) e chi guarda vede un trasferimento come gli altri;
- la mente dell'NPC vede cosa porta (`mind.agent.arms`), il salvataggio lo trova (R1, R8);
- nessun caso speciale nell'inventario a caselle.

**Regole** (`AgentState.can_carry(item)` e `Character`):

- servono **entrambe le mani libere**: ciò che avevi in mano torna in tasca da solo; se in tasca non c'è posto, non puoi sollevare;
- in braccio **non corri, non salti, non ti accovacci**, e cammini più piano quanto più pesa (funzione pura `CarryRules.speed_factor(weight)`);
- E su un oggetto ingombrante lo solleva, G lo posa davanti a te; non si lancia, al massimo si lascia cadere (fa rumore);
- non puoi aprire porte chiuse a chiave né usare le mani per altro: devi posare.

**Percezione.** Chi porta qualcosa in braccio non lo può nascondere. Se un NPC ti vede (`Awareness.detected`) con in braccio un oggetto che ha un altro padrone, è l'offesa `carry_owned_item` (scheda 1) senza bisogno di averti visto prenderlo. Di notte, al buio, la percezione fa già il suo lavoro.

**NPC.** Un `NpcAction` può già avere `pick_up_item`: se l'oggetto è `due_mani` il corpo usa l'animazione `portare` (nuova, da aggiungere al generatore del modello) e le braccia in avanti. Rosa che porta la cassa dell'acqua all'osteria è la stessa azione di oggi con un oggetto diverso.

### Trascinare

L'oggetto **resta nel mondo** (nessun trasferimento): cambia solo che è attaccato a te. Nello stato: `AgentState.dragging_uid` (id dell'oggetto, R7). Nella scena: un vincolo fisico tra il personaggio e il `Pickup`.

- Velocità molto bassa, niente scale ripide, **rumore continuo** di strascico (`make_noise()` piccolo, a intervalli in ore di gioco, R10).
- E per afferrare, E o G per mollare.
- Un **corpo** (svenuto o morto, scheda 2) è un oggetto `trascina`: si può nasconderlo in cantina, in un baule `grosso` o nel bosco. Chi ti vede farlo assiste all'offesa più grave dopo l'omicidio.

## Interfaccia

La finestra Tab mostra una riga "In braccio: cassa di mele (12 kg)". Il rifacimento dell'inventario (trascinare tra le caselle) è un lavoro a parte: qui si chiede solo che quella riga esista.

## Modalità debug (F3)

Ultimo lancio (velocità, rumore, cosa ha colpito); cosa hai in braccio o trascini e di chi è.

## Test

- `test_throw_rules.gd`: più carico e più leggero = più veloce; sopra il peso massimo non si lancia; fragile si rompe solo sopra una certa velocità; il raggio del rumore cresce col peso.
- `test_carry.gd`: `arms` tiene un solo oggetto; mani che si liberano da sole; rifiuto se le tasche sono piene; un oggetto `due_mani` non entra nelle caselle né in un contenitore piccolo.
- `test_carry_offense.gd`: visto con in braccio una cosa altrui = offesa; cosa tua o prestata = niente.

## Come si spezza in PR

| PR | Contenuto | Dipende da |
| --- | --- | --- |
| L1 | Lancio: `ThrowRules`, `Character.throw_item()`, impatto, rumore, oggetti fragili | niente per il rumore; C1 per il danno ai personaggi, A3 perché il rumore distragga davvero |
| L2 | A due mani: `ItemDefinition.carry` e `size`, `AgentState.arms`, movimento, animazione `portare`, 4–5 oggetti nuovi, riga nella finestra Tab | A2 (offesa `carry_owned_item`) |
| L3 | Trascinare: vincolo fisico, rumore, corpi | C1 (corpi a terra) |

L1 si può fare subito in forma ridotta (lancio + rumore) e completare quando arrivano C1 e A3: i punti d'aggancio sono `take_hit()` e `make_noise()`, che non cambiano.
