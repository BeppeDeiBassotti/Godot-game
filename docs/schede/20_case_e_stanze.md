# Scheda 20 — Case, stanze e allerta

Versione 0.10 "Case e stanze" di [`docs/PIANO_1_0.md`](../PIANO_1_0.md). Scritta il 05/12/2026 insieme al primo pezzo di codice (le regole pure, senza agganci). Riprende e sostituisce le parti non fatte della [scheda 1](01_proprieta_allerta_fiducia.md) (stanze, allerta, percezione degli altri) e chiude il debito S-a di `docs/ARCHITETTURA.md`.

> **Decisioni dell'utente da rispettare**
> - **05/12/2026, sera**: "entrare in casa" vale **solo dentro i muri**. L'orto, il cortile e le altre proprietà all'aperto non sono casa: se ci entri, il padrone può **venire a chiederti cosa ci fai lì**, e si apre il dialogo con le solite tante risposte. Niente "stai entrando in casa mia" per chi passa tra l'orto e la casa.
> - **05/12/2026**: mappa intermedia = stessa valle, **case più grandi con le stanze**, più oggetti. Armeria e zombie **a nord**, lontano lungo il sentiero, con un'**arena infossata** dove far partire un'orda a ondate; ogni tanto uno zombie scende ancora in paese. Armi e creature non si ampliano oltre.
> - **02/12/2026**: la **latrina deve avere muri e porta** (rinviata a questo rifacimento). Le **luci dentro le case** sono rinviate a questa versione.
> - **03/12/2026**: niente è vietato, tutto ha conseguenze proporzionate; a tutti si dà un'occasione di spiegarsi; solo i fatti gravi tolgono la parola.
> - Ogni casa resta **visitabile dentro**, con **1–2 ingressi alternativi**, e alle porte **si bussa**.

## 1. In breve

Sei idee.

1. **La casa non è più un blocco solo.** Ogni edificio è diviso in **stanze**, ognuna con un padrone e un **livello di accesso**: all'aperto, pubblica, per gli ospiti, privata, proibita. La stessa persona può essere benvenuta in cucina e fuori posto in camera.
2. **"In casa" si decide in un posto solo**: sei in casa di qualcuno se sei al chiuso in una stanza che adesso è riservata (`RoomRules.is_in_house()`). Cortili e orti sono stanze *all'aperto*: non sono mai casa.
3. **Il padrone reagisce a gradini**: ti rimanda di là, chiede, ti mette alla porta, e solo se resti diventa un'intrusione. Chi chiede **apre un dialogo**: è lì che ti spieghi.
4. **L'allerta** è lo stato generale di un abitante ("c'è qualcosa che non va"): sale con rumori, serrature rotte, cose sparite, spari, corpi; lo fa guardare meglio, andare a vedere, chiudersi in casa o correre a chiamare qualcuno, secondo il carattere. Un fatto serio lascia **inquietudine** per giorni: porta a chiave, sonno leggero.
5. **Gli abitanti vedono anche gli altri abitanti, gli oggetti e i corpi**, non solo il giocatore; e gli oggetti per terra esistono nella simulazione (`WorldItems`), così uno può accorgersi che la sua accetta non è più sul ceppo.
6. **A nord**: la vecchia armeria e, poco oltre, la cava infossata dove si chiama l'orda (le ondate sono già fatte nella PR #188: qui resta da metterle sulla mappa).

Niente di tutto questo rifà raggi e distanze: si legge `Awareness`, si alza `Hostility`, i fatti passano da `RumorBus.report()` e prendono un grado in `Offense.GRADES` (R6).

## 2. Cosa c'è già, e cosa cambia

| Pezzo | Oggi | Con la 0.10 |
| --- | --- | --- |
| "Sei in casa" | `Character.current_house` da `BuildingZones` (tra i muri) e `PerceptionRules.house_owner_at()` (il luogo con padrone più vicino, per piano) | `Character.current_room` da `RoomMap.room_at()`; `current_house` = padrone della stanza se `RoomRules.is_in_house()`. `house_owner_at()` resta come ripiego per gli edifici senza stanze, poi si toglie |
| Botteghe e uffici aperti | casi speciali dentro `house_owner_at()` (tag `bottega`, `pubblico`) | stanze `PUBLIC` con orario; la sala è pubblica, il retro no |
| Intruso | `VisitRules.on_intruder()` alla prima vista, tutta la casa uguale | `RoomRules.step()` a gradini, per stanza; `on_intruder()` scatta solo al gradino finale |
| Cortile | `YardRules` (fascia attorno ai muri e postazioni); dalla PR #185 la pianta dei muri è quella vera (`metadata/muri`) e il padrone che chiede ti viene incontro e apre il dialogo normale | il cortile diventa una stanza `OPEN` disegnata dal generatore (l'orto vero, non un raggio); il dialogo ha le sue righe ("cosa ci fai qui?") |
| Mobili | il contenitore ha un padrone | aprire dipende anche dalla stanza (`RoomRules.may_open()`) |
| Allerta | `Household.become_cautious()` dopo un furto, e basta | `Alertness` in ogni mente |
| Percepire | solo il giocatore, più casi speciali (furti, morti, zombie) | un secondo giro, più lento, su abitanti, oggetti e corpi |
| Oggetti per terra | solo nodi `Pickup` (debito S-a) | `WorldItems` in `WorldState.world_items` |
| Armeria, zombie | alla fermata; bosco a nord-ovest | a nord, con l'arena |

