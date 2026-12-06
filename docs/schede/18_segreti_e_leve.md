# Scheda 18 — Segreti, indizi e leve

Versione 0.8 "Segreti" di [`docs/PIANO_1_0.md`](../PIANO_1_0.md). Scritta prima del codice (05/12/2026). Dice **come funzionano** i segreti; **quali sono** lo decide il thread di scrittura ("Scrivere i segreti degli abitanti") con l'utente. Qui dentro non c'è nessun segreto vero: la meccanica li legge dai dati.

> Decisioni dell'utente (05/12/2026): tre segreti per abitante, di ogni tipo; i segreti delle persone e la miniera si scoprono fino in fondo; con un segreto in mano il giocatore può **ricattare, dirlo in giro, tenerlo per guadagnare fiducia, denunciare all'appuntato**; quando prova a **ingannare, intimidire o convincere**, a destra della riga compare la **percentuale di riuscita**, calcolata dalla simulazione (stima, carattere, cosa sa). Niente prove a dadi.

## 1. L'idea in breve

Quattro idee reggono tutto il resto.

1. **Un segreto è un fatto che ancora non gira.** Quando qualcuno lo viene a sapere diventa un ricordo normale (`Memory`: chi, cosa, a chi, dove) e da lì valgono le regole che ci sono già: la stima scende o sale dai ricordi (`MindMemory`), le voci passano di bocca in bocca (`RumorExchange`), il paese lo giudica con il suo grado (`Offense.GRADES`), l'appuntato apre il caso se la legge lo punisce (`Justice.case_for()`). Non si scrive una reazione a mano per nessun segreto.
2. **Sapere è a gradi, e viene dagli indizi.** Il giocatore passa da *sospetto* a *lo so* a *ho la prova*, sommando indizi trovati in modi diversi: oggetti, posti, discorsi origliati, cose viste di persona, risposte e confidenze.
3. **Le leve sono righe di dialogo.** Mettere uno davanti a quello che sai, ricattarlo, promettergli il silenzio, raccontarlo ad altri, portarlo all'appuntato: ognuna lascia ricordi veri in chi c'era, e le conseguenze nascono da quelli.
4. **La percentuale è il numero che la simulazione usa davvero.** La stessa funzione calcola il numero mostrato e decide l'esito. Non si tira un dado a ogni tentativo: riprovare la stessa cosa nello stesso giorno dà la stessa risposta, e per cambiarla bisogna cambiare i fatti (più stima, una prova in mano, un momento migliore).

Cosa esiste già e si riusa: `Secret` (oggi solo id, padrone, testo, esposizione e oggetti-indizio), `DialogueTopic.secret_id` con i tre livelli di sincerità e le bugie, `ShowItem` che riconosce un oggetto-indizio, `PressTalk` (minaccia, accusa, calma), `Challenge` e `ClaimJudge` (credibilità di quello che racconti), `PlayerKnowledge` (fatti, voci, cose guardate da vicino), il taccuino, le chiacchiere origliate (`WorldState.overhear()`), `Offense.belief()` e `denounce()`, `NpcTheft`, `Justice`.

## 2. I dati (R4: i tipi in `data/`, lo stato in `sim/`)

### Il segreto (`Secret`, `sim/secrets/secret.gd`)

La classe resta `Secret` (la usano già `NpcDefinition` e i frasari) ma diventa **solo un modello**: non tiene più l'esposizione (R5). Si sposta da `sim/secret.gd` a `sim/secrets/`.

| Campo | Cosa dice | Esempio di forma (non di contenuto) |
| --- | --- | --- |
| `id`, `owner_id` | Chi lo porta | `&"esempio"`, `&"abitante_a"` |
| `title` | Come lo chiama il taccuino quando lo sai | "Il doppio lavoro di A" |
| `vague_title` | Come lo chiama quando hai solo un sospetto | "A nasconde qualcosa, di notte" |
| `kind` | `SMALL` (piccolo e umano), `ABSURD` (assurdo), `DARK` (scuro) | serve al tono delle battute, non alle regole |
| `fact_verb`, `fact_object`, `fact_place` | **Il fatto** che il segreto diventa quando si sa (`Memory`: soggetto = padrone) | verbo preso dal vocabolario sotto |
| `told_as` | La frase con cui il fatto si racconta (`MemoryText`) | "{chi} di notte fa X a Y" |
| `vague_as` | Una o più versioni annacquate, per le voci deformate e per il sospetto | "{chi} di notte traffica qualcosa" |
| `involved` | Altri abitanti che ci sono dentro (complici): per loro il fatto vale uguale | i tre della miniera condividono un segreto solo |
| `known_by` | Chi lo sa dall'inizio senza esserci dentro (la moglie, il confessore) | parte con il ricordo già in testa |
| `stake` | Quanto ha da perdere il padrone, 0–100 | pesa su ricatto, paura, voglia di negare |
| `cover` | Cosa racconta al posto della verità (situazione di frasario o testo) | la bugia degli argomenti e di "cosa stai facendo?" |
| `aftermath` | Cosa succede quando è di dominio pubblico: voci da un elenco chiuso (sezione 7) | `[&"rompe_coppia", &"smette"]` |
| `clues` | Gli indizi (sotto) | almeno due, di tipo diverso |

