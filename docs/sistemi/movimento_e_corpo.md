# Movimento e corpo

Regole di design già decise e dove sta il codice: spostamenti sulla navmesh, rimedi quando uno è bloccato, corpo, animazioni, oggetti di scena.
Spostato qui da `CLAUDE.md` (revisione dopo la 0.6). Chi cambia uno di questi sistemi aggiorna questo file nella stessa PR.

## Spostamenti

Dove: `actors/npc/npc_navigation.gd`, classe `NpcNavigation`, aiutante di `npc.gd`; regole pure in `sim/movement/stuck_tracker.gd`.

L'NPC segue da sé il percorso della navmesh misurando in pianta (`WAYPOINT_RADIUS` stretto: nelle porte non si tagliano le curve; sulle scale, che sono `NavigationLink3D`, non ricalcola), gira attorno agli altri con l'RVO del `NavigationAgent3D`, in un luogo si ferma al suo punto personale (`spot_near()`), e a due passi da una meta occupata conta come arrivato (`is_settled_at()`). Se non avanza, `StuckTracker` propone i rimedi a gradi (`REPATH`, `BACK_OFF`, `PASS_THROUGH`, `RESCUE`, `GIVE_UP`); alla rinuncia l'NPC chiede aiuto (situazione di frasario `bloccato`, facoltativa), `WorldState.report_stuck()` lo registra e `NpcMind.path_blocked()` gli fa scegliere altro per `BLOCKED_PATH_HOURS`. Non aggiungere salti o teletrasporti altrove: un nuovo modo di sbloccarsi è un nuovo grado lì. Gli oggetti raccoglibili stanno sullo strato di collisione 3 (`Pickup.ITEM_LAYER`): non fermano chi cammina.

## Corpo e animazioni

Giocatore e NPC sono lo stesso `Character` (stesse azioni, stesso `Inventory`). Ogni `NpcAction` ha `animation` (es. `&"intagliare"`) e facoltativo `pick_up_item` (es. `&"legna"`). **Oggetti di scena**: mentre fa un'attività l'NPC tiene in mano (o in grembo) l'oggetto che l'animazione mima: `ActivityProps.for_action()` (`sim/activity_props.gd`) lo sceglie dall'animazione (`BY_ANIMATION`: `portatile` → portatile, `zappare` → zappa...) o da `NpcAction.prop` (`ActivityProps.NONE` = niente), e non lo aggiunge se la postazione ce l'ha già sul mobile (`STATION_PROVIDES`); `Character.activity_prop` lo passa al modello, che lo mostra solo mentre fa proprio quell'animazione e intanto nasconde l'oggetto vero nella stessa mano. Come si vede e dove si aggancia sta in `actors/character/prop_models.gd`; i modelli in `assets/modelli/attivita/` (da `genera_oggetti.py`). Un'animazione nuova usata da un'attività va messa in `BY_ANIMATION` (con il suo oggetto) o in `BARE` (a mani vuote): lo controlla `test_activity_props.gd`. `test_character_animations.gd` verifica che ogni azione di ogni NPC in `data/npcs/` abbia un'animazione esistente: aggiungendo un'azione, scegline una o creane una nuova nel generatore.
