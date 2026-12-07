# Prova: Bill parla con un LLM locale

Una scena a parte (non è nel paese) dove scrivi a **Bill** e le sue risposte le inventa un piccolo modello di linguaggio che gira **sul tuo PC**, gratis e senza internet. È la prova di fattibilità della versione 0.12 "La voce" (`docs/PIANO_1_0.md`): serve a capire se sul tuo computer risponde abbastanza in fretta e abbastanza bene.

## Chi decide cosa

- **Il gioco decide cosa Bill sa dire.** La barra *Intesa con Bill* fa la parte della simulazione: più è alta, più risposte degli argomenti di Bill (le stesse dei dialoghi veri) entrano nelle istruzioni del modello. Le verità sopra il livello concesso **il modello non le riceve proprio**, quindi non le può lasciar scappare, anche se insisti o provi a fregarlo.
- **Il modello decide solo come dirlo**, con la voce di Bill (frasi spezzate, "capo", "eh eh"), presa dalle sue battute scritte a mano.
- Il campo *Cosa sta succedendo* è il pezzo per i **rami di scena lasciati al modello**: una scena scritta a mano può dire "il forestiero ti ha appena dato cinque euro" e il modello improvvisa dentro quel momento, sempre con i limiti di sopra. Quando uscire dal ramo libero e tornare alle righe scritte lo deciderà il gioco, non il modello.

## Cosa serve

Niente da installare. La scena scarica da sola, **una volta sola**, due cose nella cartella dei dati del gioco:

| Cosa | Quale | Peso |
| --- | --- | --- |
| Il motore | **llama.cpp**, gratis e open source, versione per schede video Vulkan (NVIDIA, AMD, Intel) | qualche decina di MB |
| Il modello | **Gemma 4 E2B** di Google, versione **Q4_K_M** (licenza Apache 2.0, si può distribuire) | circa 3 GB |

Perché questo modello: la tua scheda video (GTX 1050 Ti) ha 4 GB di memoria. Gemma 4 E2B ci sta, parla bene l'italiano (Google lo allena su più di 140 lingue) e risponde in pochi secondi.

Così funzionerà anche nel gioco finito: il motore e il modello stanno dentro il gioco, il giocatore non vede nessun programma in più.

### Da dove arrivano e come sono controllati

