# La legge: l'appuntato, le multe e la cella

Scheda di progetto: [`docs/schede/15_legge.md`](../schede/15_legge.md). Passo N8 della 0.7.

## Chi fa rispettare la legge

L'appuntato **Salvatore Cuccurullo** (`data/npcs/cuccurullo.tres`, da `tools/build_npcs.gd`), sopra la caserma (`casa_cuccurullo`). È l'autorità perché lavora in caserma (`workplaces = {caserma: appuntato}`): `Justice.officer()` sceglie il primo vivo che lavora lì. Il sindaco riceve le denunce dei morti quando l'appuntato non c'è (`LawRules.authority()`), ma non arresta nessuno. Morto l'appuntato, nessuno multa e nessuno arresta.

## Cosa sa

Solo quello che sa la sua mente, come ogni abitante: i ricordi visti o sentiti dire (voci, denunce, chi corre a dirgli di un morto). Per muoversi un fatto deve essere **credibile**: visto, o sentito con affidabilità da `Justice.MIN_RELIABILITY` (0,55) in su. I **sospetti** non contano (`Justice.SUSPICIONS`: `missing_item`, "in giro c'era lui quando è sparita la roba"). Nemmeno la **legittima difesa** (`Justice.self_defense()`): minacciare o picchiare chi ti aveva attaccato per primo, al massimo un'ora prima (`SELF_DEFENSE_HOURS`), non è un fatto da cella; mandarlo a terra o ammazzarlo sì. Chi ha cominciato si vede da `Memory.started()`, la prima volta del fatto (`MemoryStore.add()` tiene l'ora dell'ultima in `game_time` e la prima in `first_time`).

## Il caso (`sim/law/justice.gd`, `Justice`)

`Justice.case_for(mente, colpevole, dopo, età)` mette insieme i fatti ancora da pagare:

