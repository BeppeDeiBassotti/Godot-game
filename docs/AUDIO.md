# Audio di Pianvecchio

Audio semplice e **in stile cartoon**, come la grafica low poly (scelta dell'utente, 01/12/2026: suoni credibili ma puliti, non realistici). I suoni vengono da due fonti e li fa suonare un piccolo autoload guidato dagli eventi:

- **registrazioni CC0** (`.ogg`): passi, porte, oggetti, botte, fendenti e parate (Kenney, SFX Kit di Wyzowl); animali, zombie, pistola e fucile giocattolo, esplosione, mangiare, legna, zappa, grilli, uccelli e fiume (OpenGameArt, autori nei crediti). Pubblico dominio: si possono tenere nel repository senza obblighi; i crediti sono comunque in `docs/CREDITI_AUDIO.md`;
- **suoni generati da codice** (`.wav`): ambiente, campana, animali, armi da fuoco, esplosioni, zombie, il Lungo (`lungo_ramo`, `lungo_respiro`, `lungo_stridio`, `lungo_sussurro`), mangiare, la pipì (`pipi`).

## Dove sta cosa

| Cosa | Dove |
| --- | --- |
| Elenco dei suoni registrati CC0 (id → pacchetto e file) | `tools/audio/sorgenti_cc0.py` |
| Importatore CC0 (git + ffmpeg: scarica, taglia il silenzio, normalizza, OGG mono 44 kHz) | `tools/audio/importa_cc0.py` |
| Crediti dei suoni registrati (generato) | `docs/CREDITI_AUDIO.md` |
| Generatore dei suoni sintetici (Python + numpy) | `tools/audio/genera_suoni.py` (salta gli id che stanno in `sorgenti_cc0.py`) |
| I suoni (`.ogg` registrati, `.wav` mono 22 kHz generati) | `assets/audio/` (non ritoccarli: si rigenerano, regola R12) |
| Gestore audio (autoload `Audio`) | `autoload/audio.gd` |
| Regole pure, provate nei test (campana, giorno/notte, superfici, varianti) | `sim/audio/sound_rules.gd`, `tests/unit/test_sound_rules.gd` |

Rigenerare i suoni: `python3 tools/audio/genera_suoni.py` (sintetici) e `python3 tools/audio/importa_cc0.py` (registrati; scarica i pacchetti in `~/.cache/pianvecchio_audio`, a commit fisso). I suoni d'ambiente (`amb_*`) sono in loop: l'opzione è nei loro `.wav.import` (`edit/loop_mode=2`), che vanno committati.

## Cosa suona da solo

- **Ambiente**: uccelli di giorno, grilli di notte, con passaggi morbidi all'alba (5–7) e al tramonto (19–21).
- **Uccelli sugli alberi**: cantano (`cinguettio_1`–`4`) da alcuni alberi veri intorno al giocatore e volano via con un `frullo` se ti avvicini; il coro di fondo `amb_uccelli` è forte solo nel bosco fitto. Regole in `sim/audio/bird_song.gd`, vedi `docs/sistemi/animali.md`.
- **Carezze**: il gatto fa le `fusa`, le altre bestie il loro verso.
- **Campana** della chiesa: batte le ore dalle 7 alle 21 (alle 15 tre colpi), si sente in tutta la valle.
- **Passi** di giocatore e NPC, con la superficie sotto i piedi (erba, pietra, legno, ghiaia); più forti di corsa, quasi muti accovacciati.
- **Salto, atterraggio, raccogliere, posare** (segnali di `Character`).
- **Armi**: sparo (`sparo_<id arma>`, se manca quello della pistola), fendente a vuoto, colpo su un bersaglio, mangiare.
- **Niente vento di fondo e niente scroscio della fontana**: tolti il 12/12/2026 su richiesta dell'utente perché sembravano il mare. Non rimetterli.
- **Attività degli abitanti** che fanno rumore (`SoundRules.ACTIVITY_SOUNDS`, animazione → suono, ogni quanto, volume, distanza): spaccare la legna, zappare, intagliare, bere, lavarsi, mangiare, cucinare, mungere, le carte, e chi dorme russa. Li suona `Audio._update_activities()` guardando `Character.activity`.
- **Mobili del giocatore** (`world/mobile_uso.gd` con `SoundRules.fixture_sound()` / `fixture_end_sound()`): bere, sciacquarsi, lo sciacquone alla fine (non nelle latrine). **Stufa** accesa: `fuoco` in continuo.
- **Soldi** del giocatore che cambiano (`AgentState.money_changed`): `monete`. **Bussare**: `bussa`.
- **Finestre**: `ui_apri` / `ui_chiudi` (inventario, menu di pausa), `pagina` (taccuino), `ui_clic` (pulsanti dei menu, righe del dialogo). Un oggetto col tag `bevanda` usato dalle mani fa `bevi` invece di `mangia` (`SoundRules.use_sound()`).

## Agganci per gli altri sistemi

```gdscript
Audio.play_at(&"porta_apri", global_position)       # una volta, nel mondo
Audio.play_ui(&"raccogli")                           # senza posizione (interfaccia)
Audio.attach_loop(self, &"amb_fiume", -6.0, 25.0)    # continuo, attaccato a un nodo (fiume, stalla...)
Audio.has_sound(&"cane")                             # esiste?
```

Suoni già pronti da usare: `porta_apri`, `porta_chiudi`, `porta_bloccata` (maniglia di una porta chiusa a chiave), `chiave`, `scasso` (grimaldello), `campana`, `cane`, `mucca`, `capra`, `maiale`, `pecora`, `cavallo`, `gatto`, `cinghiale`, `amb_fiume`.

Un id che non esiste non rompe niente: scrive un avviso una volta sola e resta in silenzio.

## Superficie dei passi

Si guarda il collisore sotto i piedi: prima il metadato `superficie` (`erba`, `pietra`, `legno`, `ghiaia`) sul collisore o su uno dei genitori, poi il nome dei nodi (`SoundRules.NAME_HINTS`: dentro le case legno, fontana e chiesa pietra, miniera ghiaia, terreno erba). Per un pavimento nuovo basta il metadato, niente codice.

## Aggiungere un suono

- **Da un pacchetto CC0**: una riga in `SUONI` di `tools/audio/sorgenti_cc0.py` (per le varianti `_serie(...)`), poi `python3 tools/audio/importa_cc0.py`. Il pacchetto nuovo va in `PACCHETTI` con la copia su GitHub, il commit e la fonte originale; da una raccolta di autori diversi (le copie di OpenGameArt) metti `autore` e `fonte` nella riga del suono. Un suono d'ambiente continuo ha `loop=True`: non si taglia e il loop finisce nel suo `.ogg.import`, da committare. L'importatore scarica solo i file elencati, non i pacchetti interi. Solo licenza **CC0** e stile cartoon/pulito. L'importatore toglie da solo il `.wav` generato con lo stesso id e riscrive i crediti.
- **Sintetico**: una funzione nel generatore e `save("nome", ...)` in `main()`. Per le varianti: `nome_1`, `nome_2`, ...

Poi apri Godot (importa i file nuovi) e usa `Audio.play_at(&"nome", ...)`. Per lo stesso id non mescolare `.ogg` e `.wav`. `test_sound_rules.gd` controlla che i suoni chiamati per nome esistano.

Fonti CC0 adatte allo stile (da guardare per i prossimi): Kenney (kenney.nl, tutto CC0), OpenGameArt filtrato per CC0, Freesound filtrato per CC0. L'Oculus Audio Pack (ambienti, fiume, animali) è CC BY 4.0: si può usare ma va citato, quindi chiedi prima.

## Volumi (F10)

F10 apre un pannello con quattro cursori: **Generale**, **Ambiente**, **Effetti**, **Campane** (le campane partono a metà). Le modifiche valgono subito; "Salva come predefiniti" le scrive in `user://impostazioni_audio.cfg`. Lo stesso pannello ha la pagina **Comandi** (vedi `sim/feel/feel_params.gd`). I bus nascono all'avvio in `Audio`; `play_at()` ha un parametro `bus` (di norma Effetti, le campane usano `Campane`, vento/fontana/fiume `Ambiente`). Regole pure in `sim/audio/audio_settings.gd`, pannello in `ui/audio_settings_panel.gd`.

## Da fare

- TODO(milestone 3): far *sentire* i suoni agli NPC (percezione: spari, passi, porte forzate) usando gli stessi eventi.
- Suoni attutiti dentro le case; il pannello volumi entrerà nel menu quando ci sarà.
