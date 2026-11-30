# Scheda 7: ricordi che cambiano le scelte

Scritta il 30/11/2026 dal thread "Dare agli NPC una routine vera", dopo gli obiettivi (scheda 6, PR #49–#54). È il terzo gradino della vita degli NPC: routine, obiettivi, e ora **quello che è successo ieri cambia quello che fanno oggi**. Solo progetto, niente codice.

Oggi un NPC ricorda (`Memory`: chi ha fatto cosa, dove, quando, con un peso emotivo), racconta i ricordi come voci e li usa in qualche frase. Ma la sua giornata è la stessa sia che ieri Rosa lo abbia insultato sia che gli abbia portato la cena. I ricordi stanno in un cassetto: questa scheda li collega alle scelte.

Fuori da questa scheda, per decisione dell'utente: espressioni del viso e nuvoletta di reazione dopo ogni scambio. Arrivano dopo e leggeranno i valori che nascono qui (sezione 6).

---

## 1. Cosa si vede giocando

- Insulti Ernesto in piazza. Per due giorni, quando ti vede arrivare alla fontana, se ne va a bere a casa. Se gli chiedi un favore dice di no e ti dice perché.
- Rosa viene a sapere (da una voce) che Ottavio parla male della sua cucina. Giovedì sera gioca a carte lo stesso, perché ci tiene, ma non si siede a chiacchierare con lui e lo serve per ultimo. Giulia, più impulsiva, al posto suo avrebbe saltato la serata.
- Porti a don Livio la candela che gli mancava. Il giorno dopo passa lui a trovarti in piazza, e se gli chiedi un favore lo fa più volentieri.
- Ottavio trova la porta della stalla forzata. Per una settimana torna dal pascolo un'ora prima e chiude a chiave.
- Dopo un mese Ernesto non ricorda più l'insulto, ma gli è rimasto che "quello lì non mi è mai piaciuto".
- In F3, nella scheda dell'NPC: "di te: stima −18 = affetto 6 −24 per i ricordi (il forestiero ha insultato Ernesto)".

Il giocatore può **rimediare**: chiedere scusa, fare un regalo, fare un favore. Quanto basta dipende dal carattere.

---

## 2. La scelta: i ricordi diventano un giudizio, e il giudizio pesa sulle azioni

Tre strade possibili:

| Strada | Come funziona | Per noi |
| --- | --- | --- |
| **Regole a mano** | "se ricorda un insulto, evita la piazza" scritto caso per caso | veloce per tre casi, ingestibile per trenta |
| **Giudizio + pesi** | ogni ricordo che riguarda qualcuno entra in un numero (cosa penso di lui adesso); le azioni che coinvolgono quella persona o quel luogo vengono pesate con quel numero | **scelta**: un solo meccanismo, si legge in F3, funziona anche per i ricordi che aggiungeremo dopo |
| **LLM che decide** | il modello legge i ricordi e sceglie | escluso: la simulazione decide, l'LLM in futuro darà solo la voce |

Regola come per gli obiettivi: **un ricordo non comanda il corpo**. Alza o abbassa il punteggio di azioni che l'NPC sa già fare (Utility AI), oppure fa nascere un obiettivo (`GoalTriggers`, c'è già `remembers_verb`). Bisogni urgenti e impegni importanti vincono comunque.

### I tre valori

| Valore | Cos'è | Dove vive |
| --- | --- | --- |
| **Giudizio fresco** | somma dei ricordi vivi su una persona: peso emotivo × quanto è vivo × quanto ci credo. Sale e scende in giorni | calcolato da `MemoryStore`, non salvato |
| **Affetto e fiducia** | il rapporto di fondo, lento | `Relationship` (c'è già) |
| **Residuo** | quando un ricordo forte viene dimenticato, una parte del suo peso passa all'affetto di base: non ricordo il perché, ma mi è rimasto | `Relationship.baseline_affection` (c'è già, oggi non lo tocca nessuno dopo la nascita) |

Quello che le scelte leggono è **la stima**: affetto + giudizio fresco, in una sola funzione (`NpcMind.regard_for(id)`). Così un vecchio amico che ti fa un torto resta un amico arrabbiato, e uno sconosciuto gentile non diventa un amico in un giorno.

Una voce sentita pesa meno di una cosa vista: metà, moltiplicata per la fiducia in chi l'ha raccontata. Se poi la voce si rivela falsa (`Memory.origin`, c'è già), il giudizio si sposta su chi l'ha inventata.

---

## 3. Cosa cambia nelle scelte

| Scelta | Oggi | Con i ricordi |
| --- | --- | --- |
| **Dove fare una cosa** | il posto aperto più vicino | a parità, evita il posto dove c'è qualcuno che stima poco, preferisce quello dove c'è qualcuno che stima |
| **Con chi parlare** | il primo che capita nello stesso luogo | sceglie secondo la stima; sotto una soglia non attacca discorso |
| **Compagnia** (`CompanyConsideration`) | 1 se c'è qualcuno | pesa chi c'è: gli amici attirano, gli antipatici respingono |
| **Impegni con altri** (carte, cena) | ci va sempre | l'importanza dell'impegno cala se c'è di mezzo qualcuno con cui ce l'ha; chi è impulsivo lo salta, chi è ligio va e tiene il muso |
| **Visite** | solo don Livio, per conforto | chi ha ricevuto un bene nasce con l'obiettivo di ricambiare; chi ha un torto fresco e carattere diretto va a dirlo in faccia |
| **Casa** | abitudine fissa delle chiavi | un furto o un'intrusione ricordati accorciano le uscite e chiudono la porta per qualche giorno (`Household.become_cautious()` c'è già) |
| **Con il giocatore** | fiducia e affetto | favori, confidenze e "posso entrare?" leggono la stima; l'NPC dice il motivo del no citando il ricordo |

