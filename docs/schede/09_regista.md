# Scheda 9: il regista (eventi del paese)

Scritta il 30/11/2026 dal thread "Dare agli NPC una routine vera", dopo le intenzioni sociali (scheda 8, PR #60–#66). È il quinto gradino della vita degli NPC: routine, obiettivi, ricordi, intenzioni, e ora **qualcuno guarda il paese dall'alto e, quando serve, fa succedere qualcosa**. Solo progetto, niente codice.

Oggi il paese vive da solo: ognuno ha la sua agenda, i suoi obiettivi, i suoi rancori e le sue voglie. Funziona, ma può restare piatto per giorni (tutti rispettano gli impegni, nessuno litiga) oppure, più di rado, scaldarsi troppo. Manca chi dà il ritmo. Nel GDD è il "regista discreto" con gli storylet; nel codice c'è solo lo scheletro (`DirectorLogic` con un contatore di tensione che nessuno alimenta, `Storylet` senza contenuto).

Fuori da questa scheda: gli eventi legati ai segreti e alla miniera ("La confessione", "L'offerta": aspettano la lore, che segue un altro thread), personaggi nuovi che arrivano da fuori, espressioni del viso, la voce con un modello linguistico (gradino 6).

---

## 1. Cosa si vede giocando

- Da tre giorni non succede niente. Una notte di nebbia la campana suona da sola. Il mattino dopo ognuno ne parla a modo suo: don Livio ci vede un segno, Ernesto uno scherzo, Ottavio dice che Ginevra lo sapeva. Per un paio di giorni è l'argomento del paese, e te lo raccontano anche se non c'eri.
- Giulia ce l'ha con Ernesto da giorni e non è tipo da tenerselo. Si incrociano in piazza con altra gente: scoppia la lite davanti a tutti. Chi c'era se la ricorda, prende le parti secondo chi stima, e la sera all'osteria se ne parla.
- A metà ottobre Rosa organizza la castagnata. Tutti hanno lo stesso impegno in agenda per sabato sera; chi è in rotta con qualcuno ci pensa due volte. Chi c'è torna a casa con un bel ricordo degli altri, e il paese si ricuce un po'.
- Una mattina Ginevra non è in stalla. Ottavio lascia perdere tutto e la cerca; chi gli vuole bene gli dà una mano; se qualcuno ti ha visto girare lì di notte, il sospetto cade su di te. La capra torna, ma i sospetti restano.
- Il paese è già teso (un furto, due litigi): il regista non aggiunge altro, anzi fa capitare una serata tranquilla.
- In F3: "paese: tensione 34 (calma da 2 giorni), coesione +12. Ultimo evento: la campana, martedì notte".

---

## 2. La scelta: il regista sceglie il momento, la simulazione fa il resto

| Strada | Come funziona | Per noi |
| --- | --- | --- |
| **Eventi a caso** | ogni tanto succede qualcosa, tirato a sorte | facile, ma si sente il dado: una lite tra due che si vogliono bene non ha senso |
| **Trama scritta** | eventi in fila a giorni fissi | contro lo spirito del gioco (sandbox), e ogni partita è uguale |
| **Storylet + regista** | piccoli eventi con condizioni lette dalla simulazione (chi ce l'ha con chi, che tempo fa, che stagione è); il regista misura il paese e decide **se** e **quale** far scattare | **scelta**, è quella del GDD: gli eventi hanno sempre un motivo vero, e il ritmo si regola da solo |

Due regole, le stesse dei gradini precedenti.

**Un evento non comanda i corpi.** Usa solo le leve che ci sono già: dà un obiettivo (`mind.give_goal()`), mette un impegno in agenda (`agenda.add()`, come gli inviti), lascia un ricordo o mette in giro un fatto (`RumorBus.report()`), fa nascere o realizza un'intenzione (`SocialIntentions`), sposta un oggetto o un animale, dà umore (`agent.add_mood()`). Tutto il resto, cioè chi ci va, chi si arrabbia, chi lo racconta e come, lo fa la simulazione. Bisogni urgenti e impegni importanti vincono come sempre.

**Il regista non inventa i motivi.** La tensione non è più un contatore a parte: si misura dal paese vero.

### Il polso del paese

Una volta all'ora il regista calcola pochi numeri da quello che le menti hanno già dentro:

| Indicatore | Da cosa si calcola |
| --- | --- |
| **Tensione** (0..100) | rancori vivi (stime sotto la soglia di rancore), intenzioni di sfuriata e maldicenza, ostilità verso il giocatore, case in guardia, ricordi forti e recenti (furto, scasso, lite) |
| **Coesione** | stima media tra abitanti (è l'indicatore del GDD) |
| **Umore** | soddisfazione media |
| **Calma** | da quante ore non succede niente di notevole (né un evento del regista, né un fatto forte nato dalla simulazione o dal giocatore) |

Da qui tre stati: **piatto** (tensione bassa e calma lunga: serve una scossa), **vivo** (va bene così: solo eventi piccoli) e **teso** (niente eventi che dividono; sono favoriti quelli che ricuciono).

### Com'è fatto uno storylet

Dati, non codice: un `.tres` generato da uno script, come gli NPC.

| Campo | Esempio ("Lite in piazza") |
| --- | --- |
| **Ruoli** | `chi` e `con_chi`: due abitanti, scelti dalle condizioni |
| **Condizioni** | `chi` ha un'intenzione di sfuriata verso `con_chi`; sono nello stesso luogo pubblico; ci sono almeno altre due persone |
| **Quando** | di giorno; non più di una volta ogni 5 giorni |
| **Effetti** | la sfuriata si realizza (`SocialIntentions.carry_out`); i presenti ricordano "ha litigato con"; il fatto entra nelle voci |
| **Carica** | +25 di tensione: è un evento che **divide** |
| **Tipo** | `divide`, `unisce` o `strano` (né l'uno né l'altro: fa parlare) |

Le condizioni sono poche e riusabili (stagione, giorno, ora, meteo, stima tra due ruoli, intenzione, carattere, luogo, presenza del giocatore, stato del paese). Una condizione nuova è una riga in una tabella, come per `GoalTriggers`.

### Come sceglie

Al massimo **un evento alla volta**, e uno nuovo solo quando quello prima è chiuso. Tra gli storylet che possono scattare adesso, ognuno ha un peso che dipende dallo stato del paese: se è piatto pesano di più quelli che dividono e quelli strani, se è teso quelli che uniscono; la sorte (seminata, quindi ripetibile nei test) sceglie tra i pesi. Dopo un evento il regista riposa per un po', più a lungo se l'evento era grosso.

---

## 3. Gli eventi di partenza

Pochi, scelti perché ognuno prova una leva diversa. Altri si aggiungono come contenuto.

| Evento | Tipo | Leva | Quando |
| --- | --- | --- | --- |
| **La campana** (dal GDD) | strano | ricordo per tutti quelli che dormono in paese, interpretato secondo il carattere; diventa una voce | notte, nebbia, paese piatto |
| **Lite in piazza** (dal GDD) | divide | realizza un'intenzione davanti a testimoni | due in rotta nello stesso posto, con gente |
| **La castagnata** | unisce | impegno comune in agenda per tutti, bel ricordo tra chi c'è | autunno, un sabato; più probabile se il paese è teso |
| **Ginevra sparisce** (dal GDD) | divide | obiettivo dato a Ottavio (cercarla), aiuto degli amici, sospetto su chi stima meno o su chi è stato visto in stalla | paese piatto; subito se qualcuno entra in stalla di notte |
| **Una giornata buona** | unisce | piccolo evento che ricuce: qualcuno offre da bere, don Livio mette pace tra due | paese teso |

"La confessione" e "L'offerta" del GDD usano lo stesso meccanismo ma parlano dei segreti e della miniera: si scrivono quando la lore è decisa.

---

## 4. Con il giocatore

- Gli eventi **non aspettano il giocatore** e non gli girano intorno: succedono dove devono. Ma il regista, a parità di peso, preferisce quelli a cui il giocatore può assistere o di cui sentirà parlare.
- Nessun avviso a schermo. Si capisce dal mondo: la campana si sente, la gente è in piazza, all'osteria se ne parla, qualcuno ti viene incontro per dirtelo (il meccanismo della scheda 8).
- Quello che è successo entra tra le cose che sai (`PlayerKnowledge`) quando lo vedi o te lo raccontano, e si può chiedere in giro ("Ha sentito la campana stanotte?").
- **Le azioni del giocatore contano come eventi**: un furto scoperto, una voce inventata che gira, una porta forzata alzano la tensione e allungano il riposo del regista. Se il giocatore agita il paese, il regista sta fermo; se non fa niente, il paese si muove da solo.
- Alla castagnata sei invitato anche tu (stesso meccanismo dell'invito all'osteria).

---

## 5. Dove va il codice

Secondo `docs/ARCHITETTURA.md`: regole in `sim/`, salvabili, senza nodi; l'autoload `Director` resta sottile.

| Pezzo | File | Note |
| --- | --- | --- |
| Il polso | `sim/director/village_pulse.gd` (`VillagePulse`) | funzione pura dalle menti; legge la stima solo da `MindMemory` e le intenzioni da `IntentionBook` |
| Il regista | `sim/director/director_logic.gd` (sposta `sim/director_logic.gd`) | stato piatto/vivo/teso, scelta pesata, riposo, storia degli eventi; `to_dict` / `load_dict` |
| Lo storylet | `sim/storylets/storylet.gd` (c'è, diventa dichiarativo), `story_condition.gd`, `story_effect.gd` | niente sottoclassi per evento: condizioni ed effetti sono dati |
| Ruoli | `sim/storylets/story_cast.gd` | trova chi può fare `chi` e `con_chi`; con l'rng passato |
| Contenuto | `data/storylets/*.tres`, generati da `tools/build_storylets.gd` | come `tools/build_npcs.gd` |
| Effetti che toccano più menti | chiamati da `WorldState` / `Director`, che hanno in mano tutte le menti | come `SocialIntentions.carry_out` |
| Impegni comuni | `SocialIntentions.book_date()` generalizzato a più persone | una funzione sola per "stesso impegno in più agende" |
| Giocatore | `PlayerKnowledge` (fatti), `IntentTalk` (te lo viene a dire), argomenti di dialogo | situazioni di frasario facoltative con battuta di ripiego |
| F3 | `ui/debug_overlay.gd` | una riga sul paese; nella vista completa gli storylet candidati e perché non scattano |

---

## 6. Ordine dei lavori (PR piccole)

| PR | Cosa | Cosa si vede alla fine |
| --- | --- | --- |
| **R1** (fatta) | `VillagePulse` e stato piatto/vivo/teso nel regista, salvabile; riga in F3. Nessun evento | F3 dice com'è il paese, e il numero si muove se rubi o insulti |
| **R2** (fatta) | Storylet dichiarativi (condizioni, ruoli, effetti, tipo), scelta pesata e riposo; `tools/build_storylets.gd`; primo evento: **la campana** | In una notte di nebbia la campana suona e il giorno dopo ne parlano |
| **R3** (fatta) | Eventi tra due persone: **lite in piazza** con testimoni che prendono le parti; **una giornata buona** quando il paese è teso | Una lite pubblica nata da un rancore vero; il paese che si ricuce |
| **R4** (fatta) | Impegni comuni: **la castagnata**, con chi va e chi no secondo la stima, invito al giocatore | Sabato sera sono tutti (o quasi) all'osteria |
| **R5** (fatta, in due parti: Ginevra, poi le azioni del giocatore nel polso; i fatti degli eventi nel dialogo passano come voci e ricordi, senza righe dedicate) | Eventi che danno un obiettivo: **Ginevra sparisce** (ricerca, aiuti, sospetti); le azioni del giocatore contano nel polso; fatti degli eventi nel dialogo | Ottavio cerca la capra per il paese e guarda storto qualcuno |

Ogni PR ha i suoi test. In più una prova di paese di quattro settimane (`test_village_events.gd`): un evento ogni due o tre giorni in media, mai due insieme, la tensione non scappa in alto, la stima media non crolla, l'agenda resta rispettata almeno al 70%.

---

Da fare più avanti: finché un evento che dura è in corso non scatta nient'altro (oggi 30 ore per Ginevra). Se arrivano eventi lunghi più frequenti serve una regola più fine (per esempio lasciare passare quelli che uniscono mentre è in corso uno che divide). Gli amici che aiutano Ottavio a cercare la capra non ci sono ancora.

## 7. Domande per l'utente (non bloccanti)

Procedo con le proposte tra parentesi; si cambiano facilmente.

1. **Ogni quanto deve succedere qualcosa?** (Una cosa piccola ogni due o tre giorni, una grossa circa una volta a settimana.)
2. **Il regista può far succedere cose senza causa**, come la campana che suona da sola? (Sì, ma poche: è il lato misterioso del gioco. Tutto il resto nasce da motivi veri.)
3. **Gli eventi possono fare danni che restano?** Un animale che muore, qualcuno che si ammala o lascia il paese. (Per ora no: tutto rientra. Le perdite vere arrivano con salute e salvataggio.)
4. **Il regista deve guardare anche te**, cioè far succedere le cose dove sei tu? (No: guarda il paese. Preferisce solo, a parità, quello che puoi vedere o sentir raccontare.)
5. **Quali ritrovi ti piacciono?** (Castagnata in ottobre. Altri possibili: messa per i morti della miniera, mercato, festa del patrono.)
6. **Arrivi da fuori** (una lettera, un ambulante, un forestiero)? (Fuori per ora: chiedono personaggi e lore nuovi.)
7. **Un segno a schermo quando succede qualcosa?** (No: solo dal mondo, cioè suoni, gente che si raduna, voci.)
