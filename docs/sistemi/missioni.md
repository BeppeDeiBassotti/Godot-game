# Missioni

Un abitante, quando gli piaci abbastanza, ti chiede una mano: una **missione** con dei passi, una ricompensa e le sue battute. Il menu delle missioni si apre con **M**. Per ora c'è una missione sola, quella dei porcini di Tóni; il sistema è fatto per aggiungerne altre senza toccare il codice.

## Regole decise

- **Chi te la propone**: solo chi dà la missione (`QuestDefinition.giver`), se ti conosce, se non è un bambino e se il suo affetto per te è almeno `min_affection` (il numero "con te" della finestra del Tab, da -100 a 100). Per Tóni è **+5** (Giacomo, 12/12/2026: "se raggiungiamo il 5 in confidenza").
- **Nel dialogo** (`QuestTalk`): compare la riga "Ti serve una mano?". Lui spiega cosa gli serve; il giocatore risponde "Va bene, ci penso io" o "Adesso no" (lasciata stare si può richiedere). Con la missione in corso c'è la riga per tornarci sopra ("Per i porcini…"): se hai tutto la consegni, altrimenti ti dice quanti ne mancano, e se hai portato la cosa sbagliata (un falso porcino) la riconosce e la chiama per nome.
- **Passi** (`QuestObjective`): sapere un fatto (`KNOW_FACT`), avere addosso degli oggetti (`HAVE_ITEMS`, con `decoy_tag` per quelli sbagliati), avere il patentino (`HAVE_PERMIT`), tornare da chi l'ha data (`DELIVER`). Un passo può essere **facoltativo**.
- **Consegna** (`QuestRules.deliver`): gli oggetti chiesti passano a chi ha dato la missione (diventano suoi), il giocatore riceve la ricompensa (oggetti, euro), l'abitante ci guadagna in affetto (`reward_affection`, gesto `missione` di `Warmth`) e se ne ricorda (verbo `did_quest`). Se la ricompensa non entra nello zaino non succede niente e te lo dice.
- **Menu (M)**: le missioni in corso con ogni passo (✓ fatto, ○ da fare), il consiglio sotto i passi da fare, la ricompensa; sotto quelle finite. Un avviso a schermo quando ne prendi o ne finisci una. In F3 una riga "Missioni".

## La prima: i porcini di Tóni

- Tóni, il margaro, vuole **tre porcini di qualunque tipo**, purché porcini veri: *Boletus edulis*, *aestivalis*, *aereus* (nero, rarissimo) o *pinophilus*. Il porcino amaro, il porcino malefico e i porcinelli non valgono.
- **Il giocatore non conosce i funghi** (`MushroomLore`): finché non ha preso in mano la **Guida ai funghi** ogni fungo è "Fungo sconosciuto", senza nome né descrizione, nell'inventario, nelle avvertenze a schermo, nei contenitori e nelle righe del dialogo. Gli abitanti invece i funghi li conoscono: quando gli mostri, regali o consegni un fungo lo chiamano per nome.
- **La guida sta nella biblioteca del municipio**: uno scaffale di libri basso al piano terra, contro il muro di destra tra lo schedario e la scrivania del sindaco; la guida è appoggiata sopra. È **di nessuno** (si prende in prestito), così prenderla non è un furto. Basta averla presa in mano una volta: il giocatore impara `oggetto_guida_funghi` e da lì i nomi restano.
- **Il patentino** è un passo **facoltativo**: si fa dal sindaco in municipio per 30 € (`PermitTalk`, scheda 17). Senza, se l'appuntato sa che hai raccolto funghi, sono 40 € di multa (`Ordinances`).
- **Ricompensa**: una **Toma del margaro**, una forma intera (oggetto nuovo `toma_margaro`, si mangia), più affetto.

## Dove sta il codice

| Cosa | Dove |
| --- | --- |
| Modello della missione e dei passi | `sim/quests/quest_definition.gd`, `sim/quests/quest_objective.gd` |
| Stato (presa, finita) | `sim/quests/quest_log.gd`, in `WorldState.quests`, sezione di salvataggio `missioni` (61) |
| Regole (proporre, passi, consegna) | `sim/quests/quest_rules.gd` |
| Dialogo | `sim/dialogue/quest_talk.gd` (righe `QUEST_ASK`, `QUEST_YES`, `QUEST_NO`, `QUEST_TURN_IN`) |
| Funghi senza nome | `sim/nature/mushroom_lore.gd` |
| Menu (M) | `ui/quest_screen.gd`, azione `missions` in `project.godot` |
| Dati | `data/missioni/<id>.tres`, generati da `tools/build_quests.gd` |
| Battute | `tools/voci/<chi la dà>.gd`, situazioni `missione_<id>_<momento>` (momenti in `QuestTalk.MOMENTS`) |
| Guida e toma | `RICORDI` e `CATALOGO` di `tools/modelli/genera_oggetti.py`; lo scaffale in `municipio()` di `tools/modelli/edifici_paese.py` |
| Test | `tests/unit/test_quests.gd` |

## Come si aggiunge una missione

1. Una funzione in `tools/build_quests.gd` (copia `porcini_toni()`), una riga nell'elenco di `_init()`, e si rilancia: `godot --headless --path . --script res://tools/build_quests.gd`.
2. Le battute nella voce di chi la dà: in `tools/voci/<abitante>.gd`, una chiave `missione_<id>_<momento>` per ognuno dei momenti (offerta, accettata, rifiutata, promemoria, sbagliati, finita, niente_posto), poi `tools/build_voices.gd`. Senza, l'abitante dice le battute di ripiego della missione.
3. Se serve un tipo di passo nuovo (parlare con qualcuno, andare in un posto, un'ora precisa): una voce in `QuestObjective.Kind` e un caso in `QuestRules.is_done()`.
