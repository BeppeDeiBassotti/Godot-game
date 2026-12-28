# Scheda 17 — Le ordinanze del sindaco

Richiesta dell'utente (04/12/2026, sessione locale), per chiudere la 0.7:

> Le ordinanze del sindaco mi piacciono, sì. A funghi si può andare sempre, ma per raccogliere funghi bisogna prima fare il patentino nel comune, nel municipio, bisogna dare 30 euro. Poi vorrei aggiungere che si può orinare in giro per strada, e quindi anche contro l'ordinanza. Ovviamente anche portare armi. Il carabiniere comunque ha un'arma e la usa se necessario.

Decisioni prese in questa scheda (non chieste all'utente perché non sono scelte vere): il patentino vale un anno di gioco; le multe; il raggio dell'abitato; quando l'appuntato tira fuori la pistola e quando spara.

## 1. Cos'è un'ordinanza

Una regola del Comune firmata dal sindaco ("Il Sindaco, Cav. Aldo Ferraris"). Non vieta niente al giocatore (niente è vietato, conseguenze proporzionate): dice solo che cosa l'appuntato **multa** se lo sa. Per il paese le cose che vieta sono piccole (stramberie), quindi nessuno toglie la parola per un'ordinanza.

- Il dato è un `OrdinanceDefinition` (`sim/law/ordinance_definition.gd`, `Resource`) in `data/ordinanze/<id>.tres`, generato da `tools/build_ordinances.gd`: `id`, `title` (il titolo sul manifesto), `text` (il testo del manifesto, in burocratese del sindaco), `verb` (il verbo del ricordo di chi la viola), `fine` (euro), `area` (`&"abitato"` o `&"ovunque"`), `since_day` (da quando vale; 0 = da sempre).
- Lo stato vivo è un `OrdinanceBook` (`sim/law/ordinance_book.gd`) in `WorldState.ordinances`: le ordinanze in vigore (le affigge `WorldOrdinances.post_all()` all'avvio, dai dati) e il **registro dei patentini** (chi, fino a che ora). Il registro si salva nella sezione `ordinanze` (ordine 56); le ordinanze in vigore no, le dicono i dati.
- Le regole pure stanno in `Ordinances` (`sim/law/ordinances.gd`): l'abitato, chi viola cosa, il peso del ricordo per chi vede, le battute di ripiego. Il collegamento con il paese vivo è `WorldOrdinances` (`autoload/world_ordinances.gd`, aiutante di `WorldState`).
- `Justice` multa i fatti delle ordinanze come le bravate: `open_facts()`, `case_for()` e `next_culprit()` ricevono le multe di `OrdinanceBook.fines(giorno)` (verbo → euro). Una multa d'ordinanza non porta in cella chi paga; chi non ha i soldi ci va come per le altre multe. Quando multa, l'appuntato dice anche quale ordinanza (il giocatore la impara: `ordinanza_<id>` nel taccuino).

**Dove si leggono**: il sindaco ne parla nel suo argomento "Ci sono regole, qui in paese?" (`a_ordinanze` in `data/dialogue/argomenti/aldo.tres`), che insegna le tre ordinanze; da lì finiscono nel taccuino (J). La **bacheca 3D** davanti al municipio con i manifesti è da fare: va aggiunta in `tools/modelli/genera_paese.py`, che serve Python (in una sessione cloud).

**L'abitato** è il cerchio di `Ordinances.VILLAGE_RADIUS` (50 m) attorno alla fontana: dentro ci sono le case, il municipio, la caserma, la chiesa, l'osteria e la fermata della corriera; fuori la baita del margaro, il bosco, la miniera, la cascina e la zona degli zombie.

## 2. Le tre ordinanze di partenza

| Id | Manifesto | Chi la viola | Verbo | Multa | Grado per il paese |
| --- | --- | --- | --- | --- | --- |
| `patentino_funghi` | "Raccolta dei funghi epigei: obbligo di patentino comunale" | chi raccoglie un fungo (oggetto col tag `fungo`) senza un patentino valido, ovunque | `foraged_unlicensed` | 40 € | stramberia ("uno che va a funghi senza patentino") |
| `divieto_orinare` | "Divieto di minzione sulla pubblica via" | chi fa pipì all'aperto nell'abitato | `peed_in_public` | 20 € | stramberia ("uno che la fa per strada") |
| `divieto_armi` | "Divieto di circolare armati nel centro abitato" | chi gira nell'abitato con un'arma vera (bianca o da fuoco) **in mano**, o con un'arma da fuoco alla cintura | `armed_in_village` | 50 € | nessuno: lo sa solo l'appuntato |

Il coltello in tasca o alla cintura (quello del margaro) e gli attrezzi non contano. L'appuntato non viola le ordinanze: la pistola di servizio è sua (sezione 5).

### Chi se ne accorge

- **Funghi**: chi vede raccogliere un fungo senza patentino se lo ricorda (il giocatore lo vede chi l'ha notato con `Awareness`; un abitante, chi è sveglio a meno di 12 m). Lo racconta poco, ma l'appuntato lo sa se lo vede lui o se la voce gli arriva credibile.
- **Pipì**: chi la vede nell'abitato ci resta male (reazione di rabbia per i morali, di stupore per gli altri), uno dei testimoni lo dice ad alta voce ("Ma che schifo! Davanti a tutti!") e tutti se lo ricordano; il ricordo pesa di più a chi è morale (`Ordinances.witness_weight`). Vale per il giocatore e per gli abitanti.
- **Armi**: il ricordo `armed_in_village` lo fa nascere solo l'appuntato quando vede qualcuno armato nell'abitato (una volta al giorno per persona, `WorldOrdinances.check`). Agli altri resta il ricordo che c'era già (`came_armed`, `ArmedRules`), che non è una violazione d'ordinanza.

## 3. Il patentino per i funghi

- Si fa **in municipio, dal sindaco**, quando è lì: nel dialogo compare la riga "Il patentino per i funghi (30 €)" (`PermitTalk`, `DialogueOption.Kind.PERMIT`). Il sindaco incassa i 30 € (`Money.pay()`), scrive il nome nel registro (`OrdinanceBook.permits`, valido `Ordinances.PERMIT_DAYS` = 360 giorni) e consegna l'oggetto `patentino_funghi` (tag `ricordo`, `carta`). Senza soldi: "Trenta euro, né uno di più né uno di meno." Chi ce l'ha già non paga due volte.
- Conta il **registro**, non il pezzo di carta: chi perde il patentino resta in regola.
- Il modello del patentino oggi usa quello della lettera (`assets/oggetti/patentino_funghi.tscn` scritto a mano sul modello di `genera_oggetti.py`; la riga in `RICORDI` del generatore c'è già, alla prossima rigenerazione con Python torna tutto uguale).
- Gli abitanti oggi non vanno a funghi: quando lo faranno, passeranno dalla stessa regola (`WorldOrdinances.picked` vale per chiunque).

## 4. Fare pipì all'aperto

- Il giocatore: tasto **U** (nell'elenco dei tasti di F10). Funziona solo all'aperto e se il bisogno `bagno` è sceso di almeno `Ordinances.PEE_MIN` (15): lo svuota come il gabinetto (`NeedRules.relieve_outdoors`), ma ci vogliono `PEE_SECONDS` (6 s) e intanto non ci si muove (`Character.relieve_outdoors`, animazione `orinare`). Avvisi: "Ti liberi contro un muro." in paese, "Ti liberi dietro un albero." fuori, "Qui dentro no: c'è il gabinetto.", "Non ti scappa.". Fuori dall'abitato non è niente; dentro è contro l'ordinanza.
- Gli abitanti: un'azione con animazione `orinare` (per esempio `pipi_fuori`, già nota ad `ActionTalk`): quando il corpo comincia l'attività, `Npc` chiama `WorldOrdinances.peed()` come per il giocatore. **Oggi nessun abitante ce l'ha**: data a Tóni, cambiava l'equilibrio della prova di tre settimane del paese (`test_village_social.gd`), e lui sta comunque fuori dall'abitato. Sarà di Bill (sezione 6).
- Suono `pipi`: da fare con `tools/audio/genera_suoni.py` (serve Python).

## 5. L'appuntato armato (O3)

L'appuntato ha la **pistola di servizio** (`pistola`, l'arma che esiste già) in tasca dalla partenza (`tools/build_npcs.gd`). La tira fuori solo quando serve.

La usa **solo se necessario**. Le regole pure stanno in `LawForce` (`sim/law/law_force.gd`), il corpo in `actors/npc/npc_gun.gd` (`NpcGun`, chiamato da `npc.gd` prima delle altre faccende):

1. **Chi è un pericolo** (`LawForce.level`), tra quelli che vede (il giocatore con `Awareness`, gli abitanti a vista libera; da 3 m comunque):
   - chi ha in mano un'arma da fuoco: livello **WARN**. Tira fuori la pistola, la punta e grida "Fermo! Getti l'arma!" (`legge_fermo_o_sparo`), ma **non spara**;
   - chi ha appena fatto violenza (ha colpito una persona, o ha sparato nell'abitato, da meno di `RECENT_VIOLENCE_HOURS` = 0,1 h, 15 s reali) e ha ancora un'arma in mano (bianca o da fuoco): livello **SHOOT**;
   - un coltello in mano e basta, o i pugni: niente pistola, bastano la multa o la cella.
   La violenza recente la legge `LawForce.hours_since_violence` dalla memoria dell'appuntato (quello che ha visto, saputo o sentito gridare; sparare nel bosco, a caccia o agli zombie, non conta). Dal 13/12/2026 non c'è più il registro globale in `WorldLaw`.
2. **Prima avverte, poi spara**: aspetta `WARN_SECONDS` (2,5 s) dopo l'avvertimento; poi un colpo ogni `SHOT_EVERY` (0,9 s), al petto, con una dispersione che cresce con la distanza (`LawForce.spread`, da 1,5° a 6°), fino a `MAX_RANGE` (30 m). Se è più lontano di 8 m si avvicina. I colpi passano da `take_hit()` e lo sparo da `WorldState.report_shot()`, come quelli del giocatore. I colpi non gli mancano (in caserma ce ne sono).
3. **Smette** appena il pericolo finisce: l'arma non è più in mano, il bersaglio è a terra o non lo vede più. Dice "Così va meglio." (`legge_arma_giu`) e rimette via la pistola.
4. **Il paese**: mentre punta qualcuno, `WorldLaw.force_target` dice che i suoi colpi contro di lui sono in servizio (`is_lawful`). Allora `WorldCombat` non fa scattare le reazioni di un'aggressione: chi vede si spaventa (`ALARM`) e ricorda `officer_fired` ("{s} ha sparato a {o}", peso 0, fuori da `Offense.GRADES` e da `MindMemory.JUDGED`: non toglie stima). Gli spari si sentono come sempre (`Gunfire`, chi ha solo sentito ricorda "qualcuno ha sparato").

Se ammazza qualcuno non va in cella (non c'è nessuno sopra di lui): il paese lo ricorda e ci sta male per il morto.

## 6. Bill (S3 della scheda 16)

L'utente ha scelto il nome: **Bill**. Il resto come nella scheda 16, sezione 3. Con le ordinanze fa pipì per strada (l'azione con `orinare`) e si prende le multe che non paga. Aggiungere un abitante tocca anche `tools/modelli/genera_paese.py` (il suo riparo), quindi va fatto dove c'è Python.

## 7. Pezzi e ordine

| Sigla | Cosa | Stato |
| --- | --- | --- |
| O1 | Ordinanze in `sim/law/`, multe, patentino dal sindaco, divieto di armi, argomento del sindaco e taccuino | fatto (04/12/2026) |
| O2 | Pipì all'aperto: giocatore (U), animazione, abitanti pronti | fatto; suono e Bill con la PR #168 (05/12/2026) |
| O3 | Appuntato con la pistola (`LawForce`, `NpcGun`) | fatto (04/12/2026) |
| O4 | Bill; bacheca 3D davanti al municipio (`world/bacheca_ordinanze.gd`, con E si leggono le ordinanze in vigore) | fatto (05/12/2026, PR #168) |
| poi | Ordinanze a tempo scelte dal regista ("festa del paese", "coprifuoco"), rispettate secondo il carattere; sequestro delle armi (scheda 16, S5) | dopo |
