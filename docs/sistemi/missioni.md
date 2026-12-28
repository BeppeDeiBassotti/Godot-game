# Missioni

Un abitante, quando gli piaci abbastanza, ti chiede una mano: una **missione** con dei passi, una ricompensa e le sue battute. Il menu delle missioni si apre con **M**. Ci sono due tipi di missione: quelle **a consegna** (i porcini di Tóni: porti le cose e prendi la ricompensa) e quelle **con i finali** (le cinque sui segreti del paese, dal 28/12/2026: scopri una cosa e decidi tu cosa farne, e ogni scelta lascia qualcosa di diverso nel paese). Il sistema è fatto per aggiungerne altre senza toccare il codice.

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

## Le missioni con i finali (28/12/2026)

Chieste dall'utente il 28/12/2026: "quattro o cinque, legate ai segreti del paese, con scelte che pesano e più modi di finirle". Non inventano niente: ognuna parte da un segreto della storia approvata (`docs/storia/segreti.md`) e dalle sue leve, e dove c'è già una scena scritta a mano la usa.

**Come funzionano**

- Chi la dà la propone come le altre (affetto, più le condizioni `offer_when` e, se c'è, una missione da finire prima: `after`). Una proposta alla volta per abitante. Una missione **non viene proposta se un suo finale che si chiude da solo vale già** (la scena è già finita così, la denuncia è già fatta): si chiuderebbe appena usciti dal dialogo, con il premio, senza aver fatto niente (`QuestRules.can_offer`).
- I passi sono **condizioni** (`QuestObjective.Kind.WHEN`, le stesse `SceneGate` delle scene scritte a mano): un indizio trovato, quanto sai di un segreto (1 sospetto, 2 lo sai, 3 hai la prova), una scena finita in un certo modo. L'ultimo passo è sempre **la scelta** (`DECIDE`).
- Una missione ha **più finali** (`QuestEnding`, almeno tre). Due tipi:
  - **detto a qualcuno**: quando le condizioni valgono, parlando con quell'abitante compare la riga ("Il dottore bara. Il mazzo è segnato."). Sceglierla chiude la missione: lui risponde con la sua battuta e partono le conseguenze. Lo stesso segreto si può portare a persone diverse, ed è lì la scelta: a chi ha chiesto, al colpevole, a chi lo racconta a tutti.
  - **da sola**: si chiude quando succede una cosa (una scena scritta a mano finisce in un certo modo, una denuncia all'appuntato presa sul serio). Si controlla alla fine di ogni dialogo, di ogni scena e a ogni ora.
- Le **conseguenze** sono le stesse richieste delle scene (`SceneEffect`: chi viene a saperlo, stima e fiducia, liti tra due abitanti, patti di silenzio o di ricatto, soldi, oggetti, cose che arrivano giorni dopo) e passano dalle stesse porte (`WorldScenes.carry_out`, R6). Da lì voci, stima, legge e `SecretAftermath` fanno il resto come per ogni altro fatto.
- Se non c'è più nessuno con cui chiuderla (morti, partiti) la missione è **persa** (`QuestLog.LOST`).
- Nel menu (M) una missione finita mostra **com'è finita** e due righe su cosa è rimasto. L'avviso a schermo dice il nome del finale. Il finale si salva con la missione.

**Le cinque missioni**

| Missione | Chi la dà | Segreto | Finali |
| --- | --- | --- | --- |
| **La posta che non arriva** (`posta_di_toni`) | Tóni, dopo i porcini, affetto +10 | Le lettere di Tóni nel fienile di Ottavio (O2) | Dirlo a Tóni (guerra tra i due) · portargli il sacco dicendo chi è stato, o tacendo (scene "Ginevra dice di no" e "Tre anni di posta") · lasciare che lo porti su Ottavio · dire a Tóni che non c'è niente |
| **C'è posta per la maestra** (`lettera_della_maestra`) | Chiara, affetto +8 | Il trasferimento (Ch1): Rosa tiene la lettera nel cassetto | Dirlo a Chiara (scena "La posta di oggi": parte per Torino e la scuola chiude, resta, ci pensa) · dirglielo dopo, se la scena è già passata · mettersi d'accordo con Rosa per 40 € |
| **Le carte del giovedì** (`carte_del_giovedi`) | Gigi, affetto +8 | Il mazzo segnato del dottore (Et3) e l'incasso che Gigi si gioca (G2) | Dirlo a Gigi (lite, 25 €) · far ridare i soldi al dottore senza che Gigi lo sappia · fare a metà col dottore (ricatto) · dire a Rosa dove finisce l'incasso |
| **Il ditale d'argento** (`cose_sparite`) | Ines, affetto +6 | La gazza di Michele (Mi1) | Dirlo a Ines · accordarsi con Michele, che riporta tutto di notte e ti dice una frase intera · raccontarlo a Rosa, cioè a tutto il paese |
| **Troppo pulita** (`il_cuoco`) | L'appuntato, affetto +10 | Il laboratorio della miniera | Denunciare tutti e tre («Quello che so…» con l'appuntato) · denunciare solo Ernesto per la roba a Bill · mandare l'appuntato a guardare la fermata · entrare nel giro (scena "Il quarto uomo") |

Scelte fatte senza chiedere all'utente (sono dati, si cambiano in `tools/build_quests.gd`): quali cinque segreti, le soglie di affetto, i premi (toma, libro, minestra, da 15 a 60 €), i numeri di stima e fiducia. Il laboratorio come posto non serve a nessuna delle cinque. La missione della miniera non si chiude se ricatti i tre: resti libero di denunciarli dopo.

## Dove sta il codice

| Cosa | Dove |
| --- | --- |
| Modello della missione e dei passi | `sim/quests/quest_definition.gd`, `sim/quests/quest_objective.gd` |
| I finali e i loro valori | `sim/quests/quest_ending.gd`, `sim/quests/quest_facts.gd` (gli stessi valori delle scene, più le denunce: `SceneGate.DENOUNCED`) |
| La colla nel paese | `autoload/world_quests.gd` (`WorldState.quest_works`): conseguenze, chiusure da sole, missioni perse, riga nel registro (F4) |
| Stato (presa, finita, come) | `sim/quests/quest_log.gd`, in `WorldState.quests`, sezione di salvataggio `missioni` (61) |
| Regole (proporre, passi, consegna) | `sim/quests/quest_rules.gd` |
| Dialogo | `sim/dialogue/quest_talk.gd` (righe `QUEST_ASK`, `QUEST_YES`, `QUEST_NO`, `QUEST_TURN_IN`, e `QUEST_END` per i finali) |
| Funghi senza nome | `sim/nature/mushroom_lore.gd` |
| Menu (M) | `ui/quest_screen.gd`, azione `missions` in `project.godot` |
| Dati | `data/missioni/<id>.tres`, generati da `tools/build_quests.gd` |
| Battute | `tools/voci/<chi la dà>.gd`, situazioni `missione_<id>_<momento>` (momenti in `QuestTalk.MOMENTS`) |
| Guida e toma | `RICORDI` e `CATALOGO` di `tools/modelli/genera_oggetti.py`; lo scaffale in `municipio()` di `tools/modelli/edifici_paese.py` |
| Test | `tests/unit/test_quests.gd`, `tests/unit/test_quest_endings.gd` (i dati stanno in piedi: ogni segreto, indizio, scena e finale nominato esiste), `tests/soak/missioni_a_bivi.gd` sulla scena vera (in CI con `tools/ci/missioni_a_bivi.sh`) |

## Come si aggiunge una missione

1. Una funzione in `tools/build_quests.gd` (copia `porcini_toni()`), una riga nell'elenco di `_init()`, e si rilancia: `godot --headless --path . --script res://tools/build_quests.gd`.
2. Le battute nella voce di chi la dà: in `tools/voci/<abitante>.gd`, una chiave `missione_<id>_<momento>` per ognuno dei momenti (offerta, accettata, rifiutata, promemoria, sbagliati, finita, niente_posto), poi `tools/build_voices.gd`. Senza, l'abitante dice le battute di ripiego della missione.
3. Per una missione **con i finali** copia `carte_del_giovedi()`: i passi con `step(id, testo, consiglio, [condizioni])`, in fondo `decide(…)`, e i finali con `ending(id, titolo, abitante, riga del giocatore, [condizioni], battuta, epilogo, [conseguenze])`. Abitante vuoto = si chiude da sola. Le battute di un finale si possono scrivere anche nella voce dell'abitante: situazione `missione_<id>_fine_<finale>`.
4. Se serve un tipo di passo nuovo (parlare con qualcuno, andare in un posto, un'ora precisa): una voce in `QuestObjective.Kind` e un caso in `QuestRules.is_done()`.
