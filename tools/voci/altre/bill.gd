extends RefCounted
## Le battute in più di Bill (si aggiungono a tools/voci/bill.gd).
## Si rigenera con tools/build_voices.gd; sintassi delle chiavi in tools/voci/_base.gd.


static func lines() -> Dictionary:
	return {
		# minacce, accuse, calma
		"accusa_basta": [
			"Basta, capo. Basta. Sono storto, non sono un ladro. Cioè, non sempre.",
			"Ho capito, capo. Ho capito. Bill colpevole. Bill sempre. Adesso giro, eh.",
			"Capo, se mi accusi ancora mi siedo qui e non mi muovo più. Neanche per l'euro.",
		],
		"accusa_basta@nemico": ["Vai a dirlo a quello in divisa, capo. Lui mi crede sempre colpevole. Siete in due, adesso."],
		"accusa_nega": [
			"Io? Capo, a quell'ora dormivo. Dormivo dormivo. Chiedi al lampione.",
			"No no. Io quella cosa non l'ho neanche vista. E io vedo tutto, quindi non c'era.",
		],
		"accusa_offeso": [
			"Capo! Ma ti sembro uno capace di organizzare una cosa così? Io non organizzo neanche la colazione.",
			"Ecco. Il forestiero arriva e la prima cosa che impara è dare la colpa a Bill. Bravo, capo. Bravo.",
		],
		"basta": [
			"Capo, la mia testa è piena. Torna domani, che si svuota.",
			"Stop, capo. Stop stop. Mi gira il paese.",
		],
		"calma_bene": [
			"Va bene, capo. Respiro. Uno... due... Il tre non me lo ricordo, ma va bene.",
			"Ok, ok. Seduto. Guarda, sono seduto. Parliamo come due signori. Eh eh.",
		],
		"calma_male": [
			"Calmo? Io? Capo, sono calmo da vent'anni e guarda dove sono finito!",
			"Non dirmi calma, capo. Quando me lo dicono, poi arriva quello in divisa.",
		],
		"calma_niente": [
			"Calmo, capo. Più calmo di così mi raccolgono col badile.",
			"Agitato io? Capo, questo è il mio passo normale. Tremo di serie.",
		],
		"cambia_discorso": [
			"Capo, guarda quella nuvola. Sembra un cane. No, un prete. Parliamo della nuvola.",
			"Senti, senti. Lo sai che le panchine della piazza sono tre? Una ha la gamba corta. Ecco, quello.",
		],
		"minaccia_fredda": [
			"Capo, mi hanno buttato fuori di casa. Le tue parole sono niente, al confronto.",
			"Mi minacci? A me? Capo, io la notte la passo all'aperto. Ho paura di cose peggiori di te.",
		],
		"minaccia_paura": [
			"Va bene, va bene, capo! Me ne vado! Prendo il cartone e me ne vado!",
			"Capo, no! Ho una faccia sola! È brutta ma è l'unica!",
		],
		"minaccia_sfida": [
			"Vieni, capo, vieni. Ho perso tutto, non ho niente da perdere. Eh eh. Fa paura, no?",
			"E dai, capo. Prova. Io scivolo. Sono fatto di sapone.",
		],
		"parolaccia_basta": [
			"No, capo. Le parolacce le dico io, che sono povero. Tu no. Ciao.",
			"Basta, capo. Con le brutte parole mi viene il mal di denti. Quelli che ho.",
		],
		"parolaccia_niente": [
			"Eh. Capo. Quella parola la dico anch'io quando passa la corriera e non scende nessuno.",
			"Giusto, capo. A volte ci vuole. Io la dico al freddo, tutte le mattine.",
		],
		"parolaccia_offeso": [
			"Capo, ma che bocca. E io che pensavo di essere io quello sporco.",
			"Oh! Capo! Queste parole davanti alla mia tettoia no. Ci sono i passeri.",
		],
		"parolaccia_ride": [
			"Eh eh eh! Capo, ripetila! Ripetila che la imparo!",
			"Questa è da fermata, capo! Questa è roba nostra! Eh eh!",
		],
		"insulto_pesante_caccia": [
			"Cos'hai detto? Capo, vattene. Vattene, che anche i cani randagi hanno i denti.",
			"Via, capo. Via di qui. Io sarò per terra, ma tu sei più in basso.",
		],
		"insulto_pesante_ferito": [
			"...Eh. Lo so, capo. Me lo dico da solo, tutte le mattine. Non serviva che me lo dicessi tu.",
			"Capo... no. Questo no. Questo mi resta dentro. E dentro ho poco spazio.",
		],
		"insulto_pesante_gelo": [
			"Ok, capo. Ho capito chi sei. Non ti chiedo più neanche l'euro.",
			"Bene. Capo, da adesso per me sei un lampione. Uno spento.",
		],
		# conversazione
		"chiedi_basta": [
			"Capo, quante domande. Neanche quello in divisa me ne fa tante. Lui almeno mi dà il caffè.",
			"Basta domande, capo. Ogni domanda un euro. Mi devi già un sacco di soldi, eh eh.",
		],
		"chiedi_dove_boh": [
			"{chi}? Sparito, capo. Come le monete dalle tasche. Puf.",
			"{chi}? Capo, non lo so. Oggi ho guardato soprattutto per terra.",
		],
		"chiedi_dove_casa": [
			"{chi}? Dentro, capo. Al caldo. Con la stufa. Beato.",
			"{chi}? È rientrato, capo. Ho visto la luce accesa. Io le luci le guardo tutte.",
		],
		"chiedi_dove_posto": [
			"{chi}? È passato di qui e girava verso {luogo}, capo. Giuro.",
			"{chi}? Prova {luogo}, capo. Se non c'è, l'euro me lo dai lo stesso.",
		],
		"chiedi_dove_qui": [
			"{chi}? Capo, ce l'hai davanti. Eh eh. E io sarei quello fatto.",
			"{chi}? Girati, capo. Girati piano. Ecco.",
		],
		"chiedi_dove_rancore": [
			"Quello? Spero lontano, capo. Molto lontano. Oltre la corriera.",
			"Non lo so, capo. E se lo vedo cambio marciapiede. Cioè, cambio lato della strada, il marciapiede non c'è.",
		],
		"chiedi_dove_tace": [
			"Con quella roba in mano, capo? No. Io non so niente di nessuno. È la mia specialità.",
			"Capo, prima metti via quella cosa. Poi forse mi torna la memoria.",
		],
		"chiedi_legame_amico": [
			"{chi}? È a posto, capo. Mi saluta. Mi saluta sempre. Lo sai quanto vale?",
			"{chi} è un amico, capo. Uno dei due. L'altro è il lampione.",
		],
		"chiedi_legame_coppia": [
			"Io e {chi}, capo. Eh eh. Sì. Non chiedermi come. Non lo so neanche io.",
			"{chi} sta con me, capo. Con me! Sotto la lamiera! Il paese ancora non ci crede.",
		],
		"chiedi_legame_cotta": [
			"{chi}... capo. Shh. Quando passa mi pettino. Con le dita, ma mi pettino.",
			"Capo, se vedi {chi} non dirle niente. Io la guardo da lontano. Da lontano costa meno.",
		],
		"chiedi_legame_ex": [
			"{chi}? Finita, capo. Finita finita. Mi ha lasciato il cartone e si è presa il sacco a pelo.",
			"Con {chi} basta, capo. Non ne parlo. Cioè, ne parlo al lampione, la notte.",
		],
		"chiedi_legame_famiglia": [
			"{chi}? È {ruolo}, capo. La famiglia è una parola grossa. Io uso le parole piccole.",
			"{chi}, sì. {ruolo}. Capo, il sangue non si cambia. Si diluisce, però.",
		],
		"chiedi_legame_niente": [
			"{chi}? Ci passa davanti, capo. Io dico capo. Lui dice niente. Fine.",
			"Con {chi}? Niente, capo. Neanche un euro. Neanche uno sguardo, quasi.",
		],
		"chiedi_legame_rancore": [
			"{chi}? No, capo. {motivo}. Uno così, alla fermata, non ci si siede.",
			"Con {chi} chiuso, capo. {motivo}. Io me le ricordo, certe cose. Le scrivo sul muro.",
		],
		"chiedi_legame_rivale": [
			"{chi}? Mi ruba il posto, capo. Il posto buono, quello col sole. Lo sa, lui.",
			"{chi} e io ci guardiamo storto, capo. Io storto di natura, lui apposta.",
		],
		"chiedi_legame_tace": [
			"Io e {chi}? Capo, roba nostra. Mia mia e sua sua.",
			"Di {chi} non ti dico, capo. Gratis no. E neanche a pagamento, mi sa.",
		],
		"chiedi_nome": [
			"Capo, come ti chiamano? Che io poi ti chiamo capo, ma voglio saperlo.",
			"E tu? Capo. Nome. Ce l'hai o l'hai venduto?",
		],
		"chiedi_nome_dopo": [
			"Ah, sì, capo. Il nome. Dimmelo, che me lo scrivo sulla mano.",
			"Eh eh, me l'ero scordato. Allora, capo, come ti chiami?",
		],
		"chiedi_nome_sentito": [
			"Capo... sei tu {sentito}? Me l'hanno detto alla fontana. Alla fontana dicono tutto.",
			"Eh eh. {sentito}, giusto? Capo, sei famoso. Più di me, quasi.",
		],
		"chiedi_rifiuto": [
			"Degli altri non parlo, capo. Poi gli altri parlano di me con quello in divisa.",
			"No, capo. Io sto zitto. Chi sta zitto alla fermata ci resta. Chi parla, lo spostano.",
		],
		"chiedi_segreto_scappa": [
			"Capo, io non ti ho detto niente. Ero fatto. Però... {voce}. Ecco. Non ero fatto.",
			"Shh, capo. Non da me, eh. Ma {voce}. Io lo so perché la gente parla davanti a me come se fossi un sasso.",
		],
		"gia_detto": [
			"Capo, questa la sai. La sai la sai. Io mi ricordo le cose che dico. Più o meno.",
			"Ancora, capo? L'ho già detta. È come la corriera: passa una volta, poi basta.",
		],
		"insistenza": [
			"Capo, no. Se insisti mi vengono i tic. Guarda, l'occhio. Lo vedi l'occhio?",
			"Dai, capo. Smettila. Io smetto sempre. Cioè, lo dico sempre.",
		],
		"niente_voci": [
			"Niente, capo. Silenzio. La fermata oggi è sorda.",
			"Oggi niente di niente, capo. Neanche il prete ha detto qualcosa. Strano.",
			"Capo, zero. La corriera non è passata. Senza corriera non arrivano neanche le chiacchiere.",
		],
		"non_ci_credo": [
			"{persona}? Eh eh. Capo, questa me la racconti per l'euro. Furbo.",
			"No, capo. {persona} no. Questa la metto nel sacchetto delle bugie.",
		],
		"offeso": [
			"Capo, con me puoi tutto. Ma questo no. Questo mi brucia, eh.",
			"Così, capo? Così? Va bene. Io non mi arrabbio. Io mi siedo e ti guardo. Tanto.",
		],
		"rifiuto": [
			"No, capo. No. Chiedi a un altro. Io non ci sono.",
			"Questa no, capo. Le altre forse. Questa proprio no.",
		],
		"ripetuto": [
			"Capo, me l'hai chiesto. Ho la testa bucata ma non così tanto.",
			"Ancora quella? Capo, ho già risposto. Ho risposto anche al lampione, per sicurezza.",
		],
		"occupato": [
			"Aspetta, capo. Sto facendo una cosa. Non so quale, ma la sto facendo.",
			"Capo, non adesso. Adesso sono un uomo occupato. Eh eh. Sembra strano anche a me.",
		],
		"come_va": [
			"Come va? Capo, va come la corriera. Ogni tanto passa.",
			"Bene, capo. Cioè. Benino. Diciamo che respiro.",
		],
		"come_va@nemico": ["Che te ne frega, capo? Ti interessa solo se muoio davanti al tuo portone."],
		"come_va@notte": ["Di notte va meglio, capo. Non mi vede nessuno. Va bene quasi tutto, di notte."],
		"come_va@casa": ["Qui sotto va, capo. Asciutto, quasi. Il vento oggi gira dall'altra parte."],
		"congedo": [
			"Ciao capo. Ciao ciao. Io sono qui. Sono sempre qui.",
			"Vai, capo. E se passi dal negozio, una cosa per me. Una qualunque.",
		],
		"congedo@nemico": ["Vai, vai. E non tornare, capo."],
		"congedo@bassa": ["Ciao, capo. Oggi non ho neanche la forza di chiederti l'euro."],
		"congedo@notte": ["Ciao capo. Torna a casa prima del bosco, eh. Di notte lassù c'è gente lunga."],
		"congedo@casa": ["Ciao capo. Chiudi la porta. Eh eh. Scherzo, non c'è."],
		"cosa_fai": [
			"{sto}, capo. Non sembra, ma è faticoso.",
			"Io? {azione}. Lo faccio piano, così dura di più.",
		],
		"saluto": ["{saluto}, capo. Ti aspettavo. Cioè, aspettavo qualcuno con un euro. Sei tu?"],
		"saluto@ospite": ["{saluto}, capo. Mi hanno fatto entrare. Io. In una casa vera. Non toccare niente, che poi danno la colpa a me."],
		"saluto_nome_dubbio": [
			"{saluto}, {tuo_nome}. Capo. Se è il tuo nome. Io non chiedo documenti, eh eh.",
			"Oh, {tuo_nome}... così hai detto, no? Capo, i nomi qui vanno e vengono.",
		],
		"tono_diretto_bene": [
			"Così mi piace, capo. Senza giri. I giri li faccio io, a piedi.",
			"Bravo. Chiaro. Capo, uno che parla dritto qui ancora non l'avevo visto.",
		],
		"tono_diretto_male": [
			"Capo, piano coi modi. Mi spavento. E quando mi spavento scappo.",
			"Oh, capo. Sembri il sindaco. Cioè, no. Lui non mi parla proprio.",
		],
		"tono_gentile_bene": [
			"Grazie, capo. Grazie grazie. Questa me la tengo. Non si vende ma me la tengo.",
			"Capo, sei buono. Lo sento. Ho il naso per i buoni. Pochi, ma li sento.",
		],
		"tono_gentile_male": [
			"Eh eh. Capo, troppo zucchero. Dove sta il trucco?",
			"Gentile gentile. E poi? Capo, la gentilezza alla fermata costa cara.",
		],
		"tono_scherzo_bene": [
			"Eh eh eh! Capo, mi hai fatto ridere! Mi fa male la pancia. Mi fa sempre male, ma adesso ridendo.",
			"Ahah! Capo! Questa la racconto al prete mercoledì!",
		],
		"tono_scherzo_male": [
			"Sì, capo. Ridi tu, che hai la casa.",
			"Capo, questa non l'ho capita. Forse non c'era niente da capire.",
		],
		"fine_bisogno": [
			"Capo, aspetta. {bisogno}. Torno. Forse.",
			"Devo andare, capo: {bisogno}. Il corpo comanda. Io obbedisco.",
		],
		"fine_impegno": [
			"Capo, scappo: {impegno}. Sì, anch'io ho le cose da fare. Eh eh.",
			"Vado, capo. {impegno}. Se non vado io non va nessuno.",
		],
		"fine_stanco": [
			"Capo, basta. La lingua mi si è seccata. Ci vuole un euro per bagnarla.",
			"Ho parlato più oggi che in un mese, capo. Vado a sdraiarmi.",
		],
		"scritto_chi": [
			"Chi, capo? Un nome. Io i nomi li so tutti. Le facce, quasi.",
			"Di chi parli? Capo, qui siamo pochi ma non così pochi.",
		],
		"scritto_dove": [
			"Dove, capo? Qui ci sono la piazza, l'osteria, la chiesa, la fermata. La fermata è la migliore.",
			"Quale posto? Capo, spiegati. Io conosco ogni angolo dove si può dormire.",
		],
		"scritto_non_capisce": [
			"Eh? Capo, ripeti. Più lento. Io sono lento.",
			"Capo, non ho capito niente. Ma niente niente. Sarà la roba. O sarai tu.",
		],
		"scritto_non_conosci": [
			"Chi? Capo, tu sei appena arrivato. Quello non lo conosci, e forse non esiste.",
			"Eh eh. Capo, parli di gente che non hai mai visto. Come me quando sono fatto.",
		],
		"scritto_non_ora": [
			"Di questo no, capo. Adesso no. Dopo, forse. Dopo è sempre meglio.",
			"Capo, su questo ho la bocca cucita. Il filo l'ho rubato. Scherzo.",
		],
		"scritto_si_o_no": [
			"Sì o no, capo? Uno dei due. Io di solito dico sì, poi vediamo.",
			"Capo, è un sì? Un no? Un boh? Il boh lo capisco meglio.",
		],
		# opinioni
		"opinione_rifiuto": [
			"Della gente non parlo, capo. La gente mi dà da mangiare, ogni tanto.",
			"No, capo. Io sto con tutti. Cioè, contro nessuno. Cioè, sto e basta.",
		],
		"opinione_se_stesso": [
			"Io? Capo, io sono un tipo storto. Ma storto giusto.",
			"Bill? Bill è a posto. Bill ha un piano. Un piano che non ti dico. Eh eh.",
		],
		"opinione@su=chiara": [
			"{persona}, la maestra? Passa di sera col telefono in mano, capo. Guarda lo schermo come io guardo la corriera.",
			"La maestra è gentile, capo. Mi dice buongiorno anche di notte. Ha la testa da un'altra parte.",
		],
		"opinione@su=chiara+": ["La maestra una volta mi ha prestato una matita, capo. Non l'ho più ridata. La uso. La uso bene."],
		"opinione@su=ernesto": [
			"Il vecchio Ernesto? Duro, capo. Duro come la legna che spacca. Mi guarda e pensa: questo non lavora.",
			"{persona} ha le ginocchia che scricchiolano, capo. Lo senti arrivare da lontano. Di notte anche.",
		],
		"opinione@su=ernesto-": ["Ernesto dice che i giovani non hanno voglia. Io la voglia ce l'ho, capo. Non ho il resto."],
		"opinione@su=ettore": [
			"Il dottore? Mi guarda e prende appunti, capo. Come se fossi un caso. Sono un caso.",
			"{persona} il giovedì vince sempre a carte, capo. Sempre sempre. Io guardo dalla finestra. Fortuna, dice lui.",
		],
		"opinione@su=ettore+": ["Il dottore una volta mi ha cucito il dito, capo. Gratis. Ha detto: per la scienza. Io ho detto: per l'euro."],
		"opinione@su=gigi": [
			"Gigi dell'osteria? Racconta barzellette brutte, capo. Brutte apposta, secondo me. Nessuno è così scarso.",
			"{persona} ogni tanto mi lascia il fondo della bottiglia, capo. Il fondo è la parte che capisce.",
		],
		"opinione@su=gigi-": ["Gigi mi caccia dall'osteria, capo. Dice che faccio scappare i clienti. Quali clienti, capo?"],
		"opinione@su=giulia": [
			"Quella di Milano? Sta col computer davanti, capo. Sempre la stessa pagina. Io dalla finestra vedo, eh.",
			"{persona} quando passa una bicicletta salta, capo. Salta proprio. Io salto per le sirene. Ognuno ha la sua.",
		],
		"opinione@su=giulia+": ["La milanese mi ha dato cinque euro una volta, capo. Cinque! Senza chiedere niente. A Milano sono così."],
		"opinione@su=ines": [
			"L'Ines? Mi guarda come si guarda il fango, capo. Ma poi mi lascia una mela. Il fango non ha mele.",
			"{persona} va fino al ponte, la sera, e torna indietro, capo. Fino al ponte e basta. L'ho vista io.",
		],
		"opinione@su=ines-": ["L'Ines quando passo si tocca la borsetta, capo. Ogni volta. Ce l'ha cucita addosso, quella borsetta."],
		"opinione@su=michele": [
			"Il bambino di Ernesto? Gira di notte, capo. Di notte! Più di me. Non dico niente. Non dice niente neanche lui.",
			"{persona} mi guarda come se mi stesse scrivendo, capo. Strano bambino. Mi piace.",
		],
		"opinione@su=nino": [
			"Il piccolo della Pina? Corre dietro a quello in divisa e gli fa il saluto, capo. Eh eh. Il saluto!",
			"{persona} mi chiede sempre perché dormo fuori, capo. Gli dico che sto facendo il campeggio. Lungo.",
		],
		"opinione@su=ottavio": [
			"Il postino? Sale dalla fermata col sacco, capo. Mi saluta col cappello. Il cappello è più gentile di lui.",
			"{persona} parla con la capra, capo. E la capra risponde, dice lui. Io non giudico. Io parlo col lampione.",
		],
		"opinione@su=ottavio+": ["Il postino mi ha detto che se mi arriva una lettera me la porta alla tettoia, capo. Una lettera, a me. Eh eh."],
		# posti
		"chiedi_posto_chi": [
			"{luogo}? C'è {chi}, capo. L'ho visto entrare. Io vedo entrare tutti.",
			"{luogo}, adesso? {chi}. Capo, se vai, digli che Bill saluta.",
		],
		"chiedi_posto_chiuso": [
			"{luogo}? A quest'ora no, capo. Alle {apre}. Io ci sto davanti e aspetto. Aspettare è gratis.",
			"Chiuso, capo. Chiuso chiuso. Riaprono alle {apre}. Ho provato la maniglia. Per sapere.",
		],
		"chiedi_posto_cosa": [
			"{luogo}? {cosa} Io ci passo, capo. Ci passo e basta.",
			"{luogo}? Capo... {cosa} Questo dicono. Io aggiungo: lì c'è un angolo riparato.",
		],
		"chiedi_posto_cosa@su=bosco": [
			"Il bosco? Di giorno castagne, capo. Di notte no. Di notte c'è quello alto. Io sto in fondo, sul limite. Sul limite e basta.",
			"{luogo}? Capo, ci sono i sassi buoni per sedersi, ai margini. E certe sere si trova da mangiare. Non chiedere.",
		],
		"chiedi_posto_cosa@su=cascina": [
			"La cascina? Bestie, capo. Mucche che ti guardano come mi guarda il sindaco.",
			"La cascina? Mucche e capre, capo. Le mucche mi guardano storto. Le capre peggio.",
			"{luogo}? Puzza di stalla, capo. Io non mi lamento. Io puzzo di fermata.",
		],
		"chiedi_posto_cosa@su=chiesa": [
			"La chiesa? Il prete, la campana, le candele. Capo, d'inverno dentro è più caldo che fuori. Ci vado per quello.",
			"{luogo}? La campana suona da sola, capo, certe notti. Non è il prete. Il prete dorme. Io no.",
		],
		"chiedi_posto_cosa@su=fermata": [
			"La fermata? Casa mia, capo. La corriera passa due volte. Io resto sempre.",
			"{luogo}? Capo, è l'ufficio. Da qui vedo chi arriva, chi parte e chi non torna più.",
		],
		"chiedi_posto_cosa@su=miniera": [
			"La miniera? Chiusa, capo. Chiusa chiusa. Su in cima, col cancello. Io lassù non ci salgo. Troppa salita.",
			"{luogo}? Capo, chiusa da una vita. Certe notti c'è una luce sul sentiero. Ma io quella notte ero fatto. Tutte le notti, quasi.",
		],
		"chiedi_posto_cosa@su=municipio": [
			"Il municipio? C'è il sindaco, capo. Io davanti non mi siedo. Lui vede la mia ombra e chiude la finestra.",
			"{luogo}? Uffici e la scuola, capo. Timbri, carte. Io ho una carta sola e la tengo nella scarpa.",
		],
		"chiedi_posto_cosa@su=negozio": [
			"Il negozio? C'è la Pina, capo. Ti conta i soldi prima che li tiri fuori. Ti conta anche le dita.",
			"{luogo}? Pane, latte, e la Pina che ti guarda. Capo, il pane di ieri lo mette fuori la sera. Io lo so.",
		],
		"chiedi_posto_cosa@su=osteria": [
			"L'osteria? Vino, carte e Gigi con le barzellette, capo. Io sto fuori, vicino alla finestra. Si sente l'odore gratis.",
			"{luogo}? Capo, il giovedì si gioca. La sera c'è il paese intero. Io guardo dal vetro. Il vetro non mi caccia.",
		],
		"chiedi_posto_cosa@su=pascolo": [
			"Il pascolo? Erba, capo. Erba e campanacci. Si dorme bene, d'estate. D'inverno no.",
			"{luogo}? Capo, lassù ci sono le bestie del vecchio della baita. E il vento. Il vento è di tutti.",
		],
		"chiedi_posto_cosa@su=piazzetta": [
			"La piazza? La fontana, capo. L'acqua è buona e gratis. Le panchine pure, se nessuno ti caccia.",
			"{luogo}? Capo, ci passano tutti. Io conto chi passa. Oggi undici. Tu dodici.",
		],
		"chiedi_posto_lavoro": [
			"{luogo}? Capo, è il mio ufficio. Faccio {mestiere}. Orario continuato.",
			"{luogo}, sì. Lì faccio {mestiere}, capo. Non ridere, è un lavoro. Nessuno lo vuole fare.",
		],
		"chiedi_posto_mio": [
			"Casa mia, capo. Il tetto è di lamiera, il pavimento è di cartone e la vista è sulla corriera.",
			"È mia, capo. Non c'è il campanello. Se vuoi bussare, bussa sul palo.",
		],
		"chiedi_posto_niente": [
			"{luogo}? Ci si passa, capo. Io ci passo e conto i sassi.",
			"{luogo}? Normale, capo. Né caldo né riparato. Voto sei.",
		],
		"chiedi_posto_nonpiace": [
			"{luogo}? No, capo. Lì mi guardano come se avessi rubato qualcosa. Anche quando non ho rubato niente.",
			"{luogo}? Capo, lì c'è corrente. Io la corrente la sento nelle ossa.",
		],
		"chiedi_posto_paura": [
			"{luogo}? Capo, no. Dopo quella volta no. Le gambe non ci vanno. Io le seguo.",
			"{luogo}? Brr. Capo, lì l'aria è strana. Strana strana. Anche da lucido.",
		],
		"chiedi_posto_piace": [
			"{luogo}? Ci sto bene, capo. Lì c'è un angolo che è mio. Nessuno lo sa.",
			"{luogo}? Eh eh. Capo, lì si sta. Lì il sole arriva per primo.",
		],
		"chiedi_posto_vado": [
			"{luogo}? Alle {ora}, capo. {impegno}. Non ridere, ho un'agenda anch'io. In testa.",
			"Ci passo alle {ora}, capo: {impegno}. Puntuale. Più o meno.",
		],
		# voci, vero o falso
		"chiedi_vero_altro": [
			"No, capo. Non {chi}. È stato {altro}. Io c'ero. Ero dietro il cassonetto.",
			"{chi}? No no. {altro}, capo. L'ho visto io. Ero lucido. Quella volta sì.",
		],
		"chiedi_vero_ammette": [
			"...Eh. Sì, capo. È vero. Che ci vuoi fare.",
			"Va bene, capo. Hai vinto. È vero. Me lo offri un caffè, adesso?",
		],
		"chiedi_vero_boh": [
			"Mai sentita, capo. E io alla fermata sento tutto. Chi te l'ha detta?",
			"Boh, capo. Questa è nuova. Nuova nuova. Me la scrivo.",
		],
		"chiedi_vero_bugia": [
			"Bugia, capo. Grossa. Chi la racconta, ha la lingua più lunga del Lungo.",
			"Falso, capo. Falso falso. Io di bugie me ne intendo, questa è fatta male.",
		],
		"chiedi_vero_da_te": [
			"Capo, me l'hai detta tu. Io te la ridico, ma è roba tua. Eh eh.",
			"Questa? L'ho sentita da te, capo. Non vale. Un euro e te ne racconto una nuova.",
		],
		"chiedi_vero_difende": [
			"{chi}? No, capo. {chi} a me ha dato il pane. Uno così non fa queste cose.",
			"Di {chi}? Capo, non ci credo e non la ripetere. Nemmeno alla fermata.",
		],
		"chiedi_vero_nega": [
			"Io? Capo, io non riesco neanche ad allacciarmi le scarpe. Figurati quella cosa.",
			"Io? Eh eh. Capo, di me dicono di tutto. Questa la metto con le altre.",
		],
		"chiedi_vero_pulce": [
			"Mai sentito... capo. Però adesso ci penso. Eh. Ci penso stanotte.",
			"No. Cioè. Capo, adesso che me lo dici, una cosa strana l'ho vista. Forse.",
		],
		"chiedi_vero_sentito": [
			"Sì, capo. Me l'ha detto {fonte}. E {fonte} di solito non sbaglia. Di solito.",
			"Questa la so, capo. {fonte}, l'altro giorno, alla fontana. Sarà vero.",
		],
		"chiedi_vero_tace": [
			"Io? Capo, io non so niente. Io sono un muro. Un muro storto.",
			"Niente, capo. Non so. Non ho visto. Non c'ero. Ero da un'altra parte.",
		],
		"chiedi_vero_visto": [
			"È vero, capo. L'ho visto io. Con questi occhi. Rossi, ma miei.",
			"Sì, capo. Ero lì. Io sono sempre lì. Nessuno mi vede, ma io vedo.",
		],
		"chiedi_vero_visto_altrove": [
			"Vero, capo. Ma non dove dicono. È stato {luogo}. Io c'ero.",
			"Sì, l'ho visto. Però {luogo}, capo. La gente sbaglia i posti. Io no, i posti li conosco per dormirci.",
		],
		"voce": [
			"Capo, una calda calda: {voce}. Me l'ha portata il vento della corriera.",
			"Ascolta, capo. {voce}. Non dire che te l'ho detto io. Tanto non ti crede nessuno, se lo dici.",
		],
		"voce_a_me": [
			"A me? {persona}? Capo, a me non fanno niente. Non ho niente da fare.",
			"Di me, {persona}? Eh. Non lo sapevo. Adesso dormo con tutti e due gli occhi aperti.",
		],
		"voce_da_te": [
			"Capo, questa me l'hai già detta tu. Te la rivendo? Mezzo euro.",
			"Eh eh. Me l'hai raccontata tu, capo. Ne so quanto prima. Cioè poco.",
		],
		"voce_falsa_su_di_me": [
			"Questa su di me? Falsa, capo. Falsa falsa. Le vere sono peggio, eh eh.",
			"Capo, chi la dice mente. Io sarò storto, ma questa non l'ho fatta.",
		],
		"voce_gia_nota": [
			"Vecchia, capo. Vecchia come il mio sacco a pelo.",
			"Questa? Capo, la sapevano anche i passeri. Prima di me, quasi.",
		],
		"voce_nuova": [
			"{persona}? Capo! Questa vale. Vale almeno un euro. Te lo do io, l'euro. Cioè, no.",
			"Ma dai, {persona}. Capo, me la segno. Sulla mano, che il quaderno non ce l'ho.",
		],
		"voce_piaccio": [
			"A me? {persona}? Capo... a me? Eh eh. Mi sistemo i capelli. Quelli che ho.",
			"{persona} pensa a me? Capo, non scherzare. Che mi viene il batticuore e non ho le medicine. Quelle giuste.",
		],
		"voce_vera_su_di_me": [
			"Capo... chi te l'ha detta? Eh. Non importa. Non ripeterla.",
			"Ah. Capo. Quella. Va bene, è vera. Adesso cambia discorso, per favore.",
		],
		# commenti
		"commento_bravata": [
			"Eh eh. Una ragazzata, capo. Io ne ho fatte di peggio a colazione.",
			"Capo, questa è roba da poco. Io una volta ho dormito nel presepe.",
		],
		"commento_buona_azione": [
			"Capo, questa è bella. Bella bella. Non succede mai. Me la ricordo.",
			"Bravo, chi l'ha fatta. Qui la gente buona si conta sulle dita. E io le dita le ho tutte.",
		],
		"commento_furto": [
			"Rubare. Eh. Capo, adesso vengono a chiedere a me. Vengono sempre da me.",
			"Una cosa sparita? Capo, preparati. Fra un'ora quello in divisa è alla mia tettoia.",
		],
		"commento_grave": [
			"Capo... no. Questa no. Questa è troppo. Anche per uno come me.",
			"Brutta, capo. Brutta brutta. Stanotte non dormo. Cioè, dormo meno.",
		],
		"commento_stramberia": [
			"Eh eh. Strano, capo. E lo dico io, che parlo col lampione.",
			"Capo, in questo paese uno strano in più non si nota. Io lo noto. Ma io sono il campione.",
		],
		"commento_violenza": [
			"Le mani addosso? Capo, no. Le botte le conosco. Non piacciono a nessuno.",
			"Brutto, capo. Uno pesta e un altro si rialza storto. Lo so io come ci si rialza.",
		],
		# commercio
		"commercio_baratto": [
			"{baratto} per {oggetto}? Capo, metti anche {resto} e ci stringiamo la mano. Lavata, prima.",
			"Eh eh. {baratto}, dici. Per {oggetto} manca {resto}, capo. Non io: il mercato.",
		],
		"commercio_basta": [
			"Lascia stare, capo. Mi fai girare la testa coi numeri. Più del solito.",
			"Basta affari, capo. Io sono un artista, non un negoziante.",
		],
		"commercio_controfferta": [
			"Facciamo {prezzo}, capo. È il prezzo da amico. Da amico povero.",
			"{prezzo}, capo. Né uno di più né uno di meno. Cioè, uno di più va bene.",
		],
		"commercio_cosa": [
			"Cosa vuoi, capo? Dimmelo chiaro. Io capisco solo le cose chiare. E gli euro.",
			"Di che parli, capo? Io ho poco. Ma quel poco lo vendo volentieri.",
		],
		"commercio_fatto": [
			"Affare fatto, capo! Stringi qua. No, l'altra mano. Questa è sporca.",
			"Fatto! Eh eh. Capo, è il primo affare della settimana. Festeggio. Con niente, ma festeggio.",
		],
		"commercio_fatto_resto": [
			"Fatto, capo. Ecco il resto: {resto}. Contalo. Io conto male apposta, ma stavolta no.",
			"Affare fatto. Tieni, {resto} di resto, capo. Vedi? Onesto. Mi viene da piangere.",
		],
		"commercio_lascia": [
			"Va bene, capo. Come vuoi. Io resto qui con la mia merce.",
			"Niente? Eh. Capo, ripassa. I prezzi della fermata cambiano col tempo.",
		],
		"commercio_mio": [
			"Capo! {oggetto} è ((mio|mia))! Me ((lo|la)) vuoi vendere a me? Questa è nuova anche per me.",
			"Eh eh. {oggetto}? L'avevo io, capo. Me ((lo|la)) rivendi? Furbo. Più furbo di me.",
		],
		"commercio_mostra": [
			"Fammi vedere, capo. Cosa c'è nel sacco? Io compro tutto quello che luccica.",
			"Tira fuori, capo. Vediamo. Io sono un intenditore di cose trovate.",
		],
		"commercio_niente": [
			"Niente, capo. Oggi la bottega è vuota. Ho solo un bottone e non lo vendo.",
			"Capo, ho finito tutto. La merce arriva con la corriera. Quando arriva.",
		],
		"commercio_no_soldi": [
			"Capo, ti mancano i soldi. E me ne intendo, di soldi che mancano.",
			"Non basta, capo. Neanche a me basta mai. Siamo in due.",
		],
		"commercio_non_compra": [
			"E che me ne faccio, capo? Lo metto sotto la lamiera? Non c'è posto.",
			"No, capo. Questa roba non la mangio e non la vendo. Allora non la compro.",
		],
		"commercio_non_vende": [
			"Questa no, capo. Questa è mia mia. Non la vendo neanche per dieci euro. Forse per undici. No, neanche.",
			"No, capo. Certe cose non si vendono. Poche, ma ci sono.",
		],
		"commercio_offesa": [
			"{offerta}? Capo! Neanche alla fermata si tratta così! {prezzo}, e ti faccio un favore.",
			"{offerta}? Eh eh. Capo, mi prendi per uno che ha fame. Ho fame, ma {prezzo}.",
		],
		"commercio_offre": [
			"Per {oggetto} ti do {prezzo}, capo. Li ho contati tre volte. Sono tutti lì.",
			"{oggetto}? Capo, {prezzo}. È tutto quello che ho nelle tasche. Le tasche di oggi.",
		],
		"commercio_posto": [
			"Capo, dove la metti? Sei pieno. Pieno come la fermata il lunedì. Cioè, vuoto. Va be', sei pieno.",
			"Non ti sta più niente addosso, capo. Fai spazio, poi torna.",
		],
		"commercio_prezzo": [
			"{oggetto}? Per te, capo, {prezzo}. Prezzo speciale, solo oggi. Anche domani.",
			"{prezzo}, capo. Per {oggetto}. Trattabile. Non troppo.",
		],
		"commercio_rifiuta": [
			"Con te no, capo. Tu mi porti sfortuna. Già ne ho.",
			"Niente affari, capo. Ti ho visto, prima. Non mi fido.",
		],
		"commercio_rubato": [
			"Capo, questa è roba di {padrone}. No. Se me la trovano, danno la colpa a me. Riportala.",
			"Eh, no, capo. È di {padrone}. La riconosco. Io non compro guai, li ho già gratis.",
		],
		"commercio_senza_soldi": [
			"Mi piacerebbe, capo. Ma ho due monete e sono per una cosa importante. Non chiedere.",
			"Soldi? Capo, io i soldi li chiedo, non li ho. È diverso.",
		],
		"commercio_vetrina": [
			"Guarda, capo. Quello che vedi. Il resto non si vede, eh eh. E non si chiede.",
			"Ecco la mia bottega, capo. Roba trovata, roba scelta. Tocca pure. Con gli occhi.",
		],
		# cortile e porta
		"cortile_basta": [
			"Capo, basta! Fuori dalla lamiera! Chiamo... chiamo... chiamo qualcuno!",
			"Ancora lì? Capo! Ti tiro il cartone!",
		],
		"cortile_chiede": [
			"Capo? Cerchi qualcosa sotto la mia tettoia? Non c'è niente. Proprio niente. Vai.",
			"Oh! Capo! Che fai lì attorno? Quella è la mia dispensa.",
		],
		"cortile_saluto": [
			"Ehi, capo! Passi da casa mia? Siediti, il sasso è comodo.",
			"Capo! Visite! Non me l'aspettavo. Non ho niente da offrirti. Ma ti offro il niente.",
		],
		"cortile_via": [
			"Su, capo. Fuori dalla tettoia. Anche i poveri hanno un dentro e un fuori.",
			"Spostati, capo. Lì sotto c'è la mia roba. Roba mia, eh.",
		],
		"porta_chiede": [
			"Chi è? Capo? Bussa sul palo, che sento meglio.",
			"Chi va là? Eh eh. Sempre volevo dirlo. Chi va là, capo?",
		],
		"porta_entra": [
			"Vieni, capo. Abbassa la testa, la lamiera è bassa.",
			"Entra, capo. Siediti dove vuoi. Cioè, sul cartone. C'è solo quello.",
		],
		"porta_ostile": [
			"Via, capo! Questa è casa mia! Brutta, ma mia!",
			"Neanche per idea, capo. Gira al largo, o mordo.",
		],
		"porta_rancore": [
			"No, capo. Dopo che {motivo}, sotto la mia lamiera non ci metti piede.",
			"Ah, sei tu. {motivo}. Te lo sei scordato? Io no. Resta fuori.",
		],
		"porta_rifiuta": [
			"Non adesso, capo. Sto riposando. Riposo molto. È faticoso.",
			"Capo, oggi la casa è chiusa. Ho appeso il cartello. Non si vede ma c'è.",
		],
		"intruso": [
			"Capo! Chi ti ha detto di entrare? Quella è la mia coperta!",
			"Ehi! Fuori dal mio cartone! Ci ho messo tre giorni a scaldarlo!",
		],
		"intruso_amico": [
			"Oh, capo. Sei tu. Siediti. Fai come a casa tua. Cioè, a casa mia, che è peggio.",
			"Capo! Mi hai spaventato. Vieni, vieni. C'è posto. Poco, ma c'è.",
		],
		# denunce, furti, roba
		"denuncia": [
			"{chi}! Capo! Stai attento a quello lì: è {etichetta}. {fatto}. Lo dico io che di gente strana me ne intendo.",
			"{chi}, senti, senti. Il forestiero è {etichetta}. {fatto}. Io l'ho visto, eh. Io vedo tutto.",
		],
		"denuncia_crede": [
			"Davvero? Lo sapevo, capo. Aveva lo sguardo. Lo sguardo che ho io.",
			"Ma pensa. E mi ha anche dato l'euro, una volta. Allora era per comprarmi.",
		],
		"denuncia_dubbio": [
			"Boh, capo. A me non sembra. Ma io sbaglio spesso. Ci guardo.",
			"Mah. Sarà. Tengo gli occhi aperti. Tutti e due, stavolta.",
		],
		"denuncia_non_crede": [
			"Ma no, {chi}. Quello? Capo, quello mi ha dato da mangiare. Non è il tipo.",
			"{chi}, capo, sbagli persona. Io lo so com'è quando dicono cose su uno. Lo so bene.",
		],
		"furto_altrui_avvertimento": [
			"Capo, metti giù. È roba di {padrone}. Se no lo dicono a me, e io ho già il mio.",
			"Ehi, capo! Ho visto! Riporta tutto a {padrone}, prima che arrivi quello in divisa.",
		],
		"furto_altrui_ostile": [
			"Al ladro! Al ladro! Ha rubato a {padrone}! E non sono stato io, eh! Lui!",
			"Capo, ti ho visto! Hai rubato a {padrone}! Gente! Gente! Stavolta non è Bill!",
		],
		"furto_altrui_sospetto": [
			"Capo... quella non è tua. Io certe mani le riconosco. Sono le mie, da giovane.",
			"Eh eh. Capo, ho visto cosa hai messo in tasca. Io le tasche degli altri le guardo per mestiere.",
		],
		"roba_posa": [
			"Capo, {oggetto} è di {padrone}. Mettilo giù piano. Lo dico per te.",
			"Ehi, capo! {oggetto} lì, dov'era. Non è roba tua. Non è neanche roba mia.",
		],
		"roba_posa_mia": [
			"Capo! {oggetto}! Giù! È una delle mie cinque cose!",
			"Ehi! Quell((o|a)) è ((mio|mia))! {oggetto} mettil((o|a)) giù, capo!",
		],
		"roba_riporta": [
			"Capo, dove porti {oggetto}? È di {padrone}. Torna indietro. Te lo dico da collega.",
			"Ehi! {oggetto} è di {padrone}, capo! Riportalo! Se no vengono da me a chiedere.",
		],
		"roba_riporta_mia": [
			"Capo! Dove vai con {oggetto}? È ((mio|mia))! Torna qui!",
			"Ehi ehi ehi! {oggetto}! Capo, riportal((o|a)) sotto la tettoia! Subito!",
		],
		"roba_tornata": [
			"Ecco, capo. A posto. Respiro meglio.",
			"Bravo, capo. Così dormiamo tutti. Io soprattutto.",
		],
		# eventi del paese
		"evento_castagnata": [
			"Capo, stasera castagne all'osteria! Castagne e vino nuovo! Ci vado. Le bucce le mangio io.",
			"Stasera la castagnata, capo! Tutto il paese! Dove c'è tanta gente cadono le castagne per terra. E le monete.",
		],
		"evento_giro": [
			"Capo, stasera offro io! Offro la compagnia! Il vino lo paga qualcun altro, eh eh.",
			"Un giro per tutti, capo! Cioè, per tutti quelli che pagano da soli. Io offro il brindisi.",
		],
		"evento_lite": [
			"{chi}! Capo! Te lo dico qui, davanti alla fontana! Che sentano tutti!",
			"{chi}! Basta! Capo, stavolta non sto zitto! Neanche per un euro!",
		],
		"evento_pace": [
			"Dai, capo. {chi} non è cattivo. È storto come me. Lasciala andare.",
			"Su, capo. {chi} ha la testa dura ma il cuore no. Pace, dai. Pace pace.",
		],
		"intento_chiama": [
			"Capo! Capo! Fermo! Una cosa. Piccola. Vieni.",
			"Ehi, capo, aspetta! Non scappare! Non ti chiedo l'euro. Prima.",
		],
		"intento_chiede": [
			"Capo, se trovi {oggetto}, pensa a me. Bill. Quello sotto la lamiera.",
			"Senti, capo. {oggetto}. Se ti capita in mano, a me serve. Serve serve. Non per me, eh. Per una cosa.",
		],
		"intento_corte": [
			"Capo... stasera alle {ora} sono vicino all'osteria. Fuori. Se passi, io ci sono. Ecco. L'ho detto. Eh eh.",
			"Senti, capo. Alle {ora}, all'osteria. Tu e io. Io mi lavo la faccia, giuro.",
		],
		"intento_gioca": [
			"Capo, dopo facciamo una partita? A morra. In piazza. Io baro, ti avviso.",
			"Ehi, capo. Dopo in piazza giochiamo a tappi? Ho tre tappi. Uno è fortunato.",
		],
		"intento_grazie": [
			"Capo, aspetta. Grazie. {motivo}. Non lo dico mai, grazie. Mi viene strano.",
			"Ehi, capo. Mi ricordo che {motivo}. Grazie. Un euro te lo dovrei dare io. Non ce l'ho, ma il pensiero sì.",
		],
		"intento_invito": [
			"Capo, alle {ora} all'osteria? Beviamo. Paghi tu, io parlo. È un buon affare.",
			"Stasera alle {ora}, capo. Osteria. Un bicchiere. Mezzo. Il fondo.",
		],
		"intento_maldicenza": [
			"Capo, una cosa. {chi}. Si dice che {voce}. Io non dico niente. Io riferisco.",
			"Attento a {chi}, capo. {voce}. Alla fermata si sente tutto. Anche quello che non si dovrebbe.",
		],
		"intento_pace": [
			"Capo... senti. Quella cosa tra noi. Buttiamola. Io butto tutto, è il mio mestiere.",
			"Dai, capo. Facciamo pace. Non ho abbastanza amici per tenermi i nemici.",
		],
		"intento_ritrovo": [
			"Capo, stasera c'è la {cosa}, verso le {ora}. Vieni? Io ci sono. Ai bordi, ma ci sono.",
			"Lo sai, capo? La {cosa}, alle {ora}. Tutto il paese. Anche io. Mi metto in fondo.",
		],
		"intento_sfuriata": [
			"Capo! Tu! {motivo}! Pensavi che me lo fossi scordato? Ho la testa bucata, ma non lì!",
			"Eccoti, capo. {motivo}. Ce l'ho qui. Qui sullo stomaco. Con la fame.",
		],
		"intento_sospetto": [
			"Capo, è sparita {cosa}. E chi gira di qui? Tu. E io. E io lo so che non sono stato io. Stavolta.",
			"Da quando non c'è più {cosa}, capo, ti guardo. Ti guardo come guardano me.",
		],
		"invito_no": [
			"Vabbè, capo. Un'altra volta. Io ci sono sempre. È il mio pregio.",
			"Niente? Eh. Capo, allora brindo col lampione.",
		],
		"invito_si": [
			"Sì, capo! Ci sono! Mi pettino! Con le dita, ma mi pettino!",
			"Grande, capo! Ti aspetto fuori, che dentro Gigi mi guarda. Poi entriamo insieme.",
		],
		"promessa_no": [
			"Va bene, capo. Mi arrangio. Mi arrangio da vent'anni.",
			"Niente? Eh. Pazienza, capo. Mi abituo. Sono abituato.",
		],
		"promessa_si": [
			"Davvero, capo? Ci conto. Ci conto ci conto. Non ci conta mai nessuno, su di me. Io su di te sì.",
			"Grazie, capo. Me lo segno qui, sul polso. Capo uguale promessa.",
		],
		# favori e obiettivi
		"favore_fallito": [
			"Capo... quella cosa. Non ce l'ho fatta. Mi sono perso per strada. Mi perdo spesso.",
			"Scusa, capo. Ci ho provato. Poi è passata la corriera e mi sono distratto.",
		],
		"favore_no": [
			"Un favore? A te? Capo, ci conosciamo da poco. Prima mi dai l'euro, poi vediamo.",
			"No, capo. Non ti conosco abbastanza. Io i favori li faccio agli amici. Ne ho due.",
		],
		"favore_perso": [
			"Capo, ce l'avevo. Davvero. Poi è sparito. Qui spariscono le cose. Anche le mie.",
			"L'avevo messo da parte, capo. Sotto il cartone. Il cartone c'è. Il resto no.",
		],
		"favore_pieno": [
			"Capo, è pronto. Ma sei pieno come un uovo. Fai spazio e torna.",
			"Ecco, capo. Cioè, non ecco. Non ci sta. Liberati le tasche e ripassa.",
		],
		"favore_pronto": [
			"Tieni, capo. Come promesso. Bill mantiene. Quasi sempre.",
			"Ecco qua, capo. Fatto. Non chiedere come. Eh eh.",
		],
		"favore_rancore": [
			"Un favore? Capo, mi ricordo che {motivo}. E adesso vieni a chiedere?",
			"Eh eh. No, capo. {motivo}. I favori si fanno a chi non fa così.",
		],
		"favore_si": [
			"Va bene, capo. Lo faccio. Dammi qualche giorno. I miei giorni sono lunghi.",
			"Sì, capo. Ci penso io. Tu dimentica. Io me lo ricordo. Forse.",
		],
		"favore_troppo": [
			"Capo, adesso ho troppe cose. Due. Per me sono troppe. Più avanti.",
			"Non adesso, capo. Ho la testa piena. Torna quando si svuota.",
		],
		"obiettivo": [
			"Capo, ho un progetto: {obiettivo}. Adesso tocca a questo: {passo}. Non ridere.",
			"Sto dietro a una cosa, capo. {obiettivo}. Per adesso: {passo}. Piano piano.",
		],
		"obiettivo_aiuto": [
			"Capo! Proprio quello! Grazie grazie. Me lo ricordo. Ho la testa bucata ma questo resta.",
			"Eh eh. Capo, mi hai salvato. Non lo dico a nessuno, se no mi chiedono anche a me.",
		],
		"obiettivo_aiuto_pagato": [
			"Proprio quello, capo! Tieni, {soldi}. Sì, io che pago. Segnatelo, non ricapita.",
			"Grazie, capo. Ecco {soldi}. Il lavoro si paga. Anche alla fermata.",
		],
		"obiettivo_aiuto_pieno": [
			"Grazie, capo. Ma non ho posto. Sotto la lamiera ci sto appena io.",
			"Capo, troppo gentile. Ma dove lo metto? Tienilo tu, che hai una casa.",
		],
		"obiettivo_bloccato": [
			"Vorrei {obiettivo}, capo. Ma mi manca {oggetto}. E senza, niente. Come senza euro.",
			"Capo, sono fermo. {obiettivo}, sì. Ma serve {oggetto}. Se lo trovi, pensa a Bill.",
		],
		"obiettivo_fallito": [
			"Volevo {obiettivo}, capo. Niente. Come sempre. Non fa niente. Fa niente.",
			"{obiettivo}. Eh. Capo, non è andata. Ci riprovo un'altra vita.",
		],
		"obiettivo_manca": [
			"Capo, sto lavorando a {obiettivo}. Prima però mi serve {oggetto}. Tu ne hai?",
			"Ho una cosa in testa, capo: {obiettivo}. Mi manca {oggetto}. Lo cerco. Cerco sempre.",
		],
		"scopo_vita": [
			"Vuoi saperlo, capo? {scopo}. Ecco. Adesso lo sai. Non dirlo al sindaco.",
			"Capo... {scopo}. Lo penso tutte le notti. Ridi pure. No, non ridere.",
		],
		"scopo_vita_no": [
			"Lo scopo? Capo, arrivare a domani. Domani poi ci penso.",
			"Che domanda, capo. Un euro, poi un altro. Poi vediamo.",
		],
		# nomi
		"nome_affari": [
			"Ah, segreto? Va bene, capo. Anch'io ne ho uno. Siamo pari.",
			"Non me lo dici? Eh eh. Capo, mi tengo i dubbi. Ne ho una collezione.",
		],
		"nome_ancora_altro": [
			"{tuo_nome}? Un altro? Capo, ne hai più tu di nomi che io di monete.",
			"Ancora un nome? {tuo_nome}? Capo, mi confondi. Mi confondo già da solo.",
		],
		"nome_cambiato": [
			"Capo, ieri eri un altro. Oggi {tuo_nome}. Va bene. Io cambio occhio, tu cambi nome.",
			"Eh. Mi avevi detto una balla, capo. Bravo. Io ci casco sempre.",
		],
		"nome_confermato": [
			"Ah. Allora ha sentito male qualcun altro, capo. Succede. A me succede sempre.",
			"Va bene, capo. Qualcuno ha capito storto. Non io, per una volta.",
		],
		"nome_confermato_no": [
			"Sì sì, capo. E io sono il sindaco. Eh eh. Cioè, no. Lascia stare.",
			"Certo, capo. E io dormo in un letto con le lenzuola.",
		],
		"nome_diverso_subito": [
			"{tuo_nome}? Strano, capo. Alla fontana dicevano {sentito}. La fontana non mente. Quasi.",
			"Aspetta. {tuo_nome}? Io sapevo {sentito}. Capo, deciditi.",
		],
		"nome_dubbio": [
			"Capo, a me hai detto {tuo_nome}. Gli altri dicono {sentito}. Io ho la testa bucata, ma due nomi sono troppi. Allora?",
			"Fammi capire, capo. {tuo_nome} con me, {sentito} con gli altri. Come ti chiami davvero?",
		],
		"nome_gia_preso": [
			"{tuo_nome}? Capo, c'è già uno che si chiama così. Uno basta. Dimmi quello vero.",
			"Eh eh. {tuo_nome} è già preso, capo. Come il posto buono alla fermata. Un altro.",
		],
		"nome_non_capito": [
			"Come? Capo, ripeti. Ho le orecchie piene di vento.",
			"Eh? Il nome, capo. Più forte. Più lento.",
		],
		"nome_ricevuto": [
			"{tuo_nome}. Bello, capo. Te lo invidio un po'.",
			"{tuo_nome}, eh? Me lo ricordo. Lo scrivo sul muro della fermata. Con l'unghia.",
		],
		"nome_ricevuto_sentito": [
			"Allora sei proprio {tuo_nome}. Capo, la fermata non sbaglia mai.",
			"{tuo_nome}. Sì. Lo sapevo, capo. Te l'ho detto: so tutto prima.",
		],
		"nome_rifiuto": [
			"Niente nome, capo? Va bene. Per me sei capo e basta. È un bel nome, capo.",
			"Non lo dici? Bravo. Capo, i nomi qui diventano voci. Le voci diventano guai.",
		],
		"nome_soprannome_no": [
			"Un soprannome. Eh eh. Capo, come Bill. Ma il mio almeno è vero. Cioè.",
			"Soprannome, sì. Capo, non ci credo. Ma faccio finta, che è più comodo.",
		],
		"nome_soprannome_si": [
			"Ah, un soprannome. Capo, ti capisco. Io ne uso uno da anni.",
			"Va bene, capo. Un soprannome è meglio. Il nome vero pesa.",
		],
		"nome_volgare": [
			"Eh eh eh! Capo! Questo è bello! Ma il nome vero? Quello da carta d'identità.",
			"Spiritoso, capo. Questa la dico alla fermata. Ma adesso il nome. Quello vero.",
		],
		"presentazione": [
			"Io? Bill, capo. Quello della fermata. Tutti mi conoscono. Nessuno mi saluta.",
		],
		"presentazione_no": [
			"Chi sono io? Capo, nessuno. Proprio nessuno. Va bene così.",
			"Non ti riguarda, capo. Io sono quello sotto la lamiera. Basta e avanza.",
		],
		# flirt e legami
		"flirt_arrossisce": [
			"Capo... no. Cioè. Ma cosa dici. Così, davanti alla fontana. Eh eh.",
			"Io? Capo, ma... non si dicono, certe cose. A me poi. Mi gratto. Vedi che mi gratto?",
		],
		"flirt_basta": [
			"Capo, adesso basta. Mi viene caldo. E io il caldo non lo so gestire.",
			"Ok, capo. Stop. Ne riparliamo quando ti passa. A me passa sempre.",
		],
		"flirt_gelo": [
			"No, capo. Io ho già troppi problemi. Tu saresti il più grosso.",
			"Lascia perdere, capo. Con me queste cose non attaccano. Ho la pelle di cartone.",
		],
		"flirt_gradito": [
			"Capo... era da tanto. Da tantissimo. Dillo ancora. Piano.",
			"Eh eh. Capo, mi fai sentire un signore. Un signore senza casa, ma un signore.",
		],
		"flirt_imbarazzo": [
			"Eh... grazie, capo. Credo. Parliamo della corriera, va'.",
			"Capo, io... ehm. Non so dove mettere le mani. Le metto in tasca. Vuote.",
		],
		"flirt_impegnato": [
			"Capo, io sto con {chi}. Sì, io. Con qualcuno. Quindi niente. Dillo a un altro.",
			"Eh eh. No, capo. C'è {chi}. Se lo sa, mi toglie anche il cartone.",
		],
		"flirt_ricambia": [
			"Lo sai, capo? Ci pensavo anch'io. Davvero. Una sera passa dalla fermata. Ti tengo il posto.",
			"Capo... anch'io. Eh eh. Vieni una di queste sere. Ti faccio vedere le stelle. Da sotto la lamiera ne vedi due.",
		],
		"flirt_ride": [
			"Ahah! Capo! Ma ti sei visto? Ma mi sono visto? Ahah!",
			"Eh eh eh! Capo, me lo dici a me? Mi fai ridere. Non ridevo da martedì.",
		],
		"flirt_troppo": [
			"Capo, piano. Una volta va bene. Due mi spavento. Tre scappo.",
			"Basta, capo. Esageri. Neanche io esagero così. Cioè, sì. Ma con altre cose.",
		],
		"mondo_legame_coppia": [
			"Capo, lo sai che io e {chi}... eh eh. Sì. Lo sa tutto il paese. Il paese ride. Io pure.",
			"Io e {chi}, capo. Ci vediamo. Da non crederci, eh? Neanche io ci credo.",
		],
		"mondo_legame_cotta": [
			"Capo, non dirlo. {chi}... quando passa mi si spegne la testa. Più del solito.",
			"Shh, capo. {chi}. Mi piace. Ma io guardo da lontano. Sono uno da lontano.",
		],
		# mondo
		"lamentela:bagno": ["Capo, mi scappa. Dove vado? Ovunque vada mi fanno la multa."],
		"lamentela:divertimento": ["Capo, mi annoio. Ho contato le nuvole, i lampioni e le tegole. Dammi un'altra cosa da contare."],
		"lamentela:energia": ["Capo, sono stanco. Stanco stanco. Dormo in piedi. L'ho già fatto."],
		"lamentela:igiene": ["Capo, alla fontana l'acqua è gelata. Mi lavo a pezzi. Un pezzo al giorno."],
		"lamentela:scopo": ["Capo, a cosa servo? Cioè. A cosa servo oggi? Domani magari servo."],
		"lamentela:sete": ["Ho sete, capo. Una sete che neanche la fontana. Ci vuole una cosa più forte. No, scherzo. Acqua."],
		"lamentela:socialita": ["Capo, oggi non mi ha detto niente nessuno. Neanche vattene. Mi manca anche quello."],
		"mondo_agitato": [
			"Capo, piano, piano. Mi fai venire l'ansia. A me che ce l'ho già di serie.",
			"Capo, fermati un attimo. Così ti si consumano le scarpe. Lo so io, che ne ho un paio.",
		],
		"mondo_arma_addosso": [
			"Capo, hai {arma}. Qui non si usa, eh. Qui al massimo ci si tira i sassi.",
			"Oh. {arma}. Capo, io sono disarmato. Guarda, ho un bottone.",
		],
		"mondo_arma_casa": [
			"Capo! Con {arma} sotto la mia lamiera? Fuori! È casa mia, anche se è una tettoia!",
			"Via, capo. Casa mia, {arma} no. Il cartone si buca.",
		],
		"mondo_arma_freddo": [
			"{arma}, capo? Tienil((o|a)) bass((o|a)). Io non scappo, sono troppo stanco.",
			"Capo, metti giù {arma}. Non fa paura. Fa solo rumore. Il rumore mi dà fastidio.",
		],
		"mondo_arma_paura": [
			"Capo, capo! Metti via {arma}! Non parlo! Non parlo finché ce l'hai!",
			"No no! {arma} giù, capo! Io sono innocente! Più o meno! Ma innocente!",
		],
		"mondo_attrezzo": [
			"{arma}, capo? Vai a lavorare? Bravo. Io ti guardo e ti faccio il tifo.",
			"Con {arma} in mano sembri uno serio, capo. Io non sembro mai serio.",
		],
		"mondo_brillo": [
			"Capo, sei passato dall'osteria. Si sente. Mi hai portato il resto? Eh eh.",
			"Capo, hai le guance rosse. Il vino ti vuole bene. Anche a me, ma non mi viene a trovare.",
		],
		"mondo_complice": [
			"Capo... anche tu? Eh eh. Ognuno ha le sue medicine. Le mie le ho finite.",
			"Ti vedo, capo. Gli occhi. Siamo della stessa parrocchia. Non quella del prete.",
		],
		"mondo_evento": [
			"Capo, capo! Hai sentito? {voce}. Alla fermata non si parla d'altro. Io parlo con me.",
			"Lo sai, capo? {voce}. Me l'ha detto uno che passava. Io lo ripeto a chi passa.",
		],
		"mondo_fatto": [
			"Capo, che odore. E quegli occhi. Hai fumato roba buona. Cioè, cattiva. Cioè, ci siamo capiti.",
			"Eh eh. Capo, ti ridono gli occhi. Da soli. Lo conosco quel sorriso.",
		],
		"mondo_ferito": [
			"Capo, perdi sangue! Siediti. Il dottore è là. Va' dal dottore. Io ti accompagno. Piano.",
			"Capo, sei tutto ammaccato. Chi è stato? Dimmelo che... no, non faccio niente. Ma lo so.",
		],
		"mondo_impegno": [
			"Alle {ora}, capo, ho una cosa: {impegno}. Sembra strano, ma ho degli orari.",
			"Capo, poco tempo. Alle {ora}: {impegno}. Non posso mancare. Mi aspettano. Forse.",
		],
		"mondo_impegno_ora": [
			"Capo, mi becchi nel mezzo. {impegno}. Dopo, eh.",
			"Proprio adesso, capo? Sto per {impegno}. Cioè, sto. Dopo.",
		],
		"mondo_impegno_ritardo": [
			"Capo, sono in ritardo: {impegno}. Il tempo mi scappa. Come tutto.",
			"Dovrei essere già via, capo: {impegno}. Eh eh. Ritardo è il mio secondo nome.",
		],
		"mondo_lungo_avviso": [
			"Capo, nel bosco di notte no. Quello lungo ti chiama. Con la voce della tua gente. Io la mia non la sento da anni, quindi lo riconosco subito.",
			"Senti, capo. Di notte, nel bosco. Uno alto, che non ha la faccia giusta. Non andarci. Io non ci vado. Cioè, solo fino al sasso.",
		],
		"mondo_lungo_visto": [
			"Capo, hai il bianco negli occhi. L'hai visto. Quello lungo. Non tornarci, eh. Io al sasso mi fermo.",
			"Capo. Quella faccia. Anche tu, stanotte. Allora non sono la roba e non sono matto. Peggio.",
		],
		"mondo_malato": [
			"Capo, sei verde. Verde verde. Cos'hai mangiato? Funghi? Dal bosco non si mangia tutto. Lo so io.",
			"Capo, hai la faccia di uno che ha mangiato male. Io me ne intendo. Mangio male tutti i giorni.",
		],
		"mondo_nebbia": [
			"Nebbia, capo. Il campanile è sparito. Anche io. Mi trovi a orecchio.",
			"Che nebbia. Capo, oggi posso stare ovunque. Nessuno mi caccia se non mi vede.",
		],
		"mondo_niente": [
			"Capo, niente. Oggi il paese ha la bocca chiusa. Anche la fontana sussurra.",
			"Zero, capo. È passato un gatto. Basta. È la notizia del giorno.",
		],
		"mondo_notte": [
			"Capo, a quest'ora? La gente per bene dorme. Restiamo noi. Eh eh.",
			"Di notte in giro, capo? Attento. Di notte passano cose che di giorno non ci sono.",
		],
		"mondo_pipi": [
			"Capo! Davanti a tutti! Attento che quello in divisa fa la multa. A me l'ha fatta sei volte.",
			"Eh eh. Capo, benvenuto nel club. Ma lì no, che passa la Pina.",
		],
		"mondo_ricordo_bene": [
			"E capo, io me lo ricordo che {motivo}. Me lo ricordo bene. Tengo poco, ma questo sì.",
			"Capo, {motivo}. Non me lo scordo. Ce l'ho nel sacchetto delle cose buone. È piccolo, il sacchetto.",
		],
		"mondo_ricordo_male": [
			"E capo, non credere che mi sia scordato: {motivo}. Io me le segno, certe cose.",
			"Capo. {motivo}. Te lo ricordi? Io sì. Io sì sì.",
		],
		"mondo_sereno": [
			"Sole, capo! Oggi asciugo il sacco a pelo. Festa grande.",
			"Bella giornata, capo. Mi scaldo come le lucertole. Le lucertole non pagano l'affitto.",
		],
		"mondo_strafatto": [
			"Capo... no. Così no. Siediti, respira. Poi vai dal dottore. Te lo dice uno che ci è passato.",
			"Capo, guardami. Guardami. Piano. In questo stato non si parla. Si sta seduti e si aspetta.",
		],
		"mondo_ubriaco": [
			"Capo, stai in piedi per miracolo. Il prete dice che i miracoli esistono. Eccone uno.",
			"Capo, vai a dormire. Te lo dice uno che dorme dove capita. Tu hai un letto, usalo.",
		],
		"mondo_velato": [
			"Grigio, capo. Cambia il tempo. Lo sento nelle ginocchia. Ho le ginocchia di un vecchio.",
			"Cielo coperto, capo. Stanotte forse piove. Sposto il cartone.",
		],
		"mondo_ricordo_bene@amico": ["Capo, me lo ricordo sempre che {motivo}. Sei uno dei pochi. Dei pochissimi."],
		# risse, fatti gravi, morti
		"grave_aggressivo": [
			"Tu! Capo, stai lontano! Ho un coccio di bottiglia e non ho paura di niente!",
			"Via di qui! Assassino! Capo, alla fermata non ti voglio! Neanche vicino!",
		],
		"grave_fuga": [
			"Aiuto! È lui! Scappo! Scappo, capo! Guarda come scappo!",
			"Via via via! Gente! È quello! Non sono stato io, è lui!",
		],
		"grave_terrore": [
			"N-no, capo... non mi fare niente. Ho una cosa da fare. Una cosa importante. Lasciami.",
			"Io... non ho visto niente. Niente, capo. Io non vedo mai niente. Lasciami stare.",
		],
		"rissa_a_terra": [
			"Uff... capo... per terra ci sto già... non serviva...",
			"Ahi... la faccia... capo... era l'unica...",
		],
		"rissa_attacca": [
			"Allora te le do io, capo! Te le do tutte!",
			"Basta! Capo, adesso prendi! Ho le mani magre ma dure!",
		],
		"rissa_avverte": [
			"Ehi! Giù le mani, capo! Urlo! Urlo forte!",
			"Capo, stai indietro. Indietro! Io sono pieno di pulci. Ti salto addosso.",
		],
		"rissa_difende": [
			"Lascialo, vigliacco! Capo, prenditela con me! Io sono abituato!",
			"Ehi! Basta! Lascialo stare, capo! Che a me nessuno mi ha mai difeso, ma io sì!",
		],
		"rissa_fuga": [
			"Aiuto! Aiuto! Capo, mi ammazza! Gente!",
			"No no no! Scappo, capo! Scappo dalla parte della fermata! Lì mi conoscono!",
		],
		"rissa_ostile": [
			"Fuori, capo! Fuori dalla mia strada! La strada è mia!",
			"Vattene, delinquente! E lo dico io, capo! Lo dico io!",
		],
		"morto_corre": [
			"Aiuto! Un morto! {morto}! Capo, chiama qualcuno! Io no, a me non credono!",
			"Oddio, oddio! {morto}! Gente! Correte! Non sono stato io!",
		],
		"morto_denuncia": [
			"{chi}! Corri, corri! {morto} è per terra! Non respira! Non sono stato io, eh!",
			"{chi}! Capo! Presto! {morto}, là! Fermo! Non respira più!",
		],
		"morto_denuncia_colpevole": [
			"{chi}! Hanno ammazzato {morto}! È stato {colpevole}! L'ho visto io! Io vedo tutto!",
			"{chi}, presto! {morto} è morto! {colpevole}, è stato {colpevole}! Lo giuro su quello che ho!",
		],
		"morto_saputo": [
			"{morto}? Capo... no. Ieri mi ha guardato. Oggi non guarda più.",
			"Cosa? {morto}? Capo, non è possibile. Sono io quello che doveva finire per terra.",
		],
		"morto_trovato": [
			"No... no no no. Capo, svegliati. Svegliati, dai.",
			"Oddio... è freddo. Più freddo di me la notte. No...",
		],
		"soccorso_corre": [
			"Tieni duro! Capo, arrivo! Arrivo arrivo!",
			"Aspetta! Non morire! Capo, arrivo! Non sono veloce ma arrivo!",
		],
		"soccorso_fatto": [
			"Respira, capo. Così. Bravo. Io ci sono. Il cartone è qui sotto.",
			"Ecco... piano. Non muoverti. Capo, guarda me. Guarda me e respira.",
		],
		# sostanze
		"offerta_indignato": [
			"Questa roba? Capo, no. Mi offendi. Anche io ho un limite. È lontano, ma c'è.",
			"Ma chi ti credi che sia, capo? Tienila tu, questa. E stammi lontano.",
		],
		"offerta_no": [
			"No, capo. Oggi no. Oggi sono pulito. Da stamattina. Contano anche le mattine.",
			"Grazie, capo. No. Ho promesso a una persona. Non ti dico chi.",
		],
		"offerta_si": [
			"Non dico mai di no, capo. È il mio problema. Eh eh.",
			"Va bene, capo. Un goccio. Mezzo goccio. Il goccio intero dopo.",
		],
		"sbronza_canto": [
			"♪ Quel mazzolin di fiori... che vien dalla fermata... ♪ Eh eh. Capo, l'ho cambiata.",
			"Un brindisi! Al sindaco! Al mio... al sindaco! Al sindaco di tutti! Eh eh!",
			"♪ La corriera la va, la va... e io rimango qua... ♪",
		],
		"strafatto_sproloquio": [
			"Capo, i lampioni oggi sono sette. Sette! Uno è nuovo. O è una persona. Ferma. Lunga.",
			"Shh. Senti? Il talco. La montagna respira talco. Io lo sento nel naso. Cioè, no.",
			"Ho un piano, capo. Un piano grandissimo. Con una lattina. Poi ti dico. Domani. Forse domani.",
		],
		"ingombrante": [
			"Quello in tasca? Capo, eh eh. Neanche io ci sto, in tasca. Tienilo premuto e trascinalo.",
			"Troppo grosso per le tasche, capo. Le tasche sono piccole. Anche le mie. Vuote, ma piccole.",
		],
		"troppo_pesante": [
			"Capo, quello non si alza. Neanche con due euro di forza.",
			"Troppo pesante, capo. Lascialo lì. Io lascio sempre tutto lì.",
		],
		# sfide
		"sfida_al_padrone": [
			"Va bene, capo. Chiedo a {padrone}. Passa sempre di qui. Tutti passano di qui.",
			"Non me lo dici? Allora lo chiedo a {padrone}, capo. Io ho tempo. Tantissimo.",
		],
		"sfida_chiede": [
			"Capo, aspetta. {oggetto}. È di {padrone}. Come mai ce l'hai tu? Chiedo per curiosità. Molta.",
			"Eh eh. {oggetto}, capo. Di {padrone}. E adesso è tuo? Racconta.",
		],
		"sfida_chiede_mio": [
			"Capo, {oggetto}. È ((mio|mia)). Lo riconosco. Ha il mio odore.",
			"Fermo, capo! {oggetto} è roba mia! Come mai ce l'hai tu?",
		],
		"sfida_colto_casa": [
			"In casa di {padrone}, dici? Eh eh. Capo, e tu cosa facevi in casa di {padrone}?",
			"Casa di {padrone}? Capo, quindi c'eri. Dentro. Io non ci entro neanche quando piove.",
		],
		"sfida_colto_cero": [
			"{luogo}? Capo, c'ero anch'io, {luogo}. Io ci sono sempre. Per terra non c'era niente. Guardo sempre per terra.",
			"Capo, {luogo} l'ho rastrellato io stamattina. Se c'era qualcosa per terra ce l'avrei io.",
		],
		"sfida_colto_contraddice": [
			"Aspetta, capo. Prima hai detto un'altra cosa. Anche io dico cose diverse, ma io sono fatto.",
			"Eh eh. Capo, prima era un'altra storia. Mettiti d'accordo con te stesso. Io ci provo da anni.",
		],
		"sfida_colto_io": [
			"Io? Io non ti ho dato niente, capo. Io non do niente a nessuno. Non ho niente.",
			"Da me? Capo, io non regalo. Io chiedo. È diverso. Non ci sei cascato?",
		],
		"sfida_colto_versione": [
			"Strano, capo. A {chi} hai raccontato un'altra cosa. Alla fermata le storie si incontrano.",
			"Eh eh. Capo, {chi} mi ha detto un'altra versione. La tua. Diversa.",
		],
		"sfida_crede": [
			"Ah, ok, capo. Allora niente. Io credo. È più facile.",
			"Va bene, capo. Ci credo. Oggi ci credo. Domani vediamo.",
		],
		"sfida_crede_mio": [
			"Trovat((o|a)), dici. Può essere, capo. Ma è ((mio|mia)). Me ((lo|la)) ridai?",
			"Va bene, capo, l'hai trovat((o|a)). Ma era ((mio|mia)). Ridammel((o|a)), che ho poca roba.",
		],
		"sfida_dico_dato": [
			"Me l'ha dat((o|a)) {padrone}. Capo, sì. A me. Pure io ricevo regali, ogni tanto.",
			"Regalo di {padrone}. Giuro. Chiediglielo. Ma piano, che si vergogna.",
		],
		"sfida_dico_mio": [
			"È ((mio|mia)), capo. Da sempre. Da prima della lamiera.",
			"Mi((o|a)). Mi((o|a)) mi((o|a)). Ce l'ho da anni. L'unica cosa che ho da anni.",
		],
		"sfida_dico_rendo": [
			"Hai ragione, capo. Tieni. Non lo volevo neanche. Cioè, un po' sì.",
			"Va bene, va bene. Tieni. Capo, vedi? Onesto. Segnalo.",
		],
		"sfida_dico_rifiuto": [
			"Affari miei, capo. Io non chiedo dei tuoi.",
			"Non te lo dico. Capo, la fermata ha i suoi segreti.",
		],
		"sfida_dico_trovato": [
			"L'ho trovat((o|a)) per terra, capo. Io guardo sempre per terra. È il mio lavoro.",
			"Era lì. Per terra. Capo, quello che sta per terra è di chi lo trova. È la regola della fermata.",
		],
		"sfida_indaga": [
			"Ah sì? Capo, dove? Quando? Io i posti li so tutti. Dimmi il posto.",
			"Per terra dove, capo? A che ora? Io a quell'ora c'ero ovunque.",
		],
		"sfida_insiste": [
			"Capo, non ho capito. Te l'ho chiesto con le buone. Dove l'hai pres((o|a))?",
			"Dai, capo. Dimmi dove. Io non lo dico a nessuno. Lo dico solo al lampione.",
		],
		"sfida_lascia": [
			"Va bene, capo. Niente. Non ho chiesto niente. Non ero neanche qui.",
			"Lascia stare, capo. Io dimentico. Dimentico tanto, è il mio dono.",
		],
		"sfida_minaccia": [
			"Mi prendi in giro, capo? È roba mia! Vai via, e non è finita. Io ho tempo. Tanto tempo.",
			"Capo, non ci provare. È mia. Via di qui, che lo racconto a tutta la fermata.",
		],
		"sfida_non_capisce": [
			"Eh? Capo, chiaro. Dimmelo chiaro. Dove l'hai pres((o|a))?",
			"Non ho capito, capo. Sono lento. Rispiega. Dove, l'hai pres((o|a))?",
		],
		"sfida_non_ci_credo_su": [
			"{chi}? No, capo. {chi} una cosa così non la fa. Lo conosco. Mi conosce.",
			"Eh eh. {chi}? Capo, inventane un'altra. {chi} non c'entra.",
		],
		"sfida_non_crede": [
			"Sarà, capo. Sarà sarà. Io intanto ti guardo.",
			"Mah. Capo, questa non me la bevo. E io mi bevo quasi tutto.",
		],
		"sfida_restituito": [
			"Ecco, capo. A posto. Visto? Non era difficile.",
			"Bravo capo. Così mi piaci. Così dormo.",
		],
		"sfida_riporti": [
			"Bravo, capo. Riportal((o|a)) a {padrone}. Ti starà cercando. Io so cosa vuol dire cercare.",
			"Riporta tutto a {padrone}, capo. Poi passa che ti stringo la mano. Lavata.",
		],
		"sfida_vago": [
			"Non sai dove, non sai quando. Eh eh. Capo, è la mia risposta. Me la stai copiando.",
			"Comodo, capo. Non ricordi niente. Io almeno ho la scusa della roba.",
		],
		# spiegarsi
		"spiega_accetta": [
			"Va bene, capo. Passi. Ma la prossima volta mi chiedi prima. E mi dai l'euro.",
			"Ok, capo. Acqua passata. Alla fontana ne passa tanta.",
		],
		"spiega_bugia": [
			"C'ero io, capo! Ero lì! Ti ho visto! E adesso mi dici di no?",
			"Non sei stato tu? Capo, ero dietro il muretto. Ho visto tutto. Tutto tutto.",
		],
		"spiega_chiede": [
			"Capo, una cosa: {motivo}. Spiegami. Io ascolto. Ascolto sempre.",
			"Ehi, capo. {motivo}. Allora? Dimmi il perché. Mi piacciono i perché.",
		],
		"spiega_chiede_sentito": [
			"Senti, capo. In paese dicono che {fatto}. Alla fermata è arrivata. È vera?",
			"Capo, si dice che {fatto}. Io non giudico. Ma chiedo.",
		],
		"spiega_crede": [
			"Eh, in effetti {chi} parla tanto, capo. Più di me. Va bene, niente.",
			"Sarà come dici, capo. Le voci sono voci. Io lo so meglio di tutti.",
		],
		"spiega_fredda": [
			"Sarà, capo. Io intanto ti guardo. Ho tempo. Tanto.",
			"Mh. Va bene. Capo, le parole costano poco. Le mie niente.",
		],
		"spiega_rifiuta": [
			"Troppo comodo, capo. Via. Via via.",
			"Non me la racconti giusta, capo. Io le storie le so riconoscere. Le racconto io.",
		],
		"spiega_ripreso": [
			"E questo lo riprendo io, capo. Grazie. Torna a casa. Cioè, alla tettoia.",
			"Ecco. Torna dal suo padrone. Che sono io. Capo, ciao.",
		],
		"spiega_sfida": [
			"Ah sì, capo? Allora fuori dai piedi. Dai miei piedi. Che sono due.",
			"Bella risposta, capo. Me la ricordo. Me la scrivo sul muro.",
		],
		# passaggio
		"passa_accovacciato": [
			"Capo, piegato così? Cerchi monete? Quella zona l'ho già passata io.",
			"Eh eh. Capo, ti abbassi. Anche io. Da qua sotto si vede tutto.",
			"Capo, ti fai piccolo? Bravo. I piccoli non li vede nessuno. Te lo dico io.",
		],
		"passa_amico": [
			"Oh, capo! Guarda chi c'è!",
			"Capo mio! Che bello vederti!",
			"Eccolo, il capo! Il migliore!",
		],
		"passa_amico_nome": [
			"Oh, {tuo_nome}! Capo mio!",
			"{tuo_nome}! Eh eh! Ciao, capo!",
			"Guarda guarda, {tuo_nome}! Il migliore!",
		],
		"passa_corsa": [
			"Capo, piano! La corriera è già passata!",
			"Dove corri, capo? Qui non scappa niente. Solo io, ogni tanto.",
			"Capo, ti si consumano le scarpe! Me le dai quando le butti?",
		],
		"passa_notte": [
			"Capo. A quest'ora. Eh eh. Benvenuto.",
			"Capo, di notte. Attento al bosco.",
			"In giro, capo? Anche io. Io sempre.",
		],
		"passa_rancore": [
			"Ancora tu. Gira, capo.",
			"Mh. Tu. Non ti saluto.",
			"Capo. No. Vai oltre.",
		],
		"passa_saluto": [
			"Ciao, capo! Un euro, dopo?",
			"Capo! Ti vedo!",
		],
		"passa_saluto_nome": [
			"Ciao, {tuo_nome}. Capo.",
			"Oh, {tuo_nome}! Un euro?",
			"{saluto}, {tuo_nome}! Eh eh.",
		],
		# tra abitanti
		"tra_congedo": [
			"Vai, {chi}. Io resto. Io resto sempre.",
			"Ci si vede, {chi}. Alla fermata, dove sennò.",
			"Ciao {chi}. Se trovi un euro, sai dove abito.",
		],
		"tra_corte": [
			"{chi}... stasera, un bicchiere? Io e te. Cioè, tu paghi, io ti guardo. Eh eh.",
			"Senti, {chi}. Stasera all'osteria? Mi lavo la faccia. Tutta.",
		],
		"tra_giu": [
			"Lascia stare, {chi}. Oggi è una di quelle. Lo sai com'è.",
			"No, {chi}. Oggi no. Oggi ho le vespe in testa.",
		],
		"tra_grazie": [
			"{chi}, grazie. {motivo}. Non me lo scordo. Ho poco spazio, ma per questo sì.",
			"Ehi, {chi}. {motivo}. Grazie, capo. Te lo devo.",
		],
		"tra_grazie_risposta": [
			"Figurati, {chi}. Era niente. Come quello che ho.",
			"Ma va', {chi}. Tra noi. Eh eh.",
		],
		"tra_impegno": [
			"Scappo, {chi}. Tra poco {impegno}.",
			"Devo andare, {chi}: {impegno}. Sì, anch'io.",
		],
		"tra_invito": [
			"{chi}, un bicchiere stasera? Offro io. Cioè, offro la compagnia. Il vino vediamo.",
			"Stasera all'osteria, {chi}? Ci vediamo fuori. Dentro Gigi non mi vuole.",
		],
		"tra_invito_no": [
			"Stasera no, {chi}. Sono stanco. Stanco stanco.",
			"No, {chi}. Un'altra sera. Stasera ho da guardare la corriera.",
		],
		"tra_invito_si": [
			"Volentieri, {chi}! A stasera! Mi pettino!",
			"Sì, {chi}. Ci sono. Sono sempre libero.",
		],
		"tra_nome_diverso": [
			"{sentito}? Ma a me il forestiero ha detto {nome}, {chi}! Due nomi. Furbo.",
			"Aspetta, {chi}. Tu dici {sentito}. A me ha detto {nome}. Qualcuno racconta balle. Non io.",
		],
		"tra_notte": [
			"{chi}! Ancora in giro? A quest'ora ci sono solo io. E il Lungo.",
			"Oh, {chi}. Di notte. Eh eh. Non ti ho visto, e tu non hai visto me.",
		],
		"tra_pace": [
			"{chi}, senti. Mettiamoci una pietra sopra. Una grossa, che non si alza più.",
			"Dai, {chi}. Basta musi. Ne ho già uno storto di mio.",
		],
		"tra_pace_risposta": [
			"Va bene, {chi}. Pietra sopra. Io ci dormo sopra, anche.",
			"Ok, {chi}. Pace. Mi sta bene. Mi sta proprio bene.",
		],
		"tra_saluto": [
			"Oh, {chi}. Capo. Che si dice?",
			"Eccolo, {chi}. Passi di qui? Passano tutti.",
		],
		"tra_saluto_amico": [
			"{chi}! Che bello! Siediti, che il cartone è largo.",
			"Oh, {chi}! Ti stavo pensando. Cioè, pensavo a niente, ma poi sei arrivato.",
		],
		"tra_saluto_coppia": [
			"Eccoti, {chi}. Ti aspettavo. Ti ho tenuto il posto al sole.",
			"{chi}! Finalmente. Eh eh. Mi sono lavato le mani. Una.",
		],
		"tra_saluto_cotta": [
			"Ah... ciao, {chi}. Ciao. Io... ciao.",
			"{chi}. Eh eh. Ehm. Bella giornata. Cioè, sei... la giornata è bella.",
		],
		"tra_segreto": [
			"{chi}, senti. Quella faccenda. {voce}. Dobbiamo stare attenti. Quello in divisa annusa.",
			"Ehi, {chi}. Piano. {voce}. Se gira, giriamo anche noi. Lontano.",
		],
		"tra_segreto_zitto": [
			"Shh, {chi}. Non qui. Ci sono le orecchie.",
			"Zitto, {chi}. Dopo. Al solito posto. Cioè, al sasso.",
		],
		"tra_sera": [
			"Già buio, {chi}. Si accendono i lampioni. Li conto io.",
			"Si è fatto scuro, {chi}. Adesso comincia il mio turno.",
		],
		"tra_sfuriata": [
			"{chi}! Te lo dico in faccia: {motivo}. E non mi è andata giù. Neanche con l'acqua.",
			"No, {chi}. Basta. {motivo}. Anche un povero si arrabbia, sai?",
		],
		"tra_sfuriata_risposta": [
			"Ma senti questo. {chi}, ti ascolti quando parli?",
			"Eh eh. {chi}, urli tanto. Io sono sordo da un orecchio. Prova l'altro.",
		],
		"tra_tempo_nebbia": [
			"Che nebbia, {chi}. Il campanile è sparito. Speriamo torni.",
			"Nebbia, {chi}. Si cammina a naso. Io il naso ce l'ho buono.",
			"{chi}, con questa nebbia ti ho sentito prima di vederti. Hai i passi pesanti.",
		],
		"tra_tempo_sereno": [
			"Bella giornata, {chi}. Si asciuga il cartone.",
			"Sole, {chi}! Oggi non ho freddo. Quasi.",
			"{chi}, che cielo. Si vede fino al fondovalle. Si vede anche la corriera che non arriva.",
		],
		"tra_tempo_velato": [
			"Grigio, {chi}. Grigio grigio. Io lo sento nelle ossa, capo. Nelle ossa e nelle tasche.",
			"Grigio, {chi}. Grigio grigio. Stasera forse piove.",
			"{chi}, il cielo ha la mia faccia oggi. Eh eh.",
			"Nuvole, {chi}. Sposto la roba sotto la lamiera. Per sicurezza.",
		],
		"tra_voce": [
			"{chi}, capo, senti questa... eh eh... {voce}. Me l'ha detto il vento. Il vento e la Pina.",
			"{chi}, capo. Ascolta. {voce}. Io non l'ho detto.",
			"Alla fermata dicono che {voce}, {chi}. Io riferisco.",
		],
		"tra_voce_crede": [
			"Ma va', {chi}? Questa non la sapevo. Io!",
			"Davvero, {chi}? Eh eh. Me la segno.",
		],
		"tra_voce_dubbio": [
			"Mah, {chi}. Io non ci credo. E io credo a tutto.",
			"Sarà, {chi}. Me ne raccontano tante. Le metto in fila.",
		],
		# mostrare
		"mostra_curioso": [
			"Fammi vedere, capo... {oggetto}. Bell((o|a)). Dove l((o|a)) hai trovat((o|a))? Io non trovo mai niente così.",
			"Oh. {oggetto}. Capo, questo luccica. Io le cose che luccicano le guardo a lungo.",
		],
		"mostra_di_altri": [
			"È roba di {padrone}, capo. Io non ho visto niente. Mai. Neanche adesso.",
			"Quella? Di {padrone}. Capo, mettila via prima che mi vedano vicino.",
		],
		"mostra_niente": [
			"E che ti devo dire, capo? Mai vista. Neanche in sogno.",
			"Boh, capo. Non la conosco. Non conosco quasi niente.",
		],
		"mostra_prova_cede": [
			"...Capo. Sì. È quello che pensi. Ma non qui. Non davanti alla fermata.",
			"Metti via, capo. Va bene. È così. Ma adesso no. Adesso parla d'altro, per favore.",
		],
		"mostra_prova_nega": [
			"Mai vista, capo. Roba di qualcun altro. Io non ho roba così.",
			"No no. Non so cosa sia. E non mi interessa. Capo, guarda: non mi interessa.",
		],
		"mostra_prova_turbato": [
			"Dove l'hai presa, capo? Mettila giù. Piano. Subito.",
			"Capo... quella no. Chi te l'ha data? Rimettila dove l'hai trovata.",
		],
		"mostra_regalo": [
			"Te l'ho data io, capo. Tienila bene. Io non regalo mai niente.",
			"Quello è il mio regalo, capo. Tienilo da conto. Vale più di un euro.",
		],
			"scuse_accettate": ["Eh eh. Va bene, capo. Scuse accettate. Un euro e siamo pari, eh. Scherzo. Quasi.", "Ok, ok, capo. Pace. Io non porto rancore, non ho le tasche per portarlo."],
		"scuse_fredde": ["Sì, sì, capo. Scuse. Le scuse non si mangiano, eh.", "Mh. Le ho sentite, capo. Le ho sentite. Adesso vai."],


		# leve sui segreti (S5–S6)
		"segreto_ammette": ["…Eh eh. Capo. Sì. Sì. È vero. Lo sai. Adesso lo sai. E adesso?", "Ok. Ok, capo. Mi hai preso. Preso preso. Che ci fai, con questa cosa?"],
		"segreto_nega": ["Io? Capo, no. No no. Chi te l'ha detto? Quello lì? Quello lì mente. Sempre.", "Eh eh. Ma che dici, capo. Io dormo sotto la tettoia, io. Non faccio niente."],
		"segreto_nega_basta": ["Basta, capo. Basta basta. Non mi va. Vado a fare un giro.", "Non ho niente da dire, capo. Niente. Zero. Ciao."],
		"segreto_grato": ["…Capo. Grazie. Davvero. Nessuno mi dice mai una cosa così. Mai.", "Tu sei a posto, capo. A posto a posto. Me lo ricordo, giuro."],
		"segreto_gia_promesso": ["Lo so, capo. Me l'hai già detto. Mi fido. Mi fido, eh.", "Già promesso, capo. Promesso promesso. Basta una volta, no?"],
		"ricatto_paga": ["Tieni, capo. {soldi}. Era tutto. Tutto tutto. E adesso zitto, eh.", "{soldi}, capo. Ecco. Li ho contati due volte. Sono sempre pochi."],
		"ricatto_niente": ["Soldi? Io? Capo, sono io che chiedo un euro a te. Eh eh. Non ho niente.", "Capo, guarda le tasche. Buchi. Solo buchi. Cosa ti do, un buco?"],
		"ricatto_rifiuta": ["No, capo. No. A me no. Vai a dirlo a chi vuoi. Vai.", "Niente, capo. Da me niente. Tanto peggio di così non mi va."],
		"ricatto_sfida": ["Dillo, capo. Dillo pure. A me non credono già. Peggio di così? Eh eh.", "Racconta, racconta. Il paese mi guarda già storto. Uno storto in più, capo."],
		"ricatto_mani": ["Capo. No. Così no. Adesso ti spingo. Ti spingo forte, eh!", "Ah sì? Ah sì, capo? Vieni qua, vieni. Non ho niente da perdere, io."],
		"segreto_offre": ["Capo… quella cosa che sai. Ti do {soldi}. Tutto quello che ho. E non ne parli. Ok? Ok?", "Senti, capo. {soldi}. Non è tanto. Ma tu stai zitto. Affare, capo?"],
		"segreto_offerta_si": ["Ecco, capo. {soldi}. E noi due non ci siamo mai visti. Mai mai.", "{soldi}. Tieni. Adesso siamo amici, capo. Amici zitti."],
		"segreto_offerta_no": ["Non li vuoi? Capo… allora cosa vuoi? Dimmelo. Dimmelo, che mi agito.", "Niente soldi? Strano, capo. Strano strano. E allora?"],
		# situazioni nuove (domande, regali, fretta, stanze, banco, debiti)
		"banco_altro": ["Altro, capo? Altro altro? Ho roba. Cioè, poca.", "Vuoi altro? Dimmi. Dimmi, che oggi faccio il negozio, eh eh."],
		"banco_altro_vendi": ["Hai altro da vendermi, capo? Non ho soldi. Ma chiedo.", "Altro? Fammi vedere. Vedere vedere. Poi ti pago. Forse."],
		"banco_chiacchiere": ["Capo, sto lavorando. Lavorando! Io! Compri o parli? Parli dopo.", "Shh, capo. Adesso sono affari. Dopo chiacchieriamo, giuro."],
		"banco_prezzo_fisso": ["{prezzo}, capo. Fisso fisso. Come me alla fermata.", "Il prezzo è {prezzo}. Non tratto, capo. Una volta tanto non tratto io, eh eh."],
		"curioso_bene": ["Bella, capo! Bella risposta. Bellissima.", "Eh eh. Lo sapevo. Lo sapevo, capo, sei dei miei."],
		"curioso_dubbio": ["Capo, aspetta. A me hai detto {mio}. Ma in giro dicono {sentito}. Chi è che mente? Io no.", "{mio}. Così hai detto. Però, capo, dicono {sentito}. Mi si confonde la testa."],
		"curioso_dubbio_affari": ["Ok ok, capo. Fatti tuoi. Io non chiedo più. Cioè, chiedo un euro.", "Va bene, capo. Mistero. Mi piacciono i misteri, eh eh."],
		"curioso_dubbio_ammesso": ["Ah! Una balla! A me, capo! A me che le racconto io!", "Eh eh. Mi hai fregato, capo. Bravo. No, non bravo."],
		"curioso_dubbio_creduto": ["Allora hanno capito male gli altri. Capita, capo. Capita sempre.", "Ti credo, capo. Io credo a tutti. Per quello sono qui."],
		"curioso_dubbio_no": ["Sì sì, capo. E io sono il sindaco.", "Eh eh. No. No no. Non ci casco, capo."],
		"curioso_male": ["Uh. No, capo. Non mi piace. Mi fa male la testa.", "Ah. Brutta, capo. Brutta brutta."],
		"curioso_non_capito": ["Eh? Capo, ripeti. Avevo un'ape nell'orecchio.", "Non ho capito niente, capo. Niente niente. Di nuovo."],
		"curioso_ok": ["Ah. Ok. Ok, capo. Me lo segno. In testa. Non ho la penna.", "Capito, capo. Capito capito."],
		"curioso_opinione_diversa": ["{chi}? No, capo. Io lo vedo storto. Cioè, diverso.", "Su {chi} la penso diversa, capo. Una volta mi ha guardato. Così."],
		"curioso_opinione_tace": ["Bravo, capo. Zitto zitto. La gente ascolta, eh.", "Giusto. Le parole poi tornano indietro, capo. Come i boomerang."],
		"curioso_opinione_uguale": ["Uguale, capo! Uguale uguale! Batti il cinque.", "Eh eh. Stessa testa, capo. Siamo gemelli."],
		"curioso_rifiuto": ["Non dici? Va bene, capo. Neanche io dico mai niente. Cioè, sempre.", "Ok, capo. Segreto. Mi piace."],
		"curioso_rifiuto_riservato": ["Giusto, capo. I fatti propri sono propri. Propri propri.", "Fai bene. Io i miei li tengo sotto il sacco a pelo."],
		"curioso_rifiuto_sospetto": ["Non rispondi, capo? Uh. Uh uh. Me lo ricordo.", "Capo, così mi fai venire i pensieri. I pensieri brutti."],
		"curioso_sentito_no": ["Strano, capo. Mi avevano detto {sentito}. O l'ho sognato.", "Ah no? Io avevo sentito {sentito}. Sentito sentito."],
		"curioso_sentito_si": ["Allora è vero! Vero vero, capo!", "Lo dicevano, capo. Io sento tutto, dalla fermata."],
		"curioso_svicola": ["Scappi, capo? Eh eh. Me lo dici dopo. Dopo dopo.", "Va bene, capo. Un'altra volta. Io sto sempre qui."],
		"debito_basta": ["Basta, {chi}! Basta. Niente più, finché non vedo i {soldi}. Giuro.", "{chi}, capo, no. I miei {soldi}. Prima quelli. Poi amici."],
		"debito_basta_tu": ["Basta, capo. Basta basta. Prima i {soldi}.", "Niente più, capo. Senza i {soldi} niente. Mi dispiace. Un po'."],
		"debito_grazie": ["Oh! Soldi! Grazie, capo. Grazie grazie.", "Eh eh, pagato. Sei onesto, capo. Raro, eh."],
		"debito_rata": ["Tieni {soldi}, capo. Il resto... arriva. Arriva arriva.", "{soldi}. Per ora. È tutto quello che c'è nella tasca buona."],
		"debito_saldo": ["Capo! I tuoi {soldi}. Tutti. Contali. No, fidati.", "{soldi}, capo. Pari. Pari pari! Non ci credi, eh? Neanch'io."],
		"debito_scusa": ["Lo so, capo, lo so. Domani. O dopodomani. Un giorno con la d."],
		"debito_sollecito": ["{chi}, capo... quei {soldi}. Non è per me. Cioè, sì, è per me."],
		"debito_sollecito_perso": ["{chi}! I miei {soldi}! Me li ricordo, capo. Mi ricordo poco, ma quelli sì.", "Ancora {soldi}, {chi}. Ancora ancora."],
		"debito_sollecito_tu": ["Capo, quei {soldi}. Ce li hai? Ce li hai, eh?", "I {soldi}, capo. Me li devi. Non lo dico a nessuno. Lo dico a te."],
		"fretta_ancora": ["Ancora, capo? {motivo}! Te l'ho detto. Te l'ho detto due volte."],
		"fretta_basta": ["Basta, capo! Basta basta! {motivo}! Lasciami!"],
		"interesse_ama": ["{tema}! Capo! {tema}! Parliamone, parliamone!", "Oh, {tema}. Eh eh. Di questo so tutto. Tutto tutto."],
		"prestito_no": ["No, capo. Io i soldi li chiedo, mica li do."],
		"prestito_si": ["Tieni, capo. {soldi}. Ma tornano, eh? Tornano?", "Va bene. {soldi}. Ti presto io! Io! Eh eh. Che giornata."],
		"regalo_grazie": ["Per me? {oggetto}? Capo! Grazie, grazie!"],
		"regalo_no": ["{oggetto}? No, capo. Non lo voglio. Dammi un euro, piuttosto."],
		"regalo_suo": ["Il mio {oggetto}! Capo! Lo cercavo! Lo cercavo tanto!", "Ehi, {oggetto} è mio! Mio mio. Me l'avevano preso. O l'avevo perso. Grazie, capo."],
		"regalo_tiepido": ["{oggetto}? Eh. Ok, capo. Grazie. Non so che farci. Lo conto.", "Ah, {oggetto}. Bello. Cioè. Grazie, capo. Si mangia?"],
		"soglia_chiede": ["Capo! Dove vai? Lì sopra è mio. Cioè, è dove dormo.", "Ehi, ehi, capo. Di là è roba mia. Dove vai?"],
		"soglia_chiede_dura": ["Giù, capo! Giù giù! Che cerchi lì?", "Fermo! Fermo, capo! Lì è roba mia!"],
		"soglia_occhiata": ["Guarda qui, capo. Lì su non c'è niente. Niente niente. Giuro.", "Da guardare c'è poco, capo. Resta giù."],
		"soglia_permesso": ["Ok, capo. Un attimo. Non toccare niente. Niente niente.", "Va bene, sali. Ma svelto, capo. E non guardare sotto il sacco."],
		"soglia_rifiuta": ["No, capo. No no no. Lì no.", "Lì non sale nessuno, capo. Neanche io, certi giorni."],
		"soglia_scusa": ["Bravo, capo. Giù. Si sta meglio giù.", "Ok ok. Capita, capo. A me capita sempre."],
		"soglia_sfida": ["Affari miei? Sì, capo, miei! Prova a salire e urlo. Urlo forte!", "Eh no, capo. Un altro passo e chiamo l'appuntato. Mi odia, ma viene."],
		"stanza_basta": ["Te l'avevo detto, capo! Detto detto! Me la ricordo, questa.", "Fuori! Fuori, capo! E non tornare!"],
		"stanza_chiede": ["Capo, che fai in {stanza}? Che cerchi?", "Ehi. {stanza} è mia. Che ci fai, capo?"],
		"stanza_di_la_no": ["Di là no, capo. No no. Stai qua.", "Capo, torna di qua. Di là c'è... niente. Niente."],
		"stanza_fuori": ["Basta, capo. Fuori. Fuori fuori.", "Vai via, capo. Subito. Giuro che mi arrabbio."],
		"stanza_proibita": ["Lì no! Capo! Lì no! Fuori!", "Chi ti ha detto di entrare? Nessuno! Via, capo, via!"],
	}
