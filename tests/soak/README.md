# Prove lunghe

`paese_in_movimento.gd` fa girare la scena vera del paese (fisica, navmesh, porte,
NPC) per molte ore di gioco e controlla che nessun NPC resti bloccato.

```
godot --headless --fixed-fps 30 --path . --script res://tests/soak/paese_in_movimento.gd -- ore=24
```

- `ore=N`: ore di gioco da simulare (una giornata = circa 6 minuti di calcolo).
- `giorno=N` e `ora=H`: da quando cominciare (`giorno=4 ora=17` = giovedì alle 17, per vedere la partita a carte).
- `diario=1`: stampa anche ogni cambio di azione di ogni NPC.
- `severa=1`: fallisce anche per un solo `RESCUE` (il teletrasporto di soccorso) e per chi resta
  sospeso, non a terra e fermo, più di 2 secondi (appeso a uno spigolo). Stampa anche la caduta più veloce.
- `spari=0.1`: dopo tante ore dall'inizio quattro colpi in piazza; tutti scappano a casa e si guarda chi si incastra.

Esce con 1 se qualcuno ha rinunciato a una meta, è rimasto fermo più di
`MAX_STALL_SECONDS` secondi mentre voleva camminare, non è mai arrivato dove andava, o
ha saltato più di metà dei suoi impegni. In fondo stampa l'agenda di ognuno
(rispettati / in ritardo / saltati) e l'elenco degli impegni saltati.
La CI lo lancia con `tools/ci/prova_movimento.sh` (una giornata) e con `tools/ci/prova_mattina.sh`
(tre ore di mattina, `severa=1`, circa 2 minuti: la soglia "zero RESCUE").

## Giro di prova del giocatore

