extends RefCounted
## Le battute di Ernesto sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/ernesto.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"{chi}. {quando}. Ho visto morire uomini sotto la roccia, e la roccia non lo faceva apposta. <<Lei|Tu>> sì.",
			"Ho fatto io le assi per {chi}. Le ho piallate due volte. A <<lei|te>> pensavo, mentre piallavo.",
		],
		"passato_spari": [
			"Da quando <<ha|hai>> sparato, {quando}, il maiale non mangia più di gusto. E io neanche.",
			"In miniera, dopo il botto, si contavano gli uomini. {quando} l'ho rifatto in piazza. Per colpa <<sua|tua>>.",
		],
		"passato_botte": [
			"Le mani addosso a un vecchio, {quando}. Il legno se lo colpisci si segna. Anch'io, neh.",
			"Ventidue anni di miniera non mi hanno piegato. <<Lei|Tu>> {quando} ci <<ha|hai>> provato. Mi ricordo ogni colpo.",
		],
		"passato_botte_altri": [
			"Quello che <<ha|hai>> fatto a {chi}, {quando}. In galleria, uno così lo lasciavamo fuori. Per sempre.",
			"{chi} cammina di nuovo. La faccia che <<aveva lei|avevi tu>>, mentre picchiava… no. Quella non si rialza, neh.",
		],
		"passato_furto": [
			"{quando} mi è mancata della roba. Io non so contare tante cose, ma la mia roba sì.",
			"Un chiodo storto si raddrizza. Uno che ruba no. Da quel giorno chiudo il capanno.",
		],
		"passato_minaccia": [
			"{quando} mi <<ha|hai>> minacciato. La montagna minaccia meglio, e sono ancora qui.",
			"Le parole grosse di quella volta le ho messe via con i chiodi. Quando servono, ci sono.",
		],
		"passato_tradito": [
			"La parola è come una trave. <<Lei|Tu>> {quando} l'<<ha|hai>> segata. Adesso sopra non ci metto più niente.",
			"Mi ero fidato, {quando}. Una volta. Alla mia età è già troppo, neh.",
		],
		"passato_insulto": [
			"Quello che mi <<ha|hai>> detto {quando} non lo ripeto. C'è la famiglia in giro.",
			"Boja, me lo ricordo ancora, {quando}. Neanche il caposquadra mi parlava così. E ne aveva di motivi.",
		],
		"passato_bestia": [
			"La Contessa capisce tutto. Da quel giorno della povera bestia, quando <<passa lei|passi tu>> si gira dall'altra parte.",
			"Uno che fa male a una bestia lo fa anche a un uomo. Prima o poi. Non lo dico io, lo dice il bastone.",
		],
		"passato_salvato": [
			"Mh. Sono qui. Se sono qui, è per <<lei|te>>. Non <<chieda|chiedere>> altro, che a dirlo due volte mi viene la tosse.",
			"In miniera, chi ti tirava fuori diventava tuo fratello. Non si diceva. Si divideva il pane. Ecco.",
		],
		"passato_aiuto": [
			"Quella mano che mi <<ha|hai>> dato {quando}. Mh. Ho messo via un pezzo di noce buono. È per <<lei|te>>.",
			"Non sono uno che ringrazia. Ma quella volta me la ricordo, neh.",
		],
		"passato_compagnia": [
			"{quando} siamo stati bene. Abbiamo detto sì e no venti parole. Il numero giusto.",
			"Mh. {quando}. Bella compagnia. Poca.",
		],
		"passato_abitudine": [
			"<<Passa|Passi>> sempre. Ho messo un ceppo in più, fuori. Per sedersi. Non per <<lei|te>>. Per sedersi.",
			"Ormai il cane di Ottavio abbaia meno, quando <<arriva|arrivi>>. Ed è uno che se ne intende.",
		],
		"passato_perdonato": [
			"Quella vecchia storia è segatura. L'ho buttata nella stufa.",
			"Il legno buono, se lo lasci fermo, torna dritto. Siamo a posto, neh.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Se siamo in due sul ponte, torno indietro io. E se casca, mi siedo a guardare il fiume.",
			"Con {chi} non divido neanche la nebbia. Lo sanno tutti, neh.",
		],
		"chiedi_legame_detesta_segreto": [
			"Mh. A <<lei|te>> lo dico: con {chi} non ci posso stare. Taccio per i miei. Tacere so.",
			"{chi}. Saluto col cappello, così non mi vede gli occhi. Che resti qui, neh.",
		],
		"banco_fuori_turno": [
			"Adesso non lavoro. Il lavoro ha i suoi orari. <<Li rispetti anche lei|Rispettali anche tu>>.",
			"No. <<Torni|Torna>> quando è ora. Neh.",
		],
		"segreto_ammette:miniera": [
			"Sì. Lassù cucino io. Da solo. I colori li so a memoria, gli odori anche. È per l'Ines e il bocia, per quando non ci sono più. E lassù non ci <<viene|vieni>>, neh.",
		],
		"segreto_nega:miniera": [
			"Vado in cantina a farmi la grappa. Di notte viene meglio. Le mani? È la calce dell'orto.",
		],
		"segreto_grato:miniera": [
			"Mh. Se una mattina non torno, la chiave è dietro la botte. <<Ci vada|Vacci>> da solo. Non l'ho mai detto a nessuno.",
		],
		"ricatto_mani:miniera": [
			"Lassù ho i bidoni, il buio e un pozzo senza fondo. E <<lei|tu>> <<viene|vieni>> a minacciare me? Boja.",
		],
		"ricatto_sfida:miniera": [
			"Ho settantaquattro anni e la tosse. Di cosa <<vuole|vuoi>> che abbia paura, neh?",
		],
		"ricatto_paga:miniera": [
			"{soldi}. Dalla latta del pollaio. Erano del bocia. <<Se lo ricordi|Ricordatelo>>, quando li <<spende|spendi>>.",
		],
		"segreto_ammette:roba_a_bill": [
			"Un pugno per pacco. Quando giù si rompe il giro, quel ragazzo trema come una foglia. Gliela do io. Gliela vendo. Non mi <<guardi|guardare>> così. Lo so.",
		],
		"segreto_nega:roba_a_bill": [
			"Bill? Gli do due lire per spaccarmi la legna. La domenica, alla fermata. La legna… la legna è a casa, neh.",
		],
		"segreto_grato:roba_a_bill": [
			"Mh. Se lo sa il sindaco, lassù finisce male. <<Lei|Tu>> <<tace|taci>>, e io quel ragazzo non lo guardo più negli occhi. Già adesso non ci riesco.",
		],
		"ricatto_mani:roba_a_bill": [
			"Mi vergogno già da solo. Non mi serve <<lei|uno come te>> che ci fa la cresta. <<Venga|Vieni>> qui.",
		],
		"ricatto_sfida:roba_a_bill": [
			"<<Lo dica|Dillo>> pure. A chi, al sindaco? Quello ha più paura di me, neh.",
		],
		"ricatto_paga:roba_a_bill": [
			"{soldi}. Sono i soldi di Bill. Adesso sono <<suoi|tuoi>>. Vediamo come si dorme, neh.",
		],
		"segreto_ammette:grappa_ernesto": [
			"L'alambicco è dietro la botte. Era di mio padre. Mezzo paese beve la mia, e l'altra metà dice che è forte. E allora?",
		],
		"segreto_nega:grappa_ernesto": [
			"Quella bottiglia è di un amico di Biella. L'odore in cantina? È la botte. Le botti odorano.",
		],
		"segreto_grato:grappa_ernesto": [
			"Mh. <<Si sieda|Siediti>>. Bicchiere piccolo, per cominciare. Il primo è per chi sa tacere.",
		],
		"ricatto_sfida:grappa_ernesto": [
			"Per due gocce di grappa? <<Vada|Vai>> dall'appuntato. Ne ha una bottiglia nel cassetto, neh.",
		],
		"ricatto_paga:grappa_ernesto": [
			"{soldi}. Per una bottiglia bastava chiedere. Sarebbe costata meno a tutti e due.",
		],
		"segreto_ammette:non_sa_leggere": [
			"…No. Non so leggere. Alle scuole ci sono andato due inverni, poi c'era il fieno. L'Ines mi legge il giornale. Io guardo le figure e dico «mh».",
		],
		"segreto_nega:non_sa_leggere": [
			"Ho lasciato gli occhiali a casa. Il giornale era così perché… lo stavo girando.",
		],
		"segreto_grato:non_sa_leggere": [
			"Il bocia non lo sa. L'ho sempre mandato a chiedere alla mamma. Grazie. <<Lei è|Tu sei>> uno a posto, neh.",
		],
		"ricatto_sfida:non_sa_leggere": [
			"<<Lo scriva|Scrivilo>> sulla bacheca, se <<vuole|vuoi>>. Tanto io non lo leggo.",
		],
		"ricatto_paga:non_sa_leggere": [
			"{soldi}. I numeri li conosco, neh. Quelli me li hanno insegnati i debiti.",
		],
	}
