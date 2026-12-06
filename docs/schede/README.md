# Schede tecniche dei prossimi sistemi

Schede scritte **prima del codice** (30/11/2026). Dicono cosa costruire, dove metterlo secondo `docs/ARCHITETTURA.md` (regole R1–R13) e in che ordine. Non sono design narrativo: lore e dialoghi li segue un altro thread.

| # | Scheda | In una riga |
| --- | --- | --- |
| 1 | [Proprietà, allerta e fiducia](01_proprieta_allerta_fiducia.md) | Case, stanze e contenitori hanno un padrone e un livello di accesso; chi viene visto dove non deve commette un'offesa; gli NPC vanno in guardia; la fiducia decide cosa ti lasciano fare |
| 2 | [Ostilità e combattimento](02_ostilita_combattimento.md) | Sinistro attacca, destro para; armi da fuoco quasi letali, mortali a testa e cuore; gli NPC scelgono se minacciare, colpire o scappare |
| 3 | [Ingombranti e lancio](03_ingombranti_lancio.md) | Lanciare per distrarre o colpire; casse e sacchi a due mani; tronchi e corpi trascinati |
| 5 | [Vita degli NPC](05_vita_npc.md) | **Priorità del progetto.** Agenda con impegni morbidi ed esiti che pesano sull'umore, postazioni e animazioni per ogni attività, scala del tempo, giornate tipo |
| 6 | [Obiettivi a più passi](06_obiettivi.md) | Dopo la routine: un NPC si dà uno scopo che dura giorni (legna per l'inverno, la cena del sabato), lo spezza in passi che entrano in agenda, e il giocatore può aiutarlo o ostacolarlo |
| 7 | [Ricordi che cambiano le scelte](07_ricordi_e_scelte.md) | Dopo gli obiettivi: i ricordi su una persona diventano un giudizio che pesa su dove andare, con chi parlare, quali impegni rispettare; rancore, perdono e rimedi secondo il carattere |
| 8 | [Intenzioni sociali](08_intenzioni_sociali.md) | Dopo i ricordi: un abitante vuole qualcosa da una persona precisa (ringraziare, fare pace, stare insieme, sparlare, aiutare) e si muove per ottenerlo: visite, inviti, parole con uno scopo, e viene incontro anche al giocatore |
| 9 | [Il regista](09_regista.md) | Dopo le intenzioni: il regista misura il paese (tensione, coesione, calma) e sceglie quando far scattare un evento con un motivo vero; gli eventi usano solo le leve che ci sono già (obiettivi, agenda, ricordi, intenzioni) |
| 10 | [Facce, reazioni e carattere](10_facce_e_carattere.md) | Tratti, valori, gusti e hobby che pesano sulle scelte; il carattere che cambia piano; la nuvoletta di reazione dopo ogni interazione e una faccia che segue umore e carattere e tradisce chi mente |
| 13 | [Economia](13_economia.md) | Euro in tasca, listino, ognuno stima le cose secondo bisogni, carattere e rapporti; comprare, vendere, contrattare e barattare; poi i mestieri |
| 14 | [Nuovi abitanti](14_nuovi_abitanti.md) | Release 0.7: nove abitanti nuovi (Ines e Michele, Gigi, sindaco, la Pina e Nino, carabiniere, margaro con la capra, medico, maestra), gli edifici che servono e le cose nuove che il paese deve saper fare (bambini, capra che segue, cella, negozio, cure) |
| 15 | [La legge](15_legge.md) | L'appuntato sa solo quello che sa la sua mente: multe per bravate e furti, cella per chi fa del male a una persona (il doppio se è un bambino), cauzione, evasione |
| 16 | [Sostanze](16_sostanze.md) | Alcol, tabacco e droghe: grappa che rovescia la visuale, cocaina ×2, canapa ×0,5 e verde, metanfetamina ×3 che storpia le parole; gli abitanti che se ne accorgono; chi fuma e chi si fa; il tossico |
| 18 | [Segreti, indizi e leve](18_segreti_e_leve.md) | Versione 0.8: un segreto è un fatto che ancora non gira; il giocatore lo scopre a gradi dagli indizi (oggetti, posti, discorsi origliati, pedinamenti, confidenze) e lo usa nel dialogo (metterlo davanti, silenzio, ricatto, dirlo in giro, denuncia); percentuale di riuscita a destra delle righe; voci che si deformano |
| 19 | [Copertura dei dialoghi e scene](19_copertura_e_scene.md) | Versione 0.9: una prova automatica legge le voci e dice, abitante per abitante, dove non ha parole sue, dove ne ha una sola e quali frasi sono doppie; il formato delle scene scritte a mano, con scelte, prove con la percentuale, finali che lasciano il segno |
| 20 | [Case, stanze e allerta](20_case_e_stanze.md) | Versione 0.10: ogni edificio diviso in stanze con un livello di accesso (all'aperto, pubblica, ospiti, privata, proibita); "in casa" solo tra i muri, nell'orto il padrone viene a chiedere; reazione a gradini; allerta generale degli abitanti e inquietudine che dura giorni; vedere altri abitanti, oggetti e corpi; oggetti per terra nella simulazione; latrine con muri e porta; armeria e arena degli zombie a nord |
| 21 | [Cose da fare: la casa della zia](21_cose_da_fare_e_casa.md) | Versione 0.11: dieci lavori in cinque parti (tetto, finestre, stufa, letto, acqua), ognuno con materiali che si consumano, attrezzi, ore e a volte due mani in più; l'aiuto degli abitanti è un favore che passa dalla loro agenda; la casa sistemata dà riparo, tepore, riposo e acqua |
| 4 | [Salvataggio](04_salvataggio.md) | Si salva solo la simulazione in un file JSON con versione; ogni classe nuova nasce già salvabile |

## Ordine consigliato

> **Superato dal 01/12/2026.** L'ordine attuale delle versioni e delle PR sta in [`docs/ROADMAP.md`](../ROADMAP.md), che dice anche cosa di queste schede è già fatto. La tabella qui sotto resta come storia.

Segue l'ordine che l'utente ha dato al lavoro (proprietà e allerta → ingombranti e lancio → combattimento → salvataggio), spezzato in PR piccole. Le sigle sono quelle delle tabelle in fondo a ogni scheda.

| Passo | PR | Cosa si vede giocando alla fine del passo |
| --- | --- | --- |
| 0 | **S0** (regola) | Niente: da qui in poi ogni classe nuova sa salvarsi |
| 1 | **A1** stanze e accessi | F3 dice in che stanza sei e se puoi starci |
| 2 | **A2** offese e reazioni | Entri in camera di Rosa: ti avverte, poi si arrabbia. Sparisce una cosa da casa: se ne accorge |
| 3 | **A3** allerta | Un rumore di notte: Ernesto si alza a controllare e da domani chiude a chiave |
| 4 | **L1** lancio | Tiri un sasso dietro la casa: Giulia va a guardare e tu entri |
| 5 | **A4** fiducia | Chi si fida ti lascia solo in casa, ti presta le cose; puoi far accusare un altro |
| 6 | **L2** a due mani | Porti via la damigiana di Rosa, ma ti vedono tutti |
| 7 | **C1** salute, danni, morte | Le armi che hai già funzionano sugli NPC, con testa e cuore |
| 8 | **C2** attacco e parata | Tasto destro para; i fendenti hanno una preparazione |
| 9 | **C3** NPC che combattono | Chi è aggredito colpisce, scappa o alza le mani |
| 10 | **L3** trascinare, **C4** conseguenze | Trascini un corpo; il paese nota chi manca |
| 11 | **S1 → S4** salvataggio | Chiudi il gioco e lo ritrovi com'era |

**S1** (i debiti tecnici del salvataggio) non aspetta il passo 11: conviene farlo presto e in parallelo, perché ogni sistema nuovo che ci si appoggia sopra rende più caro sistemarli dopo.

## Dipendenze

```
PR #23 percezione (unita)
   │
   ▼
  A1 stanze ──▶ A2 offese ──▶ A3 allerta ──▶ A4 fiducia
                  │             │
                  │             ├──▶ L1 lancio (il rumore distrae)
                  ├──▶ L2 a due mani (portare roba altrui è un'offesa)
                  ▼
                 C1 danni e morte ──▶ C2 attacco/parata ──▶ C3 NPC combattono ──▶ C4 conseguenze
                  │                                                                 ▲
                  └──▶ L3 trascinare (corpi) ───────────────────────────────────────┘

  S0 (regola, subito) ─ ─ ▶ S1 debiti (in parallelo) ──▶ S2 ──▶ S3 ──▶ S4
```

Punti d'aggancio condivisi, che le schede usano tutte allo stesso modo:

| Aggancio | Nasce in | Lo usano |
| --- | --- | --- |
| `WorldState.report_offense()` | A2 | furti, violazioni, lancio, armi, uccisioni |
| `Hostility.reaction_to(offense, ...)` | A2 | tutte le reazioni, fino al grado "Aggredisce" (C3) |
| `Alertness` in `NpcMind` | A3 | rumori, lanci, spari, corpi trovati |
| `Character.take_hit(..., attacker_id)` | C1 | armi, lanci, animali |
| `WorldState.kill()` | C1 | armi, emorragie, funghi mortali |
| `AgentState.arms` | L2 | ingombranti, percezione, salvataggio |
| `to_dict()` / `from_dict()` | S0 | tutto |

## File caldi: una PR alla volta

Queste PR toccano quasi tutte `actors/character/character.gd`, `actors/npc/npc.gd`, `autoload/world_state.gd`, `sim/relationship.gd` e `sim/perception/hostility.gd`. Vanno fatte **in fila, non in parallelo** (sezione 3 di `docs/ARCHITETTURA.md`), tranne S1 che tocca altri file.

## Decisioni prese

- **La morte degli NPC è permanente, con soccorso** (utente, 30/11/2026): chi cade a terra resta moribondo qualche ora e si salva se qualcuno lo soccorre; testa e cuore uccidono subito e per sempre. Dettagli nella scheda 2.

## Domande aperte per l'utente (non bloccano)

1. Salvataggi liberi o uno solo per partita? (scheda 4)
2. Salute a schermo con una barra, o solo effetti sulla vista? (scheda 2)

## Cosa va aggiornato altrove quando queste schede diventano codice

- `docs/GDD.md` e il documento online: il combattimento era "fuori, probabilmente mai"; l'indicatore di sospetto era escluso.
- `docs/ARCHITETTURA.md`: nuove righe nella tabella R6 (offese, colpi, morte, braccia) e i debiti D11, S-a, S-b, S-d.
