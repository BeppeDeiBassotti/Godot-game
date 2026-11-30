# Scheda 6: obiettivi a più passi

Scritta il 30/11/2026 dal thread "Dare agli NPC una routine vera", dopo l'agenda (PR #46). È il secondo gradino della vita degli NPC: prima la routine, ora **uno scopo che dura più giorni**. Solo progetto, niente codice.

Oggi un NPC sceglie un'azione alla volta. Sa che alle 8 c'è l'orto, ma non sa "voglio riparare il tetto prima che nevichi": non mette in fila i passi, non si accorge che gli manca qualcosa, non ci torna il giorno dopo. Con gli obiettivi lo fa, e tu lo vedi fare.

Decisioni dell'utente (30/11/2026):

- **Tre orizzonti.** Breve termine: bisogni e voglie del momento. Medio termine: un obiettivo di una o più settimane ("imparare a suonare la chitarra"). Lungo termine: lo scopo di vita, che difficilmente svilupperemo ma serve nelle conversazioni.
- **Un obiettivo fallito si nota secondo il carattere**: chi è riservato se lo tiene, gli altri ne parlano e girano voci.
- **Il giocatore può chiedere un favore** ("mi ripari la porta?") che diventa un obiettivo dell'NPC, se si fida.

| Orizzonte | Dove vive nel codice | Stato |
| --- | --- | --- |
| Breve | Utility AI e agenda (`NpcMind.choose_action`, `Agenda`) | fatto (PR #46) |
| Medio | `GoalDefinition` + `Goal` + `GoalBook` in `sim/goals/` | O1–O4 fatti |
| Lungo | `NpcDefinition.life_goal`, una frase per NPC | scritto, visibile in F3 e chiedibile nel dialogo |

---

## 1. Cosa si vede giocando

- Ernesto il lunedì dice che il tetto perde. Martedì va nel bosco a far legna in più, mercoledì passa dal fabbro per i chiodi, giovedì è sul tetto. Se gli rubi i chiodi, giovedì non ci sale: torna dal fabbro, è di cattivo umore e lo racconta all'osteria.
- Giulia vuole la foto del registro della miniera: prima deve sapere dov'è (chiede in giro), poi andarci quando non c'è nessuno.
- In F3, sotto l'agenda, compare "obiettivo: Riparare il tetto, passo 2 di 4 (chiodi dal fabbro), entro venerdì".
- Chiedendo "cosa fai?" l'NPC risponde con l'obiettivo, non solo con l'azione del momento.

Un obiettivo si può **aiutare** (gli porti i chiodi: affetto e fiducia) o **ostacolare** (glieli rubi). È il primo punto in cui il giocatore cambia la settimana di un NPC, non solo il suo quarto d'ora.

---

## 2. La scelta: ricette, non un pianificatore libero

Tre strade possibili:

| Strada | Come funziona | Per noi |
| --- | --- | --- |
| **GOAP** | ogni azione ha precondizioni ed effetti, un algoritmo cerca la catena | potente, ma con 5 NPC e poche decine di azioni produce piani strani e difficili da leggere in F3; costa molto da tarare |
| **Ricette (HTN leggero)** | ogni obiettivo ha una o più ricette scritte a mano: passi in ordine, ognuno con condizioni | **scelta**: pochi dati, piani sempre sensati, facile da scrivere per chi non programma |
| **LimboAI / behavior tree** | alberi nell'editor | serve per il *come* si fa un'azione, non per il *cosa voglio questa settimana*; resta fuori |

Si parte con le ricette. Se un giorno serviranno piani che nessuno ha scritto, i passi hanno già condizioni ed effetti dichiarati: un cercatore tipo GOAP si può aggiungere sopra senza rifare i dati.

**Regola che tiene tutto insieme: l'obiettivo non comanda il corpo.** Un passo pronto diventa una **voce dell'agenda** (`Agenda.add()`), con orario, importanza ed esito come ogni impegno. Tutto quello che l'agenda già fa vale gratis: il bisogno urgente passa davanti, l'impegno riprende, saltarlo pesa sull'umore, si vede in F3.

---

## 3. I pezzi

```
 PERCHÉ                      COSA VUOLE                 COME                       QUANDO
 ──────                      ──────────                 ────                       ──────
 carattere, mestiere   ┐
 stagione, eventi      ├─▶   OBIETTIVO attivo    ─▶    RICETTA (passi)     ─▶    voce in AGENDA   ─▶  azione
 ricordi, richieste    ┘     (uno o due per NPC)        con condizioni             (il passo pronto)
                                    ▲                          │
                                    └── esito del passo ◀──────┘   (fatto, fallito: ripiego o rinuncia)
```

### Dati (in `data/obiettivi/`, modificabili dall'editor)

**`GoalDefinition`** (`sim/goals/goal_definition.gd`, `Resource`): il modello di un obiettivo.

| Campo | Esempio |
| --- | --- |
| `id`, `label` | `&"riparare_tetto"`, "Riparare il tetto" |
| `steps: Array[GoalStep]` | i passi in ordine |
| `deadline_days` | 5 (oltre, l'obiettivo fallisce) |
| `importance` | 0.6 (passa alle voci d'agenda) |
| `reward_mood`, `fail_mood` | +15, −20 |
| `auto` + condizioni | quando nasce da solo: `seasons`, `repeat_weekday`, `remembers_verb` / `remembers_object`, `sees_sad_below` (qualcuno giù di morale nello stesso luogo), `min_trait`, `daily_chance`; tutte quelle scritte devono valere |
| `cooldown_days`, `once` | pausa prima di rifarlo, o una volta sola |
| `about_mood` | umore dato alla persona di cui parla, se riesce |

**`GoalStep`** (`Resource`): un passo.

| Campo | Esempio |
| --- | --- |
| `label` | "Chiodi dal fabbro" |
| `action_id` | un'`NpcAction` dell'NPC (o comune a tutti) |
| `hours` | quante ore dedicarci in tutto |
| `needs_item`, `needs_count` | `&"chiodi"`, 1: senza, il passo non parte |
| `needs_knowledge` | un fatto che deve sapere (dove sta il registro) |
| `window` | fascia oraria e giorni in cui si può fare |
| `fallback: GoalStep` | cosa fare se la condizione manca (comprare, chiedere, cercare) |
| `gives_item`, `gives_count` | cosa ottiene finito il passo (i chiodi) |
| `uses_up` | finito il passo, quello che serviva sparisce (la legna spaccata) |
| `once_a_day` | al massimo una sessione al giorno |

Le condizioni usano solo cose che esistono già: inventario (`AgentState`), luoghi aperti (`WorldContext`), conoscenze e ricordi (`MemoryStore`), ora e giorno.

### Stato vivo (in `sim/goals/`, salvabile)

**`Goal`** (`RefCounted`, con `to_dict`/`from_dict`): un obiettivo in corso di un NPC. Tiene l'id del modello, il passo corrente, le ore fatte, il giorno di nascita, i tentativi falliti e lo stato (`ACTIVE`, `BLOCKED`, `DONE`, `FAILED`, `DROPPED`).

**`GoalBook`** (`RefCounted`, logica pura, in `NpcMind.goals`; nella prima stesura si chiamava `GoalPlanner`): tiene gli obiettivi di un NPC e a ogni tick, per quelli senza una voce in attesa:

1. se non c'è un obiettivo attivo, sceglie tra quelli i cui `triggers` valgono (peso dal carattere, estrazione con `ctx.rng`);
2. guarda il passo corrente: se le condizioni ci sono, lo mette in agenda nella prima finestra libera di oggi o domani (non sopra un impegno più importante);
3. se manca qualcosa, mette in agenda il `fallback`; se non c'è ripiego, l'obiettivo è `BLOCKED` e l'NPC se ne lamenta;
4. alla scadenza, o dopo tre passi falliti, `FAILED`: umore giù, ricordo, e materia per le voci.

`NpcMind` tiene `goals: GoalBook` (al massimo due aperti) e lo chiama dal `tick`, nello stesso punto in cui oggi pianifica la giornata. L'esito di un passo arriva dal segnale che c'è già, `commitment_resolved`: la voce d'agenda porta l'id dell'obiettivo.

### Cosa cambia nel codice che c'è

| Dove | Cosa |
| --- | --- |
| `Agenda.add()` | un campo in più nella voce: `goal` (id dell'obiettivo, vuoto per gli impegni fissi) |
| `NpcMind` | `goals`, chiamata al planner, `current_goal_text()` per F3 e frasi |
| `NpcDefinition` | `goals: Array[GoalDefinition]` (quelli che questo NPC può darsi) |
| `ui/npc_card.gd` | riga "obiettivo" |
| frasario | situazioni facoltative `obiettivo`, `obiettivo_bloccato`, `obiettivo_riuscito` |
| `MemoryText` | verbi `achieved`, `gave_up_on` |

Niente in `actors/`: il corpo continua a eseguire `mind.current`.

---

## 4. Primi obiettivi (uno per NPC, da ritoccare)

| NPC | Obiettivo | Passi | Nasce quando |
| --- | --- | --- | --- |
| **Ernesto** | Legna per l'inverno | far legna nel bosco (3 volte), spaccarla, accatastarla | ottobre, una volta |
| **Ernesto** | Statuina per la festa | legna buona, intagliare 6 ore, portarla in chiesa | prima di una domenica |
| **Rosa** | Cena speciale del sabato | spesa grossa, cucinare a lungo, servire | ogni venerdì |
| **Don Livio** | Visitare chi sta male | sapere chi è di cattivo umore (voci), andarci, tornarci | qualcuno ha umore basso da due giorni |
| **Giulia** | Foto del registro della miniera | sapere dov'è, andarci di giorno, fotografare, riordinare le ricerche | curiosità alta, dopo aver sentito una voce sulla miniera |
| **Ottavio** | Ritrovare la capra | cercare al pascolo, nel bosco, chiedere all'osteria | evento del Director |

Bastano attività e animazioni che ci sono. Mancano due oggetti (`chiodi`, `statuina`) e la catasta come postazione, da chiedere al thread dei modelli quando si arriva lì.

---

## 5. Ordine dei lavori (PR piccole)

| PR | Cosa | Si vede |
| --- | --- | --- |
| **O1** (fatta) | `GoalDefinition`, `GoalStep`, `Goal`, `GoalBook` con test; campo `goal` nell'agenda; righe "obiettivo" e "scopo di vita" in F3; primo obiettivo: la legna per l'inverno di Ernesto | Ernesto va nel bosco e poi spacca la legna nei buchi liberi della giornata, e in F3 si legge a che passo è |
| **O2** (fatta) | passi che chiedono, consumano e danno oggetti (`needs_item`, `uses_up`, `gives_item`), ripieghi, obiettivo fermo (`BLOCKED`, con umore e ricordo `stuck_on`), passi da una volta al giorno (`once_a_day`), obiettivi che rinascono ogni settimana (`repeat_weekday`); "Legna per l'inverno" e "Cena speciale del sabato"; agenda e obiettivi escono da `npc_mind.gd` in `sim/mind_planning.gd` | Ernesto fa legna per tre giorni di fila, la spacca e poi smette; Rosa il venerdì ritira le provviste e il sabato cucina |
| **O3** (fatta) | nascita dagli inneschi (`GoalDefinition.auto` con `seasons`, `min_trait`, `remembers_verb`, `sees_sad_below`, `daily_chance`, `cooldown_days`, `once`, guardati da `GoalTriggers`); obiettivi che parlano di qualcuno (`Goal.about`, passi a casa sua, `about_mood` per lui); scadenza e fallimento con umore e ricordo; "Stare vicino a chi sta male" (Don Livio), "Fotografare i larici" (Giulia), "Rimettersi in pari con le bestie" (Ottavio) | gli obiettivi nascono da soli e possono andare male |
| **O4** (fatta) | `GoalTalk`: "cosa fa?" racconta l'obiettivo; portare l'oggetto che manca dà affetto e fiducia (rubarlo fa scattare il ripiego o ferma l'obiettivo); **favori chiesti dal giocatore** (`NpcDefinition.favours`, `ask_text`, `min_rapport`, consegna a obiettivo finito); scopo di vita detto solo con abbastanza intesa; obiettivo fermo o fallito raccontato o taciuto secondo il carattere (riservato = socievolezza sotto 40, vale anche per le voci tra NPC) | il giocatore entra nella settimana di un NPC |

O1 e O2 toccano `sim/npc_mind.gd` e `sim/schedule/agenda.gd`: una PR alla volta. `npc_mind.gd` è già a 430 righe: con O1 l'agenda e gli obiettivi escono in un aiutante (`sim/mind_planning.gd`).

Prova: `test_goals.gd` (planner da solo e nella mente) e, in `test_village_day.gd`, "in due settimane ogni NPC chiude almeno un obiettivo e l'agenda fissa resta rispettata al 70%".

---

## 6. Come si aggancia ai gradini dopo

- **Ricordi che cambiano le scelte** (gradino 3): gli inneschi leggono già i ricordi; un obiettivo fallito per colpa di qualcuno abbassa la fiducia verso di lui.
- **Intenzioni sociali** (gradino 4): "andare a trovare Rosa", "chiedere scusa", "vendicarsi" sono obiettivi con una persona come bersaglio; serve solo un campo `target_npc` nei passi.
- **Eventi del Director** (gradino 5): uno storylet può dare un obiettivo a un NPC (`mind.give_goal()`), invece di muoverlo a mano.
- **Voce con LLM** (ultimo): l'obiettivo attivo e il passo corrente sono il contesto giusto da passare a chi scrive le battute.

---

## 7. Domande risolte e una aperta

Risolte il 30/11/2026 (vedi in testa): tre orizzonti, favori del giocatore sì, fallimento visibile secondo il carattere.

Aperta: per "riservato" oggi c'è solo la **socievolezza** (Ernesto 25 e Ottavio 20 tacerebbero, Rosa 90 lo direbbe a tutti). Se serve un tratto a parte, va aggiunto a `Personality` insieme agli altri che mancano (orgoglio, ansia, gusti, valori): è materia per una scheda sul carattere.
