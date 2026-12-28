# Modelli 3D: come sono fatti e come si modificano

## In breve

- I modelli **non si disegnano a mano**: li crea uno script Python, `tools/modelli/genera_case.py`, che scrive file `.glb` in `assets/modelli/`.
- Tutti i modelli usano **una sola texture**, `assets/modelli/palette.png`: una griglia di caselle di colore pieno. Ogni faccia di un modello "pesca" il colore di una casella. Risultato: stile low-poly a colori pieni, come chiede il GDD ("poligoni pieni senza texture").
- I `.glb` si aprono anche in **Blender** (File → Import → glTF), se un giorno vuoi ritoccarne uno a mano.

## Rigenerare i modelli

Serve Python 3 con Pillow; per le case anche numpy ed embreex, che calcolano le ombre negli angoli (`pip install pillow numpy embreex`). Dalla cartella del progetto:

```
python3 tools/modelli/genera_case.py
```

Poi apri Godot: si accorge che i file sono cambiati e li reimporta da solo.

## Cambiare una casa

Ogni casa è una funzione in `tools/modelli/genera_case.py` (`casa_ernesto()`, `casa_rosa()`, ...) che riempie uno `Style` con i parametri: misure, materiali dei muri, colore degli scuri, balcone sì/no, lato della scala, posizione della porta, casa in rovina. Cambia un numero, rilancia lo script, guarda il risultato nella scena di anteprima.

I pezzi comuni (muri con aperture, solaio, scala, tetto in piode, balcone, camino) stanno in `tools/modelli/kit_casa.py`. La scrittura del `.glb` sta in `tools/modelli/lowpoly.py`. `genera_case.py casa_rosa osteria` rigenera solo gli edifici nominati.

### Struttura e vestito

`kit_casa.py` fa solo la **struttura** (muri dritti, solai, scala, tramezzi, collisioni). Quello che si vede lo costruisce `tools/modelli/vestito_casa.py` leggendo muri, aperture e vani della casa, quindi si adatta da solo a una pianta nuova. Sono tutti volumi chiusi, niente piani appoggiati.

- `Vestito`: fuori. Pietre una per una, intonaco, tronchi e assi, cornici, scuri, fioriere, balcone, camino, tetto di lastre di pietra sovrapposte, campanile. Non contiene collisioni: quelle del kit non cambiano.
- `Interni`: dentro, stanza per stanza. Il tipo di stanza viene da `stanze_paese.py` e la tabella `USI` dice pavimento e rivestimento: cotto e piastrelle in cucina, piastrelle in bagno (ogni bagno di un colore solo, scelto dalla tabella `BAGNI`: bianco, azzurrino o blu, con leggeri cambi di tonalità), assi e perline in camera, tinello e studio, pietra in dispensa. Una stanza di tipo nuovo = una riga in `USI`.
- `ombre()`: l'ombra negli angoli, calcolata una volta e scritta nei colori dei vertici. Durante il gioco non costa niente. Quella in tempo reale è un'altra cosa (`world/ombra_angoli.gd`).

Nel `.glb` escono i nodi `Casa` (muri e mobili fissi), `Interni`, `Vestito`, `Vetri` e la collisione. All'importazione passa `tools/importa_casa.gd` (scritto nel `.import`): fa leggere al materiale i colori dei vertici, che altrimenti Godot ignora, toglie le ombre portate a `Vestito` e `Interni` (le fa già `Casa`) e nasconde `Interni` oltre i 30 metri. Un edificio nuovo va importato una volta e poi rigenerato, così il suo `.import` riceve lo script.

## Palette

I nomi dei colori sono in `PALETTE` dentro `tools/modelli/lowpoly.py` (per esempio `pietra`, `piode`, `legno_scuro`, `intonaco_rosa`, `verde_scuri`). Per cambiare un colore in **tutti** i modelli basta cambiare il suo valore RGB e rigenerare. Per aggiungerne uno, aggiungilo **in fondo** alla lista, così le caselle esistenti non si spostano. I colori della natura (funghi, fiori, animali) stanno in una lista a parte, `PALETTE_NATURA`, che occupa le caselle da `NATURA_START` (192) in poi: `PALETTE` può crescere fino a 192 colori senza toccarli. Funghi, fiori, frutti e animali li genera `tools/modelli/genera_natura.py`; il Lungo, la creatura del bosco di notte, `tools/modelli/genera_creatura.py` (`assets/modelli/creature/lungo.glb`, con testa e braccia in nodi a parte col loro perno).

L'import di `palette.png` ha la compressione VRAM disattivata (`detect_3d/compress_to=0`) e i modelli usano il filtro "nearest": così i colori restano esatti anche da lontano.

## Convenzioni

- Unità in metri, asse Y in alto.
- La porta di ogni casa guarda verso **+Z**, il "davanti" dei modelli in Godot. Per orientare una casa nella scena ruotala sull'asse Y.
- L'origine è al centro della pianta, a livello del pavimento (y = 0): la casa va appoggiata sul terreno.
- Ogni `.glb` contiene un nodo visibile (`Casa` o `Fontana`) e un nodo `Collisione-colonly`: Godot lo trasforma da solo in un corpo statico invisibile (muri, pavimenti, tetto, una rampa sotto la scala per salire senza incastrarsi).
- Le case sono **visitabili**: muri spessi 35 cm, porta aperta (100 × 210 cm), piano terra alto circa 2,8 m, scala interna fino al piano di sopra, porta-finestra sul balcone.

## Le case di Pianvecchio

