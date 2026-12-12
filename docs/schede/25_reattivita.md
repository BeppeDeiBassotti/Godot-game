# Scheda 25: abitanti che reagiscono al mondo

Scritta il 12/12/2026 dal thread "Rendere gli abitanti reattivi al mondo". Parte da una frase dell'utente: gli abitanti **"non sono reattivi, continuano a sembrarmi stupidi"**. La scheda 24 ha sistemato la parte profonda (stato del momento, priorità, memoria lunga); questa riguarda **i primi due secondi**: cosa notano, quanto in fretta, e cosa si vede da fuori.

L'utente ha approvato tutti e sei i pezzi del piano il 12/12/2026 ("portiamo tutto").

## 1. La misura

Strumento: `tests/soak/reattivita.gd` (in CI con `tools/ci/reattivita.sh`). Sulla scena vera mette uno stimolo davanti a un abitante sveglio, in piedi e fermo, e cronometra il primo segno visibile su sei canali: testa, corpo, voce, passo, azione, nuvoletta.

Prima di questa scheda (12/12/2026, `main` alla #259):

| Stimolo | Reagiscono | Cosa si vedeva |
| --- | --- | --- |
| Un rumore forte a 4 m | 0 su 4 | niente |
| Una cosa cade a 1,5 m | 0 su 3 | niente |
| Un altro abitante gli compare davanti | 0 su 4 | niente |
| Un altro abitante cade a terra a 3 m | 0 su 4 | niente |
| Il giocatore a 3 m davanti, in piena luce | 4 su 4 | «Chi c'è?» a uno che hanno davanti agli occhi |
| Pistola in pugno a 3 m | 2 su 2 | dopo 2,3 secondi |
| Uno sparo a 10 m | 3 su 3 | tutti nello stesso fotogramma, nessuna parola |

Dopo il primo pezzo (R1):

| Stimolo | Reagiscono | Primo segno (mediana) |
| --- | --- | --- |
| Un rumore forte a 4 m | 4 su 4 | 0,4 s: si voltano, uno su due dice qualcosa |
| Una cosa cade a 1,5 m | 7 su 7 | 0,9 s (il tempo che tocchi terra): si girano a guardarla |
| Un altro abitante cade a terra a 3 m | tutti | 0,3–0,5 s: sobbalzo, si voltano, «Ehi! Tutto bene?!» |
| Pistola in pugno a 3 m | 3 su 4 | 0,7 s |
| Uno sparo a 10 m | tutti | sobbalzo sfalsato tra 0,15 e 0,4 s, poi chi deve scappare scappa |

Dopo R2–R6 (12/12/2026, sera):

| Stimolo | Reagiscono | Cosa si vede |
| --- | --- | --- |
| Un altro abitante gli arriva a 2 m | 5 su 5 | 0,3 s: alzano gli occhi (prima 0 su 4) |
| Un altro abitante cade a terra a 3 m | tutti | sobbalzo a 0,3 s, poi dopo 4–5 s due vanno a vedere: «Vado a vedere», «Oh! Sveglia!» |
| Un rumore forte a 4 m | tutti | si voltano a 0,4 s, uno si incammina a vedere |
| Il giocatore a 70 cm dalla faccia | tutti | a 1,7 s battuta («Un passo indietro, per piacere») e passo indietro |
| Arma puntata a 4 m | chi lo vede | si gela, battuta; mani alzate per chi ha paura |

## 2. Le quattro cause

1. **Vedono solo il giocatore.** `actors/npc/perception.gd` osserva solo lui. Gli abitanti non si vedono tra loro, non vedono gli oggetti, e `WorldState.noise_made` lo ascoltavano solo zombie e Lungo. Il resto arriva come ricordo (elenco di testimoni per distanza) senza che il corpo faccia niente.
2. **Manca il primo riflesso.** Si passava dal niente alla reazione grossa (terrore, fuga, ostilità). Per le cose piccole non c'era nulla, e ogni fatto aveva il suo filo scritto a mano che finiva in una scritta sopra la testa.
3. **Lenti.** `Awareness.SIGHT_RATE` era tarato quando l'ora di gioco durava un minuto vero; con l'ora a 2,5 minuti ci volevano 1,7 secondi per "vedere" uno a tre metri. I controlli della mente girano ogni 0,5–2 secondi.
4. **Poco leggibili.** Quasi tutto è testo; pochi gesti; reazioni di gruppo identiche e nello stesso istante.

## 3. Cosa fanno i giochi di riferimento

- **Tempi umani e sfalsati** (Gamedeveloper, "You had me at AAAAHHH"): una persona reagisce in 0,2–0,4 secondi; mai un gruppo nello stesso fotogramma; un tetto a quanti fanno la stessa cosa; reazione proporzionata (né tuffarsi per un fischio né ignorare un'auto); memoria del colpo preso.
- **Onde a cerchi** (Hitman 2016): un evento manda impulsi con raggio; vicino ci si butta a terra, più in là panico, più in là ancora ci si volta. Le "situazioni" danno le parti a chi partecipa (chi scappa, chi chiama, chi cerca). I lontani si aggiornano meno spesso.
- **Rumori come eventi con un raggio** (The Last of Us): niente fisica del suono, eventi logici. Il ritardo nel vedere (1–2 s) serve al gioco furtivo; cono a "buco di serratura" (largo da vicino, stretto da lontano).
- **Battute da regole** (Left 4 Dead, Elan Ruskin): vince la regola più specifica che combacia, con ripiego sulle generiche; i dialoghi si interrompono.
- **Come ti presenti** (RDR2): arma estratta, vestiti sporchi di sangue, il saluto dell'altra volta cambiano la reazione.
- **Sembrare stupidi pesa più che essere furbi** (Game AI Pro, "What is Game AI?"): ignorare una cosa evidente, sbattere nei muri. Le battute servono al giocatore per capire cosa pensa l'abitante; uno stato visibile fa sembrare voluto anche un cambio d'idea.

Fonti: gamedeveloper.com/design/you-had-me-at-aaaahhh-on-the-importance-of-reactions-in-game-ai, gamedeveloper.com/design/the-ai-of-hitman-2016-, gamedeveloper.com/design/endure-and-survive-the-ai-of-the-last-of-us, gameaipro.com/papers/what-is-game-ai.html, emshort.blog/2012/03/16/gdc-2012-talk-on-dynamic-dialogue/, wccftech.com/rockstar-explains-npc-interaction-rdr2/.

## 4. Il disegno

Una scaletta sola per ogni cosa che succede: **occhiata → si gira → sobbalza → dice una parola → (la mente decide il resto)**. Il primo gradino è del corpo ed è immediato; il resto (terrore, allarme, denuncia, andare a vedere) resta alla mente e agli aiutanti che ci sono già. Niente comanda il corpo dall'alto: il riflesso dura pochi secondi e poi la vita riprende.

Una porta sola per gli stimoli: `WorldState.noise_made(posizione, raggio, tipo)`. Uno stimolo nuovo è una chiamata lì e una riga in `Reflex.KINDS`.

Costo: zero a riposo. Il riflesso scatta solo quando arriva un evento; niente raggi, niente controlli a ogni passo.

## 5. Il piano

| PR | Cosa | Stato |
| --- | --- | --- |
| **R1** | Il primo riflesso: `Reflex` (regole) + `NpcReflex` (corpo). Rumori, spari, esplosioni, cose che cadono (`Pickup`), uno che finisce a terra. Ritardo casuale secondo l'attenzione, carattere (fegato, curiosità), assuefazione, niente coro. Sobbalzo prima della fuga. Vista ai tempi giusti. Niente «Chi c'è?» a chi è in piena vista. Misura `reattivita` in CI | fatta |
| **R2** | Si vedono tra loro: `Glance` + `NpcGlance`. Ogni mezzo secondo, e solo vicino al giocatore, alzano gli occhi su chi passa o gli arriva vicino, fanno un cenno a chi stimano, e se vedono uno a terra parte il riflesso forte | fatta (#267) |
| **R3** | Curiosità: `Investigate` + `NpcInvestigate`. Dopo un rumore che non torna **uno solo** va a vedere, si guarda intorno, dice la sua e torna; gli altri restano girati. Da uno a terra ci vanno in due. Verso gli spari non va nessuno | fatta (#267); l'allerta che dura ore (`Alertness`) resta alla scheda 20 |
| **R4** | Il modo di fare del giocatore: `Manners` + `NpcManners`. Addosso (passo indietro e battuta), in mezzo («Permesso!»), dietro a lungo (si volta e chiede), sotto la mira (si gela; chi ha paura alza le mani e arretra, chi ha fegato sfida) | fatta (#267); correre o saltare in casa: da fare |
| **R5** | Gesti nuovi nel modello: `mani_alzate`, `indicare`, `coprirsi` (uno sparo: chinati con le mani sulla testa) | fatta (#267) |
| **R6** | Il mondo: una porta che si apre o si chiude fa alzare gli occhi (`porta`); di notte si è più nervosi (un'occhiata diventa girarsi) | in parte (#267). **Pioggia**: nel gioco non esiste ancora (`Weather` ha solo sereno e nebbia), si fa quando arriva. **Cose fuori posto e porte trovate aperte**: con le stanze della scheda 20 (`WorldItems`, `Alertness`) |

Ogni PR rilancia `reattivita` e scrive i numeri nuovi nella tabella della sezione 1. Le battute di ripiego sono corte; le voci di ognuno le scrive il lavoro sui dialoghi (situazioni `riflesso_sparo`, `riflesso_rumore`, `riflesso_caduta`, `riflesso_a_terra`).

Confini con gli altri thread: coraggio, rancore e gratitudine (PR #256) sono della scheda 24 e qui si leggono soltanto (quando arriva `Personality.courage`, `NpcReflex` lo usa al posto di `Assault.courage`); le parole secondo l'umore sono della PR #258; stanze e allerta della scheda 20.
