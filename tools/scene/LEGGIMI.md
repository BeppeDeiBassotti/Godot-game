# Scene scritte a mano

Qui va **un file per abitante** (`rosa.gd`, `ernesto.gd`…) con le sue scene. Ogni file ha una funzione
`static func scenes() -> Array[TalkScene]`. `tools/build_scenes.gd` le controlla e le scrive in
`data/dialogue/scene/`.

Come si scrive una scena, con un esempio completo: `docs/schede/19_copertura_e_scene.md`, sezione 6.

Regola del piano (`docs/PIANO_1_0.md`, "Scrittura prima, codice dopo"): il testo di una scena passa
prima dall'utente come documento da approvare. Qui entra solo quello che ha approvato.
