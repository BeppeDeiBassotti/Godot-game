# Scheda 5: la vita degli NPC (routine vera e rispettata)

Scritta il 30/11/2026 dal thread "Dare agli NPC una routine vera". È la priorità del progetto: la giornata di un NPC nasce da **carattere, hobby e bisogni**, si deve **vedere** (luoghi, postazioni, animazioni) e deve **reggere agli imprevisti**.

Decisioni dell'utente (30/11/2026):

- Gli orari non devono essere rigidi, ma **saltare la routine pesa sull'umore**.
- Mestieri e giornate tipo li inventiamo noi, poi si ritoccano.
- Momenti in comune: messa la domenica e **partita a carte all'osteria il giovedì sera**.
- Un NPC bloccato prima **torna indietro e cerca un'altra strada**, poi **chiede aiuto**.
- Nel pannello F3 si deve vedere l'**agenda** di ogni NPC, con chi è in ritardo.

---

## 1. Panoramica: come funziona il tutto

```
 CHI È                    COSA VUOLE ADESSO              COSA FA                     COSA SI VEDE
 ─────                    ─────────────────              ───────                     ────────────
 carattere (5 assi)  ┐                                                              cammina sulla navmesh,
 mestiere            ├─▶  AGENDA del giorno   ─┐                                    apre le porte, sale le scale
 hobby               ┘    (impegni morbidi)    ├─▶  Utility AI sceglie  ─▶ azione ─▶ va alla POSTAZIONE giusta
 bisogni (7) ─────────▶   urgenze             ─┤     l'azione migliore              fa l'ANIMAZIONE giusta
 ricordi, relazioni ──▶   voglie e antipatie  ─┘                                    con l'OGGETTO giusto in mano
                                   ▲                                                       │
                                   └────── umore: impegno rispettato o saltato ◀───────────┘
```

Tre idee tengono insieme il sistema:

1. **L'agenda è una promessa, non un copione.** Ogni NPC ha impegni con un orario ("alle 7 la stalla", "giovedì alle 21 le carte"). L'impegno dà una forte spinta all'azione giusta nella sua finestra; i bisogni urgenti e gli imprevisti possono vincere. Finito l'imprevisto, l'impegno ancora aperto riprende da solo perché la spinta è ancora lì.
2. **Ogni impegno ha un esito.** Rispettato, in ritardo, saltato. L'esito tocca l'umore (soddisfazione e bisogno "scopo") e diventa un ricordo ("oggi non sono riuscito ad andare a messa"), quindi materia per frasi, voci e opinioni.
3. **Quello che la mente decide si deve vedere.** Ogni attività ha un luogo, una postazione precisa (non "da qualche parte in casa"), un'animazione e, se serve, un oggetto. Se manca uno di questi pezzi l'attività sembra finta, anche se la simulazione è giusta.

### Il tempo

Oggi 1 ora di gioco = 1 minuto reale. È troppo veloce: un NPC cammina a 1,6 m/s, attraversare il paese gli costa mezz'ora di gioco, andare al pascolo più di un'ora, e "bere" dura 15 secondi reali. Le attività non si fanno in tempo a guardare.

**Proposta: 1 ora di gioco = 2,5 minuti reali** (una giornata = 1 ora reale; la notte si potrà saltare dormendo). Così un pasto dura quasi 2 minuti, un tragitto in paese pochi minuti di gioco, e gli orari dell'agenda diventano credibili. Il valore resta un parametro solo (`GameTime.game_hours_per_real_second`) e nel pannello F3 resta la velocità 10x per il debug.

---

## 2. Cosa c'è e cosa manca

Legenda: ✅ c'è e funziona, 🟡 c'è ma è debole, ❌ manca. Priorità: **P1** serve subito, **P2** subito dopo, **P3** più avanti.

