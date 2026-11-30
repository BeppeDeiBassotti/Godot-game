# Scheda 10: facce, reazioni e carattere

Scritta il 30/11/2026 dal thread "Rendere leggibili facce e carattere degli NPC". Riguarda due richieste dell'utente: **facce espressive e nuvoletta di reazione, compresa la faccia che tradisce chi mente**, e **un carattere più ricco** (tratti, gusti, valori, hobby scelti dal carattere, cambiamento lento). Gli altri gradini della vita degli NPC (obiettivi, ricordi, intenzioni, regista) sono nelle schede 5–9.

Il GDD dice "mostrare, non misurare": niente barre a schermo. Facce e nuvoletta sono proprio questo: il giocatore capisce come la prende un abitante guardandolo, non leggendo un numero.

---

## 1. Cosa si vede giocando

- Ernesto ha sempre la fronte un po' aggrottata, anche quando sta bene; Rosa sorride quasi sempre. Chi è giù di morale ha la bocca in giù, chi è arrabbiato le sopracciglia a V.
- Giulia, curiosa, ti segue con gli occhi mentre passi. Chi non si fida di te ti guarda di sbieco e distoglie lo sguardo.
- Dopo ogni battuta del dialogo, sopra la testa compare per un attimo la reazione: un cuore se gli hai fatto piacere, un fulmine se l'hai offeso, un punto esclamativo se l'hai allarmato, un punto di domanda se non capisce, una freccia in su o in giù per la fiducia.
- Chiedi a Rosa della posta. Lei ti mente: la nuvoletta mostra un sorriso tranquillo, ma per un istante la faccia si irrigidisce (sopracciglia su, bocca tesa). Chi guarda attento se ne accorge; la nuvoletta no.
- Ernesto è orgoglioso: se lo offendi la nuvoletta resta vuota (fa finta di niente), ma un lampo di rabbia gli passa sul viso.
- Racconti tre bugie a don Livio nel giro di una settimana: piano piano si fida meno di tutti, non solo di te. In F3: "cambiato: fiducia 61 (era 65)".
- Ottavio, generoso, ti fa un favore anche se vi conoscete poco; Ernesto, riservato, non ti dice che ha lasciato perdere la legna.
- Nel tempo libero ognuno fa quello che gli somiglia: Ernesto intaglia e legge, Rosa chiacchiera in piazza, don Livio prega e scrive lettere, Giulia fotografa e passeggia nel bosco, Ottavio passeggia nel bosco.

---

## 2. Il carattere (C1, questa PR)

Oggi il carattere sono cinque assi 0–100 (socievolezza, fiducia, curiosità, impulsività, moralità). Si aggiunge, sempre nella `Personality` (`sim/personality.gd`, i dati in `data/npcs/*.tres`, scritti da `tools/build_npcs.gd` con `character(...)`):

| Cosa | Forma | Esempio |
| --- | --- | --- |
| **Tratti** | `traits`: id da `CharacterTraits.TRAITS` | Ernesto: burbero, leale, orgoglioso, riservato |
| **Valori** | `values`: id da `CharacterTraits.VALUES` → 0..100 (50 = indifferente) | Giulia: verità 90, famiglia 70, fede 20 |
| **Gusti** | `likes` / `dislikes`: id di azioni, luoghi, animazioni, postazioni | Rosa: le piace l'osteria, non sopporta il bosco |

Le regole stanno tutte in `CharacterTraits` (`sim/character/character_traits.gd`). Ogni tratto fa qualcosa di preciso, e chi non ha il tratto non cambia (neutro):

