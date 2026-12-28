# Animali e uccelli

Regole di design già decise e dove sta il codice: il cervello delle bestie, le carezze, gli uccelli sugli alberi.
Chi cambia uno di questi sistemi aggiorna questo file nella stessa PR. Le bestie con un nome e un padrone
(`AnimalRegistry`, la capra che segue sempre il margaro) stanno in `regista.md`; ferirle o ucciderle in `combattimento.md`.

## Bestie

Il tipo è un `AnimalDefinition` (`data/animali/<id>.tres`, generato da `tools/modelli/genera_natura.py`, lista `ANIMALI`:
un animale nuovo è una riga lì). Il cervello è `AnimalBrain` (`sim/nature/animal_brain.gd`, logica pura): gironzola,
fermo, dorme, scappa, segue il padrone, carica, morto. Il corpo è `Animal` (`actors/animal/animal.gd`): gli passa chi
gli fa paura (il personaggio più vicino, se si avvicina **accovacciato** lo spaventa da metà distanza:
`AnimalBrain.threat_crouching`, `CROUCH_FLEE`) e segue `brain.target`.

### Modelli, scheletro e fantoccio

Uno stile solo (richiesta dell'utente, 28/12/2026): sagome organiche a facce piane e poche tinte, quello dei modelli
**CC0 di Quaternius** (Farm Animals Pack) scelti il 07/12/2026 per mucca, maiale, pecora e cavallo. Cinghiale, lepre,
gatto, cane e le due capre li genera `tools/modelli/bestie.py` nello stesso stile, con la pelle e lo scheletro (si
rigenerano con `python3 tools/modelli/genera_natura.py`). Gli FBX li scarica `tools/modelli/importa_cc0.py` (crediti
in `docs/CREDITI_MODELLI.md`); una riga di `ANIMALI` con `cc0={"file": ..., "scala": ...}` fa scrivere la scena
`<id>.tscn` che li gira verso −Z e li porta alla misura.

Tutte le bestie hanno ossa con gli stessi nomi (`Body`, `Neck`, `Head`, `Tail1`, `FrontUpLeg.R`, `FrontLowLeg.R`,
`BackUpLeg.L`…; `.R` sta a +X). Da qui:

- **Passi** (`AnimalGait`, `actors/animal/animal_gait.gd`): le animazioni che il modello non ha (fermo, passo, corsa)
  si costruiscono al caricamento ruotando le ossa delle zampe. Mucca e cavallo tengono le loro. `AnimalAnim` sceglie
  quale suonare dalla velocità.
- **Fantoccio** (`AnimalRagdoll`, `actors/animal/animal_ragdoll.gd`): da morta la bestia cade con un pezzo rigido per
  tronco, collo, testa, coda e mezze zampe (stesso livello fisico del fantoccio degli abitanti), spinta dalla parte del
  colpo e rovesciata su un fianco. Il nodo `Animal` segue il tronco. Le ossa restano attaccate anche se un giunto si
  stacca, così il modello non si allunga mai.

Un animale nuovo: una riga in `ANIMALI` e la sua forma in `bestie.SPECIE`. Prove: `tests/unit/test_animal_models.gd`
e `tests/soak/animali_fantoccio.gd` (`tools/ci/animali_fantoccio.sh`).

## Il padrone e la sua bestia

Regole in `sim/combat/animal_harm.gd`, stato in `AnimalRegistry` (salvato).

- **Guaito**: ogni bestia colpita fa lo stimolo `guaito` (`WorldState.noise_made`, raggio `YELP_RADIUS` 22 m): chi sente si gira (`Reflex.KINDS`), uno va a vedere (`Investigate.CHECKS`).
- **Uccisa vicino al padrone**: il registro ricorda dove è morta (`dead_at`); il padrone sveglio entro `NOTICE_METERS` la trova anche se non ha visto chi è stato (`notice_dead` con la posizione), oltre che tornando a casa.
- **Ferita di nascosto**: `wound_unseen` nel registro; il padrone la scopre quando è dove sta la bestia (`notice_hurt`): umore giù e ricordo «qualcuno ha ferito una mia bestia».
- **Il collare**: se il padrone vede qualcuno con in mano il collare di una sua bestia che non sapeva morta, capisce insieme che è morta e chi è stato (`notice_collar`).
- **Le parole**: quando il padrone sa che la bestia è morta, le frasi che la nominano restano fuori (`AnimalHarm.PET_WORDS` → `NpcMind.mourned_words` → `PhraseBook.pick` e le chiuse della voce). Una bestia nuova con un nome aggiunge la sua riga a `PET_WORDS`.
- **Le azioni**: un'azione che si fa con una bestia (`NpcAction.needs_animal`, in `tools/build_npcs.gd` con `with_animal(...)`) non si fa più se è morta.

- **Un ricordo per bestia**: `Memory.key()` comprende `about`, così due bestie dello stesso padrone non si fondono in un ricordo solo.
- **Il guaito della propria bestia**: `WorldCombat.yelp_owner()` dice a `NpcInvestigate` che chi sente è il padrone; `Investigate.role(..., own)` lo manda sempre a vedere (`Role.GO`).
- **Parlarne da morta**: un argomento la cui domanda o risposta nomina la bestia che il padrone sa morta (`PhraseBook._mourned`) risponde con la situazione `bestia_morta` (ripiego in `AnimalHarm.LINES`).
- **Bestie di nessuno con un nome** (il gatto della piazza, `MemoryText.STRAYS`): registrate con `animal_id` senza padrone; ammazzarle davanti a qualcuno è un fatto `killed_animal` senza oggetto, peso `AnimalHarm.WEIGHT_STRAY`.
- **Nel registro della partita**: segnale `WorldState.animal_hit_reported` (chi, quale bestia, uccisa o ferita, chi ha visto).

## Carezze

Regola (utente, 02/12/2026): gli animali si possono accarezzare.

- Si guardano e si preme **E**: il suggerimento è "E: accarezza il gatto" (`AnimalDefinition.pet_name`). Solo le bestie
  con una `pet_reaction` si lasciano toccare: gatto, cane di Ottavio, maiale di Ernesto, mucche, capre, pecore, cavallo. Cinghiali e
  lepri sono selvatici: niente suggerimento, e scappano prima che tu arrivi.
- `AnimalBrain.pet(now, rng)` → `PetResult`: `ACCEPTS` (si ferma qualche secondo, anche se dormiva, e per
  `CALM_HOURS` non scappa più da chi gli passa vicino), `SHIES` (stava scappando, caricava, o è stata ferita da meno di
  `WARY_HOURS`: si scansa di un paio di metri), `NO` (selvatica o morta). Un colpo cancella la calma.
- Il corpo mostra la reazione sopra la testa per tre secondi ("Il gatto fa le fusa", "Otto scodinzola
  tutto contento"), si gira verso chi lo accarezza, fa il verso `pet_sound` (o il suo `sound`; il gatto `fusa`) e un
  piccolo sussulto del modello.
- Il gatto scappa a 2,5 m: per accarezzarlo bisogna avvicinarsi accovacciati.
- La calma è uno stato di pochi minuti come il resto del cervello delle bestie: non si salva.

## Uccelli sugli alberi

Regola (utente, 02/12/2026): gli uccelli stanno vicino agli alberi, non devono sembrare attaccati al giocatore.

Gli uccelli si sentono e basta (non hanno un corpo). `BirdSong` (`sim/audio/bird_song.gd`, logica pura) sceglie fino a
`MAX_PERCHES` alberi veri intorno a chi ascolta (da `TerrainZones.trees_near()`, entro `HEAR_RADIUS`), uno ogni
`TREES_PER_PERCH` alberi, mai più vicino di `SETTLE_MIN` a nessuno; da lì cantano (`cinguettio`, posizionato in cima
all'albero). Se qualcuno (giocatore o abitante) arriva entro `SHY_RADIUS` dall'albero lo stormo si alza (`frullo`) e
quell'albero resta vuoto per `FLED_COOLDOWN` secondi. Se ti allontani gli uccelli restano dove sono e semplicemente non
si sentono più. Di notte dormono. Il coro di fondo `amb_uccelli` (senza posizione) è forte solo nel bosco fitto
(`BirdSong.bed_amount()`, passato a `SoundRules.ambience_mix(ora, alberi)`): in piazza quasi non c'è.
Il nodo è `AudioBirds` (`autoload/audio_birds.gd`, aiutante dell'autoload `Audio`), che ogni mezzo secondo chiede a
`BirdSong` e fa suonare. È solo audio: non si salva.


## Funghi, fiori e frutti nel salvataggio

Le fonti che si riformano (`world/items/item_spawner.gd`, gruppo `fonti`: punti del bosco `bosco_natura.gd`, legna) salvano il loro stato con `SpawnerState` (`sim/nature/spawner_state.gd`): i pezzi rimasti (scena, posto, età) e le ore dall'ultima nascita. Sezione `fonti` (ordine 96) di `SaveSystem`, chiave = percorso della fonte nella scena. Il bosco nasce due fotogrammi dopo la scena, quindi lo stato non ancora usato aspetta in `item_spawner.pending` e la fonte lo prende appena nasce (scartato dopo 10 s). I pezzi delle fonti non sono nella sezione `oggetti_a_terra`. Un salvataggio senza la sezione lascia le fonti come nascono.


## Cavalcare il cavallo

Regola dell'utente (12/12/2026): il cavallo si monta **solo con la sella**, e la sella sta soltanto nella cascina.

- **La sella** è un oggetto (`data/items/sella.tres`, modello `sella()` in `tools/modelli/genera_oggetti.py`, 7 kg, `volume` fissato a 30 l in `VOLUME_FISSO` così sta in tasca): sta sulla mangiatoia in fondo alla stalla della cascina (`sella_cascina` in `world/paese.tscn`, messa dal generatore del paese). Non ha un padrone, come il resto della cascina: se il paese avrà un proprietario della cascina, basta `owner_id` sul nodo e il furto lo gestiscono le regole che già ci sono. Il fienile vero e proprio (il piano di sopra) non ha scale: per ora la sella sta al piano terra.
- **E sul cavallo** (`RideRules.action`, `Animal.interact`): senza sella lo accarezzi (il suggerimento aggiunge «serve una sella per montarlo»); con la sella in tasca gliela metti (l'oggetto sparisce dalle tasche con `Inventory.consume`, il fatto sta nel registro: `AnimalRegistry.set_saddled`, salvato con `animals`) e sali; già sellato, basta E. Non si monta un cavallo che scappa.
- **In sella** (`Animal._ride`, `Player._ride_tick`): il giocatore sta sopra il cavallo (`Animal.seat_position`), il suo corpo non collide; WASD dice dove va il cavallo (passo 3,4 m/s, galoppo con Maiusc 8,5 m/s, indietro piano), il mouse guarda in giro; il cavallo prende le animazioni di passo e corsa (`AnimalAnim.update_ridden`). Se il giocatore finisce a terra o muore, cade giù. **E scende**, a sinistra del cavallo, che si fida e resta lì dov'è.
- Prova sulla scena vera: `tests/soak/cavalcata.gd` (`tools/ci/cavalcata.sh`); regole pure in `tests/unit/test_ride.gd`.
- Da fare se serve: conseguenze se il cavallo ha un padrone (furto di cavalcatura), scala o botola per il fienile, salire dal lato, saltare ostacoli, NPC che cavalcano.
