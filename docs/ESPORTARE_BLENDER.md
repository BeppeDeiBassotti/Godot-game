# Modelli in Blender

**Già file `.glb`** (case, oggetti, armi, animali, porte, paesaggio: 229 file in `assets/modelli/`): si aprono direttamente in Blender (File → Importa → glTF 2.0). Usano la texture `assets/modelli/palette.png`: lascia il file dov'è, o copia anche la palette.

**Costruiti da codice** (gli abitanti e il giocatore: corpo, capelli, capi, faccia): non sono file. Lo strumento `tools/esporta/esporta_personaggi.gd` li scrive in `.glb`, uno per abitante e per abito (`ernesto__pigiama.glb`):

`godot --headless --path . --script res://tools/esporta/esporta_personaggi.gd -- out=cartella [solo=ernesto] [animazioni=1]`

Senza `out=` scrive in `esportati/personaggi` (ignorata da git). I nomi dei nodi (Hips, Spine, Head…) sono quelli del gioco e vanno mantenuti se si vuole riportare il modello nel gioco.