## 3. Le stanze

### Dati (R4: i tipi in `data/`, generati)

`tools/modelli/genera_paese.py` conosce già la pianta di ogni edificio. Scrive anche **`data/terreno/stanze.json`** (come `valle.py` scrive `valle.json`): `{"format": 1, "rooms": [...]}`, una voce per stanza.

| Campo | Cosa dice | Esempio |
| --- | --- | --- |
| `id` | unico | `casa_ernesto_cantina` |
| `building` | l'edificio (lo stesso id di `BuildingZones`) | `casa_ernesto` |
| `place` | la casa a cui appartiene (`Household.house_id`) | `casa_ernesto` |
| `owner` | il padrone (vuoto = di nessuno) | `ernesto` |
| `kind` | che stanza è | `ingresso`, `cucina`, `tinello`, `camera`, `bagno`, `cantina`, `dispensa`, `bottega`, `retro`, `ufficio`, `stalla`, `latrina`, `cortile`, `orto` |
| `label` | il nome a schermo, se serve | "camera di Michele" |
| `access` | `OPEN`, `PUBLIC`, `GUESTS`, `PRIVATE`, `FORBIDDEN` | |
| `storey` | −1 cantina, 0 terra, 1 sopra | |
| `outdoor` | all'aperto (vale solo con `OPEN`) | |
| `box` | i due angoli `[x0, y0, z0, x1, y1, z1]` **nelle coordinate dell'edificio** | segue la casa se la sposti (R12, R13) |
| `keepers` | chi ci può stare oltre al padrone | la camera di Michele: `["michele"]` |
| `open`, `close` | orario di una stanza `PUBLIC` | 7.5, 19.5 |

### Codice (fatto in questa PR, senza agganci)

- `sim/world/room_info.gd` (`RoomInfo`): il dato, con `to_dict()` / `from_dict()` nel formato del file.
- `sim/world/room_map.gd` (`RoomMap`, andrà in `WorldState.rooms`): `load_data()`, `set_frame(edificio, trasformazione)` all'avvio come `BuildingZones.add()`, **`room_at(posizione)`** = un punto dentro una scatola, provato all'altezza del petto. Se più scatole lo contengono vince il chiuso sull'aperto e, a parità, la stanza più piccola (il bagno dentro la camera, il sottoscala dentro la cucina). `check()` trova gli errori del generatore: scatole vuote, stanze riservate senza padrone, stanze che si tagliano.
- Non si salva: è la pianta, non lo stato.

### I livelli

| Livello | Esempi | Chi ci può stare |
| --- | --- | --- |
| `OPEN` | orto, cortile, legnaia, recinto, la tettoia di Bill | chiunque. Vale solo `YardRules`: restarci a lungo sotto gli occhi del padrone lo fa venire a chiedere |
| `PUBLIC` | sala dell'osteria, bottega, atrio del municipio, ufficio della caserma, sala d'attesa, navata | chiunque **in orario** e, per le botteghe, con qualcuno al banco (`ShopRules`). Chiusa: se ha un padrone vale come `PRIVATE`; se è di nessuno resta di tutti (la chiesa) |
| `GUESTS` | ingresso, cucina, tinello | chi è stato fatto entrare (`VisitRules.invite()`), chi è di casa, chi ha fiducia ≥ 60. **Di notte (21–7) vale come `PRIVATE`** |
| `PRIVATE` | camera, bagno, retrobottega, studio, archivio | chi è di casa; fiducia ≥ 75; un ospite con fiducia ≥ 45 |
| `FORBIDDEN` | la cantina di Ernesto, l'armadio delle armi in caserma | solo il padrone e i `keepers`. **Nemmeno chi abita lì**: Ines in cantina non ci va |

Le soglie sono costanti in `RoomRules`, da regolare giocando.

## 4. Le piante della mappa intermedia

