# Pianvecchio

Gioco in prima persona, low-poly, fatto con **Godot 4**. Una frazione di montagna, cinque abitanti, un segreto per ciascuno, e tutti si ricordano di te.

- Documento di design: [`docs/GDD.md`](docs/GDD.md)
- Regole per chi sviluppa (anche Claude): [`CLAUDE.md`](CLAUDE.md)

## Come provarlo

1. Scarica **Godot 4.7.2** (o una 4.7 successiva, versione standard, non .NET) da <https://godotengine.org/download>.
2. Scarica questo progetto: su GitHub premi il pulsante verde **Code** → **Download ZIP** e scompattalo (oppure `git clone https://github.com/beppedeibassotti/godot-game.git`).
3. Apri Godot, premi **Importa**, scegli il file `project.godot` nella cartella del progetto e poi **Importa e modifica**.
4. Premi **Play** (il triangolo in alto a destra, oppure F5).

### Comandi

| Tasto | Azione |
| --- | --- |
| W A S D | Muoversi |
| Mouse | Guardarsi intorno |
| Shift | Correre |
| Ctrl | Accovacciarsi |
| Spazio | Saltare |
| E | Interagire: parlare (prova con Ernesto) o raccogliere un oggetto |
| G | Posare l'oggetto che hai in mano (o l'ultimo raccolto) |
| F | Serratura della porta o del contenitore guardato: chiudi/apri a chiave, scassina (grimaldello in mano) o forza (piccone, accetta, martello in mano) |
| Tab | Apre/chiude l'inventario: caselle, peso, cosa tenere nella mano principale e in quella secondaria, zaino |
| Q / rotellina | Cambia l'oggetto nella mano principale |
| Clic sinistro | Usa l'oggetto in mano (sparare, colpire, mangiare) |
| R | Ricaricare |
| N | Taccuino (non ancora fatto) |
| F3 | Mostra/nasconde la modalità debug |
| Esc | Libera il mouse (clic per riprenderlo) |

## Test della simulazione

La simulazione degli NPC si può testare senza aprire il gioco:

```
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
```
