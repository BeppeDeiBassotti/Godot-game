# Leggere e cambiare le scene con Inky

Le scene scritte riga per riga (quelle di `docs/storia/scene.md`) si possono scrivere in **Ink**, un linguaggio fatto apposta per i dialoghi a scelte. Per leggerle e cambiarle c'è **Inky**, un programma gratuito di inkle (gli autori di *80 Days* e *Heaven's Vault*). Non serve saper programmare: è un editor di testo che a destra fa "giocare" la scena mentre scrivi.

La prima scena in Ink è **"Sei anni" di Bill**: `data/dialogue/ink/sei_anni.ink`.

## 1. Installare Inky (una volta sola)

1. Apri questa pagina nel browser: <https://github.com/inkle/inky/releases/latest>
2. In fondo, sotto **Assets**, clicca il file che finisce con **`windows_64.zip`** (per esempio `Inky_windows_64.zip`) e scaricalo.
3. Apri la cartella **Download**, clic destro sul file ZIP → **Estrai tutto…** → **Estrai**.
4. Nella cartella estratta fai doppio clic su **Inky.exe**.
5. Se Windows mostra una finestra blu ("Windows ha protetto il PC"), clicca **Ulteriori informazioni** e poi **Esegui comunque**: succede con i programmi che Windows non conosce ancora.
6. Comodo: clic destro su `Inky.exe` → **Mostra altre opzioni** → **Invia a** → **Desktop (crea collegamento)**.

## 2. Aprire una scena

1. Prima aggiorna la cartella del gioco: in **GitHub Desktop** premi **Fetch origin** e poi **Pull origin**.
2. In Inky: **File → Open…**, vai in `Documenti\GitHub\Godot-game-bk\data\dialogue\ink` e apri **`sei_anni.ink`**.
3. A sinistra c'è il testo, a destra la scena che si gioca: clicca le righe blu per scegliere. Per ricominciare c'è la freccia in alto a destra nel pannello di destra.

Come si legge il testo:

- `Bill: "…"` è una battuta di Bill; una riga senza nome davanti è il narratore (cosa si vede).
- `* [ … ]` è una riga che puoi dire tu. `-> sofia` vuol dire "vai al pezzo che si chiama sofia".
- `=== sofia ===` è l'inizio di un pezzo della scena.
- Le parole dopo `#` sono istruzioni per il gioco, in italiano: `#stima +30` (Bill ti stima di più), `#serve soldi >= 13` e `#spenta Ti servono 13 euro` (la riga si vede spenta finché non hai 13 euro), `#finale sofia` (la scena finisce così). In Inky non fanno niente: le usa il gioco.
- Le righe che cominciano con `//` sono note per chi scrive: il gioco le ignora.
- In alto, le righe `VAR stima = 30` ecc. sono i valori di prova: in Inky puoi cambiarli (per esempio `VAR soldi = 5`) per vedere le altre strade. Nel gioco li mette la simulazione.

## 3. Cambiare una scena

1. Cambia il testo a sinistra e prova a destra. Se sbagli qualcosa Inky lo segna in rosso.
2. **Salva**: **File → Save** (Ctrl+S).
3. **Esporta per il gioco**: **File → Export to JSON…** e salva nella stessa cartella con lo stesso nome, cambiando solo la fine in `.json` (per `sei_anni.ink` è `sei_anni.json`). Se chiede di sostituire il file, rispondi **Sì**. Il gioco legge il `.json`: senza questo passo le modifiche non entrano.
4. In **GitHub Desktop** vedrai i due file cambiati: scrivi due parole in basso a sinistra (per esempio "Bill: cambiata una battuta") e chiedi a Claude di portarli in una PR, oppure premi **Commit** e **Push origin** su un ramo tuo.

Se dimentichi l'esportazione non succede niente di grave: il controllo automatico su GitHub se ne accorge e lo dice ("il JSON non corrisponde al .ink").

## 4. Provarla nel gioco

1. Apri Godot, premi **Play**.
2. Di giorno o di sera trova **Bill** sotto la sua tettoia o alla fermata della corriera e parlagli (E). La scena parte al posto del saluto se Bill ti stima abbastanza oppure se hai trovato la lattina dietro la panca della fermata o i disegni sotto la sua tettoia.
3. **Spazio** fa andare avanti le battute, i numeri **1–3** scelgono la riga. Ogni scena si vive una volta sola per partita.