**Vocabolario dei fatti.** Il grado con cui il paese giudica un segreto non sta nel segreto: sta nel suo verbo, in `Offense.GRADES`, come per ogni altro fatto. I segreti usano poche **famiglie di verbi**, ognuna con una riga nelle tabelle che ci sono già (`Offense.GRADES`, `Offense.VERB_LABELS`, e `Justice.ARREST_HOURS` o `FINES` se è un reato). Proposta di partenza, che il thread dei dati allarga se serve:

| Verbo | Per segreti come | Grado | Legge |
| --- | --- | --- | --- |
| `odd_habit` | manie, stranezze, vergogne piccole | ODD | no |
| `lied_about_self` | passato inventato, titoli falsi | ODD | no |
| `cheats_on` | tradimenti | NUISANCE | no (ma `Bonds` ci pensa: gelosia, rottura) |
| `fathered` / `hides_kin` | figli e parentele nascoste | NUISANCE | no |
| `owes` / `gambles` | debiti, vizi | NUISANCE | no |
| `uses_drugs` | sostanze di nascosto | NUISANCE | multa (scheda 16, S5) |
| `snoops` | chi apre la posta, chi spia | THEFT | multa |
| `embezzled` | soldi presi dove non si doveva | THEFT | multa grossa o cella |
| `cooks_drugs` | fabbricare droga (la miniera; fino al 06/12 era `smuggles`, contrabbando) | THEFT | cella |
| `harmed`, `killed` | il male fatto a qualcuno | VIOLENCE, GRAVE | cella (ci sono già) |

Un segreto nuovo sceglie un verbo; un verbo nuovo è una riga in quelle tabelle e una in `MemoryText`. Nessun `if` per segreto.

### L'indizio (`Clue`, `sim/secrets/clue.gd`)

| Campo | Cosa dice |
| --- | --- |
| `id`, `secret_id` | |
| `kind` | `ITEM` un oggetto trovato o letto · `PLACE` una cosa guardata da vicino in un posto · `OVERHEARD` un discorso origliato · `WITNESSED` il padrone visto fare una cosa · `TOLD` una risposta o una confidenza · `TESTIMONY` un altro abitante che racconta |
| `ref` | A cosa si aggancia: id dell'oggetto; id della cosa vista (`PlayerKnowledge.thing_id`); situazione di chiacchiera e tra chi; id dell'azione e del luogo; id dell'argomento e livello |
| `hours` | Fascia oraria in cui vale (facoltativa: la lanterna accesa si vede solo di notte) |
| `strength` | Quanto pesa, 0–100 |
| `proof` | È una **prova**: si può mostrare, consegnare, rubare, distruggere |
| `needs` | Indizi che bisogna avere prima perché questo "parli" (una chiave senza la porta non dice niente) |
| `note` | La riga che compare nel taccuino |

### Dove stanno i dati