`giro_del_giocatore.gd` fa sulla scena vera quello che farebbe una persona alla tastiera,
ma a caso e in fretta: parla con ogni abitante scegliendo righe a caso (a mani vuote,
armato, con roba d'altri, con i soldi, alla porta), scrive frasi nel campo quando c'è,
usa ogni mobile, apre contenitori e finestre, salva e ricarica.

```
godot --headless --fixed-fps 30 --path . --script res://tests/soak/giro_del_giocatore.gd -- giri=9 seme=1
```

- `giri=N`: quante volte fa il giro di tutti gli abitanti (tra un giro e l'altro passano 5 ore di gioco).
- `seme=N`: la sequenza di scelte (stesso seme = stesse scelte).
- `stampa=1`: stampa ogni battuta e ogni riga scelta, per rileggere i dialoghi.

Esce con 1 se una battuta esce rotta (segnaposto o pezzi di `[[…]]`, `<<…>>`, `((…))`
rimasti, minuscola dopo il punto, battuta vuota), se un menu resta senza righe, se un
mobile non parte o non si ferma. In fondo dice quali tipi di riga ha visto e quali no.
La CI lo lancia con `tools/ci/giro_del_giocatore.sh`. Se aggiungi un tipo di riga o una
finestra, falla provare anche a lui.

## Routine degli abitanti (`routine_abitanti.gd`)

Controllo veloce (pochi secondi, senza far passare il tempo) che ogni abitante abbia quello che la sua giornata chiede: letto, catino e gabinetto in casa, luoghi e postazioni delle sue attività, luoghi aperti all'ora giusta, azioni degli impegni e degli obiettivi, chiavi delle porte chiuse di casa sua e del suo lavoro. Gli errori fanno uscire con 1; gli avvisi (postazioni contese, osteria chiusa a chiave quando Rosa non c'è) no.

    godot --headless --path . --script res://tests/soak/routine_abitanti.gd [-- json=/tmp/routine.json]

## Zone raggiungibili (`zone_raggiungibili.gd`)

Porta il giocatore, camminando con i suoi tasti, in ogni posto del paese: ogni luogo (case,
piani di sopra, edifici nuovi, stalla, cascina, pascolo, bosco, armeria), la cantina di Ernesto
fino alla botola, l'imbocco della miniera in cima ai tornanti, la fine di ogni sentiero, il
cartello della zona degli zombie, e dentro ogni casa scavalcando la finestra. Il percorso viene
dalla navmesh o, fuori dall'area cotta, dalle strisce di strade e sentieri di `valle.json`; le
porte le apre. Controlla anche che ogni postazione stia sulla navmesh.

```
godot --headless --fixed-fps 30 --path . --script res://tests/soak/zone_raggiungibili.gd -- solo=cantina traccia=1
```

- `solo=testo`: prova solo i posti il cui nome contiene il testo.
- `traccia=1`: stampa dove si trova il giocatore ogni 10 fotogrammi.

Esce con 1 se un posto non si raggiunge, e dice dove si è fermato e contro cosa sbatteva.
Dura poco più di un minuto. La CI lo lancia con `tools/ci/zone_raggiungibili.sh`.

## Case dalla posizione (`case_dalla_posizione.gd`)

Controlla che "sei in casa di qualcuno" (`Character.current_house`) voglia dire stare tra i
suoi muri: un giro di punti a un metro da ogni edificio non deve risultare in casa di
nessuno (sotto la gronda, accanto all'orto), e ogni casa con un padrone deve dare il suo
padrone. Con `-- mappa=1` stampa la pianta di ogni casa. Dura pochi secondi. La CI lo lancia
con `tools/ci/case_dalla_posizione.sh`. Se tocchi edifici, tetti o `BuildingZones`, lancialo.

## Reazioni umane (`reazioni_umane.gd`)

Rifà sulla scena vera le scene che facevano reagire male gli abitanti: il giocatore fermo
accanto all'orto di Ernesto (niente), a lungo dentro l'orto (gli chiede cosa ci fa), la sedia
di Don Livio presa in mano (un rimprovero con le parole di chi non è il padrone), portata via
(un avvertimento e una spiegazione da dare, non un ladro), rimessa a posto (gli passa), ed
Ernesto che dice a Giulia di un furto. Dura circa due minuti. La CI lo lancia con
`tools/ci/reazioni_umane.sh`. Se tocchi `Offense`, `YardRules`, `GrabRules`, `HomeTheft`,
`Hostility` o la percezione, lancialo.

`mappa_casa.gd -- casa=negozio mezzo=4` disegna in caratteri la pianta delle collisioni di un
edificio (passo 10 cm, a tre altezze): serve a trovare il mobile che chiude un passaggio.

## Costo dei tick (`costo_dei_tick.gd`)

Misura sulla scena vera quanto dura un tick cognitivo (`NpcMind.tick` con il contesto di
`WorldState`) con gli abitanti di oggi e, se `menti` è di più, con quelle menti (le menti in
più sono copie senza corpo). I tick vanno al ritmo vero del gioco (uno ogni 1,25 secondi veri
per mente), a gruppi sparsi sulla giornata. Il limite è **relativo**: il pensiero di un secondo
non deve superare 0,48 volte un lavoro di riferimento fisso misurato sulla stessa macchina
(4 ms là dove è stato tarato), un tick solo 0,96 volte (8 ms). Così vale uguale sul PC di casa
e in CI, dove gira con `tools/ci/costo_dei_tick.sh` (pochi secondi). Lancialo quando aggiungi
abitanti o un sistema che ogni mente guarda a ogni tick.

    godot --headless --fixed-fps 30 --path . --script res://tests/soak/costo_dei_tick.gd -- menti=20 ore=24

Misura del 13/12/2026 (16 abitanti, macchina cloud): 0,15 ms a tick, di cui 0,05 il contesto;
1,9–2,0 ms al secondo (0,24 volte il riferimento), tick più lungo 2,5–3,9 ms. Prima della PR
che ha diradato i ripensamenti (bisogno urgente e impegno in arrivo) erano 0,27 ms a tick e
3,4–4,4 ms al secondo.

## Copertura delle voci (`copertura_voci.gd`)

Legge le voci vere (`data/dialogue/voci/*.tres`) e dice, abitante per abitante, dove non ha
parole sue, dove ne ha una sola e la ripeterà, quali frasi sono doppie, di quali altri
abitanti e di quali posti non ha niente da dire, e quante scene scritte a mano ha. L'elenco
delle situazioni lo ricava dal codice (le costanti `LINES`, le chiamate a `say_or`, gli
storylet). Non fa partire il paese: dura pochi secondi. Regole e soglie nella scheda 19
(`docs/schede/19_copertura_e_scene.md`).

```
godot --headless --path . --script res://tests/soak/copertura_voci.gd -- solo=rosa
```

- `solo=id`: un abitante solo, con ogni casella per esteso.
- `tutto=1`: tutte le caselle di tutti.
- `md=percorso`, `json=percorso`: scrive la tabella in Markdown o il rapporto intero in JSON.
- `minimo=N`: esce con 1 se la copertura totale è sotto N per cento.

Esce con 1 per una situazione che nessun codice chiede (un refuso nella chiave: quelle frasi
non verrebbero mai dette), per una scena scritta a mano con un errore (`SceneCheck`), per una
voce che manca. I buchi di copertura non fanno fallire: sono la misura di quanto resta da
scrivere. La CI lo lancia con `tools/ci/copertura_voci.sh`, che ha il minimo sotto cui fallisce:
chi aggiunge frasi lo alza. Se tocchi le voci, lancialo.

## Scena in Ink nel gioco

`scena_ink_in_gioco.gd` parla a Bill sulla scena vera con le condizioni della scena "Sei anni"
(in Ink, `data/dialogue/ink/sei_anni.ink`), sceglie due righe, chiude e controlla registro,
indizio e che la scena non riparta. La CI la lancia con `tools/ci/scena_ink.sh`.

## Scene recitate

`scene_recitate.gd` (scheda 24, pilastro 5) rifà sulla scena vera le scene in cui il
giocatore ha visto un abitante comportarsi in modo poco credibile, e pretende la reazione
giusta: oggi Rosa terrorizzata che non apre il dialogo e dice la sua battuta sopra la
testa, e il terrore che arriva a dialogo aperto e lo chiude. Ogni comportamento nuovo
della scheda 24 aggiunge qui la sua scena. Dura pochi secondi.

```
godot --headless --fixed-fps 30 --path . --script res://tests/soak/scene_recitate.gd
```

La CI lo lancia con `tools/ci/scene_recitate.sh`.

## Porte richiuse

`porte_richiuse.gd` (scheda 24) fa girare la scena vera per tre ore di sera (dalle 17,
quando tutti rientrano) e fallisce se una porta aperta da un abitante resta aperta più di
20 secondi senza che nessuno ci passi (chi cammina o spinge per passare). Nata dal difetto
visto dall'utente il 10/12/2026: chi si fermava in piedi appena dentro casa teneva la porta
aperta per sempre.

```
godot --headless --fixed-fps 30 --path . --script res://tests/soak/porte_richiuse.gd -- ore=3 ora=17
```

La CI lo lancia con `tools/ci/porte_richiuse.sh`.

## Chi bussa

`chi_bussa.gd` rifà la prova dell'utente del 24/12/2026: il giocatore bussa da Ernesto mentre
Ernesto è in giardino. Pretende che Ernesto risponda da fuori e gli vada incontro senza
rientrare, che dopo il sì apra lui la porta, che la porta resti aperta finché il giocatore
è ancora fuori e si richiuda quando è entrato; poi, con Ines in casa, che apra lei e dica
dov'è il marito. Dura meno di un minuto.

```
godot --headless --fixed-fps 30 --path . --script res://tests/soak/chi_bussa.gd
```

La CI lo lancia con `tools/ci/chi_bussa.sh`. Se tocchi `VisitRules`, `NpcDoorVisit`, le porte
o `DoorTalk`, lancialo.

## Panico in piazza

`panico_in_piazza.gd` (scheda 24, prestazioni) porta il giocatore in piazza alle 10.30,
misura il fotogramma con il paese calmo, poi spara quattro colpi e misura il paese in
panico (tutti corrono a casa e tremano). Fallisce se il panico costa più di 1,5 volte la
calma o se i terrorizzati sono troppo pochi per misurare qualcosa. Il confronto è tra due
misure sulla stessa macchina, quindi vale anche su un computer lento.

```
godot --headless --fixed-fps 30 --path . --script res://tests/soak/panico_in_piazza.gd
```

Non è in CI (i tempi sui server condivisi ballano): lanciarla quando si toccano il corpo,
il movimento o le reazioni di paura.

## Fermi sulla porta e rifugio in casa

`fermi_sulla_porta.gd` (scheda 24) misura chi resta fermo a meno di 1,6 m dal vano di una
porta, e per quanto (`ore=3 ora=18`). `rifugio_in_casa.gd -- chi=ernesto` spaventa un
abitante per un'ora e pretende che sia dentro casa, vicino al letto, con la porta chiusa a
chiave. Sono prove brevi, non in CI.

## Dopo un pugno

`gigi_picchiato.gd` (scheda 24, segnalazione del 13/12/2026): dà un pugno a Gigi e pretende
che l'umore cambi, che passato un quarto d'ora ti lasci avvicinare a piedi e a mani vuote e
apra il dialogo per farti spiegare, e che quando non c'è più niente da spiegare lo dica a
parole. Prova breve, non in CI.

## Spari in piazza

`spari_in_piazza.gd` (revisione del 13/12/2026, C1, I1, I4, I7): terrorizza tutto il paese e
dopo mezz'ora di gioco pretende che nessun terrorizzato abbia la mente su un'azione fuori
dai muri di casa sua e che chi è in casa sua risulti "a casa". Prova breve, non in CI.

`fuori_dalla_porta.gd` (prova di gioco del 13/12/2026): il giocatore è chiuso in casa di Don Livio,
porta chiusa a chiave, e l'appuntato lo insegue. Pretende che aspetti davanti alla porta, fuori,
senza rimedi da bloccato contro l'anta. Quaranta secondi, in CI (`tools/ci/fuori_dalla_porta.sh`).

`strada_senza_gradini.gd` (22/12/2026): centinaia di capsule come il giocatore attraversano strade,
sentieri e bordo della piazza su `terreno.glb` da solo; nessuna deve piantarsi contro un bordo.
Dieci secondi, in CI (`tools/ci/strada_senza_gradini.sh`).
