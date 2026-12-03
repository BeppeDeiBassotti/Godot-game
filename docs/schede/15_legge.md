# Scheda 15 — La legge: l'appuntato e la cella

Release 0.7, passo N8 della [scheda 14](14_nuovi_abitanti.md). Scritta prima del codice (03/12/2026).

> Decisione dell'utente (03/12/2026): "non blocchiamo nulla, ma ad ogni azione ha le sue conseguenze. Quando ci sarà il carabiniere, tenterà di arrestare chi ha abusato di bambini (e anche di adulti ovviamente)."

## 1. L'idea in breve

In paese arriva **l'appuntato Salvatore Cuccurullo** (31 anni, la caserma). Non vede tutto: sa solo quello che sa la sua mente, come ogni abitante (ricordi visti o sentiti dire, `Memory`). Quando sa di un fatto che la legge punisce, va a cercare il colpevole:

| Cosa sa | Grado (`Offense.GRADES`) | Cosa fa |
| --- | --- | --- |
| stramberia (sedia spostata, gironzolare) | ODD | niente: al massimo chiede spiegazioni nel dialogo (`ExplainTalk`, c'è già) |
| bravata (entrare in casa d'altri, scasso, roba portata via) | NUISANCE | **multa** piccola |
| furto | THEFT | **multa** |
| bestie ferite o ammazzate, esplosioni | VIOLENCE / GRAVE sulle bestie | **multa** salata |
| minacce, botte, mandare a terra **una persona** | VIOLENCE | **arresto**: qualche ora in cella |
| quasi ammazzato, ammazzato | GRAVE | **arresto**: tanto tempo in cella, niente cauzione |

Se la vittima è un **bambino** le ore raddoppiano e la cauzione non c'è. Chi non può pagare la multa va in cella per le ore che la multa vale. Il giocatore **e gli abitanti** si possono arrestare (non i bambini, non l'appuntato stesso).

Niente è vietato: se scappi, se lo meni, se scassi la cella, sono tutti fatti nuovi con il loro grado.

## 2. Da dove sa le cose

Nessuna scorciatoia: l'appuntato è un abitante.

- vede con i suoi occhi (percezione, testimone di `WorldState.report_hit()`);
- sente le voci in paese (`RumorExchange`), e chi ha voglia di denunciare (`Offense.denounce`) ci prova anche con lui;
- è l'autorità di `LawRules.authority()`: chi trova un morto corre da lui e gli dice chi è stato (`WorldState.death_reported`).

Per muoversi gli serve un fatto **credibile**: visto, oppure sentito con affidabilità da `Justice.MIN_RELIABILITY` (0,55) in su. Una voce deformata e poco credibile non basta (ma se è abbastanza credibile può anche sbagliare persona: succede).

## 3. Il caso, l'inseguimento, l'arresto

Regole pure in `sim/law/` (R1: niente `Node`, casualità passata da fuori):

- `Justice` (`sim/law/justice.gd`): da quello che l'appuntato sa di una persona, dopo l'ultima volta che ha già pagato, fa il **caso** (`Justice.case_for()`: sanzione, ore di cella, multa, cauzione, il fatto peggiore) e sceglie **chi inseguire per primo** (`Justice.next_culprit()`: il caso più pesante). Tabelle `ARREST_HOURS` (per verbo) e `FINES` (per grado, con i casi delle bestie).
- `LawBook` (`sim/law/law_book.gd`): lo stato, salvato nella sezione `legge` (ordine 55): chi sta inseguendo e da quando, fino a quando ogni persona ha già pagato (`settled`: i fatti di prima non contano più), chi è in cella, fino a quando e con che cauzione.

Il giro (aiutante `WorldLaw`, `autoload/world_law.gd`, come `WorldCombat`):

1. A ogni tick della sua mente, se è sveglio, in piedi e non in cella, l'appuntato apre il caso più pesante (`LawBook.pursuit`).
2. Il corpo (`actors/npc/npc_law.gd`, `NpcLaw`) va dal colpevole camminando, e corre quando è vicino. Lo chiama ad alta voce ("Alt! Lei! Favorisca i documenti!").
3. Arrivato a `Justice.REACH` metri: **multa** (`Money.pay()`, i soldi vanno allo Stato) o **arresto**: il colpevole finisce nella cella della caserma, la porta a sbarre si chiude a chiave (`cella`, `LockRegistry`), il fatto "l'ha arrestato" gira in paese (`RumorBus.report()`).
4. Se non ci arriva in `Justice.GIVE_UP_HOURS` lascia perdere e ci riprova dopo `Justice.RETRY_HOURS`.

## 4. In cella

- **Aspettare**: alla fine della pena la porta si apre da sola (si può far passare il tempo dal menu di pausa).
- **Pagare la cauzione**: E sulla porta della cella, `Justice.BAIL_PER_HOUR` euro per ogni ora che manca. Non per chi ha ammazzato o quasi, né per chi ha toccato un bambino.
- **Scassinare** la porta (F, `LockRules`): si esce, ma è un'evasione (`escaped_cell`, grado NUISANCE, "un evaso"). I fatti per cui era dentro tornano da pagare, con qualche ora in più.

Un abitante in cella resta lì (il corpo non segue la mente) finché non esce.

## 5. L'abitante

Salvatore Cuccurullo, 31, napoletano, formale e verbalizzante ("si dà atto che", "favorisca i documenti"), nostalgia del mare, ha sempre freddo. Lavoro: caserma (ufficio, verbali, giro di pattuglia), la sera telefona a casa. Fuma sigarette in pubblico; la cocaina la prende **di nascosto** dall'armadio dei reperti (scheda 16, S2). Segreti: la cella non è mai stata usata; l'hanno mandato quassù per punizione e alla madre scrive che è maresciallo. Con il sindaco si danno del Lei e si sopportano; la maestra gli piace.

## 6. Dopo (non in questo passo)

- **S5** della scheda 16: sequestro delle sostanze, verbale per chi ne ha addosso (tag `droga`).
- Interrogatori nel dialogo: "Dove si trovava ieri sera?", testimonianze raccolte di casa in casa.
- Ordinanze del sindaco come storylet del regista.
- Un'autorità esterna (carabinieri dalla valle) se l'appuntato muore: per ora, morto lui, nessuno arresta più (`LawRules.authority()` ripiega sul sindaco solo per le denunce).

## 7. Passi

| Sigla | Cosa | PR |
| --- | --- | --- |
| L1 | Appuntato, caserma, cella con serratura, `Justice` + `LawBook` + `WorldLaw` + `NpcLaw`: multe, arresti, cauzione, evasione | N8 |
| L2 | Sequestro delle sostanze (S5) e interrogatori | dopo la 0.7 |