Regole per il generatore (un solo thread tocca `genera_paese.py`, `genera_case.py`, `kit_casa.py`):

- **Più grandi**: le case passano da circa 6×7 m a circa **8×9 m** (osteria e municipio di più). La conca del paese (`FLAT_R` 45 m) le regge allargando di poco i due giri attorno alla piazza; nessun edificio cambia lato.
- **Muri interni veri** (`kit_casa.py`: un tramezzo è un `Wall` con le sue aperture, spesso 0,15 m, con collisione) e **porte interne** (`Door`, come quella della cella). Le porte interne non hanno serratura, tranne quelle indicate.
- Ogni stanza ha **almeno 1,2 m liberi** davanti a ogni postazione e porte larghe almeno 0,9 m: lo controlla `tests/soak/zone_raggiungibili.gd`.
- **Sedie e sgabelli diventano oggetti** (`Pickup` ingombranti), non parte del modello.
- Le postazioni di oggi (letto, catino, cucina, tavola, banco, ceppo, orto) restano con gli stessi id: cambiano solo posizione. Le routine non si riscrivono.
- Ogni casa tiene il suo **ingresso alternativo** (finestra apribile, porta sul retro, cantina).
- **Luci dentro le case** (FATTE il 24/12/2026, una per stanza: `RoomLights`, vedi `docs/sistemi/vita_quotidiana.md`; prima idea:): una per stanza, accesa da chi c'è dentro (`Household.lights_on` diventa per stanza solo se serve; di partenza resta per casa).

| Edificio | Piano terra | Sopra | Fuori (`OPEN`) | Note |
| --- | --- | --- | --- | --- |
| Casa di Ernesto (con Ines e Michele) | ingresso, cucina-tinello (`GUESTS`); dispensa (`PRIVATE`); **cantina** nel sottoscala (`FORBIDDEN`, solo Ernesto, con la botola) | camera di Ernesto e Ines, camera di Michele (`keepers`: Michele), bagno (`PRIVATE`) | orto, legnaia e ceppo, banco | alternativa: finestra della cucina |
| Casa di Rosa (con Gigi) | ingresso, cucina, tinello | camera, bagno, guardaroba | cortiletto | alternativa: porta sul retro |
| Canonica di Don Livio | ingresso, cucina; **studio** (`PRIVATE`) | camera, bagno | orto, panchina | alternativa: finestra dello studio |
| Casa di Giulia | soggiorno, cucina; **camera oscura** (`PRIVATE`) | camera, bagno, balcone | treppiede | alternativa: scala esterna al balcone |
| Casa di Ottavio | cucina; stalla (`GUESTS`) | camera, bagno | aia, **latrina** | alternativa: porta della stalla |
| Casa del giocatore | stanzone, cucina rotta | camera, soffitta | cortile | padrone = giocatore. Ogni stanza sarà un pezzo da sistemare nella 0.11 |
| Osteria | **sala** (`PUBLIC` 7–24), cucina e dietro il bancone (`PRIVATE`, `keepers`: Rosa e Gigi), dispensa | magazzino, una camera vuota (per la 0.11) | cortile, **latrina dei clienti** (`PUBLIC`) | la cantina dei vini da dietro |
| Negozio | **bottega** (`PUBLIC` 7:30–19:30), magazzino (`PRIVATE`) | casa della Pina: cucina (`GUESTS`), camera della Pina, camera di Nino, bagno | retro | |
| Municipio | atrio, ufficio del sindaco, aula (`PUBLIC` 8–19); **archivio** (`PRIVATE`) | casa di Aldo: cucina, studio, camera, bagno | bacheca | |
| Caserma | ufficio (`PUBLIC` 7–21); **cella** (la gestisce `LawBook`); armadio delle armi (`FORBIDDEN`) | casa dell'appuntato | | |
| Ambulatorio | sala d'attesa, studio (`PUBLIC` 8–19); armadio dei farmaci (`PRIVATE`) | casa di Ettore | | |
| Casa della maestra | soggiorno-cucina | camera, bagno | giardinetto | |
| Baita del margaro | stanza unica; soppalco (`PRIVATE`) | | recinto, canapaia, **latrina** | la canapaia è `OPEN`: l'indizio è vederla |
| Chiesa | navata (`PUBLIC` sempre, di nessuno); **sacrestia** (`PRIVATE`, Don Livio) | campanile (`PRIVATE`) | sagrato | il campanile è del thread che ci sta lavorando |
| Riparo di Bill | | | tettoia (`OPEN`, di Bill) | chi ci resta a lungo se lo sente dire da Bill |