| Tratto | Effetto | Dove |
| --- | --- | --- |
| riservato, taciturno | non racconta i suoi guai a chi non è in confidenza (prima era "socievolezza sotto 40", che resta il ripiego per chi non ha tratti) | `GoalTalk.is_reserved()` |
| orgoglioso | i torti passano più piano; nasconde quando è ferito (nuvoletta vuota, faccia che tradisce) | `MindMemory.forgiveness()`, reazioni |
| gentile | perdona prima | `MindMemory.forgiveness()` |
| generoso | aiuta anche chi stima poco; dice sì ai favori con meno confidenza | `SocialIntentions` (HELP), `GoalTalk` (favori) |
| caloroso / burbero | le chiacchiere lo scaldano molto / poco; sorriso / fronte aggrottata di base | `PlayerTalk.gain_affection()`, faccia |
| pettegolo / taciturno | racconta più / meno voci | `RumorExchange.tell()` |
| calcolatore, ambiguo | mostra la reazione che gli conviene, non quella che prova | reazioni |
| leale | quello che fanno a un amico, torti e favori, gli pesa come fatto a lui | `MindMemory._worth()` |
| idealista | bugie, promesse mancate e maldicenze pesano di più | `MindMemory._worth()` |
| brillante | crede meno alle voci che gli racconti | `DialogueSession.hear_rumor()` |
| ansioso, stralunato, inquieto | faccia e sguardo (sopracciglia alzate, occhi che vagano) | faccia |

**Valori:** pesano sui ricordi (un furto pesa di più a chi tiene ai soldi, una bugia a chi tiene alla verità: `CharacterTraits.VALUE_OF_VERB`) e sulle attività (la fede sulla messa e la preghiera, il lavoro su quello che dà scopo, la comunità su quello che dà compagnia).

