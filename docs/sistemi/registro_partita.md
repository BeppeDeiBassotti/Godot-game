# Registro della partita (F4, F8)

Mentre si gioca, il gioco tiene un registro di tutto quello che succede e di tutto quello che va storto, per due usi: chi gioca lo guarda dal vivo nella finestra a sinistra, e chi sistema il gioco (Claude) legge il file dopo la partita.

## Cosa finisce nel registro

Ogni riga ha l'ora del gioco, una categoria e un testo in italiano. Le categorie:

| Categoria | Cosa | Da dove |
| --- | --- | --- |
| `ERRORE`, `AVVISO` | errori e avvisi di Godot (errori di script, `push_error`, `push_warning`, `printerr`), con file, riga e chi l'ha chiamata | `OS.add_logger` in `GameLog` |
| `BLOCCO` | un abitante incastrato: il rimedio, dove, dove andava, contro cosa sbatte | `NpcNavigation._note_block` (la stessa riga di `user://blocchi.txt`) |
| `IA` | comportamenti strani: chi cambia azione 6 volte in 30 secondi (`EventLog.FlipWatch`), chi resta senza azione più di 10 secondi | `GameLog._watch_minds` |
| `LENTO` | un fotogramma oltre 250 ms, o meno di 25 fotogrammi al secondo di media per 5 secondi (`EventLog.FrameWatch`); non nei primi 3 secondi dopo il caricamento di una scena | `GameLog._process` |
| `NOTA` | un problema segnato da chi gioca con F8 | `ui/problem_note.gd` |
| `VEDE` | chi si accorge di chi e chi lo perde di vista, con la distanza e quello che ha in mano (`mind.awareness`, `Awareness.detected`) | `GameLog._watch_sight` |
| `SENTE` | per ogni sparo, esplosione, campana o persona a terra: chi l'ha sentito, da quanti metri, se dormiva, e chi ha visto chi è stato (`Gunfire.split`) | `WorldState.noise_made` |
| `VOCI` | chi racconta cosa a chi (con le deformazioni), chi si parla, cosa origli | `RumorBus.rumor_spread`, `lines_spoken`, `WorldState.overheard` |
| `DIALOGO` | i dialoghi col giocatore battuta per battuta: con chi parli (umore, stima per te, alla porta), le righe offerte, la riga scelta (tipo, argomento, percentuale), le frasi scritte e come le ha capite, la risposta con la situazione di frasario che l'ha data, la voce di Claude accanto a quello che il gioco aveva deciso, le scene scritte (battute, scelte, prove riuscite o fallite), chi non si ferma a parlare, la fine | `ui/dialogue_box.gd` (`_log`), `ui/dialogue_scene_view.gd` |
| `EVENTO` | i fatti del paese: fatti nuovi, furti visti, bussate, intrusi, cose sparite, colpi con le reazioni, morti, soccorsi, denunce, legami, regista, armi viste, umori forti (terrorizzato, scosso, arrabbiato, con la causa), reazioni dopo un'interazione, salti di tempo | `autoload/game_log_events.gd` |
| `AZIONE` | cosa fa ogni abitante quando cambia azione, botteghe che aprono, porte e cose che cadono | `GameLog._watch_minds` |
| `ORA` | il cambio d'ora; nel file, a ogni ora, una riga per abitante: azione, meta, dove è, umore | `GameClock.hour_changed` |
| `SFERA` | le domande alla sfera onnisciente (F2) e le sue risposte, tagliate a 300 caratteri; la chat intera è nel file compagno `sfera_<data>_<ora>.md` (vedi sotto). Restano anche quando il file è diventato grande (`EventLog.KEEP_WHEN_BIG`) | `ClaudeLink._record_question` / `_record_reply` (`ui/debug_sphere/`) |

