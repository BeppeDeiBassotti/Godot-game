# Segreti

Progetto completo: `docs/schede/18_segreti_e_leve.md`. Qui c'è quello che è già in `main` (S1: dati e conoscenza; S2 e S7 stanno in `dialoghi.md` e `rapporti.md`).

## Cos'è un segreto

Un segreto è **un fatto che ancora non gira**. `Secret` (`sim/secrets/secret.gd`) è solo un modello, condiviso e mai modificato in partita: padrone, titolo e titolo vago, tipo (piccolo, assurdo, scuro), il fatto (`fact_verb`, `fact_object`, `fact_place`), complici (`involved`), chi lo sa dall'inizio (`known_by`), quanto ha da perdere (`stake`), copertura, conseguenze e indizi. Quando qualcuno lo viene a sapere è un `Memory` normale (`Secret.fact_memory()`), e stima, voci, `Offense.GRADES` e `Justice` fanno il resto: il grado viene dal verbo, non dal segreto.

Un `Clue` (`sim/secrets/clue.gd`) è un indizio: tipo (`ITEM` oggetto, `PLACE` cosa vista in un posto, `OVERHEARD` origliato, `WITNESSED` visto fare, `TOLD` detto dal padrone, `TESTIMONY` detto da un altro), a cosa si aggancia (`ref`), fascia oraria, forza 0–100, se è una prova, quali indizi gli servono prima (`needs`), riga del taccuino.

## Dove stanno i dati

Un file per abitante: `tools/segreti/<abitante>.gd` (aiutanti in `tools/segreti/_base.gd`) → `godot --headless --path . --script res://tools/build_secrets.gd` → `data/segreti/<abitante>.tres` (`SecretSheet`). `SecretCatalog.shared()` li legge una volta; `NpcMind.from_definition()` dà a ogni mente i suoi (`mind.secrets`: da padrone o da complice) e quelli che sa dall'inizio (`mind.confided`, con il ricordo già in testa). `NpcDefinition` non ha più segreti e `tools/build_npcs.gd` non li scrive più.

I segreti sono quelli della **storia approvata dall'utente il 05/12/2026** (`docs/storia/segreti.md`, fonte unica: cambiare un segreto = cambiare prima quel documento): la miniera (`miniera`, di Ernesto, con Don Livio e Aldo come complici in `involved`) e tre per abitante, più `roba_a_bill` (Ernesto che vende a Bill di nascosto dal sindaco, verbo `deals`, aggiunto il 06/12 con la miniera nuova): 47 in tutto. Ognuno ha il fatto (`fact_verb` dalle famiglie qui sotto, `fact_object` = id del segreto, così ogni fatto ha la sua chiave), come si racconta (`told_as`, con `{s}` = il padrone: `MemoryText.describe()` lo usa al posto della frase del verbo), le versioni annacquate (`vague_as`), la copertura, la posta in gioco (25 poco, 55 abbastanza, 90 tutto), chi lo sa dall'inizio e le voci di `aftermath`. `test_secret_catalog.gd` chiede a ogni segreto finito tutto quello che dice il piano (verbo con un grado in `Offense.GRADES` e una frase in `MemoryText`, copertura, almeno tre indizi di due tipi, uno non a parole, una prova, una strada che arriva a saperlo), e che ogni abitante ne abbia tre.

**Le famiglie di verbi** (`Offense.GRADES`, etichette in `VERB_LABELS`, frasi di ripiego in `MemoryText.VERBS`, legge in `Justice`): `odd_habit`, `lied_about_self`, `served_time` (stramberie, niente legge); `fathered`, `hides_kin`, `gambles`, `cheats_on` (bravate per il paese, niente per la legge: `Justice.NOT_A_CRIME`); `uses_drugs`, `distills`, `bigamy`, `snoops`, `swindles`, `embezzled`, `fakes_profession` (multa: `Justice.VERB_FINES`); `cooks_drugs`, `impersonates`, `deals`, `ran_over`, `killed` (cella). Due scostamenti dalla tabella della storia, per non scrivere `if` per segreto: il fuoco di Ottavio è `served_time` (ha già pagato: la legge non procede) e viale Monza è `ran_over` (fatto grave, cella senza cauzione).

