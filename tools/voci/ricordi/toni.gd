extends RefCounted
## Le battute di Tóni sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/toni.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"{chi} non sale più. {quando}. Ho dato una fetta di toma alla terra. Tu, dalla terra, stai lontano.",
			"Chi va piano muore vecchio, dicevano. {chi} no. E lo sappiamo in due, il perché. In tre, con la capra.",
		],
		"passato_spari": [
			"{quando}, quello sparo. Bianchina non ha dato latte per due giorni. Mi devi due giorni.",
			"Quassù si spara al lupo. E neanche. Tu {quando} hai sparato in mezzo alla gente. Il lupo ha più creanza.",
		],
		"passato_botte": [
			"Le mie ossa si ricordano di te. Quando viene brutto me lo dicono: neve, e poi tu.",
			"Mulo che scalcia non lo tengo in stalla. Tu {quando} hai scalciato.",
		],
		"passato_botte_altri": [
			"{chi} veniva su piano piano, dopo quel giorno. Mh. Una bestia ferita non la si picchia. Neanche una sana.",
			"Quello che hai fatto a {chi} si sa fin quassù. E quassù non si sa mai niente.",
		],
		"passato_furto": [
			"Da quel giorno conto le forme. Prima contavo solo le capre.",
			"Volpe che ha trovato il pollaio, torna. Io ti guardo, volpe.",
		],
		"passato_minaccia": [
			"{quando} hai fatto la voce grossa. Can che abbaia non morde. Ma io il cane lo tengo d'occhio lo stesso.",
			"Mi hai minacciato, {quando}. Bianchina masticava. Io pensavo. Penso ancora.",
		],
		"passato_tradito": [
			"{quando} mi avevi detto una cosa. Parola di margaro è pietra. La tua era neve di aprile.",
			"Tra il dire e il fare… lo sai com'è. Tu {quando} ti sei fermato al dire.",
		],
		"passato_insulto": [
			"Quello che mi hai detto {quando} l'ho lasciato fuori, al freddo. È ancora lì. Non è morto.",
			"Raglio d'asino non sale in cielo. Alla baita però sale. Il tuo l'ho sentito.",
		],
		"passato_bestia": [
			"La bestia. {quando}. Ho cinquant'anni di bestie addosso. Se ti giri, lo sento chi sei. Dall'odore.",
			"Uno che fa male a una bestia, da me non beve neanche l'acqua. Eh, Bianchina? Neanche l'acqua.",
		],
		"passato_salvato": [
			"Chi salva un margaro ha formaggio per la vita. Non è un proverbio. È così.",
			"Mh. Se sono qui a mungere, è per te. Bianchina, saluta. Ecco. Lei non saluta nessuno.",
		],
		"passato_aiuto": [
			"Una mano lava l'altra. Tu {quando} mi hai lavato tutte e due. Mh. Mi ricordo.",
			"Ho una toma che matura per te. Da quel giorno. Non aver fretta. Neanche lei ne ha.",
		],
		"passato_compagnia": [
			"{quando}. Mh. Non era male. Per essere gente.",
			"Bianchina chiede quando torni a far due chiacchiere, come quella volta. Io no. Lei.",
		],
		"passato_abitudine": [
			"Sali sempre. Ormai la strada la conosci meglio del tuo piede.",
			"Le capre non alzano più la testa, quando arrivi. È il complimento più grosso che hanno.",
		],
		"passato_perdonato": [
			"Quella vecchia cosa l'hanno mangiata le capre. Mangiano tutto.",
			"Dopo la neve viene l'erba. Siamo all'erba. Va bene così.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Mh. A ognuno il suo versante. In mezzo c'è un torrente. Troppo stretto.",
			"Quando sento {chi} che sale, metto fuori il cane. Non ho un cane. Me lo faccio prestare.",
		],
		"chiedi_legame_detesta_segreto": [
			"Eh, Bianchina, glielo diciamo? {chi} mi sta sullo stomaco come la polenta fredda. Mh. Acqua in bocca.",
			"Con {chi} saluto. Costa niente. Poi sputo. Anche quello costa niente.",
		],
		"banco_fuori_turno": [
			"Mh. Adesso no. Ho finito. Le bestie no, ma con te ho finito.",
			"Il formaggio dorme. Torna quando è ora.",
		],
		"segreto_ammette:canapaia": [
			"Mh. Sì. È troppa, per uno solo. Il resto lo do a Bill. Lui lo vende, io ci compro il fieno. Le capre pensano che sia rosmarino.",
		],
		"segreto_nega:canapaia": [
			"È per le bestie. Fa bene alle capre. Guarda Bianchina che faccia serena.",
		],
		"segreto_grato:canapaia": [
			"Mh. Siediti. Quella nella pipa è di quella buona. Chi tace, da me, fuma.",
		],
		"ricatto_sfida:canapaia": [
			"L'erba cresce lo stesso, che tu parli o no. Va' giù, va'.",
		],
		"ricatto_paga:canapaia": [
			"{soldi}. Sanno di canapa. Se te li annusa il cane dell'appuntato, sono tuoi.",
		],
		"segreto_ammette:toma_per_il_lungo": [
			"La lascio sul sasso, la sera. Una fetta. Ho visto le luci, sul sentiero di là. E quella puzza. La mattina la toma non c'è più. Quindi ha fame. E finché mangia la mia toma, non mangia me.",
		],
		"segreto_nega:toma_per_il_lungo": [
			"È per le volpi. Le volpi hanno i loro diritti.",
		],
		"segreto_grato:toma_per_il_lungo": [
			"Mh. Una sera vieni su. Stiamo zitti e guardiamo il sasso. Porta una giacca.",
		],
		"ricatto_sfida:toma_per_il_lungo": [
			"Vuoi i soldi per una fetta di formaggio? Allora mettiti tu sul sasso, stasera. Vediamo chi passa.",
		],
		"ricatto_paga:toma_per_il_lungo": [
			"{soldi}. Lui almeno si contenta della toma.",
		],
		"segreto_ammette:larice": [
			"Non è mai arrivata in Francia. Si litigava. Il dirupo era lì. Un passo. L'ho portata sotto il larice, che le piaceva. E poi ho detto a tutti che era scappata, perché così almeno, nella storia, era viva.",
		],
		"segreto_nega:larice": [
			"È scappata con un francese, nel '79. Lo sanno tutti. L'ho detto io a tutti.",
		],
		"segreto_grato:larice": [
			"Mh. Sono più di quarant'anni che non lo dico neanche alla capra. Se vieni su, un giorno ti dico come si chiamava.",
		],
		"ricatto_mani:larice": [
			"Tu, il suo posto, non lo nomini. Non lo vendi. Bianchina, spostati.",
		],
		"ricatto_sfida:larice": [
			"Dillo. Sono vecchio. Se mi mettono sotto quel larice anche me, va bene uguale.",
		],
		"ricatto_paga:larice": [
			"{soldi}. Prendi e scendi. Di qua, non dalla parte del larice.",
		],
	}