| Area | Stato | Cosa c'è | Cosa manca | Pri. |
| --- | --- | --- | --- | --- |
| **Spostamenti** | 🟡 | navmesh del paese, porte, scale, posti a sedere | si incastrano (mobili, porte, altri NPC), saltano sui mobili, nessun recupero vero | **P1** |
| **Imprevisti e recupero** | 🟡 | porta chiusa → rinuncia; bisogno urgente → interrompe | tornare indietro, altra strada, chiedere aiuto, riprendere l'impegno interrotto | **P1** |
| **Agenda e orari** | 🟡 | "spinta" per ora del giorno e giorno della settimana su ogni azione | impegni veri con esito (rispettato, in ritardo, saltato), agenda leggibile in F3 | **P1** |
| **Scala del tempo** | 🟡 | 1 h = 1 min | rallentare a 1 h = 2,5 min e ritarare durate e viaggi | **P1** |
| **Sonno e pasti** | 🟡 | letto proprio, dispensa, pranzo a casa o all'osteria | orari dei pasti poco rispettati, cucinare non esiste, colazione | **P1** |
| **Umore** | ✅ | soddisfazione dalla media dei bisogni | effetto degli impegni saltati o rispettati | **P1** |
| **Bisogni** | ✅ | 7 bisogni con peso e carattere | bisogni del giocatore (stesso sistema) | P3 |
| **Lavoro e mestiere** | 🟡 | Ottavio stalla e pascolo, Rosa serve all'osteria, don Livio messa e visite, Giulia lavora in piazza, Ernesto orto | il mestiere non produce niente (latte, verdura, legna, incasso) e si fa "in piedi sul posto" | **P2** |
| **Carattere e hobby** | 🟡 | 5 assi di carattere; hobby solo come azioni sparse (intaglio, foto) | hobby dichiarati per NPC, scelti nel tempo libero secondo il carattere | **P2** |
| **Eventi settimanali** | 🟡 | messa della domenica | carte del giovedì come evento comune, con invito e presenze | **P2** |
| **Relazioni e incontri** | 🟡 | affetto, fiducia, chiacchiere, voci | incontri cercati ("vado a trovare Rosa"), salutarsi per strada, evitare chi sta antipatico | **P2** |
| **Economia minima** | ❌ | dispensa e spesa gratis | soldi: paga, prezzo della spesa e dell'osteria, incasso di Rosa | P3 |
| **Memoria e opinioni** | 🟡 | ricordi, voci, opinioni nelle frasi | i ricordi non cambiano ancora le scelte della giornata | P3 |
| **Tempo atmosferico** | ❌ | niente | pioggia che sposta le attività al chiuso | P3 |
| **Modelli e animazioni** | 🟡 | 22 animazioni, case arredate, 82 posti a sedere | vedi sezione 4 | **P2** |

---

## 3. Ordine dei lavori (PR piccole)

1. **Spostamenti robusti** (in corso): aggiramento tra NPC, niente salti sui mobili, rimedi a gradi quando uno è bloccato (ricalcola, torna indietro, chiede permesso, si rimette sul sentiero, chiede aiuto e rinuncia), test di simulazione lunga in CI.
2. **Agenda**: impegni per NPC in `data/npcs/` (`ScheduleEntry`: attività, giorni, ora di inizio, tolleranza, importanza), esito con effetto sull'umore e ricordo, ripresa dopo l'imprevisto, agenda nel pannello F3. Scala del tempo a 2,5 min per ora.
3. **Giornate tipo** dei cinque (tabella sotto) e carte del giovedì.
4. **Postazioni**: ogni attività va a un punto preciso con orientamento (fornello, banco da lavoro, orto, bancone, altare), come già fanno i posti a sedere.
5. **Mestieri che producono** e hobby dal carattere.
6. Economia minima, incontri cercati, meteo.

### Giornate tipo (bozza, da ritoccare)