**Gusti:** un'attività che gli piace vale il 20% in più quando sceglie cosa fare, una che non sopporta il 20% in meno. Gli impegni dell'agenda non cambiano (il richiamo dell'impegno non passa dai gusti).

**Il carattere cambia piano** (`CharacterDrift`, `sim/character/character_drift.gd`, in `mind.drift`): una volta al giorno guarda le cose fatte a lui e viste coi suoi occhi nelle ultime 24 ore. Tradimenti (bugie, promesse mancate, furti, buche) tolgono fiducia; gentilezze (aiuto, conforto, visite, compagnia) danno fiducia e socievolezza; affronti alzano l'impulsività; giornate nere lo chiudono, giornate buone lo aprono un po'. Al massimo un punto al giorno per asse e quindici in tutto dal carattere di partenza. Non torna indietro da solo. Le voci sentite e i torti fatti ad altri non cambiano il carattere.

Due avvertenze. **Salvataggio:** `Personality.to_dict()` e `CharacterDrift.to_dict()` ci sono, ma `NpcMind` non ha ancora un salvataggio: quando arriva (scheda 4) la mente deve salvare la sua `Personality` viva e `drift`, non ricaricarle dalla scheda in `data/`. **Riservato senza tratti:** per un NPC senza tratti scritti "riservato" viene ancora dalla socievolezza, che la deriva può spostare: un NPC nuovo deve avere i suoi tratti, oppure può diventare riservato (o smettere di esserlo) col tempo.

In F3 (scheda completa): "carattere: …" e, se si è mosso, "cambiato: fiducia 27 (era 30) [g4: fiducia -0.6 (tradimenti)]".

---

## 3. La reazione e la nuvoletta (F1)

Una **reazione** (`Reaction`, `sim/character/`) è quello che un abitante prova dopo un'interazione: tipo (`LIKE` cuore, `ANGER` fulmine, `ALARM` !, `PUZZLED` ?, `TRUST_UP` / `TRUST_DOWN` frecce, `NONE`), cosa **prova** e cosa **mostra**, e l'ora. La tiene la mente (`mind.reaction`); il corpo la legge e la disegna.

- **Da dove viene:** il dialogo fotografa il rapporto col giocatore prima e dopo ogni scelta (affetto, fiducia, sospetto) e da quanto è cambiato ricava la reazione provata; una bugia appena detta è un allarme provato. Fuori dal dialogo: un furto visto, un'ostilità che sale.
- **Cosa mostra:** di solito quello che prova. Chi maschera (calcolatore, ambiguo, o moralità e impulsività basse) mostra la reazione di comodo: un cuore o niente al posto dell'allarme. L'orgoglioso, ferito, mostra niente.
- **La nuvoletta** sostituisce la faccina dell'umore: compare per qualche secondo dopo la reazione e poi sparisce. L'umore si legge dalla faccia, non più dalla nuvoletta. Durante il dialogo resta visibile (oggi si nasconde).

## 4. La faccia (F2)

Un viso low-poly costruito da codice sulla testa dell'omino (`actors/character/character_face.gd`, solo per gli NPC): occhi con pupille, sopracciglia, bocca a tre pezzi. Nessun file generato da toccare.

- **Regole pure** (`FaceRules`, `sim/character/`): dall'umore, dal carattere (tratti e assi), dall'ostilità verso il giocatore e dalla reazione in corso ricava un'**espressione**: alzata e piega delle sopracciglia, curva e apertura della bocca, palpebre. E lo **stile dello sguardo**: chi è curioso segue il giocatore con gli occhi, chi non si fida guarda di lato, chi è giù guarda in basso, chi è stralunato fa vagare gli occhi.
- **La micro-espressione:** quando quello che mostra è diverso da quello che prova, la faccia per circa un terzo di secondo fa l'espressione vera, poi si ricompone in quella mostrata. Dura poco: la vede chi guarda.
- **Il corpo** (`CharacterFace`) segue l'espressione con una piccola dissolvenza e muove le pupille verso il punto da guardare. Non decide niente.

## 5. Gli hobby (C2)

Un catalogo di passatempi in `data/hobbies/*.tres` (`HobbyDefinition`: l'attività, dove si fa, e a quale carattere piace: assi, tratti, valori). Alla nascita della mente ognuno sceglie i due passatempi che gli somigliano di più (`HobbyChooser`, regola pura e deterministica) e li aggiunge alle sue attività, solo nel tempo libero (mai sopra un impegno). Usano animazioni e luoghi che ci sono già (leggere, scrivere, intagliare, fotografare, pregare, guardarsi intorno, seduto in piazza; niente carte, per non occupare il tavolo del giovedì) e i gusti li rendono più o meno attraenti. In F3: "hobby: …".

---

## 6. Le PR

| Sigla | Cosa | Si vede giocando |
| --- | --- | --- |
| **C1** | tratti, valori, gusti, deriva lenta, riservato dal tratto, F3; questa scheda | in F3 il carattere; Ottavio fa favori con meno confidenza, Ernesto si lega al dito più a lungo |
| **F1** | reazioni e nuvoletta (al posto della faccina dell'umore), maschere | dopo ogni battuta la nuvoletta; chi mente mostra un sorriso |
| **F2** | facce e sguardi, micro-espressione | Ernesto aggrottato, Rosa sorridente, Giulia ti segue con gli occhi; la faccia tradisce chi mente |
| **C2** | hobby scelti dal carattere | nel tempo libero ognuno fa la sua cosa |

---

## 7. Domande per l'utente (non bloccanti: si procede con la proposta)

1. **Tratti dei cinque:** Ernesto burbero, leale, orgoglioso, riservato; Rosa calorosa, pettegola, calcolatrice; don Livio gentile, ansioso, ambiguo; Giulia brillante, inquieta, idealista; Ottavio taciturno, stralunato, generoso (dal GDD, più "riservato" per Ernesto e "generoso" per Ottavio). Vanno bene?
2. **Quanto cambia il carattere:** proposta al massimo un punto al giorno e quindici in tutto, senza ritorno. Più veloce?
3. **La nuvoletta dell'umore sparisce** e resta quella delle reazioni, per pochi secondi. Oppure tenerla sempre visibile?
4. **Micro-espressione:** proposta un terzo di secondo. Più lunga per renderla più facile da cogliere?
5. **Hobby nuovi** che chiedono posti nuovi (pescare al torrente, camminare fino al belvedere): vanno fatti con nuovi luoghi e animazioni, o per ora solo quelli che ci sono?
