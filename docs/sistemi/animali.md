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

### Modelli

Scelta dell'utente (07/12/2026): mucca, maiale (quello di Ernesto), pecora e cavallo usano i modelli **CC0 di
Quaternius** (Farm Animals Pack); gli altri restano generati da codice. Gli FBX li scarica
`tools/modelli/importa_cc0.py` (a commit fisso da un mirror su GitHub) in `assets/modelli/animali/cc0/`, crediti in
`docs/CREDITI_MODELLI.md`. Nella lista `ANIMALI` una riga con `cc0={"file": ..., "scala": ...}` fa scrivere a
`genera_natura.py` la scena `assets/modelli/animali/<id>.tscn` che gira il modello verso −Z e lo porta alla misura.
Le animazioni vere le guida `AnimalAnim` (`actors/animal/animal_anim.gd`): fermo, passo lento, passo, corsa dalla
velocità, fermo rallentato quando dorme, caduta alla morte (mucca e cavallo); pecora e maiale hanno solo "fermo" e
camminano con il dondolio di `Animal._animate()` come gli animali generati. Tre pecore e un cavallo pascolano con
mucche e capre (`world/natura.tscn`).

## Carezze

Regola (utente, 02/12/2026): gli animali si possono accarezzare.

- Si guardano e si preme **E**: il suggerimento è "E: accarezza il gatto" (`AnimalDefinition.pet_name`). Solo le bestie
  con una `pet_reaction` si lasciano toccare: gatto, cane di Ottavio, maiale di Ernesto, mucche, capre, pecore, cavallo. Cinghiali e
  lepri sono selvatici: niente suggerimento, e scappano prima che tu arrivi.
- `AnimalBrain.pet(now, rng)` → `PetResult`: `ACCEPTS` (si ferma qualche secondo, anche se dormiva, e per
  `CALM_HOURS` non scappa più da chi gli passa vicino), `SHIES` (stava scappando, caricava, o è stata ferita da meno di
  `WARY_HOURS`: si scansa di un paio di metri), `NO` (selvatica o morta). Un colpo cancella la calma.
- Il corpo mostra la reazione sopra la testa per tre secondi ("Il gatto fa le fusa", "Il cane di Ottavio scodinzola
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
