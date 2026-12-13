# Scheda 26: l'allarme di paese

Scritta il 12/12/2026 dal thread "Far ragionare gli abitanti in gruppo nelle emergenze". Parte da una scena chiesta dall'utente: **di mattina Giulia è seduta in piazza; il giocatore prende il fucile, va in piazza e le spara.** Cosa deve succedere, con le sue parole:

- Chi **vede** sparare scappa terrorizzato. Se nessuno vede ma si **sente** lo sparo, la gente viene in piazza a vedere e **chiede spiegazioni al giocatore**. Conta anche se ha il fucile in mano o no.
- Un abitante in allarme **decide cosa fare secondo il carattere** (il codardo scappa, un altro ti affronta, un altro va a chiamare aiuto) e in ogni caso **grida e mette in allarme chi lo sente**. Si scambiano le informazioni e decidono da soli.
- **Qualcuno deve sempre avvertire il carabiniere.** È la cosa più importante.
- Vale anche per i fatti meno gravi: chi ferisce qualcuno con una katana trova la stessa catena, ma lo affrontano a pugni, non con le armi da fuoco, e l'appuntato viene ad arrestarlo.
- **Tutto nel registro**: cosa vede ognuno, cosa sente ognuno, e le informazioni che si passano.

## 1. Com'era prima

| Cosa | Com'era |
| --- | --- |
| Uno sparo solo sentito | Un sobbalzo e basta. Andare a vedere era vietato (`Investigate.NEVER`). Al secondo colpo terrore per tutti, anche per chi non aveva visto niente |
| Gridare agli altri | Solo per gli zombie e per "è tornato quello che ha sparato" |
| Avvertire l'appuntato | Solo per un morto (`LawRules`, `NpcReport`). Un ferito non lo denunciava nessuno; per un morto correvano tutti quelli che l'avevano visto, senza accordarsi |
| Il gruppo | Non esisteva: ognuno reagiva per conto suo, nello stesso modo |

## 2. Come lo fanno gli altri

