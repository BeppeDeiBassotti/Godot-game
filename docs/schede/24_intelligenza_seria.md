# Scheda 24: un'intelligenza seria per gli abitanti

Scritta il 10/12/2026 dal thread "Rendere seria l'intelligenza degli abitanti". Parte da una prova dell'utente (09/12/2026): gli abitanti **si buggano nei percorsi**, **tremano terrorizzati ma ti parlano come se niente fosse**, **hanno poca memoria e non si comportano in modo realistico**.

I tre esempi hanno la stessa radice: i sistemi ci sono quasi tutti (routine, agenda, obiettivi, ricordi, stima, intenzioni, regista, terrore), ma **ognuno lavora per conto suo**. Il terrore lo sa il corpo che corre a casa, non il dialogo; il ricordo di un morto lo sa la stima, non la scelta di dove andare; il blocco sul percorso lo vede chi lo misura da vicino, non chi gira in tondo.

Questa scheda mette cinque regole ferree sopra a tutto (i pilastri), dice onestamente dove siamo per ognuna e dà il piano a PR. **I dialoghi nuovi in grande arrivano dopo** (decisione dell'utente: si fanno con Fable, dopo la revisione dei personaggi del thread sul carattere); qui si costruisce la struttura che quei dialoghi leggeranno, con battute di ripiego brevi.

---

## 1. I cinque pilastri

1. **Uno stato del momento che comanda tutto.** Terrorizzato, di fretta, arrabbiato, ubriaco, dolorante, scosso: è *uno* stato, letto da tutti. Dialogo, andatura, faccia, voce e scelte lo leggono dalla stessa porta. Il terrore non è un'animazione appoggiata sopra.
2. **Un cervello a priorità che si interrompe.** Pericolo > soccorso e denuncia > legge > bisogni urgenti > impegni > socialità. Una cosa più urgente interrompe davvero quella in corso, **anche il dialogo**.
3. **Movimento robusto.** Navmesh pulita, evitamento tra personaggi, e riconoscere il blocco *vero*: non solo "fermo nello stesso metro" ma anche "non si avvicina alla meta" (avanti e indietro, giri in tondo).
4. **Tanta memoria, con peso e decadimento.** I fatti grossi non si dimenticano mai del tutto: lasciano un *segno* che cala ma non sparisce, e che cambia davvero il comportamento (evita il posto, evita te, ne parla).
5. **Scene recitate.** Prove automatiche sulla scena vera del tipo "Rosa ha visto un morto, il giocatore le parla: non deve aprire il dialogo". Ogni pezzo di questa scheda aggiunge la sua scena, così il realismo non torna indietro.

### Regole dell'utente (09/12/2026)

- Un abitante **terrorizzato, o di fretta, non apre nemmeno la finestra del dialogo**: tira dritto e dice una battuta fuori dalla finestra (la scritta sopra la testa).
- **Tanta memoria**: i ricordi devono contare e durare.
- **Il gioco è punitivo** (10/12/2026): alcune regole possono "rompere" la partita, e va bene così. Se spari in piazza ti ritrovi tutto il paese contro e non c'è via d'uscita: nessuno ti parla più, tutti tornano a casa terrorizzati; se sparisci per 2–3 ore tornano a fare un giro in piazza, ma **se ricompari si ricordano di te e sono di nuovo tutti terrorizzati**. E qualcuno vorrà sicuramente affrontarti.
- Va **rivisto tutto il sistema di intelligenza degli abitanti**, perché sia realistico (10/12/2026): questa scheda è la revisione completa, non una toppa.
- Visti giocando (10/12/2026): due abitanti che si incontrano a metà di una porta e restano incastrati; abitanti che si siedono a caso, senza sedia né panchina.
- I dialoghi vanno molto arricchiti e devono dipendere da tante cose, soprattutto dalla memoria; ma prima si rivedono i personaggi (carattere, gusti, hobby, desideri) e si scrive con Fable. Qui: solo la struttura.

---

## 2. Verifica onesta: dove siamo

### Pilastro 1, stato del momento

| C'è | Rotto o mancante |
| --- | --- |
| `MoodRules` (umore generale + "umori forti" con causa e durata, in `mind.reaction_watch["status"]`, salvati) e `Terror` (spari, morti, zombie; durata secondo il carattere), dalla PR #239 | Fino a questa scheda **nessun dialogo leggeva il terrore**: `Npc.interact()` controllava solo i fatti gravi (`Offense.shuns`) e l'ostilità verso il giocatore. Rosa che trema in casa apriva la finestra e chiacchierava del tempo |
| Il corpo legge il terrore: `NpcZombieFlight` corre a casa, chiude, trema | La **mente** non sa di essere terrorizzata: la Utility AI continua a scegliere l'osteria e il corpo la scavalca. Se l'azione scelta è già in casa (il letto) il corpo non trema più e dorme tranquillo |
| `Hurry` (chi ha fretta taglia corto dopo poche battute) | La fretta si sentiva solo *dentro* il dialogo: chi correva a scuola in ritardo si fermava lo stesso ad aprire la finestra |
| `FaceRules` (faccia dall'umore e dalla reazione) | L'andatura non cambia con lo stato (il terrorizzato corre ma non è curvo, il frettoloso cammina normale); l'unico altro "umore forte" previsto (`ANGRY`) è un TODO |

### Pilastro 2, cervello a priorità

| C'è | Rotto o mancante |
| --- | --- |
| Il corpo ha una catena di aiutanti in `Npc._think()`: pistola, fuga dal terrore, soccorso, visita alla porta, reazione al giocatore, denuncia, legge, venire incontro, routine | La catena è **implicita** e il **dialogo sta in cima a tutto**: con `conversation_partner` impostato il corpo non guarda altro. Uno sparo, uno zombie, un moribondo a due metri: l'abitante resta lì a guardarti finché il giocatore non chiude |
| La finestra del dialogo si chiudeva solo se ti allontanavi più di 4 m | Niente interrompeva la conversazione dal lato dell'abitante (paura, colpo ricevuto, un bisogno che scappa) |

### Pilastro 3, movimento

| C'è | Rotto o mancante |
| --- | --- |
| `StuckTracker` (rimedi a gradi: ricalcola, torna indietro, passa attraverso, si rimette sul percorso, rinuncia e chiede aiuto), navmesh cotta all'avvio, aggiramento tra personaggi, prova lunga in CI (`paese_in_movimento`) | Il blocco si misura come "resta entro 1,2 m dal punto dove è cominciato". Chi fa **avanti e indietro di due metri**, o gira attorno a un mobile, per il tracciatore *si sta muovendo* e non scatta nessun rimedio; anche la prova lunga lo conta come movimento |
| | Il giocatore vede i blocchi, la CI no: nessun modo per l'utente di "mandare" un blocco visto giocando (posizione, meta, percorso) |

Risultato della prova lunga sulla scena vera: vedi sezione 2.1.

### Pilastro 4, memoria

| C'è | Rotto o mancante |
| --- | --- |
| `Memory` / `MemoryStore`: chi, cosa, dove, quando, peso, affidabilità, voci deformate; stima dai ricordi (`MindMemory`), perdono secondo il carattere, residuo nel rapporto di fondo quando un ricordo forte se ne va | **Durano poco.** La salienza cala di 0,02 l'ora divisa per (1 + peso/25). Un fatto neutro sparisce in **circa 2 giorni di gioco**; il ricordo più pesante possibile (un omicidio visto, peso −100) in **circa 10 giorni**, meno per chi perdona facilmente. Con una giornata di gioco = un'ora reale, dopo una serata di gioco il paese ha dimenticato un morto ammazzato |
| Il residuo resta solo nell'affetto verso una persona | **Niente memoria dei luoghi**: chi ha visto un morto alla fontana ci torna a bere il giorno dopo. Niente "segno" che resta (paura, lutto, diffidenza verso tutti) |
| I ricordi pesano su stima, compagnia, favori, visite | I ricordi nel dialogo sono pochi e generici (`MemoryText`); la compressione dei ricordi è ancora uno stub |

### Pilastro 5, scene recitate

| C'è | Rotto o mancante |
| --- | --- |
| Prove sulla scena vera: `reazioni_umane` (orto, sedia, avvisi), `giro_del_giocatore` (dialoghi a caso), `segreti_scopribili`, `legge_in_paese` | Nessuna prova del tipo "è successa una cosa forte, adesso il giocatore fa X: l'abitante deve reagire Y". È proprio quello che l'utente ha visto rompersi |

### 2.1 La prova lunga del movimento

Ultima prova lunga verde della CI su `main` (08/12, 24 ore di gioco, 16 abitanti): **330 viaggi arrivati, nessun blocco secondo la prova**, ogni impegno rispettato. Ma nello stesso giro sono scattati **69 ricalcoli del percorso** (uno ogni cinque viaggi circa), 3 passi indietro, 2 "passo attraverso", 1 rimessa sul percorso; il fermo più lungo è Gigi, 9 secondi davanti a casa di Rosa alle 7 del mattino.

Quindi: **la prova dice che va tutto bene, il giocatore vede abitanti che si incastrano**. Le ragioni probabili, da verificare in A2:

- un ricalcolo scatta dopo 1,5 secondi fermo: per chi guarda, uno su cinque si pianta un attimo e poi riparte, ed è proprio "si buggano";
- la prova misura solo il fermo nello stesso metro: oscillazioni e giri attorno a un mobile non li vede;
- nella prova **non c'è il giocatore** in mezzo ai piedi, sulle porte e sulle scale: nel gioco vero sì;
- la prova gira a 30 fotogrammi fissi; sul PC dell'utente i fotogrammi variano.

Nota: dal 08/12 la CI di `main` era rossa per un errore di caricamento di `ui/npc_card.gd` nei test (l'autoload `GameClock` usato in una funzione statica, PR #239), quindi le prove lunghe non giravano più. Sistemato in A1.

---

## 3. Il disegno

### 3.1 Lo stato del momento (pilastro 1)

Una porta sola: **`MoodRules`** è la fonte dello stato del momento. Gli umori forti (oggi `terrorizzato`) restano dove sono (`reaction_watch["status"]`, salvati); se ne aggiungono altri con la stessa forma (`arrabbiato`, `scosso` = le ore dopo il terrore, `dolorante`), più due stati *calcolati* e non salvati: **di fretta** (da `Hurry.reason`) e **ubriaco/fatto** (da `SubstanceRules`). Chi deve reagire chiede a `MoodRules`, non a `Terror` o `Hurry` uno per uno.

Chi legge lo stato:

| Chi | Cosa fa |
| --- | --- |
| **Dialogo** (`TalkGate`, fatto in questa PR) | Terrorizzato: niente finestra, battuta per causa sopra la testa; alla porta grida da dentro; a dialogo aperto taglia e se ne va. Di fretta e camminando: niente finestra, "non posso fermarmi, ho la scuola!". Fermo al suo posto con fretta: valgono le poche battute di `Hurry` |
| **Andatura** | Terrorizzato: corre curvo, si guarda indietro. Di fretta: passo svelto. Scosso: lento. Ubriaco: sbanda (c'è già per il giocatore) |
| **Faccia e voce** | `FaceRules` e i frasari ricevono lo stato come condizione (situazioni `@terrore`, `@fretta`) |
| **Scelte** | Una `Consideration` nuova "stato del momento": da terrorizzato le azioni fuori casa valgono quasi zero (la mente *sceglie* di stare a casa, il corpo non deve scavalcarla); da scosso evita le attività in compagnia per qualche ora |

### 3.1b Chi ha sparato non si dimentica (regola del gioco punitivo)

- Il terrore ha una **causa** e, quando c'è, un **colpevole**: chi ha visto o saputo chi sparava ricorda lui, non solo "gli spari" (ricordo pesante + segno di paura verso quella persona, sezione 3.4).
- Il terrore dura qualche ora (oggi 3 ore per gli spari, 5 per un morto, di più con il carattere). Passato quello, la gente esce di nuovo. **Ma rivedere il colpevole lo fa tornare subito**: chi lo vede (vista vera, `PerceptionRules`) torna terrorizzato con la causa "rivede chi ha sparato", e la voce gira ("è tornato!"): anche chi non lo vede ma lo sente dire si rinchiude.
- Con il colpevole **nessuno parla** finché il segno è forte (è già un fatto grave, `Offense.shuns`): niente finestra, una battuta e via.
- **Qualcuno lo affronta**: chi ha più fegato (`Assault.courage`, carattere) e un motivo (gli hai sparato vicino alla famiglia, è l'autorità) non scappa ma viene verso di te: l'appuntato per arrestarti (c'è già `Justice`), un testa calda con quello che ha in mano, chi ha un'arma la tira fuori (c'è già `NpcGun`). Gli altri chiamano aiuto o avvertono l'appuntato.
- Tutto passa dal segno nella memoria: niente tempi scritti a mano per "quando ti perdonano". Il segno cala piano (settimane) e non sparisce mai del tutto.

### 3.2 Il cervello a priorità (pilastro 2)

La catena di `Npc._think()` diventa esplicita: una tabella di priorità, dall'alto:

1. **Pericolo**: colpito, zombie vicino, terrore, rissa.
2. **Vita degli altri**: soccorso di un moribondo, denuncia di un morto.
3. **Legge**: arresto, inseguimento.
4. **Bisogni urgenti** (bagno, sete sotto la soglia urgente).
5. **Dialogo con il giocatore**, visite alla porta, venire incontro.
6. **Impegni e routine.**

Una voce più in alto **interrompe** quelle sotto, dialogo compreso: la finestra si chiude dal lato dell'abitante con una battuta (oggi per il terrore; poi per colpi, zombie, moribondi visti, bisogno urgente). La regola sta in una classe pura (`sim/`) che dice "chi comanda adesso"; il corpo esegue.

### 3.3 Movimento (pilastro 3)

- **Blocco = niente progresso verso la meta**, non solo "fermo": `StuckTracker` guarda anche la distanza (in pianta o lungo il percorso) dalla meta; se in N secondi non è scesa, scattano i rimedi anche per chi oscilla.
- **Diario dei blocchi in gioco**: quando scatta un rimedio grave (rinuncia, richiesta d'aiuto) il gioco scrive una riga in `user://blocchi.txt` (chi, dove, meta, cosa lo bloccava) e F3 la mostra. L'utente la può mandare; ogni blocco vero diventa una scena di `zone_raggiungibili` o di `paese_in_movimento`.
- I blocchi trovati dalla prova lunga (sezione 2.1) si sistemano uno per uno, con la prova che li rifà.
- **Porte, uno alla volta** (`DoorwayRules`, `Door.claim`): passa chi arriva per primo al vano; l'altro si fa da parte fuori dal vano e aspetta (al massimo qualche secondo), invece di piantarsi faccia a faccia a metà porta.
- **Niente seduti sul nulla**: chi voleva sedersi e non trova una sedia libera, o non ci arriva, resta in piedi (mangia e beve in piedi), invece di sedersi per terra dove si trova.

### 3.4 Memoria (pilastro 4)

Due strati, come le persone:

- **Ricordi** (quello che c'è): episodi precisi, che sbiadiscono. Durano di più: un fatto neutro circa una settimana, uno pesante qualche mese di gioco (numeri da tarare, sezione 5).
- **Segni** (nuovo, `sim/memory/` o accanto a `MemoryStore`): un fatto sopra una certa forza (un morto, uno sparo vicino, essere picchiato, un furto in casa, una grande gentilezza) lascia un segno *che non sparisce*: un valore che cala fino a un pavimento e resta. Un segno ha un **chi** (persona), un **dove** (luogo) e un **cosa** (paura, lutto, gratitudine, diffidenza). Cosa cambia:
  - **luoghi segnati**: la Utility AI pesa meno le azioni in quel posto (la fontana dove ha visto il morto) finché il segno è forte; poi ci torna, ma la faccia cambia passando;
  - **persone segnate**: la stima ha già il residuo; il segno aggiunge la paura (si scansa, attraversa la piazza per non incrociarti);
  - **ne parla**: i segni entrano nei fatti di conversazione (`TalkFact`) e nelle chiacchiere tra abitanti, per mesi ("da quando c'è stato quel morto non esco più la sera"). Le battute vere le scrive il lavoro sui dialoghi con Fable; qui solo i fatti e un ripiego.
- La memoria salvata cresce: i ricordi vecchi poco pesanti si **comprimono** (dieci "mi ha salutato" diventano "ci salutiamo sempre"), lo stub che c'è già.

### 3.5 Scene recitate (pilastro 5)

`tests/soak/scene_recitate.gd`, in CI con `tools/ci/scene_recitate.sh`. Oggi quattro scene (Rosa calma parla; terrorizzata non apre il dialogo e dice la sua battuta; passato il terrore parla; il terrore a dialogo aperto lo chiude). Ogni PR di questa scheda aggiunge le sue, per esempio: "spari in piazza, poi parli con Rosa: deve rifiutare"; "Chiara corre a scuola: non si ferma"; "uno zombie arriva mentre parli con Ernesto: lui scappa"; "Giulia ha visto un morto alla fontana: per giorni non ci va"; "dopo un mese di gioco Ernesto si ricorda ancora del morto".

---

## 4. Piano a PR

| PR | Cosa | Dipende da |
| --- | --- | --- |
| **A1** (questa) | Scheda; `TalkGate`: terrorizzato e frettoloso non aprono il dialogo, battuta sopra la testa, porta, interruzione a dialogo aperto; prova `scene_recitate` in CI | niente |
| **A2** | Movimento: blocco come "niente progresso verso la meta", diario dei blocchi in gioco e in F3, porte uno alla volta, niente seduti sul nulla | niente (in parallelo ad A3) |
| **A3a** | Chi ha sparato non si dimentica: colpevole del terrore, segno di paura verso di lui, rivederlo riporta il terrore, la voce "è tornato", chi ha fegato lo affronta | A1 (in parallelo ad A5: il segno nasce qui in forma semplice e A5 lo generalizza) |
| **A3** (fatto in buona parte: la mente terrorizzata sceglie da sé di restare a casa, chi è in ritardo corre; `MoodRules.state` con scosso e arrabbiato, andatura, da scosso niente compagnia; restano ubriaco e fretta dentro `state`) | Lo stato del momento in `MoodRules` per tutti: stati `scosso`, `arrabbiato`, fretta e ubriaco calcolati; andatura; la mente che sceglie da terrorizzata (`Consideration`) | A1 |
| **A4** (primo passo fatto: terrore, soccorso, denuncia e finire a terra chiudono il dialogo con una battuta) | Priorità esplicite nel corpo e interruzioni: colpito, zombie, moribondo visto, bisogno urgente chiudono il dialogo con una battuta | A3 |
| **A5** | Memoria lunga: durate nuove, i **segni** (persona, luogo, cosa), salvataggio, F3. **Primo passo fatto**: ricordi saputi per settimane anche sbiaditi, segni che non si dimenticano mai (peso ≥ 65), tetto di ricordi, F3; restano i segni di luogo | niente (in parallelo) |
| **A6** | Luoghi e persone segnati che cambiano le scelte; i segni nei fatti di conversazione (ripieghi brevi). Primo passo fatto: i luoghi di paura (`MindMemory.place_factor`) | A5 |
| **A7** (primo passo fatto: `Memory.times` e abitudini) | Compressione dei ricordi vecchi | A5 |

Ogni PR aggiorna `CHANGELOG.md`, la pagina in `docs/sistemi/` e aggiunge le sue scene recitate. Le battute vere per ogni abitante nelle situazioni nuove (`tira_dritto_*`, `porta_terrore`, `scappa_dal_dialogo` e quelle delle PR dopo) le scrive il lavoro sui dialoghi, dopo la revisione dei personaggi.

---

## 5. Domande aperte (non bloccanti: si procede con la proposta)

1. **Quanto dura un ricordo?** Proposta: un fatto qualunque una settimana di gioco, uno pesante (furto, insulto grave) un mese, i segni per sempre con un pavimento.
2. **La fretta**: chi cammina verso un impegno importante non si ferma mai, o si ferma se ti stima molto? Proposta: non si ferma, ma a chi stima molto dice "passa dopo, all'osteria".
3. **Chi ha un segno di paura verso il giocatore** (gli hai sparato vicino) quanto ci mette a tornare a parlarti normalmente? Proposta: legato al segno, settimane; nel frattempo risponde breve e guarda altrove.