- **Un file per abitante**: `tools/segreti/<abitante>.gd` (sorgente) → `tools/build_secrets.gd` → `data/segreti/<abitante>.tres` (una `SecretSheet`: i suoi segreti con gli indizi). Così il thread dei dati non tocca `tools/build_npcs.gd` (file conteso) e due persone possono scrivere segreti di abitanti diversi insieme.
- `NpcDefinition.secrets` sparisce: le menti leggono i segreti dal **catalogo** (`SecretCatalog`, caricato da `WorldState` all'avvio, per padrone e per id). I quindici segreti di bozza che oggi stanno in `build_npcs.gd` si spostano così come sono nel formato nuovo (passo S1), poi il thread dei dati li riscrive.
- Gli argomenti (`data/dialogue/argomenti/*.tres`) restano dove sono: un indizio `TOLD` indica l'argomento e il livello.
- Gli oggetti-indizio sono oggetti normali (`ItemDefinition`, tag `indizio`; quelli che si leggono hanno il tag `documento` e un testo). Dove si trovano nel mondo lo dicono i contenitori e gli inventari che ci sono già.

### Lo stato vivo

| Stato | Dove | Salvataggio |
| --- | --- | --- |
| Indizi trovati dal giocatore: id → quando e come | `PlayerKnowledge.clues` | con il taccuino (sezione `mondo`) |
| Chi sa cosa | **Nessuno stato nuovo**: è il ricordo del fatto nella mente di ognuno, con la sua affidabilità | `MindSave`, c'è già |
| Cosa sa il padrone di chi sa: per segreto, id di chi sa → da quando e come l'ha capito | `mind.secret_watch` | `MindSave` |
| Patti (silenzio promesso, ricatto in corso), conseguenze già scattate, segreti nati in partita, il sale del giorno (sezione 6) | `SecretBook` in `WorldState.secrets` | sezione nuova `segreti`, ordine 57 |

L'**esposizione** (0–100) non si salva più: si calcola (`SecretRules.exposure()`: quanti abitanti vivi ci credono, pesati per quanto contano per il padrone) e si tiene in memoria un'ora. `WorldState.truth_emerged()` e il regista leggono quella. Il campo `secrets` dei salvataggi vecchi si ignora; `SaveRegistry.FORMAT` sale a 2 con il suo passo in `migrate()`.

## 3. Sapere: i tre gradi

`SecretRules.level(knowledge, secret)` somma la forza degli indizi trovati (quelli con `needs` contano solo se i precedenti ci sono):

| Grado | Quando | Cosa sblocca |
| --- | --- | --- |
| `NONE` | niente | niente |
| `SUSPECT` (sospetto) | forza ≥ 30 | pagina nel taccuino con `vague_title`; riga "(Accusa)" mirata; lo si può raccontare come diceria poco credibile |
| `KNOWS` (lo so) | forza ≥ 70, oppure una confidenza o una confessione | titolo vero; tutte le leve; lo si racconta come fatto |
| `PROOF` (ho la prova) | `KNOWS` + almeno un indizio `proof` ancora in mano | chi ascolta ci crede quasi sempre; l'appuntato si muove; il ricatto pesa molto di più |

Una prova che ti rubano, che consegni o che bruci non c'è più: si torna a `KNOWS`. Le soglie sono costanti di `SecretRules`.

**Taccuino** (pagina nuova "Segreti", regole in `Notebook.secrets()`): per ogni segreto almeno sospettato il titolo, il grado a parole, gli indizi con la loro riga e da dove vengono, chi altro sai che lo sa, i patti in corso. Sostituisce i titoli scritti a mano di `notebook_titles.gd` per i fatti legati ai segreti.

## 4. Scoprire: le strade

Regola: **nessuna porta nuova dove ce n'è già una**. Gli indizi si agganciano agli eventi che `PlayerKnowledge` riceve già; un solo punto (`ClueBook.match()`, chiamato da `PlayerKnowledge`) guarda se l'evento corrisponde a un indizio.

| Strada | Evento che c'è già | Cosa manca |
| --- | --- | --- |
| **Oggetti** | `found_item()` quando raccogli, apri un contenitore o guardi un oggetto nella vista 3D | Il tasto "Leggi" nella vista 3D per i `documento` (lettere, registri, quaderni): leggere è trovare |
| **Posti** | `see()` quando guardi una cosa da vicino | La fascia oraria; cose da guardare che non sono postazioni (impronte, una cassa, una luce): un `Marker3D` con `world/indizio.gd`, come i luoghi (R13) |
| **Origliare** | `WorldState.overhear()` e i copioni di `Chatter` | Le **chiacchiere riservate**: due che condividono un segreto ne parlano solo se credono di essere soli (nessuno dei due si è accorto di te: `Awareness`). Situazione e interlocutori vengono dall'indizio |
| **Parlare** | `ask_topic()` con `teaches_*`; `ShowItem` | Niente di nuovo per gli argomenti. Con "Chiedi di…" su una persona, chi sa un segreto altrui può lasciarsi scappare qualcosa (`TESTIMONY`): dipende da quanto stima il padrone (`SocialTalk.protects()`), da quanto stima te, dal carattere, e da quanto ha bevuto (`SubstanceRules`) |
| **Vedere di persona** | Niente, oggi il giocatore non "vede" gli abitanti | `WorldState.player_witnessed(npc, azione, luogo)`: il corpo del giocatore controlla distanza e linea di vista con le stesse regole di `PerceptionRules` (R2), al contrario |
| **Pedinare** | Agenda e azioni | Le **attività nascoste**, sotto |

### Attività nascoste e pedinamento

Un segreto che si *fa* (andare in un posto di notte, incontrare qualcuno) è un impegno normale dell'agenda con due campi in più su `Commitment`: `covert_secret` (il segreto a cui appartiene) e `cover_action` (cosa dice di fare). Vale la regola di sempre: l'impegno pesa le azioni, il corpo segue solo `mind.current`.

- **Prudenza**: una considerazione nuova (`Consideration` "nessuno mi guarda") abbassa il peso dell'azione nascosta se il padrone si è accorto di qualcuno che lo segue (`Awareness`) o se sa di essere sospettato. Chi si accorge di te **lascia perdere per stanotte** (esito "rinunciato" in agenda, con il suo peso sull'umore), fa un giro largo o torna a casa, e il suo sospetto verso di te sale. Più volte lo fai scappare, più diventa guardingo (salta le notti, cambia orario entro la tolleranza dell'impegno).
- **Copertura**: a "cosa stai facendo?" (`ActivityTalk`, `ActionTalk`) risponde con `cover_action`. È una bugia come le altre: la faccia lo tradisce (`ReactionRules`) e se lo hai visto altrove te ne accorgi dal taccuino (contraddizioni).
- **Riuscita**: vederlo arrivare e fare la cosa è un indizio `WITNESSED`, di solito forte. Seguirlo senza farsi vedere usa quello che c'è: accovacciarsi, il buio, la distanza, i passi sentiti.
- **Anche gli abitanti vedono**: un'azione nascosta fatta davanti a un testimone passa da `RumorBus.report()` come ogni fatto. Così un segreto può uscire senza il giocatore (per esempio un insonne alla finestra). È raro, perché chi fa una cosa nascosta sceglie ore e posti vuoti.

**La miniera di notte** è il primo caso e la prova del sistema: un impegno nascosto in comune ai tre, in certe notti, in un luogo nuovo dentro la miniera, con oggetti veri che si spostano (`Inventory.transfer()`: quello che esce dalla miniera esiste, si può trovare, pesare, rubare). Quali notti, quale giro e quali oggetti li scrive il thread dei dati in `tools/build_npcs.gd` (un solo thread per versione). Il criterio del piano ("si può scoprire seguendo uno dei tre") ha la sua prova automatica (sezione 9).

## 5. Le leve

Con il padrone del segreto, quando il grado è almeno `SUSPECT`, tra le righe compare **"Quello che so…"** (`OPEN_SECRET`): si sceglie il segreto e poi cosa farne. Le battute dell'abitante passano da `DialogueSession.say_or()` con una situazione generica e il ripiego in `SecretTalk.LINES`; il segreto può portare un testo suo per la confessione. Logica in `sim/secrets/secret_talk.gd` (aiutante di `DialogueSession`, come `PressTalk`).

| Leva | Riga | Tipo di prova (sezione 6) | Se riesce | Se non riesce |
| --- | --- | --- | --- | --- |
| **Metterlo davanti** | "So che…" | Convincere (ad ammettere) | Ammette: grado `KNOWS`, indizio `TOLD`, lui segna che tu sai | Nega (bugia, la faccia lo tradisce) o si chiude; sospetto in più. Con solo un sospetto e un tentativo fallito diventa guardingo |
| **Promettere il silenzio** | "Con me è al sicuro." | nessuna: è una promessa | Fiducia e affetto in su in modo duraturo, in proporzione a `stake`; patto di silenzio in `SecretBook`. Chi si fida così ti apre gli argomenti più alti e ti confida i segreti **degli altri** che conosce | — |
| **Ricattare** | "Sarebbe un peccato se si sapesse." + cosa vuoi | Intimidire | Paga: soldi (`Money.pay()`), un oggetto (`Inventory.transfer()`), un favore (diventa un suo obiettivo, `GoalTalk`), un'informazione (un segreto altrui), o ti lascia entrare nel giro. Patto di ricatto | Rifiuta. Secondo il carattere: ti sfida a dirlo, ti minaccia, o **va a confessarlo per primo** a chi gli importa, e la leva non vale più |
| **Dirlo in giro** | con chiunque: "Racconta una voce…" (`TELL`, c'è già) | Convincere chi ascolta; Ingannare se è falso | Chi ascolta ci crede e lo racconterà: da lì gira da solo | Non ci crede: gli resta una diceria poco credibile, e un'idea peggiore di te |
| **Denunciare** | all'appuntato: "Devo denunciare una cosa." | Convincere | Il fatto entra nella sua mente come credibile: `Justice` fa il resto (multa o cella) | Non si muove; se il segreto è il suo, o riguarda chi gli sta sopra, c'è da convincerlo due volte |
| **Mostrare la prova** | "Mostra…" (`SHOW`, c'è già) | — | Alza molto la percentuale della riga successiva con quella persona | — |

Regole comuni:

- **Tutto lascia ricordi.** Ricattare è un fatto nuovo con il suo grado: `blackmailed` → VIOLENCE, "un ricattatore", cella se l'appuntato lo viene a sapere. Tradire un silenzio promesso è `betrayed_secret` → NUISANCE per il paese ("uno che non tiene la bocca chiusa") e un torto pesantissimo per il padrone. Farsi vedere a frugare o a seguire qualcuno è già coperto (`loitered`, `entered_home`).
- **Il ricatto non è un bancomat** (R10). Ogni richiesta dopo la prima abbassa la percentuale e alza la voglia di liberarsi di te. Chi è ricattato non resta fermo: a seconda del carattere e di cosa rischia, prova a **riprendersi la prova** (`NpcTheft`, che c'è già per i dispetti), ti **scredita** prima che parli (`SocialTalk`, sparlare), ti **denuncia** se il suo segreto è meno grave di un ricatto, oppure, se è un segreto scuro e ha fegato, **passa alle mani**. Sono intenzioni sociali nuove in `SocialIntentions`, non copioni.
- **Chi è l'origine conta.** Una voce porta `origin`: se al padrone torna all'orecchio che l'hai messa in giro tu, se la prende con te (lo fa già `react_to_rumor_about_self()` per le voci false: si allarga a quelle vere). Se aveva la tua promessa, è un tradimento.
- **Incastrare qualcuno** (resto della scheda 1): mettere una prova in tasca o in casa a un altro e poi raccontare il fatto di lui. È un inganno, con la sua percentuale; se regge, il paese e la legge se la prendono con la persona sbagliata, e se un giorno salta fuori la verità il conto arriva tutto insieme. Ultimo passo, solo se avanza tempo.
- **I bambini** restano fuori dalle leve che fanno male, come dal resto: possono sapere cose e lasciarsele scappare, e ricattarne uno è un fatto che per il paese pesa il doppio (stessa regola di `Justice.CHILD_FACTOR`).

## 6. La percentuale di riuscita

### Una funzione sola (`Persuasion`, `sim/dialogue/persuasion.gd`)

`Persuasion.chance(kind, session, ctx, lever) -> {percent, factors}` con tre tipi:

| Tipo | Etichetta sulla riga | Righe che la mostrano | Formula che c'è già e che avvolge |
| --- | --- | --- | --- |
| `DECEIVE` | (Inganna) | le risposte false alla sfida ("l'ho trovato", "me l'ha dato"), le voci inventate, incastrare qualcuno, la spiegazione falsa | `Challenge.credibility()`, `ClaimJudge.weigh()`, `Offense.belief()` |
| `INTIMIDATE` | (Intimidisci) | la minaccia, il ricatto | `Assault.courage()` rovesciato, più `stake` e prova |
| `CONVINCE` | (Convinci) | calmare, chiedere scusa, "posso entrare?", chiedere un favore, raccontare una cosa vera, far ammettere, la denuncia | `PressTalk.calm_chance()`, `ExplainTalk.mercy()`, `VisitRules.entry_score()`, `Offense.belief()` |

`Persuasion` **non riscrive** quelle formule: le chiama, le porta tutte su 0–100 e aggiunge i fattori dei segreti. I fattori, tutti presi dalla simulazione:

- **cosa pensa di te**: stima (`regard_for`), fiducia, sospetto, ostilità, i torti che ricorda;
- **com'è fatto**: fegato, diffidenza (`CharacterTraits.doubt()`), moralità, socievolezza, quanto maschera;
- **come sta adesso**: umore, paura, quanto ha bevuto o preso, se è solo o ha gente vicino, se sei armato;
- **cosa sai tu**: grado sul segreto, prova in mano, particolari giusti nel racconto (`Claim`);
- **cosa rischia lui**: `stake`, chi lo sa già (un segreto che sanno tutti non vale un ricatto), quante volte hai già tirato la corda.

### Come si decide, senza dadi

Ogni abitante ha, per ogni tentativo, una **soglia del giorno** tra 0 e 100: quanto è difficile smuoverlo oggi su quella cosa. Si ricava (non si tira) da: il sale della partita (`SecretBook.salt`, scelto una volta alla nuova partita e salvato), l'id dell'abitante, il tipo, l'argomento della riga e il giorno. Il tentativo riesce se la percentuale è **almeno** la soglia.

- 70% vuol dire davvero "riesce 7 volte su 10, a parità di tutto".
- Riprovare subito, o caricare il salvataggio, **non cambia l'esito**: cambia solo se cambiano i fatti (gli porti la prova, gli fai un favore, lo trovi ubriaco, torni domani che è un altro giorno).
- Rispetta R11 (niente casualità globale, i test sono ripetibili) e toglie i `rng.randf()` sparsi oggi in `calm()`, `Challenge.resolve()` e nelle bugie degli argomenti, uno alla volta, con i test che li coprono.

### Cosa vede il giocatore

- A **destra** della riga, allineata al bordo della finestra: `62%`, con il colore della fascia (sotto 35, tra 35 e 65, sopra 65: colori di `UiStyle`, vedi `docs/STILE.md`). A sinistra l'etichetta tra parentesi, come oggi "(Minaccia)". In codice: `DialogueOption.chance` (−1 = non si mostra) e `chance_kind`; `ui/dialogue_box.gd` disegna la riga con due colonne.
- Passando sulla riga, sotto la finestra compaiono **i due o tre fattori che pesano di più**, a parole: "Ti stima", "Ha paura di te", "Hai la prova", "Non si fida", "Ha bevuto". Così il numero insegna come si gioca.
- Il numero è arrotondato a 5 e sta tra 5 e 95: niente è mai sicuro, niente è mai impossibile.
- **Il numero è la stima del tuo personaggio**: conta tutto quello che potresti sapere. Non conta quello che non puoi sapere (lui ti ha visto rubare, qualcuno gli ha già raccontato un'altra versione). In quei casi il tentativo fallisce anche con un numero alto, e l'abitante **dice sempre perché** ("Strano. A Rosa hai raccontato un'altra storia."): le battute ci sono già in `ClaimJudge`.
- In F3: tutti i fattori con il loro valore, la soglia del giorno e l'esito previsto.

## 7. Quando un segreto esce

"Chi ha un segreto esposto si comporta di conseguenza" si ottiene in tre strati, tutti con leve che ci sono già.

**Il paese.** Ognuno che lo viene a sapere ha un ricordo nuovo sul padrone: la stima cambia da sola, secondo il grado del verbo e il suo carattere (un morale la prende peggio, un amico lo difende e non lo racconta: `SocialTalk.protects()`). I segreti buffi fanno ridere e girano tanto; quelli scuri girano piano e a bassa voce, e a una certa esposizione muovono l'appuntato.

**Il padrone, mentre il segreto è a rischio.** `SecretRules.worry(mind)` (0–1) cresce con quanti sa che sanno (`mind.secret_watch`), con `stake` e con quanto è ansioso. Non è un bisogno nuovo: entra nell'umore (`satisfaction_target()`) e in due considerazioni. Effetti:
- evita chi sa e i posti dove se ne parla; chi maschera fa finta di niente, e si vede dalla faccia;
- **nasconde meglio**: sposta la prova in un altro contenitore o la distrugge (`Inventory.transfer()` / `consume()`), chiude a chiave, sospende l'attività nascosta per qualche giorno;
- **ti tiene d'occhio** se crede che tu sappia: ti viene incontro per sondare (`NpcApproach`, c'è già), ti offre qualcosa perché tu stia zitto (un ricatto alla rovescia, per chi ha poco fegato), o va a parlarne con il complice (ed è una chiacchiera riservata da origliare);
- chi ha fede e fiducia nel parroco va a **confessarsi**: Don Livio viene a sapere, e non lo racconta.

**Il padrone, quando lo sanno tutti** (esposizione ≥ 70, una volta sola per segreto): scattano le voci di `aftermath`, scelte da un elenco chiuso. Ogni voce è una funzione piccola in `SecretAftermath` che usa una porta esistente:

| Voce | Cosa fa | Porta |
| --- | --- | --- |
| `sollievo` | Non ha più niente da nascondere: l'ansia sparisce, ne parla apertamente (argomenti al livello più alto per tutti) | stato del segreto |
| `vergogna` | Qualche giorno chiuso in casa, salta gli impegni con gli altri | agenda, esiti |
| `smette` | L'attività nascosta finisce per sempre | impegni nascosti |
| `rompe_coppia` / `gelosia` | Il coniuge lo viene a sapere | `Bonds.left()`, `Bonds.spouse_jealousy()` |
| `perde_posto` | Non fa più quel lavoro | `workplaces`, agenda |
| `rimedia` | Nasce un obiettivo a più passi per riparare (restituire, chiedere scusa a tutti) | `GoalTriggers` |
| `nega_per_sempre` | Non lo ammetterà mai: la sua versione contro quella del paese | argomenti, bugia fissa |
| `scena` | Un evento del regista (la lite in piazza, la predica): le scene scritte a mano arrivano con la 0.9 | `DirectorLogic` |
| `giustizia` | Niente di speciale: ci pensa `Justice` quando l'appuntato ci crede | — |

Il carattere può cambiare piano dopo (`CharacterDrift`): chi è stato svergognato diventa più chiuso, chi è stato perdonato più aperto.

**La miniera** segue le stesse regole: tre padroni dello stesso segreto. Se uno viene arrestato, gli altri due lo sanno e reagiscono (`worry`, sospendono, si accusano a vicenda in una chiacchiera riservata). Con tutti e tre fuori gioco l'attività finisce. Cosa vuol dire per la storia e per l'ergastolo è materia del thread di scrittura e della 1.0.

## 8. Voci che si deformano, e segreti che nascono

**Voci.** Oggi `Memory.retold()` esagera soltanto. `RumorDistortion` (`sim/rumor_distortion.gd`) sceglie **cosa** cambia, con probabilità che dipendono da chi racconta:

- **esagera** (c'è già): gli impulsivi;
- **annacqua**: per i segreti, il fatto diventa una delle sue `vague_as`; succede a chi ha capito poco (affidabilità bassa);
- **sposta il posto o la cosa**: un posto vicino, un oggetto dello stesso tipo;
- **cambia il colpevole**: raro, e mai a caso: solo se chi racconta stima il vero colpevole e ha qualcuno che non sopporta a portata di storia. È una deformazione con un motivo, e crea un innocente accusato.

Il ricordo segna cosa è cambiato (`distorted`), perde affidabilità a ogni passaggio, e diventa falso (`is_true`) solo se cambiano colpevole o verbo. "È vero che…?" (`VERIFY`) e il taccuino mostrano le versioni diverse della stessa storia: confrontarle è già un modo di indagare.

**Segreti dinamici.** Un segreto può nascere in partita da un fatto che nessuno ha visto: un furto per dispetto (`NpcTheft`), una tresca (`Bonds`), un debito. `SecretBook.dynamic` crea un `Secret` da un **modello** (`data/segreti/modelli/*.tres`: verbo, `stake`, tipo di indizi) riempiendo i ruoli, e l'oggetto rubato o il biglietto diventano la prova. Per il resto è un segreto come gli altri. È l'ultimo passo: i 45 scritti a mano vengono prima.

## 9. Prove automatiche

| Prova | Cosa dimostra |
| --- | --- |
| `test_secrets.gd` | Gradi dagli indizi (soglie, `needs`, prova persa), esposizione calcolata dalle menti, andata e ritorno nel salvataggio, salvataggio vecchio che si carica |
| `test_secret_catalog.gd` (**la prova del piano**) | Per **ogni** segreto del catalogo: almeno una strada porta a `KNOWS` e almeno una a `PROOF`; almeno un indizio non è `TOLD`; ogni `ref` esiste davvero (oggetto messo in un contenitore o addosso a qualcuno, argomento, azione, luogo, situazione); niente giri in `needs`; il verbo ha un grado in `Offense.GRADES` e una frase in `MemoryText` |
| `test_persuasion.gd` | Il numero mostrato è quello usato; più stima, prova o paura lo alzano nel verso giusto; stesso giorno stesso esito; su tante soglie la frequenza segue la percentuale; le formule avvolte danno gli stessi risultati di prima |
| `test_secret_levers.gd` | Ricatto riuscito e fallito, silenzio promesso e tradito, voce raccontata con e senza prova, denuncia che apre il caso in `Justice`; i ricordi lasciati hanno il grado giusto |
| `test_secret_exposure.gd` | `worry` sale e scende; il padrone nasconde la prova e sospende l'attività; ogni voce di `aftermath` scatta una volta sola |
| `test_rumor_distortion.gd` | Ogni tipo di deformazione, quando può succedere e quando no; l'affidabilità scende |
| `test_village_social.gd` (allargato) | Due settimane di paese con i segreti caricati e senza giocatore: la stima media non crolla, i segreti non escono tutti da soli (al massimo pochi), agenda ancora rispettata |
| `tests/soak/segreti_scopribili.gd` (+ script in `tools/ci/`) | Sulla scena vera: seguendo uno dei tre di notte, senza farsi vedere, si arriva alla miniera e si ottiene l'indizio `WITNESSED`; facendosi vedere, lui rinuncia. Gli oggetti-indizio sono raggiungibili a piedi |
| Giro del giocatore (allargato) | Sceglie anche le righe di "Quello che so…" e le righe con la percentuale: nessun menu vuoto, nessuna battuta rotta |

Prestazioni: l'esposizione si calcola una volta all'ora per segreto; `worry` una volta a tick dalla tabella già pronta. Da rimisurare il tick più lungo con 15 menti e 45 segreti (soglia 8 ms).

## 10. Cosa deve consegnare il thread di scrittura, per ogni segreto

Così la lista approvata dall'utente diventa dati senza riscriverla (regola 5 del piano):

1. **Padrone**, titolo, titolo vago, tipo (piccolo, assurdo, scuro).
2. **Il fatto** in una riga "chi fa cosa a chi, dove", e la **famiglia di verbo** della tabella (o la richiesta di una nuova, con il grado).
3. **Chi c'è dentro** e **chi lo sa già**.
4. **Quanto ha da perdere** (poco, abbastanza, tutto).
5. **La copertura**: cosa racconta al posto della verità.
6. **Almeno tre indizi**, di almeno due tipi diversi, di cui **uno non a parole** e **uno che sia una prova**: per ognuno dove si trova o quando succede, e la riga del taccuino.
7. **Una o due versioni annacquate** per le voci.
8. **Cosa succede se lo sanno tutti**: voci scelte dall'elenco della sezione 7.
9. Facoltativo: il testo della **confessione**, se merita parole sue.

Le battute generiche (nega, ammette, cede al ricatto, sfida, ringrazia del silenzio) stanno in `SecretTalk.LINES` come ripiego; le varianti per abitante arrivano con le voci della 0.9.

## 11. Passi

Il codice parte quando la 0.7 è in `main` (stessi file della legge e dei dialoghi). In fila, una PR alla volta, tranne dove è scritto.

| Sigla | Cosa | File principali | Si vede giocando |
| --- | --- | --- | --- |
| **S1** ✅ | Dati e conoscenza: `Secret` nuovo, `Clue`, `SecretSheet`, `SecretCatalog`, `tools/build_secrets.gd`, i 15 segreti di bozza spostati; `PlayerKnowledge.clues`, `SecretRules.level()` ed `exposure()`; `SecretBook` e sezione `segreti`; `FORMAT` 2; `test_secrets.gd`, `test_secret_catalog.gd`; F3 | `sim/secrets/`, `sim/dialogue/player_knowledge.gd`, `sim/save/`, `tools/` | F3 mostra i segreti con grado ed esposizione |
| **S2** ✅ | La percentuale: `Persuasion`, soglia del giorno, `DialogueOption.chance`, colonna a destra e fattori nella finestra; via i `randf()` da calma, sfida e bugie. **Può andare in parallelo a S1** (file diversi) | `sim/dialogue/persuasion.gd`, `press_talk.gd`, `challenge.gd`, `ui/dialogue_box.gd` | Le righe di minaccia, calma, scuse e bugie hanno il numero a destra |
| **S3** ✅ | Indizi nel mondo: `ClueBook.match()` sugli eventi esistenti, documenti da leggere, `world/indizio.gd`, testimonianze in "Chiedi di…", avviso "Indizio" e pagina "Segreti" nel taccuino | `sim/secrets/clue_book.gd`, `ui/item_inspector.gd`, `ui/notebook_screen.gd`, `sim/dialogue/ask_about.gd` | Trovi una lettera, la leggi, il taccuino si riempie |
| **S4** ✅ | Attività nascoste: campi su `Commitment`, prudenza, copertura, rinuncia; `player_witnessed()`; chiacchiere riservate; la prova lunga del pedinamento | `sim/schedule/`, `sim/considerations/`, `sim/dialogue/chatter.gd`, `actors/player/`, `tests/soak/` | Segui uno di notte: se ti vede torna indietro, se no scopri dove va |
| **S5** | Le leve: `SecretTalk` (mettere davanti, silenzio, ricatto con i patti), il fatto raccontabile con `TELL` e la prova, tradimento; verbi nuovi in `Offense` e `Justice` | `sim/secrets/secret_talk.gd`, `dialogue_session.gd`, `sim/perception/offense.gd`, `sim/law/justice.gd` | "Quello che so…" nel dialogo |
| **S6** | Quando esce: `worry`, il padrone che nasconde, sonda, si vendica o confessa (intenzioni nuove), `SecretAftermath`, denuncia e appuntato, il regista che legge l'esposizione vera | `sim/secrets/`, `sim/social/social_intentions.gd`, `sim/director/` | Racconti un segreto e il paese cambia |
| **S7** ✅ | Voci che si deformano: `RumorDistortion`, versioni diverse nel taccuino. **Indipendente**: può andare in parallelo da S1 in poi | `sim/rumor_distortion.gd`, `sim/memory.gd`, `sim/rumor_exchange.gd` | La stessa storia torna indietro cambiata |
| **S8** | Segreti dinamici e incastrare qualcuno. Solo se avanza tempo prima di chiudere la 0.8 | `sim/secrets/secret_book.gd` | Un furto tra abitanti diventa un segreto da scoprire |

I **dati veri** (thread 4 del piano: i 45 segreti, gli indizi nel mondo, la miniera di notte) entrano dopo S1 per il formato e dopo S4 per la miniera, quando l'utente ha approvato la lista. Toccano `tools/segreti/`, gli argomenti, `tools/build_npcs.gd` (impegni nascosti) e `genera_paese.py` (dove stanno gli oggetti-indizio e il luogo dentro la miniera): un solo thread.

La 0.8 è chiusa quando valgono i criteri del piano; S8 non è tra quelli.

## 12. Scelte fatte qui (si possono cambiare) e domande

Scelte di Claude, non dell'utente:

1. **Niente dado a ogni tentativo**: la soglia del giorno (sezione 6). L'alternativa è il tiro classico, dove riprovando o ricaricando prima o poi riesce.
2. **La percentuale non conta quello che il giocatore non può sapere**, e l'abitante spiega sempre il perché del rifiuto.
3. **Il ricatto è un reato** (grado violenza) e chi è ricattato reagisce.
4. **Nessun bisogno nuovo** "sicurezza": l'ansia per un segreto entra nell'umore e nelle scelte.
5. **Un segreto può uscire anche senza il giocatore**, ma di rado.

Domande per l'utente: **chiuse il 05/12/2026**. Risposte: 1) sì, il numero anche su scuse, "posso entrare?" e favori (fatto); 2) sì, un ricattato con fegato può aggredire (S5); 3) sì, i bambini possono lasciarsi scappare i segreti dei grandi (S5, `SecretSlip`). In più: molta attenzione alle voci che si deformano, con un'opzione sì/no nel menu.

1. Il numero a destra lo vuoi **su tutte** le righe dove provi a convincere (anche "posso entrare?", le scuse, i favori) o solo dove inganni, minacci o usi un segreto?
2. Quando un ricatto fallisce e il ricattato ha fegato e un segreto scuro, può arrivare **ad aggredirti**? (Proposta: sì, è una conseguenza proporzionata.)
3. I **bambini** possono sapere segreti dei grandi e lasciarseli scappare? (Proposta: sì, ed è uno dei modi più naturali di scoprirli.)
