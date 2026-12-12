# Modelli in Blender

**Già file `.glb`** (case, oggetti, armi, animali, porte, paesaggio: 229 file in `assets/modelli/`): si aprono direttamente in Blender (File → Importa → glTF 2.0). Usano la texture `assets/modelli/palette.png`: lascia il file dov'è, o copia anche la palette.

**Costruiti da codice** (gli abitanti e il giocatore: corpo, capelli, capi, faccia): non sono file. Lo strumento `tools/esporta/esporta_personaggi.gd` li scrive in `.glb`, uno per abitante e per abito (`ernesto__pigiama.glb`):

`godot --headless --path . --script res://tools/esporta/esporta_personaggi.gd -- out=cartella [solo=ernesto] [animazioni=1]`

Senza `out=` scrive in `esportati/personaggi` (ignorata da git). I nomi dei nodi (Hips, Spine, Head…) sono quelli del gioco e vanno mantenuti se si vuole riportare il modello nel gioco.

## Il ritorno nel gioco (personaggi)

I file di partenza sono in `modelli_blender/personaggi/` (il gioco non li legge). Quando ne ritocchi uno, esportalo da Blender in `assets/modelli/personaggi/` con lo stesso nome. Se lì esiste `<abitante>.glb` (o `<abitante>__<abito>.glb`) il gioco usa i pezzi di quel file (corpo, capelli, capi) al posto di quelli costruiti da codice; la faccia (occhi, bocca, barba) resta quella del gioco perché si muove. Se cancelli il file, torna il modello da codice. Lo fa `CharacterOverride` (`actors/character/character_override.gd`).

Regole in Blender: non rinominare né togliere i nodi `Hips`, `Spine`, `Head`, braccia e gambe (le animazioni li muovono); si modificano le forme dei pezzi e se ne possono aggiungere. Non toccare `Faccia`. Esporta con File → Esporta → glTF 2.0 (.glb) sullo stesso file.

Gli altri modelli (case, oggetti, armi…) sono già file in `assets/modelli/`: salvi sopra lo stesso file e il gioco lo usa.
