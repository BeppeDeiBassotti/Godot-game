# inkgd: il motore di Ink in GDScript

Da <https://github.com/ephread/inkgd>, ramo `godot4` (ultimo commit 28/01/2024, "Re-enable inkgd plugin"), licenza MIT (`LICENSE`). Legge il JSON di ink 1.1 / 1.2 (`inkVersion` 21), cioè quello che esporta Inky 0.15 e che scrive `tools/ink/compila.sh`.

Presi solo il motore (`runtime/`, `ink_runtime.gd`, `ink_runtime_manager.gd`): niente editor, niente C# (`mono/`), niente `InkPlayer`. Il nodo `__InkRuntime` è un autoload del progetto (`project.godot`).

Ritocchi nostri (da rifare se si aggiorna):

1. `runtime/extra/ink_utils.gd`, `InkRuntime`: `get_node_or_null` e controllo che l'albero esista (nei test l'albero non c'è ancora; senza, errore a ogni storia).
2. `runtime/ink_story.gd`, `tags_at_start_of_flow_container_with_path_string`: tolto un `print` di prova che stampava ogni tag globale.

Come lo usa il gioco: `autoload/ink_scene_run.gd` e `docs/sistemi/dialoghi.md`, "Scene in Ink".