I luoghi contano anche da soli: un ricordo brutto legato a un posto (`Memory.place`) lo rende meno attraente per qualche giorno, se c'è un'alternativa.

---

## 4. Quanto dura e come si rimedia

- Un ricordo sbiadisce con il tempo (`salience`, c'è già): quelli forti molto più piano.
- Il **carattere** cambia la velocità: chi ha moralità e fiducia alte perdona prima; chi è poco socievole rimugina. È una sola funzione, `forgiveness()`, che moltiplica il decadimento dei ricordi negativi.
- **Rimediare**: una scusa, un regalo o un favore lasciano un ricordo positivo sulla stessa persona, che compensa quello negativo. La scusa vale una volta per torto, e vale poco se il torto è grave.
- **Residuo**: solo i ricordi oltre un certo peso lasciano il segno nell'affetto di base, e solo una frazione. Una scortesia si dimentica del tutto, un furto no.

---

## 5. Dove va il codice

Secondo `docs/ARCHITETTURA.md`: tutto in `sim/`, salvabile, senza nodi.

| Pezzo | File | Note |
| --- | --- | --- |
| Giudizio fresco e residuo | `sim/memory_store.gd` (`regard()`, i dimenticati restituiti da `decay()`) | calcolo puro sui ricordi |
| Collegamento con la mente | `sim/mind_memory.gd` (`MindMemory`, aiutante di `NpcMind` come `MindPlanning`) | `regard_for()`, `forgiveness()`, residuo nell'affetto di base, ricordi che fanno nascere obiettivi. `npc_mind.gd` non cresce |
| Pesi sulle azioni | `sim/considerations/company_consideration.gd` (pesata), nuova `RegardConsideration`, scelta del luogo in `NpcAction` | guidato dai dati: un'azione sceglie se guardare la stima |
| Impegni con altri | `sim/schedule/agenda.gd` (`pull()` riceve uno sconto) | lo sconto lo calcola `MindMemory` |
| Dialogo | `sim/dialogue/` (scuse, motivo del rifiuto) | situazioni di frasario facoltative con battuta di ripiego |
| F3 | `ui/npc_card.gd` | "pensa di X: valore (motivo, quando)" |

Tre strati, non un doppio conteggio: oggi alcuni fatti toccano **subito** affetto e fiducia (insulto, furto visto), ma quel colpo torna verso la base in poche ore: è la rabbia del momento. Il giudizio fresco viene dal ricordo e dura giorni. Il residuo resta. Quali verbi giudicano chi li ha fatti lo dice una tabella sola (`MindMemory.JUDGED`): "ha lasciato perdere la legna" fa pena, non antipatia.

---

## 6. Ordine dei lavori (PR piccole)

| PR | Cosa | Si vede |
| --- | --- | --- |
| **M1** (fatto, PR #56) | Giudizio fresco, stima, residuo, perdono secondo il carattere, F3 | in F3 ogni NPC ha un'opinione motivata sugli altri e su di te, che cambia nei giorni |
| **M2** (fatto, PR #57) | La stima pesa su compagnia, con chi parlare, dove andare, impegni con altri | chi ce l'ha con qualcuno lo evita; la serata delle carte cambia secondo i rapporti |
| **M3** (fatto, PR #58) | Ricordi che fanno nascere obiettivi e abitudini: ricambiare, dirlo in faccia, stare in guardia a casa | visite nuove, case chiuse dopo un furto |
| **M4** (fatto, PR #59) | Con il giocatore: scuse, motivo dei rifiuti, favori e porta che leggono la stima | puoi rovinare un rapporto e ricucirlo, e capisci perché |

Ogni PR ha i suoi test in `tests/unit/` e ripassa `test_village_day.gd` e la prova lunga: la regola è che i rapporti cambiano la giornata **senza romperla** (gli impegni rispettati restano sopra il 70%).

Agganci per dopo: le **intenzioni sociali** (gradino 4) partono dalla stima; viso e nuvoletta leggeranno giudizio fresco (quello che prova) e, per chi mente, un valore mostrato diverso.

---

## 7. Domande per l'utente (non bloccanti)

Vado avanti con la proposta scritta tra parentesi; ognuna si cambia dopo con un numero.

1. **Quanto dura un rancore?** (Una scortesia due o tre giorni, un furto un paio di settimane, più un segno che resta. Cambia con il carattere.)
2. **Si può rimediare sempre?** (Sì, con scuse, regali e favori, ma le scuse valgono una volta per torto e poco per i torti gravi.)
3. **Un NPC può saltare un impegno fisso per un rancore?** (Sì, ma solo i più impulsivi, e solo per impegni con altri come le carte. Gli altri vanno e tengono il muso.)
4. **Una voce pesa quanto una cosa vista?** (No: metà, e ancora meno se chi la racconta non è creduto.)
5. **Gli NPC serbano rancore anche tra loro, da soli, senza il giocatore?** (Sì, ma piano: i torti tra NPC oggi nascono quasi solo dalle voci, quindi all'inizio il paese resta tranquillo finché non lo agiti tu.)