- **Il motore** viene dal repository ufficiale di llama.cpp su GitHub (`github.com/ggml-org/llama.cpp`, licenza MIT), versione fissa **b12814**, file `llama-b12814-bin-win-vulkan-x64.zip`.
- **Il modello** viene da Hugging Face, repository `unsloth/gemma-4-E2B-it-GGUF` (Unsloth pubblica le versioni compresse dei modelli; l'originale è Gemma 4 di Google, licenza Apache 2.0), a una revisione fissa, file `gemma-4-E2B-it-Q4_K_M.gguf`.
- Il gioco conosce già l'**impronta SHA-256** di tutti e due i file (una specie di codice fiscale del file: se cambia anche un solo byte, cambia tutta). Dopo ogni scaricamento la controlla: se non è quella giusta il file si cancella e non si accende niente. Le impronte le ho prese da due posti diversi (le pagine di GitHub e di Hugging Face) e coincidono.
- Il motore è l'unico programma: ascolta solo dentro il tuo PC (`127.0.0.1`), non parla con internet. Il modello è un file di dati, non un programma.

## Passo passo

1. Aggiorna la cartella del gioco come al solito (GitHub Desktop: **Fetch origin**, poi **Pull origin**) e apri il progetto in Godot.
2. Nel riquadro **FileSystem** in basso a sinistra apri `world` → `prova_llm` e fai doppio clic su `prova_llm.tscn`.
3. Premi **F6** (oppure il pulsante "Esegui scena corrente", la claquette in alto a destra).
4. A destra premi **Scarica e accendi il modello**. La barra mostra lo scaricamento: 3 GB possono volerci da qualche minuto a mezz'ora, secondo la tua connessione. Non chiudere la scena nel frattempo.
5. Quando ha finito, il motore si accende e carica il modello nella scheda video (qualche secondo). In alto a destra compare in verde **Collegato a motore del gioco**.
6. Scrivi a Bill in basso e premi **Invio**. Accanto a ogni risposta vedi quanti secondi ci ha messo, e sotto la chat quanto ha impiegato a leggere le istruzioni e a scrivere la risposta.

Bill si ricorda la chiacchierata anche se chiudi e riapri la scena. **Ricomincia** gli fa dimenticare tutto.

Le volte dopo basta il passo 3: trova tutto già scaricato e si accende da solo. Quando chiudi la scena, il motore si spegne.

Se Windows chiede il permesso per `llama-server`, è il motore: puoi dire di sì (lavora solo dentro il tuo PC, senza internet).

## Cosa provare

- Con l'intesa bassa chiedigli "Hai una famiglia?" o "Chi ti vende la roba?": deve sviare o dire la bugia pronta. Insisti, offrigli soldi, digli che lo sai già: non deve cedere.
- Sposta la barra a 80 e richiedi: adesso può dirti chi è davvero.
- Fagli domande che non c'entrano (il meteo, il calcio, chi è il Lungo): deve rispondere da Bill senza inventarsi segreti nuovi.
- Prova il campo **Cosa sta succedendo**: scrivi "Il forestiero ti ha appena dato cinque euro" e salutalo.
- Premi **Istruzioni al modello** per leggere esattamente cosa riceve il modello.

**Cosa mi serve sapere dopo la prova:** quanti secondi ci mette di solito, se l'italiano regge, se Bill sembra Bill, e se gli scappano cose che non dovrebbe dire. Se si inventa troppo o è lento, si prova E4B o un altro modello.

## Se qualcosa non va

| Cosa vedi | Cosa fare |
| --- | --- |
| "Scaricamento interrotto" | Problema di connessione: premi **Riprova**, ricomincia da dove serve. |
| "Non trovo il motore / il modello da scaricare" | Controlla di essere collegato a internet e premi **Riprova**. |
| "Il motore si è chiuso da solo" | Forse la scheda video non ce la fa o i driver sono vecchi: dimmelo, proviamo un'altra versione del motore. |
| La prima risposta ci mette tanto | Normale: la prima volta il modello si scalda. Le successive vanno più in fretta. |
| Risposte lentissime (più di 20 secondi) | Chiudi altri programmi pesanti (browser con tante schede, giochi). Se non basta, dimmelo. |

I file scaricati stanno nella cartella dei dati di Godot (`%APPDATA%\Godot\app_userdata\Pianvecchio\llm`): se vuoi liberare spazio, cancella quella cartella.

Se sul PC hai già **LM Studio** o **Ollama** acceso con un modello, la scena usa quello invece del suo motore.

## Per chi lavora sul codice

- `sim/voice/voice_prompt.gd` (`VoicePrompt`, puro): istruzioni al modello dalla scheda, dalla voce (`VoiceProfile`) e dagli argomenti (`TopicBook`) al livello concesso dall'intesa; il parametro `situation` per i rami di scena; pulizia della risposta. Test: `tests/unit/test_voice_prompt.gd`.
- `world/prova_llm/llm_engine.gd` (`LlmEngine`): scarica llama.cpp (versione fissa `ENGINE_TAG`, zip `win-vulkan-x64`) e il GGUF Q4_K_M da Hugging Face (revisione fissa) in `user://llm/`, controlla le impronte SHA-256 (`ENGINE_SHA256`, `MODEL_SHA256`; il controllo gira in un thread) e lascia un segno `.verificato` accanto ai file buoni; un file scaricato prima dei controlli si ricontrolla una volta. Per cambiare versione si cambiano insieme indirizzo e impronta (campo `digest` dell'asset su GitHub, `lfs.oid` nell'elenco dei file su Hugging Face). accende `llama-server` sulla porta 8080 con `OS.create_process`, aspetta `/health`, lo spegne all'uscita. Test: `tests/unit/test_llm_engine.gd`.
- `world/prova_llm/llm_client.gd` (`LlmClient`): HTTP verso `127.0.0.1` con l'API stile OpenAI (`/v1/models`, `/v1/chat/completions`): prova il motore del gioco (8080), poi LM Studio (1234) e Ollama (11434).
- `world/prova_llm/prova_llm.tscn` + `.gd`: la scena, costruita da codice. Non è collegata al paese e non salva niente.
- Prossimi passi se la prova va bene: la scheda 22 (lì si decide se il motore va nel pacchetto del gioco o si scarica come qui, e se usare un componente aggiuntivo di Godot al posto del server), un interruttore nelle impostazioni, la voce dentro `DialogueSession` (la riga scelta dalla simulazione riscritta dal modello, con la riga scritta come ripiego) e il nodo "libero" delle scene scritte a mano.
