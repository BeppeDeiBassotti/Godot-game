# Segreti

Progetto completo: `docs/schede/18_segreti_e_leve.md`. Qui c'è quello che è già in `main` (S1: dati e conoscenza; S2 e S7 stanno in `dialoghi.md` e `rapporti.md`).

## Cos'è un segreto

Un segreto è **un fatto che ancora non gira**. `Secret` (`sim/secrets/secret.gd`) è solo un modello, condiviso e mai modificato in partita: padrone, titolo e titolo vago, tipo (piccolo, assurdo, scuro), il fatto (`fact_verb`, `fact_object`, `fact_place`), complici (`involved`), chi lo sa dall'inizio (`known_by`), quanto ha da perdere (`stake`), copertura, conseguenze e indizi. Quando qualcuno lo viene a sapere è un `Memory` normale (`Secret.fact_memory()`), e stima, voci, `Offense.GRADES` e `Justice` fanno il resto: il grado viene dal verbo, non dal segreto.

Un `Clue` (`sim/secrets/clue.gd`) è un indizio: tipo (`ITEM` oggetto, `PLACE` cosa vista in un posto, `OVERHEARD` origliato, `WITNESSED` visto fare, `TOLD` detto dal padrone, `TESTIMONY` detto da un altro), a cosa si aggancia (`ref`), fascia oraria, forza 0–100, se è una prova, quali indizi gli servono prima (`needs`), riga del taccuino.

## Dove stanno i dati

Un file per abitante: `tools/segreti/<abitante>.gd` (aiutanti in `tools/segreti/_base.gd`) → `godot --headless --path . --script res://tools/build_secrets.gd` → `data/segreti/<abitante>.tres` (`SecretSheet`). `SecretCatalog.shared()` li legge una volta; `NpcMind.from_definition()` dà a ogni mente i suoi (`mind.secrets`: da padrone o da complice) e quelli che sa dall'inizio (`mind.confided`, con il ricordo già in testa). `NpcDefinition` non ha più segreti e `tools/build_npcs.gd` non li scrive più.

I quindici segreti di oggi sono **bozze** (`Secret.draft`): titolo, storia e gli oggetti-indizio che c'erano già, senza fatto. Una bozza non circola come voce. `test_secret_catalog.gd` alle bozze chiede solo la forma; a un segreto finito chiede tutto quello che dice il piano (fatto con un verbo che ha un grado in `Offense.GRADES` e una frase in `MemoryText`, copertura, almeno tre indizi di due tipi, uno non a parole, una prova, una strada che arriva a saperlo).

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

## Quanto è uscito

L'esposizione non si salva: `SecretRules.exposure()` conta gli abitanti vivi, fuori dal segreto, che credono al fatto (`Offense.believes`), pesati per quanto contano per il padrone, più il giocatore per quello che ne sa. `WorldState.secret_exposure()` la tiene in memoria un'ora (`SecretBook`, in `WorldState.secrets`); `WorldState.truth_emerged()` è la somma.

Chi ha un segreto, o ne custodisce uno, **non lo racconta** chiacchierando (`SecretRules.keeps()` in `RumorExchange.tell()`). Quando e perché qualcuno lo tradisce è il passo S6.

`PressTalk.has_something_to_hide()`: un'accusa punge chi ha un segreto che il giocatore non sa ancora.

## Salvataggio e F3

Sezione `segreti` (ordine 57): `SecretBook` con i patti (silenzio, ricatto: S5) e le conseguenze già scattate (S6). `SaveRegistry.FORMAT` è 2: il vecchio campo `secrets` delle menti si butta. In F3, nella scheda dell'abitante più vicino: ogni segreto con quanto ne sai e quanto è uscito.

In F3 le righe le scrive `ui/debug_overlay.gd`. Prove: `test_secrets.gd`, `test_secret_catalog.gd`, `test_clues.gd`, `test_covert.gd`.
