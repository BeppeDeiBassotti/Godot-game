# Scheda 19 — Copertura dei dialoghi e scene scritte a mano

Versione 0.9 "Parole" di [`docs/PIANO_1_0.md`](../PIANO_1_0.md). Scritta il 05/12/2026, insieme al suo primo pezzo di codice: lo strumento che misura e il formato delle scene. Dice **come si misura** se i dialoghi sono ricchi e **in che forma** si scrivono le scene; **quali** battute e **quali** scene lo decide il thread di scrittura con l'utente.

> Obiettivo dell'utente (05/12/2026): dialoghi alla Baldur's Gate 3. Ognuno ha qualcosa di suo da dire su tutto, nessuno si ripete, e in più ci sono scene scritte a mano con scelte che pesano. Criteri della 0.9 nel piano: *tabella di copertura piena; nel giro di prova nessuno ripete la stessa battuta nello stesso giorno; almeno una scena scritta a mano per abitante (di più per i tre della miniera), con strade diverse e conseguenze che restano.*

## 1. L'idea in breve

1. **"Ricco" si misura, non si rilegge.** Con sedici abitanti e più di quattromila frasi nessuno può controllare a occhio chi non ha parole sue per una situazione. Una prova automatica legge le voci vere e lo dice, abitante per abitante. Chi scrive riparte ogni volta da quell'elenco.
2. **Conta lo stato peggiore.** Tre saluti che valgono solo "da amici" non coprono il saluto: con un forestiero non ne resta nessuno. Di ogni casella si conta quante battute restano nella combinazione peggiore di umore, stima, ora e ruolo.
3. **Il gioco dice da solo cosa serve.** L'elenco delle situazioni non è una lista da tenere aggiornata a mano: la prova lo ricava dalle battute di ripiego che il codice ha già (`LINES`). Un sistema nuovo che aggiunge una situazione la fa comparire tra le caselle da riempire senza che nessuno faccia niente.
4. **Le scene stanno sopra la simulazione, non al suo posto.** Una scena scritta a mano comincia quando la simulazione dice che è il momento, legge solo cose che la simulazione sa, e tutto quello che cambia passa dalle porte di sempre (ricordi, stima, oggetti, soldi, patti). Quello che succede in una scena poi gira per il paese come ogni altro fatto.

## 2. Cosa vuol dire "coperto"

**Casella** = quello che un abitante deve saper dire in un caso preciso. La chiave è quella che si scrive già nei file delle voci (`tools/voci/<abitante>.gd`): `saluto`, `lamentela:fame`, `opinione@su=rosa`.

**Battute di una casella** = le frasi **sue** (con il suo `npc_id`) in quella casella. Una frase con le varianti `[[a|b|c]]` conta per tre, perché `LineGrammar` ne sceglie una fresca ogni volta. Le frasi comuni di `base_phrases.tres` e le battute di ripiego non contano: sono la voce di "un paesano qualunque".

**Fondo** = quante battute restano nello **stato peggiore** tra quelli che capitano davvero. Gli stati di prova (`VoiceCoverage`): umore giù, normale, su; stima per il giocatore da nemico, da forestiero, da amico; notte fonda, mattina, pomeriggio, sera, sera tardi; ogni ruolo che l'abitante può avere (a casa, in giro, da ospite, al lavoro se ha un lavoro); per le opinioni, se la persona gli va a genio o no. Le frasi legate a un'azione precisa o a un torto preciso (`action_id`, `remembers_verb`) sono un di più e non reggono la casella.

| Esito | Vuol dire | Cosa sente il giocatore |
| --- | --- | --- |
| **Manca** | Nessuna frase sua | La frase comune o il ripiego: tutti uguali |
| **Buco** | Ne ha, ma in uno stato che capita non ne resta nessuna | Come sopra, ma solo in certi momenti (è il difetto più subdolo) |
| **Sottile** | Nello stato peggiore ne resta una (la ripete) o comunque meno del necessario | La stessa battuta più volte |
| **Piena** | Fondo almeno **2**; almeno **4** per le caselle che si sentono spesso | Varietà |