| Fatti | Sanzione |
| --- | --- |
| stramberie (`Offense` grado ODD) | niente (c'è `ExplainTalk`) |
| bravate (NUISANCE) | multa di 10 € l'una |
| furti (THEFT) | multa di 25 € l'uno |
| bestie ferite, esplosioni / bestie ammazzate | multa di 40 / 80 € |
| minacce, botte, a terra, quasi ammazzato, ammazzato **una persona** | cella: 3, 6, 10, 24, 72 ore (`ARREST_HOURS`) |
| ricatto su un segreto (`blackmailed`, da `SecretTalk`) | cella: 12 ore |

Il giocatore può **denunciare** un segreto che è un reato con "Quello che so…" (`SecretTalk.denounce()`, vedi `docs/sistemi/segreti.md`): con la prova il fatto è credibile di sicuro.
| evasione (`escaped_cell`) | 6 ore in più |
| visto forzare le sbarre della finestrella (`tampered_bars`) / sbarre divelte (`broke_bars`) | 2 / 4 ore |
| segreti che sono reati (scheda 18): grappa di nascosto, droga, bigamia, posta aperta, truffa, soldi presi dalla cassa, mestiere senza titolo | multa di 20–200 € (`VERB_FINES`) |
| fabbricare droga, sostituzione di persona, spaccio, pirata della strada | cella: 24, 12, 12, 48 ore (l'ultimo senza cauzione) |
| figli e parenti nascosti, gioco, tradimenti | niente: il paese giudica, la legge no (`NOT_A_CRIME`) |

La multa di un fatto la dice `Justice.fine_for(verbo, ordinanze)`.

**Senza prove niente cella** (regola dell'utente del 15/12/2026). Un fatto da cella che l'appuntato sa solo per sentito dire (la parola della vittima, una voce) non basta: lo ferma, gli contesta il fatto e lo lascia rispondere come sempre, ma alla fine c'è una **diffida** (`legge_diffida`, nel registro `diffida`; i fatti si chiudono come dopo una multa). In cella ci va solo se c'è una prova (`Justice.proves`: l'ha visto o capito lui), se confessa ("È vero, appuntato") o se è stato colto a mentire. Fanno eccezione i fatti così gravi che basta il sospetto (`Justice.GRAVE_ON_SUSPICION`: un morto, uno quasi ammazzato, spari in paese, un investito). `Justice.case_for` dice `proven`, `WorldLaw.confront(colpevole, confessato)` decide.

**L'ultima parola** (regola dell'utente del 24/12/2026). Quando l'appuntato sta per portarti in cella e non c'è più niente da dire, il colloquio non si chiude da solo: dice "con le buone o con le cattive?" (`legge_ultimatum`; `legge_ultimatum_multa` per chi non ha i soldi della multa) e restano solo tre righe (`LawTalk.STEP_FINAL`):
- *Lasciati arrestare*: si procede con l'esito che il colloquio aveva già (`hearing["verdict"]`: ammesso, non creduto, colto a mentire).
- *Tenta la fuga* (o Esc): `REFUSED`, qualche secondo di vantaggio (`NpcLaw.HEAD_START`) e poi ti corre dietro.
- *Resisti con la forza*: `RESISTED`, gli dai un pugno vero (`NpcLaw._struck_by`, passa da `take_hit`: chi vede lo ricorda, e la pena cresce) e lui barcolla per `FORCE_STAGGER` secondi. Lì scappi o continui a menare: se lo mandi a terra sei libero, per ora.

Ci arriva ogni strada che finisce in cella: ammettere, una difesa che non regge, una bugia, una minaccia fallita, "io con lei non vengo". Chi ha già mentito ci arriva subito. Lo decide `LawTalk.will_arrest`, con le stesse regole di `WorldLaw.confront`: se finirebbe in diffida o in una multa che puoi pagare, l'ultima parola non c'è; in cella nemmeno. Chi scappa o resiste e viene ripreso va in cella senza un altro colloquio per strada (lo si fa in cella).

**Prepotenza o minaccia** (15/12/2026, "questo non è una vera minaccia"): "(Minaccia) Parla, o finisce male" detto a mani vuote è una prepotenza (`intimidated`, grado NUISANCE: al massimo una multa); con una lama o un'arma da fuoco in mano che l'altro vede è una minaccia vera (`threatened`, cella). Vedi `PressTalk.armed_threat`. La riga "(Minaccia sul serio) Ti ammazzo" di "Cambia registro…" (`PhraseActs.DEATH_THREAT`) è una minaccia vera anche a mani vuote.

Se la vittima è un bambino le ore raddoppiano e la **cauzione** non c'è; non c'è nemmeno per "quasi ammazzato" e "ammazzato". In una volta al massimo 96 ore. Chi non ha i soldi della multa va in cella per un'ora ogni 10 €. Il giocatore e gli abitanti si possono arrestare; i bambini no, l'appuntato nemmeno.

`Justice.next_culprit()` sceglie chi inseguire: prima gli arresti, poi le multe più alte.

## Lo stato (`sim/law/law_book.gd`, `LawBook`, in `WorldState.law`)

- `pursuit` e `pursuit_since`: chi sta inseguendo e da quando.
- `settled`: fino a che ora ognuno ha già pagato. I fatti di prima non contano più; lo stesso fatto rifatto dopo conta di nuovo (`MemoryStore.add()` tiene l'ora dell'ultima volta).
- `retry_at`: dopo `Justice.GIVE_UP_HOURS` (3) senza raggiungerlo lascia perdere, e ci riprova dopo `RETRY_HOURS` (4).
- `jailed`: chi è in cella, fino a quando, con quanta cauzione all'ora.

Si salva nella sezione `legge` (ordine 55, `autoload/world_save.gd`). In F3: "Legge: insegue giocatore da 0,4 h · in cella: gigi (ancora 3 h)".

## Il giro (`autoload/world_law.gd`, `WorldLaw`, in `WorldState.policing`)

1. `check()` a ogni tick della mente dell'appuntato, se è sveglio, in piedi e non in cella: apre il caso più pesante.
2. Il corpo (`actors/npc/npc_law.gd`, `NpcLaw`) sa dov'è il colpevole **solo se lo vede**: il giocatore con la sua percezione (`Awareness`), un abitante a vista libera entro 16 m, chiunque a meno di 3 m. Se non lo vede va a guardare dove l'ha visto l'ultima volta, poi dove è successo il fatto più grave e a casa sua (`WorldLaw.search_points()`); finiti i posti fa la sua vita finché non rinuncia. Quando lo vede ci va; entro `CALL_DISTANCE` (12 m) grida `legge_alt` e corre.
3. **Il colloquio** (13/12/2026, richiesta dell'utente: "almeno una conversazione prima della cella"). Quando raggiunge il **giocatore**, prima di tutto gli contesta il fatto: `WorldLaw.open_hearing()` scrive `LawBook.hearing` e `NpcLaw._hear()` apre il dialogo, dove parla `LawTalk` (`sim/dialogue/law_talk.gd`, aiutante di `DialogueSession` come `AlarmTalk`; righe `DialogueOption.Kind.LAW`). "Mi risulta che…" se l'ha solo sentito dire, "L'ho visto io…" se c'era. Tre risposte: **accettare** (si procede), **spiegarsi** (percentuale di `Persuasion`, `LawTalk.explain_chance()`: parte da 55% contro un sentito dire e da 10% se l'ha visto lui, meno per una cosa da cella e per chi ha già precedenti, più la fiducia; se gli crede il conto è chiuso con `WorldLaw.excuse()`, altrimenti si procede), **rifiutarsi** (resta di sasso per `NpcLaw.HEAD_START` secondi, poi gli corre dietro, e quando lo riprende non chiede più niente). Chi chiude la finestra senza rispondere ha accettato. Un colloquio solo per inseguimento (`LawBook.needs_hearing()`); se il giocatore ha un'altra finestra aperta l'appuntato aspetta. Nel registro: evento `colloquio` con la risposta e l'esito. Battute solo sue (`legge_contesta`, `legge_contesta_visto`, `legge_procede`, `legge_creduto`, `legge_non_creduto`, `legge_resiste`). Tra abitanti niente colloquio (per ora).
3b. A `REACH` (1,8 m), finito il colloquio, `confront()`: multa pagata con `Money.pay()` (i soldi vanno allo Stato, ricordo `fined`), oppure `jail()`: il giocatore viene portato al luogo `cella`, un abitante ci va da solo (`NpcLaw.jailed()` ce lo tiene), la porta `cella_caserma` si chiude e la serratura `cella` (`data/locks/cella.tres`) scatta. Ricordo `arrested` (soggetto l'appuntato) per lui, l'arrestato e chi vede.
4. `update()` ogni fotogramma: chi ha finito esce (`release()`: se in cella non resta nessuno la porta si apre; un abitante l'appuntato lo porta sempre fuori, e così il giocatore se dentro resta qualcuno: lo si ritrova in caserma. Gli abitanti la porta della cella non la aprono da soli e, aperta, si richiude da sola: prima un abitante liberato di notte restava chiuso dentro); se la porta si apre o la serratura cede con qualcuno dentro è un'**evasione**: i conti di prima tornano aperti e nasce il fatto `escaped_cell` (grado NUISANCE, "un evaso"), che l'appuntato sa subito. Una serratura forzata resta rotta (`LockRegistry.break_lock()`): al prossimo arresto l'appuntato la fa aggiustare (`LockRegistry.repair()`) prima di chiudere, così la cella torna a tenere. Le battute `legge_rilascio` e `legge_evaso` le dice solo se è sveglio e in caserma.

## La ricerca viene prima di tutto (13/12/2026, regola dell'utente)

- Con un sospettato (`LawBook.pursuit`, o un caso pronto in `Justice.next_culprit`) l'appuntato lascia la sua giornata: `NpcLaw.update` viene subito dopo la pistola e il sobbalzo in `Npc._think`, prima di allarme, soccorso e routine. Se dorme, `WorldLaw.check` lo sveglia (`mind.wake`, evento `si_alza_per_cercare`).
- Finiti i posti dove guardare (`WorldLaw.search_points`) ricomincia il giro con `WorldLaw.patrol_points` (gli stessi più i luoghi pubblici vicini): finché il caso è aperto non torna alla routine. Se in `LEG_SECONDS` non arriva a un posto passa al successivo.
- **Faccia a faccia**: per accorgersi di uno da vicino, per il colloquio e per la multa o la cella ci vuole la linea libera (`NpcLaw._clear_to`, un raggio all'altezza degli occhi: muri e porte chiuse fermano). A un braccio di distanza con niente di mezzo basta (`ARM_SLACK`), e un colloquio aperto non si perde per mezzo passo (`HEARING_SLACK`).
- **La porta chiusa a chiave** (`sim/property/break_in.gd` `BreakIn`, corpo in `actors/npc/npc_break_in.gd`): parte dallo stato "aspetta alla porta" di `NpcLockedOut`. Chi ha una cosa urgente di là (l'appuntato che insegue, chi ha una parte nell'allarme, chi soccorre) bussa e chiama (`porta_aprite`, evento `bussa_e_chiama`); dopo `KNOCK_SECONDS` chi può la sfonda (`porta_sfondo`, `LockRegistry.break_lock`, evento `sfonda_porta`): l'appuntato sempre, gli altri solo con un attrezzo di `LockRules.FORCE_TOOLS` addosso, i bambini mai. Chi non può rinuncia dopo `GIVE_UP_SECONDS`; se andava a soccorrere, corre dall'appuntato (`AlarmBook.run_for_help`). Chi riesce a soccorrere uno colpito si sente dire dalla vittima chi è stato (`AlarmBook.told_by_victim`, da `WorldAlarm.on_rescued`) e decide la sua parte nell'allarme come se l'avesse visto. Chi arriva a una porta chiusa dove il posto davanti è già preso aspetta lì accanto se è a portata (`NpcLockedOut._spot_taken`). Se l'autorità sente gridare il nome del colpevole da chi non ne ha ancora il ricordo, riceve comunque il fatto nudo (`AlarmBook._bare_fact`), così ha un caso. Appena la porta cede si fa largo tra gli abitanti (`NpcNavigation.make_way()`): un curioso fermo nel vano non lo blocca; il giocatore invece sì.
- **La folla davanti alla porta**: chi la può sfondare (`NpcBreakIn.can_break()`) non si accontenta di fermarsi dietro ai curiosi, passa in mezzo a loro (`NpcNavigation.push_through()`).
- Prova breve: `tests/soak/porta_sfondata.gd` (`tools/ci/porta_sfondata.sh`, in CI).

## L'interrogatorio (13/12/2026, richiesta dell'utente: "il modo per discolparsi è troppo elementare")

Il colloquio non è più "spiegati e tira una percentuale": ogni difesa è una cosa che si può **controllare sui fatti**.

- **Cosa ti contesta**: `Defense.charge_from()` prende dal caso il fatto, l'ora, il posto, la vittima e **da chi l'ha saputo** (visto di persona, sentito, raccontato da un abitante). L'appuntato lo dice (`legge_contesta_fonte`).
- **Dove eri davvero**: `Sightings` (`sim/perception/sightings.gd`, in `LawBook.trail`, salvato) tiene per ogni abitante dove e quando ha visto il giocatore. Lo scrive `WorldChecks` a ogni tick di chi ti sta vedendo.
- **Le difese** (`LawTalk.Move`, giudicate da `Defense`, `sim/law/defense.gd`):
  - *Alibi* ("ero a…"): scegli un posto. Regge se qualcuno ti ha visto lì a quell'ora; cade se qualcuno ti ha visto altrove, o sul posto del fatto.
  - *Testimone* ("chiedi a…"): scegli una persona. Regge se ti ha visto altrove a quell'ora; chi ti vuole bene e non ha troppa moralità può coprirti; chi ti ha visto fare il fatto ti inchioda.
  - *Perquisizione* ("guardami in tasca"): cade se hai addosso l'arma o la roba della vittima.
  - *Legittima difesa*: con un testimone (qualcuno sa che la vittima ti aveva colpito per prima, `Defense.attacked_first`) regge da sola. Senza, è carisma (15/12/2026, "far incolpare lui"): la riga porta la percentuale di ingannare (`Defense.self_defense_chance`: più bassa se l'appuntato ha visto il fatto, più alta se si fida di te o sa che la vittima è una che mena). Se ci crede (`legge_difesa_creduta`) si fa il ricordo "la vittima ha colpito per primo il giocatore" (`Defense.attacked_first_memory`, sentito da te): il tuo colpo diventa legittima difesa (`Justice.self_defense`) e il caso si gira sull'altro. Se l'appuntato aveva visto la vittima menarti, quella è una prova e va a prendere lei (cella); se no, per lei solo diffida. Se non ci crede: non creduto, o colto a mentire se aveva visto lui.
  - *Dare la colpa a un altro*: più facile se quello ha già una brutta fama e l'appuntato lo sa solo per sentito dire; se regge, il paese se lo ricorda contro di lui.
  - *Bustarella* (costo dal grado del fatto) e *minaccia*: percentuali a destra della riga, come le altre leve.
- **La verifica**: alibi e testimone non si decidono sul momento. L'appuntato ti lascia andare e controlla (`LawBook.start_check`, un'ora di gioco, `Defense.CHECK_HOURS`): se regge sei libero (`versione_verificata` nel registro), se era una bugia riparte a cercarti, la pena cresce (`Defense.LIE_FACTOR`) e nel colloquio successivo non hai più difese (`LawBook.is_liar`): solo seguirlo o rifiutarti. Chi viene preso in castagna sul momento (`Verdict.CAUGHT`) non ha nemmeno la verifica.
- **In cella**: chi fa resistenza (si rifiuta, scappa) viene portato dentro senza colloquio e l'interrogatorio si fa **lì** (`LawBook.cell_pending`, `NpcLaw._cell_hearing`): l'appuntato viene davanti alle sbarre e le difese sono le stesse; se reggono esci, se menti la cella si allunga (`LawBook.extend_jail`).
- **Il colloquio non si perde per sbaglio** (15/12/2026): si apre anche a qualche metro e resta aperto fino a 11 m; se si chiude senza risposta e non con Esc, l'appuntato lo riapre (`CallOut.RETRIES`); Esc vuol dire rifiutarsi (`LawTalk.walk_off`). Mentre ti parla nessuno ti mena, e in cella nessuno ti picchia attraverso le sbarre (`Justice.holds_back`). Vedi `dialoghi.md`, "Dialoghi forzati".
- **Prova**: `tests/soak/interrogatorio.gd` (in CI con `tools/ci/interrogatorio.sh`): alibi vero, alibi falso, resistenza e interrogatorio in cella. Regole pure in `tests/unit/test_defense.gd`.
- **Non fatto**: il testimone che ti ha coperto non ne paga le conseguenze; la bustarella rifiutata non è un reato a sé; il colloquio per un colpevole che non è il giocatore.

### Gli abitanti che ti colgono sul fatto

Se l'appuntato non c'è (morto, a terra, in cella, o a più di 60 m: `WorldAlarm.wants_question`), chi ha la parte di affrontarti e sa che sei stato tu **ti interroga lui** prima di decidere: "perché l'hai fatto?" (`AlarmTalk`, `allarme_perche`), con le risposte legittima difesa, è stato un incidente, pago il danno, minaccia, confesso, taccio. È più alla buona di quello dell'appuntato: niente verifiche, pesa il carattere. Poi `AlarmRules.judge()` sceglie dal carattere e da quanto ti ha creduto: lasciar perdere, menarti, scappare o correre a chiamare l'autorità. Nel registro: `interroga`.

## Uscire dalla cella

- aspettare (anche facendo passare il tempo dal menu di pausa);
- la **cauzione**: E sulla porta della cella da dentro, `BAIL_PER_HOUR` (15 €) per ogni ora che resta (`WorldLaw.pay_bail()`, testo `bail_hint()`);
- scassinare la porta (F): si esce, ma si è evasi;
- da fuori, dalla parte dell'ufficio, la serratura si gira a mano: si può far uscire un altro (anche questo è un'evasione per chi era dentro).
- **la finestrella** sul muro di fondo, accanto alla branda: le sbarre (`world/sbarre_cella.gd`, `CellBarsNode`; regole pure in `sim/law/cell_bars.gd`, `CellBars`) si forzano con E a strattoni, uno ogni 0,6 s: a mani nude ognuno vale 1/14, con un attrezzo in mano di più (`CellBars.TOOLS`: piccone e mazza 0,25, martello e sega 0,2…). Da 0,35 in su ballano e si vede; a 1 cadono e E scavalca la finestrella (si atterra dietro la caserma). Ogni strattone fa rumore entro 9 m (`WorldLaw.bars_forced()`: chi sente ricorda `forcing_bars`, "qualcuno armeggiava con le sbarre"); se l'appuntato è sveglio in caserma o nella cella sgrida (`legge_sbarre`) e ricorda `tampered_bars` del giocatore (2 ore di cella, che si pagano quando esce: chi è in cella non si insegue). Scavalcare con le sbarre divelte (`WorldLaw.broke_out()`) è un'evasione come aprire la porta, più `broke_bars` (grado THEFT, 4 ore), saputo dall'appuntato e da chi vede. Quanto sono forzate sta in `WorldState.fixtures.levels["sbarre_cella"]` (0..1, si salva con i mobili); al prossimo arresto `_shut_cell()` le rimette a posto.

## Passare il tempo in cella

- **dormire** sulla branda (E, come il materasso di casa: `world/mobile_uso.gd` con l'attività `dormire`; Esc o T a letto aprono il riquadro del tempo);
- **incidere le tacche** sul muro di fondo (`world/tacche_cella.gd`, `CellNotchWall`): E incide una tacca e fa passare un'ora (`WorldState.skipping.skip_to`, come dal menu), con un pensiero a ogni tacca (`CellBars.thought`; la prima fa notare le sbarre arrugginite). Le tacche restano disegnate a gruppi di cinque (fino a 40) e si contano in `WorldState.fixtures.levels["tacche_cella"]`.
- **T** apre il riquadro "Far passare il tempo" da solo (`PauseMenu.open_time()`), ovunque fuori dai dialoghi.

## Battute

Situazioni di frasario facoltative con ripiego in `Justice.LINES`: `legge_alt`, `legge_multa` ({fatto}, {multa}), `legge_multa_niente`, `legge_arresto` ({fatto}, {ore}), `legge_rilascio`, `legge_evaso`, `legge_sbarre` (chi forza la finestrella, per ora solo il ripiego). L'appuntato le ha tutte nella sua voce (`tools/build_voices.gd`).

## Le ordinanze del sindaco (scheda 17)

Dove: `sim/law/ordinances.gd` (`Ordinances`, regole pure), `sim/law/ordinance_definition.gd` e `data/ordinanze/*.tres` (i manifesti, da `tools/build_ordinances.gd`), `sim/law/ordinance_book.gd` (`OrdinanceBook`, in `WorldState.ordinances`: ordinanze in vigore e registro dei patentini, sezione di salvataggio `ordinanze` 56), `autoload/world_ordinances.gd` (`WorldOrdinances`, in `WorldState.ordinance_watch`).

Tre ordinanze: patentino per i funghi (40 €, ovunque), divieto di fare pipì per strada (20 €, nell'abitato), divieto di girare armati (50 €, nell'abitato: arma in mano o pistola alla cintura). L'abitato è il cerchio di 50 m attorno alla fontana. Chi viola un'ordinanza fa nascere un ricordo con il suo verbo in chi lo vede (`foraged_unlicensed`, `peed_in_public`; `armed_in_village` solo nell'appuntato). L'appuntato lo multa come una bravata: `Justice` riceve le multe da `OrdinanceBook.fines(giorno)`, e quando multa il giocatore gli insegna l'ordinanza (`ordinanza_<id>`, nel taccuino). Il patentino lo fa il sindaco in municipio per 30 € (`PermitTalk`); conta il registro, non la carta. Dettagli in `docs/schede/17_ordinanze.md`.

## La pistola dell'appuntato (scheda 17, O3)

Dove: `sim/law/law_force.gd` (`LawForce`, regole pure), `actors/npc/npc_gun.gd` (`NpcGun`, il corpo), `LawForce.hours_since_violence(officer, who, now, alarms)` (la violenza recente la legge dalla **memoria dell'appuntato**: l'ha visto colpire o sparare in paese, gliel'hanno detto, o gliel'hanno gridato in un'emergenza della scheda 26; niente registro globale, si salva con la mente), `WorldLaw.force_target` / `is_lawful`.

L'appuntato ha la `pistola` in tasca (dalla scheda). A chi vede con un'arma da fuoco in mano la punta e grida "Fermo! Getti l'arma!" senza sparare; a chi ha appena colpito qualcuno o sparato in paese (meno di 15 s reali) e ha ancora un'arma in mano spara dopo 2,5 s di avvertimento, un colpo ogni 0,9 s: fino a 30 m se ha un'arma da fuoco, solo da 2,5 m (`LawForce.BLADE_FIRE_DISTANCE`, se gli viene addosso) se ha una lama; da più lontano tiene la pistola puntata e lo arresta (in proporzione, scheda 26 G3). Smette e rinfodera quando l'arma non è più in mano o il bersaglio è a terra. I suoi colpi in servizio non sono un'aggressione: chi vede si spaventa e ricorda `officer_fired` (peso 0, non toglie stima). Battute `legge_fermo_o_sparo`, `legge_arma_giu` con ripiego in `LawForce.LINES`.

## Dopo

Sequestro delle sostanze e delle armi (scheda 16, S5), interrogatori nel dialogo, un'autorità di valle se l'appuntato muore, la bacheca 3D delle ordinanze, ordinanze a tempo del regista.

**La bacheca** (05/12/2026): davanti al municipio, `world/bacheca_ordinanze.gd` (`OrdinanceBoard`, messa da `genera_paese.py` in `BACHECA_ORDINANZE`) mostra i titoli delle ordinanze in vigore; con E si apre la finestra della bacheca (`ui/notice_screen.gd`) e il giocatore le legge e le impara (`ordinanza_<id>` in `WorldState.player_knowledge`) senza dover prendere una multa. La stessa scena, con `kind = &"paese"`, fa la bacheca della piazza: appuntamenti della settimana, chi cerca un oggetto per un suo obiettivo e avvisi. Cosa c'è appeso lo decide `NoticeBoard` (`sim/world/notice_board.gd`, test in `tests/unit/test_notice_board.gd`): un appuntamento fisso nuovo è una riga in `WEEKLY`, un avviso in `NOTICES` o `SEASONAL`. **Un abitante che viola un'ordinanza**: Bill fa pipì per strada (`pipi_fuori`), chi lo vede se lo ricorda e l'appuntato lo multa; non avendo i soldi, `Justice` trasforma la multa in cella (`hours_for_fine`). Il suono `pipi` parte da `Character.relieve_outdoors()` per il giocatore e da `SoundRules.ACTIVITY_SOUNDS[&"orinare"]` per gli abitanti.
