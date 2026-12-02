# Scheda 16 — Sostanze: alcol, tabacco e droghe

Richiesta dell'utente (02/12/2026, thread "Progettare le droghe nel gioco"): "A e C", cioè roba di paese più droghe moderne vere, niente sostanza inventata legata alla miniera. Poi:

> - Grappa clandestina di Ernesto, oltre una certa soglia inverte i comandi della visuale
> - Il carabiniere usa la cocaina, ti velocizza x2
> - Tóni fuma un sacco di marijuana e ne ha diverse piante, ci sono anche canne prerollate a casa sua. Ti rallenta x0,5 e mette un filtro verde
> - il tossico si fa di meth (ma anche tutte le altre), non riesci più a dialogare correttamente, ti velocizza x3 e ti toglie salute
> - Aggiungiamo il tabacco sia trinciato che sigarette (no cartine e filtri) (vedi tu chi lo fuma)
>
> E un abitante nuovo: "un drogato che si fa di metanfetamine, tutto tossico, che parla male, tutto strambo, che vive per strada".

Tono: assurdo e un po' grottesco, come il resto del paese. Nel gioco non c'è niente su come si producono o si procurano queste sostanze nella vita vera: esistono come oggetti, con effetti di gioco esagerati.

## 1. Le regole (fatto in questa PR, S1)

Tutto in `sim/substances/`, logica pura (R1). Una sostanza presa è un **malessere a tempo** di `AgentCondition` (lo stesso dei funghi): si salva già con l'agente, scade da sola e, se ha un danno, toglie salute piano. Vale per il giocatore e per gli abitanti.

| Oggetto | Effetto | Durata (ore di gioco) | Cosa fa | Salute |
| --- | --- | --- | --- | --- |
| `vino` | alcol, 1 dose | 2 | conta per l'ubriachezza | — |
| `grappa` | alcol, 2 dosi | 2,5 | da **3 dosi** (due grappe, o una grappa e un vino) la **visuale si rovescia**; la vista ondeggia e si sdoppia | −2 |
| `sigaretta` | nicotina | 0,5 | una boccata, niente di più | −0,5 |
| `trinciato` | nicotina | 1 | come la sigaretta; **serve la pipa** in inventario | −0,8 |
| `canna` | canapa | 2 | **velocità ×0,5**, **filtro verde**, fame che sale in fretta | — |
| `cime_canapa` | canapa | 2 | come la canna; **serve la pipa** | — |
| `cocaina` | cocaina | 1,5 | **velocità ×2**, colori duri, non si ha sonno | −5 |
| `metanfetamina` | metanfetamina | 3 | **velocità ×3**, tremolio e bordi rossi, **parole storpiate** nel dialogo, non si dorme, ci si lava meno | −30 |

Le velocità si moltiplicano (canna + cocaina = ×1) e restano tra ×0,35 e ×3,5. Quattro dosi di metanfetamina insieme uccidono: "Troppa roba", e ci si risveglia come dopo i funghi.

Dove sta cosa:
- `SubstanceRules` (`substance_rules.gd`): la tabella `BY_ITEM` (un oggetto nuovo che si prende = una riga), gli effetti in `EFFECTS` (velocità e bisogni per ora), `take()`, `speed_factor()`, `inverts_look()`, `garbles_talk()`, `signs()` (cosa si vede da fuori: brillo, fatto, agitato, ubriaco, strafatto), `step()` per i bisogni, `missing_tool()` per la pipa.
- `SubstanceSight` (`substance_sight.gd`): come un abitante prende chi gli sta davanti conciato, sullo stampo di `ArmedRules`. Il ricordo `seen_high` nasce una volta al giorno, gira come voce (`RumorBus.report()`), e pesa secondo la **moralità** (da ×0,3 a ×1,7): Don Livio la prende male, Rosa meno. Chi ha l'effetto tra i suoi gusti (`Personality.likes` contiene `&"canapa"`, `&"alcol"`, `&"cocaina"`, `&"metanfetamina"`) è **complice**: non giudica e lo dice ("Ognuno ha le sue medicine"). Davanti a uno strafatto chi ha moralità da 55 in su **chiude il discorso**. Brillo si commenta e basta. Situazioni di frasario facoltative, con ripiego in `SubstanceSight.LINES`: `mondo_brillo`, `mondo_ubriaco`, `mondo_fatto`, `mondo_agitato`, `mondo_strafatto`, `mondo_complice`.
- `SubstanceTalk` (`substance_talk.gd`): sotto metanfetamina le righe dei menu escono storpiate, una scelta su tre (`MISFIRE`) fa partire un'altra riga e la frase scritta si ingarbuglia prima che l'abitante la legga.

Nel corpo e nell'interfaccia:
- `Character.current_speed()` × `substance_speed()`: vale per giocatore e abitanti.
- `player.gd`: mouse al contrario quando `inverts_look()`.
- `hands.gd`: le sostanze si usano col clic come il cibo (categoria `sostanza`); senza pipa avvisa "Serve la pipa.". L'HUD dice "clic: fuma / bevi / tira".
- `ui/condition_overlay.gd`: filtro verde, ondeggiare e sdoppiarsi, contrasto, tremolio e bordo rosso.
- `ui/dialogue_box.gd`: righe storpiate e scelte che partono storte.
- `WorldState._check_high()`: chi vede passare il giocatore conciato se lo ricorda e lo dice ad alta voce (`NpcVoice`, stesso segnale delle armi).
- `NpcAction.start()`: un'azione con `consumes_item` che è una sostanza dà l'effetto anche all'abitante.