Le caselle **frequenti** (fondo 4) sono in `VoiceCoverage.FREQUENT`: saluto, chiacchiera, congedo, come va, cosa fai, occupato, niente voci, voce, ripetuto, le battute al passaggio (`passa_*`), i saluti e il tempo tra abitanti (`tra_saluto*`, `tra_congedo`, `tra_voce*`, `tra_tempo_*`), le domande sull'attività (`attivita_*`). Sono numeri di partenza: si alzano quando la tabella è piena.

**Chi dice cosa.** Non tutti dicono tutto. Le eccezioni stanno in testa a `tests/soak/copertura_voci.gd`: le battute della legge le dice solo l'appuntato, il patentino solo il sindaco, Ginevra che sparisce solo Ottavio, Bianchina solo Tóni; i bambini (sotto i 14 anni, dall'età nella scheda) non hanno corteggiamenti, commercio e offerte, e hanno le due situazioni loro (`offerta_bambino`, `flirt_bambino`). Un abitante nuovo con un mestiere nuovo è una riga lì.

**Doppioni.** Tre tipi, tutti stampati:

- la stessa frase due volte nella stessa voce (a parte la punteggiatura);
- due frasi quasi uguali nella stessa casella (tre quarti delle parole lunghe in comune);
- la stessa frase in bocca a due abitanti diversi: è il segno di una voce scritta copiando.

Le frasi di meno di quattro parole non contano: "Mh." in bocca a Michele in dieci situazioni è il personaggio.

## 3. Lo strumento

| File | Cosa fa |
| --- | --- |
| `sim/dialogue/voice_coverage.gd` (`VoiceCoverage`) | Regole pure: caselle, fondo, soglie, doppioni. Non legge file |
| `tests/soak/copertura_voci.gd` | Legge le voci vere, costruisce l'elenco delle situazioni, stampa il rapporto |
| `tools/ci/copertura_voci.sh` | La stessa cosa per la CI, con il minimo sotto cui fallisce |
| `tests/unit/test_voice_coverage.gd` | I test delle regole |

```
godot --headless --path . --script res://tests/soak/copertura_voci.gd -- solo=rosa
```

Dura due o tre secondi: non fa partire il paese. Opzioni: `solo=rosa` (un abitante, ogni casella per esteso), `tutto=1` (tutte le caselle di tutti), `md=percorso` (la tabella in Markdown), `json=percorso` (il rapporto intero, per un foglio di calcolo o per un thread che scrive di notte), `minimo=N` (fallisce sotto N per cento).

**Da dove viene l'elenco delle situazioni** (nessuna lista a mano):

