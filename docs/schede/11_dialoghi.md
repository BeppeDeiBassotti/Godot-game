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

---

## 3. D3: conversazione viva

- **Chiedi di…**: qualsiasi persona, luogo, oggetto o fatto che il giocatore conosce (`PlayerKnowledge`) si può chiedere a chiunque. Se c'è un argomento scritto si usa quello; altrimenti l'abitante risponde con quello che ricorda e pensa davvero (stima, ricordi più pesanti, paura di un posto), oppure "non ne so niente". Nuovo aiutante `sim/dialogue/ask_about.gd`.
- **Mostra…**: per ora **solo pochi oggetti speciali** (decisione dell'utente): quelli legati ai segreti (foto, lettere, diario) e la roba dell'abitante stesso (riconosce il suo, e si chiede come l'hai avuta). La reazione è un dato dell'oggetto, non codice.
- **Tono**: alcune risposte del giocatore hanno un tono (gentile, diretto, scherzo, insisti). Il carattere decide come la prende; il risultato esce come situazione (`tono_scherzo_bene`, `tono_scherzo_male`…) che il thread delle voci scrive.
- **Fine naturale**: chi ha un impegno importante in corso taglia corto dopo poche battute e se ne va.

## 4. D4: il taccuino

Regole pure in `sim/dialogue/notebook.gd`, finestra in `ui/` (tasto J; l'aspetto lo decide il thread delle voci con l'utente). Pagine: Persone, Voci (chi te l'ha detta), Indizi, Promesse e favori, Contraddizioni. Ogni conoscenza ha un titolo leggibile (dato, non codice). Due versioni che non stanno insieme aprono una domanda di confronto con chi ha mentito. In questa fase le voci sentite dal giocatore diventano salvabili (debito D12).

## 5. D6: si sentono parlare

Quando due abitanti si parlano (scambio di voci, sfuriata, invito) nasce un piccolo copione dalle stesse regole che già decidono cosa si dicono (`RumorExchange`, `SocialTalk`, `SocialIntentions`). Entro pochi metri il giocatore lo legge sopra le teste e, se è una voce, la impara. Battute al passaggio (`NpcVoice`): saluto secondo la stima, "ancora lei?", commenti su quello che fai.

## 6. D5: leve sui segreti (per ultima)

Regali secondo i gusti, confidenze spontanee, confronto con le prove, ricatto, segreto scoperto come evento del regista. Aspetta la storia della miniera e dei segreti: le regole si possono preparare, i contenuti no.

---

## 7. Ordine delle PR

1. D2a: fatti di conversazione, armi addosso nel dialogo, F3 (questa PR).
2. D2b: armi viste da lontano, luogo e stato del giocatore.
3. D3a: "Chiedi di…". D3b: "Mostra…" per gli oggetti speciali, fine naturale. D3c: tono.
4. D4a: regole del taccuino e salvataggio delle voci. D4b: finestra.
5. D6a: copioni tra abitanti e sottotitoli. D6b: battute al passaggio.
6. D5, quando la storia è decisa.

## 8. Domande aperte (non bloccano: vado avanti con la proposta)

1. **Armi alla cintura**: le vedono solo se sono nella barra rapida, non nello zaino. Va bene, o devono accorgersi anche di un fucile nello zaino?
2. **Arma in mano e discorso chiuso**: chi ha paura non ti parla finché non la metti via. Va bene, o preferisci che parli comunque, ma male?
3. **Oggetti speciali da mostrare**: parto da foto, lettere, diario e taccuino di Giulia. Altri?
