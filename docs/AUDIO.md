# Audio di Pianvecchio

Audio volutamente semplice: tutti i suoni sono **generati da codice** (nessuna registrazione, nessun download, nessuna licenza da rispettare) e li fa suonare un piccolo autoload guidato dagli eventi.

## Dove sta cosa

| Cosa | Dove |
| --- | --- |
| Generatore dei suoni (Python + numpy) | `tools/audio/genera_suoni.py` |
| I suoni (`.wav` mono 22 kHz) | `assets/audio/` (non ritoccarli: si rigenerano, regola R12) |
| Gestore audio (autoload `Audio`) | `autoload/audio.gd` |
| Regole pure, provate nei test (campana, giorno/notte, superfici, varianti) | `sim/audio/sound_rules.gd`, `tests/unit/test_sound_rules.gd` |

Rigenerare i suoni: `python3 tools/audio/genera_suoni.py`. I suoni d'ambiente (`amb_*`) sono in loop: l'opzione è nei loro `.wav.import` (`edit/loop_mode=2`), che vanno committati.

## Cosa suona da solo

- **Ambiente**: vento sempre, uccelli di giorno, grilli di notte, con passaggi morbidi all'alba (5–7) e al tramonto (19–21).
- **Campana** della chiesa: batte le ore dalle 7 alle 21 (alle 15 tre colpi), si sente in tutta la valle.
- **Passi** di giocatore e NPC, con la superficie sotto i piedi (erba, pietra, legno, ghiaia); più forti di corsa, quasi muti accovacciati.
- **Salto, atterraggio, raccogliere, posare** (segnali di `Character`).
- **Armi**: sparo (`sparo_<id arma>`, se manca quello della pistola), fendente a vuoto, colpo su un bersaglio, mangiare.
- **Fontana** della piazza: gorgoglio continuo vicino alla vasca.

## Agganci per gli altri sistemi

```gdscript
Audio.play_at(&"porta_apri", global_position)       # una volta, nel mondo
Audio.play_ui(&"raccogli")                           # senza posizione (interfaccia)
Audio.attach_loop(self, &"amb_fiume", -6.0, 25.0)    # continuo, attaccato a un nodo (fiume, stalla...)
Audio.has_sound(&"cane")                             # esiste?
```

Suoni già pronti da usare: `porta_apri`, `porta_chiudi`, `porta_bloccata` (maniglia di una porta chiusa a chiave), `chiave`, `scasso` (grimaldello), `campana`, `cane`, `mucca`, `capra`, `maiale`, `gatto`, `cinghiale`, `amb_fiume`.

Un id che non esiste non rompe niente: scrive un avviso una volta sola e resta in silenzio.

## Superficie dei passi

Si guarda il collisore sotto i piedi: prima il metadato `superficie` (`erba`, `pietra`, `legno`, `ghiaia`) sul collisore o su uno dei genitori, poi il nome dei nodi (`SoundRules.NAME_HINTS`: dentro le case legno, fontana e chiesa pietra, miniera ghiaia, terreno erba). Per un pavimento nuovo basta il metadato, niente codice.

## Aggiungere un suono

1. Scrivi una funzione nel generatore e aggiungi `save("nome", ...)` in `main()`. Per le varianti: `nome_1`, `nome_2`, ...
2. Rigenera, apri Godot (importa i `.wav` nuovi) e usa `Audio.play_at(&"nome", ...)`.
3. Un `.wav` fatto a mano o scaricato (CC0) va bene lo stesso: mettilo in `assets/audio/` con lo stesso schema di nomi.

## Volumi (F10)

F10 apre un pannello con quattro cursori: **Generale**, **Ambiente**, **Effetti**, **Campane** (le campane partono a metà). Le modifiche valgono subito; "Salva come predefiniti" le scrive in `user://impostazioni_audio.cfg`. Lo stesso pannello ha la pagina **Comandi** (vedi `sim/feel/feel_params.gd`). I bus nascono all'avvio in `Audio`; `play_at()` ha un parametro `bus` (di norma Effetti, le campane usano `Campane`, vento/fontana/fiume `Ambiente`). Regole pure in `sim/audio/audio_settings.gd`, pannello in `ui/audio_settings_panel.gd`.

## Da fare

- TODO(milestone 3): far *sentire* i suoni agli NPC (percezione: spari, passi, porte forzate) usando gli stessi eventi.
- Suoni attutiti dentro le case; il pannello volumi entrerà nel menu quando ci sarà.