| NPC | Mestiere | Mattina | Mezzogiorno | Pomeriggio | Sera | Hobby |
| --- | --- | --- | --- | --- | --- | --- |
| **Ernesto** | ex minatore, orto e legna | 6:30 sveglia, giro in piazza, 8–12 orto | pranzo a casa | legna nel bosco, 15–18 intaglio | osteria, a letto alle 22 | intagliare, cercare funghi col maiale |
| **Rosa** | ostessa | 7 sveglia, 9 posta alla corriera, 10 apre l'osteria | serve il pranzo | pausa a casa 15–17 | serve fino a tardi | chiacchiere, sapere tutto di tutti |
| **Don Livio** | parroco | 6 sveglia, 7 messa, 10–12 visite | pranzo in canonica | lettura, orto della canonica | 19 campana, osteria (poco) | leggere, scacchi o carte |
| **Giulia** | giornalista in lavoro da remoto | 8:30 sveglia, 9:30–12:30 lavoro in piazza | pranzo all'osteria | foto a miniera e bosco | osteria a far domande, ricerche fino a tardi | fotografia |
| **Ottavio** | pastore | 5 sveglia, stalla e mungitura, 8 pascolo | pranzo al sacco al pascolo | pascolo, rientro alle 17 | stalla, un bicchiere, a letto presto | il cane, parlare con Ginevra |

Tutti: messa la domenica alle 10; carte all'osteria il giovedì alle 21 (Ernesto, don Livio, Ottavio, Rosa al banco; Giulia guarda e fa domande).

---

## 4. Cosa serve da modellare e animare

### Animazioni (thread del corpo)

Ci sono: fermo, cammina, corsa, accovacciato, salto, raccogliere, dormire, bere, lavarsi, mangiare, estirpare, intagliare, parlare, guardarsi intorno, seduto, seduto sulla panca, armeggiare, forzare.

| Pri. | Animazione | Per |
| --- | --- | --- |
| P1 | `giocare_carte` (seduto, cala la carta) | carte del giovedì |
| P1 | `mungere` (accovacciato sullo sgabello) | Ottavio in stalla (oggi usa "estirpare") |
| P1 | `cucinare` (in piedi, mescola) | pasti a casa, Rosa in cucina |
| P1 | `servire` (in piedi dietro il banco, versa) | Rosa all'osteria |
| P1 | `pregare` / `celebrare` (in piedi a braccia aperte) | don Livio a messa |
| P2 | `zappare` (in piedi con la zappa) | orto di Ernesto e della canonica |
| P2 | `spaccare_legna` | Ernesto |
| P2 | `leggere` (seduto col libro) e `scrivere` (seduto al portatile) | don Livio, Giulia |
| P2 | `fotografare` | Giulia |
| P2 | `suonare_campana` (tira la corda) | don Livio |
| P2 | `mangiare_seduto`, `bere_seduto` | a tavola e all'osteria |
| P2 | `salutare` (mano alzata), `chiamare_aiuto` (braccia in alto) | incontri, NPC bloccato |
| P3 | `spazzare`, `stendere`, `portare_secchio` | faccende |

### Oggetti e postazioni (thread dei modelli)

| Pri. | Cosa | Dove |
| --- | --- | --- |
| P1 | mazzo di carte e carte sul tavolo, bicchieri, bottiglia | tavolo delle carte all'osteria |
| P1 | bancone dell'osteria con punto "dietro il banco" e cucina sul retro | osteria |
| P1 | fornello o stufa con pentola, punto "davanti ai fornelli" | ogni casa |
| P1 | sgabello da mungitura, secchio del latte, punto accanto alla mucca | stalla |
| P1 | altare con punto "dietro l'altare", corda della campana | chiesa |
| P2 | orto con aiuole vere, zappa, innaffiatoio | casa di Ernesto, canonica |
| P2 | ceppo e catasta, banco da intaglio con statuine | casa di Ernesto |
| P2 | portatile, macchina fotografica, libro e breviario | Giulia, don Livio |
| P2 | lavabo o catino come punto "lavarsi", cassetta della posta alla fermata | case, fermata |
| P3 | bastone da pastore, sacca del pranzo, scopa, bucato | Ottavio, faccende |

Regola per chi modella: ogni postazione esporta un **punto con orientamento** (come i posti a sedere), così l'NPC ci va, si gira dalla parte giusta e fa l'animazione.
