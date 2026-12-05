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

Per ora gli indizi arrivano da due strade che c'erano già: una risposta del padrone a un argomento con `secret_id` (`SecretRules.told()`: la mezza verità è un sospetto, la verità vale come saperlo) e un oggetto-indizio mostrato al padrone (`ShowItem`). Le altre strade (oggetti trovati e letti, posti, origliare, pedinare) sono i passi S3 e S4.

## Quanto è uscito

L'esposizione non si salva: `SecretRules.exposure()` conta gli abitanti vivi, fuori dal segreto, che credono al fatto (`Offense.believes`), pesati per quanto contano per il padrone, più il giocatore per quello che ne sa. `WorldState.secret_exposure()` la tiene in memoria un'ora (`SecretBook`, in `WorldState.secrets`); `WorldState.truth_emerged()` è la somma.

Chi ha un segreto, o ne custodisce uno, **non lo racconta** chiacchierando (`SecretRules.keeps()` in `RumorExchange.tell()`). Quando e perché qualcuno lo tradisce è il passo S6.

`PressTalk.has_something_to_hide()`: un'accusa punge chi ha un segreto che il giocatore non sa ancora.

## Salvataggio e F3

Sezione `segreti` (ordine 57): `SecretBook` con i patti (silenzio, ricatto: S5) e le conseguenze già scattate (S6). `SaveRegistry.FORMAT` è 2: il vecchio campo `secrets` delle menti si butta. In F3, nella scheda dell'abitante più vicino: ogni segreto con quanto ne sai e quanto è uscito.

In F3 le righe le scrive `ui/debug_overlay.gd`. Prove: `test_secrets.gd`, `test_secret_catalog.gd`.
