# CLAUDE.md — Pianvecchio

Istruzioni per chi (umano o Claude) lavora su questo repository. Leggile prima di toccare il codice.

## Il progetto

Gioco **Godot 4 (GDScript), low-poly, in prima persona**, ambientato in una frazione di montagna del nord Italia (*Pianvecchio*). Pochi NPC (5) simulati in profondità: bisogni, Utility AI, memoria, relazioni, voci che si propagano deformandosi, segreti, storylet. Mondo in tempo reale, tono misterioso/assurdo, sandbox sociale.

- **Design:** `docs/GDD.md` (esportato dal documento online, che resta la fonte di verità). Prima di implementare un sistema, rileggi la sezione corrispondente.
- **Architettura:** `docs/ARCHITETTURA.md` dice dove va il codice nuovo e quali regole seguire (R1–R13) perché le funzioni future non sbattano contro l'architettura. Leggilo prima di aggiungere un sistema; elenca anche i debiti tecnici noti da sistemare.
- **Utente:** scrive in italiano ed è alle prime armi con GitHub. Rispondi e spiega in italiano, con istruzioni passo passo.

## Versione e comandi

- **Godot 4.7.2** (versione ufficiale del progetto dal 30/11/2026, è quella dell'utente). I file `.uid` accanto agli script si committano. Se nel tuo ambiente c'è un'altra versione, scarica quella giusta:
  `curl -sSL -o godot.zip https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip && unzip -q godot.zip`
- Prima esecuzione headless (genera la cache delle classi in `.godot/`):
  `godot --headless --path . --import`
- **Test:** `godot --headless --path . --script res://tests/run_tests.gd` (esce con 0 se tutto passa). La CI (`.github/workflows/tests.yml`) esegue lo stesso comando su ogni PR.
- **Controllo di avvio** (lo fa anche la CI): `tools/ci/controlla_avvio.sh percorso/di/godot` importa, fa girare la scena del paese e fallisce se compaiono errori di script.
- Avvio del gioco: `godot --path .` (scena principale `res://world/test_scene.tscn`).

## Architettura (regola d'oro)

**La simulazione vive in `sim/` ed è separata dalle scene.**

| Cartella | Cosa contiene | Regole |
| --- | --- | --- |
| `sim/` | Logica pura: `NpcMind`, `Need`, `Memory`, `MemoryStore`, `Relationship`, `Secret`, `NpcAction`, `Consideration`, `Storylet`, `RumorExchange`, `DirectorLogic`, `GameTime`, `WorldContext`, `PlaceInfo`, `dialogue/` (`DialogueLine`, `PhraseBook`, `PlayerTalk`, `DialogueChoice`, `DialogueMenu`, `DialogueSession`, `MemoryText`), `AgentState` (parte comune giocatore/NPC: id, inventario, cosa tiene in mano principale/secondaria e lo zaino sulla schiena), `inventory/` (`Inventory`, `ItemInstance`, `ItemDefinition`, `ItemRegistry`), `locks/` (`LockDefinition`, `LockRegistry`, `LockRules`: serrature, chiavi, scasso), `world/` (`TerrainZones`: zone della valle, quote, torrente, alberi vicini, letti da `data/terreno/valle.json`), `nature/` (`NatureSpecies`, `Habitat`, `ForageLogic`, `NatureCalendar`, `AgentCondition` + `FoodEffects` per gli avvelenamenti, `AnimalDefinition`, `AnimalBrain`) | Solo `RefCounted`/`Resource`. **Mai** `Node`, `get_tree()`, autoload o `randf()` globale: la casualità passa da `ctx.rng` / un `RandomNumberGenerator` passato come argomento, così i test sono deterministici. |
| `autoload/` | `GameClock`, `WorldState`, `RumorBus`, `Director`, `SaveSystem`, `Audio` (suoni guidati dagli eventi, agganci `play_at` / `attach_loop`, vedi `docs/AUDIO.md`) | Sottili: tengono lo stato condiviso, emettono segnali e chiamano la logica di `sim/`. Niente regole di gioco complesse qui. |
| `actors/` | Corpi: `animal/` (`Animal`: corpo semplice degli animali, cervello in `sim/nature/animal_brain.gd`), `character/` (`Character`, base comune con movimento, azioni fisiche e inventario; `CharacterModel`, omino low-poly animato), `player/` (`player.gd` estende `Character`, cervello = input), `npc/` (`npc.gd` estende `Character`, cervello = `mind.current`) | Niente decisioni sociali: solo movimento, animazione, percezione, input. Una nuova azione fisica va in `Character`, così la sanno fare sia il giocatore sia gli NPC. |
| `data/` | `.tres` modificabili dall'editor: `npcs/*.tres` (`NpcDefinition`), `dialogue/*.tres` (`PhraseBook`), `items/*.tres` (`ItemDefinition`), `locks/*.tres` (`LockDefinition`: una per serratura), `natura/*.tres` (`NatureSpecies`: dove e quando nasce un fungo/fiore/frutto e cosa fa se mangiato), `animali/*.tres` (`AnimalDefinition`), `storylets/*.tres` | Contenuto, non codice. Un nuovo NPC = un nuovo `.tres`, non una nuova classe. |
| `world/` | Scene di livello (`test_scene.tscn` = paese + giocatore + NPC; `paese.tscn` generata da `tools/modelli/genera_paese.py`: valle, case, piazza, luoghi; `navigazione.gd` cuoce la navmesh all'avvio), `place_marker.gd`, `day_night.gd`, `items/` (`Pickup` + scene degli oggetti raccoglibili, `item_spawner.gd` per le fonti che si riformano, anche funghi e fiori con `species_pool`), `natura.tscn` (bosco dei funghi `nature/bosco_natura.gd` + animali), `nature/nature_world.gd` (ponte tra `TerrainZones`/orologio e `sim/nature/`), `anteprima_natura.tscn` | I luoghi si registrano con un `Marker3D` + `place_marker.gd` (`place_id`, `tags` come `&"acqua"`, orari di apertura). |
| `ui/` | `debug_overlay` (F3: compatta → completa → nascosta), `dialogue_box` (dialoghi), `inventory_screen` (Tab, figlio del giocatore; anche i contenitori), `item_inspector` (vista 3D di un oggetto) e in futuro taccuino | La modalità debug è uno strumento di design: aggiornala quando aggiungi un sistema. |
| `tests/` | `run_tests.gd` (runner), `test_case.gd` (base), `unit/test_*.gd` | Nessun addon. Ogni metodo `test_*` gira su un'istanza nuova. |
| `assets/audio/` | `.wav` generati da `tools/audio/genera_suoni.py` (id = nome del file, varianti `nome_1`, `nome_2`) | Non modificarli a mano: rigenerali. Le regole pure dell'audio stanno in `sim/audio/`. |
| `assets/modelli/` | `.glb` low-poly generati + `palette.png` (unica texture condivisa) | Non modificarli a mano: rigenerali con `tools/modelli/`. Vedi `docs/MODELLI.md`. |
| `tools/` | Strumenti di sviluppo: Python per generare i modelli (`tools/modelli/`, non caricato da Godot), `build_character_model.gd` (genera `character_model.tscn`), `animation_gallery.tscn` (tutte le animazioni in fila, F6) | Rigenerare un modello sovrascrive i ritocchi fatti a mano o nell'editor. |
| `docs/` | `GDD.md`, `MODELLI.md` e altra documentazione | |

Flusso a runtime: `GameClock` fa scorrere il tempo (1 min reale = 1 ora di gioco) → `WorldState` fa i tick cognitivi sfalsati (0,5–2 s reali) di ogni `NpcMind` → il nodo `Npc` cammina verso `mind.current.target_place` seguendo la navmesh del paese (`NavigationAgent3D`) e segnala l'arrivo con `WorldState.set_npc_place()` → `TalkAction` emette `talked_with` → `RumorBus.conversation()` → `RumorExchange.exchange()`. `Director` controlla gli storylet a ogni ora.

## Convenzioni di codice

- GDScript con **tipizzazione statica** ovunque (`var x: float`, `-> void`, `:=`). Indentazione con **tab**.
- Nomi di classi, variabili e funzioni **in inglese** (`NpcMind`, `emotional_weight`); **commenti, docstring (`##`) e testi a schermo in italiano**.
- Id di contenuto come `StringName` in minuscolo con underscore, in italiano: `&"ernesto"`, `&"casa_ernesto"`, `&"fame"`, `&"miniera_1974"`.
- Le chiavi dei `Dictionary` letti da `.tres` possono arrivare come `String`: normalizza con `StringName(key)`.
- Le risorse in `data/` sono modelli condivisi: una mente viva ne fa una copia (`NpcMind.from_definition()` duplica). Non modificare a runtime una risorsa caricata.
- Lascia i punti non ancora fatti come `# TODO(milestone N): ...` con il numero della milestone del GDD.
- Le azioni sono generiche e guidate dai dati (`NpcAction` con `target_place`, `satisfies`, `considerations`, `routine_bonus`). Crea una sottoclasse solo se serve un comportamento nuovo (come `TalkAction`).

## Sistemi NPC: regole di design già decise

- **Bisogni** (0..100, 100 = soddisfatto): fame, sete, energia, igiene, socialità, divertimento, scopo (sentirsi utili: lavoro, progetti). Ogni `Need` ha un `weight` nella soddisfazione.
- **Soddisfazione** (`NpcMind.satisfaction`): umore generale, insegue lentamente la media pesata dei bisogni, con penalità per ogni bisogno sotto 20. Controlla gli altri sistemi tramite `satisfaction_factor()` (voglia di raccontare voci) e le condizioni delle frasi. Nuovi sistemi che dipendono dall'umore devono leggere questo valore.
- **Acqua**: "bere" usa `target_tag = &"acqua"`: va alla fonte APERTA più vicina, preferendo quella di casa (`home_preference`). Fonti: fontanella di casa, fontana pubblica in piazza, bancone dell'osteria (gratis, solo negli orari di apertura).
- **Calendario**: giorno 1 = lunedì 1 ottobre, anno di 12 mesi da 30 giorni (`GameTime.weekday()`, `season()`, `date_string()`). Le azioni per giorno usano `WeekdayConsideration` (0 = lunedì).
- **Casa** (`sim/household.gd`, `NpcMind.household`, `WorldState.households`): dispensa (`uses_pantry` consuma, `restocks_pantry` riempie, `PantryConsideration` per la spesa), luci, porta chiusa a chiave secondo `KeyHabit` (aperta di giorno / sempre chiusa / chiave sotto lo zerbino), `spare_key_spot` = dove sta la chiave di scorta. Le porte vere leggono `door_locked` e `can_open()`. I luoghi hanno `owner_id`: con `target_tag` un NPC usa solo luoghi pubblici o propri (`OwnerFilter.ANY`), `OWN` per il letto, `OTHERS` per le visite.
- **Interruzioni**: un bisogno sotto 15 interrompe un'azione lunga interrompibile che non lo soddisfa. Dormire non è interrompibile.
- **Corpo e animazioni**: giocatore e NPC sono lo stesso `Character` (stesse azioni, stesso `Inventory`). Ogni `NpcAction` ha `animation` (es. `&"intagliare"`) e facoltativo `pick_up_item` (es. `&"legna"`). `test_character_animations.gd` verifica che ogni azione di ogni NPC in `data/npcs/` abbia un'animazione esistente: aggiungendo un'azione, scegline una o creane una nuova nel generatore.
- **Oggetti**: il tipo è un `ItemDefinition` in `data/items/<id>.tres` (nome, peso, scena, tag); ogni oggetto del mondo è un'istanza unica (`ItemInstance`) con id dato da `WorldState.items` (`ItemRegistry`), proprietario, stato e storia. Si spostano solo con `Inventory.transfer()` / `Inventory.consume()`. Un oggetto nel mondo è un `RigidBody3D` con `world/items/pickup.gd` e `definition` impostata. L'inventario sta nell'`AgentState` (in `sim/`, registrato in `WorldState.agents`): il corpo `Character` ne tiene solo il riferimento, la mente dell'NPC lo vede (`mind.agent`). Le azioni possono usare oggetti: `pick_up_item` + `pick_up_limit`, `consumes_item` (Ernesto intaglia la legna che raccoglie).
- **Inventario a caselle e mani**: senza zaino si hanno `AgentState.BASE_SLOTS` caselle e `BASE_WEIGHT` kg; uno zaino (`ItemDefinition.extra_slots` / `extra_weight`, es. `data/items/zaino.tres`) indossato sulla schiena li aumenta. Tre posti (`AgentState.SLOT_MAIN`, `SLOT_OFF`, `SLOT_BACK`): un oggetto sta in un posto solo, solo gli zaini vanno sulla schiena, uno zaino pieno non si toglie. Si impugna con `Character.equip(item, slot)` (vale per giocatore e NPC); il modello mostra l'oggetto nei punti d'aggancio `Presa`, `PresaL`, `Schiena`. Il giocatore lo fa dalla finestra Tab (`ui/inventory_screen.gd`), che blocca i comandi con `player.lock_controls(&"inventario", true)`.
- **Chiavi e serrature**: ogni serratura è un `LockDefinition` in `data/locks/<id>.tres` (proprietario, luogo, chiusa all'inizio, difficoltà); lo stato vivo è in `WorldState.locks` (`LockRegistry`: `is_locked`, `set_locked`, `can_unlock(agent, id)`, `is_broken`). Un id mai registrato è una porta senza serratura. Una chiave è un `ItemDefinition` con `opens_lock` (`data/items/chiave_<lock_id>.tres`); una copia l'ha il proprietario (`NpcDefinition.starting_items` / `Character.starting_items`), l'altra è in un contenitore di casa. Porte e contenitori (scene del thread dei modelli) hanno `lock_id`; i contenitori si registrano con `WorldState.register_container(id, inventory, place_id, owner_id)` (l'`Inventory` ha owner_id = id del contenitore) e si aprono con `Player.show_container()`. Le azioni sono in `Character` (valgono per tutti): `use_lock(target)` (tasto F) chiude/apre con la chiave, scassina con un attrezzo di `LockRules.PICK_TOOLS` o forza con uno di `LockRules.FORCE_TOOLS`; `copy_key()` vicino a un luogo con tag `&"fabbro"`. Scasso e forzatura fanno rumore (`WorldState.make_noise`): chi è nel raggio ricorda "qualcuno ha forzato la serratura". Un NPC a casa si accorge delle sue chiavi mancanti (`LockRules.missing_keys`, verbo `&"missing_key"`).
- **Frasi**: frasario comune `data/dialogue/base_phrases.tres` valido per ogni NPC, più un frasario per NPC (`NpcDefinition.phrase_book`). Le frasi più specifiche (NPC, umore, ora, affetto, personalità) vincono su quelle generiche. Situazioni: `saluto`, `chiacchiera`, `lamentela`, `occupato` più quelle delle risposte nel dialogo (`come_va`, `cosa_fai`, `voce`, `niente_voci`, `confidenza`, `offeso`, `congedo`). Per aggiungere frasi si modifica il `.tres`, non il codice. Una frase può richiedere un ricordo (`remembers_verb`, es. `&"insulted"`).
- **Dialogo**: E su un NPC apre `ui/dialogue_box` (creata da codice, non va messa nelle scene). La conversazione è `DialogueSession` (`sim/dialogue/`): battuta dell'NPC → risposte del giocatore (`DialogueChoice` in `data/dialogue/scelte_base.tres`, con affetto minimo, effetti sulla relazione e fatti da ricordare) → risposta dell'NPC dal frasario. I fatti passano da `RumorBus.report()`. Gli aumenti di affetto da chiacchiere passano da `PlayerTalk.gain_affection()` (al massimo uno ogni `AFFECTION_COOLDOWN_HOURS`); le diminuzioni valgono sempre. Il giocatore si blocca con `player.lock_controls(&"dialogo", true)` e gira la visuale con `face_point()`.

## Test

- Ogni modifica a `sim/` deve avere o aggiornare un test in `tests/unit/`. Pattern: costruisci a mano `NpcMind` / `WorldContext`, usa `seeded_rng()`, simula ore di gioco con `mind.tick()`.
- `test_ernesto_day.gd` simula due giornate di Ernesto: se cambi i parametri in `data/npcs/ernesto.tres`, rilancialo.
- Prima di aprire una PR: import headless + test verdi + `tools/ci/controlla_avvio.sh percorso/di/godot` (carica ogni script e scena come l'editor e fa partire il paese: scopre errori di parsing, classi o autoload mancanti). La CI fa le stesse cose con Godot 4.7.2. L'errore `Parameter "m" is null` da `mesh_get_surface_count` in headless è innocuo (CSG col renderer fittizio).

## Lavorare con Git e le PR

- Lavora su un branch, mai direttamente su `main`. Una PR per argomento.
- Descrizione della PR **in italiano**, con una sezione "Come provarla" passo passo pensata per un principiante (aprire Godot, importare, premere Play, cosa guardare).
- Non committare `.godot/` (è nel `.gitignore`).
- Le scene `.tscn`/`.tres` si possono scrivere a mano, ma verifica sempre che Godot le carichi.
- **Ogni PR aggiorna `CHANGELOG.md`**: una riga per novità in cima, sotto "In arrivo", nella sezione del sistema giusto, con il numero della PR. Ricorda nella risposta all'utente di aggiornare anche il registro online (link in testa a `CHANGELOG.md`).

## Stato attuale (aggiornalo quando cambia)

- Milestone 1 (fondamenta) impostata: controller FPS, scena greybox, orologio, giorno/notte.
- Milestone 2 avviata: tutti e 5 gli NPC (`data/npcs/*.tres`, i quattro nuovi generati da `tools/build_npcs.gd`) con 7 bisogni, soddisfazione, utility e routine diverse per giorno della settimana; camminano sulla navmesh del paese e salgono le scale (`NavigationLink3D` in `paese.tscn`) fino al letto. `test_village_day.gd` simula una settimana di tutto il paese.
- Frasi di base e dialogo a scelta multipla attivi (E su un NPC: camera bloccata, finestra con risposte numerate). Mancano: argomenti legati ai segreti e agli storylet, regali, risposte specifiche per NPC (`DialogueMenu` per NPC).
- Corpo low-poly animato condiviso da giocatore e NPC (fermo, cammina, corsa, accovacciato, salto, raccogliere + un'animazione per ogni azione di Ernesto). Raccogliere (E) e posare (G) oggetti con inventario a peso e caselle; finestra dell'inventario (Tab) con mano principale, mano secondaria e zaino che aggiunge caselle (anche gli NPC mostrano cosa hanno in mano e lo zaino). Chiavi in due copie per casa, porte e contenitori chiusi a chiave, scasso e forzatura rumorosi, finestra dei contenitori, vista 3D degli oggetti. Mancano: lancio, trascinare gli oggetti tra le caselle, bisogni del giocatore.
- Modelli 3D generati da codice (`tools/modelli/`, vedi `docs/MODELLI.md`): sei case visitabili e arredate dentro, osteria "Al Cervo", chiesetta con campanile, fontana, miniera, fermata, valle con terreno, strade, bosco, montagne e arredo della piazza. Tutto montato nella scena di gioco tramite `world/paese.tscn`, con i luoghi degli NPC dentro le case.
- Case vive: porte apribili (`world/porta.gd`, classe `Door`, gruppo `porte`; gli NPC con la chiave le aprono da soli), contenitori pieni (`world/contenitore.gd`, classe `ItemContainer`, scene in `world/contenitori/`, contenuto in `CONTENUTI` di `genera_paese.py`), vetri accesi di notte (`world/luci_casa.gd`), cantina di Ernesto nel sottoscala con la botola sigillata, banco del fabbro alla miniera.
- Valle a zone (`tools/modelli/valle.py` → `data/terreno/valle.json`, letto da `TerrainZones`): torrente, fasce di quota con latifoglie in basso e conifere in alto, cascina con pascoli, mucche e capre (ancora ferme).
- Oggetti: 28 oggetti raccoglibili (`assets/oggetti/` + tipi in `data/items/`, generati da `tools/modelli/genera_oggetti.py`), mani in prima persona (`actors/player/hands.gd`) che mostrano e usano l'oggetto equipaggiato: armi bianche, pistola e fucile funzionanti (`sim/items/`, `data/armi/`), cibo che si mangia. Anteprima `world/anteprima_oggetti.tscn`.
- Audio semplice generato da codice (`docs/AUDIO.md`): ambiente giorno/notte, campana, passi per superficie, armi, fontana; agganci pronti per porte e animali.
- Natura (`tools/modelli/genera_natura.py` è l'unica fonte dei dati: specie, modelli, animali): 26 funghi piemontesi + castagne, mirtilli, fragoline e fiori d'alta quota, che nascono per mese, quota, alberi ospiti, torrente e pascolo; effetti se mangiati (`AgentCondition`, schermo in `ui/condition_overlay.gd`); animali semplici con bottino, cane di Ottavio e maiale da tartufi di Ernesto. Mancano: cucinare (chiodini), cure, salute del giocatore oltre i funghi, NPC che cercano funghi.
- Solo stub: percezione, compressione dei ricordi, deformazione dei dettagli delle voci, segreti dinamici, storylet concreti, salvataggio, taccuino, dialoghi.
