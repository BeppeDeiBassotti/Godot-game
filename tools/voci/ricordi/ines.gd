extends RefCounted
## Le battute di Ines sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/ines.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"{quando} abbiamo sepolto {chi}. Ho tenuto la mano di Michele tutto il tempo. E tu eri in giro, come se niente fosse.",
			"Ho cucinato per la famiglia di {chi}, sai? Quella sera ho messo il chiavistello. Per te, l'ho messo.",
		],
		"passato_spari": [
			"Da quando hai sparato, {quando}, Michele lo mando a letto io e resto finché non dorme. Undici anni. Te lo dico io.",
			"{quando} hai sparato e io ho lasciato cadere una pentola di minestra. La macchia è ancora lì. La guardo e penso a te.",
		],
		"passato_botte": [
			"I lividi di quella volta li ho nascosti con le maniche lunghe. A Ernesto ho detto che ero scivolata. Scivolata, Ines.",
			"Le mani addosso, a me, {quando}. A Genova ho imparato una cosa: chi lo fa una volta lo rifà. Quindi stammi lontano.",
		],
		"passato_botte_altri": [
			"Quando vedo {chi} mi torna in mente quel giorno. E poi vedo te che passi, tranquillo. Madonna santa.",
			"A {chi} ho portato il brodo, {quando}, perché non riusciva a masticare. Pensaci, quando mangi.",
		],
		"passato_furto": [
			"Da quel giorno conto le posate. Io, contare le posate! In casa mia, dove chi ha fame si siede e mangia.",
			"Se avevi bisogno, {quando}, bastava chiedere. Invece te la sei presa. È quello che non mi va giù.",
		],
		"passato_minaccia": [
			"{quando} mi hai minacciata e io ho sorriso, perché c'era il bambino. Adesso non c'è. E non sorrido.",
			"Le tue minacce non le ho dette a Ernesto. Per te, non per me. Pensa un po'.",
		],
		"passato_tradito": [
			"Mi avevi dato la tua parola, {quando}. Io alle parole degli uomini ci ho già creduto una volta. Basta così.",
			"{quando} mi hai delusa. Non arrabbiata: delusa. È peggio, dura di più.",
		],
		"passato_insulto": [
			"Quello che mi hai detto {quando} l'ho lavato, strizzato e steso. È ancora macchiato.",
			"Me lo ricordo, sai, come mi hai chiamata {quando}. Avevo le mani nell'impasto. È venuto cattivo anche il pane.",
		],
		"passato_bestia": [
			"Michele mi ha chiesto perché si fa male a una bestia. {quando}, è stato. Non ho ancora trovato cosa dirgli.",
			"Quella povera bestia. Io le galline le tiro il collo per mangiare, e chiedo scusa lo stesso. Tu no.",
		],
		"passato_salvato": [
			"Se Michele ha ancora la mamma è per te. Lo sai che a tavola c'è sempre un piatto? Sempre. Anche alle tre di notte.",
			"La sera dico il rosario, e in mezzo ci sei tu. Non fare quella faccia. Mi hai salvato la vita, ti tocca.",
		],
		"passato_aiuto": [
			"Non mi sono scordata di quello che hai fatto {quando}. Ti ho messo via un vasetto di marmellata. Di quella buona.",
			"Sai che {quando} mi hai cambiato la giornata? Così, con poco. Volevo dirtelo e poi mi scappava sempre.",
		],
		"passato_compagnia": [
			"{quando} siamo stati bene. Ho riso, e Ernesto ha chiesto cos'era quel rumore.",
			"Ripensavo a quelle chiacchiere nostre. In casa mia parlo solo io: con te era una conversazione.",
		],
		"passato_abitudine": [
			"Quando non passi metto fuori la testa a guardare la strada. Come una vecchia. A trentatré anni!",
			"Ormai cucino contando anche te. Poi se non vieni lo mangia Ernesto, e brontola contento.",
		],
		"passato_perdonato": [
			"Di quella vecchia storia non ne parliamo più. Acqua, sapone, e via.",
			"Ti ho perdonato, sai? Mentre stiravo. Le cose serie le decido lì.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Madonna santa, no. Se siamo nella stessa stanza, uno dei due è di troppo. E non sono io.",
			"Io e {chi} ci guardiamo storto da un pezzo. Lo sanno anche i gatti.",
		],
		"chiedi_legame_detesta_segreto": [
			"Te lo dico piano: {chi} mi resta sullo stomaco. Una torta gliela porto pure, se serve. Ma piccola. E un po' bruciata sotto.",
			"In paese bisogna salutarsi, no? E io con {chi} saluto. Poi chiudo la porta e dico quello che penso alle pentole.",
		],
		"banco_fuori_turno": [
			"Adesso no, su. Ho finito di lavorare. Per oggi. Quasi.",
			"Torna quando è aperto, va bene? Ora ho le mie cose da fare.",
		],
		"segreto_ammette:amante_che_non_ce": [
			"Il martedì e il sabato. Esce all'una e torna alle quattro. Ho una lista di nomi nella scatola del cucito, con le croci. Io lo seguo, sai? Fino al ponte. Poi è buio, e torno indietro.",
		],
		"segreto_nega:amante_che_non_ce": [
			"Non riuscivo a dormire, ho fatto due passi. Fino al ponte. In camicia da notte, e allora? È comoda.",
		],
		"segreto_grato:amante_che_non_ce": [
			"Grazie. Se Ernesto sapesse che lo seguo riderebbe. No. Non riderebbe. Se vedi qualcosa, me lo dici, vero?",
		],
		"ricatto_rifiuta:amante_che_non_ce": [
			"Vuoi dei soldi perché mio marito forse mi tradisce? Ma ti senti? Vattene, prima che trovi il mattarello.",
		],
		"ricatto_paga:amante_che_non_ce": [
			"{soldi}. Li tenevo per la parrucchiera. Tanto per chi mi pettino, io?",
		],
		"segreto_ammette:gia_sposata": [
			"Davide. Si chiamava Davide, a Genova. Sono scappata con una borsa e le scarpe in mano. Non ho mai firmato niente. Per la legge, Ernesto… non è mio marito. Ecco. Adesso siediti anche tu.",
		],
		"segreto_nega:gia_sposata": [
			"A Genova? Ci lavoravo. Non avevo nessuno. Quella foto è… un carnevale. Mi ero vestita da sposa.",
		],
		"segreto_grato:gia_sposata": [
			"Tu non sai cosa mi hai dato. Undici anni di Michele, la casa, tutto. È appeso a te e tu lo tieni. Grazie.",
		],
		"ricatto_rifiuta:gia_sposata": [
			"Sono scappata da uno che mi teneva per la gola. Credi di farmi paura tu? Fuori. Fuori!",
		],
		"ricatto_paga:gia_sposata": [
			"{soldi}. È la borsa delle emergenze. La tengo pronta da quando sono qui. Speravo di non aprirla mai per questo.",
		],
		"segreto_ammette:nonna_cesira": [
			"«Care lettrici, un pizzico di noce moscata.» Sì, sono io. Ho vinto tre premi! Con gli agnolotti della Rosa. Se lo scopre mi cucina.",
		],
		"segreto_nega:nonna_cesira": [
			"Io quella rivista la leggo e basta. Nonna Cesira avrà ottant'anni. Ti sembro una di ottant'anni? Attento.",
		],
		"segreto_grato:nonna_cesira": [
			"Sei un tesoro. Nel prossimo numero ti dedico una crostata. «Al mio amico discreto». Capirai solo tu.",
		],
		"ricatto_rifiuta:nonna_cesira": [
			"Dillo pure alla Rosa! Così poi le spieghi come mai ti eri tenuto la notizia. Ci mangia tutti e due.",
		],
		"ricatto_paga:nonna_cesira": [
			"{soldi}. Il premio della torta di nocciole. Sapessi quante nocciole ho schiacciato, per dartelo a te.",
		],
	}
