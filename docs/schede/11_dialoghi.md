# Scheda 11: i dialoghi parlano del mondo vivo

Scritta il 01/12/2026 dal thread "Simulare i dialoghi col mondo vivo". È la parte di **simulazione** del piano "Dialoghi molto migliori" (documento online, fasi D2–D6). La parte di **scrittura** (la voce di ogni abitante D1, la finestra D7, la storia della miniera e i testi D8) è del thread "Creare dialoghi con gli NPC".

La divisione in una riga: **questa scheda decide COSA dice un abitante, l'altro thread decide COME lo dice.**

---

## 1. Il confine tra i due thread

| Cosa | Di chi | Dove |
| --- | --- | --- |
| Scegliere il fatto da dire, i suoi effetti (stima, sospetto, ricordi, fine del discorso) | questa scheda | `sim/dialogue/world_talk.gd`, `talk_fact.gd`, più avanti `ask_about.gd`, `notebook.gd` |
| Trasformare una situazione + segnaposto in parole, con la voce dell'abitante | thread delle voci | `PlayerTalk.say()`, `PhraseBook.pick()`, `data/dialogue/base_phrases.tres`, `data/dialogue/voci/` |

Il punto di contatto è uno solo e c'è già: `DialogueSession.say_or(situazione, ctx, rng, ripiego, valori)`. Chi sceglie il contenuto non scrive mai una frase: passa un **id di situazione** (`mondo_nebbia`) e dei **segnaposto** (`{arma}`, `{ora}`, `{impegno}`, `{voce}`, `{motivo}`). Ogni situazione nuova ha una battuta di ripiego neutra nel codice (`WorldTalk.LINES`), così il gioco funziona anche prima che arrivino i testi caricaturali di ognuno.

Due registri "non ripetere", distinti: lo stesso **fatto** non si ridice al giocatore nello stesso giorno (`NpcMind.told_player`, di questa scheda); la stessa **variante di frase** non si ripete (`recent_lines`, del thread delle voci).

---

## 2. D2: il mondo nelle battute

Un **fatto di conversazione** (`TalkFact`) è una cosa vera che l'abitante potrebbe dire adesso: genere, importanza 0–100, situazione di frasario, segnaposto, chiave per non ridirlo. `WorldTalk.collect(mind, ctx)` li raccoglie dalla simulazione e li ordina. Dopo il saluto l'abitante dice il più importante, se non aveva già qualcosa in mente per te (le intenzioni di `IntentTalk` vengono prima).

| Fatto | Da dove viene | Situazione | Importanza |
| --- | --- | --- | --- |
| Hai un'arma addosso | `ArmedRules` (vedi sotto) | `mondo_arma_paura`, `mondo_arma_casa`, `mondo_arma_freddo`, `mondo_arma_addosso` | prima di tutto |
| Hai un attrezzo in mano, di giorno | `ArmedRules` | `mondo_attrezzo` | 12 |
| Un fatto di paese di oggi o ieri (campana, Ginevra, scenata, giro offerto, ritrovo) | i suoi ricordi, verbi in `WorldTalk.PUBLIC` | `mondo_evento` con `{voce}` | 20–45 |
| Una cosa che gli hai fatto da poco, nel bene o nel male | `MindMemory.reasons()` | `mondo_ricordo_bene`, `mondo_ricordo_male` con `{motivo}` | 38–65 |
| L'impegno in corso | `Agenda.due()` | `mondo_impegno_ora` con `{impegno}` | 18–38 |
| L'impegno che comincia entro due ore | agenda | `mondo_impegno` con `{impegno}`, `{ora}` | 12–32 |
| Notte fonda, fuori casa | ora | `mondo_notte` | 24 |
| Il tempo che fa | `Weather.for_day()` | `mondo_nebbia`, `mondo_sereno`, `mondo_velato` | 10–16 |

Il carattere conta già nella scelta: chi è **riservato** apre bocca solo per fatti importanti (da 30 in su: Ernesto non parla del tempo); chi è **orgoglioso** o **maschera** non dice in faccia il male che gli hai fatto. Un fatto di paese detto così il giocatore lo impara (entra tra le voci che conosce). "Novità in paese?" risponde prima con i fatti di paese freschi, poi con le voci.

In F3, nella scheda dell'abitante: "direbbe: mondo_evento 42 · mondo_nebbia 16", cioè cosa direbbe adesso e perché.

### Le armi addosso

Regole pure in `sim/perception/armed_rules.gd`. Conta quello che si vede:

- **in mano**: pistola e fucile (minaccia massima), armi bianche (coltello, accetta, roncola, randello), attrezzi (pala, martello, forcone);
- **alla cintura** (i sei posti della barra rapida): solo le armi vere, e un gradino sotto;
- **nello zaino**: non si vede.

Un attrezzo in mano è solo un attrezzo, tranne in casa d'altri o di notte, dove vale come un'arma bianca. Come la prende lo decidono il fegato (lo stesso della rissa, `Assault.courage`) e la stima:

| Come la prende | Chi | Cosa succede |
| --- | --- | --- |
| Tranquillo | un amico (stima da 30) davanti a un'arma bianca; chiunque davanti a un attrezzo al posto giusto | niente |
| A disagio | chi ha fegato; chiunque per un'arma solo alla cintura | lo dice una volta al giorno e continua a parlare; sospetto su, nuvoletta "fiducia giù" |
| Spaventato | chi ha poco fegato davanti a un'arma in mano | non parla finché non la metti via; nuvoletta di allarme |
| In casa sua con un'arma in mano | tutti | ti manda fuori, discorso chiuso |

La prima volta della giornata resta il ricordo `came_armed` ("gira con un'arma in mano"), che pesa un po' sulla stima e gira come voce.

"Alla cintura" vuol dire la barra rapida (`AgentState.hotbar`): chi cambia la barra rapida cambia anche cosa vedono gli abitanti (`ArmedRules.worn()`).

**Fuori dal dialogo (D2b).** Chi ti vede (`Awareness.detected`) con un'arma se ne accorge anche senza che gli parli: `ArmedRules.notice()` a ogni tick, da `WorldState._check_armed()`. Nuvoletta di reazione, la stessa battuta detta ad alta voce (`WorldState.armed_seen` → `NpcVoice`), al massimo ogni tre ore di gioco; davanti a un'arma da fuoco in mano chi ha paura scappa (`Hostility.Level.FLEEING`). Dialogo e sguardo passano dalla stessa funzione, `ArmedRules.confront()`, così sospetto e ricordo nascono una volta sola al giorno.

**Come stai.** Chi non ce l'ha con te si accorge se sei ferito (salute sotto 60: `mondo_ferito`) o se hai i sintomi di qualcosa che hai mangiato (`mondo_malato`).

**Da salvare** (scheda 4): `NpcMind.told_player` e `reaction_watch["armed_at"]`. `DialogueSession.armed_stance` vive solo per la durata di una conversazione.

### La sfida: una cosa che ha un altro padrone (2c)

Richiesta dell'utente (01/12/2026): ogni oggetto, o quasi, ha un padrone; chi ti vede con in mano una cosa d'altri può chiedertene conto, insistere, crederti o no, e deve valere per mille oggetti, mille situazioni e mille personaggi, **anche tra abitanti**. Per questo non c'è nessuna regola per oggetto. Regole pure in `sim/dialogue/challenge.gd` (`Challenge`), il dialogo col giocatore in `challenge_talk.gd` (`ChallengeTalk`).

- **L'oggetto porta solo dati**: il padrone (`ItemInstance.owner_id`) e la sua storia di passaggi di mano. È "d'altri" se il padrone non è chi lo porta e non gliel'ha dato lui (`Challenge.is_foreign()`). Si vede in mano; da vicino (nel dialogo, o tra due abitanti che si parlano) anche alla cintura; nello zaino no.
- **Chi chiede** (`wants_to_ask()`): il padrone sempre; gli altri solo se si impicciano (curiosità, diffidenza, stima per il padrone, il tratto pettegolo: Giulia e Rosa sì, Ottavio no). Chi non è il padrone riconosce solo le cose che si distinguono: una mela è una mela, a meno che non sappia del furto. Una volta al giorno per oggetto (`NpcMind.challenged`).
- **Le mosse di chi risponde** sono sempre cinque (`Challenge.Move`): non sono affari suoi, l'ho trovato, me l'ha dato il padrone, è mio, lo rendo.
- **Come la prende** (`resolve()` → `Challenge.Outcome`) viene dalla **grinta** (impulsività, poca socievolezza, tratti burbero e orgoglioso in più, gentile e ansioso in meno, di più se la roba è sua, di meno con chi stima) e da **quanto ci crede** (`credibility()`: la storia, la fiducia in chi parla, il sospetto; zero se ha visto il furto, o se è il padrone e gli si dice che è un regalo suo).

| Risposta | Remissivo | Gli altri |
| --- | --- | --- |
| Non sono affari suoi | lascia perdere | insiste; al secondo no il padrone minaccia e chiude (ostilità: avvertimento), un altro dice che lo chiederà al padrone |
| Una storia creduta | finita lì; il padrone però la rivuole | uguale |
| Una storia non creduta | "mah, sarà", ma se lo ricorda | chi è curioso fa un'altra domanda; poi come per il no |
| Lo rendo | l'oggetto torna al padrone (`gave_back`, pesa bene) | uguale |

Una scusa che non regge costa sempre: sospetto, e un po' di stima e di fiducia perse (decisione dell'utente). Quando finisce male resta il ricordo `carries_item_of` ("gira con roba di…"), che gira come ogni voce: a un amico si racconta per primo il torto che gli hanno fatto (`SocialTalk`), così arriva al padrone.

**Fuori dal dialogo**: chi ti vede con la cosa in mano e vuole chiederti conto ti viene incontro (`ChallengeTalk.wants_to_approach()` → `NpcApproach`, lo stesso corpo delle intenzioni).

