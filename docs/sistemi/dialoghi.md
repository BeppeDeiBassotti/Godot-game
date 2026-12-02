# Dialoghi

Regole di design già decise e dove sta il codice: frasari, finestra di dialogo, voci dei personaggi, il mondo nelle battute, sfida, risposte scritte, conoscenze, taccuino, chiacchiere, argomenti.
Spostato qui da `CLAUDE.md` (revisione dopo la 0.6). Chi cambia uno di questi sistemi aggiorna questo file nella stessa PR.

## Frasi

Frasario comune `data/dialogue/base_phrases.tres` valido per ogni NPC, più un frasario per NPC (`NpcDefinition.phrase_book`). Le frasi più specifiche (NPC, umore, ora, affetto, personalità) vincono su quelle generiche. Situazioni: `saluto`, `chiacchiera`, `lamentela`, `occupato` più quelle delle risposte nel dialogo (`come_va`, `cosa_fai`, `voce`, `niente_voci`, `confidenza`, `offeso`, `congedo`). Per aggiungere frasi si modifica il `.tres`, non il codice. Una frase può richiedere un ricordo (`remembers_verb`, es. `&"insulted"`).

## Dialogo

E su un NPC apre `ui/dialogue_box` (creata da codice, non va messa nelle scene). La conversazione è `DialogueSession` (`sim/dialogue/`), che offre `DialogueOption`: argomenti, due chiacchiere (`DialogueChoice` in `data/dialogue/scelte_base.tres`), "Cosa pensa di…", voci da raccontare o inventare (`RumorTemplate` in `scelte_base.tres`). I fatti passano da `RumorBus.report()`. Gli aumenti di affetto da chiacchiere passano da `PlayerTalk.gain_affection()` (al massimo uno ogni `AFFECTION_COOLDOWN_HOURS`); le diminuzioni valgono sempre. Il giocatore si blocca con `player.lock_controls(&"dialogo", true)` e gira la visuale con `face_point()`.

## Voci

Dove: `sim/dialogue/line_grammar.gd` + `voice_profile.gd`, piano D1.