**Chi custodisce un segreto** (il padrone, i complici, chi lo sa dall'inizio: `SecretRules.keeps()`) non lo racconta (`RumorExchange`, `Offense.spread_urge()`, `SocialTalk`, le voci al giocatore) e non lo giudica come una novità (`Offense.known()`): la Pina non tratta Gigi da "uno con un figlio nascosto". Chi lo viene a sapere da fuori sì. Il fatto di un segreto non cambia posto e non si dà a un altro quando le voci si deformano (`RumorDistortion.is_secret()`).

**Gli indizi nel mondo.** Le cose da guardare da vicino hanno tutte il loro posto nel paese: la tabella è `tools/modelli/indizi_paese.py` (id dell'indizio → un mobile, un punto di un edificio o un punto del mondo), `genera_paese.py` ne fa i `ClueSpot` sotto il nodo `Indizi` di `paese.tscn`, e un test (`test_secret_catalog.gd`) pretende che ogni indizio `PLACE` abbia il suo posto e viceversa. Un indizio **chiuso in un mobile** (`ClueSpot.inside` = id del contenitore) non si vede passando: si trova aprendo quel mobile (`ItemContainer.interact` → `ClueSpot.found_in`), quindi una serratura lo protegge. Gli altri si vedono arrivando a `radius` metri. Funzionano anche: le testimonianze di chi sa (`SecretSlip`, "in che rapporti siete?"), gli oggetti che esistono (`lettere_altrui`, `lettera_licenziamento`, `foto_seminario`, `foto_ginevra`, `offerta_societa`) e le chiacchiere origliate. Le cose da guardare da vicino (`S.place`, e `S.evidence` quando sono una prova: un documento letto, una bara nel ripostiglio) hanno un `ClueSpot` in `paese.tscn` con lo stesso id; le cose viste fare (`S.witnessed`) aspettano l'azione con quell'id nell'agenda di chi le fa (la miniera di notte per prima); Quando un documento diventa un oggetto vero (`tools/modelli/genera_oggetti.py`), l'indizio passa da `S.evidence` a `S.item(..., true)`.

**Le risposte negli argomenti.** Gli argomenti dei dialoghi (`tools/argomenti/`, vedi `dialoghi.md`) sono riscritti sulla storia approvata: le vecchie bozze (`miniera_1974`, `senza_fede`, `nonno_miniera`, `copre_michele`, `lampada`, `bosco_di_notte`) non ci sono più. Ogni `S.told` ha il suo argomento; chi sa un segreto altrui lo lascia intendere nella mezza verità di un argomento (testimonianza), e trovare un indizio nel mondo apre la domanda giusta (`requires_any_clue`).

## Quanto ne sa il giocatore

`PlayerKnowledge.clues` tiene gli indizi trovati (id → quando e come), salvati con il taccuino. `SecretRules.level(knowledge, secret, carried)` somma la forza degli indizi che "parlano" (trovati, con i loro `needs`):

- sotto 30: niente; da 30: **sospetto**; da 70, o con una confessione: **lo so**;
- **ho la prova**: lo sa e ha un indizio `proof`; se la prova è un oggetto vale solo finché ce l'ha addosso.

## Da dove arrivano gli indizi

Nessuna porta nuova: `ClueBook` (`sim/secrets/clue_book.gd`) confronta con gli indizi gli eventi che `PlayerKnowledge` riceve già.

| Strada | Evento | Indizio |
| --- | --- | --- |
| Oggetti | `found_item()`: raccolto, oppure guardato nella vista 3D (leggere una lettera è trovarla, anche senza prenderla) | `ITEM` con `ref` = id dell'oggetto |
| Posti | `see()`: una postazione a due passi (`thing_id`), o un `ClueSpot` (`world/indizio.gd`, un `Marker3D` nel gruppo `indizi` con il suo `thing`) | `PLACE` con `ref` = la cosa, solo nella sua fascia oraria |
| Voci | `hear()`: una voce raccontata o origliata che è il fatto di un segreto | l'indizio generico "sentito dire" (forza 30) |
| Il padrone | una risposta a un argomento con `secret_id` (`SecretRules.told()`: la mezza verità è un sospetto, la verità vale come saperlo); un oggetto-indizio mostrato a lui (`ShowItem`) | `TOLD`, oppure "accennato" / "confessato" |
| Gli altri | "Chiedi di…" → "In che rapporti siete?": chi sa un segreto di quella persona può lasciarsi scappare la versione annacquata (`SecretSlip`) | `TESTIMONY` con `ref` = chi parla, o "sentito dire" |

`SecretSlip.would_talk()`: niente dadi. Chi non c'entra ne parla a chi stima almeno un po'; chi custodisce il segreto o vuole bene al padrone lo copre, a meno di stimare molto il giocatore o di aver bevuto (`SubstanceRules.loose_tongue`); i pettegoli parlano prima, i taciturni dopo. Chi c'è dentro non parla mai.

Ogni indizio nuovo finisce in `PlayerKnowledge.fresh_clues`; il giocatore (`player.gd`) ne fa un avviso a schermo ("Indizio: …"). Il taccuino ha la pagina **Segreti** (`Notebook.secrets()`): titolo vago finché è un sospetto, grado a parole, gli indizi con la loro riga dal più recente, le prove segnate.

## Attività nascoste e pedinamento

Un segreto che si *fa* è un impegno normale dell'agenda con due campi in più su `Commitment`: `covert_secret` e `cover_action` (in `tools/build_npcs.gd`: `covert(commit(…), segreto, copertura)`). L'etichetta dell'impegno è quella che lui direbbe ("Due passi"): è la sola che finisce nelle battute. Le regole in più stanno in `CovertRules` (`sim/secrets/covert_rules.gd`):

- **Solo quando l'impegno chiama**: un'azione nascosta fuori dal suo impegno vale zero (`is_covert_action`).
- **Prudenza** (`check()`, a ogni tick della mente): se si accorge di qualcuno che non c'entra (il giocatore visto da poco, `Awareness`; un abitante sveglio nello stesso posto) lascia perdere per stanotte. La voce si chiude con l'esito `GIVEN_UP` ("rinunciato" in F3), l'umore ne risente, sospetta di chi l'ha visto. Dopo due spaventi diventa guardingo e salta le notti per due giorni (`mind.covert`, in `MindSave`).
- **Copertura**: a "cosa stai facendo?" `ActionTalk` dice l'azione di copertura (`covering()`), ed è una bugia: `DialogueSession.lied()`, la faccia lo tradisce.
- **Vederlo fare**: il giocatore (`player.gd`, due volte al secondo) che ha a portata di vista uno che la sta facendo davvero (`is_doing`: arrivato e cominciato), senza muri in mezzo, chiama `WorldState.player_witnessed()`: indizio `WITNESSED` scritto per quell'azione, o quello generico "l'ho visto io" (forza 50). Distanza: 40 metri in piena luce, 12 al buio (`witness_reach`).
- **Anche gli abitanti vedono**: chi arriva mentre lui la sta facendo ricorda il fatto come visto e lo racconta come ogni altro (`RumorBus.report`). È raro: se c'era già qualcuno, lui avrebbe rinunciato.
- **Chiacchiere riservate**: due che sono dentro lo stesso segreto, soli e convinti che nessuno li guardi, ogni tanto ne parlano (`Chatter.private_secret`, situazioni `tra_segreto`, `tra_segreto_zitto`). Chi origlia ha l'indizio `OVERHEARD` del segreto, o almeno il "sentito dire".

Oggi nessun abitante ha un impegno nascosto: la miniera di notte la scrive il thread dei dati. La prova sulla scena vera (`tests/soak/segreti_scopribili.gd`, in CI con `tools/ci/segreti_scopribili.sh`) ne dà uno a Giulia: da sola va e comincia, il giocatore alle sue spalle la vede e ha l'indizio, a chi chiede direbbe la copertura, e quando lui le si pianta davanti lei rinuncia.

**La miniera di notte** è il primo impegno nascosto vero (`tools/build_npcs.gd`, `patch_ernesto`): `miniera_notte`, il mercoledì e la domenica all'una (cioè le notti di martedì e di sabato), azione `cuocere_miniera` al luogo `miniera` (non si interrompe per sete o altro: rinuncia solo se lo vedono), segreto `miniera`, copertura `grappa` ("un grappino"). Per alzarsi all'una, le sere di martedì e sabato **non va all'osteria e va a letto alle 19:45** (la sveglia di una mente suona solo dopo `NpcMind.MIN_SLEEP_HOURS` di sonno): anche questo è una cosa che in paese si può notare. La salita è lunga: lavora un'ora e mezza e torna verso le quattro. Il giorno dopo dorme di più: niente giro in piazza, e il mercoledì nell'orto ci va più tardi. Vederlo scavare è l'indizio `visto_al_cunicolo`. **In casa sua chi è sveglio non lo ferma** (`CovertRules.watcher()`: per quelli di casa ha la scusa): lo ferma chi trova fuori o sul posto, e il giocatore di cui si è accorto. Nelle prove lunghe un'attività nascosta lasciata perdere (`GIVEN_UP`) non conta tra gli impegni saltati. **Gli altri due del giro** (dalla storia approvata il 06/12, `docs/storia/segreti.md` sez. 1): **Don Livio** ogni lunedì alle 22:30 pesa e insacchetta in chiesa (`pesare_bustine`, impegno nascosto `sacrestia`, copertura `canonica`: "il breviario"), e quel giorno va a letto alle 23:30; vederlo è l'indizio `visto_in_sacrestia`. **Aldo** il primo lunedì del mese alle 8 carica le bustine nelle scatole dell'archivio in municipio (`caricare_scatole`, impegno nascosto `scatole`, copertura `timbrare`). "Il primo lunedì" è `Commitment.first_week_only` (giorni 1–7 del mese, `GameTime.day_of_month_of()`), letto da `Commitment.applies_on_day()` in `Agenda.plan_day()`. Il viaggio vero in città (Aldo che sparisce con la Panda per la giornata) aspetta un modo per mandare un abitante fuori mappa: per ora dopo le scatole torna in ufficio.

## Quanto è uscito

L'esposizione non si salva: `SecretRules.exposure()` conta gli abitanti vivi, fuori dal segreto, che credono al fatto (`Offense.believes`), pesati per quanto contano per il padrone, più il giocatore per quello che ne sa. `WorldState.secret_exposure()` la tiene in memoria un'ora (`SecretBook`, in `WorldState.secrets`); `WorldState.truth_emerged()` è la somma.

Chi ha un segreto, o ne custodisce uno, **non lo racconta** chiacchierando (`SecretRules.keeps()` in `RumorExchange.tell()`). Quando e perché qualcuno lo tradisce è il passo S6.

`PressTalk.has_something_to_hide()`: un'accusa punge chi ha un segreto che il giocatore non sa ancora.

## Le leve nel dialogo (S5)

`SecretTalk` (`sim/secrets/secret_talk.gd`). Parlando con un abitante di cui il giocatore sospetta almeno un segreto compare la riga **"Quello che so…"** (dopo "Mostra…"): si sceglie il segreto (titolo vago finché è un sospetto) e poi la leva.

- **Metterglielo davanti** (`CONFRONT`, sempre): la percentuale parte dal grado (sospetto 20, lo sa 55, prova 90), scende con quanto ha da perdere (`stake`) e sale con la confidenza (`rapport()`). Se ammette, il giocatore **lo sa** (indizio `Clue.confessed_id`); se nega resta sulle sue, e una seconda volta nella stessa conversazione taglia corto.
- **Prometto di non dirlo** (`SILENCE`, da "lo sa" in su, una volta): patto `silenzio` in `SecretBook.pacts` (chiave `segreto@abitante`), affetto e fiducia salgono in proporzione alla posta.
- **Ricattare** (`BLACKMAIL`, da "lo sa" in su): percentuale da grado, posta e fegato (`Persuasion.threat_courage`), meno 20 punti per ogni volta che ha già pagato. Se cede paga con `Money.pay()` (da 10 a 50 € secondo la posta, quello che ha) e il patto diventa `ricatto` con il conto delle volte. Se non cede: chi ha fegato ti sfida; **chi ha fegato e un segreto scuro passa alle mani** (deciso dall'utente il 05/12); i bambini mai. In ogni caso il ricatto è un fatto: verbo `blackmailed`, grado **violenza** in `Offense.GRADES`, 12 ore di cella in `Justice`; lo racconta, se ha con chi.
- **Dirlo in giro**: nessuna riga nuova. Quello che il giocatore sa per certo entra tra le sue voci (`SecretTalk.make_tellable()`, all'inizio di ogni dialogo) e si racconta con "Ho sentito una cosa…" come ogni altra voce. Se c'era la promessa del silenzio il patto si segna `broken` (`SecretTalk.told_around()`); il padrone lo viene a sapere quando la cosa gira (vedi sotto). Ricattare dopo aver promesso è il verbo `betrayed_secret` (seccatura, non un reato).
- **Denunciare all'appuntato** (`DENOUNCE`): parlando con chi lavora in caserma, "Quello che so…" elenca anche i segreti **degli altri** che il giocatore sa per certo e che sono reati (`Justice.ARREST_HOURS` o `fine_for() > 0`), se lui non ci crede già. Con la prova in mano la prende di sicuro (100); a parole dipende dalla fiducia (`denounce_chance`). Se la prende, il fatto entra nella sua mente con affidabilità sopra `Justice.MIN_RELIABILITY` e da lì fa tutto `Justice` (multa o cella per il padrone). La promessa del silenzio, se c'era, è rotta. Voce `denunciato` in `SecretBook.fired`.

- **Il ricatto alla rovescia** (`SecretTalk.opening()`): chi sa che il giocatore sa (gliel'ha ammesso), non ha la sua promessa, ha poco fegato (sotto `Assault.FIGHT_AT`) e i soldi in tasca, la prima volta che gli parli ti offre lui dei soldi perché tu stia zitto (lo stesso prezzo del ricatto). Due righe in cima: accettare (paga con `Money.pay()`, patto `silenzio` con `paid`: romperlo è un tradimento) o rifiutare (non costa niente, resta in pensiero). Una volta sola per segreto (voce `offerta` in `SecretBook.fired`); non è un reato per nessuno.

La percentuale a destra la mette `Persuasion.annotate()` (convincere per il confronto, intimidire per il ricatto), con i motivi di `SecretTalk.factors()`. Le battute di ripiego sono in `SecretTalk.LINES` (`segreto_*`, `ricatto_*`); le voci per abitante sono da scrivere.

## Quando esce (S6, prima parte)

`SecretAftermath` (`sim/secrets/secret_aftermath.gd`), chiamato ogni ora da `WorldState._on_hour_secrets()` per ogni segreto con un fatto e il padrone vivo.

- **La promessa rotta arriva al padrone**: se il giocatore aveva promesso il silenzio e l'ha raccontato (patto `broken`), quando la cosa comincia a girare (esposizione da `SecretRules.BURIED` in su) il padrone lo capisce: fatto `betrayed_secret` riferito a lui con `RumorBus.report()`, una volta sola (voce `tradito` in `SecretBook.fired`). Da lì la stima scende come per ogni torto, e lo racconta.
- **Quando lo sanno tutti** (esposizione da `SecretRules.PUBLIC`, 60, in su) scattano una volta sola le voci di `Secret.aftermath`. Fatte: `sollievo` (umore su), `vergogna` (umore giù e tre giorni senza impegni fuori casa che non siano il lavoro: `SecretAftermath.after_plan()`, li chiude con `GIVEN_UP`), `smette` (l'attività nascosta finisce per sempre, per tutti quelli che c'entrano), `rompe_coppia` (`Bonds.left()` da tutte e due le parti), `giustizia` (niente di speciale: ci pensa `Justice`), `gelosia` (il marito o la moglie gliela fa pagare: stima e fiducia giù secondo `CharacterTraits.jealousy`, ma restano insieme), `nega_per_sempre` (`SecretAftermath.denies_forever()`: messo davanti al fatto non ammette più, la riga mostra 0). `rimedia` (chiede scusa a tutti quelli che lo sanno: `MindMemory.accept_apology()` sul loro ricordo del fatto, quindi pesa meno secondo il carattere di ognuno), `scena` (per ora avvisa solo il regista con `DirectorLogic.notable()`: il paese ha di che parlare e lui sta fermo; la scena scritta a mano è della scheda 19). `perde_posto` (**deciso dall'utente il 06/12: il posto lo tiene, ma screditato**; ogni abitante fuori dal segreto lo stima meno e si fida molto meno, `_discredit()`: così alla sua parola credono di meno, senza lasciare il paese senza appuntato, parroco, medico o maestra). Una voce che il codice non conosce non si segna: scatterà quando verrà scritta, anche su una partita già cominciata.
- **Il pensiero** (`SecretAftermath.worry()`, 0..1, non si salva: si ricalcola): cresce con l'esposizione e con quello che il padrone sa che il giocatore sa (gliel'ha ammesso 0,5; promessa del silenzio 0,2; ricatto o promessa rotta 0,9), per la posta. A ogni ora (`fret()`) pesa sull'umore, e da 0,3 in su **sospende l'attività nascosta** finché dura (Ernesto ricattato non sale alla miniera). All'inizio della partita il pensiero di tutti è sotto 0,12. Quando lo sanno tutti torna a zero.
- **Le prove che spariscono** (`SecretAftermath.hide_evidence()`): da 0,3 di pensiero il padrone fa sparire, una volta sola, le prove che il giocatore non ha ancora trovato (le cose da guardare: `Clue` di tipo `PLACE` con `proof`). Restano voci `sparito:<cosa>` in `SecretBook.fired`; `ClueSpot.gone()` le legge e la cosa non si vede più né passando né aprendo il mobile. Gli indizi semplici e gli oggetti restano. Chi promette il silenzio (pensiero 0,2) non lo spinge a farlo.
- **La contromossa di chi è ricattato** è già nei fatti: il ricatto è un ricordo `blackmailed` che racconta, e quando arriva all'appuntato sono 12 ore di cella.
- Mancano ancora: evitare chi sa, venirti incontro per sondarti (l'offerta di soldi c'è, ma solo quando gli parli tu); le scene scritte a mano per `scena`.

La vergogna sta in `NpcMind.covert["vergogna"]` (già salvato con le attività nascoste).

## Salvataggio e F3

Sezione `segreti` (ordine 57): `SecretBook` con i patti (silenzio, ricatto: S5) e le conseguenze già scattate (S6). `SaveRegistry.FORMAT` è 2: il vecchio campo `secrets` delle menti si butta. In F3, nella scheda dell'abitante più vicino: ogni segreto con quanto ne sai, quanto è uscito e il patto che c'è sopra (silenzio, ricatto e quante volte, rotto) le conseguenze già scattate e quanto è in pensiero.

In F3 le righe le scrive `ui/debug_overlay.gd`. Prove: `test_secrets.gd`, `test_secret_catalog.gd`, `test_clues.gd`, `test_covert.gd`, `test_secret_talk.gd`, `test_secret_aftermath.gd`.
