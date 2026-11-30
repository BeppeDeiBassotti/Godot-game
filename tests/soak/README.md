# Prove lunghe

`paese_in_movimento.gd` fa girare la scena vera del paese (fisica, navmesh, porte,
NPC) per molte ore di gioco e controlla che nessun NPC resti bloccato.

```
godot --headless --fixed-fps 30 --path . --script res://tests/soak/paese_in_movimento.gd -- ore=24
```

- `ore=N`: ore di gioco da simulare (una giornata = circa 2 minuti e mezzo di calcolo).
- `diario=1`: stampa anche ogni cambio di azione di ogni NPC.

Esce con 1 se qualcuno ha rinunciato a una meta, è rimasto fermo più di
`MAX_STALL_SECONDS` secondi mentre voleva camminare, o non è mai arrivato dove andava.
La CI lo lancia con `tools/ci/prova_movimento.sh`.