**Tra abitanti**: quando due si parlano (`RumorBus.conversation()`), `Challenge.between()` fa tutta la sfida; chi risponde sceglie la mossa dal carattere (`npc_move()`: chi è retto rende, l'impulsivo rifiuta, chi ha pochi scrupoli racconta una storia). Le battute si sentono ad alta voce (`RumorBus.lines_spoken` → `NpcVoice`). Oggi un abitante ha roba d'altri addosso solo se gliela dà il giocatore: **gli abitanti che rubano** sono il passo dopo (chi, quando e perché: un ripiego "procurarselo" degli obiettivi), e useranno questa stessa sfida.

Situazioni per il thread delle voci, tutte con ripiego in `Challenge.LINES` segnaposto `{oggetto}` e `{padrone}`, e tra i valori `ascolta` (id dell'abitante che ascolta, o `giocatore`: serve alle voci per il tu o il lei): `sfida_chiede`, `sfida_chiede_mio`, `sfida_insiste`, `sfida_indaga`, `sfida_lascia`, `sfida_crede`, `sfida_crede_mio`, `sfida_non_crede`, `sfida_minaccia`, `sfida_al_padrone`, `sfida_restituito`, `sfida_riporti`; e per l'abitante che risponde a un altro: `sfida_dico_rifiuto`, `sfida_dico_trovato`, `sfida_dico_dato`, `sfida_dico_mio`, `sfida_dico_rendo`.

**Da salvare** (scheda 4): `NpcMind.challenged`.

### Abitanti che rubano per dispetto (2d)

Un furto tra abitanti non è un evento scritto: è un modo in più in cui un rancore trova sfogo, con dentro il caso.

- **Quando**: chi ce l'ha con qualcuno (rancore attivo) e se lo tiene dentro o ne parla alle spalle (`AVOID`, `BADMOUTH`), dal giorno dopo tira un dado al giorno (`SocialIntentions.spite_chance()`: cresce con il rancore e con i pochi scrupoli, zero da moralità 60 in su e per gli impulsivi, che le cose le dicono in faccia; i calcolatori di più, gentili e leali di meno). Se esce, per tre giorni il rancore diventa l'intenzione `SPITE` ("fare un dispetto a…", si legge in F3).
- **Come**: l'obiettivo `dispetto` (di tutti, scritto da `social(d)`) lo porta a casa dell'altro come ogni visita. A visita finita `WorldState._spite()` chiama `NpcTheft.carry_out()`: se il padrone è in casa non se la sente; altrimenti prende una cosa sua dai mobili (soldi e ricordi più volentieri, mai le chiavi). Una porta chiusa a chiave lo ferma: una casa in guardia è davvero più sicura.
- **Dopo**: passa dalla porta di tutti i furti (`WorldState.report_item_taken()`): chi era in casa l'ha visto e la voce parte; se non l'ha visto nessuno il padrone se ne accorge tornando, sospetta di chi ha visto in casa sua (anche del giocatore, a torto) e chiude a chiave. La cosa rubata addosso al ladro è roba d'altri: quando il padrone, o uno che si impiccia, gliela vede, parte la sfida (2c).

---

### Risposte con i particolari e risposte scritte a mano (2e)

Dopo "Dove, esattamente? E quando?" le righe del giocatore devono rispondere alla domanda, e il giocatore può anche scrivere la risposta con parole sue. Tutto passa da un punto solo: il **Claim** (`sim/dialogue/claim.gd`), cioè cosa sostieni (una mossa di `Challenge`), dove, quando e chi c'entra.

- **Chi traduce** una frase in un Claim è un `PhraseReader` (`DialogueSession.reader`). Quello di serie è `KeywordReader`: parole chiave in tabelle, niente modello linguistico. Un altro traduttore (un piccolo classificatore, o un LLM) è una sottoclasse con lo stesso `read(testo, lessico)`: traduce e basta, non decide mai se la frase è vera o creduta.
- **Chi giudica** è `ClaimJudge.weigh()`, con solo quello che l'abitante sa: una versione diversa da quella che gli hai già dato (ricordi `said_found` / `said_given` / `said_mine`, uno per oggetto) o da quella che hai dato a un altro e che gli è arrivata come voce; "trovato in casa del padrone" è un'ammissione; "me l'ha dato lei" detto a chi non te l'ha dato; dare la colpa a uno che chi ascolta stima; "l'ho trovato lì" detto a chi a quell'ora era lì; un ricordo di famiglia trovato nel bosco. Dove e quando precisi aiutano; restare sul vago dopo che te li hanno chiesti no. Il risultato moltiplica la credibilità di `Challenge.credibility()` oppure dice che la storia non regge (`caught`: costa di più, e lo dice con una battuta sua).
- **Le righe dei particolari** (`ChallengeTalk.details()`) sono frasi fatte con i posti e le ore del mondo e lette dallo stesso lettore: una riga scelta e una frase battuta valgono uguale.
- Fare un nome creduto lascia a chi ascolta la voce `passed_on` su quella persona: si può incastrare qualcuno, e la voce gira come le altre.
- Quello che il lettore non capisce l'abitante se lo fa ripetere una volta (`sfida_non_capisce`); la seconda è un rifiuto. La finestra mostra come è stata capita la frase (`Claim.summary()`).

Situazioni facoltative con ripiego in `ClaimJudge.LINES`: `sfida_colto_contraddice`, `sfida_colto_versione` (`{chi}`), `sfida_colto_io`, `sfida_colto_casa`, `sfida_colto_cero` (`{luogo}`), `sfida_non_ci_credo_su` (`{chi}`), `sfida_vago`, `sfida_non_capisce`. Si dicono prima della battuta dell'esito.

### Scrivere in ogni momento, e il mini-modello (2f)

Il campo per scrivere c'è sempre (tasto T), non solo durante la sfida. La catena è la stessa: frase → `PhraseReader` → `Claim` → regole.

- **Gli atti** (`sim/dialogue/phrase_acts.gd`, `PhraseActs`): che tipo di frase è. Cinque sono le mosse della sfida; gli altri sono due chiacchiere (come va, cosa fai, novità, saluto, insulto, scuse, battuta, complimento, parlare chiaro), domande (dov'è, cosa ne pensi, in che rapporti siete, un posto, è vero che, cosa vuoi dalla vita), voci, richieste (entrare, favore, sì, no), pressione (minaccia, calma, accusa) e fuori tema. Stanno in `Claim.act`, con `Claim.tone` e `Claim.confidence`.
- **Il mini-modello** (`sim/dialogue/phrase_model.gd`, `PhraseModel`, pesi in `data/dialogue/modello_frasi.tres`, circa 340 KB): un classificatore lineare su parole, coppie di parole e gruppi di 3 e 4 lettere ridotti a 8192 caselle con FNV-1a, pesi a 8 bit. Gira in GDScript puro, offline. Dice atto e tono con una sicurezza; **non estrae** chi, dove e quando (quelli restano alle tabelle di `KeywordReader`, che per nomi e posti sono esatte) e non decide niente. Lo usa `ModelReader` (sottoclasse di `KeywordReader`): sotto `SURE` vale quello che dicono le parole chiave, e minaccia, insulto e accusa (`RISKY`) vogliono quasi certezza. Prima di passargli la frase i nomi degli abitanti diventano `xnome`.
- **Come si rifà**: `python3 tools/frasi/genera_frasi.py > /tmp/frasi.tsv` (circa 40.000 frasi da modelli con pezzi intercambiabili, tu/Lei, cortesie, errori di battitura; seme fisso) e `python3 tools/frasi/addestra.py /tmp/frasi.tsv` (solo numpy, meno di un minuto). Stampa quante ne capisce su `tools/frasi/prova_a_mano.tsv`, frasi scritte a mano mai viste in addestramento; lo stesso file lo usa `test_free_talk.gd` (soglia 90%).
- **Dalla frase alla riga** (`sim/dialogue/free_talk.gd`, `FreeTalk.route()`): la frase capita viene portata alla riga che il giocatore avrebbe potuto scegliere dai menu, anche due elenchi più in là, e da lì valgono le regole di sempre (`AskAbout`, `ToneTalk`, `GoalTalk`, `IntentTalk`, voci sentite o inventate). Niente risposte inventate. Se manca il nome, il posto, o non è il momento, risponde in personaggio (`scritto_chi`, `scritto_dove`, `scritto_non_ora`, `scritto_non_capisce`).
- **Pressione** (`sim/dialogue/press_talk.gd`, `PressTalk`): minacciare (fegato di `Assault.courage`, meno se hai un'arma in mano: chi ha paura scappa dal discorso, chi ha fegato la prende come una sfida, gli altri ti cacciano; costa sempre stima e fiducia e lascia il ricordo `threatened`), calmare (una volta per conversazione, abbassa l'ostilità di un grado secondo intesa e socievolezza, peggio con un'arma in mano), accusare (chi ha un segreto sepolto nega e la faccia lo tradisce, chi non ne ha si offende; ricordo `accused`; la seconda volta chiude). Situazioni `minaccia_*`, `calma_*`, `accusa_*`.

Non ancora coperti: convincere e contrattare (non c'è ancora un'economia su cui contrattare), e i "perché" (il lettore non estrae un motivo).

### Tre tipi di oggetti: chi riconosce cosa (2g)

Non tutte le cose hanno un padrone che si vede (`sim/property/ownership.gd`, `Ownership`). Il tipo viene dai tag dell'oggetto, senza regole per oggetto:

- **Unici** (`ricordo`, `carta`, `chiave`, `trofeo`, o una chiave vera): un diario, una lettera, una foto. Chiunque capisce di chi sono; il padrone si accorge sempre che mancano.
- **Anonimi** (cibo, funghi, fiori, legna, materiali, munizioni): uno vale l'altro. Nessuno li reclama, nemmeno il padrone, a meno di sapere già del furto (ha visto, gliel'hanno detto, o gli è sparita proprio roba così: ricordo `missing_item`). Che manchino da casa si nota di rado (`NOTICES_ANONYMOUS`).
- **Comuni** (tutto il resto: armi, attrezzi, zaino): dipende dall'**attaccamento** del padrone a quel tipo di oggetto (`Ownership.attachment()`, 0..1): alto se lo usa nelle sue giornate (lo raccoglie, lo consuma, lo tiene in mano in un'attività, gli piace: `uses()`), medio per un'arma vera, basso per il resto. Si può scrivere a mano in `NpcDefinition.attachments` (id del tipo → 0..1). Se riconosce proprio quell'oggetto è un tiro fatto una volta per oggetto e sempre uguale (`owner_knows()`): Ernesto la sua accetta la riconosce, Giulia un rastrello che ha in casa quasi mai, e allora non chiede conto e non si accorge che manca. Un altro abitante riconosce una cosa comune solo se conosce bene il padrone (stima da `KNOWS_OWNER_WELL`), una volta su due.

`Challenge.recognises()` e `HomeTheft.newly_noticed()` chiedono a `Ownership`. Chi ti VEDE prendere una cosa reagisce come prima, di qualunque tipo sia.

### Parole grosse e parole dolci (2h)

Due tipi di frase in più per il mini-modello (`PhraseActs.SWEAR` = `parolaccia`, `PhraseActs.FLIRT` = `flirt`), e gli insulti volgari tra gli esempi dell'atto `insulto`. Come sempre il modello traduce soltanto: cosa succede lo decidono le regole.

- **Parolaccia** (non contro chi ascolta) → `CrudeTalk.swear()` (`sim/dialogue/crude_talk.gd`). Il gusto viene da `CharacterTraits.swearing_taste()`: chi mette la fede sopra tutto o è delicato si offende (poco affetto, passa in poche ore) e alla seconda chiude il discorso; chi è ruvido ci ride e si scalda un poco; agli altri non fa niente. Situazioni `parolaccia_offeso`, `parolaccia_basta`, `parolaccia_ride`, `parolaccia_niente`.
- **Insulto pesante** (un insulto con una parola di `CrudeTalk.VULGAR`) → `CrudeTalk.heavy_insult()`: costa molto più del "mi sta antipatico" dei menu, lascia il ricordo `cursed_at` (gira come ogni voce) e chiude il discorso. Chi ha fegato (`Assault.courage`) ti caccia (`insulto_pesante_caccia`, ostilità `WARNING`), chi nasconde le ferite o ha paura ci resta male (`insulto_pesante_ferito`), gli altri gelano (`insulto_pesante_gelo`). L'insulto leggero resta la riga dei menu.
- **Fare il filo** → `FlirtTalk.flirt()` (`sim/dialogue/flirt_talk.gd`), che usa le regole dei legami tra abitanti (scheda 12), non regole sue. Chi non ti può vedere gela (`flirt_gelo`); chi sta con qualcuno te lo dice (`flirt_impegnato`, con `{chi}`); in tutti e due i casi resta il ricordo `flirted_with` con peso negativo. Altrimenti conta l'**intesa** tirata a sorte (`Bonds.chemistry()`): sotto `Bonds.SPARK` non scatta niente (ride, `flirt_ride`, o si imbarazza, `flirt_imbarazzo`); sopra, l'attrazione cresce (`Bonds.after_flirt()`, una volta al giorno) e risponde secondo il carattere: `flirt_arrossisce` per i timidi (`CharacterTraits.is_shy()`), `flirt_gradito` per gli altri, `flirt_ricambia` se ha già una cotta. Insistere nella stessa conversazione stanca (`flirt_troppo`, poi `flirt_basta`).
- **L'aggancio con le cotte**: da `Bonds.CRUSH` in su anche verso il giocatore nasce l'intenzione `Intention.COURT`. `IntentTalk` la tratta come un invito per la sera (situazione `intento_corte`, con `{ora}`), l'abitante ti viene incontro per fartelo, un no brucia (`Bonds.turned_down()`), e la serata passata insieme fa crescere l'attrazione (`Bonds.after_evening_with()`). La coppia con il giocatore non c'è ancora: per ora si arriva alla cotta, agli inviti e alle voci.

### Conoscere gli abitanti: presentazioni e "ne ho sentito parlare" (2i)

All'inizio il giocatore è un forestiero e non conosce nessuno. Lo stato sta in `PlayerKnowledge.people` (id → presentato o solo sentito nominare, da chi, quando; si salva), le regole in `Acquaintance` (`sim/dialogue/acquaintance.gd`).

- **Presentazione**: al primo dialogo l'abitante si presenta dopo il saluto (`Acquaintance.introduce()`, situazione `presentazione` con `{nome}`), e da lì è **conosciuto di persona**. Chi ce l'ha con il giocatore (stima sotto `MindMemory.GRUDGE`, o ostile) non dice il nome (`presentazione_no`) e resta uno sconosciuto finché non gli passa. Se il dialogo si apre con un'arma vista o con una cosa d'altri da spiegare, la presentazione è rimandata.
- **Sentito nominare**: ogni nome che un abitante fa in una battuta (`Acquaintance.listen()`, chiamata da `DialogueSession` dopo ogni battuta) e ogni persona di una voce sentita o origliata (`PlayerKnowledge.hear()`) diventa qualcuno di cui si è sentito parlare. La finestra lo dice: "Ora sai chi è: …".
- **Cosa cambia**: `DialogueSession.people()` (le persone di "Chiedi di…" e delle voci da inventare) contiene solo chi si conosce o si è sentito nominare; senza nessuno le due righe non ci sono. Una domanda scritta su uno sconosciuto ha la risposta `scritto_non_conosci` (che non regala il nome). Un argomento scritto la cui domanda fa il nome di uno sconosciuto resta nascosto (`names_a_stranger()`). Il taccuino elenca solo le persone note, e dice se ne hai solo sentito parlare.
- **Il nome a schermo**: sopra la testa, nel suggerimento e nella finestra del dialogo si legge "Sconosciuto" finché non si è presentato (`Acquaintance.shown_name()`, `Npc.shown_name()`): aver sentito un nome non dice che faccia ha.
- Vale per chiunque abbia una scheda in `data/npcs/`: un abitante nuovo non chiede niente. I test e i salvataggi di prima hanno `knows_everyone = true`; la partita vera lo spegne in `WorldState._ready()`.

### Scrivere solo per rispondere a una domanda (2l)

Decisione dell'utente (01/12/2026 sera): il campo di scrittura (T) non c'è sempre. Compare solo quando l'abitante ha fatto al giocatore una **domanda precisa** e aspetta la risposta (`DialogueSession.is_asked()`, `can_type()`): pochi momenti, in cui ogni risposta ha il suo seguito.

- **Una cosa d'altri** ("dove l'ha presa?", e poi "dove, esattamente? e quando?"): la frase è un `Claim` pesato da `ClaimJudge` (sezione 2e).
- **Un invito o una richiesta di una mano** (`awaits_yes_or_no()`): la frase deve essere un sì o un no, e vale come la riga corrispondente; qualunque altra cosa ha la risposta `scritto_si_o_no` e la domanda resta aperta.

Minacce, accuse, parole per calmare e fare il filo non hanno più bisogno di scrivere: sono le righe di **"Cambia registro…"** in fondo a "Due chiacchiere" (`PressTalk.options()` / `use()`, riga `DialogueOption.Kind.PRESS` con `act`), con le stesse regole di prima; "calma" c'è solo se c'è qualcosa da calmare. Le parolacce, che non hanno una riga, per ora non si possono dire. `FreeTalk.route()` e il mini-modello restano: è il motore con cui `say_text()` capisce una frase, e una domanda nuova dell'abitante si aggiunge in `is_asked()` con il suo caso in `FreeTalk.say()`.

## 3. D3: conversazione viva

**Fatto.** Quattro aiutanti di `DialogueSession`, tutti regole pure, tutti con situazioni facoltative e battuta di ripiego (`<<Lei|tu>>` nei ripieghi, come vuole `LineGrammar`).

### Chiedi di… (`sim/dialogue/ask_about.gd`, `AskAbout`)

La riga "Chiedi di…" prende il posto di "Cosa pensa di…" e apre tre elenchi. Nessuna risposta è scritta per argomento: si leggono stima, legami, ricordi, agenda e paure.

| Domanda | Da dove viene la risposta | Situazioni |
| --- | --- | --- |
| Una persona: "Cosa pensa di…?" | le frasi `opinione` di prima | `opinione*` |
| "Dove trovo…?" | dov'è davvero: qui, a casa sua, in un posto con un nome. Non lo dice a chi sta sotto l'intesa minima, a chi ha un'arma addosso (se la persona non gli è antipatica) e se con quella persona non parla | `chiedi_dove_qui`, `_casa`, `_posto` (`{luogo}`), `_boh`, `_rancore`, `_tace`, `chiedi_rifiuto` |
| "In che rapporti siete?" | `Bonds.kind()`, rivale, rancore con il motivo (`{motivo}`, che il giocatore impara come voce). Una cotta la confida solo a chi stima e se non è chiuso di carattere: altrimenti dice "niente", ed è una bugia che la faccia tradisce | `chiedi_legame_coppia`, `_cotta`, `_ex`, `_rivale`, `_amico`, `_rancore`, `_tace`, `_niente` |
| Un posto | casa sua, paura (`MindMemory.dread()`), chiuso a quest'ora (`{apre}`), chi c'è adesso se è lì (`{chi}`), quando ci va oggi dall'agenda (`{ora}`, `{impegno}`), gusti | `chiedi_posto_mio`, `_paura`, `_chiuso`, `_chi`, `_vado`, `_piace`, `_nonpiace`, `_niente` |
| "È vero che…?" su una voce sentita | se la sa: l'ha vista o l'ha sentita (`{fonte}`); difende chi stima; il riservato tace (bugia); se non la sa, a un curioso o a un pettegolo la domanda mette la pulce (la ricorda come voce debole). Su di sé: ammette se è retto o si fida, altrimenti nega (bugia) | `chiedi_vero_visto`, `_sentito`, `_difende`, `_tace`, `_boh`, `_pulce`, `_ammette`, `_nega`, `_bugia` |

Una conferma resta al giocatore (`PlayerKnowledge.confirm()`: chi l'ha confermata e se l'ha vista; salvata) e rende la voce più credibile quando la racconta ad altri: è la base della pagina Voci del taccuino. Ogni abitante sopporta un certo numero di domande per conversazione (`AskAbout.patience()`: 4, il riservato 2, il socievole 6); poi `chiedi_basta`, un po' di sospetto, e la riga sparisce. Chiedere di una persona lascia il ricordo `asked_about`, che gira come prima.

### Mostra… (`sim/dialogue/show_item.gd`, `ShowItem`)

Si possono mostrare solo i **ricordi** (tag `ricordo`: foto, lettere, diari; non i soldi) e la **roba dell'abitante stesso**. La reazione viene dai dati:

- **È un indizio del suo segreto** (`Secret.clues`, scritti in `tools/build_npcs.gd`): si allarma (nuvoletta), la prima volta il segreto si scopre di `EXPOSE_CLUE` e sale il sospetto. Con abbastanza intesa cede (`mostra_prova_cede`, il giocatore impara `prova_<segreto>`); chi maschera o ha pochi scrupoli nega (`mostra_prova_nega`, bugia); gli altri si chiudono (`mostra_prova_turbato`).
- **È roba d'altri** (sua o di un terzo): se ne chiederebbe conto, da qui parte la sfida (2c); altrimenti `mostra_di_altri`.
- **Gliel'aveva dato lui**: `mostra_regalo`. **Non lo riguarda**: `mostra_curioso` o `mostra_niente` secondo la curiosità.

Mostrare insegna sempre `mostrato_<oggetto>_<abitante>`: gli argomenti scritti possono chiederlo con `requires_knowledge`, così il thread delle voci può scrivere il seguito di ogni oggetto senza toccare il codice. Indizi di oggi (bozza, segue la storia quando sarà decisa): Ernesto lettera a Ines e foto della squadra; Rosa lettere altrui e offerta della società; Don Livio diario e busta delle offerte; Giulia taccuino, foto del nonno e lettera da Milano.

### Tono (`sim/dialogue/tone_talk.gd`, `ToneTalk`)

In "Due chiacchiere…" tre righe, una volta per conversazione: una battuta, un complimento, parlare chiaro. `ToneTalk.taste()` dà la probabilità che vada bene dal carattere (tratti in `TRAIT_TASTE`, socievolezza, umore, stima, sospetto): la battuta piace al caloroso e cade nel vuoto col burbero, il complimento scalda l'orgoglioso e insospettisce il brillante e il calcolatore, parlare chiaro piace al burbero e ferisce l'ansioso. Poi un tiro di dado. Bene: un po' di affetto (col solito limite), fiducia per chi apprezza la franchezza. Male: affetto giù sul momento, sospetto per la lusinga. Situazioni `tono_scherzo_bene/male`, `tono_gentile_bene/male`, `tono_diretto_bene/male`.

### Fine naturale (`sim/dialogue/talk_end.gd`, `TalkEnd`)

Dopo ogni risposta `TalkEnd.after_turn()` conta la battuta. Chi ha un impegno importante (da 0,6) in corso o entro un quarto d'ora concede tre battute e poi va (`fine_impegno`, `{impegno}`); lo stesso con un bisogno urgente (`fine_bisogno`, `{bisogno}`); dopo 14 battute (9 i riservati) chiunque ne ha abbastanza (`fine_stanco`). Un amico resta di più. Non interrompe una sfida, una richiesta o un invito aperti. Le righe per salutare non vengono mai tagliate dall'elenco, anche se è lungo.

**Da salvare** (scheda 4): `NpcMind.seen_clues`; `PlayerKnowledge.confirmed` è già in `to_dict()`.

## 4. D4: il taccuino

**Fatto (D4a): le regole.** `sim/dialogue/notebook.gd` (`Notebook`) mette in pagine quello che il giocatore sa, senza inventare niente. Sono funzioni pure che restituiscono righe già pronte (Dictionary con i testi): la finestra (tasto J, del thread delle voci) le mostra e basta.

| Pagina | Funzione | Cosa c'è in ogni riga |
| --- | --- | --- |
| Voci | `Notebook.rumors(knowledge, names)` | il testo, chi te l'ha detta, se l'hai inventata tu, chi l'ha confermata ("è vero che…?") e se l'ha vista, quanto regge |
| Persone | `Notebook.people(knowledge, names, titles)` | le voci su di lui, le cose che ti ha detto, di chi ti ha detto cosa pensa |
| Indizi | `Notebook.clues(knowledge, names, titles)` | titolo leggibile, chi te l'ha detto, quando; dal più recente |
| Promesse e favori | `Notebook.pending(minds, day, now, names)` | promesse con scadenza (e se è passata), inviti accettati per stasera, favori chiesti e a che punto sono |
| Contraddizioni | `Notebook.contradictions(knowledge, books, names, titles)` | chi ti ha mentito, su cosa, e la domanda di confronto che adesso puoi fargli |

- **Titoli**: ogni fatto ha un titolo leggibile. Quelli che nascono dal gioco si intitolano da soli (`oggetto_*` "Hai trovato: …", `mostrato_*` "Hai mostrato … a …", `prova_*`); per quelli degli argomenti scritti la finestra passa `titles` (id → titolo), che è un dato da scrivere insieme alla storia.
- **Contraddizioni**: non c'è una regola nuova. Una bugia è un fatto in `lie_teaches` di un argomento; si può smascherare quando il giocatore sa tutto quello che chiede un argomento che la nomina in `requires_knowledge` (è già così che sono scritti i confronti, es. `ernesto_dice_di_riposo` + `ernesto_caposquadra_voce`). Il taccuino dice solo che adesso quella domanda c'è, e a chi farla.
- **Salvataggio** (chiude il debito D12): `Memory.to_dict()` / `from_dict()`, e `PlayerKnowledge.to_dict()` porta anche le voci sentite e le conferme.

**Fatto (D4b): la finestra.** `ui/notebook_screen.gd` (`NotebookScreen`, tasto J) mostra le cinque pagine in linguette, con il numero di righe nel titolo e una frase quando una pagina è vuota. I titoli dei fatti degli argomenti scritti sono in `NotebookTitles.TITLES`; le domande di confronto passano da `LineGrammar.player_line()` (Lei o tu come con chi le fai).

## 5. D6: si sentono parlare

**Fatto (D6a).** Quando due abitanti si parlano (`RumorBus.conversation()`), `Chatter.script()` (`sim/dialogue/chatter.gd`) mette in fila quello che si sono detti davvero, senza inventare niente:

1. il saluto di tutti e due, dal legame (`Bonds.kind()` e stima): `tra_saluto`, `tra_saluto_amico`, `tra_saluto_rancore`, `tra_saluto_coppia`, `tra_saluto_cotta`;
2. quello che uno aveva in mente per l'altro, dal registro di `SocialIntentions.meet()`: `tra_grazie` / `tra_sfuriata` (con `{motivo}` dal ricordo che spiegava l'intenzione), `tra_pace`, `tra_invito`, `tra_corte`, con la risposta (`tra_invito_si`, `tra_invito_no`…);
3. le voci passate da `RumorExchange.exchange()`: `tra_voce` (`{voce}`) e la reazione di chi ascolta, `tra_voce_crede` o `tra_voce_dubbio` secondo quanto gli è sembrata affidabile;
4. se non c'è altro, due parole: `tra_impegno`, `tra_giu`, `tra_tempo_nebbia`, `tra_tempo_sereno`; poi `tra_congedo`.

Al massimo sei battute, una ogni tre secondi, sopra le teste (`RumorBus.lines_spoken` → `NpcVoice`). Ogni riga porta `fallback`, `{chi}` (chi ascolta) e `ascolta`. **Origliare**: una battuta che racconta una voce porta il ricordo (`memory`); se il giocatore è entro `NpcVoice.HEAR_RADIUS` metri quando viene detta, `WorldState.overhear()` la mette tra le voci che conosce (avviso "Hai sentito: …").

**Fatto (D6b): battute al passaggio.** Quando il giocatore passa entro `NpcVoice.PASS_RADIUS` metri da un abitante che l'ha visto, senza parlargli, `PassingTalk.remark()` (`sim/dialogue/passing_talk.gd`) decide se dice qualcosa, al massimo ogni due ore di gioco per abitante e non subito dopo una conversazione: `passa_accovacciato` (se cammini piegato e non sei un amico: un po' di sospetto), `passa_rancore` ("ancora lei?"), `passa_notte`, `passa_corsa`, `passa_amico`, `passa_saluto` (solo chi è abbastanza socievole). Un riservato apre bocca solo per le prime tre. Con chi è ostile o armato parlano le altre regole (`Hostility`, `ArmedRules`). Il corpo dice solo cosa sta facendo il giocatore (corre, è accovacciato).