Oggetti (generati da `tools/modelli/genera_oggetti.py`): `grappa`, `sigaretta`, `trinciato`, `pipa`, `canna`, `cime_canapa`, `cocaina`, `metanfetamina`, con prezzi nel listino. Tag: `alcolico`, `tabacco`, `droga` (per il carabiniere), `da_fumare`, `da_bere`, `da_tirare`. La pianta è `world/nature/pianta_canapa.tscn`: un vaso che fa ricrescere due cime al giorno. Animazione `fumare` con l'oggetto di scena `sigaretta` (o `pipa` / `canna` con `NpcAction.prop`).

Dove si trovano oggi: tre grappe nel baule di Ernesto, pipa e trinciato nel comodino di Ottavio, tre sigarette nel comodino di Giulia.

## 2. Chi fuma, chi beve, chi si fa (S2, nel thread dei nuovi abitanti)

Le abitudini stanno in `tools/build_npcs.gd`, che è del thread "Popolare il paese con nuovi abitanti" durante la 0.7. Accordo del 02/12: lui le scrive quando arriva a quegli abitanti, con gli id qui sopra.

| Chi | Cosa | Come |
| --- | --- | --- |
| **Ernesto** | grappa clandestina | la sera, `bere_seduto`, `consumes_item = grappa`; la grappa nel baule |
| **Ottavio** | pipa col trinciato | dopo cena davanti alla stalla, `fumare` con `prop = pipa` |
| **Giulia** | qualche sigaretta | quando è nervosa, `fumare` (sigaretta); viene da Milano |
| **Tóni** (N7) | canne, tante | `fumare` con `prop = canna` più volte al giorno; piante di canapa davanti alla baita e canne già rollate in casa; `likes` con `&"canapa"` (non giudica chi fuma) |
| **Appuntato** (N8) | cocaina, di nascosto; sigarette | sigarette in pubblico; la cocaina nell'armadio dei reperti della caserma. È il segreto che si somma al suo (lo hanno mandato quassù per punizione) |
| **Il tossico** | metanfetamina e tutto il resto | vedi sotto |

## 3. Il tossico (S3, ultimo abitante della 0.7)

Un abitante nuovo, `.tres` come gli altri (scheda 14), dopo l'appuntato.

- **Chi è**: sui trent'anni, magro, sempre in movimento, vestiti sporchi. Nome da decidere con l'utente (proposta: **Dario detto "Scheggia"**).
- **Dove vive**: per strada. Dorme sulla panchina della fermata o sotto la tettoia della chiesa; niente casa, niente chiave, un sacco a pelo. Serve che "dormire" accetti un luogo pubblico con un tag (`riparo`).
- **Voce**: parla male e strambo, frasi spezzate, salta di palo in frasca, ripete le parole, ride da solo, chiama tutti "capo". Si scrive in `tools/build_voices.gd` come gli altri.
- **Carattere**: impulsività alta, moralità bassa, fiducia bassa; `likes` con tutte le sostanze (complice di chiunque).
- **Cosa fa**: si fa di metanfetamina (e di quello che trova), chiede spiccioli, vende roba al giocatore (cocaina, metanfetamina, canne) a prezzi che cambiano col suo umore, ruba per dispetto (`NpcTheft` c'è già).
- **Come lo vede il paese**: stima di partenza bassa da quasi tutti; Don Livio prova a salvarlo (un obiettivo che nasce da solo, come "andare a trovare chi sta male"); l'appuntato lo tiene d'occhio (e forse ci compra).

## 4. Dopo (da decidere)

Domande aperte all'utente, non bloccano niente:
- **Dipendenza**: un bisogno nuovo che cala (come la fame) per chi prende spesso la stessa cosa? Oggi gli effetti passano e basta.
- **Offrire** una sostanza a un abitante dal dialogo: proposta "l'abitante decide lui se accettare, secondo il carattere; mai di nascosto".
- **Abitanti che esagerano da soli**: Ernesto ubriaco che fa una scenata (un evento del regista con la condizione "ubriaco").
- **Legge** (scheda 15, carabiniere e cella): il tag `droga` è quello che l'appuntato sequestra; verbale, ricordi, notte in cella.
- **Sbronze degli abitanti visibili**: oggi un abitante che beve rallenta o accelera (la velocità vale per tutti), ma gli altri non se ne accorgono: servirebbe percepire gli altri abitanti (scheda 1).
- **Dosi in un oggetto solo** (un pacchetto da venti, una busta di trinciato da più pipate): oggi ogni oggetto si consuma intero.

## 5. Pezzi

| Sigla | Cosa | Chi | Stato |
| --- | --- | --- | --- |
| S1 | Regole, effetti, oggetti, sguardo degli abitanti, dialogo storpiato, animazione | thread delle droghe | questa PR |
| S2 | Abitudini di Ernesto, Ottavio, Giulia; Tóni e appuntato | thread dei nuovi abitanti | dopo S1, dentro N3–N8 |
| S3 | Il tossico | thread dei nuovi abitanti | ultimo della 0.7 |
| S4 | Dipendenza, offrire, scenate, sequestro | da decidere | dopo la 0.7 |
