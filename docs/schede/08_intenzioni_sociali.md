# Scheda 8: intenzioni sociali

Scritta il 30/11/2026 dal thread "Dare agli NPC una routine vera", dopo i ricordi (scheda 7, PR #55–#59). È il quarto gradino della vita degli NPC: routine, obiettivi, ricordi, e ora **un abitante vuole qualcosa da una persona precisa, e si muove per ottenerlo**. Solo progetto, niente codice.

Oggi un NPC ha un'opinione motivata su ognuno (la stima) e questa opinione pesa sulle sue scelte: evita chi non sopporta, si siede volentieri con gli amici. Ma è quasi tutto **passivo**: reagisce a chi si trova davanti. Di attivo ci sono solo due casi scritti a mano nella scheda 7 (ricambiare una visita, andare a dirne quattro). Questa scheda li trasforma in un meccanismo unico e ne aggiunge altri.

Fuori da questa scheda: espressioni del viso e nuvoletta (leggeranno l'intenzione, sezione 6), amori e gelosie (domanda 6), gli eventi del Director (gradino 5).

---

## 1. Cosa si vede giocando

- Giulia ha risposto male a Rosa. Due giorni dopo, a mente fredda, passa dall'osteria e le chiede scusa. Rosa, che perdona in fretta, torna a servirla col sorriso. Ernesto al posto di Rosa avrebbe risposto con un grugnito.
- Ottavio e don Livio si stimano. Una sera Ottavio lo invita a bere un bicchiere all'osteria: tutti e due hanno un impegno nuovo in agenda, e ci vanno.
- Rosa ce l'ha con Ottavio. Non è tipo da sfuriate: ne parla male con chi passa al bancone. In paese la stima per Ottavio cala un po', e lui prima o poi viene a saperlo.
- Qualcuno racconta a Ernesto una voce cattiva su don Livio, che è suo amico. Ernesto non la passa a nessuno, e chi gliel'ha detta gli piace un po' meno.
- A Ernesto mancano i chiodi e il suo obiettivo è fermo. Ottavio, che gli vuole bene e lo viene a sapere, glieli porta.
- Hai portato la candela a don Livio. Il giorno dopo, quando ti vede in piazza, **ti viene incontro lui** e ti ringrazia. Se invece hai insultato Giulia, è lei che ti ferma per dirti cosa pensa di te.
- In F3: "vuole: fare pace con Rosa (le ha risposto male, lunedì), forza 62".

---

## 2. La scelta: un'intenzione è un "voglio" con un nome, un bersaglio e un perché

| Strada | Come funziona | Per noi |
| --- | --- | --- |
| **Altri obiettivi automatici** | ogni caso è un `GoalDefinition` con le sue condizioni, come `ricambiare` | funziona per le visite, ma non per le cose fatte al volo (te lo dico se ti incontro) né per le parole (sparlare, difendere) |
| **Intenzione + modi per realizzarla** | la mente tiene poche intenzioni (`tipo`, `verso chi`, `perché`, `forza`); ognuna si realizza nel modo che capita: se lo incontro glielo dico, altrimenti metto in agenda una visita, oppure ne parlo con altri | **scelta**: un posto solo dove leggere cosa vuole un NPC da qualcuno; serve a F3, al dialogo, e più avanti a viso, Director e voce |
| **Pianificatore sociale completo** | catene di mosse per manipolare gli altri | troppo per cinque abitanti; si può aggiungere sopra se servirà |

Regola di sempre: **un'intenzione non comanda il corpo**. Fa nascere un obiettivo (che passa dall'agenda), sposta un punteggio, o sceglie cosa dire quando l'NPC sta già parlando. Bisogni urgenti e impegni importanti vincono.

### Da dove nasce

Ogni mezz'ora di gioco, per ogni persona che conosce, la mente guarda tre cose che ci sono già: la **stima** (e il ricordo che la spiega), il **carattere**, e come sta lui (umore, bisogno di socialità). Ne esce al massimo un'intenzione per persona, e ne tiene al massimo tre insieme (più, a parte, quella verso il giocatore).

| Intenzione | Nasce quando | Chi la sente di più |
| --- | --- | --- |
| **Ringraziare / ricambiare** | un ricordo buono fresco fatto a lui | tutti; i retti (moralità) prima |
| **Stare insieme** | stima alta e socialità bassa | i socievoli |
| **Fare pace** | ha fatto un torto a qualcuno che stima, oppure ha un rancore con una persona che stimava | moralità alta, impulsività bassa (a mente fredda) |
| **Dirlo in faccia** | rancore | impulsivi (c'è già) |
| **Sparlare** | rancore | poco impulsivi, poco retti, socievoli |
| **Tenersi alla larga** | stima molto bassa | riservati (c'è già come peso, diventa visibile) |
| **Aiutare** | qualcuno che stima ha un obiettivo fermo o l'umore a terra, e lui lo sa | retti; don Livio lo fa già per chi sta male |
| **Mettere in guardia** | sa una cosa brutta su X e stima Y | fiducia bassa, curiosi |

Un'intenzione **si spegne** quando è realizzata, quando la causa sparisce (il rancore è passato) o dopo qualche giorno. Realizzarla lascia ricordi veri alle due parti, quindi rientra nel giro della scheda 7: una scusa accettata alza la stima, uno sparlare scoperto fa nascere un rancore dall'altra parte.

### Come si realizza

| Modo | Cosa succede | Quali intenzioni |
| --- | --- | --- |
| **Al volo** | se la persona è nello stesso luogo, la sceglie per parlare e la chiacchierata ha quell'effetto | ringraziare, fare pace, dirlo in faccia, mettere in guardia |
| **Con una visita** | nasce l'obiettivo "andare da X" nel primo buco libero (meccanismo degli obiettivi, c'è già) | ricambiare, fare pace, dirlo in faccia, aiutare |
| **Con un invito** | un impegno nuovo nell'agenda di tutti e due (`agenda.add()`, c'è già); l'altro accetta secondo la sua stima | stare insieme |
| **Parlando con altri** | sceglie cosa raccontare e cosa tacere nelle chiacchiere | sparlare, difendere un amico, mettere in guardia |

---

## 3. Con il giocatore

Il giocatore è una persona come le altre: un NPC può voler ringraziarlo, dirgliene quattro, fare pace, metterlo in guardia su qualcuno, o chiedergli una mano.

- **Ti viene incontro.** Se ha un'intenzione verso di te e sei nel suo stesso luogo, ti si avvicina, ti chiama (animazione `salutare`, c'è già) e, se ti fermi, apre lui il dialogo con la sua battuta. Se te ne vai lascia perdere e riprova più tardi, non più di una volta ogni qualche ora. Non ti insegue per il paese.
- **Te lo dice nel dialogo.** Se sei tu ad andare da lui, la prima cosa che dice è quella che aveva in mente.
- **Ti chiede una mano.** Quando gli manca un oggetto per un obiettivo e ti stima abbastanza, te lo chiede lui ("Se passa dalla miniera, mi prende due chiodi?"). Oggi devi accorgertene da solo.
- **Ti invita.** Rosa ti invita alla cena del sabato, Ottavio a bere. Accetti o rifiuti; se accetti e non vieni, se lo ricorda.