## 6. D5: leve sui segreti (per ultima)

Regali secondo i gusti, confidenze spontanee, confronto con le prove, ricatto, segreto scoperto come evento del regista. Aspetta la storia della miniera e dei segreti: le regole si possono preparare, i contenuti no.

---

## 7. Ordine delle PR

1. D2a: fatti di conversazione, armi addosso nel dialogo, F3 (questa PR).
2. D2b: armi viste da lontano, luogo e stato del giocatore.
3. D2c: la sfida per le cose d'altri, con il giocatore e tra abitanti.
4. D2d: abitanti che rubano per dispetto.
5. D3: "Chiedi di…", "Mostra…" per gli oggetti speciali, tono, fine naturale (una PR).
4. D4a: regole del taccuino e salvataggio delle voci (fatto). D4b: finestra.
5. D6a: copioni tra abitanti e sottotitoli (fatto). D6b: battute al passaggio (fatto).
6. D5, quando la storia è decisa.

## 8. Domande aperte (non bloccano: vado avanti con la proposta)

1. **Armi alla cintura**: le vedono solo se sono nella barra rapida, non nello zaino. Va bene, o devono accorgersi anche di un fucile nello zaino?
2. **Arma in mano e discorso chiuso**: chi ha paura non ti parla finché non la metti via. Va bene, o preferisci che parli comunque, ma male?
3. **Oggetti speciali da mostrare**: parto da foto, lettere, diario e taccuino di Giulia. Altri?