| File | Chi ci abita | Stile |
| --- | --- | --- |
| `casa_ernesto.glb` | Ernesto | Baita tutta in pietra con tetto in piode; legnaia, banco da intaglio, orto recintato |
| `casa_rosa.glb` | Rosa | Intonaco rosa antico, cantonali in pietra, balcone in ferro con gerani, cassetta della posta gialla |
| `casa_don_livio.glb` | Don Livio | Canonica bianca e simmetrica, meridiana dipinta, panchina di pietra |
| `casa_giulia.glb` | Giulia | Casa walser del nonno: base in pietra, tronchi scuri, pertiche per il fieno, pannello solare e antenna |
| `casa_ottavio.glb` | Ottavio | Stalla in pietra con abitazione sopra, rascard su "funghi" di pietra, recinto delle capre, fieno |
| `casa_giocatore.glb` | Il giocatore | La casa della zia, in rovina: tetto bucato, finestre sbarrate, scuri rotti, edera |
| `osteria.glb` | Rosa (ci lavora) | Osteria "Al Cervo": intonaco ocra, insegna con le corna, bancone con le bottiglie, tre tavolate, stufa |
| `chiesa.glb` | Don Livio | Chiesetta bianca a navata unica, rosone, banchi, altare; campanile di pietra con campana e orologio |
| `municipio.glb` | il sindaco (dalla 0.7) | Comune: piano terra di pietra chiara con la scuoletta (lavagna, cattedra, tre banchi) e l'ufficio del sindaco (scrivania col timbro, schedario, archivio); sopra l'appartamento. Balcone di ferro, tricolore, orologio fermo sul timpano, campaniletto a vela, lapide |
| `negozio.glb` | la Pina e Nino (dalla 0.7) | Alimentari: pietra sotto e legno sopra, tenda a strisce, cassette di frutta fuori; banco con bilancia e cassa, scaffali pieni, dispensa nel retro; casa sopra |
| `caserma.glb` | l'appuntato (dalla 0.7) | Carabinieri: intonaco grigio, inferriate al piano terra, tabella blu e bandiera; ufficio con la macchina da scrivere, cella con la porta a sbarre (`anta_sbarre()`, nodo `cella_caserma`), armadio dei reperti; stanza sopra |
| `ambulatorio.glb` | il medico (dalla 0.7) | Casa del medico: intonaco ocra, targa d'ottone, lanterna con la croce; lettino, paravento, scrivania, armadietto dei farmaci, tabella della vista, bilancia; casa sopra |
| `casa_maestra.glb` | la maestra (dalla 0.7) | Casetta di legno su base di pietra, scuri azzurri, bicicletta col cestino, vasi di lavanda; libreria e pile di libri |
| `baita_margaro.glb` | il margaro (dalla 0.7) | Baita a un piano fuori paese (ovest, sul sentiero del bosco): pietra a secco, piode scure, caldaia di rame per la toma, forme sulla mensola; fuori abbeveratoio, latrina, legnaia e il recinto della capra con la tettoia |
| `fontana.glb` | — | Fontana ottagonale della piazzetta con catino e quattro cannelle; nodo `Acqua` separato |

Gli edifici della 0.7 stanno in `tools/modelli/edifici_paese.py` (`EDIFICI`): le botteghe (comune, negozio, caserma, ambulatorio) hanno l'appartamento al piano di sopra con `arreda_sopra()` (letto, lavabo, gabinetto, cucina col lavello, tavolino, frigo, credenza, baule, comodino), così il piano terra resta libero per il mestiere. La baita è `Baita`, una casa del kit a un piano solo.

Dentro ogni casa `tools/modelli/arredo_interni.py` mette tavolo e panche, stufa, lavello con il rubinetto, e al piano di sopra letto e cassapanca (`double_bed=True` per le coppie: matrimoniale largo 1,5 m, nelle case di Ernesto e Rosa; un letto in più per un altro di casa va in `punti["letti_extra"][id]`, e `genera_paese.py` ne fa il luogo `letto_<id>`, come la brandina di Michele e quella di Nino sopra il negozio). Anche il sindaco abita sopra la sua bottega: `("aldo", "municipio")` dà `casa_aldo` e `letto_aldo`, e `municipio` resta il luogo del comune. Chi abita sopra una bottega sta in `CASE_NPC` con l'edificio della bottega (`("pina", "negozio")`): la sua casa diventa il luogo `casa_<id>` (`casa_di()`); lavabo, gabinetto, cucina e tavola dell'appartamento di sopra (`arreda_sopra()`) sono di quella casa (`luogo_di()`), perché il nome dell'edificio è già il luogo della bottega (la casa della zia ha solo un tavolo). `arreda_casa()` restituisce anche i punti utili agli NPC (ingresso, centro della stanza, lavello, letto), che il generatore del paese usa per i luoghi.

Le stanze di dietro delle sei case (dispense, tinello, studio, camera oscura, guardaroba, ripostigli) le arreda `tools/modelli/arredo_stanze.py`: una funzione per stanza nella tabella `STANZE`. I mobili si disegnano con il dietro a z=0 e `Stanza` li posa contro il muro giusto (`al_fondo`, `al_libero` = il muro lontano dalla scala, `al_chiuso`, `al_tramezzo`), così valgono anche per le case specchiate; `Stanza.oggetto()`, `riempi()` e `libri()` ci mettono sopra oggetti veri.

## Paesaggio

`tools/modelli/genera_paesaggio.py` crea in `assets/modelli/paesaggio/`:

- `terreno.glb`: la valle, 1 × 1 km. Un torrente scende lungo tutto il fondovalle 48 m a est della strada. Il paese sta in una conca piatta (raggio 45 m), i versanti salgono subito fino a 200–300 m con roccia e neve in cima. Una strada arriva da sud e una riparte verso nord lungo il fondovalle (per ora non portano da nessuna parte). Contiene anche la piazza lastricata. La logica è in `tools/modelli/terreno.py` (rumore deterministico: stesso seme, stessa valle). Attorno al paese i versanti sono a **pianori**: gradini di 5 m con una scarpata ripida tra l'uno e l'altro (svaniscono oltre 190–290 m dal centro, così le cime restano naturali). I punti dove serve terreno piatto (cascina, piazzale della miniera, fermata) sono in `FLATS`; l'imbocco della **miniera** sta in cima al sentiero `MINE_PATH` (`mine_spot()`: poco oltre la fine, girato verso chi sale) e la sua spianata si aggiunge da sola. **Sentieri** di terra a tornanti (`_paths()`, larghi 2,4 m, pendenza al massimo 13%, curve dei tornanti rotonde) salgono da un pianoro all'altro e uno va dritto alla cascina. **Strade e sentieri** sono strisce con spessore (`_strip`): il terreno sotto è spianato alla quota del loro centro per `CORRIDOR_FLAT` metri oltre il bordo (così nessun triangolo del terreno, largo 4 m, la buca), la cima sta 12 cm (strada) o 8 cm (sentiero) più su e i fianchi di pietra scendono sotto terra; dove un sentiero passa sopra un altro più basso, o in curva, il terreno prende la quota più bassa e il fianco diventa un muretto. Strade e sentieri hanno la collisione. La strada è ghiaia scura (`ghiaia_strada`) con due solchi delle ruote e una striscia d'erba a tratti in mezzo (`_road_marks()`, solo vista, 2,5 cm sopra la ghiaia); ai lati di strade e sentieri l'erba è calpestata (`VERGE_W`), e nei prati ci sono chiazze d'erba secca e di muschio. `tests/unit/test_roads_on_terrain.gd` controlla sui triangoli veri di `terreno.glb` che il terreno non spunti mai sopra una striscia e che i fianchi arrivino a terra. `tests/unit/test_buildings_grounded.gd` controlla che nessun edificio o arredo resti sospeso sopra il terreno: se spostando qualcosa fallisce, aggiungi un pianoro in `FLATS`. Il nodo `Terreno-col` ha la collisione esatta, quindi ci si cammina sopra.
- **Suolo attorno al paese** (`tools/modelli/suolo.py`, dentro `terreno.glb`: nodi `TerrenoVicino0…`, con la loro collisione): al posto dei quadrati da 4 m di `terreno.py`, facce da 80 cm fino a 72 m dal centro e da 2 m fino a 120 m. Quanto è gibboso e irregolare lo dicono `RELIEF` e `JITTER`. Le gobbe si spengono sotto case, arredo, luoghi e tronchi (lette da `world/paese.tscn` e `valle.json`), lungo strade e rive e sui pendii ripidi. **Se sposti una casa, uno steccato o un oggetto a terra**, dopo `genera_paese.py` rigenera anche `terreno_glb()` di `genera_paesaggio.py` (venti secondi). Prove: `tests/unit/test_fine_ground.gd` (fessure, cose sospese) e `tools/ci/strada_senza_gradini.sh` (ci si cammina).
- **Torrente** (`tools/modelli/fiume.py`, dentro `terreno.glb`: nodi `Greto0…`, `SassiGreto0…`, `GretoCollisione` e `SpondeCollisione`): anse, letto con pozze e salti d'acqua, spiaggette di ghiaia, massi (quelli alti più di 30 cm si urtano), ciottoli e ciuffi, un guado dove passa un sentiero. I bordi scendono sotto il terreno vero, come per le strade. Le sponde sono prato e l'erba ci cresce; sul greto no (`prato.gd` e `bosco_natura.gd` saltano i corpi che si chiamano `Greto`). L'acqua che scorre la fa in gioco `StreamWater` (`world/nature/torrente.gd` + `torrente.gdshader`, superficie in `sim/world/stream_surface.gd`) dalle righe di `data/terreno/torrente.json`, scritto dallo stesso generatore; il vecchio nodo `Torrente`, la striscia azzurra, resta solo per l'editor. Il rumore dell'acqua segue il punto più vicino a chi ascolta. Per rigenerare: `terreno_glb()` in `genera_paesaggio.py`, poi `valle.py` (toglie gli arbusti finiti nell'acqua). Foto: `tools/foto/foto_fiume.gd`. Test: `tests/unit/test_stream.gd`.
- **Strade, sentieri e piazza** (`tools/modelli/strade.py`, dentro `terreno.glb`: nodi `Strade0…`, `SassiStrada0…` a quadrati di 125 m, e `StradeCollisione`): nascono dalle linee centrali di `terreno.CORRIDORS`, quindi un vialetto nuovo in `PATHS` prende da solo forma, bordi e attacchi. **Niente gradini**: i bordi, i capi, gli incroci e l'attacco alla piazza scendono sotto i triangoli veri del terreno (`Ground`); dove il terreno accanto è più basso il bordo si allarga in una scarpata, e solo oltre `WALL_DROP` (1,2 m) c'è un muretto. Sulla collisione il piano è liscio, i solchi si vedono soltanto. Entro `PAVED_R` metri dal centro le ruote corrono su due file di lastre. Per rigenerare solo questo: `terreno_glb()` in `genera_paesaggio.py`. Foto: `tools/foto/foto_strada.gd`. Prova: `tools/ci/strada_senza_gradini.sh`.
- `montagne.glb`: cime di sfondo su tre file (a 1,2, 1,6 e 2 km): massicci larghi con la cresta che scende morbida tra una cima e l'altra, una spalla a metà versante (boschi e prati scuri ai piedi della prima fila) e canaloni di neve in cima. La fila più lontana è più bassa: la nebbia la stacca dalle altre.
- arbusti del sottobosco (`arbusto_<nome>.glb`, in `SHRUBS`): `nocciolo`, `rovo` (con le more), `felce` (arrugginita d'autunno), `ginepro`, `rododendro` (con gli ultimi fiori rosa), `sambuco`, `ciuffo` (erba alta e secca). Li sparge `tools/modelli/valle.py` (`place_shrubs()`, chiave `shrubs` di `valle.json`: più fitti sotto gli alberi e a macchie, tipi diversi per zona e quota, mai su strade, sentieri, torrente, radure e nel paese) e li pianta `world/sottobosco.gd`: solo vista, senza collisioni (ci si passa attraverso), fuori da `Navigazione`, a quadrati di 64 m che spariscono oltre 160 m (felci e ciuffi oltre 70 m). `tests/unit/test_shrubs.gd` li controlla.
- alberi (le chiome delle latifoglie sono grumi di rotazione `zolla()`, chiari in cima e scuri sotto; foto di tutti in fila con `tools/foto/alberi.tscn`): `abete_alto` e `abete_basso` (abete rosso), `abete_medio` (abete bianco), `larice` (giallo d'autunno), `betulla`, `faggio`, `castagno` (con i ricci), `quercia`, `pioppo` (lungo il torrente).
- cascina: `cascina` (stalla di pietra con le arcate, fienile, poste, mangiatoia, abbeveratoio, letamaio), `recinto_pascolo` (steccato 26 × 20 m con il cancello), `mucca`, `capra`.
- arredo: `panchina`, `lampione`, `fioriera`, `tiglio` (l'albero della piazza), `bacheca` (per avvisi e biglietti; una sta davanti al municipio con le ordinanze), `riparo` (la tettoia di Bill con il sacco a pelo), `carretto`, `botte`, `cartello`, `fermata` (palo della corriera con panchina) e `miniera` (sperone di roccia con il portale sbarrato, binari e carrello).

Gli alberi si spargono con il nodo `world/pineta.gd`. Nel paese la pineta legge le posizioni da `data/terreno/valle.json` (vedi "Zone della valle"); senza JSON sceglie lei: modelli, quanti alberi e l'anello in cui metterli. Ogni albero si appoggia al terreno con un raggio verso il basso e salta strade, pendii troppo ripidi e quote sopra il limite del bosco. Stesso seme = stesso bosco. Usa una MultiMesh (migliaia di alberi costano pochissimo) e un cilindro di collisione per tronco.

### Stile cartoon della natura (dal 22/12/2026)

Alberi, cespugli ed erba che si vedono in gioco **non sono più i glb**: le forme nascono da codice all'avvio in `world/nature/nature_shapes.gd` (`NatureShapes`: chiome a ciuffi scure sotto e chiare sopra, abeti a balze, betulle col tronco chiaro, sassi col muschio, fiori, erba). I glb di alberi e arbusti restano e danno solo **il nome della specie e l'altezza** (`NatureShapes.tree(specie, variante, altezza)`, `NatureShapes.shrub(specie, altezza)`): una specie nuova è un glb nuovo più una riga lì. Colore nei vertici, niente texture; solo volumi veri e chiusi.

- **Riferimento degli alberi** (immagine mandata dall'utente il 22/12/2026): abeti slanciati con tronco sottile e scuro e sette balze nette (`fir`); albero grosso con tronco scuro e contorto, radici, rami in vista e chioma larga e schiacciata (`broadleaf`: quercia, castagno, faggio, tiglio). Ogni forma deve avere le facce in fuori: lo controlla `tests/unit/test_nature_shapes.gd`.
- **Chiome** (`NatureShapes._tuft`; l'utente il 24/12/2026 voleva gli alberi "puliti", con più definizione nella parte verde): ogni chioma è fatta di ciuffi tondi e regolari, **curvi anche sotto** (una prova con l'orlo a punte e il fondo piatto non gli è piaciuta), chiari in cima e scuri in basso, messi in ordine su più piani sfalsati. Niente vertici spostati a caso e niente macchie di colore a caso: la varietà viene da specie, variante, altezza e rotazione. Tronchi e rami sono lisci e finiscono dentro un ciuffo. Il pioppo è una fiamma di ciuffi attorno al tronco.
- **Cespugli** (`world/nature/bush_shapes.gd`, `BushShapes`; l'utente il 24/12/2026 li voleva "più definiti", al livello del resto): rametti in vista, una massa scura all'interno e sopra foglie grosse e piene, disposte come tegole. Ogni specie ha sagoma, foglie e fiori o frutti suoi: nocciolo alto a più fusti, sambuco con le ombrelle bianche, rododendro compatto coi mazzetti rosa, rovo basso coi tralci ad arco e le more, ginepro a fiamme strette, e il cespuglio tondo dei prati. La versione da lontano ha gli stessi grumi senza foglie.
- **Betulle** (`NatureShapes.birch`; l'utente non voleva "pezzi di tronco bianco, nero"): la corteccia è un solido unico tutto chiaro, con segni scuri bassi pochi centimetri e larghi uno o due lati su otto, mai fasce attorno al tronco.
- **Bosco** (`world/pineta.gd`): a quadrati di 64 m. Entro `near_distance` (64 m dal centro del quadrato) una MultiMesh per specie e variante con la forma rifinita; oltre, tutto il quadrato è **una sola forma fusa e leggera** con le stesse chiome (un disegno per quadrato).
- **Sottobosco** (`world/sottobosco.gd`): quadrati di 32 m; ognuno ha la forma rifinita fino a 42 m dal suo centro e una leggera senza ombra fino alla distanza di vista.
- **Alberi messi a mano e verde del terreno** (`world/nature/stile_natura.gd`, nodo `StileNatura` della scena di gioco): i tigli e gli alberi dell'arredo prendono la chioma nuova; terreno e montagne passano allo shader `terreno_cartoon.gdshader`, che rende brillante il verde dei prati lasciando la tavolozza com'è.
- **Prato** (`world/nature/prato.gd`, nodo `Prato`; regole pure in `sim/world/meadow_rules.gd`, test `tests/unit/test_meadow.gd`): l'erba scelta dall'utente il 28/12/2026 tra dieci proposte, in tre strati, più fiori a chiazze, sassi e cespugli sparsi. (1) Un **tappeto** di fili piatti, corti e fitti e (2) **ciuffi a ventaglio** sparsi a gruppetti (`GrassShapes.carpet()` e `fan()` in `world/nature/grass_shapes.gd`, materiale `prato.gdshader`); (3) **segni dipinti** sul verde del terreno, fermi (`segni_erba.png`, fatta da `tools/modelli/segni_erba.py`, letta da `terreno_cartoon.gdshader`; `forza_segni` dice quanto si vedono). L'erba del prato è l'unica eccezione alla regola "solo volumi veri". Ogni pezzo prende il colore del terreno sotto (`MeadowRules.ground_color`, lo stesso conto dello shader del terreno: se cambia uno, cambia l'altro) e segue la pendenza. Quanta erba: `MeadowRules.CARPET_SIDE`, `TUFT_SIDE`, `CLUMPS`; quanto alta: `Meadow.GRASS_SIZE`. Nasce a quadrati di 8 m attorno alla camera (uno per fotogramma) e sparisce dietro; ogni quadrato dà sempre la stessa erba. Rifinita entro 12 m, poi leggera e sempre più rada fino a 32 m. **Cresce solo dove il terreno è prato** (colore verde della tavolozza), mai su strade e sentieri, sotto mobili e oggetti bassi, dentro le case, nel torrente, sopra i sassi, né entro 11,4 m dal centro della piazza. Solo decorazione: niente collisioni, navmesh o salvataggio. Un prato piano fatto da una scena e non dal terreno (lo spiazzo attorno all'arena) entra nel gruppo `Meadow.LAWN_GROUP`: sia il corpo fisico sia i piani d'erba.
- **Ombra**: l'erba del prato ha la normale del terreno, quindi luce e ombra sono quelle del prato sotto. Fiori, felci ed erba alta del sottobosco usano ancora `world/nature/erba.gdshader`, che prende meno luce diffusa alla base (l'utente vedeva l'erba "chiara" all'ombra).
- **Vento** (chiesto dall'utente il 28/12/2026): le raffiche stanno in `world/nature/vento.gdshaderinc`, una funzione sola per tutto, e attraversano il paese nella stessa direzione. L'erba (`prato.gdshader`, `erba.gdshader`) si piega di circa metà altezza; alberi e cespugli (`fronde.gdshader`) si piegano secondo l'alfa del vertice, che `NatureShapes._commit_leafy` scrive da `bend_at()`: 0 al piede del tronco, 1 in cima a un albero alto, poco nei cespugli. Il movimento dipende solo dal posto e dal tempo, così la forma vicina e quella lontana si muovono insieme. Una pianta nuova si chiude con `_commit_leafy(st, altezza)`, un sasso con `_commit(st)`. Le collisioni non si muovono.
- **Peso** (triangoli per inquadratura, `tools/foto/foto_resa.gd`): prima 0,9–1,5 milioni, poi 1,3–2,0 con la natura nuova; coi cespugli a foglie 1,5–2,2 (circa il 20–30% in più nei prati). Se serve alleggerire: `near_distance` di pineta e sottobosco, `MeadowRules.END` e `CARPET_SIDE`. L'erba a tappeto costa il 4–9% in più di quella a cornetti.

Per vederle tutte insieme apri `res://world/anteprima_modelli.tscn` e premi **F6** (esegui la scena corrente): si gira a piedi come nel gioco.

### Cartelli e insegne

- I modelli dei cartelli stanno in `tools/modelli/cartelli.py` (rifà solo quelli: `python3 tools/modelli/cartelli.py`), le tavole delle insegne nei generatori degli edifici.
- Le scritte non stanno nel modello: sono nodi `Scritta` (`world/scritta.gd`), lettere piene in rilievo. **Niente `Label3D` su cartelli e insegne.** `lettering` sceglie la mano (`intaglio`, `pennello`, `osteria`, `bottega`, `lapide`, `smalto`), `height` l'altezza delle maiuscole, `max_width` la larghezza della tavola: se il testo è lungo si rimpicciolisce.
- Per cambiare le parole di un cartello: apri la scena in `world/cartelli/`, clicca la scritta e cambia **Text** nell'Ispettore. Le insegne dei negozi stanno nella tabella `INSEGNE` di `genera_paese.py`.
- I caratteri sono in `assets/font/`, licenze in `assets/font/LICENZE.md`. Un carattere nuovo deve essere semplice: quelli con i bordi ruvidi pesano migliaia di triangoli.
- Foto di tutti: `tools/foto/foto_cartelli.gd`.

## Zone della valle

`tools/modelli/valle.py` divide la valle in zone e decide dove sta ogni albero; scrive `data/terreno/valle.json` (quote del terreno, punti del torrente, pascoli, fasce, alberi). Zone, in ordine di priorità:

| Zona | Dove | Alberi |
| --- | --- | --- |
| `torrente` | entro 12 m dal torrente, sotto i 60 m | pioppi, betulle |
| `pascolo` | prati concimati attorno alla cascina | quasi niente |
| `paese` | entro 34 m dalla fontana | nessuno |
| `bassa` | sotto i 20 m (fino a 880 m s.l.m.) | castagni, faggi, betulle, querce |
| `media` | 20–60 m (fino a 1040 m s.l.m.) | faggi e abeti |
| `alta` | 60–190 m (fino a 1560 m s.l.m.) | abeti rossi e larici |
| `alpeggio` | sopra i 190 m | nessuno |

Le quote sono metri di gioco sopra la piazza; s.l.m. = 800 + 4 × quota. Il gioco legge lo stesso file con `TerrainZones` (`sim/world/terrain_zones.gd`): `TerrainZones.shared().zone_at(pos)`, `altitude_at`, `altitude_slm`, `distance_to_river`, `is_pasture`, `trees_near(pos, raggio)` (specie, posizione e distanza degli alberi vicini) e `species_near`. Funghi, flora e fauna lo usano per sapere dove nascono. Specie: `betulla`, `faggio`, `castagno`, `quercia`, `pioppo`, `abete_rosso`, `abete_bianco`, `larice`.

Per spostare la cascina, i pascoli o le radure cambia le costanti in cima a `valle.py` e rilancia `genera_paese.py` (che chiama anche `valle.py`).

## Il paese montato: `world/paese.tscn`

`tools/modelli/genera_paese.py` scrive `world/paese.tscn`, che la scena di gioco (`world/test_scene.tscn`) istanzia:

- **`Navigazione`** (NavigationRegion3D con `world/navigazione.gd`): terreno, fontana, edifici, arredo e pineta. All'avvio cuoce la navmesh dalle loro collisioni (circa 1 secondo), così gli NPC girano attorno alle case ed entrano dalle porte.
- **`Montagne`** di sfondo.
- **`Luoghi`**: i `Marker3D` con `place_marker.gd`. `piazzetta` (fontana, acqua), `osteria` (al bancone, acqua, 11–24), `chiesa`, una per ogni casa (al centro della stanza; quella di Ernesto davanti al lavello, con l'acqua), `stalla` (davanti al recinto delle capre), `bosco`, `miniera` (il piazzale in basso, dove vanno gli abitanti), `imbocco_miniera` (in cima ai tornanti, col banco del fabbro: fuori dalla navmesh, ci arriva solo il giocatore), `fermata`, `cascina` (davanti alle arcate) e `pascolo`. Gli edifici della 0.7 hanno il loro luogo (`municipio`, `negozio`, `caserma`, `ambulatorio`, `casa_maestra`, `baita_margaro`), ancora senza tag: bagno, spesa e casa arrivano con chi ci abita (dalla N5 il municipio ha sopra `casa_aldo`, e la `casa_maestra` è la casa di Chiara).
- **`Cascina`** a ovest del paese, con il pascolo recintato, 4 mucche e 5 capre (per ora ferme: le muoverà la fauna).

**Disposizione (PR #350, approvata dall'utente il 23/12/2026).** Attorno alla piazza stanno gli edifici di tutti: municipio a ovest, chiesa, negozio, osteria, ambulatorio, caserma. Le case private stanno lungo la strada nord e sud, con la porta sulla strada, o in fondo a un vialetto di 2,4 m (`VIALETTI` in `terreno.py`: Rosa, Don Livio, Ottavio). Tra due muri restano almeno 5 m e la strada passa dritta a x = 0. La baita del margaro è fuori paese, in `BAITA`. In `LAYOUT` una riga `(nome, angolo, distanza)` guarda la fontana, una `(nome, x, z, orientamento)` guarda dove dici tu. Se sposti un edificio, sposta anche il suo spiazzo senza alberi (`SGOMBRI` in `valle.py`), i punti di partenza degli abitanti in `test_scene.tscn` e degli animali in `natura.tscn`, rigenera paesaggio e paese, e lancia `zone_raggiungibili`: a volte bastano pochi gradi (la caserma a 125° perdeva la cella dalla navmesh, a 135° no). Porte: chiuse a chiave quelle in `SERRATURE`, aperte di giorno quelle in `PUBBLICI` (osteria, chiesa, comune, negozio, ambulatorio), accostate le altre; le insegne stanno in `INSEGNE`. Per spostare un edificio cambia `LAYOUT` in cima allo script e rilancialo: i luoghi lo seguono. Rigenerare **sovrascrive** le modifiche fatte a mano a `paese.tscn`.

Ordine per rigenerare tutto: `genera_case.py`, `genera_paesaggio.py`, `genera_paese.py`.

## Porte, contenitori e cantina

- **Casa della zia prima e dopo i lavori**: `Style(lavori=True)` manda i pezzi che cambiano (`House.pezzo()`, `Vestito.altrove()`) in `casa_giocatore_lavori.glb`, un nodo `<lavoro>_prima` e uno `<lavoro>_dopo`; i mobili sono in `tools/modelli/casa_zia.py`. Vedi `docs/sistemi/casa_della_zia.md`.
- **Porte**: la porta d'ingresso di ogni edificio non è più nel modello della casa. `kit_casa.py` annota il cardine (`house.doors`), `genera_case.py` salva l'anta in `assets/modelli/porte/<casa>_0.glb` e `genera_paese.py` mette un nodo `Porte/porta_<casa>` (AnimatableBody3D con `world/porta.gd`) con `lock_id` = id della casa. Le porte stanno fuori da `Navigazione`, così la navmesh passa anche quando sono chiuse.
- **Contenitori**: `arredo_interni.py` disegna comodino, baule, credenza e frigo (`assets/modelli/arredo/`) e `arreda_casa()` dice dove vanno (`house.contenitori`). Le scene `world/contenitori/<tipo>.tscn` le scrive `genera_paese.py`, che istanzia un contenitore per tipo in ogni casa con il contenuto preso da `CONTENUTI` (id di `data/items/`; gli id che non esistono si saltano). L'id è `<tipo>_<abitante>` o `<tipo>_<edificio>`; se un edificio ha due contenitori dello stesso tipo (la credenza dell'appartamento di sopra e l'archivio del municipio), il secondo diventa `<tipo>_<edificio>_2` e il contenuto di `CONTENUTI` va solo al primo. Due nodi con lo stesso nome nella stessa scena li ferma `tests/unit/test_scene_node_names.gd`.
- **Ricordi**: lettere, foto, diari e soldi sono in `RICORDI` di `genera_oggetti.py`: ognuno ha il suo testo ma condivide uno dei cinque modelli (`lettera`, `fotografia`, `diario`, `banconote`, `barattolo`).
- **Cantina di Ernesto**: `Style(cellar=True)` lascia la scala vuota sotto e la chiude con assi e una porta (`cantina_ernesto`); l'arredo (sacchi, attrezzi, macchie, botola) è `cantina_ernesto()` in `genera_case.py`. La botola è una `Door` con `sealed = true`: non si apre (ancora). Nelle case con la cantina il frigo sta dall'altra parte del lavello (`arreda_casa()`): tra la scala e il muro di fondo c'è il corridoio per la porta della cantina. La porta della cantina si apre verso dentro (`"open": (0, 0, 1)` in `sottoscala()`), così l'anta non spazza quel corridoio.
- **Vetri**: i vetri di ogni casa sono il nodo `Vetri` del modello; `world/luci_stanze.gd` li divide tra le stanze e fa brillare quelli della stanza accesa (solo la faccia di fuori, `world/vetri_accesi.gdshader`).

## Oggetti raccoglibili e armi

`tools/modelli/genera_oggetti.py` crea 28 oggetti. Per ognuno scrive:

- `assets/modelli/oggetti/<id>.glb`: il modello;
- `data/items/<id>.tres`: il tipo di oggetto (`ItemDefinition`: nome, descrizione, peso, scena, tag). La categoria è il primo tag (`cibo`, `attrezzo`, `arma_bianca`, `arma_da_fuoco`, `munizioni`) e decide come lo si impugna e cosa fa il clic;
- `assets/oggetti/<id>.tscn`: la scena da mettere nel mondo (RigidBody3D con lo script `Pickup` di `world/items/pickup.gd` e `definition` che punta al `.tres`, collisione e modello);
- `data/armi/<id>.tres`: i numeri dell'arma (`WeaponData`), solo per ciò che colpisce o spara.

| Categoria | Oggetti |
| --- | --- |
| Frutta e verdura | mela, pera, uva, patata, carota, cipolla, cavolo, zucca, pomodoro, porcino |
| Attrezzi | martello, sega, pala, rastrello, forcone, cacciavite, chiave inglese, secchio |
| Armi bianche | coltello, accetta, roncola, randello, piccone, falcetto |
| Armi da fuoco | pistola (8 colpi), fucile da caccia a due canne (2 colpi, 9 pallini) |
| Munizioni | scatola di proiettili, scatola di cartucce |

Comandi con un oggetto in mano (`actors/player/hands.gd`, nodo `Mani` sotto la camera del giocatore):

- **E** guardando un oggetto: lo raccoglie nell'inventario (`Character.pick_up`); se hai le mani vuote lo impugni subito.
- **Q** o **rotellina del mouse**: passa all'oggetto successivo dell'inventario (dopo l'ultimo, mani vuote).
- **clic sinistro**: spara, colpisce oppure mangia (il cibo mangiato esce dall'inventario e nella sua storia resta "consumato").
- **R**: ricarica. Quando la scorta è finita apre una scatola di munizioni giuste presa dall'inventario.
- **G**: posa l'oggetto in mano (`Character.drop`).

Qualsiasi nodo con un metodo `take_hit(damage, point, dir, item_id)` reagisce ai colpi (vedi `world/bersaglio.gd`); gli oggetti fisici vengono spinti. Le regole di caricatore, cadenza, ricarica e dispersione dei pallini stanno in `sim/items/firearm_state.gd` e hanno i loro test (`tests/unit/test_firearm_state.gd`). Per cambiare un'arma modifica il suo `.tres` in `data/armi/` dall'editor.

Per provarli apri `res://world/anteprima_oggetti.tscn` e premi **F6**: tavoli con tutti gli oggetti, bersagli che contano i colpi, zucche da far volare.

## Oggetti di scena delle attività

Lo stesso `genera_oggetti.py` crea anche gli oggetti che un NPC tiene mentre fa un'attività (`ATTIVITA`): portatile, macchina fotografica, breviario, zappa, ciocco da intagliare, mestolo, bottiglia, bicchiere, carte, forchetta, panino. Escono solo come modello, in `assets/modelli/attivita/<id>.glb`: non si raccolgono e non stanno nell'inventario. Quale oggetto per quale attività lo dice `sim/activity_props.gd` (`ActivityProps`, dall'animazione o da `NpcAction.prop`); dove si aggancia al corpo (mano principale, mano secondaria, grembo) e come sta in mano lo dice `actors/character/prop_models.gd` (`PropModels`). Accetta, coltello e secchio riusano i modelli degli oggetti raccoglibili.

## Prossimi modelli (in ordine di priorità)

1. Il negozio sulla piazzetta e lo zaino (modello vero per `data/items/zaino.tres`).
2. Vegetazione: castagne a terra, cespugli, rocce, muretti a secco lungo le strade.
3. Più arredi interni: credenza, camino, sedie, il tavolo di Ernesto all'osteria.
4. La capra Ginevra e gli oggetti della trama (la lampada con il nome inciso, lettere, chiavi).
5. Varianti "ristrutturate" della casa della zia, legate ai lavori del giocatore.

## Sfarfallii (z-fighting)

`save_glb` passa ogni mesh visibile da `lowpoly.fix_coplanar()`: due facce rivolte dallo stesso lato, sullo stesso piano e sovrapposte (una tavola su un'altra, il bordo di un cartello) si disegnerebbero a caso una sopra l'altra e sfarfallerebbero. La più piccola viene spostata in avanti di 5 mm. Per i dettagli sottili (scritte, cornici) lascia comunque almeno 1–1,5 cm tra uno strato e l'altro, e tieni le `Label3D` almeno 1,5 cm davanti al pannello.

**Oggetti che si tengono in mano: mai spostare facce.** Su un'arma 5 mm sono una lastra che vola accanto al pezzo (dicembre 2026: si vedeva mirando con la doppietta). `genera_oggetti.py` salva quindi con `a_filo=True`: `lowpoly.taglia_coplanari()` ritaglia la faccia più grande attorno alla più piccola e non muove niente. Le armi da fuoco si costruiscono con `sagoma()` (una sagoma intera, anche concava o bucata, stesa in larghezza con gli spigoli smussati), `nastro()` (ponticelli, grilletti, caricatori curvi) e `tornito()` (canne, tubi e cannocchiali con il foro vero): ogni parte è un solido chiuso solo, niente strisce o placche appoggiate sopra. Lo controlla `tests/unit/test_weapon_models.gd`, insieme alla linea di mira libera.

## Postazioni delle attività

Come i posti a sedere (`punti["sedili"]`), ogni edificio può esportare `punti["postazioni"]`: tuple `(tipo, x, y, z, yaw)` o `(tipo, x, y, z, yaw, luogo)` in coordinate del modello, con yaw 0 = chi ci sta guarda verso −Z. `genera_paese.py` le mette nel nodo `Postazioni` di `paese.tscn` come `Marker3D` con `world/postazione.gd` (`kind`, `place_id`; il luogo di default è l'edificio). Tipi di oggi: `cucina` (case e osteria), `dietro_banco`, `carte` (osteria), `mungere` (luogo `stalla`), `altare`, `campana` (chiesa), `zappare` (un punto per vialetto dell'orto di Ernesto e della canonica, `orto()` in `genera_case.py`), `spaccare_legna` (`ceppo()`), `intagliare` (`banco()`), `scrivere` (al portatile di Giulia), `fotografare` (`treppiede()` dietro casa di Giulia), `leggere` (panchina e tavolo di don Livio), `lavarsi` (`catino()` al piano di sopra di ogni casa, in `arredo_interni.py`), `posta` (cassetta della fermata, `FERMATA_POSTA` in `genera_paese.py`). Dalla 0.7: `insegnare` (alla lavagna della scuoletta), `banco_scuola` (i due posti del banco davanti alla maestra, dove siedono Michele e Nino rivolti alla lavagna), `timbrare` (scrivania del sindaco), `visitare` (accanto al lettino dell'ambulatorio), `caseificare` (alla caldaia della baita); `scrivere` anche alla scrivania della caserma e dell'ambulatorio e a tavola dalla maestra, `leggere` dalla maestra, `dietro_banco` anche al negozio. Le postazioni su una panca o un posto a sedere (`carte`, `scrivere`, `leggere`) coincidono con il posto: l'NPC sta seduto. Una postazione deve stare sulla navmesh: tra un mobile e un muro lascia almeno 0,8 m (il raggio dell'NPC è 0,3 m per parte). Un NPC cerca la sua con `Workstation.nearest_free(get_tree(), posizione, tipo, luogo)`. `tests/unit/test_workstations.gd` controlla che ci siano tutte. Manca ancora la cucina di Ottavio (al piano terra c'è la stalla). Un mobile con un comportamento suo (non solo un'animazione) mette in `h.mobili` la chiave `"script"`: `genera_paese.py` lo emette con quello script, `display_name` e `place_id` dell'edificio, invece di `mobile_uso.gd` (il lettino dell'ambulatorio, `world/lettino.gd`). Un edificio che è tutto casa di qualcuno senza chiamarsi `casa_…` (la baita del margaro) sta in `CASE_INTERE`: il suo luogo di casa ha il nome dell'edificio. Le piante di canapa di Tóni (`world/nature/pianta_canapa.tscn`) le mette `genera_paese.py` in `CANAPA`, dietro il recinto della baita, sotto `Mobili`; il pascolo alto è `ALPEGGIO`. Una porta interna con la serratura (la cella della caserma, scheda 15) sta in `SERRATURE_INTERNE` (nome della porta → id della serratura); il luogo `cella` viene dal punto `cella` della caserma in `edifici_paese.py`. Gli uffici pubblici hanno il tag `pubblico` e il loro orario in `LUOGHI_CASE`.

## Finestre apribili (ingresso alternativo)

`kit_casa.py` sceglie in ogni casa (non osteria, chiesa e casa in rovina: `Style.open_window`) la prima finestra del piano terra sul retro, o sui fianchi, e la segna `finestra_apribile`: il muro ha il buco, ma vetro e telaio sono un'anta a parte (`assets/modelli/porte/<casa>_finestra_0.glb`, da `anta_finestra()` in `genera_case.py`) con il cardine annotato in `house.windows`. `genera_paese.py` la monta in `Porte` come `finestra_<casa>` con `world/finestra.gd` (classe `HouseWindow`, estende `Door`): E la apre (cigola), E sulla finestra aperta la scavalca. Tutti e due fanno rumore e lasciano un ricordo (`opened_window`, `climbed_window`). `tests/unit/test_house_windows.gd` controlla che ogni casa abitata ne abbia una.


## Aspetto degli abitanti

Il corpo (`actors/character/character_model.tscn`, generato da `tools/build_character_model.gd`) è uno solo per tutti e cambia colore (`apply_appearance`). Dal dicembre 2026 non è più fatto di scatole: ogni pezzo è un solido a facce piene costruito da `BodyMesh` (`actors/character/body_mesh.gd`) unendo sezioni ottagonali (un rettangolo con gli spigoli smussati), così braccia e gambe si assottigliano, il busto ha petto, vita e spalle che scendono, la testa ha mascella, cranio, naso e orecchie, le mani hanno il pollice e le dita unite, le scarpe tacco e punta, c'è la cintura e le maniche lunghe con il polsino. Testa, mani e piedi sono un po' più grandi del vero (`HEAD_SCALE`, `HAND_SCALE`, `FOOT_SCALE`): stile caricaturale. I pezzi dello stesso colore sulla stessa articolazione sono una mesh sola (meno chiamate di disegno); i nomi delle articolazioni, i punti d'aggancio e le animazioni non cambiano; a riposo le braccia stanno un po' aperte e piegate al gomito (`ARMS_REST`). Un abitante costa circa 1.500 triangoli. Quello che distingue gli abitanti in più sta in `actors/character/character_outfit.gd` (`CharacterOutfit.apply`): pettinatura (`hair_style`), copricapo (`headwear`), capi (`outfit`, anche `pancia` per la corporatura, `nasone` e `orecchie` a sventola per i visi) e il loro colore (`accent_color`), letti da `NpcDefinition`. Sono solidi di `BodyMesh` appesi a `Head`, `Spine` o `Hips` (seguono le animazioni; i pezzi hanno `part = face` così `apply_appearance` non li ricolora); sotto un cappello la calotta dei capelli (`Capelli`) sparisce e resta la `Nuca`. La barba la fa `CharacterFace._build_beard()`. I valori di ognuno sono nella tabella `ASPETTI` di `tools/build_npcs.gd`: cambia una riga e rilancia `godot --headless --path . --script res://tools/build_npcs.gd`. Un capo nuovo = una voce in `GARMENTS` e un ramo in `_garment()`. Foto: `tools/foto/abitanti.tscn` (tutti in fila; con `solo=ernesto,rosa dist=2.4 alt=1.45` i primi piani), `tools/foto/animazioni.tscn` (tutte le animazioni a gruppi di 8, con l'oggetto di scena) e `tools/foto/foto_resa.gd` (foto nel paese vero, senza interfaccia, con triangoli e chiamate di disegno di ogni inquadratura: vedi il commento in testa).