Ogni battuta che un abitante dice passa da `LineGrammar.render(testo, mind, rng, chi_ascolta, scritta_apposta)` prima dei segnaposto: la chiamano `PlayerTalk.say`, `DialogueSession.say_or` (anche sul ripiego), le risposte degli argomenti e `Npc.line_for`. Nei testi `[[a|b]]` = varianti, `<<Lei|tu>>` = registro (una battuta nuova che dà del Lei va scritta così). Dopo `render()` l'ultimo passo è sempre `LineGrammar.finish(testo, valori)` (mai `String.format()` a mano): riempie i segnaposto, accorda `((mio|mia))` col genere della cosa nominata in `{oggetto}` o `{arma}` (`MemoryText.that()` / `my()` / `is_feminine()`), mette le maiuscole dopo il punto. `{sto}` è la frase sull'azione in corso ("sto bevendo", "ho da fare: messa del mattino", da `PlayerTalk.doing_clause()`): non scrivere "sto {azione}". Un valore di segnaposto può avere il suo `<<Lei|tu>>` (lo risolve `LineGrammar.registered()`). Non annidare `((…))` dentro `<<…>>`. Chi dà del tu lo dice la `VoiceProfile` (`address`: `LEI`, `TU`, `TU_FROM_RAPPORT` con `tu_from_rapport` sull'intesa `LineGrammar.rapport()`); tra abitanti sempre tu (`values["ascolta"]`). La voce aggiunge i tic (intercalari in testa, in mezzo, in coda; parole sue; taglio delle frasi comuni; eco), al massimo `max_tics`, senza ripeterli di fila (`mind.recent_tics`), e il saluto suo (`greeting`). Le voci e le frasi di ognuno sono in `data/dialogue/voci/<id>.tres`, generate da `tools/build_voices.gd` (dopo una modifica rilancialo); le carica `NpcMind.from_definition()` in `mind.voice`, e `Npc.dialogue_books()` mette `voice.book` per primo. Una situazione nuova di frasario: scrivi le varianti dei cinque lì, con gli stessi segnaposto del ripiego (lo controlla `test_voices.gd`). In F3: "voce: …".

## Il mondo nelle battute

Dove: `sim/dialogue/world_talk.gd`, piano in `docs/schede/11_dialoghi.md`.

Chi sceglie COSA dire non scrive frasi. `WorldTalk.collect(mind, ctx)` raccoglie i fatti di conversazione (`TalkFact`: genere, importanza, situazione di frasario, segnaposto, chiave) da agenda, ricordi, meteo, ora e armi; `opening()` fa dire il più importante dopo il saluto, se `IntentTalk` non aveva già qualcosa (una volta al giorno per fatto: `NpcMind.told_player`; i riservati solo da `RESERVED_FROM`). Le parole passano sempre da `DialogueSession.say_or(situazione, …, ripiego, valori)`: situazioni facoltative `mondo_*` con ripiego in `WorldTalk.LINES`; le varianti per abitante le scrive il thread delle voci nei frasari, non qui. Una fonte nuova è una funzione `_qualcosa(out, mind, ctx)` in `collect()` e una riga in `LINES`. **Armi addosso al giocatore**: `ArmedRules.sight(ctx.player, in_casa_sua, ora)` (in mano; alla cintura = barra rapida, solo armi vere; un attrezzo è un'arma in casa d'altri o di notte) e `ArmedRules.stance()` (fegato di `Assault.courage` + stima: `CALM`, `WARY`, `AFRAID`); `ArmedRules.confront()` è l'unico posto dove un'arma vista tocca la mente (sospetto, una volta al giorno): lo usano `WorldTalk.armed_opening()` (prende il posto del saluto, lascia il ricordo `came_armed`, chiude il discorso se ha paura o è in casa sua) e `ArmedRules.notice()` (fuori dal dialogo, da `WorldState._check_armed()`: chi ti vede armato reagisce, lo dice ad alta voce con `WorldState.armed_seen` → `NpcVoice`, e davanti a un'arma da fuoco in mano chi ha paura scappa). Il giocatore visto dalla mente è `ctx.player` (`AgentState`). In F3: "direbbe: …".

## La sfida per le cose d'altri

Dove: `sim/dialogue/challenge.gd`, scheda 11 sezione 2c.

Nessuna regola per oggetto. Un oggetto è "d'altri" se `owner_id` non è chi lo porta e il padrone non gliel'ha dato lui (`Challenge.is_foreign()`, dalla storia dei passaggi); si vede in mano e, da vicino, alla cintura (`spotted()`). Chiede conto il padrone sempre, gli altri se si impicciano e riconoscono la cosa (`wants_to_ask()`, una volta al giorno per oggetto in `NpcMind.challenged`). Chi risponde ha sempre le stesse mosse (`Move`: rifiuto, trovato, me l'ha dato, è mio, lo rendo) e `Challenge.resolve()` è l'unico posto dove la risposta tocca la mente di chi chiede (`Outcome` dalla grinta, `grit()` con `CharacterTraits.grit()`, e da quanto ci crede, `credibility()`; una scusa non creduta costa stima e fiducia). Con il giocatore passa da `ChallengeTalk` (aiutante di `DialogueSession`: `s.challenge` aperta = solo righe `DialogueOption.Kind.CHALLENGE`; `wants_to_approach()` fa andargli incontro con `NpcApproach`); tra abitanti da `Challenge.between()` in `RumorBus.conversation()`, con le battute ad alta voce (`RumorBus.lines_spoken` → `NpcVoice`). Ricordi: `carries_item_of` e `gave_back`. Situazioni facoltative `sfida_*` con ripiego in `Challenge.LINES` (`{oggetto}`, `{padrone}`). Una mossa nuova è una voce in `Move`, una riga in `LABELS` e `SAYS` e un caso in `resolve()`. **Abitanti che rubano** (scheda 11 sezione 2d): un rancore tenuto dentro (`SocialIntentions.STEWING`) può diventare l'intenzione `Intention.SPITE` con un tiro al giorno (`spite_chance()`, `IntentionBook.tempted`); l'obiettivo `dispetto` porta a casa dell'altro e `WorldState._spite()` → `NpcTheft.carry_out()` (`sim/perception/npc_theft.gd`) prende una cosa dai suoi mobili se il padrone non c'è, poi `report_item_taken(…, seen_by)` come ogni furto. La cosa addosso al ladro fa partire la sfida.

## Risposte scritte e particolari

Dove: scheda 11 sezione 2e.

Una risposta del giocatore su una cosa d'altri è un `Claim` (`sim/dialogue/claim.gd`: mossa di `Challenge`, dove, quando, chi). Lo produce un `PhraseReader` (`DialogueSession.reader`; di serie `KeywordReader`, tabelle di parole chiave: una parola nuova è una voce lì) da una frase scritta a mano (`DialogueSession.say_text()`, campo nella finestra con T) o da una riga dei particolari (`ChallengeTalk.details()`, dopo "dove? quando?"). Un lettore non decide mai: giudica solo `ClaimJudge.weigh()` (`sim/dialogue/claim_judge.gd`), con quello che l'abitante sa (versioni già sentite `said_*`, dov'era lui, chi stima), e il risultato entra in `Challenge.resolve(…, claim, ctx, names)`. Un controllo nuovo è un caso in `weigh()` e una riga in `ClaimJudge.LINES` (situazioni `sfida_colto_*`, `sfida_vago`, `sfida_non_capisce`). Un altro traduttore (classificatore, LLM) è una sottoclasse di `PhraseReader`.

## Scrivere in ogni momento e mini-modello

Dove: scheda 11 sezione 2f.

Il campo (T) c'è sempre. `Claim.act` è il tipo di frase (`PhraseActs`, `sim/dialogue/phrase_acts.gd`), con `tone` e `confidence`. `ModelReader` (sottoclasse di `KeywordReader`, messo in `DialogueSession.reader` da `ui/dialogue_box.gd`) prende atto e tono da `PhraseModel` (`sim/dialogue/phrase_model.gd`: classificatore lineare in GDScript puro, pesi in `data/dialogue/modello_frasi.tres`); chi, dove e quando restano alle tabelle. Il modello si rigenera con `tools/frasi/genera_frasi.py` + `tools/frasi/addestra.py` (solo numpy): un atto nuovo è una costante in `PhraseActs`, i suoi modelli di frase nel generatore, qualche riga in `tools/frasi/prova_a_mano.tsv`, una voce in `Claim.ACT_WORDS` e un caso in `FreeTalk.route()`; poi si riaddestra. Fuori dalla sfida `FreeTalk` (`sim/dialogue/free_talk.gd`) porta la frase alla riga dei menu che le corrisponde (non inventa risposte: valgono le regole di quella riga), e minaccia, calma e accusa vanno a `PressTalk` (`sim/dialogue/press_talk.gd`: fegato di `Assault.courage`, ricordi `threatened` / `accused`). Situazioni facoltative `scritto_*`, `minaccia_*`, `calma_*`, `accusa_*` con ripiego nei loro `LINES`.

## Quando si scrive

Dove: scheda 11 sezione 2l, decisione dell'utente.

Il campo (T) compare solo se l'abitante ha fatto una domanda precisa, `DialogueSession.can_type()` = `is_asked()`: una cosa d'altri da spiegare (sfida) oppure un invito o una richiesta (`awaits_yes_or_no()`: solo sì o no, il resto ha `scritto_si_o_no`). Una domanda nuova che vuole una risposta scritta si aggiunge in `is_asked()` con il suo caso in `FreeTalk.say()`; non riaprire il campo "sempre". Minaccia, accusa, calma e fare il filo sono le righe di "Cambia registro…" in "Due chiacchiere" (`PressTalk.options()` / `use()`, `DialogueOption.Kind.PRESS` con `act`).

## Parole grosse e parole dolci

Dove: scheda 11 sezione 2h.

Atti `PhraseActs.SWEAR` e `FLIRT`. Una parolaccia va a `CrudeTalk.swear()` (`sim/dialogue/crude_talk.gd`; il gusto è `CharacterTraits.swearing_taste()`: un tratto che lo cambia è una riga in `SWEARING`), un insulto con una parola di `CrudeTalk.VULGAR` a `heavy_insult()` (ricordo `cursed_at`, chiude il discorso; l'insulto leggero resta la riga dei menu). Fare il filo va a `FlirtTalk.flirt()` (`sim/dialogue/flirt_talk.gd`), che non ha regole sue sull'amore: chiede a `Bonds` (intesa `chemistry()`, `after_flirt()` una volta al giorno, `partner_of()`), al carattere (`CharacterTraits.is_shy()`) e lascia il ricordo `flirted_with`. Da `Bonds.CRUSH` nasce `Intention.COURT` anche verso il giocatore: `IntentTalk` la tratta come un invito (`INVITES`, situazione `intento_corte`, `DialogueSession.invite_kind`), un no passa da `Bonds.turned_down()` e la serata da `Bonds.after_evening_with()`. Niente coppia con il giocatore, per ora. Situazioni facoltative `parolaccia_*`, `insulto_pesante_*`, `flirt_*` con ripiego nei loro `LINES`.

## Conoscere gli abitanti

Dove: `sim/dialogue/acquaintance.gd`, `Acquaintance`, scheda 11 sezione 2i.

Il giocatore comincia senza conoscere nessuno. `PlayerKnowledge.people` dice chi ha conosciuto di persona (`has_met()`, dopo la presentazione al primo dialogo: `Acquaintance.introduce()`) e di chi ha solo sentito parlare (`knows_person()`: un nome detto in una battuta, `Acquaintance.listen()`, o una voce sentita, `PlayerKnowledge.hear()`). Le persone di cui si può chiedere, raccontare o inventare sono `DialogueSession.people()`: un menu nuovo con un elenco di persone usa quello, non `names`. Il nome mostrato a schermo passa da `Acquaintance.shown_name()` / `Npc.shown_name()` ("Sconosciuto" finché non si presenta): un testo nuovo dell'interfaccia con il nome di un abitante usa quelli, non `mind.display_name`. `PlayerKnowledge.knows_everyone` è vero nei test e nei salvataggi di prima; la partita vera lo spegne in `WorldState._ready()`. Situazioni facoltative: `presentazione` (con `{nome}`), `presentazione_no`, `scritto_non_conosci`.

## Conversazione viva

Dove: scheda 11 sezione 3; quattro aiutanti di `DialogueSession`, regole pure, situazioni facoltative con ripiego nel loro `LINES`.

`AskAbout` (`sim/dialogue/ask_about.gd`) è "Chiedi di…": di una persona (dov'è, in che rapporti sono, cosa ne pensa), di un posto (`AskAbout.PLACES`: paura, orari, chi c'è, quando ci va) e "è vero che…?" su una voce sentita; risponde da stima, `Bonds`, ricordi, agenda, e il carattere decide cosa tace o nega (una bugia passa da `DialogueSession.lied()`, così la faccia la tradisce). Una conferma va in `PlayerKnowledge.confirm()`; le domande per conversazione sono contate (`AskAbout.patience()`). `ShowItem` è "Mostra…": solo oggetti col tag `ricordo` e la roba dell'abitante; un indizio del suo segreto (`Secret.clues`, in `tools/build_npcs.gd`) lo scuote e lo scopre un po' (`NpcMind.seen_clues`), la roba d'altri fa partire la sfida; mostrare insegna `mostrato_<oggetto>_<abitante>` (e `prova_<segreto>` se cede), che un `DialogueTopic` può chiedere con `requires_knowledge`: il seguito di un oggetto si scrive nei dati. `ToneTalk`: battuta, complimento o parlare chiaro, presi bene o male secondo `ToneTalk.taste()` (un tratto che cambia i gusti è una riga in `TRAIT_TASTE`). `TalkEnd.after_turn()`: chi ha un impegno importante o un bisogno urgente taglia corto, e dopo un po' chiunque ne ha abbastanza. Situazioni: `chiedi_*`, `mostra_*`, `tono_*`, `fine_*`. L'ultima situazione detta è `DialogueSession.last_situation`.

## Battute al passaggio

Dove: `sim/dialogue/passing_talk.gd`, scheda 11 sezione 5.

`NpcVoice.passing()` misura solo la distanza e cosa fa il giocatore (corre, accovacciato); `PassingTalk.remark(mind, ctx, doing)` decide cosa dire e ogni quanto (`reaction_watch["passed_at"]`, `EVERY_HOURS`): saluto secondo la stima, "ancora lei?", commenti. Situazioni facoltative `passa_*` con ripiego in `PassingTalk.LINES`. Un commento nuovo è un caso in `pick()`.

## Taccuino, le regole

Dove: `sim/dialogue/notebook.gd`, scheda 11 sezione 4.

`Notebook.rumors()`, `people()`, `clues()`, `pending()`, `contradictions()` sono funzioni pure che restituiscono le pagine come righe già pronte (Dictionary con i testi) da `PlayerKnowledge`, dalle menti e dagli argomenti scritti; la finestra le mostra soltanto. Un fatto ha un titolo leggibile: `Notebook.title()` (da `titles`, id → titolo, che è un dato; i fatti `oggetto_*`, `mostrato_*`, `prova_*` si intitolano da soli). Una contraddizione è un argomento che richiede un fatto imparato da una bugia (`lie_teaches`) e tutto il resto già noto. `Memory.to_dict()` e `PlayerKnowledge.to_dict()` salvano voci sentite e conferme. Una pagina nuova è una funzione lì. I titoli dei fatti degli argomenti scritti stanno in `NotebookTitles.TITLES` (`sim/dialogue/notebook_titles.gd`): un fatto nuovo in un argomento vuole il suo titolo (lo controlla `test_notebook_titles.gd`). La finestra è `ui/notebook_screen.gd` (tasto J, azione `notebook`): cinque linguette (Voci, Persone, Indizi, In sospeso, Bugie), non decide niente; le parole di date e scadenze sono `Notebook.when()`, `due_text()`, `solid_word()`.

## Chiacchiere tra abitanti che si sentono

Dove: `sim/dialogue/chatter.gd`, scheda 11 sezione 5.

`Chatter.script(a, b, said, told, ctx, names)` non inventa niente: mette in fila il saluto dal legame (`Bonds.kind()`), quello che si sono detti per via delle intenzioni (il registro `spoken` di `SocialIntentions.meet()`), le voci passate (`RumorExchange.exchange()`) con la reazione, e due parole se non c'è altro. `RumorBus.conversation()` lo manda con `lines_spoken` (righe `{who, situation, fallback, values, memory?}`); `NpcVoice` le dice una ogni `SECONDS_PER_LINE`, e una voce detta entro `HEAR_RADIUS` dal giocatore passa da `WorldState.overhear()` (la impara, avviso nell'HUD). Situazioni facoltative `tra_*` con ripiego in `Chatter.LINES` (col tu, `{chi}` = chi ascolta). Una cosa nuova che due abitanti si dicono è una riga in più in `script()`, non una battuta scritta altrove.

## Argomenti

Dove: `DialogueTopic` in `data/dialogue/argomenti/<npc_id>.tres`.

Domanda, risposte a tre livelli (`answer_surface/half/truth` con `min_rapport_*`; intesa = fiducia + affetto/2 − sospetto/2), seguiti con `parent_id`, sblocchi con `requires_knowledge` / `hidden_by_knowledge`, cose insegnate (`teaches_*`), bugia (`lie`, `lie_teaches`) e segreto vicino (`secret_id`, `sensitivity`: alza `Relationship.suspicion`, la verità espone il segreto). Cosa ha già detto ogni NPC sta in `NpcMind.topic_progress`. Quello che sa il giocatore è `WorldState.player_knowledge` (`PlayerKnowledge`): fatti per id e voci sentite; un oggetto preso insegna `oggetto_<item_id>`. `test_dialogue_topics.gd` controlla che ogni conoscenza richiesta si possa imparare da qualche parte. Le opinioni usano le frasi `opinione` con `about_id` / `min_about_affection` ecc. Le voci false hanno `Memory.origin`: chi la sente su di sé se la prende con chi l'ha inventata (`RumorExchange.react_to_rumor_about_self`).
