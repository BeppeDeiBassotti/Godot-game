extends RefCounted
## Le battute di Ottavio sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/ottavio.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"A {chi} portavo la posta. {quando} ho riportato indietro una lettera. Non c'è un timbro, per quello.",
			"Ginevra passa davanti a casa di {chi} e si ferma. Ogni volta, da quel giorno. Io la lascio fermare. Tu tira dritto.",
		],
		"passato_spari": [
			"Hai sparato, {quando}. Otto dorme sotto il letto. Io sopra. Nessuno dei due dorme.",
			"Il botto di quella volta. La valle l'ha ridetto quattro volte. La quinta l'ho sentita io, di notte.",
		],
		"passato_botte": [
			"{quando} mi hai picchiato. Ne ho prese tante, da ragazzo. So riconoscere chi ci torna.",
			"Le botte passano. Chi le dà, resta. Ti vedo ancora.",
		],
		"passato_botte_altri": [
			"{chi} per terra, {quando}. Ho girato la testa. Quella cosa lì io l'ho già vista, in casa. Non la guardo più.",
			"Con {chi} hai fatto quello che hai fatto. Ginevra adesso, se arrivi tu, si mette in mezzo.",
		],
		"passato_furto": [
			"Manca una cosa mia. Da quel giorno. Non era niente. Era mia.",
			"Io porto roba d'altri tutto il giorno e non la tocco. Tu {quando} l'hai toccata.",
		],
		"passato_minaccia": [
			"Le parole brutte di quella volta. Le ho dette a Ginevra. Ha smesso di masticare.",
			"{quando} mi hai minacciato. Mh. Il fuoco non avverte. Tu sì. Sei meno del fuoco.",
		],
		"passato_tradito": [
			"Avevi detto una cosa, {quando}. Una lettera senza indirizzo. Torna al mittente.",
			"La tua parola non è arrivata. {quando}. Capita con la posta. Con le persone no.",
		],
		"passato_insulto": [
			"Quello che mi hai detto {quando}. L'ho portato su fino in stalla. Pesava più del sacco.",
			"Non rispondo mai subito. A quella tua non ho ancora risposto.",
		],
		"passato_bestia": [
			"Le bestie muoiono, io lo so. Ma non così. Quello che hai fatto non lo racconto a Ginevra. Lo sa già.",
			"Otto ti annusa e poi si siede lontano. {quando}, quella bestia. Lui non legge i giornali. Eppure.",
		],
		"passato_salvato": [
			"Mh. Sono qui. Anche oggi. È per te. Ginevra ti ha tenuto il latte.",
			"Mi hai tirato fuori. Uno solo l'aveva fatto, prima. Siete in due, adesso.",
		],
		"passato_aiuto": [
			"{quando} mi hai dato una mano. L'ho consegnata qui. Dentro. Non torna indietro.",
			"Quella mano che mi hai dato. Me la ricordo in salita. La salita viene più corta.",
		],
		"passato_compagnia": [
			"{quando}, in compagnia. Ho detto dodici parole. Per me è un discorso.",
			"Mh. {quando} era bello. Ginevra ha chiesto dov'ero. Gliel'ho detto.",
		],
		"passato_abitudine": [
			"Passi sempre. Otto non abbaia più. Muove la coda prima che arrivi.",
			"Sei come la corriera. Arrivi. È una bella cosa, arrivare.",
		],
		"passato_perdonato": [
			"La cosa di quella volta non c'è più. È andata giù col torrente.",
			"Ginevra dice basta. Allora basta.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Se passa di qua, io passo di là. Lo sanno tutti. Anche la strada.",
			"No. {chi} no. La posta la lascio sul muretto. Quando non piove. Quasi.",
		],
		"chiedi_legame_detesta_segreto": [
			"{chi}. Alzo la mano per salutare. La mano, non altro. Non dirlo.",
			"Mh. {chi} non mi va giù. Ginevra lo sa. Adesso tu.",
		],
		"banco_fuori_turno": [
			"Il giro è finito. Domani.",
			"Adesso no. La borsa è vuota.",
		],
		"segreto_ammette:quarta_ginevra": [
			"È la quarta. Quando una muore ne cerco una uguale. Di notte, così nessuno conta. La voce passa. Dalla prima alla seconda. Non volevo che smettesse di parlarmi.",
		],
		"segreto_nega:quarta_ginevra": [
			"È sempre lei. Guardala. Le macchie si spostano, con gli anni.",
		],
		"segreto_grato:quarta_ginevra": [
			"Grazie. Ginevra dice… aspetta. Dice che domani piove. E che sei uno buono. Sbaglia solo sulla pioggia.",
		],
		"ricatto_sfida:quarta_ginevra": [
			"Dillo. Rideranno. Hanno riso anche delle altre tre.",
		],
		"ricatto_paga:quarta_ginevra": [
			"{soldi}. Era il fieno buono. Glielo spieghi tu.",
		],
		"segreto_ammette:lettere_di_toni": [
			"Sono nel fienile. In un sacco. La prima volta pioveva. Poi la salita. Poi era tardi per dirlo. Più aspettavo, più pesava. Tutte sue.",
		],
		"segreto_nega:lettere_di_toni": [
			"Per la baita non è arrivato niente. Non arriva mai niente. Lassù.",
		],
		"segreto_grato:lettere_di_toni": [
			"Mh. Ogni notte dico: domani gliele porto. Adesso siamo in due a saperlo. Domani è più vicino.",
		],
		"ricatto_sfida:lettere_di_toni": [
			"Vuoi il sacco? Prendilo. Portaglielo tu, su per la salita. No? Allora vai.",
		],
		"ricatto_paga:lettere_di_toni": [
			"{soldi}. Con questi ci spedivo cento lettere. A lui ne bastava una.",
		],
		"segreto_ammette:fuoco": [
			"Avevo diciott'anni. Mi picchiava. Ho acceso la paglia e sono uscito. Lui no. Otto anni dentro. Ernesto è venuto a trovarmi. Uno solo. Basta così.",
		],
		"segreto_nega:fuoco": [
			"Sono stato via. Per lavoro. In Svizzera. Era una bella Svizzera.",
		],
		"segreto_grato:fuoco": [
			"Mh. Tu sai, e sei ancora seduto qui. Di solito a questo punto la gente si alza.",
		],
		"ricatto_mani:fuoco": [
			"Un uomo che mi faceva paura l'ho già avuto. Non tremo più. Adesso trema tu.",
		],
		"ricatto_sfida:fuoco": [
			"Ho già pagato. Otto anni. Tu quanto vali?",
		],
		"ricatto_paga:fuoco": [
			"{soldi}. Il conto l'avevo già saldato. Si vede che non finisce mai.",
		],
	}
