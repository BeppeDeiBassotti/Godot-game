# Roadmap di Pianvecchio

Aggiornata il **01/12/2026, sera**. La tiene il thread "Pianificare i sistemi principali". Dice a che punto siamo, cosa viene dopo, in che ordine unire le PR e dove i lavori paralleli si pestano i piedi.

Le schede in `docs/schede/` dicono *come* fare un sistema. Questa pagina dice *quando* e *in che ordine*.

## 1. Le versioni

| Versione | Nome | Stato | Cosa porta |
| --- | --- | --- | --- |
| 0.1 | Il paese vive | uscita | Cinque abitanti con routine, obiettivi, ricordi, intenzioni, regista |
| 0.2 | Parole | uscita | Dialoghi col mondo vivo, voci, taccuino, frasi scritte |
| 0.3 | Ferro e polvere | uscita | Armi, armeria, parata, morte con soccorso, zombie |
| **fix 0.3** | | **in revisione** | #106 (mirini, lame, menu ESC), #109 (zombie in paese), #114 (scrivere solo alle domande), #113 (miniera in cima ai tornanti), #115 (suoni cartoon) |
| **0.4** | Bisogni | PR #116 aperta, **in conflitto con `main`** | Fame, sete, sonno, igiene e bagno per il giocatore; gabinetti per tutti |
| **0.5** | Economia | E1 = PR #108 aperta; E2 dopo la 0.4 | Soldi (euro, un numero), prezzi, comprare, vendere, contrattare; poi mestieri che rendono |
| **0.6** | Salvataggi semplici | PR #110 aperta | F5/F9, salvataggio automatico, menu iniziale |
| **Revisione completa** | | da aprire quando la 0.6 è in `main` | Ricontrollo di tutto il codice e dei buchi evidenti (animazioni, oggetti, suoni, dialoghi, impostazioni) |
| **0.7** | Nuovi abitanti | piano = PR #112 (solo documento) | Nove abitanti e i loro edifici; il codice parte **dopo** la revisione |

Perché la revisione sta prima del codice della 0.7: passare da 5 a 14 menti moltiplica ogni difetto e ogni lentezza. Conviene farlo su una base pulita e salvabile.

## 2. Ordine di unione delle PR aperte

L'ordine conta perché molte PR toccano gli stessi file. Quello consigliato:

| # | PR | Perché in questo punto |
| --- | --- | --- |
| 1 | #109 zombie in paese, #115 suoni | Pulite, non toccano file contesi |
| 2 | #114 scrivere solo alle domande | Piccola; va **prima** della #108, che tocca gli stessi quattro file dei dialoghi |
| 3 | #106 fix 0.3 | Tocca corpo, mani, HUD, `genera_case.py`: chi viene dopo si adatta a lei |
| 4 | #116 bisogni (0.4) | La più grossa su `paese.tscn`, sui cinque `.tres` degli abitanti e su `build_npcs.gd`. Va riallineata a `main` dopo la #106 |
| 5 | #113 miniera | Dopo la #116: `paese.tscn` è un file generato, il conflitto si risolve **rigenerando**, non a mano (R12) |
| 6 | #108 economia E1 (0.5) | Dopo #114 e #116 |
| 7 | #110 salvataggi (0.6) | **Per ultima**: così salva già bisogni e soldi, e si prova una volta sola su tutto |
| 8 | #112 scheda dei nuovi abitanti | Solo documento, in qualsiasi momento (vedi il punto sui numeri delle schede) |

## 3. Conflitti e dipendenze tra i thread

### Da sistemare adesso

