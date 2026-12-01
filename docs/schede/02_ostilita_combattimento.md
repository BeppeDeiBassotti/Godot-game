# Scheda 2 — Ostilità a gradi e combattimento

Stato: **in corso** (30/11/2026). Dipende dalla scheda 1 (offese e allerta) per le reazioni.

**Fatto (PR #76, "rissa, primo passo", anticipato su richiesta dell'utente prima della scheda 1):** `Character.take_hit()` con `attacker_id` come unica porta dei colpi, `CharacterCombat` (pugno e colpo incassato), `CombatRules` (zone testa/busto/gambe dall'altezza, pugni a tabella, armi × zona), `AgentCondition.take_damage()` con **a terra** invece della morte per tutte le armi, grado nuovo `Hostility.Level.ATTACKING` ("ti aggredisce") in fondo all'enum, `Assault` (fiducia in sé = `courage()`: combatte, caccia via o scappa; testimoni che difendono un amico), porta unica `WorldState.report_hit()` con ricordi `hit` / `knocked_out` e voce in paese, NPC che menano (`actors/npc/npc_fight.gd`, preparazione del pugno visibile), animazioni `pugno`, `colpito`, `a_terra`. Senza la scheda 1 l'offesa non passa da `report_offense()`: quando arriverà, `report_hit()` la chiamerà. Mancano ancora: parata e fiato (C2), moribondo, morte e soccorso (C4), NPC che si menano tra loro.

**Fatto (armi e armeria, release 0.3 "Ferro e polvere", 01/12/2026):** sette armi nuove (machete, katana, spada, fucile da cecchino, AK-47, lanciamissili, granata) più coltello, pistola e fucile da caccia, ognuna con i suoi numeri in `data/armi/` (`WeaponData`: in più `head_factor`, `noise_radius`, `sweep_deg` e `windup` per le lame, `automatic`, `aim_fov`, `aim_spread_factor`, `move_spread_deg`, `scope`, `projectile`, `blast_radius` / `blast_damage`, `fuse`). Mira col tasto destro (campo visivo stretto, dispersione ridotta, cannocchiale per il cecchino), raffica, dispersione che cresce sparando di fila, rinculo che si riassorbe, oscillazione dell'arma, vista che trema per le esplosioni: tutto in `actors/player/hands_weapons.gd` (`HandsWeapons`). Razzo (`world/combat/razzo_volo.gd`) e granata (`world/combat/granata_lanciata.gd`) scoppiano con `Explosion.at()`: ognuno nel raggio e non dietro un muro passa da `take_hit()`, il danno cala con la distanza (`BlastRules`) e non guarda la zona. Spari ed esplosioni li sente il paese (`WorldState.report_shot()`, `Gunfire`: ricordi `shots_fired` / `blew_up`, con il nome solo per chi vedeva il tiratore). Bestie: `Animal.take_hit()` sa chi ha colpito; ferire o uccidere una bestia con un padrone è un fatto contro di lui (`AnimalHarm`, ricordi `hurt_animal` / `killed_animal`), e un animale con nome morto non torna più (`AnimalRegistry.kill()`; il regista non lo fa più sparire né tornare). Particelle a pixel (`world/effects/pixel_fx.gd`), suoni nuovi in `tools/audio/genera_suoni.py`, armeria vicino alla fermata (`world/armeria.gd`, roba con padrone `armeria`: passa da `took_item` come ogni roba d'altri). Il tasto destro con le lame resta libero per la parata (C2).

