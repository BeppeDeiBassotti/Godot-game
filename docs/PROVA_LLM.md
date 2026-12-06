# Prova: Bill parla con un LLM locale

Una scena a parte (non è nel paese) dove scrivi a **Bill** e le sue risposte le inventa un piccolo modello di linguaggio che gira **sul tuo PC**, gratis e senza internet. È la prova di fattibilità della versione 0.12 "La voce" (`docs/PIANO_1_0.md`): serve a capire se sul tuo computer risponde abbastanza in fretta e abbastanza bene.

## Chi decide cosa

- **Il gioco decide cosa Bill sa dire.** La barra *Intesa con Bill* fa la parte della simulazione: più è alta, più risposte degli argomenti di Bill (le stesse dei dialoghi veri) entrano nelle istruzioni del modello. Le verità sopra il livello concesso **il modello non le riceve proprio**, quindi non le può lasciar scappare, anche se insisti o provi a fregarlo.
- **Il modello decide solo come dirlo**, con la voce di Bill (frasi spezzate, "capo", "eh eh"), presa dalle sue battute scritte a mano.
- Il campo *Cosa sta succedendo* è il pezzo per i **rami di scena lasciati al modello**: una scena scritta a mano può dire "il forestiero ti ha appena dato cinque euro" e il modello improvvisa dentro quel momento, sempre con i limiti di sopra. Quando uscire dal ramo libero e tornare alle righe scritte lo deciderà il gioco, non il modello.

## Cosa scaricare

Serve un programma che fa girare il modello e il modello stesso.

| Cosa | Quale | Peso |
| --- | --- | --- |
| Programma | **LM Studio** (gratis, con finestre, niente terminale) | circa 500 MB |
| Modello consigliato | **Gemma 4 E2B** di Google, versione **Q4_K_M** | circa 3 GB |
| Se vuoi provarne uno più bravo ma più lento | **Gemma 4 E4B**, Q4_K_M | circa 5 GB |

Perché questo: la tua scheda video (GTX 1050 Ti) ha 4 GB di memoria. Gemma 4 E2B ci sta quasi tutto, parla bene l'italiano (Google lo allena su più di 140 lingue) e risponde in pochi secondi. E4B è più furbo ma non ci sta tutto nella scheda video e usa anche la memoria normale, quindi va più piano: provalo dopo, per confronto.

## Passo passo

### 1. Installa LM Studio (una volta sola)

1. Apri il sito **lmstudio.ai** e premi il pulsante per scaricarlo per Windows.
2. Apri il file scaricato e segui l'installazione (sempre "Avanti").
3. Apri LM Studio. Se ti chiede che tipo di utente sei, scegli quello più semplice; se ti propone di scaricare subito un modello, puoi saltare.

### 2. Scarica il modello (una volta sola)

1. Nella colonna a sinistra di LM Studio premi la **lente d'ingrandimento** (la ricerca dei modelli).
2. Scrivi `gemma 4 e2b`.
3. Scegli quello di **Google** (o di "lmstudio-community"), e tra le versioni quella che finisce con **Q4_K_M**.
4. Premi **Download** e aspetta che finisca.

### 3. Spegni il "ragionamento" (una volta sola)

Gemma 4 sa "pensare prima di rispondere", ma per chiacchierare è solo lento.

1. Carica il modello (passo 4, punto 2), poi apri le sue **impostazioni** (l'icona a ingranaggio accanto al nome del modello).
2. Cerca **Enable Thinking** e spegnilo.

Se non lo trovi non è grave: la scena prova a spegnerlo da sola, e se il modello ragiona troppo te lo dice.

### 4. Accendi il server (ogni volta che vuoi provare)

1. Nella colonna a sinistra apri la scheda **Developer** (l'icona `>_` o `<->`).
2. In alto premi **Select a model to load** e scegli Gemma 4 E2B. Aspetta che si carichi.
3. Accendi l'interruttore **Status: Running** (o premi **Start Server**). Deve comparire che il server è in funzione sulla porta **1234**.
4. Lascia LM Studio aperto.

### 5. Gioca la scena

1. Aggiorna la cartella del gioco come al solito (GitHub Desktop: **Fetch origin**, poi **Pull origin**) e apri il progetto in Godot.
2. Nel riquadro **FileSystem** in basso a sinistra apri `world` → `prova_llm` e fai doppio clic su `prova_llm.tscn`.
3. Premi **F6** (oppure il pulsante "Esegui scena corrente", la claquette in alto a destra).
4. In alto a destra deve comparire in verde **Collegato a LM Studio · modello: …**. Se è arancione, controlla il passo 4 e premi **Ricollega**.
5. Scrivi a Bill in basso e premi **Invio**. Accanto a ogni risposta vedi quanti secondi ci ha messo.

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
| "Nessun modello trovato" | LM Studio è chiuso o il server è spento: passo 4, poi **Ricollega**. |
| "è acceso ma non ha un modello caricato" | Nella scheda Developer scegli il modello in alto (passo 4, punto 2). |
| La prima risposta ci mette tanto | Normale: la prima volta il modello si carica nella scheda video. Le successive vanno più in fretta. |
| "ha passato tutto il tempo a ragionare" | Passo 3: spegni **Enable Thinking**. |
| Risposte lentissime (più di 20 secondi) | Chiudi altri programmi pesanti (browser con tante schede, giochi). Se non basta, il modello è troppo grande per il PC: dimmelo. |

Funziona anche con **Ollama** (porta 11434) o con il server di **llama.cpp** (porta 8080): la scena li cerca da sola. LM Studio però è l'unico che non chiede di scrivere comandi.

## Per chi lavora sul codice

- `sim/voice/voice_prompt.gd` (`VoicePrompt`, puro): istruzioni al modello dalla scheda, dalla voce (`VoiceProfile`) e dagli argomenti (`TopicBook`) al livello concesso dall'intesa; il parametro `situation` per i rami di scena; pulizia della risposta. Test: `tests/unit/test_voice_prompt.gd`.
- `world/prova_llm/llm_client.gd` (`LlmClient`): HTTP verso `127.0.0.1` con l'API stile OpenAI (`/v1/models`, `/v1/chat/completions`), prova LM Studio, Ollama, llama.cpp.
- `world/prova_llm/prova_llm.tscn` + `.gd`: la scena, costruita da codice. Non è collegata al paese e non salva niente.
- Prossimi passi se la prova va bene: la scheda 22, un interruttore nelle impostazioni, la voce dentro `DialogueSession` (la riga scelta dalla simulazione riscritta dal modello, con la riga scritta come ripiego) e il nodo "libero" delle scene scritte a mano.