| Cosa | Chi | Cosa fare |
| --- | --- | --- |
| **Due schede numero 13**: `13_economia.md` (#108) e `13_nuovi_abitanti.md` (#112) | economia, nuovi abitanti | L'economia tiene il 13. I nuovi abitanti diventano `14_nuovi_abitanti.md`. Entrambe aggiungono una riga a `docs/schede/README.md` |
| **Scrivere solo alle domande** (#114) contro **comprare scrivendo** (#108) | dialoghi, economia | Con la #114 il campo T compare solo quando l'abitante fa una domanda. Ogni mossa del commercio deve quindi avere la sua **riga nei menu**; scrivere resta un di più. La #108 lo verifica dopo aver preso la #114 |
| **#116 in conflitto con `main`** | bisogni | Riallineare dopo la #106; `paese.tscn` e i `.tres` degli abitanti si rigenerano |
| **`sim/agent_state.gd`** toccato da #116 (bisogni), #108 (soldi), #110 (salvataggio) | i tre thread | Unire nell'ordine del punto 2. La #110, presa per ultima, aggiunge al suo test di andata e ritorno i bisogni del giocatore e i soldi |
| **`world/paese.tscn` e `genera_paese.py`** toccati da #116 e #113 | bisogni, miniera | Mai risolvere a mano il file generato: si unisce il generatore e si rigenera |
| **Menu ESC** (#106) e **menu iniziale** (#110) | fix, salvataggi | Dopo le due unioni, una PR piccola mette "Salva" e "Carica" nel menu di pausa. È già previsto dal thread dei salvataggi |
| **`ui/hud.gd`**: #106, #110, e la #116 aggiunge `ui/needs_hud.gd` | fix, salvataggi, bisogni | Dopo le unioni, controllare che segni vitali (basso a sinistra, #106) e bisogni (#116) non si sovrappongano. Lo guarda il thread della direzione artistica |

### Dipendenze dei prossimi lavori

| Lavoro | Aspetta |
| --- | --- |
| Economia E2 (mestieri che rendono, lavoretti pagati) | 0.4 unita (stessi file degli abitanti) e 0.6 unita (i soldi guadagnati vanno salvati) |
| Revisione completa | 0.6 unita |
| Codice della 0.7 | Revisione completa finita; 0.4, 0.5, 0.6 unite (stessi file: `build_npcs.gd`, `genera_paese.py`) |
| Negozio di Pina (0.7) | Economia E1: oggi la spesa si fa al banco di Rosa, il negozio la sostituisce |
| Appuntato e cella (0.7) | Le offese e l'allerta della scheda 1 (vedi punto 5): senza, il carabiniere non ha niente a cui reagire |
| Dottore (0.7) | Morte con soccorso (c'è) e cure (mancano: bende, attività `curare`) |

### Rischi da tenere d'occhio

- **Salvataggi vecchi.** Dalla 0.6 in poi ogni versione che aggiunge stato deve far salire il numero di formato e saper leggere il file precedente (scheda 4, "Versioni"). Con nove abitanti nuovi un salvataggio della 0.6 deve caricarsi lo stesso.
- **Prestazioni con 14 menti.** Oggi cinque menti pensano ogni 0,5–2 secondi. Prima del codice della 0.7 la revisione misura quanto costa un tick e quanto regge la prova lunga con 14.
- **Il mini-modello delle frasi.** Le mosse del commercio oggi le riconoscono solo le parole chiave: il modello va riaddestrato quando la 0.5 è unita, non prima.
- **`CLAUDE.md` troppo lungo.** È diventato il manuale di ogni sistema e lo tocca ogni PR. La revisione completa sposta le descrizioni dei sistemi in `docs/sistemi/` e lascia in `CLAUDE.md` regole e rimandi.
- **`CHANGELOG.md` senza versioni.** Tutto sta ancora sotto "In arrivo". Il thread del registro lo taglia in 0.1, 0.2, 0.3 e da qui in poi chiude una sezione a ogni versione.

## 4. Il metodo

### Chi coordina

| Ruolo | Thread | Cosa controlla |
| --- | --- | --- |
| Roadmap | Pianificare i sistemi principali | Questa pagina: ordine, dipendenze, conflitti |
| Revisione | Revisionare codice e architettura | Regole R1–R13, test, ordine di unione, debiti tecnici |
| Stile | Definire la direzione artistica | `docs/STILE.md`: che modelli, interfaccia e suoni stiano insieme |
| Registro | Tenere il registro degli aggiornamenti | `CHANGELOG.md` e registro online |

### Quando si fa il punto

- **A ogni versione chiusa** (tutte le sue PR in `main`): i quattro ruoli fanno un giro.
- **Ogni volta che partono tre o più thread in parallelo**: prima di partire, la roadmap dice quali file sono contesi e in che ordine si unisce.

### Cosa vuol dire "versione chiusa"

1. Tutte le PR della versione sono in `main`, con test, controllo di avvio e prova lunga verdi.
2. Un salvataggio della versione prima si carica ancora (dalla 0.6).
3. `CHANGELOG.md` ha la sezione della versione con la data; il registro online è aggiornato.
4. Questa pagina è aggiornata: stato, PR, conflitti risolti tolti.
5. La direzione artistica ha guardato le schermate nuove.
6. L'utente ha il link allo ZIP della versione.

### Regole per i thread paralleli

- Un thread, una versione, un ramo. Il titolo della PR dice la versione tra parentesi.
- Prima di aprire una PR si prende `main`. Chi arriva dopo si adatta.
- I file generati (`paese.tscn`, i `.tres` degli abitanti, `character_model.tscn`, `valle.json`) non si uniscono a mano: si unisce il generatore e si rigenera.
- Una scheda nuova prende il **primo numero libero in `main` più le PR aperte**; lo si controlla qui sotto.
- Uno stato nuovo in `sim/` nasce salvabile e con il suo test di andata e ritorno.
- All'utente arrivano solo le scelte vere. Il resto si decide, si scrive e si va avanti.

### Numeri delle schede

1–12 in `main`. **13** economia (#108). **14** nuovi abitanti (#112, da rinumerare). Prossimo libero: **15**.

## 5. Cosa resta delle prime schede

| Scheda | Fatto | Manca |
| --- | --- | --- |
| 1 Proprietà, allerta, fiducia | Visite e bussare, intrusi, furti da casa, tre tipi di oggetti, sfida per le cose d'altri | Stanze con livelli di accesso, stato di allerta (`Alertness`), percepire altri abitanti e corpi, prestiti, incastrare qualcuno |
| 2 Combattimento | Tutto: danni a zone, parata e fiato, abitanti che combattono, morte con soccorso | Assenza notata, cure e bende, abitanti con armi da fuoco |
| 3 Ingombranti e lancio | Solo le granate | Lancio degli oggetti, portare a due mani, trascinare |
| 4 Salvataggio | Versione semplice in arrivo (0.6) | Porte aperte, colpi nei caricatori, natura, oggetti per terra, più caselle |

Proposta per dopo la 0.7, da confermare quando ci arriviamo: una **0.8** con ciò che manca delle schede 1 e 3 (allerta, stanze, lancio, ingombranti). Serve al carabiniere, ai materiali per la casa della zia e a nascondere i corpi.