- **Hitman (2016)**: ogni emergenza è una "situazione" che dà le parti a chi partecipa. Ognuno ha una conoscenza sua (cosa ha visto, l'ultimo posto dove ti ha visto) e una condivisa, che può essere vecchia.
- **Red Dead Redemption 2**: il testimone corre davvero dallo sceriffo, e il giocatore può fermarlo, minacciarlo o convincerlo prima che arrivi. La legge prima indaga, poi cerca.
- **Kingdom Come: Deliverance**: reazione proporzionata alla gravità; chi denuncia deve arrivare dalla guardia; chi non è stato visto non è colpevole.

Fonti: gamedeveloper.com/design/the-ai-of-hitman-2016-, gamespot.com/articles/red-dead-redemption-2s-world-is-full-of-snitches/1100-6462203/, kingdomcomedeliverance.wiki.fextralife.com/Crime+System.

## 3. Il disegno

Tre classi pure in `sim/alarm/`, un libro salvato, una colla e un aiutante del corpo.

**Il fatto e le note.** `Alarm` è l'emergenza (sparo, ferito, morto; dove, quando, la verità su chi e con cosa). Dentro ha una `AlarmNote` per abitante: **quello che sa lui**. Come l'ha saputo (visto, sentito il colpo, gliel'hanno gridato), se sa chi è stato, con cosa, a chi, se sa che qualcuno sta già correndo in caserma, se sa che l'appuntato è stato avvertito.

**La decisione** (`AlarmRules.scores`). Ogni parte ha un punteggio; vince il più alto, con un pizzico di caso.

| Parte | Cosa la spinge |
| --- | --- |
| Scappa e si chiude in casa | paura (arma da fuoco 1, lama 0,6, mani 0,3, un colpo senza sapere altro 0,6) × poco fegato; averlo visto con i propri occhi. I bambini sempre |
| Resta a guardare | il punteggio di base di chi è lontano o indifferente |
| Va a vedere | solo chi **non sa chi è stato**: fegato, curiosità, meno la paura; metà oltre i 60 metri. Per l'appuntato è il mestiere |
| Lo affronta | solo chi **sa chi è**: fegato contro l'arma, impulsività, affetto per la vittima, un'arma propria contro un'arma da fuoco. Per l'appuntato è il mestiere |
| Corre dall'autorità | se un'autorità c'è, non lo sa già, e **non ha sentito nessuno gridare che ci va lui** |

**Il grido** (`AlarmBook._shout`). Chi prende una parte grida, entro 30 metri. Il grido porta quello che sa (chi, con cosa, a chi), la parte che si è preso e, se lo sa, che l'appuntato è già stato avvertito. Chi lo sente aggiorna la sua nota, riceve i ricordi di seconda mano (così funzionano da soli `Offense`, `Justice` e il terrore quando rivede il colpevole) e **decide di nuovo**. Se nessuno imparerebbe niente il grido non parte: niente cori.

**L'appuntato lo sa sempre.** Tre strade: l'ha visto lui; gli arriva un grido con il nome; uno corre da lui (`NpcAlarm`, `AlarmBook.tell`). Se due partono insieme resta chi ha deciso prima. Se dopo 20 secondi veri nessuno è partito, o chi era partito è a terra, **uno ci ripensa** ("non ci va nessuno? Ci vado io"): il più adatto tra chi sa, anche uno che stava scappando. Il giocatore può fermare il messaggero.

**Chi arriva a vedere** (`AlarmRules.verdict`): arma in mano e uno a terra = colto sul fatto (adesso sa chi è stato, e lo grida); arma in mano = domanda tesa; niente arma = "hai visto qualcosa?"; nessuno = "eppure hanno sparato".

**Il registro.** Ogni passo è un evento `WorldState.npc_event(npc_id, kind, detail)`, ascoltato dal registro di gioco, e una riga `[allarme]` nella console: `sparo_visto`, `sparo_sentito`, `aggressione_vista`, `grido_sentito` (da chi, cosa viene a sapere), `grida`, `decide`, `fugge`, `va_a_vedere`, `arriva_e_vede`, `chiede_spiegazioni`, `ci_ripensa`, `avverte_autorita`, `autorita_sa`.

## 4. Il piano

| PR | Cosa | Stato |
| --- | --- | --- |
| **G1** | `sim/alarm/` (fatto, note, regole, libro), colla `WorldAlarm`, corpo `NpcAlarm` (corre dall'autorità, va a vedere), grida con battute di ripiego, eventi per il registro, salvataggio, scena `sparo_a_giulia` in CI. In paese chi ha solo sentito non va più nel terrore per la conta dei colpi: decide | fatta |
| **G2** | "Sei stato tu?" come dialogo vero (`AlarmTalk`): chi arriva e trova il giocatore senza prove gli va incontro e apre il discorso con la domanda (tesa se ha un'arma in mano, calma se no). Quattro risposte: negare (percentuale di `Persuasion`: fiducia e carattere, contro l'arma in mano, uno a terra, i precedenti, il mestiere), confessare, minacciare perché stia zitto, non rispondere. Esiti nella nota: scagionato (e lo grida agli altri, che non lo richiedono), sospettato, colpevole, zittito (se ne va a casa e non lo dice). Chiede uno alla volta, l'appuntato sempre per conto suo. Andarsene con un'arma in mano senza rispondere vale una confessione. **Aggressioni a mani nude** (`Alarm.is_minor`): la vittima o chi vede va a denunciare, l'appuntato si muove (multa o cella da `Justice`), ma il paese non si mette in piedi: grida solo chi c'era, nessuno si terrorizza, si mette in mezzo solo chi vuole bene alla vittima | fatto (PR #287) |
| **G3** | Affrontare in modo proporzionato: pugni contro pugni e lame, arma solo contro arma da fuoco e solo chi ce l'ha; il caso katana fino all'arresto; il giocatore che ferma o minaccia il messaggero | **prima parte fatta** (13/12/2026): `AlarmRules.confront_mode` (arma da fuoco in mano = a distanza, scazzottata = lo caccia, lama o morto = gli va addosso), il corpo in `NpcAlarm._confront`; chi prende un pugno denuncia solo se non sta ricambiando e ha smesso di scappare (`AlarmRules.holds_warn`, `AlarmNote.fought`); una bestia con un nome ammazzata apre un'emergenza (`Alarm.KIND_ANIMAL`, `WorldAlarm.on_animal_killed`). **Seconda parte fatta** (13/12/2026): il messaggero si può fermare una volta (`AlarmTalk.stoppable`: minacciarlo o lasciarlo andare), l'appuntato raccoglie le versioni di chi ha entro 12 metri (`AlarmBook._collect`), chi dorme entro 45 metri da uno sparo si sveglia (`NpcMind.wake`). **Ritocco** (13/12/2026, sera): sulla scena vera Ernesto veniva ad affrontarti con l'accetta in mano e ti stendeva; ora chi affronta per una cosa fatta a un altro mena a mani nude (`AlarmRules.bare_handed`) e l'appuntato contro una lama spara solo se gli vieni addosso; la prova `sparo_a_giulia` stampa la rissa e fallisce per armi sproporzionate | fatto |
| **G4** | Le risse tra abitanti nello stesso sistema; il dopo: cosa si raccontano la sera, chi ha visto cosa (voci), l'allerta che dura (`Alertness`, scheda 20) | **il dopo, prima parte fatta** (13/12/2026): chi ha saputo resta in guardia (`AlarmBook.guard`, `AlarmRules.GUARD_HOURS`: sparo e bestia 24 h, ferito 36 h, morto 72 h; porta a chiave con `Household.become_cautious`, riflessi tesi come di notte). **Seconda parte fatta** (13/12/2026, scelta dell'utente): finché restano in guardia ne parlano tra loro (`tra_allarme`), lo raccontano al giocatore se non sanno chi è stato (`dopo_non_si_sa`) e col buio escono meno (`AlarmAftermath`). L'utente ha scelto "il dopo" e non le risse: le risse tra abitanti aspettano la scelta dell'utente (oggi gli abitanti non si picchiano tra loro); l'allerta fine di `Alertness` resta alla scheda 20 |

### Dopo la prova di gioco del 13/12/2026 (Don Livio ferito in casa sua, porta chiusa)

- Chi cade prima di aver gridato grida cadendo (`AlarmBook.step`), e a terra non ha più una parte (`Role.NONE`: non risulta "in fuga").
- Chi ha saputo del ferito conta per il soccorso anche se non lo vede (`AlarmBook.informed_of` → `Mortality.rescuer_for(..., told)`).
- Davanti alla casa chiusa a chiave: bussare, chiamare, sfondare con l'attrezzo adatto (`BreakIn`, vedi `docs/sistemi/legge.md`); il soccorritore che non entra corre dall'appuntato (`AlarmBook.run_for_help`).
- **Interrogatorio** (13/12/2026, approvato dall'utente): difese verificate sui fatti con l'appuntato (alibi, testimone, perquisizione, legittima difesa, colpa a un altro, bustarella, minaccia), verifica e bugie punite, interrogatorio in cella dopo la resistenza; gli abitanti che ti colgono sul fatto senza l'appuntato ti chiedono "perché l'hai fatto?" e poi decidono (`AlarmRules.judge`). Dettagli in `docs/sistemi/legge.md`. Da fare: conseguenze per il testimone che copre, bustarella rifiutata come reato, colloquio per colpevoli che non sono il giocatore, una prova in scena dell'interrogatorio degli abitanti (oggi solo test di unità).

## 5. Scelte fatte, da confermare con l'utente

1. In paese chi ha **solo sentito** non va più nel terrore da solo: va a vedere, o si chiude in casa se è codardo.
2. Chi arriva e trova il giocatore **con l'arma in mano accanto a uno a terra** lo considera colpevole anche senza averlo visto sparare.