---

## 4. Tra di loro, senza il giocatore

Con cinque abitanti e poca cattiveria in partenza il paese deve restare **tranquillo ma non fermo**: in una settimana senza giocatore ci si aspetta qualche invito, una o due visite, forse una scusa. Niente faide che nascono dal nulla. Le cose brutte partono quasi sempre da te (un insulto, una voce inventata, un furto) e poi camminano da sole.

Due freni: chi viene sparlato se la prende solo se lo viene a sapere; uno sfogo o una scusa chiudono il torto (non si rinfaccia la stessa cosa due volte).

---

## 5. Dove va il codice

Secondo `docs/ARCHITETTURA.md`: tutto in `sim/`, salvabile, senza nodi.

| Pezzo | File | Note |
| --- | --- | --- |
| L'intenzione | `sim/social/intention.gd` (`Intention`: tipo, verso chi, ricordo che la spiega, forza, giorno di nascita, tentativi) | dati semplici, salvabili |
| Nascita e spegnimento | `sim/social/social_intentions.gd` (`SocialIntentions`, statico, aiutante di `NpcMind` come `MindMemory`) | tabella unica `KINDS`: per ogni tipo le condizioni e i pesi del carattere. Legge la stima solo da `MindMemory` |
| Visite | `GoalDefinition.intention` (nuova condizione di `GoalTriggers`) | `ricambiare` e `dirlo_in_faccia` passano di qui; `remembers_me` e `resents_below` restano per altri usi |
| Al volo | `TalkAction` / `MindMemory.pick_partner()` (preferisce il bersaglio), effetto in `SocialIntentions.act()` | chiamato da `RumorBus.conversation()` |
| Scuse tra NPC | `MindMemory.apologize()` (c'è già, oggi lo usa solo il giocatore) | |
| Inviti | `SocialIntentions.invite()` → `agenda.add()` su tutti e due | lo chiama chi ha in mano tutte le menti (`WorldState`), come `GoalTriggers.comfort()` |
| Parole | `RumorExchange.tell()`: cosa scegliere e cosa tacere (chiude il `TODO` "proteggere le persone amate") | |
| Giocatore | `sim/dialogue/intent_talk.gd` (`IntentTalk`, aiutante di `DialogueSession`), avvicinamento in `actors/npc/` (solo camminare e chiamare) | situazioni di frasario facoltative con battuta di ripiego |
| F3 | `ui/npc_card.gd` | "vuole: … (perché)" |

---

## 6. Ordine dei lavori (PR piccole)

| PR | Cosa | Si vede |
| --- | --- | --- |
| **I1** (fatto, PR #61) | `Intention`, `SocialIntentions` (nascita, forza, spegnimento), riga in F3; `ricambiare` e `dirlo_in_faccia` nascono dalle intenzioni | in F3 ogni NPC dice cosa vuole da chi e perché; il comportamento di oggi non cambia |
| **I2** (fatto, PR #62) | Fare pace tra NPC (visita o al volo, scuse accettate secondo il carattere), cose dette al volo quando ci si incontra | i rancori tra abitanti si possono chiudere da soli |
| **I3** (fatto, PR #63) | Inviti: stare insieme, impegni presi in due | bicchieri all'osteria e visite tra amici fuori dal giovedì |
| **I4** (fatto, PR #64) | Parole con uno scopo: sparlare, difendere, mettere in guardia; aiutare portando l'oggetto che manca | le voci hanno una direzione; un amico sblocca un obiettivo |
| **I5a** (fatto, PR #65) | Con il giocatore, nel dialogo: dice lui per primo quello che aveva in mente, sparla, ti chiede una mano, promesse | parlare con un abitante cambia secondo quello che vuole da te |
| **I5b** (fatto, PR #66) | Con il giocatore, nel mondo: ti viene incontro e ti invita | gli abitanti ti cercano |

Ogni PR ha i suoi test in `tests/unit/`, ripassa `test_village_day.gd` (impegni rispettati sopra il 70%) e la prova lunga. In più una prova nuova: due settimane di paese senza giocatore non devono far scendere la stima media tra abitanti (niente faide dal nulla).

Agganci per dopo: il **Director** (gradino 5) potrà dare un'intenzione a un NPC invece di muoverlo a mano; **viso e nuvoletta** mostreranno l'intenzione (chi finge ne mostra un'altra); la **voce** riceverà "vuole fare pace con Rosa perché…" come contesto.

---

## 7. Domande per l'utente (non bloccanti)

Vado avanti con la proposta scritta tra parentesi; ognuna si cambia dopo senza rifare il resto.

1. **Un abitante può venirti incontro e attaccare discorso lui?** (Sì, solo se sei nel suo stesso luogo, ti chiama e aspetta che ti fermi; non ti insegue e non insiste più di una volta ogni qualche ora.)
2. **Fin dove arriva un dispetto?** (Parole e freddezza: sparlare, non salutare, servirti per ultimo. Niente furti, danni o botte per ripicca, per ora: arriveranno con proprietà e combattimento.)
3. **Gli abitanti possono chiederti favori?** (Sì, piccoli: portare un oggetto che gli manca. Dire di sì e non farlo costa più che dire di no.)
4. **Ti possono invitare?** (Sì, a cena o a bere, nell'ultima PR. Puoi rifiutare senza danno; accettare e non presentarti lascia un brutto ricordo.)
5. **Quanto deve muoversi il paese da solo?** (Poco: qualche invito e qualche visita a settimana, i rancori tra abitanti si chiudono quasi sempre da soli. Il dramma lo porti tu, e più avanti il Director.)
6. **Amori, gelosie, corteggiamenti?** (Fuori per ora. La stessa struttura li regge, ma serve prima decidere chi è legato a chi nella storia del paese.)