1. ogni costante `LINES` degli script in `sim/`, `autoload/`, `actors/`, `ui/`, `world/`: sono le battute di ripiego, una per situazione;
2. le situazioni scritte nelle chiamate: `say_or(&"…")`, `PlayerTalk.say(books, &"…")`;
3. le risposte alle scelte del giocatore in `data/dialogue/scelte_base.tres`;
4. le battute degli eventi del regista (l'effetto `say` negli storylet);
5. una lamentela per ogni bisogno che l'abitante ha;
6. le tre dimensioni della sezione 5.

**Cosa fa fallire la prova** (esce con 1):

- una voce ha frasi per una **situazione che nessun codice chiede**: è un refuso nella chiave, e quelle frasi non verrebbero mai dette;
- una frase porta l'id di un altro abitante, o è vuota;
- un abitante non ha la voce, o la voce non si carica;
- una **scena** scritta a mano ha un errore (sezione 6);
- la copertura totale scende sotto il **minimo** scritto in `tools/ci/copertura_voci.sh`: una voce ha perso frasi. Chi alza la copertura alza quel numero, così non si torna indietro.

I buchi di copertura **non** fanno fallire: sono la misura del lavoro che resta. Un **avviso** (non un errore) segnala le frasi che usano un segnaposto che la battuta di ripiego di quella situazione non ha: rischiano di lasciare `{qualcosa}` a schermo.

Regola per chi scrive codice: una situazione nuova nasce **sempre** con la sua battuta di ripiego in una costante `LINES` (lo dice già la regola "chi sceglie cosa dire non scrive frasi"). È quello che la fa comparire nella tabella.

## 4. Da dove si parte (misura del 05/12/2026)

Sulle voci in `main` dopo la #178: **16 abitanti, 4.382 frasi, 359 situazioni nel codice, 5.507 caselle. Piene: 262, il 4,8%.**

| | Caselle |
| --- | ---: |
| Piene | 262 |
| Mancano del tutto | 2.338 |
| Una sola battuta (la ripete) | 2.703 |
| Poche per quanto si sentono | 203 |
| Buchi (solo in certi stati) | 1 |

Il numero è basso ma dice una cosa precisa: le voci oggi hanno quasi sempre **una frase sola per situazione**. Si sente che Rosa non è Ernesto, ma Rosa dice la stessa cosa ogni volta. Ernesto è il più avanti (15%), i cinque abitanti storici stanno tra il 7 e l'8%, i dieci arrivati con la 0.7 tra l'1 e il 5% e a circa 215 caselle vuote ciascuno i meno scritti (Aldo, Chiara, Gigi, Ines, la Pina).

Altre cose che la prima misura ha trovato:

- **43 situazioni** non hanno una frase propria in bocca a quasi nessuno: tutto il commercio (`commercio_*`, 21 situazioni), le denunce tra abitanti, il morto trovato, il soccorso, le spiegazioni dopo un torto. Lì oggi il paese parla con una voce sola.
- **Opinioni sugli altri: 84 su 240.** Ernesto non ha una frase sua su sua moglie Ines né su suo figlio Michele; Rosa non ne ha su suo marito Gigi; Gigi non ne ha su Nino. Sono le prime da scrivere.
- **Luoghi e fatti: zero.** Nessuno ha una frase sua su un posto preciso o su un tipo di fatto (sezione 5).
- **43 frasi** sono identiche in bocca a più abitanti (le voci nuove della 0.7 scritte in serie: Chiara, Gigi, Ines, la Pina e Tóni dicono la stessa sfuriata).
- **Nessun refuso**: ogni frase scritta ha una situazione che il codice chiede davvero.

La tabella intera, abitante per abitante, si rifà con `md=`; quella del 05/12 è in `/mnt/project-files/dialoghi/copertura/tabella_copertura.md`.

## 5. Le tre dimensioni: gente, luoghi, fatti

Il piano chiede battute sue "per ogni altro abitante, per ogni luogo e per ogni tipo di fatto". Tutte e tre si scrivono con la condizione che c'è già, `@su=`, senza campi nuovi in `DialogueLine`.

| Dimensione | Chiave nella voce | Quante | Stato |
| --- | --- | --- | --- |
| **Gente** | `opinione@su=rosa`, con `+` e `-` per chi gli va a genio e chi no | 15 per abitante | Funziona già: si misura e si scrive subito |
| **Luoghi** | `chiedi_posto_cosa@su=osteria` | 10 per abitante (i posti di `AskAbout.PLACES`) | Si misura già; il codice la chiede dal passo P3 |
| **Fatti** | `commento_<grado>`: `commento_stramberia`, `commento_bravata`, `commento_furto`, `commento_violenza`, `commento_grave`, `commento_buona_azione` | 6 per abitante | Si misura già; il codice la chiede dal passo P3 |

**Luoghi.** Oggi chi non ha paura, non ci lavora e non ha niente da fare in un posto risponde con la descrizione uguale per tutti (`AskAbout.ABOUT`). Dal passo P3 `AskAbout` passa il posto come "persona di cui si parla" a `PlayerTalk.say()`, che lo confronta già con `DialogueLine.about_id`: la frase di Rosa sull'osteria vince sulla descrizione comune. I posti nuovi della 0.10 entrano in `AskAbout.PLACES` e compaiono da soli tra le caselle.

**Fatti.** Oggi un abitante racconta una voce con le stesse parole qualunque cosa sia successa ("Lo sai? Dicono che…"). Dal passo P3, dopo aver raccontato o sentito un fatto, aggiunge un commento secondo il **grado** con cui lo giudica (`Offense.grade_for()`, la scala che c'è già): Ernesto sui ladri, Don Livio sulla violenza, la Pina sulle stramberie. Sei situazioni nuove, facoltative come le altre: senza una frase sua l'abitante non aggiunge niente. Si usano nel dialogo (`voce`, "È vero che…?") e tra abitanti (`Chatter`, dopo `tra_voce`). Le famiglie di verbi dei segreti hanno già il loro grado, quindi i segreti che escono vengono commentati senza scrivere altro.

Il passo P3 tocca `dialogue_session.gd`, `ask_about.gd` e `chatter.gd`: aspetta S6 dei segreti.

## 6. Le scene scritte a mano

Una **scena** è un pezzo di dialogo scritto riga per riga: l'abitante dice cose precise, il giocatore sceglie, e la conversazione prende strade diverse fino a un finale che lascia il segno. È lo strumento per i momenti che la simulazione da sola non può scrivere: la sera in cui Ernesto decide se dirti della miniera, la Pina che ti mette davanti il quaderno dei debiti.

### Regole

1. **Comincia quando la simulazione è pronta.** Una scena ha le sue condizioni d'apertura (`opens`): stima, fiducia, cosa sai, un indizio trovato, un oggetto addosso, un torto che l'abitante ricorda, l'ora, il posto, chi è presente, com'è finita un'altra scena. Niente "al giorno 5 succede": se non ci sono le condizioni, non succede.
2. **Si vive una volta sola** per partita. Il finale resta scritto (`SceneBook`) e si salva.
3. **Ogni finale lascia qualcosa che resta nel paese**: un ricordo (che fa stima, voci, legge), stima o fiducia, una cosa imparata, un indizio, un oggetto o dei soldi passati di mano, un obiettivo, una voce in mano al giocatore, un patto su un segreto, un'intenzione dell'abitante. Una scena che non lascia niente è un filmato, e il controllo la rifiuta.
4. **Almeno due finali diversi e almeno due momenti in cui si sceglie.**
5. **Le prove sono quelle del gioco.** Una riga può essere *inganna*, *intimidisci* o *convinci*: ha la percentuale a destra, i fattori a parole sotto, e la decide la soglia del giorno come ogni altra riga (scheda 18, sezione 6). Niente dadi, e ricaricare non cambia l'esito.
6. **Il giocatore non resta mai senza righe**: dove si sceglie, almeno una riga è sempre disponibile. Una riga che richiede qualcosa che non hai può vedersi spenta con il motivo ("Ti serve una prova"), così capisci che c'era un'altra strada.
7. **Niente è comandato dall'alto.** Una scena non sposta nessuno, non cambia l'agenda, non decide cosa pensa il paese: lascia ricordi e richieste, e il resto lo fanno le regole che ci sono.
8. **Scrittura prima, dati dopo** (regola del piano): il testo di una scena passa dall'utente come documento; nei dati entra solo quello che ha approvato.

### Il formato (`sim/dialogue/scene/`)

| Classe | Cos'è |
| --- | --- |
| `TalkScene` | La scena: `id`, `npc_id`, `title` (per il taccuino), `starts` (come comincia), `opens` (quando), `priority`, `start`, `beats`, `secret_id` |
| `SceneBeat` | Un momento: chi parla (`speaker`: vuoto = l'abitante, un altro abitante presente, o `narratore` per una riga di scena), la battuta, la faccia, e poi le righe (`choices`), oppure il seguito (`next`), oppure il finale (`ending`); gli effetti di quando ci si arriva |
| `SceneChoice` | Una riga del giocatore: il testo, dove porta (`to`), quando compare (`gates`, `locked_hint`), la prova (`check`, `chance`, `factors`, `to_fail`), gli effetti dell'averlo detto |
| `SceneGate` | Una condizione, come dato. Numeri: `regard`, `trust`, `rapport`, `suspicion`, `mood`, `hour`, `day`, `money`. Elenchi: `knows`, `clue`, `item`, `remembers`, `flag`, `ending`, `present`, `role`, `place`. Tabelle: `secret` (grado 0–3), `bond` (stima per un'altra persona) |
| `SceneEffect` | Una conseguenza, come richiesta: `remember`, `regard`, `trust`, `suspicion`, `mood`, `learn`, `clue`, `flag`, `give`, `take`, `pay`, `goal`, `rumor`, `pact`, `intent` |
| `SceneRun` | La scena mentre si svolge: momento corrente, righe da mostrare con percentuale e fattori, battute da far vedere, richieste raccolte, finale |
| `SceneBook` | Il registro: scene vissute, finali, segni; sceglie la scena pronta con la priorità più alta; `to_dict()` / `load_dict()` |
| `SceneCheck` | Il controllo: tutte le regole qui sopra, più momenti irraggiungibili, vicoli ciechi, giri senza uscita, parentesi dei frasari lasciate aperte, battute oltre le 60 parole |

**Come comincia** (`starts`): `saluto` (al posto del saluto quando gli parli), `riga` (una riga in più nel menu, con il testo `row`), `incontro` (l'abitante ti viene incontro, come fa già `NpcApproach` quando ha qualcosa da dirti).

**Le battute** si scrivono già nella voce dell'abitante, con `<<Lei|tu>>` e `{tuo_nome}`. Niente varianti `[[a|b]]`: una scena si sente una volta. I tic della voce (`LineGrammar.voice`) non si applicano alle scene: sono scritte apposta.

### Come si scrive (`tools/scene/<abitante>.gd`)

Un file per abitante, con `static func scenes() -> Array[TalkScene]`. `tools/build_scenes.gd` controlla ogni scena con `SceneCheck` e la scrive in `data/dialogue/scene/<id>.tres`; una scena con un errore non viene salvata e dice cosa non va. Esempio inventato (nessun abitante vero): A ti chiede conto di una cosa che manca.

```gdscript
static func scenes() -> Array[TalkScene]:
	var s := TalkScene.new()
	s.id = &"conto_con_a"
	s.npc_id = &"abitante_a"
	s.title = "Il conto con A"
	s.starts = TalkScene.ON_GREETING
	# comincia se A ricorda che gli hai rubato e non ti odia ancora del tutto
	s.opens = [SceneGate.make(SceneGate.REMEMBERS, &"stole_from"), SceneGate.make(SceneGate.REGARD, -60.0)]
	s.start = &"apre"

	var apre := SceneBeat.make(&"apre", "<<Si fermi|Fermati>>, {tuo_nome}. Dobbiamo parlare di una cosa che manca.")
	var ammetto := SceneChoice.make("Sono stato io. Mi dispiace.", &"ammesso")
	# una prova: 35% di partenza, +25 se si fida, -20 se c'è B che ha visto
	var nego := SceneChoice.make("Non so di cosa parli.", &"creduto").tested(SceneChoice.DECEIVE, 0.35, &"scoperto")
	nego.factors = [
		SceneGate.make(SceneGate.TRUST, 25.0).boost(0.25, "Si fida di te"),
		SceneGate.make(SceneGate.PRESENT, &"abitante_b").boost(-0.2, "C'è chi ha visto"),
	]
	# una riga che si vede spenta finché non sai abbastanza del suo segreto
	var leva := SceneChoice.make("E di quello che fai tu di notte, ne parliamo?", &"leva")
	leva.gates = [SceneGate.make(SceneGate.SECRET, &"segreto_di_a", 2.0)]
	leva.locked_hint = "Ti serve sapere qualcosa di lui"
	apre.choices = [ammetto, nego, leva]

	var creduto := SceneBeat.make(&"creduto", "Mh. Sarà stato il vento, allora.")
	creduto.ending = &"creduto"
	creduto.effects = [SceneEffect.make(SceneEffect.REMEMBER, &"lied_to", -4.0)]
	# … gli altri momenti: ammesso, scoperto, leva, i finali
	s.beats = [apre, creduto]
	return [s]
```

La scena intera (cinque finali) è in `tests/unit/test_talk_scene.gd`, dove fa da prova del formato.

### Come entra nel gioco (passo P4, dopo S6)

Il formato, lo svolgimento, il registro e il controllo ci sono e hanno i loro test. Manca il collegamento, che tocca file oggi occupati dai segreti:

- `SceneFacts` (nuovo, in `sim/dialogue/scene/`): costruisce i valori che `SceneGate` legge, da `DialogueSession`, mente, `PlayerKnowledge`, `SecretRules`, inventario e `SceneBook`;
- `DialogueSession`: all'apertura chiede a `SceneBook.pick()` se c'è una scena pronta; in scena, `options()` restituisce le righe di `SceneRun` (tipo nuovo `DialogueOption.Kind.SCENE`, con `chance` e fattori già previsti dalla finestra) e `choose()` chiede l'esito a `Persuasion.passes()`;
- le **richieste** si eseguono dalle porte di sempre: `remember` → `DialogueSession.remember()` e `RumorBus.report()`; `regard` / `trust` → `Relationship.adjust_lasting()`; `learn` / `clue` → `PlayerKnowledge`; `give` / `take` → `Inventory.transfer()`; `pay` → `Money.pay()`; `goal` → `GoalBook`; `rumor` → un ricordo in mano al giocatore; `pact` → `SecretBook`; `intent` → `IntentionBook`;
- `SceneBook` in `WorldState.scenes`, sezione di salvataggio `scene` (ordine 58, dopo i segreti); F3 mostra scene vissute e scene pronte; il taccuino prende una riga per scena finita (`title` e finale);
- `ui/dialogue_box.gd`: la riga di scena in corsivo per il narratore, le righe spente con il motivo;
- `NpcApproach` per le scene che cominciano con `incontro`;
- il giro del giocatore percorre ogni scena per ogni strada (le scene sono dati: le strade si enumerano).

## 7. Non ripetersi nello stesso giorno

La tabella dice se le battute **ci sono**; il criterio del piano chiede anche che **nel gioco** nessuno ripeta la stessa battuta nello stesso giorno. Sono due misure diverse e servono tutte e due.

- **Statica** (c'è): il fondo di ogni casella. Una casella frequente con fondo 4 regge quattro incontri prima di ripetersi.
- **Dal vivo** (passo P5): `tests/soak/giro_del_giocatore.gd` scrive già ogni battuta. Si aggiunge il conto per abitante e per giorno di gioco delle battute identiche, e la prova fallisce sopra una soglia che scende a zero quando la tabella è piena. Tocca anche `PlayerTalk.MEMORY_OF_LINES` (oggi un abitante ricorda le ultime 4 frasi dette): va portata a "le frasi dette oggi", e salvata con la mente.

## 8. Passi

| Sigla | Cosa | Chi | File | Quando |
| --- | --- | --- | --- | --- |
| **P1** ✅ | Questa scheda, `VoiceCoverage`, la prova di copertura in CI, il formato delle scene con svolgimento, registro e controllo, `tools/build_scenes.gd` | Fable | `sim/dialogue/voice_coverage.gd`, `sim/dialogue/scene/`, `tests/soak/copertura_voci.gd`, `tools/` | Fatto |
| **P2** | Riempire la tabella: prima le 43 situazioni che nessuno ha, le opinioni sui familiari, i doppioni tra le voci della 0.7; poi abitante per abitante fino a "piena" | Opus, di notte | `tools/voci/<abitante>.gd` (divisi dalla #184) | Subito |
| **P3** | Luoghi e fatti chiesti dal codice (`@su=` sui posti, `commento_<grado>`) | Fable | `ask_about.gd`, `dialogue_session.gd`, `chatter.gd` | Dopo S6 |
| **P4a** ✅ | Le scene accanto al mondo: `SceneFacts`, `SceneApply`, `WorldScenes`, registro in `WorldState.scenes`, sezione `scene` del salvataggio, riga in F3 (PR #204) | Fable | `autoload/world_scenes.gd`, `autoload/world_save.gd` | Fatto |
| **P4b** | Le scene nella finestra: sessione, finestra, taccuino, patti e intenzioni, giro del giocatore | Fable | `dialogue_session.gd`, `ui/dialogue_box.gd` | Dopo S6 |
| **P5** ✅ | Non ripetersi dal vivo: conto nel giro del giocatore (`ripetute=N` per farlo fallire), memoria di 40 frasi (PR #204). Resta: accendere la soglia in CI quando la tabella è piena | Fable | `giro_del_giocatore.gd`, `player_talk.gd` | Fatto |
| **P6** | Le scene: documento per l'utente (una per abitante, tre per Don Livio, Aldo ed Ernesto), poi i dati | Opus, poi Fable per la revisione | `docs/storia/scene.md` (bozza scritta il 06/12, da approvare), poi `tools/scene/` | Il documento c'è; i dati dopo P4 e dopo il sì dell'utente |
| **P7** | Chiusura: tabella piena, minimo della CI a 100, giro del giocatore senza ripetizioni | Fable | `tools/ci/copertura_voci.sh` | Fine 0.9 |

Chi scrive voci (P2) lavora così: lancia la prova con `solo=<abitante>`, scrive le caselle dell'elenco in `tools/voci/<abitante>.gd`, rigenera con `tools/build_voices.gd`, rilancia finché l'abitante è pieno, alza `MINIMO` in `tools/ci/copertura_voci.sh`. Non serve leggere il codice.

**Quanto testo è.** Portare tutti a "piena" vuol dire circa 5.200 caselle da riempire o irrobustire: a due battute per casella (quattro per le frequenti) sono nell'ordine di **9.000–10.000 battute nuove**, contro le 4.400 di oggi. È il lavoro notturno previsto dal piano (regola 7), e va fatto a blocchi per famiglia di situazioni, non per abitante intero, così le voci restano confrontabili.

## 9. Scelte fatte qui (si possono cambiare) e domande

Scelte di Claude, non dell'utente:

1. **Le soglie**: 2 battute nello stato peggiore, 4 per le caselle frequenti. Più alte = più testo da scrivere.
2. **Le varianti `[[a|b]]` contano come battute**, perché all'orecchio lo sono.
3. **Le frasi cortissime non sono doppioni**, per non punire i personaggi di poche parole.
4. **I commenti sui fatti vanno per grado** (sei) e non per verbo (una cinquantina): sei battute per abitante bastano a dargli un'opinione, cinquanta sarebbero 800 caselle in più.
5. **Una scena si vive una volta sola** e non si può rifare ricaricando con un altro esito delle prove.
6. **Le righe spente con il motivo** si vedono solo dove chi scrive lo decide, non sempre.

Domande per l'utente (non bloccano: si va avanti con la proposta):

1. **Quante scene?** Il piano dice almeno una per abitante e di più per i tre della miniera: la proposta è **tre** per Don Livio, Aldo ed Ernesto e **una** per gli altri tredici, 22 in tutto. Di più?
2. **Le righe che non puoi scegliere** vuoi vederle spente con il motivo, come in Baldur's Gate 3, o preferisci non sapere che c'era un'altra strada?
3. **Scene tra abitanti che il giocatore guarda** (due che litigano e tu puoi metterti in mezzo): il formato le regge già (`speaker`), ma sono più lavoro di scrittura. Le vuoi nella 0.9 o dopo?