**Fatto (parata e fiato, C2, release 0.3, 01/12/2026):** regole pure in `sim/combat/block_rules.gd` (`BlockRules`): si para solo il corpo a corpo (`blockable()`: niente armi da fuoco, esplosioni, lanci) entro `FRONT_DEG` davanti; quanto passa lo dice `result()` da `WeaponData.block` (nuovo, scritto da `genera_oggetti.py` con `PARATA`), a mani nude `FIST_BLOCK` e contro una lama `BARE_VS_BLADE`. Guardia alzata da meno di `PERFECT_WINDOW`: danno zero e l'attaccante resta scoperto (`Character.stagger()`, `STAGGER_SECONDS`). Fiato in `AgentCondition.stamina` (salvato): `spend_stamina()` per colpi (`swing_cost()`) e parate, `breathe()` per correre e riprendere; senza fiato la guardia si rompe (`BROKEN_BLOCK`), il fendente si carica `TIRED_WINDUP` volte più piano e non si corre finché non si torna a `SPRINT_FROM` (`winded_after()`). Nel corpo: `CharacterCombat` tiene guardia, stagger, fiato e `swing_coming` (il colpo annunciato con `Character.announce_swing()`, che chi para guarda); `take_hit()` passa da `_guard()` prima del danno. Il giocatore alza la guardia col tasto destro quando non ha un'arma da fuoco (`HandsWeapons._update_guard()`, posa dell'arma di traverso o pugno alzato), barra del fiato nell'HUD. Gli NPC in rissa parano in `NpcFight._guard()` con `BlockRules.npc_block_chance()` (carattere e fiato) dopo un ritardo tra `NPC_REACTION_MIN` e `NPC_REACTION_MAX`, animazione `parare`. Zombie: `Character.tireless`, non parano. Suoni `parata`, `parata_perfetta`. Test in `tests/unit/test_block.gd`.

**Fatto (moribondi, morte e soccorso, release 0.3, 01/12/2026):** `CombatRules.is_lethal()` (lame con `WeaponData.edged`, armi da fuoco, esplosioni) e `kills_outright()` (arma da fuoco alla testa); `AgentCondition.take_damage()` restituisce un `CombatRules.Outcome` (`HURT`, `KNOCKED_OUT`, `DYING`, `DEAD`): a salute zero pugni e bastoni lasciano svenuti, il resto moribondi (`dying_since`, `DYING_HOURS` = 3 ore), chi è a terra si può finire. Il giocatore non resta moribondo: muore e si risveglia malconcio come con i funghi. Porta unica della morte `WorldState.kill()` (aiutante `autoload/world_combat.gd`, `WorldCombat`, che ora tiene anche `report_hit`, `report_shot`, `report_animal_hit`): la mente esce da `WorldState.minds` (in `dead_minds`, `DeathRegistry` salvabile), chi resta ha il lutto secondo la stima e lascia perdere obiettivi, intenzioni e serate con il morto (`Mortality`), il corpo resta a terra con le tasche da frugare. Soccorso: `Mortality.rescuer_for()` sceglie chi vede il moribondo, gli vuole abbastanza bene (o è molto retto) e non ha paura di chi ha colpito (`mind.rescuing`); il corpo corre (`actors/npc/npc_rescue.gd`) e fa `Character.rescue()`, la stessa azione del giocatore (E su un moribondo). Ricordi `nearly_killed`, `killed`, `saved`, `died`. Gli abitanti tirano fuori l'arma che hanno addosso (`CombatRules.fighting_weapon()`, `Assault.draws_weapon()`: se sei armato, o se sono teste calde) e colpiscono con i suoi numeri (`Character.strike()`); chi è armato ha più fegato. Ernesto porta l'accetta, Ottavio il coltello. Il padrone che torna a casa trova morta la bestia che nessuno gli ha visto ammazzare (`AnimalHarm.notice_dead()`). Chi era seduto si alza per scappare, menare o soccorrere. Mancano: assenza notata, trascinare il corpo, bende, NPC con armi da fuoco.

**Fatto (zona degli zombie, release 0.3, 01/12/2026):** `world/zona_zombie.gd` nel bosco a nord-ovest, zombie `actors/zombie/zombie.gd` (un `Character` senza mente, come chiesto dalla revisione: non entrano in `WorldState.minds`), numeri in `data/zombie/zombie.tres` (`ZombieData`) e resistenza per tipo d'arma in `CombatRules.resist_factor()`: armi da fuoco 0,3, esplosioni 0,5, lame 1, pugni 0,5. I loro colpi passano da `Character.strike()` → `take_hit()` con il loro id.

## In breve

- **Due tasti**: sinistro attacca, destro para. Vale per mani nude, attrezzi e lame.
- **Armi da fuoco quasi letali**: un colpo al busto ti lascia a terra e muori dissanguato se nessuno ti cura; **testa e cuore uccidono subito**. Non si parano.
- **Corpo a corpo più lento e leggibile**: ogni fendente ha una breve preparazione, così parare ha senso.
- **Giocatore e NPC usano le stesse regole** e la stessa salute (`AgentCondition`, che esiste già per i funghi).
- **L'ostilità resta a gradi**: la maggior parte delle liti finisce con una minaccia, uno spintone o una fuga. Si arriva alle armi di rado, e il paese se lo ricorda.

Nota: il GDD metteva il combattimento "fuori, probabilmente mai". L'utente l'ha poi chiesto: va aggiornata la sezione "Scope" del GDD online.

## Cosa c'è già

| Pezzo | Dove | Cosa manca |
| --- | --- | --- |
| Salute 0..100, effetti a tempo, morte, risveglio | `AgentCondition` in `AgentState.condition` | danni da colpi, ferite |
| Numeri delle armi | `WeaponData` (`data/armi/*.tres`) | preparazione del colpo, parata |
| Caricatore e ricarica | `FirearmState` | |
| Il giocatore colpisce | `actors/player/hands.gd` → `take_hit(damage, point, dir, item_id)` sul bersaglio | sta nel giocatore: gli NPC non possono usarlo |
| Chi incassa | solo `Animal.take_hit()` e `world/bersaglio.gd` | i personaggi |
| Gradi di ostilità | `Hostility.Level`: tranquillo, sospettoso, avverte, ostile, in fuga | "ostile" oggi vuol dire solo seguire e minacciare |

## 1. Salute, zone del corpo e ferite

### Unica porta dei danni (R6)

```gdscript
# actors/character/character.gd  (vale per giocatore e NPC)
func take_hit(damage: float, point: Vector3, dir: Vector3, item_id: StringName, attacker_id: StringName = &"") -> void
```

Il corpo fa solo geometria: trasforma `point` in coordinate locali, chiede la zona, controlla se si stava parando, poi passa tutto a regole pure:

```gdscript
# sim/combat/combat_rules.gd
enum Zone { HEAD, HEART, TORSO, ARM, LEG }
## La zona dal punto d'impatto (altezza e lato rispetto al corpo, in piedi o accovacciato).
static func zone_at(local_point: Vector3, body_height: float) -> Zone
## Cosa succede: danno finale, ferite da aggiungere, se è morte immediata o svenimento.
static func resolve(weapon: WeaponData, zone: Zone, blocking: Block, target: AgentCondition, rng: RandomNumberGenerator) -> HitResult
```

Niente collisioni separate per ogni parte del corpo, all'inizio: basta il punto d'impatto sulla capsula. Il **cuore** è una piccola zona al centro-sinistra del petto, la **testa** tutto ciò che sta sopra il collo. Si possono aggiungere collisioni vere più avanti senza cambiare le regole.

`HitResult` viene applicato da `AgentCondition.apply_hit(result, now)`. La riga "Un personaggio viene colpito → `Character.take_hit()`" va aggiunta alla tabella R6 di `docs/ARCHITETTURA.md`. `Animal.take_hit()` prende lo stesso quinto argomento.

### Tabella dei danni (numeri di partenza)

| Arma | Testa | Cuore | Busto | Braccio | Gamba |
| --- | --- | --- | --- | --- | --- |
| **Fuoco** (pistola, palla) | morte | morte | 75 + emorragia grave | 40 + lascia cadere ciò che tiene | 45 + zoppica |
| **Fucile da caccia** (per pallino) | morte se ≥ 2 pallini, altrimenti 60 | come testa | 18 a pallino + emorragia | 10 a pallino | 10 a pallino |
| **Lama** (coltello, accetta) | danno × 2 | danno × 2,5 | danno × 1 + emorragia lieve | × 0,6 | × 0,6 + zoppica |
| **Contundente** (bastone, attrezzi) | × 2, può stordire | × 1 | × 1 | × 0,6 | × 0,6 |
| **Mani nude** | 8, può stordire | 5 | 5 | 3 | 3 |

"Quasi letale" in pratica: con 100 di salute, un colpo di pistola al busto ti lascia a 25 con un'**emorragia grave** che toglie circa 25 punti l'ora. Hai un'ora di gioco (un minuto reale) per fermarla. Due colpi al busto uccidono.

### Ferite

Si riusa il sistema di effetti a tempo che `AgentCondition` ha già per gli avvelenamenti (`add_effect`):

| Effetto | Cosa fa | Come passa |
| --- | --- | --- |
| `&"emorragia_lieve"` | −5 salute l'ora | da sola in 6 ore, o con una benda |
| `&"emorragia_grave"` | −25 salute l'ora | solo con una benda o l'aiuto di qualcuno |
| `&"zoppo"` | niente corsa né salto, cammina al 60% | 2 giorni |
| `&"stordito"` | a terra, non vede e non sente | 1–3 ore |

Le cure (bende, chi sa curare) sono oggetti e attività normali: `ItemDefinition` con tag `&"benda"` e un'attività `curare`. Il contenuto (chi in paese sa curare) è del thread della lore.

### Svenire o morire

- Armi **contundenti e mani nude** non uccidono: a salute 0 il bersaglio **sviene** (`stordito`) e si risveglia con 15 di salute, ricordando chi è stato. Così una rissa non diventa un omicidio per sbaglio.
- **Lame e armi da fuoco** uccidono a salute 0, o subito a testa e cuore.

### Morte: unica porta

```gdscript
# autoload/world_state.gd
func kill(agent_id: StringName, cause: StringName, killer_id: StringName = &"") -> void
```

Fa in ordine: segna `AgentCondition.cause_of_death`; ferma i tick della mente; chiama `report_offense(killer, &"kill", ...)` per i testimoni; emette `agent_died`. Il corpo dell'NPC cade e diventa un **oggetto del mondo**: le tasche si aprono come un contenitore (già possibile con `open_container`) e si può trascinare (scheda 3).

Gli altri NPC si accorgono **dell'assenza** anche senza aver visto niente: chi aveva un'abitudine con il morto (la visita, la messa, il bicchiere all'osteria) trova il posto vuoto, e dopo un giorno nasce il fatto "X non si vede da ieri". Chi trova il corpo va in allarme (scheda 1).

**Deciso dall'utente il 30/11/2026: la morte degli NPC è permanente, con soccorso.**

- A salute 0 per lame, armi da fuoco o emorragia l'NPC non muore subito: cade a terra **moribondo** (`AgentCondition.downed_since`, in ore di gioco).
- Muore davvero, e per sempre, in tre casi: colpo d'arma da fuoco a **testa o cuore** (subito, senza passare da moribondo); qualcuno lo **finisce** mentre è a terra; **nessuno lo soccorre** entro `DOWNED_HOURS` (proposta: 3 ore di gioco).
- Chi lo vede a terra va in allarme (scheda 1) e, se gli vuole abbastanza bene o è abbastanza morale, lo **soccorre**: attività `soccorrere`, lo porta a casa sua o in canonica. Anche il giocatore può farlo, con una benda o trascinandolo da qualcuno (scheda 3).
- Il sopravvissuto resta a letto qualche giorno, poi riprende la sua vita. **Ricorda chi è stato** e lo racconta: è un testimone.
- Un morto non torna: `WorldState.kill()` è definitiva e va nel salvataggio (scheda 4).

Le alternative scartate erano la morte immediata a salute 0 (con 5 NPC ogni incidente toglie un quinto del gioco) e la morte non permanente (le armi non farebbero paura a nessuno).

Per il **giocatore** resta quello che già succede con i funghi mortali: ci si risveglia malconci (`AgentCondition.revive()`), giorni dopo, con il paese che nel frattempo è andato avanti.

## 2. Attaccare e parare

### Le azioni vanno in `Character` (R3)

Oggi il colpo è scritto in `hands.gd`, che è del giocatore. Si sposta la parte di gioco in `Character`:

```gdscript
func attack() -> bool          # usa ciò che è in mano principale; mani nude se vuota
func set_blocking(on: bool) -> void
```

`hands.gd` resta la **presentazione** in prima persona (animazione delle mani, rinculo, bossoli) e chiama `player.attack()`. Gli NPC chiamano la stessa funzione. I raggi dei colpi restano nel corpo; i numeri e gli esiti stanno in `CombatRules`.

### Tasti

| Tasto | Azione | Nome nell'`InputMap` |
| --- | --- | --- |
| Mouse sinistro | attacca / spara | `attack` (c'è già) |
| Mouse destro (tenuto) | para; con un'arma da fuoco: prende la mira | `block` (nuovo) |
| R | ricarica | `reload` (c'è già) |

### Il fendente

Tre tempi, letti da `WeaponData` (campi nuovi `windup`, `recover`):

1. **Preparazione** (0,25–0,5 s secondo l'arma): l'arma si alza, si vede e si sente. È il momento per parare o scansarsi.
2. **Colpo**: un raggio corto davanti (`reach`). Colpisce il primo corpo.
3. **Recupero** (`fire_interval`): non si può riattaccare né parare bene.

Le armi da fuoco non hanno preparazione: il loro limite sono le munizioni, la ricarica, il rumore e le conseguenze.

### La parata

- Vale solo contro il **corpo a corpo** e solo **davanti** (entro 60° da dove guardi).
- Riduce il danno di una quota che dipende da cosa hai in mano (`WeaponData.block`, nuovo): mani nude 50%, bastone o accetta 80%, niente in mano contro una lama: ti tagli lo stesso un po'.
- **Parata a tempo**: se alzi la guardia negli ultimi 0,2 s prima del colpo, il danno è zero e l'attaccante resta scoperto più a lungo.
- Parare e attaccare consumano **fiato** (`AgentCondition.stamina`, nuovo, 0..100, si ricarica in pochi secondi se stai fermo). Senza fiato la guardia si rompe. Anche correre lo consuma: scappare e combattere pescano dalla stessa riserva.
- Mentre pari cammini piano.

```gdscript
# in CombatRules
static func block_result(defender_weapon: WeaponData, attacker_weapon: WeaponData, angle_deg: float, raised_for: float, stamina: float) -> Block
```

Tutto in secondi reali passati come argomento: nessun orologio dentro `sim/` (R11).

## 3. Ostilità a gradi

I gradi di oggi restano; se ne aggiunge **uno** in cima.

| Grado | Cosa fa l'NPC | Come si scende |
| --- | --- | --- |
| Tranquillo | la sua vita | |
| Sospettoso | ti guarda, ti segue con gli occhi | col tempo (24 h) |
| Avverte | ti parla contro, ti dice di andartene o ridare la roba | obbedisci, o col tempo (12 h) |
| Ostile | ti viene addosso, ti **spintona** fuori, non ti parla | te ne vai, o col tempo (6 h) |
| **Aggredisce** (nuovo) | ti colpisce con quello che ha | sei a terra, sei scappato lontano, è ferito e ha paura |
| In fuga | scappa gridando, cerca gente | 3 h |

Chi sceglie il grado è `Hostility.reaction_to(offense, ...)` della scheda 1. Si arriva ad "Aggredisce" solo per offese gravi (aggressione, sparo, uccisione, serratura forzata in casa con il padrone dentro) o per recidiva, e solo se il carattere lo regge.

**Combatto o scappo?** Una funzione pura in più:

```gdscript
# sim/combat/threat.gd
## Da −1 (terrore) a +1 (sicuro di vincere): la mia arma contro la tua, la mia salute, quanta gente amica ho vicino.
static func confidence(me: AgentState, other: AgentState, allies_near: int, my_personality: Personality) -> float
```

- Un'**arma da fuoco puntata** fa crollare la fiducia in sé di quasi tutti: chi non è armato a sua volta passa a "In fuga", o si ferma con le mani alzate se non ha dove scappare.
- Sotto il 30% di salute chiunque prova a scappare.
- Chi scappa va verso il luogo con più gente (di solito la piazza o l'osteria) e racconta: è già così per i furti.

**Calmare le acque** (senza dialoghi, che sono di un altro thread): rimettere l'arma in tasca abbassa subito di un grado chi non è ancora stato colpito; uscire da casa sua ferma lo spintone; il tempo fa il resto. Il thread dei dialoghi può aggiungere le scuse sopra `Hostility`, senza toccare queste regole.

### Come combatte un NPC

La **decisione** (grado, combatto o scappo, con cosa) è in `sim/`. L'**esecuzione** è una piccola macchina a stati nel corpo (`actors/npc/npc.gd`, accanto a `_react_to_player`): avvicinati → prepara → colpisci → recupera; para con una probabilità che dipende dal carattere quando vede una preparazione; arretra se ferito.

Usa ciò che ha in inventario: se ha un'arma la impugna (`Character.equip()`), altrimenti mani nude o l'attrezzo che sta usando. Chi possiede armi è contenuto (`starting_items` nei `.tres`), non codice.

Gli NPC possono essere ostili **tra loro** con le stesse regole: per ora si fermano a "Ostile" (liti, spintoni), l'aggressione tra NPC si accende solo da storylet.

## Rumore e conseguenze

- Ogni sparo chiama `WorldState.make_noise()` con un raggio che copre il paese: tutti vanno in allerta, chi è vicino sa da dove veniva.
- Un colpo visto è un'offesa (`assault`, `shoot`, `kill`) con testimoni, ricordo e voce (scheda 1).
- Estrarre un'arma davanti a qualcuno è già un'offesa (`draw_weapon`), più grave in casa d'altri e all'osteria.
- Una ferita si vede: chi ti incontra zoppo o insanguinato lo ricorda.

## Modalità debug (F3)

Salute, fiato e ferite di ogni personaggio; ultimo colpo (zona, danno, parato o no); grado di ostilità e "fiducia in sé" di ogni NPC verso di te.

## Test

- `test_combat_rules.gd`: zona dal punto; tabella dei danni; testa e cuore con arma da fuoco = morte; contundente a zero = svenuto, non morto.
- `test_block.gd`: davanti/dietro, a tempo, senza fiato, arma contro mani nude.
- `test_wounds.gd`: l'emorragia grave uccide in ore di gioco se non curata; la benda la ferma.
- `test_threat.gd`: disarmato contro pistola scappa; Giulia e Don Livio reagiscono in modo diverso alla stessa offesa.
- `test_death.gd`: `kill()` ferma la mente, lascia le tasche, fa nascere il fatto dell'assenza dopo un giorno.

## Come si spezza in PR

| PR | Contenuto | Dipende da |
| --- | --- | --- |
| C1 | `Character.take_hit()`, `CombatRules` (zone, danni), ferite, svenimento, stato di moribondo, `WorldState.kill()`, corpo a terra con le tasche. Le armi che il giocatore ha già funzionano sugli NPC | A2 (offese) |
| C2 | `Character.attack()` / `set_blocking()`, preparazione del colpo, parata, fiato, tasto destro, mani in prima persona | C1 |
| C3 | Grado "Aggredisce", `Threat.confidence()`, NPC che combattono, scappano, si arrendono | C2, A3 (allerta) |
| C4 | Assenza notata, corpo trovato, cure e bende, moribondo e soccorso | C3, L3 (trascinare) |

## Da decidere più avanti (non blocca)

- Salute del giocatore a schermo: una barra, o solo effetti sulla vista come per i funghi (coerente con "mostrare, non misurare")? Proposta: solo effetti, più la barra nel pannello F3.
- Il giocatore svenuto o "morto" dove si risveglia? Proposta: a casa sua, o in canonica se Don Livio non gli è ostile.
