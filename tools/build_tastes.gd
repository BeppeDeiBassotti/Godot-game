extends SceneTree
## Genera data/dialogue/gusti.tres: le battute di ogni abitante sui suoi argomenti
## preferiti (InterestTalk), sui regali (GiftTalk) e su chi lo trattiene quando ha fretta
## (Hurry), nella sua voce. È un frasario a parte da build_voices.gd, così i due si
## possono toccare insieme; ogni frase porta l'id dell'abitante (la dice solo lui).
## Uso:  godot --headless --path . --script res://tools/build_tastes.gd
##
## Situazioni: interesse_ama_<tema> (il suo tema), interesse_tiepido, interesse_odia,
## regalo_adora, regalo_grazie, regalo_tiepido, regalo_no, fretta_ancora, fretta_basta.
## Segnaposto: {tema}, {oggetto}, {motivo}; [[a|b]] varianti; <<Lei|tu>> registro.

const PATH := "res://data/dialogue/gusti.tres"
## Come le frasi di una voce: pesano più delle comuni.
const WEIGHT := 4.0

const LINES := {
	&"ernesto": {
		"interesse_ama_carte": ["Le carte, neh. Briscola. Il giovedì all'osteria, e guai a chi mi parla mentre conto i punti.", "Boja, il tresette. Mio padre lo giocava in galleria, sulla cassa della dinamite. Altri tempi."],
		"interesse_ama_funghi": ["I funghi li trova chi sta zitto e guarda per terra. Il resto della gente cammina e basta.", "Porcini sotto i faggi, a settembre, dopo la pioggia. Dove, non glielo dico neanche sotto tortura, neh."],
		"interesse_ama_vecchi_tempi": ["Una volta qui c'erano trecento anime, neh. Si ballava in piazza. Adesso si conta la gente sulle dita.", "Ai miei tempi si lavorava, si beveva e si stava zitti. Funzionava."],
		"interesse_tiepido": ["Mah. {tema}. Roba da altri.", "Mh. Non ci capisco niente, di {tema}. E non mi interessa capirci."],
		"interesse_odia": ["I libri? Boja. Carta. Il legno almeno serve a scaldarsi.", "Cambi discorso, neh. Questa roba mi fa venire sonno."],
		"regalo_adora": ["Boja. Questo sì. Non dovev<<a|i>>, neh. ...Grazie.", "Mh. {oggetto}. Lo tengo da conto. Non lo dico due volte."],
		"regalo_grazie": ["Mh. Grazie, neh. Torna utile."],
		"regalo_no": ["No. Non prendo roba così. Se la tenga, neh."],
		"fretta_ancora": ["Ancora? Ho detto che ho da fare, neh. Svelt<<a|o>>."],
		"fretta_basta": ["Boja fauss! Mi lasci andare, che non ho tempo da perdere con le chiacchiere!"],
	},
	&"rosa": {
		"interesse_ama_tombola": ["La tombola, tesoro! A Natale qui la facciamo grande, con i premi. L'anno scorso ho vinto un salame. Un salame!", "Ambo, terno, quaterna... Madonna, mi fai venire voglia. Detto tra noi, imbroglio un pochino. Un pochino."],
		"interesse_ama_cucina": ["La cucina! Allora, la bagna cauda va fatta con l'aglio di Caraglio, e non sentire chi dice altro. Non sentirli.", "Il segreto del brasato? Il vino buono, tesoro. Quello che metti in pentola lo devi poter bere."],
		"interesse_tiepido": ["{tema}? Mah, tesoro, se lo dici tu. Io ho altro per la testa. Altro.", "Ah, {tema}. Ognuno ha i suoi vizi, eh."],
		"interesse_odia": ["Gli scacchi? Madonna, che noia. Due ore a guardare un tavolino. Due ore!", "Per carità, cambiamo discorso. Che mi annoio solo a sentirlo."],
		"regalo_adora": ["Per me? Madonna santa, ma sei un tesoro! {oggetto}! Adesso ti offro da bere io, eh. Una volta.", "Ma guarda... {oggetto}. Questo me lo ricordo, sai. Me lo ricordo."],
		"regalo_grazie": ["Oh, grazie tesoro. {oggetto} va sempre bene. Sempre."],
		"regalo_tiepido": ["Ah. Grazie, tesoro. Lo metto... da qualche parte. Da qualche parte."],
		"regalo_no": ["No no, tesoro, {oggetto} tienitelo. Non è roba per me."],
		"fretta_ancora": ["Ancora tu? Tesoro, te l'ho detto: {motivo}. Svelta, eh. Svelta."],
		"fretta_basta": ["Madonna santa, mi lasci andare o no? Ho da fare! Ne parliamo dopo, dopo!"],
	},
	&"don_livio": {
		"interesse_ama_scacchi": ["Gli scacchi! Ehm, una passione di gioventù. In seminario giocavamo di nascosto. Cioè, non di nascosto. Quasi.", "La difesa siciliana, figliolo. Tutto sta nell'aspettare che l'altro sbagli. Come nella vita. Ehm, più o meno."],
		"interesse_ama_libri": ["I libri sono la mia compagnia, la sera. Sant'Agostino, Manzoni... e qualche giallo. Ehm, non lo dica al vescovo.", "Tolle, lege. Prendi e leggi. Ecco, l'ho detto in latino, scusi."],
		"interesse_tiepido": ["Ah, {tema}. Ehm, sì, certo. Non sono molto ferrato, ecco.", "{tema}... Il Signore ci ha dato tante passioni. Questa, ehm, non a me."],
		"interesse_odia": ["Le carte, ehm, no. Ho visto troppe famiglie rovinate al tavolino. Cambiamo discorso, la prego.", "Ecco, preferirei di no. Cioè, preferirei proprio di no."],
		"regalo_adora": ["Oh! Ma figliolo, non doveva... {oggetto}! Dio gliene renda merito. Davvero. Davvero.", "Per me? Ehm, io... grazie. Non so cosa dire. Deo gratias, ecco."],
		"regalo_grazie": ["Grazie, figliolo. È un pensiero gentile. Molto gentile."],
		"regalo_no": ["Ehm, no, la ringrazio, ma {oggetto} non posso accettarlo. Non sarebbe... opportuno."],
		"fretta_ancora": ["Ehm, di nuovo? Le ho detto che {motivo}. Faccia in fretta, la prego, che mi aspettano."],
		"fretta_basta": ["Figliolo, per carità, mi lasci andare! Mi aspettano! Il Signore è paziente, io un po' meno!"],
	},
	&"giulia": {
		"interesse_ama_fotografia": ["La fotografia, ok, mi hai presa. Luce radente, mattino presto, nebbia sul torrente: praticamente la mia droga.", "Cioè, tipo: la gente pensa che sia il soggetto. No. È la luce. Sempre la luce."],
		"interesse_ama_montagna": ["La montagna è l'unica cosa per cui sono tornata. Il resto del paese, boh. La montagna però, wow.", "Ho fatto il giro dei laghi sopra la miniera l'anno scorso. Panorama assurdo. Da rifare."],
		"interesse_ama_carte": ["Carte? Poker, ok. A Milano ci giocavo con quelli della redazione e li spennavo tutti. Tutti.", "Giovedì all'osteria gioco a briscola con i vecchi. Mi fanno a pezzi, ma è il momento migliore della settimana."],
		"interesse_tiepido": ["{tema}? Boh, ok. Non è proprio il mio target, diciamo.", "Cioè, rispetto. Però {tema}, no, non mi accende."],
		"interesse_odia": ["La tombola? No, ti prego. È tipo il punto più basso dell'intrattenimento umano.", "Ok, no. Cambiamo argomento prima che mi addormenti."],
		"regalo_adora": ["Aspetta. Per me? {oggetto}? Ok, sei ufficialmente la persona più gentile di questo paese. Grazie, davvero.", "No, cioè, wow. {oggetto}. Mi hai proprio letto nel pensiero."],
		"regalo_grazie": ["Ah, carino, grazie! {oggetto} mi serve, tipo, davvero."],
		"regalo_tiepido": ["Ok... grazie? {oggetto}. Lo apprezzo, eh. Più o meno."],
		"regalo_no": ["No, guarda, {oggetto} tienilo tu. Non fa per me, sorry."],
		"fretta_ancora": ["Di nuovo? Ok, te l'ho detto: {motivo}. Due secondi, eh."],
		"fretta_basta": ["Ok, basta, scusa ma devo proprio andare! Ci sentiamo, giuro, ma adesso lasciami andare!"],
	},
	&"ottavio": {
		"interesse_ama_bestie": ["Le bestie. Mh. Loro non mentono. Ginevra sa quando piove prima di me.", "Un cane buono vale più di dieci vicini. Il mio, venti."],
		"interesse_ama_bocce": ["Bocce. Mh. Mano ferma, occhio basso. Come portare la posta col vento.", "Accosto io. Bocciare è da arroganti."],
		"interesse_tiepido": ["{tema}. Mh. Boh.", "Eh. Non so."],
		"interesse_odia": ["Libri. No. Troppe parole.", "Mh. Questo no."],
		"regalo_adora": ["...Per me? Mh. {oggetto}. Grazie. Davvero.", "Eh. Questo sì. Grazie."],
		"regalo_grazie": ["Mh. Grazie."],
		"regalo_no": ["No. Tienilo."],
		"fretta_ancora": ["Ancora. Ho da fare. Corto."],
		"fretta_basta": ["Basta. Devo andare. Lasciami."],
	},
	&"ines": {
		"interesse_ama_cucina": ["La cucina, oh, finalmente qualcuno che ne parla! La polenta concia la faccio con la toma di Tóni, e Ernesto ne mangia tre piatti. Tre!", "Senti, i tajarin si tirano col mattarello, non con la macchinetta. Madonna santa, la macchinetta."],
		"interesse_ama_dama": ["La dama! Da ragazza battevo tutti, anche mio padre. Ernesto non vuole più giocare con me, e sai perché.", "Su, una partita a dama è l'unica cosa che mi fa stare seduta dieci minuti."],
		"interesse_tiepido": ["{tema}? Mah, sai, non ne so tanto. Ma raccontami pure.", "Oh, {tema}. Ognuno ha le sue fissazioni, no?"],
		"interesse_odia": ["Le bocce, per carità. Ernesto e i suoi amici ci passano le domeniche e tornano a casa che litigano.", "Senti, cambiamo argomento, che questo non lo sopporto."],
		"regalo_adora": ["Ma no! {oggetto}! Ma come facevi a saperlo? Vieni qua, che ti abbraccio. Su!", "Madonna santa, che pensiero. Grazie, davvero."],
		"regalo_grazie": ["Oh, grazie! {oggetto} in casa serve sempre."],
		"regalo_no": ["No, guarda, {oggetto} tienilo. Non è roba che voglio in casa."],
		"fretta_ancora": ["Ancora? Te l'ho detto: {motivo}. Su, sbrigati."],
		"fretta_basta": ["Adesso basta, lasciami andare! Madonna santa, ho mille cose da fare!"],
	},
	&"michele": {
		"interesse_ama_scacchi": ["...Il cavallo salta. Gli altri no.", "Mh. Gli scacchi. Il re non scappa mai lontano."],
		"interesse_ama_libri": ["...Leggo di notte. Con la pila.", "Mh. I libri non chiedono niente."],
		"interesse_tiepido": ["Mh.", "...No."],
		"interesse_odia": ["No.", "...Mh. No."],
		"regalo_adora": ["...Per me? ...Grazie.", "Mh. {oggetto}. ...Lo tengo."],
		"regalo_grazie": ["Mh. Grazie."],
		"regalo_no": ["No."],
		"fretta_ancora": ["...Devo andare."],
		"fretta_basta": ["No. Vado."],
	},
	&"gigi": {
		"interesse_ama_carte": ["Le carte, campione! Lo sai quella del prete che gioca a briscola col diavolo? No? Eh eh. Neanche io la ricordo.", "Il giovedì sera è sacro: tresette col morto, e il morto vince sempre. Eh eh."],
		"interesse_ama_vino": ["Il vino! Ai miei tempi il dolcetto lo facevamo coi piedi. Adesso coi piedi lo serviamo. Eh eh.", "Un bicchiere di barbera e passa tutto, campione. Quasi tutto."],
		"interesse_tiepido": ["{tema}, eh? Mah, campione, io di quello non ci capisco una trota. Eh eh.", "Ohé, {tema}. Non è roba mia, ma racconta."],
		"interesse_odia": ["I libri? Campione, l'ultimo che ho letto era il listino dei vini. E l'ho finito a metà.", "Eh eh, no no, cambiamo discorso."],
		"regalo_adora": ["Ohé! {oggetto}! Campione, sei un signore. Questa me la segno, eh eh.", "Per me? Ma va'! Grazie, davvero."],
		"regalo_grazie": ["Eh, grazie campione. {oggetto}, utile."],
		"regalo_no": ["No no, campione, {oggetto} tienilo pure."],
		"fretta_ancora": ["Ancora, campione? {motivo}, te l'ho detto. Svelto, eh eh."],
		"fretta_basta": ["Campione, adesso basta davvero: devo scappare! Eh eh... no, sul serio!"],
	},
	&"pina": {
		"interesse_ama_tombola": ["La tombola! Allora, novanta numeri, ventiquattro cartelle, e io le controllo tutte. Tutte. Nessuno mi frega.", "A Capodanno la facciamo nel retro del negozio. Due euro a cartella. Poi chi vince offre."],
		"interesse_ama_cucina": ["La cucina, ah! Dunque: farina, uova, un pizzico di sale. E poi? Il resto lo compra da me, eh.", "La torta di nocciole la faccio io per tutta la frazione. Duecento grammi di nocciole, tostate. Non una di meno."],
		"interesse_tiepido": ["{tema}? Ah. Mah. E poi? Cos'altro?", "Dunque, {tema}... non ne vendo, quindi non ne so."],
		"interesse_odia": ["La montagna? Su e giù, su e giù, e per cosa? Per tornare giù. No, grazie.", "Ah, no, questo proprio no. Cambiamo."],
		"regalo_adora": ["Oh! Per me? {oggetto}... allora, quanto costa? No, non dica niente. Grazie. Grazie davvero.", "Dunque... {oggetto}. Questo lo metto in vetrina. No, scherzo. Lo tengo io."],
		"regalo_grazie": ["Grazie, molto gentile. {oggetto}, eh. Bello."],
		"regalo_no": ["No, guardi, {oggetto} se lo tenga. Non mi serve."],
		"fretta_ancora": ["Ancora? Gliel'ho detto: {motivo}. E poi? Faccia presto."],
		"fretta_basta": ["Adesso basta, mi lasci andare! Ho la bottega, io, non sto qui a chiacchierare!"],
	},
	&"nino": {
		"interesse_ama_bocce": ["Le bocce! Io bocciamo tutto! Pam! Il pallino è volato fino alla fontana una volta!", "Gigi dice che ho la mano fortunata. Cosa vuol dire fortunata? Che vinco?"],
		"interesse_ama_bestie": ["Le bestie! La capra di Tóni si chiama Bianchina e mangia tutto, anche i lacci! Perché mangia i lacci?", "Io da grande faccio il pastore. O il cane. Si può fare il cane?"],
		"interesse_tiepido": ["{tema}? Boh. Perché?", "Mh, {tema}. È noioso? Sembra noioso."],
		"interesse_odia": ["I libri? Bleah! La maestra me li fa leggere per forza!", "Noooo, che noia! Parliamo d'altro!"],
		"regalo_adora": ["Per me?! {oggetto}! Grazie grazie grazie! Lo faccio vedere a tutti!", "Davvero è mio? Sei il più bravo del paese!"],
		"regalo_grazie": ["Grazie! {oggetto}! Bello!"],
		"regalo_no": ["Non lo voglio! La mamma dice che non devo prendere queste cose."],
		"fretta_ancora": ["Ancora? Devo andare! {motivo}!"],
		"fretta_basta": ["Uffa! Lasciami andare, che poi la mamma mi sgrida!"],
	},
	&"aldo": {
		"interesse_ama_scacchi": ["Gli scacchi, dunque. Punto primo: pianificare. Punto secondo: sacrificare un pedone quando serve. Come in giunta.", "Ebbene, sono stato campione provinciale nel 1981. Terzo classificato. Ma la provincia era grande."],
		"interesse_ama_vino": ["Il vino, ebbene. Il nebbiolo è un patrimonio del territorio, e il territorio, in qualità di sindaco, lo tutelo.", "Dunque, un buon bicchiere apre più porte di una delibera. Lo metta a verbale."],
		"interesse_tiepido": ["{tema}. Dunque. Non rientra tra le mie competenze.", "Ebbene, {tema}... prendo atto."],
		"interesse_odia": ["Le bestie? Dunque, punto primo: puzzano. Punto secondo: sporcano la piazza. Ho fatto un'ordinanza.", "Preferirei non affrontare l'argomento, se non le dispiace."],
		"regalo_adora": ["Ebbene! {oggetto}! Questo, mi creda, è un gesto che il Comune non dimentica. Cioè, io non dimentico.", "Dunque... per me? Grazie. Lo dico a titolo personale, non istituzionale."],
		"regalo_grazie": ["La ringrazio. {oggetto}, prendo atto con piacere."],
		"regalo_no": ["Dunque, no. Un sindaco non può accettare {oggetto}. Questioni di immagine."],
		"fretta_ancora": ["Di nuovo? Le ho detto che {motivo}. Sia breve, la prego."],
		"fretta_basta": ["Ebbene, basta così! In qualità di sindaco, mi lasci andare: ho impegni istituzionali!"],
	},
	&"chiara": {
		"interesse_ama_libri": ["I libri! Oh, finalmente! «Nel mezzo del cammin di nostra vita»... e poi non mi ricordo più, ma è bellissimo lo stesso.", "Si dice «dei libri», non «di libri», ma va bene, va bene! Parliamone!"],
		"interesse_ama_dama": ["La dama! La insegno ai bambini il venerdì: Nino perde e piange, Michele vince e non dice niente.", "Allora, la regola è: si mangia sempre, obbligatorio. Come i grilli."],
		"interesse_ama_funghi": ["I funghi! Ho un libro con tutte le figure. Li riconosco tutti. Sulla carta.", "Ecco, il porcino ha i tubuli, non le lamelle. Lo ripeto ai bambini ogni anno."],
		"interesse_tiepido": ["{tema}? Oh. Interessante. Più o meno.", "Allora, {tema}... non è proprio il mio campo, ma imparo volentieri."],
		"interesse_odia": ["Il vino? No, grazie: mi gira la testa solo a sentirne l'odore.", "Ecco, preferirei parlare d'altro, se non ti dispiace."],
		"regalo_adora": ["Oh! {oggetto}! Ma che pensiero meraviglioso! Grazie, grazie davvero!", "Per me? Ma tu sei... sei proprio... non trovo le parole, e sono una maestra!"],
		"regalo_grazie": ["Oh, grazie! {oggetto} mi serve proprio."],
		"regalo_no": ["Oh, no, grazie: {oggetto} non posso prenderlo. Davvero."],
		"fretta_ancora": ["Ancora? Te l'ho detto: {motivo}. Faccio tardi!"],
		"fretta_basta": ["Adesso basta, scusami, ma devo andare! I bambini mi aspettano, e non si fa aspettare chi impara!"],
	},
	&"ettore": {
		"interesse_ama_dama": ["La dama, dunque. Un ottimo esercizio per la mente: previene la demenza. Forse. Gli studi sono incerti.", "Gioco a dama con me stesso, la sera. Perdo spesso. Preoccupante."],
		"interesse_ama_funghi": ["I funghi, eh. Il cortinario orellano ti distrugge i reni in dieci giorni, senza sintomi. Affascinante.", "Dunque: se non è sicuro al cento per cento, non lo mangi. Anzi, non lo tocchi. Anzi, non lo guardi."],
		"interesse_tiepido": ["{tema}. Mh. Non ha rilevanza clinica.", "Eh, {tema}. Non saprei."],
		"interesse_odia": ["Le bocce? Lombalgie, distorsioni, e liti. Le vedo tutte in ambulatorio il lunedì.", "Preferirei di no. Mi viene già il mal di testa."],
		"regalo_adora": ["Dunque... per me? {oggetto}. Questo... questo mi fa piacere. Molto. Clinicamente parlando.", "Mh. Grazie. Non me lo aspettavo. Mi sento quasi bene."],
		"regalo_grazie": ["La ringrazio. {oggetto}, utile."],
		"regalo_no": ["No, la ringrazio, {oggetto} non lo voglio. Questioni di principio."],
		"fretta_ancora": ["Ancora? Le ho detto che {motivo}. Sia rapido."],
		"fretta_basta": ["Basta, la prego! Mi lasci andare, che mi sale la pressione!"],
	},
	&"toni": {
		"interesse_ama_bestie": ["Le bestie, mh. Bianchina capisce più di mezzo paese. L'altra metà non conta.", "Vacca che mangia bene, latte che fa bene. Lo diceva mio nonno."],
		"interesse_ama_montagna": ["La montagna. Mh. Su all'alpeggio, d'estate, non senti niente. Solo i campanacci. È giusto così.", "Chi va piano va sano e va lontano. In montagna, soprattutto."],
		"interesse_ama_carte": ["Carte. Mh. Scopa d'assi. Su all'alpeggio con il socio, la sera, al lume.", "Chi ha fortuna al gioco... boh. Io non ce l'ho né qua né là."],
		"interesse_tiepido": ["{tema}. Boh.", "Mh. Non so niente di {tema}."],
		"interesse_odia": ["Fotografie? Mh. Rubano l'anima. Lo diceva mia nonna. Non ci credo, ma non me ne faccio.", "No. Di quello no."],
		"regalo_adora": ["Mh. {oggetto}. Per me? ...Bundì. Cioè, grazie.", "Eh. Questo sì. Lo dico a Bianchina."],
		"regalo_grazie": ["Mh. Grazie."],
		"regalo_no": ["No. Tienilo."],
		"fretta_ancora": ["Ancora. Mh. {motivo}. Corto."],
		"fretta_basta": ["Basta. Le bestie non aspettano. Vado."],
	},
	&"cuccurullo": {
		"interesse_ama_cucina": ["La cucina, uè! Il ragù di mia madre cuoceva otto ore. Qui il pomodoro non sa di niente. Niente.", "Dunque, il caffè va fatto con la moka napoletana. Lo metta a verbale."],
		"interesse_ama_bocce": ["Le bocce, ebbene. Al paese mio si giocava sul lungomare. Qui sulla ghiaia, col freddo. Ma si gioca.", "Accostare, dunque, è una questione di precisione. Come redigere un verbale."],
		"interesse_tiepido": ["{tema}. Dunque, prendo nota.", "Allora, {tema}... non rientra nelle mie competenze."],
		"interesse_odia": ["La montagna? Uè, per carità. Freddo, salite e nebbia. Mi manca il mare.", "Dunque, cambiamo argomento. Per favore."],
		"regalo_adora": ["Uè! {oggetto}! Ma che gentilezza. Questo, mi creda, non lo scordo.", "Dunque... per me? Grazie, grazie assai."],
		"regalo_grazie": ["La ringrazio. {oggetto}, apprezzato."],
		"regalo_no": ["No, guardi, un appuntato non accetta {oggetto}. Potrebbe sembrare una cosa storta."],
		"fretta_ancora": ["Ancora lei? Le ho detto che {motivo}. Faccia presto."],
		"fretta_basta": ["Dunque, basta! Mi lasci andare, o la metto a verbale per intralcio!"],
	},
	&"bill": {
		"interesse_ama_carte": ["Carte, capo. Carte. Una volta ho vinto una macchina. Una macchina. Poi l'ho persa. Eh eh.", "Le carte non mentono, capo. Chi le tiene sì."],
		"interesse_ama_vecchi_tempi": ["Una volta, capo... una volta avevo una casa. Grande. Con il giardino. Eh eh. Una volta.", "I vecchi tempi, capo. Erano vecchi anche allora."],
		"interesse_tiepido": ["{tema}, capo? Boh. Boh. Hai un euro?", "Eh eh. {tema}. Non so, capo."],
		"interesse_odia": ["Bestie, no, capo. Una volta un cane mi ha... no. No.", "No, capo. No no."],
		"regalo_adora": ["Per me, capo? {oggetto}? Eh eh... sei un amico. Un amico vero.", "Capo... capo. Grazie. Nessuno mi regala niente. Niente."],
		"regalo_grazie": ["Grazie, capo. {oggetto}. Grazie."],
		"regalo_no": ["No, capo, {oggetto} no. Tienilo."],
		"fretta_ancora": ["Ancora, capo? Ho da fare. Da fare, sì."],
		"fretta_basta": ["Capo, basta, devo andare! Andare!"],
	},
}


func _init() -> void:
	var book := PhraseBook.new()
	for npc: StringName in LINES:
		var entries: Dictionary = LINES[npc]
		for situation: String in entries:
			for text: String in entries[situation]:
				var l := DialogueLine.new()
				l.npc_id = npc
				l.situation = StringName(situation)
				l.text = text
				l.weight = WEIGHT
				book.lines.append(l)
	var err := ResourceSaver.save(book, PATH)
	print("gusti: %d frasi, %s" % [book.lines.size(), "ok" if err == OK else "ERRORE %d" % err])
	quit()
