extends RefCounted
## L'indole di ogni abitante (dalla bibbia dei personaggi, docs/personaggi/): paure, modo
## di andare nel panico, regali che ama e che lo offendono, desideri. La scrive nelle
## schede tools/build_npcs.gd; cosa fa ogni campo lo dicono Fears, Panic, GiftTalk e
## WishTalk. La prima paura è quella che confida. I desideri si leggono nel taccuino del
## giocatore: niente che tradisca un segreto.
##
## Le sostanze (grappa, vino, trinciato) non stanno tra i regali: si offrono (OfferTalk).


const INDOLE := {
	&"ernesto": {
		"fears": [&"fuoco", &"campana", &"divise"], "panic": &"fa_muro",
		"loved": [&"pipa", &"coltello", &"legna"], "hated": [&"libro", &"libro_vecchio", &"guida_funghi", &"rotolo_banconote"],
		"small": "vincere una mano a carte al dottore", "items": [&"mazzo_carte"],
		"medium": "finire la legna prima della neve"},
	&"ines": {
		"fears": [&"buio", &"urla"], "panic": &"urla",
		"loved": [&"ricettario", &"vaso_lavanda"], "hated": [&"coltello", &"randello"],
		"small": "qualcosa di profumato da tenere sul davanzale", "items": [&"vaso_lavanda", &"vaso_geranio"],
		"medium": "vincere il premio di una rivista di cucina"},
	&"michele": {
		"fears": [&"urla", &"folla", &"campana"], "panic": &"sparisce",
		"loved": [&"specchio", &"penna", &"libro", &"libro_vecchio"], "hated": [&"torcia", &"vaso_caramelle"],
		"small": "che la gazza torni ogni giorno", "items": [&"specchio"],
		"medium": "un libro che sta nella vetrina della Pina"},
	&"rosa": {
		"fears": [&"bosco_di_notte", &"zombie"], "panic": &"raduna",
		"loved": [&"giornale", &"vaso_geranio"], "hated": [&"ricettario"],
		"small": "sapere le novità prima degli altri", "items": [&"giornale"],
		"medium": "un'annata buona all'osteria, di quelle che si mette via qualcosa"},
	&"gigi": {
		"fears": [&"armi", &"divise"], "panic": &"si_nasconde",
		"loved": [&"mazzo_carte"], "hated": [&"statuina_omino", &"statuina_capra"],
		"small": "vincere a carte un giovedì, almeno uno", "items": [&"mazzo_carte"],
		"medium": "che la cassa torni al primo colpo, per un mese di fila"},
	&"pina": {
		"fears": [&"ladri"], "panic": &"si_chiude",
		"loved": [&"quaderno", &"penna"], "hated": [&"rotolo_banconote", &"genziana", &"rododendro", &"stella_alpina", &"vaso_geranio", &"vaso_lavanda"],
		"small": "che tutti paghino entro sabato", "items": [&"quaderno"],
		"medium": "mandare Nino alla scuola media in città"},
	&"nino": {
		"fears": [&"buio", &"urla"], "panic": &"scappa",
		"loved": [&"vaso_caramelle", &"capo_berretto_da_appuntato_nero"], "hated": [&"libro", &"libro_vecchio"],
		"small": "una caramella", "items": [&"vaso_caramelle"],
		"medium": "un berretto da carabiniere, ma vero"},
	&"don_livio": {
		"fears": [&"campana", &"fuoco", &"divise"], "panic": &"prega",
		"loved": [&"libro", &"scacchiera"], "hated": [&"foto_seminario"],
		"small": "che Bill, stasera, mangi qualcosa di caldo", "items": [&"minestra"],
		"medium": "rifare il tetto della chiesa"},
	&"giulia": {
		"fears": [&"biciclette", &"divise"], "panic": &"scappa",
		"loved": [&"macchina_fotografica", &"libro", &"giornale"], "hated": [&"bicicletta", &"breviario"],
		"small": "scrivere un capitolo al giorno", "items": [&"penna", &"fogli"],
		"medium": "una buona notizia da lontano"},
	&"ottavio": {
		"fears": [&"fuoco", &"divise"], "panic": &"fa_muro",
		"loved": [&"collare", &"mela", &"campanaccio"], "hated": [&"fiammiferi", &"accendino", &"fiaccola", &"libro"],
		"small": "che Ginevra mangi", "items": [&"mela", &"carota"],
		"medium": "che Ernesto lo inviti a casa sua, una volta"},
	&"aldo": {
		"fears": [&"divise"], "panic": &"ordina_e_scappa",
		"loved": [&"timbro", &"penna", &"calamaio", &"diploma_onorario"], "hated": [&"ritratto", &"campanaccio", &"collare"],
		"small": "un'ordinanza che tutti rispettino", "items": [&"timbro"],
		"medium": "una targa d'ottone nuova sulla facciata del municipio"},
	&"chiara": {
		"fears": [&"buio"], "panic": &"protegge",
		"loved": [&"libro", &"libro_vecchio", &"penna", &"gesso"], "hated": [&"rotolo_banconote"],
		"small": "una lettera che aspetta da mesi, e intanto qualcosa da leggere", "items": [&"libro", &"libro_vecchio"],
		"medium": "rimettere a posto la scuola, aula per aula"},
	&"ettore": {
		"fears": [&"sangue", &"morti", &"armi", &"divise"], "panic": &"panico_poi_soccorre",
		"loved": [&"stetoscopio", &"tabella_vista", &"capo_maglia_con_sciarpa_verde", &"capo_maglia_con_sciarpa_viola"],
		"hated": [&"genziana", &"rododendro", &"stella_alpina", &"vaso_geranio", &"vaso_lavanda", &"carne_cruda"],
		"small": "una giornata senza sintomi", "items": [&"capo_maglia_con_sciarpa_verde", &"capo_maglia_con_sciarpa_viola"],
		"medium": "invitare a cena la maestra"},
	&"toni": {
		"fears": [&"bosco_di_notte", &"divise"], "panic": &"si_chiude",
		"loved": [&"campanaccio", &"pipa", &"collare"], "hated": [&"macchina_fotografica", &"genziana", &"rododendro", &"stella_alpina"],
		"small": "un campanaccio nuovo per la Bianchina", "items": [&"campanaccio"],
		"medium": "ricevere una lettera, una qualunque"},
	&"cuccurullo": {
		"fears": [&"freddo", &"bosco_di_notte", &"zombie"], "panic": &"affronta_tremando",
		"loved": [&"pomodoro", &"capo_maglia_con_sciarpa_verde", &"capo_maglia_con_sciarpa_viola"], "hated": [],
		"small": "una giornata di sole, senza un filo di vento", "items": [&"capo_maglia_con_sciarpa_verde", &"capo_maglia_con_sciarpa_viola"],
		"medium": "scoprire da dove arriva la roba che gira in paese"},
	&"bill": {
		"fears": [&"freddo", &"divise"], "panic": &"si_nasconde",
		"loved": [&"rotolo_banconote", &"barattolo_monete", &"minestra", &"pane", &"salame", &"formaggio"], "hated": [&"ritratto"],
		"small": "un euro", "items": [&"barattolo_monete", &"rotolo_banconote"],
		"medium": "riempire la lattina prima di un certo compleanno"},
}


static func apply(p: Personality, id: StringName) -> void:
	var row: Dictionary = INDOLE[id]
	p.fears.assign(row["fears"])
	p.panic_style = row["panic"]
	p.gifts_loved.assign(row["loved"])
	p.gifts_hated.assign(row["hated"])
	p.wish_small = row["small"]
	p.wish_medium = row["medium"]
	p.wish_items.assign(row["items"])