Il segnale facoltativo `WorldState.npc_event(npc_id, kind, detail)` (lo dichiara chi costruisce le reazioni alle emergenze) diventa una riga: i `kind` con "vist"/"vede" vanno in `VEDE`, quelli con "sentit"/"sente" in `SENTE`, gli altri in `EVENTO`. Nel `detail` le persone e i luoghi come `StringName`, le distanze `float`, le posizioni `Vector3`. `GameLog` lo collega solo se esiste (`has_signal`).

La stessa riga ripetuta entro 10 secondi non si riscrive: sale il conto (×3 nella finestra, "… di nuovo" nel file ogni 5 secondi).

## La finestra "Cosa succede" (F4)

A sinistra, sopra il gioco, le ultime 22 righe colorate per categoria. **F4**: nascosta → *eventi* (tutto tranne azioni e ore) → *tutto* → nascosta. **Maiusc+F4**: un abitante alla volta (solo le righe che parlano di lui: cosa vede, sente, racconta e fa), poi di nuovo tutti. Non prende il mouse. Codice: `ui/event_panel.gd`.

## Segnare un problema (F8)

F8 fa una foto dello schermo, segna dove sei e l'abitante più vicino (con cosa fa e lo stato del suo cammino) e apre una casella: scrivi in due parole cosa non va e premi Invio (Esc salva senza descrizione). Diventa una riga `NOTA` con il nome della foto.

## Dove sta il file

Un file per partita, `partita_<data>_<ora>.txt`, con le foto in `foto/`. Accanto, con lo stesso orario nel nome, la chat con la sfera onnisciente di quella partita: `sfera_<data>_<ora>.md` (domande, cosa ha guardato, risposte ed errori interi, il costo; mai la chiave API), creata alla prima domanda. Un sistema che vuole un suo file compagno lo chiede a `GameLog.companion_path(prefisso, estensione)`. Si tengono le ultime 20 partite: con un registro vecchio se ne vanno anche le sue foto e i suoi file compagni.

- Giocando dall'editor di Godot (come fa l'utente): nella cartella del progetto, in `registri/` (su Windows `Documenti\GitHub\Godot-game-bk\registri`). La cartella è nel `.gitignore` (GitHub Desktop non la mostra) e ha un `.gdignore` (Godot non importa le foto). Claude la legge direttamente dal PC dell'utente quando il PC è collegato; altrimenti l'utente trascina il file nella chat.
- Da un gioco esportato: `user://registri/`.

In testa al file: data, ramo e commit del codice (letti da `.git`), versione di Godot, sistema e scheda video. In fondo, alla chiusura: quanti problemi e quante righe per categoria. Oltre 3 MB il file tiene solo i problemi.

## Costo

Gli abitanti si guardano ogni mezzo secondo (azione, umore, chi vedono); il resto sono segnali. Il file si scrive riga per riga con `flush()`, così resta anche se il gioco si chiude male. Senza schermo (test, CI) il registro è spento, salvo con l'argomento `--registro`.

## Per chi lo legge da fuori

`GameLog.entries_since(serial) -> Array[Dictionary]`: le righe dopo `serial` (0 = le ultime 200), ognuna `{serial, ora, chi, tipo, testo, volte}`; `chi` sono gli id degli abitanti coinvolti. Segnale `GameLog.entry_added(entry)`. Scrivere una riga: `GameLog.add(EventLog.Kind.X, testo, [id, ...])`.

## Codice e prove

- `sim/diagnostics/event_log.gd` (`EventLog`): righe, ripetizioni, filtri, conti, `FlipWatch`, `FrameWatch`. Logica pura, test in `tests/unit/test_event_log.gd`.
- `autoload/game_log.gd` (`GameLog`): file, errori di Godot, sguardo sugli abitanti, F4/F8. `autoload/game_log_events.gd`: i segnali del paese in parole.
- Prova breve sulla scena vera: `tests/soak/registro_partita.gd` (in CI con `tools/ci/registro_partita.sh`, venti secondi): fucile in mano, uno sparo davanti a un abitante, una nota F8; pretende nel file le righe dello sparo, chi l'ha sentito, la nota e un dialogo breve (righe offerte, riga scelta, risposta).
