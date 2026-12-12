# Modelli in Blender

**Già file `.glb`** (case, oggetti, armi, animali, porte, paesaggio: 229 file in `assets/modelli/`): si aprono direttamente in Blender (File → Importa → glTF 2.0). Usano la texture `assets/modelli/palette.png`: lascia il file dov'è, o copia anche la palette.

**Costruiti da codice** (gli abitanti e il giocatore: corpo, capelli, capi, faccia): non sono file. Lo strumento `tools/esporta/esporta_personaggi.gd` li scrive in `.glb`, uno per abitante e per abito (`ernesto__pigiama.glb`):

`godot --headless --path . --script res://tools/esporta/esporta_personaggi.gd -- out=cartella [solo=ernesto] [animazioni=1]`

Senza `out=` scrive in `esportati/personaggi` (ignorata da git). I nomi dei nodi (Hips, Spine, Head…) sono quelli del gioco e vanno mantenuti se si vuole riportare il modello nel gioco.

## Il ritorno nel gioco (personaggi)

I file di partenza sono in `modelli_blender/personaggi/` (il gioco non li legge). Quando ne ritocchi uno, esportalo da Blender in `assets/modelli/personaggi/` con lo stesso nome. Se lì esiste `<abitante>.glb` (o `<abitante>__<abito>.glb`) il gioco usa i pezzi di quel file (corpo, capelli, capi) al posto di quelli costruiti da codice; la faccia (occhi, bocca, barba) resta quella del gioco perché si muove. Se cancelli il file, torna il modello da codice. Lo fa `CharacterOverride` (`actors/character/character_override.gd`).

Regole in Blender: non rinominare né togliere i nodi `Hips`, `Spine`, `Head`, braccia e gambe (le animazioni li muovono); si modificano le forme dei pezzi e se ne possono aggiungere. Non toccare `Faccia`. Esporta con File → Esporta → glTF 2.0 (.glb) sullo stesso file.

Gli altri modelli (case, oggetti, armi…) sono già file in `assets/modelli/`: salvi sopra lo stesso file e il gioco lo usa.

## Impostazioni di esportazione da Blender (evitano texture doppie)

I modelli usano **una sola** texture condivisa, `assets/modelli/palette.png`. Se Blender ne incorpora o ne scrive una copia (`panchina_palette.png`, `textures/palette.png`) il gioco avvisa e il colore si rompe. Quindi:

1. File → Esporta → glTF 2.0, formato **glTF Binary (.glb)**.
2. Nel pannello a destra, sezione **Materiali**: Immagini = **Nessuna** (non esportare le immagini). Così il file continua a puntare alla palette già nel gioco, senza copiarla.
3. Salva sopra lo stesso file in `assets/modelli/...`. Non aggiungere nessun'altra immagine accanto.
4. Se Blender ha comunque scritto `palette.png`, `textures/` o un'immagine con il nome del modello, non committarli.

## File di lavoro di Blender

I `.blend` (e `.blend1`) tienili **fuori** dalla cartella del gioco, per esempio in `Documenti\Blender-Pianvecchio`. Se vuoi tenerli nel repository usa `modelli_blender/lavoro/`: la cartella è ignorata da Godot (`.gdignore`). `*.blend1` e `untitled.blend` sono ignorati da git.
