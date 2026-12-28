# Bill AI: Bill guidato da Claude Haiku

Esperimento del 13/12/2026 (richiesta dell'utente): **Bill è guidato per intero da Claude Haiku**. Decide lui cosa fare, dove andare, con chi parlare, cosa raccontare in giro, e scrive lui le sue domande e risposte quando gli parli. Gli altri abitanti restano come sono.

## Accenderlo e spegnerlo

**Esc → Gameplay → "Bill AI"**. Acceso di partenza. Serve internet e la chiave API di Claude, la stessa della sfera onnisciente (F2): se l'hai già messa lì non devi fare niente. Se non c'è, puoi incollarla nel dialogo con Bill (premi **T**, incolla con Ctrl+V, Invio).

Spento, senza chiave, senza internet o dopo tre errori di fila **Bill torna quello di sempre** (dopo due minuti riprova da solo). La chiave resta solo sul tuo PC, fuori dalla cartella del gioco.

## Cosa decide Haiku

- **Cosa fare e dove**: sceglie tra le azioni che il gioco permette in quel momento (le sue di sempre: chiedere spiccioli, aspettare quello della corriera, farsi, dormire, scroccare all'osteria…), più due libere: *andare in un posto a sua scelta* e *andare da una persona a parlarci*.
- **Con chi parlare e cosa raccontare**: delle cose che sa sceglie lui quali dire e a chi. Quello che non sceglie se lo tiene.
- **Le parole**: ogni tanto dice una frase ad alta voce (sopra la testa). Quando gli parli, risponde lui: sia quando scrivi con T, sia quando scegli una riga numerata (le battute scritte da Claude sono azzurre).
- **Cosa vede per decidere**: tutto quello che sa il Bill "normale": ora, posto, bisogni, umore, soldi e roba in tasca, chi c'è in giro e cosa ne pensa, la sua giornata di sempre, cosa ricorda, cosa farebbe per abitudine, le sue frasi tipiche. E anche i suoi segreti: è lui a decidere se e a chi dirli.

## Cosa resta del gioco

- Può scegliere **solo quello che il mondo permette**: porte chiuse, orari, soldi, la cella. Se è terrorizzato scappa a casa come tutti, senza chiedere a Haiku.
- Bisogni urgenti e impegni non lo interrompono più da soli: glieli si dice ("hai una sete tremenda", "è l'ora della corriera") e decide lui. Se li ignora sta male davvero.
- Nel dialogo, **affari, prezzi, oggetti e soldi li segna sempre il gioco**: Haiku li dice con parole sue ma non li può cambiare né inventare.

## Vedere perché ha fatto una cosa

- **F4** (registro della partita): ogni decisione è una riga viola "Bill (Haiku) decide: … · perché: …".
- Nella cartella `registri/` del gioco, il file `bill_ai_<data>.md`: per ogni decisione la risposta di Haiku e tutta la situazione che gli è stata mandata, più il costo fin lì.

## Quanto costa

Una decisione ogni volta che finisce un'azione o succede qualcosa, mai più di una ogni 20 secondi: di solito 30–60 l'ora di gioco reale, pochi centesimi l'ora. Più una richiesta per ogni battuta quando gli parli.

## Limiti di questa prima versione

- Non è stata provata con una chiave vera (nel cloud non c'è): la prima prova è la tua.
- Se Haiku nel dialogo rivela un suo segreto, il gioco non lo segna ancora nel taccuino.
- Le chiacchiere tra Bill e gli altri abitanti (le frasi sopra la testa quando si incontrano) usano ancora le battute scritte; Haiku sceglie con chi e cosa passa.
- Bill non viene ancora a cercarti di sua iniziativa per parlarti.
- Quello che Haiku ha deciso non si salva: dopo un caricamento ridecide.

## Per chi tocca il codice

`sim/pilot/mind_pilot.gd` (`MindPilot`, in `NpcMind.pilot`), `sim/pilot/pilot_prompt.gd` (`PilotPrompt`: situazione, azioni offerte, lettura e controllo della risposta, istruzioni del dialogo), `autoload/ai_pilot.gd` (`AiPilot`: rete, interruttore, registro), scheda `data/voce_ai/bill.tres` (`inner` = quello che tiene per sé, `pilot_only`). Agganci: `NpcMind.choose_action` / `tick` / `_set_current`, `TalkAction.perform`, `RumorExchange.tell`, `DialogueAiVoice.reply`, `DialogueBox` (righe dei menu). Test: `tests/unit/test_mind_pilot.gd`. Un altro abitante: aggiungerlo a `AiPilot.PILOTED` e dargli una scheda.
