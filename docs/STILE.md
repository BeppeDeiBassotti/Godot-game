# Guida di stile: Pianvecchio

Guida breve per chi (umano o Claude) tocca modelli, luci o interfaccia. Parte da quello che c'è già, non lo sostituisce. Il riferimento di design è la riga "Stile visivo" del `docs/GDD.md`: *palette fredde e sature, nebbia, poligoni pieni senza texture*. Come si generano i modelli sta in `docs/MODELLI.md`.

## 1. Il tono in una frase

Una valle alpina **fredda, quieta e un po' inquietante**: bella da guardare, ma con la sensazione che qualcosa non torni (Twin Peaks, non cartolina). Il colore caldo è raro e quindi *significa* qualcosa: una finestra accesa, un larice giallo, la fiamma di una stufa.

> **Stato attuale (novembre 2026):** forme e colori sono coerenti, ma l'insieme è ancora più "sereno e luminoso" che "misterioso": cielo azzurro pulito, nebbia quasi assente. Il divario con il GDD è nella luce e nella nebbia (sezione 5), non nei modelli.

## 2. Palette

- Un'**unica texture**, `assets/modelli/palette.png`, generata da `PALETTE` / `PALETTE_NATURA` in `tools/modelli/lowpoly.py`. Mai texture a parte né colori "a occhio" nei materiali: un colore nuovo si aggiunge **in fondo** alla lista (vedi `docs/MODELLI.md`).
- **Famiglie, come oggi** (dal 22/12/2026, stile alpino da cartone scelto dall'utente): pietre calde grigio-beige, tetti grigio-ardesia, legni color miele e bruno caldo, intonaci pieni (crema, rosa, ocra), scuri e fiori saturi, azzurro-acqua.
- **Regola dei caldi:** i toni saturi caldi (`giallo`, `larice`, `geranio`, `rosso_scuri`, `ottone`) stanno su **piccole superfici**: scuri, fiori, un albero, una luce. Mai su terreno; tra le grandi pareti solo gli intonaci ocra e rosa.
- **Regola dei freddi:** le grandi superfici (terreno, montagne, tetti) restano nei grigio-blu e nei verdi spenti; la strada è terra battuta beige, poco satura (`strada_*`, `sentiero_*`, dal 22/12/2026). Niente bianco puro (`bianco`) su superfici grandi: per la neve c'è `neve`.
- **Contrasto:** tetto sempre più scuro dei muri; muri più chiari del terreno circostante; legno scuro per gli infissi. Così le case si leggono anche nella nebbia.
- **Contare i colori:** un modello usa al massimo 5–6 colori della palette (le case di più, ma sono toni vicini dello stesso materiale). Se ne servono di più, di solito il modello sta facendo troppo.

## 3. Forme, proporzioni e scala

- **Facce piane, niente smussature** e niente normali "morbide": lo stile è a poligoni pieni. Gli alberi sono solidi di 8–10 facce irregolari (vedi il tiglio giallo), non sfere.
- **Poca geometria, silhouette riconoscibile:** un oggetto deve leggersi dalla sagoma a 10 metri. Si aggiunge un dettaglio (scuri, camino, gerani) solo se cambia la sagoma o il colore.
- **Scala reale in metri** (asse Y in alto, origine a terra al centro, davanti = +Z): porta 100 × 210 cm, piano terra circa 2,8 m, muri 35 cm, giocatore alto circa 1,7 m. Le proporzioni sono leggermente "tozze" (tetti spioventi grandi, muri spessi), tipiche delle baite.
- **Coerenza tra pari:** panchine, lampioni, fioriere, bidoni e casse hanno la stessa altezza ovunque (riusa i modelli in `assets/modelli/paesaggio/`, non farne varianti per scena).
- **Variazione dal seme, non dal caso:** alberi e sassi si spargono con generatori a seme fisso, così lo stesso mondo è identico a ogni avvio.

## 4. Regole contro i difetti ricorrenti

Da controllare in ogni PR visiva, in questo ordine:

1. **Z-fighting (sfarfallio):** due superfici piane alla stessa quota si contendono i pixel. Soluzione: distanziale di **almeno 2 cm** (asfalto sopra terreno, tappeto sopra pavimento, cartello sopra muro) o falle combaciare con un'unica faccia. Non usare `0.001`. Si vede camminando e guardando di sbieco da lontano.
2. **Oggetti sospesi o affondati:** ogni oggetto appoggia sul terreno o su un ripiano (raggio verso il basso, come fa `world/pineta.gd`). Controlla la base da bassa quota e dall'alto. Per gli oggetti raccoglibili l'origine è sul fondo, così la fisica non li fa affondare.
3. **Cubi volanti e pezzi staccati:** nessun pezzo di modello senza contatto con gli altri (un camino fluttuante sopra il tetto, un'anta senza cardine). Se è staccato di proposito (porta, botola) è un nodo a parte.
4. **Facce rovesciate / buchi:** da dentro una casa non si deve vedere il cielo attraverso i muri; il tetto bucato della casa della zia è l'unica eccezione voluta.
5. **Bordi seghettati e aloni sulle ombre:** non alzare `directional_shadow_max_distance` oltre 150 m; se serve più ombra, abbassa la qualità altrove.
6. **Pulizia delle collisioni:** muri, scale e rampe devono essere percorribili senza incastrarsi (prova a salire le scale e ad aprire ogni porta).

## 4b. Ogni casa ha più di un ingresso

Regola di design (utente, 30/11/2026): oltre alla porta, ogni casa abitata ha **sempre uno o due ingressi alternativi**: una finestra del piano terra che si apre e si scavalca (oggi in tutte, `world/finestra.gd`, scelta da `kit_casa.py` sul retro o sui fianchi), poi in futuro una cantina con accesso da fuori, una scala esterna verso il piano di sopra, un balcone raggiungibile. Ogni ingresso alternativo deve **farsi notare**: fa rumore (`WorldState.make_noise`, chi sente se lo ricorda) e chi guarda lo vede (percezione). Una casa nuova senza ingresso alternativo non è pronta.

## 5. Luce, nebbia e cielo

Valori oggi (dicembre 2026) in `world/test_scene.tscn` / `world/day_night.gd`: tonemap **AgX** con contrasto 1,06 e saturazione 1,12; esposizione 0,92 di giorno e 1,35 di notte (AgX schiaccia gli scuri, senza i lampioni sparirebbero); sole `day_energy` 1,35 per il meteo (sereno 1,2: colore caldo `(1.0, 0.88, 0.72)`); luce ambiente per il 30% dal cielo e per il resto da un colore grigio-freddo (`ambient_color` del meteo, sereno `(0.66, 0.68, 0.74)` a 0,38), di notte tutta dal cielo (come prima: l'utente la preferisce più calda) con saturazione 1,4, così la luce gialla di finestre e lampioni resta calda. Prima l'ambiente veniva tutto dal cielo azzurro e tingeva di blu pelle, intonaci e legno: il contrasto è **sole caldo contro ombre fredde ma tenui**. SSAO spento all'inizio (GTX 1050 Ti): chi gioca lo accende da Esc, Gameplay, "Ombre negli angoli" (`world/ombra_angoli.gd`). Nelle foto fatte in cloud il disegnatore software non sa fare l'MSAA 2x del progetto insieme alla SSAO e l'effetto non compare: per vederlo metti `msaa_3d=2` (4x) in un `override.cfg` temporaneo. Foto prima/dopo con `tools/foto/foto_resa.gd`. **Dal 22/12/2026 (stile cartoon, scelto dall'utente sulle foto):** nel giorno sereno il sole è più chiaro e meno arancio (`(1.0, 0.94, 0.82)`, energia 1,4), l'ambiente più forte e quasi bianco (`(0.8, 0.84, 0.92)` a 0,62, 25% dal cielo), il cielo più azzurro, esposizione di giorno 1,0 e saturazione di giorno 1,28. Velato, nebbia e notte hanno i valori di prima (a parte esposizione e saturazione di giorno).

**Dal 24/12/2026 (l'illuminazione non convinceva l'utente):** il sole sta basso e verso sud, dove la valle è aperta (`SUN_NOON` 52°, `SUN_SWEEP`): ombre lunghe, facciate con un lato in ombra, paese al sole circa dalle 8 alle 16. Il crepuscolo dura fino alle 19:30 circa e scalda anche le ombre (`DUSK_AMBIENT`); prima alle 18:30 era già notte piena. Notte meno nera: ambiente 0,42 e luna 0,16. Bagliore leggero (`glow`, soglia 1,1) attorno a finestre, lampadine e lampioni, che ora hanno la fiamma accesa. Dentro: una lampada per stanza, e di giorno una luce tenue dal lato delle finestre (`world/luci_stanze.gd`), perché con il solo ambiente i muri erano di un grigio unico. Foto a tutte le ore con `tools/foto/foto_luce.gd`.

**Direzione (da applicare in una PR a parte, con le foto prima/dopo):**

- **Giorno d'autunno:** luce del sole fredda e leggermente bassa; ombre lunghe; nebbia leggera ma presente (densità attorno a 0,003–0,006) che sfuma le montagne in 2–3 piani di profondità. Il cielo deve poter essere coperto e lattiginoso, non sempre azzurro.
- **Alba e tramonto:** transizione calda breve (arancio spento sul sole, ombre viola) di una o due ore di gioco, non un cambio netto.
- **Notte:** non nero. Un blu-notte scuro (`cielo_notte` della palette) tiene leggibili le sagome; il cielo e l'ambiente devono scendere insieme al sole (oggi la notte abbassa solo il sole). La luce **diegetica** fa da protagonista: vetri accesi (`world/luci_stanze.gd`), lampioni, stufe. Una finestra gialla nel blu è l'immagine del gioco.
- **Nebbia come meccanica:** nella notte e nelle albe la nebbia si addensa. Va d'accordo con il GDD (percezione ridotta dalla nebbia, "La campana"): se cambia la visibilità per l'occhio, cambia anche per gli NPC (`PerceptionRules`).
- **Mai** sparare una luce puntiforme solo "perché si veda": ogni luce ha una sorgente visibile (finestra, lampada, fuoco).
- **Costo:** niente Global Illumination né nebbia volumetrica pesante finché non si misura; per ora nebbia di profondità e `fog_aerial_perspective`.

## 6. Interfaccia

- **Poche cose, sobrie:** testo chiaro caldo su fondo scuro semitrasparente (come `dialogue_box`: testo `(0.85, 0.82, 0.74)`, evidenziazione `(1.0, 0.85, 0.45)`). Nessun bianco puro e nessun colore saturo fuori dall'evidenziazione.
- **Colori di categoria** dell'inventario (cibo verde, armi rossastre, attrezzi grigi, munizioni ocra...) restano in `ui/inventory_item_view.gd`: nuove categorie prendono un tono **spento** della stessa famiglia.
- **Niente indicatori da videogioco** dove il GDD li esclude (nessun "indicatore di sospetto": il giocatore capisce dalle reazioni). Fa eccezione, per ora, l'indicatore visto/nascosto di `ui/stealth_indicator.gd` (PR #23): va tenuto discreto e compare solo da accovacciati (scelta dell'utente, 13/12/2026). I testi sopra gli edifici e i personaggi (etichette) devono essere piccoli e svanire con la distanza (rimpiccioliti nella PR #20).
- **Testi in italiano**, brevi, tono asciutto. Il debug (F3) è uno strumento: può essere brutto.

## 7. Prima di aprire una PR visiva

Allega **foto prese in gioco** (non solo dall'editor), almeno:

- una **panoramica dalla piazza** di giorno e una **di notte**;
- un **primo piano** dell'oggetto nuovo o modificato, appoggiato nel punto dove sta;
- se tocca un interno, una foto dentro la stanza.

Lista rapida: palette rispettata (nessun colore fuori da `lowpoly.py`)? Scala giusta accanto a una porta? Niente z-fighting, sospesi, pezzi staccati? Si legge a 10 m nella nebbia? La luce notturna regge? Se una risposta è no, la PR non è pronta.