Gli indizi dei segreti che oggi stanno "in casa" vanno nella stanza giusta (lo studio, l'archivio, la sacrestia, la cantina): frugare lì costa di più che in cucina, ed è giusto così.

### Una porta verso la parte privata (richiesta dell'utente, 05/12)

Ogni bottega e ogni ufficio con la casa sopra (negozio, caserma, comune, ambulatorio, osteria) nelle piante nuove ha **una porta** tra il locale e la parte privata (ai piedi della scala o sul pianerottolo), con la sua serratura e la chiave di chi ci abita. La stanza oltre la porta è `PRIVATE`. Fino ad allora vale la soglia a quota di `ThresholdRules` (fatta, PR #199: chi comincia a salire viene fermato da chi ci abita, col dialogo "Dove vai?"); con le stanze vere quella regola passa a `RoomRules.step()` e la domanda scatta alla porta.

### Latrine e bagni

- **Latrina esterna** (Ottavio, osteria, baita): casotto con **quattro pareti, tetto e porta** (`Door` senza serratura, con il chiavistello). È una stanza `latrina`: tutte `PUBLIC` (22/12/2026: stanno fuori dai muri, e fuori dai muri non si è mai in casa di nessuno).
- **Bagno in casa**: una stanza vera con tramezzo e porta al posto del paravento.
- **Occupato**: chi la usa chiude la porta; finché c'è dentro qualcuno la porta dice "Occupato" e chi apre lo stesso si sente dire `latrina_occupata` e lascia un fatto `barged_in` (grado stramberia). Vale per abitanti e giocatore. È il tono del gioco: niente è vietato.
- Il gabinetto del giocatore in casa della zia resta il secchio dietro il lenzuolo finché non la sistema (0.11).

## 5. Chi può stare dove (`RoomRules`, fatto in questa PR)

`RoomRules.verdict(host, who, room, now, household, open_now)` dice come sta `who` agli occhi di uno di casa:

| Giudizio | Vuol dire |
| --- | --- |
| `FREE` | all'aperto o in un posto pubblico aperto |
| `WELCOME` | è di casa, o fidato abbastanza |
| `GUEST` | è stato fatto entrare, e la stanza è per gli ospiti |
| `OUT_OF_BOUNDS` | è un ospite, ma si è infilato dove l'invito non arriva |
| `INTRUDER` | è in casa senza che nessuno l'abbia fatto entrare (o il padrone ce l'ha con lui) |
| `FORBIDDEN` | è nella stanza dove non entra nessuno |

Vale **per id**: lo stesso giudizio si dà a Bill che entra in casa della Pina.

### I gradini (`RoomRules.step()`, stato in `RoomWatch`)

Conta il tempo passato lì **sotto gli occhi** del padrone (`Awareness.detected`). Non visto, non succede niente (ma vedi l'allerta: una porta trovata aperta parla lo stesso).

| Caso | Rimanda di là | Chiede | Mette alla porta | Intrusione |
| --- | --- | --- | --- | --- |
| Ospite fuori posto | dopo 3 s | 15 s | 30 s | 50 s |
| Intruso di giorno, in cucina | | subito | 12 s | 30 s |
| Intruso di notte, o in una stanza privata | | | subito | 10 s |
| Stanza proibita | | | | **subito** |

(Tempi veri con pazienza 1; nel codice sono ore di gioco, `GRACE`.) La **pazienza** li allunga o li accorcia: carattere (chi si fida e chi è socievole aspetta di più), stima (≥ 15: una volta e mezza), recidivo (metà), allerta (fino a 0,4).

- **Rimanda** (`stanza_di_la_no`): una battuta e basta.
- **Chiede** (`stanza_chiede`, o `intruso` per chi non è stato fatto entrare): un po' di sospetto, e **si apre il dialogo** (sotto).
- **Mette alla porta** (`stanza_fuori`): ti tiene d'occhio (`SUSPICIOUS`).
- **Intrusione** (`stanza_basta`, `stanza_proibita`): solo qui scatta `WorldState.report_intrusion()` → `VisitRules.on_intruder()` (fiducia, ostilità secondo il carattere con `RoomRules.anger_extra()`, porta a chiave) e il fatto: `entered_home`, oppure `snooped_room` (ospite fuori posto) o `entered_forbidden`. I due verbi nuovi prendono un grado in `Offense.GRADES` (stramberia e bravata) nella PR che collega le stanze.

Uscire quando te lo dicono ferma tutto; il conto cala e dopo tre ore senza rivederti fuori posto riparte da zero.

### Cortile e orto: il padrone viene a chiedere

Regola dell'utente. Il cortile è una stanza `OPEN`: **non produce mai** "sei in casa mia", ricordi di intrusione, porte a chiave. Vale `YardRules` com'è oggi (passarci non è niente; restarci sotto i suoi occhi: saluto se ti stima, altrimenti chiede, manda via, avverte), con due cambi:

1. il cortile è la **scatola disegnata dal generatore** (l'orto, il recinto, l'aia), non più un raggio attorno ai muri e alle postazioni: chi passa nel vicolo tra l'orto e la casa è per strada;
2. quando il padrone **chiede**, ti viene incontro e **apre il dialogo** (questo c'è già dalla PR #185, `NpcApproach.call_over()`, con le righe normali): qui il dialogo prende le righe fatte apposta, sotto.

### Il dialogo "cosa ci fai qui?" (nuovo: `sim/dialogue/trespass_talk.gd`)

Lo stesso per il cortile e per le stanze. Le righe sono quelle dei menu di sempre, e dove si prova a convincere c'è la percentuale di `Persuasion` (la soglia del giorno, niente dadi):

| Riga | Effetto |
| --- | --- |
| "Passavo soltanto." | vera se sei lì da poco: si chiude, niente strascichi |
| "Cercavo proprio te." | passa al dialogo normale; credibile se hai un favore, una consegna o qualcosa da dirgli |
| "Guardavo l'orto, è tenuto bene." | un complimento: pesa il carattere (orgoglio, gusti); se riesce, per qualche ora puoi restare |
| "Mi sono perso." | una bugia: percentuale; se non ci crede sale un gradino |
| "Mi ha fatto entrare tua moglie." | controllabile: `ClaimJudge`, e lui dopo glielo chiede davvero |
| "Scusa, me ne vado." | chiude tutto, e il conto si azzera subito |
| "Non sono affari tuoi." | sale di un gradino adesso |
| minacciare, calmare, mostrare un oggetto | le righe di `PressTalk` e `ShowItem` che ci sono già |

Chi ha già sentito una scusa falsa da te ci crede meno la volta dopo. Tra abitanti lo stesso scambio passa da `Chatter`, senza menu.

### Mobili

`RoomRules.may_open()`: chi è di casa apre; gli altri solo se possono stare nella stanza e con fiducia ≥ 50 (stanze degli ospiti) o ≥ 80 (private). Sotto, aprire è **frugare**: se ti vedono è un fatto (`snooped_room`), come oggi lo è prendere.

## 6. L'allerta (`Alertness`, fatta in questa PR)

`sim/perception/alertness.gd`, una per mente (`NpcMind.alertness`). Due numeri:

- **`level`**, l'allarme del momento: sale di colpo, tiene mezzo minuto vero, poi cala (da pieno a niente in meno di due ore di gioco; tre volte più in fretta se è andato a vedere e non c'era niente).
- **`unease`**, l'inquietudine: resta fino a tre giorni e cambia le abitudini.

Stati: tranquillo, **in guardia** (da 0,25), **sta cercando** (da 0,5), **in allarme** (da 0,8). L'inquietudine da sola non porta oltre "in guardia".

| Stimolo | Allarme | Inquietudine | Da dove arriverà |
| --- | --- | --- | --- |
| `noise` un rumore che non torna | 0,2 | | `WorldState.make_noise()` |
| `thrown` una cosa lanciata che cade | 0,3 | | il lancio (0.11): è il modo di distrarre |
| `item_out_of_place` | 0,15 | 0,05 | `WorldItems.out_of_place()` |
| `stranger_at_night` | 0,3 | 0,1 | percezione |
| `door_found_open` | 0,35 | 0,15 | `FixtureStates`, tornando a casa |
| `lock_noise` scasso | 0,45 | 0,1 | `make_noise()` di `CharacterLocks` |
| `missing_item` | 0,4 | 0,5 | `TheftRules.newly_noticed()`, `HomeTheft` |
| `forced_lock` trovata rotta | 0,6 | 0,5 | `LockRegistry.is_broken()` passando |
| `intruder` | 0,6 | 0,4 | il gradino "intrusione" delle stanze |
| `rumor_thief` "c'è un ladro in paese" | 0,1 | 0,35 | `RumorExchange` |
| `fight` | 0,6 | 0,15 | `report_hit()` |
| `cry_for_help` | 0,7 | 0,1 | `chiamare_aiuto` |
| `gunshot` | 0,9 | 0,3 | `report_shot()` |
| `explosion`, `zombie` | 1,0 | 0,4 / 0,6 | `report_shot()`, `report_zombie_seen()` |
| `body` | 1,0 | 0,8 | percezione dei corpi |

Chi chiama scala con la distanza (`scale`); il carattere pesa (`sensitivity()`: diffidenti e curiosi prima). Stimoli ripetuti si sommano a metà. Uno stimolo più debole non sposta il posto da guardare finché quello di prima è fresco. L'allarme **si attacca** (`catch_from()`): chi vede uno spaventato o lo sente gridare ne prende una parte, secondo quanto gli crede. Uno stimolo nuovo è **una riga** in `STIMULI`.

**Effetti** (li leggono gli altri sistemi, nessuno comanda il corpo):

- vede e sente meglio: `attention_factor()` fino a ×1,5, da moltiplicare per `PerceptionRules.attention()`;
- meno pazienza con chi è fuori posto: `patience_factor()` fino a ×0,4 (`RoomRules`, `YardRules`);
- **abitudini**: `locks_door()` (la casa si comporta come `ALWAYS_LOCKED`), `hides_spare_key()`, `sleeps_lightly()`;
- **cosa gli viene da fare** (`respond()`): tende l'orecchio, **va a vedere**, si chiude in casa, corre a chiamare qualcuno, scappa. Dipende da stato, causa e carattere: il fegato è `Assault.courage()`; un curioso va a vedere anche con poco fegato, ma non a uno sparo; per un corpo si corre ad avvertire (`LawRules` c'è già); un bambino non va mai a vedere.
- **Andare a vedere** è un'azione normale, `controllare`, verso `stimulus_pos`, con una `AlertConsideration` che legge `check_pull()` (R3). Arrivato, guarda in giro per qualche secondo e chiama `mark_checked()`.

Battute nuove (facoltative, con ripiego): `allerta_rumore` ("Chi c'è?"), `allerta_cerca`, `allerta_niente` ("Sarà stato il gatto."), `allerta_allarme`, `allerta_chiude`.

## 7. Vedere gli altri, gli oggetti, i corpi

Oggi `actors/npc/perception.gd` misura solo il giocatore, dieci volte al secondo. Si aggiunge un **secondo giro, lento e a turni**:

- **Chi guardare** lo decide una regola pura (`sim/perception/notice_rules.gd`, nuova): tra i personaggi entro 20 m, solo quelli **interessanti**: a terra, moribondi o morti; che si menano; armati; con roba d'altri in mano; in una stanza dove non possono stare (`RoomRules.verdict()`); in un'attività nascosta (`CovertRules`). Due abitanti che fanno la loro giornata non si lanciano raggi addosso.
- **Quanto costa**: al massimo **tre raggi per abitante al secondo**, i più vicini prima, con i turni sfalsati tra gli abitanti. Il risultato va nello stesso `mind.awareness_of(id)`: tutto quello che oggi legge `Awareness` (testimoni, `WorldProperty.seeing()`) funziona da solo anche tra abitanti.
- **Oggetti**: `WorldItems.near()` entro 6 m e un raggio solo per quelli interessanti: una cosa sua fuori posto, un'arma per terra, una cosa di valore. Ne nascono cose già previste: se la riprende, la porta all'appuntato o se la tiene (`Ownership`, morale), si insospettisce (`item_out_of_place`).
- **Il posto vuoto**: passando in una stanza sua, `WorldItems.out_of_place(lui, stanza)` gli dice cosa manca. Così un furto si nota **vedendo**, non a un'ora fissa.
- **Corpi**: chi vede uno a terra prende `body` e fa quello che già fa `LawRules`; il caso speciale di oggi diventa il caso generale.
- **Assenza notata** (scheda 2): `sim/social/absence.gd`, nuova. Ognuno si aspetta di vedere certe persone (chi abita con lui la sera, chi lavora con lui, i compagni di carte): dopo due appuntamenti saltati senza notizie comincia a chiedere in giro; dopo un giorno nasce il fatto `went_missing` e parte la ricerca, come già per Ginevra e Bianchina (`GoalTriggers`).
- I segnali `saw` / `heard` di `perception.gd` diventano fatti con `RumorBus.report()` solo per le cose interessanti (R10: una volta, non a ogni giro).

**Prestazioni**: il 13/12/2026 0,15 ms a tick con 16 menti e tick più lungo 2,5–4 ms su 8. Si rimisura alla fine di questo passo; se si sfora, i raggi scendono a due e il giro a ogni 1,5 s.

## 8. Gli oggetti per terra nella simulazione (`WorldItems`, fatto in questa PR)

`sim/items/world_items.gd`, andrà in `WorldState.world_items`. Per ogni oggetto per terra (per `uid`): posizione, luogo, stanza, da quando, chi ce l'ha messo. In più il **suo posto** (`set_home()`): dove sta di solito, in che stanza, di chi è.

- `put()` / `move()` / `take()`: li chiama `Pickup` quando si posa, si ferma, viene raccolto. È la porta nuova di R6 per "un oggetto è per terra".
- `near()`, `in_room()`, `in_place()`: cosa c'è qui.
- `is_home()`, `out_of_place(padrone, stanza)`, `is_gone()`: spostata o sparita.

`Pickup.home_position` e `home_house` passano qui. Il debito **S-a** si toglie da `docs/ARCHITETTURA.md` nella PR che lo collega.

## 9. A nord: armeria e arena

- **Dove**: sulla strada che sale a nord, **oltre il bivio della miniera**, abbastanza lontano che uno sparo in arena arrivi in paese quasi spento (`Gunfire`: `scale` vicino a zero) e che nessuna routine ci passi. Prima la **vecchia armeria** (lo stesso capanno, le stesse armi gratis, il cartello); un centinaio di metri oltre, la **cava**: una conca infossata di 30–35 m con le pareti ripide e una sola rampa.
- **Terreno**: una voce in `FLATS` per l'armeria e una **conca** nuova in `terreno.py` (un pianoro col segno meno). Nessun luogo (`PlaceMarker`): gli abitanti non ci vanno.
- **La zona di oggi** nel bosco a nord-ovest si toglie; il cartello "NON PROSEGUIRE" va alla rampa. Nella cava, fuori dalle ondate, girano due o tre zombie come oggi.
- **L'orda** è già fatta a parte (PR #188, thread "Creare l'arena degli zombie a ondate"): regole in `sim/combat/wave_rules.gd` (`WaveRules`) e stato in `WorldState.waves` (`WaveState`, sezione di salvataggio `ondate`, si salvano solo i record); il corpo è `world/arena_zombie.gd` (`ZombieArena`, con la leva `world/leva_arena.gd`), per ora in una scena di prova (`world/arena_zombie.tscn`). Numeri e premi stanno in `docs/sistemi/combattimento.md`, "Arena degli zombie a ondate": qui non si ripetono.
- **Cosa resta a questa versione** (H8): scavare la conca vera a nord, metterci un nodo `ZombieArena` con `with_ground = false`, spostare l'armeria lì accanto, togliere la zona vecchia.

Gli zombie dell'orda non escono dalla cava. **Lo scorridore** che il regista manda in paese (`zombie_in_paese`) parte dalla cava invece che dal bosco; il resto non cambia. In paese l'orda non si sa, a meno che qualcuno senta gli spari: allora vale l'allerta.

## 10. Salvataggio

| Stato | Dove | Sezione |
| --- | --- | --- |
| `RoomMap` | non si salva (è la pianta) | |
| `RoomWatch` | dentro `Awareness` (accanto a `loiter_*`), per coppia | `menti` (`MindSave`) |
| `Alertness` | `NpcMind.alertness` | `menti` |
| `WorldItems` | `WorldState.world_items` | `oggetti_a_terra` (95): la scrive il registro, non più la scena. I nodi si ricreano da lì |
| `WaveState` (solo i record) | `WorldState.waves` | `ondate` (c'è già, PR #188) |
| Porte interne, latrine occupate | `FixtureStates` | `mobili` (c'è già) |

Tutti con `d.get(campo, predefinito)`: un salvataggio vecchio si carica tranquillo, senza allerta e senza conti aperti.

**La mappa nuova e i salvataggi vecchi.** Le posizioni salvate non valgono più. Proposta: `SaveRegistry.FORMAT` sale e `migrate()` **butta le sezioni `corpi` e `oggetti_a_terra`** dei file vecchi: menti, rapporti, inventari, contenitori, taccuino e segreti restano; i corpi ripartono da casa loro e gli oggetti per terra tornano al loro posto. Il giocatore riparte da casa sua con un avviso ("Il paese è cambiato: ti ritrovi a casa"). È meglio che dichiarare scaduti i salvataggi.

## 11. F3

- In alto: la stanza in cui sei e come ci stai (`RoomRules.describe()`: "cucina di ernesto (per gli ospiti): ospite").
- Scheda dell'abitante: l'allerta (`Alertness.describe()`), cosa gli viene da fare, a che gradino è con te (`RoomWatch`), cosa vede di interessante.
- Un tasto per disegnare le scatole delle stanze colorate per livello.

## 12. Prove

Fatte in questa PR: `test_rooms.gd` (pianta, giudizi, gradini, pazienza, andata e ritorno), `test_alertness.gd` (stimoli, calo, inquietudine e abitudini, risposta secondo il carattere, contagio, andata e ritorno), `test_world_items.gd`.

Da fare con gli agganci:

- `test_room_data.gd`: `stanze.json` si legge, `RoomMap.check()` è vuoto, ogni letto, postazione e contenitore sta nella stanza giusta, ogni casa ha almeno una stanza per gli ospiti e una privata.
- `tests/soak/case_dalla_posizione.gd`: per ogni edificio, dentro ogni stanza il giudizio è quello atteso; **nell'orto e nel vicolo tra orto e casa nessuno è "in casa"**.
- `tests/soak/reazioni_umane.gd`: il padrone che viene a chiedere nell'orto apre il dialogo; l'ospite che sale in camera viene rimandato giù.
- `tests/soak/zone_raggiungibili.gd` e `paese_in_movimento.gd` sulla mappa nuova (porte interne, latrine).
- `test_village_day.gd` e `test_village_social.gd` restano verdi: una settimana senza giocatore **non deve produrre intrusioni né allarmi** tra abitanti.

## 13. Come si spezza in PR

| PR | Contenuto | Tocca | Chi |
| --- | --- | --- | --- |
| **H0** | Questa scheda; `RoomInfo`, `RoomMap`, `RoomRules`, `RoomWatch`, `Alertness`, `WorldItems` con i test. Nessun aggancio | solo file nuovi | Fable (fatta) |
| **H1** | Tramezzi e porte interne in `kit_casa.py`; piante nuove delle sei case; `stanze.json`; latrine e bagni con muri e porta. **Fatta** (22/12/2026), tranne le sedie come oggetti, che passano a H9 | generatori, `paese.tscn` | Opus (fatta) |
| **H2** | **Fatta** (22/12/2026; la soglia di sopra resta a `ThresholdRules`, che apre il dialogo). Agganci delle stanze: `WorldState.rooms`, `Character.current_room`, `current_house` da `is_in_house()`, gradini in `perception.gd`, `RoomWatch` in `Awareness` e `MindSave`, verbi in `Offense.GRADES`, F3 | `character.gd`, `perception.gd`, `awareness.gd`, `offense.gd`, `world_state.gd` | Fable, **dopo S5–S6** della scheda 18 (stessi file) |
| **H3** | **Fatto il dialogo** (24/12/2026, PR #353: `TrespassTalk`; le righe vere sono in `docs/sistemi/dialoghi.md`; restano "mi ha fatto entrare tua moglie" da controllare e lo scambio tra abitanti). Il dialogo "cosa ci fai qui?", cortili come stanze `OPEN`, il padrone che viene incontro | `yard_rules.gd`, dialoghi | Fable, dopo H2 |
| **H4** | Agganci dell'allerta: `NpcMind.alertness`, stimoli dalle porte di R6, azione `controllare`, abitudini della casa, battute, F3 | `npc_mind.gd`, `mind_save.gd`, `build_npcs.gd`, `world_state.gd` | Fable |
| **H5** | `WorldItems` collegato a `Pickup` e al salvataggio; il posto vuoto notato; S-a chiuso | `pickup.gd`, `save_system.gd` | Fable |
| **H6** | Vedere abitanti, oggetti e corpi (`NoticeRules`); misura delle prestazioni | `perception.gd` | Fable |
| **H7** | Assenza notata | `sim/social/` | Fable |
| **H8** | A nord: la conca vera, `ZombieArena` (PR #188) messa lì, armeria spostata, zona vecchia tolta, scorridore dalla cava (fatta, PR #336: la zona degli zombie è spostata oltre la cava invece che tolta) | `terreno.py`, `genera_paese.py`, `test_scene.tscn` | fatta |
| **H9** | **Municipio fatto** (22/12/2026: l'utente lo vuole molto più grosso, 16×12 m). **Fatte anche le piante degli altri edifici** (osteria, negozio, caserma, ambulatorio, maestra, baita, sacrestia) e l'arredo delle stanze di dietro (`arredo_stanze.py`). Restano: luci nelle stanze, serrature sulle porte delle parti private | generatori | Sonnet |
| **H10** | Chiusura: salvataggi vecchi, controllo notturno sulla mappa nuova, `docs/sistemi/` | | Fable |

H2, H4 e H5 toccano file diversi tra loro e si possono fare in parallelo; H1 e H8–H9 sono lo stesso padrone del generatore, in fila. La 0.9 (voci) non tocca nessuno di questi file.

## 14. Da decidere con l'utente (non blocca: si procede con la proposta)

1. **Quanto più grandi le case?** Proposta: circa 8×9 m, due o tre stanze per piano. Più grandi vuol dire paese più largo e più strada da fare.
2. **Salvataggi di prima della mappa nuova**: proposta, si caricano ma ci si ritrova a casa (sezione 10).
3. **Aprire la latrina occupata**: proposta, si può e fa ridere (una stramberia). In alternativa la porta resta chiusa.
4. **Indicatore dell'allerta**: proposta, nessuna barra; si capisce da facce, battute e F3 (il GDD dice "nessun indicatore di sospetto").
