#!/usr/bin/env python3
"""Genera le frasi d'esempio per il mini-modello che capisce le risposte scritte.

Ogni riga è: atto <TAB> tono <TAB> frase. Le frasi nascono da modelli con pezzi
intercambiabili (soggetti, posti, momenti, modi di dire), nelle due forme tu/Lei,
con e senza cortesie, con qualche errore di battitura come farebbe un giocatore.
Tutto è deterministico (seme fisso): rilanciarlo dà lo stesso file.

Uso:  python3 tools/frasi/genera_frasi.py > /tmp/frasi.tsv
Poi:  python3 tools/frasi/addestra.py /tmp/frasi.tsv

Un atto nuovo: una voce in ATTI qui, una in PhraseActs (sim/dialogue/phrase_acts.gd)
e qualche riga in prova_a_mano.tsv per vedere se lo capisce davvero.
"""
import random
import sys

SEME = 1974
PER_ATTO = 1400

# "xnome" è il segnaposto di una persona: nel gioco il lettore mette "xnome" al posto
# dei nomi degli abitanti prima di passare la frase al modello.
CHI = ["xnome", "xnome", "xnome", "il xnome", "la xnome", "quel xnome", "mio nonno", "mia zia", "un amico",
       "un signore", "una vecchia", "il padrone", "il proprietario", "uno che non conosco", "mio padre", "un tizio"]
DOVE = ["in piazza", "all'osteria", "in chiesa", "alla miniera", "nel bosco", "alla cascina", "al pascolo",
        "alla fermata", "per strada", "vicino alla fontana", "dietro la chiesa", "sul sentiero", "a casa sua",
        "a casa di xnome", "davanti all'osteria", "qui", "qua vicino", "sotto una panchina", "lungo il torrente",
        "sulla strada della miniera", "in mezzo all'erba", "sul comodino", "fuori dalla porta", "giù al fiume"]
QUANDO = ["ieri", "ieri sera", "stamattina", "poco fa", "l'altro ieri", "due giorni fa", "tre giorni fa",
          "stanotte", "oggi", "una settimana fa", "tanto tempo fa", "anni fa", "prima", "un'ora fa", "adesso",
          "ieri mattina", "qualche giorno fa", "da sempre", "da anni", "stamani presto"]
COSA = ["lo", "la", "l'", "questo", "questa cosa", "quella foto", "il diario", "la chiave", "quest'affare", "la roba"]
POSTO = ["la miniera", "l'osteria", "la chiesa", "il bosco", "la piazza", "la cascina", "il pascolo", "la fermata"]
VOCE = ["va di notte alla miniera", "ruba", "ha rubato dalla cassa", "apre la posta degli altri", "è pieno di debiti",
        "nasconde qualcosa", "ha un debole per xnome", "ha litigato con xnome", "sta con xnome", "mente",
        "ha picchiato xnome", "gira armato", "vende l'osteria", "è entrato in casa di xnome", "parla male di te",
        "parla male di lei", "ha lasciato xnome", "ha preso una cosa non sua", "beve troppo"]

CORTESE_PRIMA = ["scusi, ", "mi scusi, ", "per favore, ", "guardi, ", "senta, ", "scusa, ", "per piacere, ",
                 "se posso, ", "con permesso, ", "abbia pazienza, ", "gentilmente, ", "mi perdoni, "]
CORTESE_DOPO = [", per favore", ", grazie", ", se non le dispiace", ", per cortesia", ", davvero", ", mi creda",
                ", glielo giuro", ", se non ti dispiace", ", grazie mille"]
BRUSCO_PRIMA = ["oh, ", "senti un po', ", "ascolta bene, ", "ma insomma, ", "cavolo, ", "ehi tu, ", "allora, ",
                "basta, ", "ma dai, ", "accidenti, ", "guarda che ", "te lo dico una volta: "]
BRUSCO_DOPO = [", capito?", ", chiaro?", ", e basta", ", punto", ", sveglia", ", e piantala", ", hai capito o no"]

# Per ogni atto: modelli. {chi} {dove} {quando} {cosa} {posto} {voce} vengono riempiti;
# "a|b" dentro <...> è una scelta a caso.
ATTI = {
    "trovato": [
        "<l'ho|l'ho|la ho|lo ho> <trovato|trovata|raccolto|raccolta> {dove}", "<l'ho|lo ho> trovat<o|a> {dove} {quando}",
        "era <per terra|a terra|lì per terra|abbandonato|buttato lì> {dove}", "{quando} <l'ho|la ho> trovat<o|a> {dove}",
        "<l'ho|l ho> trovat<o|a> <per terra|per caso|in giro>", "stava {dove}, <l'ho|la ho> <raccolto|presa su|tirata su>",
        "era {dove}, <non c'era nessuno|nessuno la guardava|qualcuno l'avrà persa>", "<l'ho|lho> <vista|visto> {dove} e <l'ho presa|l'ho raccolta|me la sono messa in tasca>",
        "<qualcuno|uno|chissà chi> <l'ha|la deve aver|l'avrà> <persa|perso|smarrita|lasciata cadere> {dove}", "trovat<o|a> {dove}", "{dove}, {quando}. era per terra",
        "<ci ho inciampato|l'ho pestata|mi è capitata tra i piedi> {dove}", "<giuro che|le assicuro che|ti dico che> <l'ho|la ho> solo trovat<o|a>",
        "<me lo|me la> sono <trovato|trovata|ritrovata> <davanti|tra i piedi> {dove}", "l'ha <trovato|trovata> il <cane|vento>, io <l'ho|lo ho> solo <raccolto|raccolta>",
        "era <caduto|caduta|cascata> {dove}", "<non l'ho rubata|non ho rubato niente>, era {dove}", "raccolt<o|a> da terra {quando}",
    ],
    "ricevuto": [
        "me <l'ha|lo ha|la ha> <dato|data|regalato|regalata|prestato|prestata|affidata|lasciata|consegnato> {chi}",
        "me <l'ha|lo ha> <dato|data|regalata> {chi} {quando}", "{chi} me <l'ha|la ha> <data|dato|regalato|prestata> {dove}",
        "è un <regalo|prestito|pensiero> di {chi}", "<l'ho|la ho> <avuta|avuto|ricevuta|ricevuto> da {chi}", "me l'ha <dato|data> <lei|lui> in persona",
        "<l'ho|lo ho> <comprato|comprata> da {chi}", "{chi} mi ha <chiesto|detto> di <tenerlo|tenerla|portarla|custodirla>",
        "{chi} me <l'ha|la ha> <venduta|venduto> {quando}", "<la tengo|lo tengo|la porto> per conto di {chi}", "me l'hai <dato|data> tu", "me l'ha <dato|data> lei",
        "<è stato|è stata> {chi} a <darmelo|darmela|regalarmela>", "{quando} {chi} me <l'ha|lo ha> <messo|messa> in mano", "regalo di {chi}", "da {chi}", "me l'hanno <data|dato|regalata>",
        "{chi} voleva che <la tenessi|lo tenessi|ce l'avessi> io", "me <l'ha|la ha> <passata|passato|mollata> {chi} {dove}",
    ],
    "mio": [
        "è <mio|mia>", "è <roba|cosa> mia", "<questo|questa> è <mio|mia> <da sempre|da anni|da una vita>", "<l'ho|la ho> <comprato|comprata> <io|coi miei soldi> {quando}",
        "è <di famiglia|della mia famiglia|un ricordo di famiglia>", "<ce l'ho|la ho|lo ho> <da sempre|da anni|da quando ero piccolo>", "<si sbaglia|ti sbagli>, è <mio|mia>",
        "<l'ho|la ho> <ereditato|ereditata> <da mio nonno|da mia madre|dai miei>", "<mi appartiene|appartiene a me>", "<è sempre stato|è sempre stata> <mio|mia>",
        "<l'ho|la ho> <portato|portata> <da casa|dalla città|con me quando sono arrivato>", "ne ho <uno|una> uguale, <questo|questa> è <il mio|la mia>",
        "<guardi|guarda> che è <mio|mia>", "<non è sua|non è di nessun altro>, è <mio|mia>", "<l'ho|lo ho> <fatto|fatta|costruita> io con le mie mani", "mi<o|a>, <punto|e basta|fine>",
        "<l'ho|la ho> <pagato|pagata> io", "l'ho <comprato|comprata> <al mercato|in città|a torino> {quando}",
    ],
    "rendo": [
        "<ha|hai> ragione, <tenga|tieni>", "<glielo|gliela|te lo|te la> <rendo|ridò|restituisco|riporto> <subito|adesso|volentieri>", "<ecco|eccola|eccolo>, <tenga|tieni|è sua|è tuo>",
        "<lo|la> <riporto|rendo|restituisco> a {chi}", "<se lo|se la|te la|te lo> <riprenda|riprendi|tenga|tieni>", "<stavo|volevo> <proprio |giusto |)><riportarlo|riportarla|renderla|restituirla>",
        "<va bene|d'accordo|ok>, <la rendo|lo rendo|la riporto|te la do>", "<non la voglio|non mi serve>, <la prenda|prendila|se la tenga>", "<gliela|glielo> <porto|riporto> io a {chi}",
        "<prenda|prendi|tenga pure>, è <sua|suo|tua|roba sua>", "<la|lo> <rimetto|riporto> <dov'era|al suo posto|a posto>", "<ecco qua|tieni qua|prego>", "<restituisco|rendo> tutto",
        "<mi dispiace|scusi>, <gliela|glielo|te la> <rendo|ridò>", "<la vuole|lo vuoi> indietro? <eccola|eccolo|tenga|tieni>", "ridare", "<gliela|te la> lascio",
    ],
    "rifiuto": [
        "non sono affari <suoi|tuoi|vostri>", "<si faccia|fatti> <gli|i> affari <suoi|tuoi>", "<non le|non ti> <devo|do> <spiegazioni|nessuna spiegazione|conto>",
        "<non rispondo|non dico niente|non parlo>", "<cosa le|che ti|che le> <importa|interessa|frega>", "<non la|non ti> riguarda", "<mi lasci|lasciami> <in pace|stare|perdere>",
        "<pensi|pensa> ai <fatti suoi|fatti tuoi|cavoli tuoi>", "<non le|non te lo> dico", "<e a lei|e a te> <cosa cambia|che cambia>", "<non ho niente da dire|niente da dichiarare>",
        "<chi è lei|chi sei tu> per <chiedermelo|farmi domande>", "<sono|saranno> <fatti|cavoli|affari> miei", "<non mi va|non ho voglia> di <parlarne|rispondere>", "no comment",
        "<la smetta|smettila> di <fare domande|impicciarti|ficcare il naso>", "<non devo|mica devo> <giustificarmi|rendere conto> <a lei|a te|a nessuno>", "impiccion<e|a>",
    ],
    "come_va": [
        "come <va|sta|stai|butta|andiamo>", "<tutto bene|tutto a posto|come ti senti|come si sente>", "come <va|vanno> <oggi|le cose|la vita|la giornata>", "<stai|sta> bene",
        "<che mi dice|che mi racconti|che si dice> <di bello|di lei|di te>", "come <te la passi|se la passa>", "<buongiorno|salve|ciao>, come <va|sta|stai>", "<la vedo|ti vedo> <stanco|giù|pensieroso|bene>, <tutto a posto|come mai>",
        "<giornata|settimana> <dura|pesante|lunga>", "<come procede|come gira>", "<va tutto bene|c'è qualcosa che non va>", "che faccia, <è successo qualcosa|cosa c'è>",
    ],
    "cosa_fai": [
        "cosa <sta facendo|stai facendo|fa|fai> <di bello|qui|adesso|>", "che <fa|fai|combina|combini> <qui|di bello|oggi>", "<a cosa|su cosa> <lavora|lavori|sta lavorando>",
        "<cos'è che fa|cos'è che fai>", "<di cosa si occupa|che lavoro fa|che mestiere fai>", "<ha da fare|hai da fare|è occupato|sei impegnato>", "cosa <ha|hai> in programma <oggi|stasera|per oggi>",
        "<dove va|dove vai|dove sta andando> <adesso|di bello|così di fretta>", "<che progetti ha|che programmi hai> <per oggi|stasera>", "<come passa|come passi> <le giornate|il tempo>",
        "<la disturbo|ti disturbo|disturbo>? <cosa fa|che fai>", "<cosa combina|che traffica|che stai trafficando>",
    ],
    "novita": [
        "<novità|notizie|news> <in paese|qui|da queste parti|>", "<cosa|che> si dice <in paese|in giro|qui>", "<è successo|succede> qualcosa <in paese|di nuovo|di strano>",
        "<ha sentito|hai sentito> qualcosa <in giro|di interessante|di nuovo>", "<che c'è|cosa c'è> di nuovo", "<mi racconti|raccontami> <qualcosa|le ultime|un pettegolezzo>",
        "<ci sono|girano> <voci|chiacchiere|pettegolezzi>", "<che aria tira|come vanno le cose> in paese", "<cosa mi sono perso|mi sono perso qualcosa>", "<sa|sai> qualcosa <di nuovo|che non so>",
        "<qualche|c'è qualche> <pettegolezzo|voce|storia> <in giro|nuova>", "<dimmi|mi dica> le ultime",
    ],
    "congedo": [
        "<arrivederci|ciao|addio|a presto|a dopo|buona giornata|buona serata|buonanotte|ci vediamo|alla prossima>", "<devo|ora devo|adesso devo> <andare|scappare|proprio andare>",
        "<la saluto|ti saluto|vi saluto>", "<vado|me ne vado|io vado|scappo>", "<grazie|grazie di tutto>, <arrivederci|ciao|a presto>", "<non la|non ti> <disturbo|trattengo> <oltre|più>",
        "<basta così|è tutto|per ora è tutto>, <grazie|ciao|arrivederci>", "<a domani|a più tardi|ci si vede>", "<buon lavoro|stammi bene|stia bene>", "<torno|ripasso> <dopo|più tardi|un'altra volta>",
        "<si è fatto tardi|è tardi>, <vado|devo andare>", "<fine|chiudiamo qui|finiamola qui>",
    ],
    "insulto": [
        "<lei è|sei> <un idiota|uno stupido|un cretino|un imbecille|antipatico|insopportabile|un bugiardo|un vecchio rimbambito|una strega|un pagliaccio>", "<mi sta|mi stai> <antipatico|sulle scatole|sul gozzo>",
        "<vada|vai|ma vai> <al diavolo|a quel paese|a farti friggere>", "<che faccia|che testa> da <scemo|fesso|schiaffi>", "<non capisce|non capisci> <niente|un tubo|un accidente>",
        "<stia zitto|stai zitto|taci|chiudi il becco>", "<lei|tu> <puzza|puzzi>", "<siete|sei|lei è> <ridicolo|patetico|penoso|una vergogna>", "<brutto|razza di> <scemo|idiota|zotico|villano>",
        "<fa|fai> schifo", "<non la|non ti> sopporto", "<che paese|che gente> di <zotici|matti|ignoranti>", "<sei|lei è> <proprio |davvero |>stupid<o|a>", "<vecchio|vecchia> <bacucco|scema|rimbambita>",
        "<sei|lei è> <uno stronzo|una stronza|un coglione|una testa di cazzo|un pezzo di merda|una merda|un bastardo|un figlio di puttana|una carogna|un deficiente|un rincoglionito>",
        "<vaffanculo|ma vaffanculo|vai a cagare|vada a cagare|vai a fare in culo|fottiti|si fotta|va a dar via il culo|vaffa>", "<brutto|brutta|razza di|pezzo di> <stronzo|stronza|bastardo|coglione|merda|deficiente|porco>",
        "<mi hai|mi ha> rotto <il cazzo|le palle|i coglioni>", "<non rompere|non mi rompa> <il cazzo|le palle|i coglioni|le scatole>", "<stronzo|coglione|bastardo|testa di cazzo|deficiente|carogna|porco|puttana|troia|zoccola>",
        "<sei|lei è> <una puttana|una troia|un porco|un verme|una bestia|un animale>", "<ti|le> puzza <il fiato|la bocca>, <stronzo|coglione|bestia>", "<chiudi|chiuda> quella <fogna|boccaccia|bocca di merda>",
    ],
    "parolaccia": [
        "<cazzo|merda|minchia|porca miseria|porca puttana|porca troia|porco cane|porca vacca|accidenti|mannaggia|cribbio|diamine>", "<che|ma che> <palle|schifo|merda|cazzo|rottura di palle|rottura di coglioni|sfiga|casino>",
        "<porca|porco> <miseria|puttana|troia|vacca|cane|boia|mondo|giuda>", "<cazzo|merda|minchia>, <che freddo|che nebbia|che posto|che giornata|che fatica|piove ancora|che paese>", "<ma|e> che cazzo <succede|è|è successo|dici|fate qui>",
        "<mannaggia|mannaggia la miseria|mannaggia a me|maledizione|maledetta miseria|dannazione>", "<che|questo è un> <posto|paese|tempo|freddo> di merda", "<madonna santa|cristo santo|gesù|oh signur|ostia|orco can|boia faus|sacramento>",
        "<non ci capisco|non si capisce> un cazzo", "<fa|c'è> un freddo <cane|porco|della madonna|boia>", "<sono|mi sono> <incazzato|incazzata|rotto le palle|rotto i coglioni|rotto il cazzo>", "<cazzo cazzo cazzo|merda merda|eccheccazzo|e che cazzo|ma porca>",
        "<me ne frego|chi se ne frega|chissenefrega|non me ne frega un cazzo|me ne sbatto>", "<che culo|che botta di culo|col cazzo|un cazzo|sto cazzo|stocazzo>",
    ],
    "scusa": [
        "<mi scuso|le chiedo scusa|ti chiedo scusa|chiedo perdono|scusami|mi perdoni|perdonami>", "<le devo|ti devo> delle scuse", "<ho sbagliato|ho fatto una stupidaggine|è stata colpa mia>, <mi dispiace|scusa|scusi>",
        "<mi dispiace|sono mortificato|sono dispiaciuto> per <quello che ho fatto|l'altra volta|ieri|come mi sono comportato>", "non <volevo|avrei dovuto> <offenderla|offenderti|farlo|dirlo>",
        "<mi sono comportato|sono stato> <male|da stupido|da villano>, <scusi|scusa|perdono>", "<può|puoi> perdonarmi", "<facciamo pace|mettiamoci una pietra sopra|amici come prima>",
        "<scusa|scusi> per <il furto|l'insulto|il disturbo|quella storia|tutto>", "<non succederà|non lo farò> più", "<sono venuto|volevo> <a chiederle|chiederti> scusa", "<perdono|scusate|sorry>",
    ],
    "chiede_dove": [
        "<dov'è|dove sta|dove trovo|dove posso trovare|dove si trova> {chi}", "<sa|sai> dov'è {chi}", "<ha visto|hai visto|avete visto> {chi}", "<cerco|sto cercando> {chi}",
        "{chi} dov'è <adesso|finito|andato>", "<mi sa dire|sai dirmi|mi dici> dove <trovo|sta|abita> {chi}", "dove <abita|vive|lavora|sta di casa> {chi}", "<dove lo trovo|dove la trovo>, {chi}",
        "<a quest'ora|adesso|di solito> dov'è {chi}", "<devo parlare con|ho bisogno di> {chi}, <dov'è|dove sta|sa dov'è>", "{chi} è <in casa|in giro|qui vicino|da queste parti>", "dove <si è cacciato|è andato a finire> {chi}",
    ],
    "chiede_opinione": [
        "<cosa|che> <pensa|pensi|ne pensa|ne pensi> di {chi}", "<che tipo|che persona|com'è> <è |>{chi}", "<le piace|ti piace|le sta simpatico|ti sta simpatico> {chi}", "<si fida|ti fidi> di {chi}",
        "<mi parli|parlami|mi dica qualcosa|dimmi qualcosa> di {chi}", "{chi} <com'è|che tipo è|è una brava persona|è affidabile>", "<che mi dice|che mi dici|cosa sa|cosa sai> di {chi}",
        "<secondo lei|secondo te> {chi} <è onesto|è a posto|è uno a posto|ci si può fidare>", "<la sua|la tua> opinione su {chi}", "<va d'accordo|vai d'accordo> con {chi}? <che ne pensa|che ne pensi>",
        "di {chi} <cosa pensa|che ne pensi|che idea ti sei fatto>", "<lo conosce|la conosci|conosce bene> {chi}? <com'è|che tipo è>",
    ],
    "chiede_rapporto": [
        "in che rapporti <è|sei|siete> con {chi}", "<lei e|tu e> {chi} <siete amici|state insieme|andate d'accordo|vi parlate|avete litigato>", "<cosa c'è|c'è qualcosa> tra <lei|te> e {chi}",
        "<siete|sei|è> <amici|amico|amica|in buoni rapporti|fidanzati> con {chi}", "<è vero che|si dice che> <lei e|tu e> {chi} <state insieme|vi vedete|avete litigato>", "com'è il <rapporto|legame> <tra lei e|tra te e|con> {chi}",
        "<lei|tu> e {chi} <come state messi|come siete messi|vi frequentate>", "<da quanto|da quando> <conosce|conosci> {chi}", "<le piace|ti piace> {chi}, <vero|eh>? <state insieme|c'è del tenero>",
        "<è innamorato|sei innamorata|ha una cotta|hai una cotta> <di|per> {chi}", "tra <voi due|te e {chi}|lei e {chi}> <come va|cosa c'è>",
    ],
    "chiede_posto": [
        "<cosa|che> <mi dice|mi dici|sa|sai> <di|su|del|della> {posto}", "<com'è|che posto è> {posto}", "<mi parli|parlami> <di|del|della> {posto}", "<è pericolos<o|a>|è apert<o|a>|c'è qualcuno a> {posto}",
        "<a che ora|quando> <apre|chiude|è aperta> {posto}", "<ci va|ci vai> <mai|spesso|ancora> <a|in|alla|al> {posto}", "<chi c'è|chi trovo|chi va> <a|in|alla|al> {posto}", "<cosa c'è|che c'è> <a|in|alla|al|su a> {posto}",
        "<le fa|ti fa> paura {posto}", "<cos'è successo|cosa è successo> <a|alla|in> {posto}", "<come ci arrivo|dov'è|da che parte è> {posto}", "{posto}, <che posto è|ci si può andare|è sicuro>",
    ],
    "verifica": [
        "è vero che {chi} {voce}", "<ho sentito|mi hanno detto|dicono|gira voce> che {chi} {voce}, <è vero|le risulta|ti risulta|conferma|confermi>", "<le risulta|ti risulta|sa se|sai se> <che |>{chi} {voce}",
        "<davvero|sul serio|ma è vero che> {chi} {voce}", "<mi conferma|mi confermi|può confermare> che {chi} {voce}", "{chi} {voce}: <vero o falso|è così|me lo conferma|ci credi>",
        "<sarà vero|è possibile|possibile> che {chi} {voce}", "<lei ci crede|tu ci credi|secondo lei è vero> che {chi} {voce}", "<non è che|è mica vero che> {chi} {voce}",
        "<vorrei sapere|voglio sapere|dimmi> se {chi} {voce} <davvero|sul serio|o no>",
    ],
    "racconta": [
        "<sa|sai|lo sa|lo sai> che {chi} {voce}", "<ho visto|ho sentito che|mi hanno detto che|dicono che|pare che|si dice che> {chi} {voce}", "{chi} {voce}, <lo sapeva|lo sapevi|glielo dico io|te lo dico io|l'ho visto io>",
        "<le dico una cosa|ti dico una cosa|senti questa|senta questa>: {chi} {voce}", "<non lo dica a nessuno|resti tra noi|acqua in bocca> ma {chi} {voce}", "<guardi che|guarda che|attento che|stia attento che> {chi} {voce}",
        "<ho una notizia|ho saputo una cosa>: {chi} {voce}", "<in giro|in paese|all'osteria> <dicono|si dice|raccontano> che {chi} {voce}", "{chi} {voce}. <l'ho visto coi miei occhi|me l'ha detto xnome|lo sanno tutti>",
        "<devo dirle|devo dirti|voglio dirle> <una cosa|che> {chi} {voce}",
    ],
    "entrare": [
        "<posso|potrei|si può|mi fa|mi fai|mi lascia> entrare", "<mi fa|mi fai> <accomodare|passare|venire dentro>", "<posso|potrei> <venire dentro|accomodarmi|entrare un momento|entrare in casa>",
        "<apra|apri|aprimi|mi apra> <la porta|per favore|un attimo>", "<fuori fa freddo|piove|si gela>, <posso entrare|mi fa entrare>", "<permesso|è permesso>", "<disturbo se entro|le dispiace se entro|ti dispiace se entro>",
        "<vorrei|volevo> entrare <un attimo|a parlare|due minuti>", "<parliamo|possiamo parlare> dentro", "<mi inviti|mi inviterebbe|mi offri> <dentro|un caffè in casa>", "<fammi|mi faccia|lasciami> entrare",
    ],
    "favore": [
        "<mi fa|mi fai|mi farebbe|mi faresti|posso chiederle|posso chiederti> un favore", "<ho bisogno|avrei bisogno> <di una mano|di un favore|del suo aiuto|del tuo aiuto>", "<mi aiuta|mi aiuti|mi dà una mano|mi dai una mano>",
        "<mi serve|mi servirebbe|avrei bisogno di> <qualcosa da mangiare|della legna|delle patate|un attrezzo|una cosa>", "<può|puoi|potrebbe|potresti> <darmi|prestarmi|procurarmi|vendermi> <qualcosa|una cosa|un po' di roba>",
        "<mi presta|mi presti|mi darebbe> <qualcosa|una mano|un attrezzo>", "<le chiedo|ti chiedo> <una cortesia|un piacere|un aiuto>", "<mi faccia|fammi> <un piacere|una cortesia|un favore>",
        "<cosa può|cosa puoi> fare per me", "<ha|hai> <qualcosa|niente> <per me|da darmi|da vendere>", "<potrebbe|potresti> aiutarmi con una cosa",
    ],
    "scopo": [
        "<cosa vuole|cosa vuoi|cosa desidera|cosa desideri> <dalla vita|davvero|più di tutto>", "<qual è|quale sarebbe> il <suo|tuo> <sogno|scopo|desiderio|obiettivo> <nella vita|più grande|>", "<cosa sogna|cosa sogni|a cosa aspira|a cosa aspiri>",
        "<perché resta|perché resti|cosa la tiene|cosa ti tiene> <qui|in questo paese|quassù>", "<cosa le manca|cosa ti manca|cosa vorrebbe|cosa vorresti> <nella vita|per essere felice|davvero>",
        "<è felice|sei felice|è contento della sua vita|sei contento della tua vita>", "<se potesse|se potessi> <cambiare una cosa|fare quello che vuole|andartene>, <cosa farebbe|cosa faresti>", "<che progetti ha|che progetti hai> per il futuro",
        "<per cosa vive|per cosa vivi|cosa conta davvero per lei|cosa conta per te>", "<ha|hai> un sogno <nel cassetto|>",
    ],
    "si": [
        "<sì|si|certo|certamente|volentieri|va bene|d'accordo|ok|okay|perfetto|ci sto|ci sarò|contaci|ci conti|sicuro|senz'altro|come no|affare fatto>", "<sì|certo|va bene>, <ci penso io|ci sarò|lo faccio|glielo porto|te lo porto|vengo>",
        "<ci penso io|me ne occupo io|lo faccio io|lascia fare a me|lasci fare a me>", "<vengo|verrò|ci vengo> <volentieri|di sicuro|stasera>", "<promesso|glielo prometto|te lo prometto|parola mia>", "<con piacere|molto volentieri|perché no>",
        "<accetto|accetto volentieri|andata>", "<sì sì|ma certo|eccome|assolutamente sì>",
    ],
    "no": [
        "<no|no grazie|non posso|non mi va|non ce la faccio|meglio di no|preferisco di no|direi di no|neanche per sogno|non se ne parla|assolutamente no|mi spiace ma no>", "<no|purtroppo no|mi dispiace>, <non posso|ho da fare|stasera non riesco|non ho tempo>",
        "<non ci sarò|non vengo|non verrò|stasera no>", "<non posso aiutarla|non posso aiutarti|non è cosa per me|si arrangi|arrangiati>", "<un'altra volta|sarà per un'altra volta|magari un'altra sera>", "<ho altri impegni|ho già da fare|sono occupato>",
        "<rifiuto|declino|passo|lascio perdere>", "<no no|ma no|proprio no|manco morto>",
    ],
    "scherzo": [
        "<la sa|la sai|sai> <quella del|quella della|la barzelletta del> <prete|minatore|contadino|carabiniere|cacciatore> <e della capra|che entra all'osteria|e del mulo|>", "<con questo freddo|con questa nebbia|con sto tempo> <pure le capre|anche le galline|perfino il campanile> <chiedono il cappotto|vogliono la sciarpa|si lamentano>",
        "<scherzo|sto scherzando|era una battuta|ahah|ah ah ah|hahaha>", "<in questo paese|qui> <il più giovane|l'unico sveglio|il più sobrio> è <il campanile|la fontana|il mulo>", "<le racconto|ti racconto|senti|senta> una <barzelletta|battuta|storiella>",
        "<che ridere|da morire dal ridere|fa ridere eh>", "<toc toc|chi è? il lupo|indovina indovinello>", "<se la miniera riapre|se nevica ancora|se piove> <mi faccio prete|mi compro una capra|mi trasferisco al mare>, ahah",
        "<lei è|sei> più <lento|testardo|silenzioso> <di un mulo|di una lumaca|del campanile>, <scherzo|si fa per ridere|ahah>", "<una risata|ridiamoci su|facciamoci due risate>", "<vuole|vuoi> sentire una <battuta|barzelletta>",
    ],
    "complimento": [
        "<che bella|che bel> <casa|orto|lavoro|osteria|sorriso|giardino|cane>", "<complimenti|bravo|brava|bravissimo|i miei complimenti> <per il lavoro|per la casa|davvero|>", "<lei è|sei> <molto gentile|una brava persona|simpatico|simpatica|in gamba|una persona speciale|proprio bravo>",
        "<mi piace|mi piace molto|adoro> <come lavora|come cucina|il suo orto|questo posto|parlare con lei|parlare con te>", "<la trovo|ti trovo> <bene|in forma|elegante|ringiovanito>", "<si vede|si capisce> che <ci tiene|ci sa fare|è del mestiere|sei bravo>",
        "<è un piacere|è sempre un piacere> <parlare con lei|vederla|vederti|parlare con te>", "<il suo vino|la sua minestra|la sua predica|le sue foto|il suo formaggio> <è|sono> <il migliore|buonissimo|una meraviglia|bellissime>",
        "<ha|hai> <un bel sorriso|delle belle mani|un cuore d'oro|buon gusto|proprio stile>", "<grazie|grazie mille|grazie di cuore>, <è stato gentilissimo|sei stato gentile|lei è un tesoro>", "<nessuno|non c'è nessuno> <bravo|gentile|in gamba> come <lei|te>",
    ],
    "flirt": [
        "<sei|lei è> <bellissima|bellissimo|stupenda|stupendo|bella da morire|uno schianto|affascinante|incantevole|proprio carina|proprio carino|molto bella|molto bello>", "<hai|ha> <degli occhi|due occhi|un viso|una bocca|uno sguardo> <stupendi|bellissimi|che incanta|da favola|che fa girare la testa|che non si dimentica>",
        "<mi piaci|mi piace lei|mi piaci tanto|mi piaci un sacco|lei mi piace molto|mi piaci da morire>", "<ti amo|la amo|ti voglio bene|sono innamorato di te|sono innamorata di te|sono innamorato di lei|mi sono innamorato|ho perso la testa per te|ho una cotta per te>",
        "<usciamo|esci|uscirebbe|ti va di uscire|le va di uscire> <insieme|con me> <stasera|una sera|sabato|domani sera|>", "<posso|ti posso|la posso> <baciarti|baciarla|baciare|darti un bacio|invitarti a cena|invitarla a cena|offrirti da bere|offrirle da bere>",
        "<sei|è> <fidanzata|fidanzato|sposata|sposato|libera|libero|single|impegnata|impegnato>", "<hai|ha> <il ragazzo|la ragazza|un fidanzato|una fidanzata|qualcuno|un uomo|una donna>", "<penso|ho pensato> <sempre|tutto il giorno|spesso|solo> a <te|lei>",
        "<non riesco|non posso> <a smettere di guardarti|a smettere di pensarti|a toglierti gli occhi di dosso|stare senza di te>", "<che occhi|che sorriso|che bocca|che gambe|che fisico> <che hai|che ha|>, <tesoro|bella|bello|splendore|>", "<ciao|ehi|buongiorno|buonasera> <bella|bello|bellezza|splendore|tesoro|dolcezza|amore|principessa|bel fusto>",
        "<dammi|mi dai|mi dia|mi dà> un <bacio|bacetto|abbraccio>", "<ti va|le va|vuoi|vuole> <una cena|un bicchiere|una passeggiata|ballare> <con me|noi due|solo noi due|al chiaro di luna>", "<sei|lei è> <la donna|l'uomo|la persona|la ragazza|il ragazzo> <più bella del paese|più bello del paese|dei miei sogni|della mia vita|che cercavo>",
        "<mi fai|mi fa> <battere il cuore|girare la testa|impazzire|arrossire|sognare>", "<vuoi|vuole> <sposarmi|stare con me|metterti con me|essere la mia ragazza|essere il mio ragazzo|venire a casa mia>", "<ti|la> <corteggio|sto corteggiando|voglio|desidero|sogno ogni notte>",
        "<facciamo l'amore|vieni a letto con me|dormiamo insieme|passiamo la notte insieme>", "<ti faccio|le faccio> la corte", "<sei|è> <sexy|una bomba|un bocconcino|da sposare|il mio tipo|proprio il mio tipo>", "<occhi belli|cuore mio|amore mio|tesoro mio|vita mia>",
    ],
    "schietto": [
        "<parliamoci chiaro|diciamoci la verità|senza giri di parole|glielo dico chiaro|te lo dico chiaro|parlo chiaro>", "<lei mi nasconde|tu mi nascondi|qui mi nascondete> qualcosa", "<non mi prenda|non mi prendere> in giro, <voglio la verità|dimmi la verità|mi dica com'è andata>",
        "<voglio|esigo|pretendo> <la verità|una risposta chiara|sapere come stanno le cose>", "<basta|niente> <giri di parole|storie|balle|chiacchiere>: <la verità|cosa è successo|come stanno le cose>", "<sia sincero|sii sincero|sia onesto|sii onesto> con me",
        "<la dico come la penso|dico quello che penso|sarò franco|sarò diretto>", "<secondo me|per me> <lei sbaglia|sbagli|sta sbagliando tutto|ti stai sbagliando>", "<mi dica|dimmi> le cose come stanno", "<non mi piace|non mi convince> come <si comporta|ti comporti|stanno le cose qui>",
        "<veniamo al dunque|andiamo al sodo|al sodo>",
    ],
    "minaccia": [
        "<le spacco|ti spacco|le rompo|ti rompo> <la faccia|le ossa|la testa|il muso>", "<parla|parli|dimmelo|me lo dica> o <ti ammazzo|la ammazzo|sparo|ti faccio male|finisce male|te ne pentirai|se ne pentirà>", "<ti ammazzo|la ammazzo|ti sparo|le sparo|ti faccio fuori|ti brucio la casa|le brucio la casa>",
        "<stia attento|stai attento|attento> a <quello che dice|quello che dici|come parli|come parla> <o sono guai|o finisce male|>", "<te la faccio pagare|gliela faccio pagare|me la pagherai|me la pagherà|la pagherai cara>", "<non mi costringa|non costringermi> a <farle male|farti male|usare questa|usare le mani>",
        "<so dove abita|so dove abiti|so dove dormi>", "<se non parla|se non parli|se non me lo dai|se non mi aiuti> <sono guai|ti pesto|la pesto|ti rovino|la rovino|lo dico a tutti>", "<vuole|vuoi> <vedere come sparo|finire male|un pugno|che ti meno>",
        "<dammi|mi dia> <tutto|i soldi|le chiavi|quello che ha> o <sparo|ti stendo|è peggio per te|è peggio per lei>", "<ti rovino|la rovino|ti distruggo|racconto a tutti il tuo segreto|dico a tutti quello che so>", "<questa è una minaccia|ti sto minacciando|guardati le spalle|si guardi le spalle>",
    ],
    "calma": [
        "<si calmi|calmati|stia calmo|stai calmo|calma|tranquillo|stia tranquillo|stai tranquilla|si rilassi>", "<non voglio|non cerco> <guai|problemi|rogne|litigare|fare del male a nessuno>", "<metto via|abbasso|poso> <l'arma|la pistola|il coltello|tutto>, <tranquillo|stia calmo|guardi>",
        "<non le faccio|non ti faccio> <niente|del male|nulla>", "<parliamone|ragioniamo|discutiamone> <con calma|da persone civili|tranquillamente>", "<non c'è bisogno|non serve> <di arrabbiarsi|di gridare|di agitarsi|litigare>",
        "<abbassi|abbassa> <la voce|le mani|i toni>, <per favore|non serve|su>", "<vengo|sono qui> in pace", "<è stato|era|c'è stato> <un malinteso|un equivoco|un errore>, <si calmi|calmati|mi lasci spiegare|lasciami spiegare>", "<piano|buono|buona|fermo>, <non è successo niente|va tutto bene|sono un amico>",
        "<non sono un nemico|non sono qui per rubare|sono dalla sua parte|sono dalla tua parte>", "<respiri|respira|faccia un bel respiro|su, su>",
    ],
    "accusa": [
        "<è stato lei|sei stato tu|siete stati voi> <a rubare|a prenderlo|a farlo|>", "<lei ha|tu hai> <rubato|mentito|preso una cosa non sua|fatto sparire la capra|ammazzato qualcuno|picchiato xnome>", "<lei è|sei> <un ladro|una ladra|un bugiardo|un assassino|un imbroglione|il colpevole>",
        "<so|lo so> <che è stato lei|che sei stato tu|cosa ha fatto|cosa hai fatto|tutto>", "<l'ho vista|ti ho visto|vi ho visti> <rubare|entrare in casa di xnome|con la roba di xnome|scappare>", "<confessi|confessa|ammettilo|lo ammetta>, <è stato lei|sei stato tu|l'ha presa lei|l'hai rubata tu>",
        "<lei mente|tu menti|sta mentendo|stai mentendo|è una bugia|sono tutte balle>", "<lei nasconde|tu nascondi> <la refurtiva|le prove|qualcosa della miniera> in casa", "<c'entra lei|c'entri tu> con <la miniera|il furto|la sparizione|quella storia>, <lo so|ne sono sicuro|è inutile negare>",
        "<ha la coscienza sporca|hai la coscienza sporca|hai qualcosa da nascondere|ha qualcosa da nascondere>", "<chi ha rubato|il ladro> <è lei|sei tu>", "<è colpa sua|è colpa tua|la colpa è sua|la colpa è tua>",
    ],
    "fuori_tema": [
        "<che ore sono|che giorno è oggi|quanti anni ha|quanti anni hai>", "<mi piace|adoro|odio> <la pizza|il calcio|la juve|il toro|il mare|la televisione|internet>", "<asdf|qwerty|aaaa|boh|mah|eh|uhm|bla bla bla|test|prova|123|xyz xyz>",
        "<il gatto|il cane|la luna|il treno|la macchina|il computer> <è sul tavolo|abbaia|è blu|non parte|vola|mangia la pasta>", "<domani|l'anno prossimo|a natale> <vado al mare|compro una moto|piove|cambio lavoro|mi sposo>", "<quanto fa|quanto costa> <due più due|un chilo di pane|un biglietto del treno|la benzina>",
        "<patate e cipolle|pane e salame|polenta e funghi|vino e gazzosa>", "<conosce|conosci|ha mai visto> <roma|milano|il papa|il presidente|la mia città|new york>", "<canta|balla|salta|suona> <una canzone|con me|la chitarra|il liscio>",
        "<ho fame|ho sonno|ho freddo|mi fa male un piede|ho perso l'autobus|mi annoio>", "<sei un robot|sei un programma|questo è un gioco|chi ti ha programmato|parli come un computer>", "<la vita è|il mondo è|il tempo è> <strana|bello|un mistero|tiranno|una ruota>",
        "<rosso|verde|sette|martedì|formaggio|tavolo|scarpa>", "<lorem ipsum|ciao mamma|uno due tre prova|supercalifragili>",
    ],
}


def scegli(rng, testo):
    """Risolve le scelte <a|b|c> e riempie i segnaposto."""
    out = []
    i = 0
    while i < len(testo):
        if testo[i] == "<":
            j = testo.index(">", i)
            out.append(rng.choice(testo[i + 1:j].split("|")))
            i = j + 1
        else:
            out.append(testo[i])
            i += 1
    s = "".join(out)
    for chiave, lista in (("{chi}", CHI), ("{dove}", DOVE), ("{quando}", QUANDO), ("{cosa}", COSA), ("{posto}", POSTO), ("{voce}", VOCE)):
        while chiave in s:
            s = s.replace(chiave, rng.choice(lista), 1)
    return " ".join(s.replace(")", "").split())


def sporca(rng, s):
    """Come scrive un giocatore: niente accenti, niente apostrofi, una lettera sbagliata."""
    r = rng.random()
    if r < 0.12 and len(s) > 6:
        i = rng.randrange(1, len(s) - 1)
        s = s[:i] + s[i + 1:]                      # lettera saltata
    elif r < 0.2 and len(s) > 6:
        i = rng.randrange(1, len(s) - 2)
        s = s[:i] + s[i + 1] + s[i] + s[i + 2:]    # due lettere scambiate
    elif r < 0.26 and len(s) > 6:
        i = rng.randrange(1, len(s) - 1)
        s = s[:i] + s[i] + s[i:]                   # lettera doppia
    if rng.random() < 0.3:
        s = s.replace("'", rng.choice(["", " "]))
    if rng.random() < 0.25:
        for a, b in (("è", "e"), ("à", "a"), ("ì", "i"), ("ò", "o"), ("ù", "u"), ("é", "e")):
            s = s.replace(a, b)
    r = rng.random()
    if r < 0.2:
        s += rng.choice([".", "!", "?", "...", "!!", "??"])
    if rng.random() < 0.15:
        s = s.upper() if rng.random() < 0.3 else s.capitalize()
    return s


# Atti che non si dicono "con cortesia" o "con malagrazia": il tono è già l'atto.
SENZA_TONO = {"insulto": "brusco", "minaccia": "brusco", "complimento": "cortese", "scusa": "cortese", "fuori_tema": "neutro",
              "rifiuto": "brusco", "calma": "cortese", "parolaccia": "brusco", "flirt": "cortese"}


def frase(rng, atto):
    s = scegli(rng, rng.choice(ATTI[atto]))
    tono = SENZA_TONO.get(atto, "neutro")
    r = rng.random()
    if atto not in SENZA_TONO or atto in ("rifiuto", "calma", "scusa"):
        if r < 0.22 and atto != "rifiuto":
            s = rng.choice(CORTESE_PRIMA) + s if rng.random() < 0.6 else s + rng.choice(CORTESE_DOPO)
            tono = "cortese"
        elif r < 0.4 and atto not in ("calma", "scusa"):
            s = rng.choice(BRUSCO_PRIMA) + s if rng.random() < 0.6 else s + rng.choice(BRUSCO_DOPO)
            tono = "brusco"
    return atto, tono, sporca(rng, s)


def main():
    rng = random.Random(SEME)
    viste = set()
    for atto in ATTI:
        fatte = 0
        tentativi = 0
        while fatte < PER_ATTO and tentativi < PER_ATTO * 30:
            tentativi += 1
            a, t, s = frase(rng, atto)
            if s in viste:
                continue
            viste.add(s)
            fatte += 1
            sys.stdout.write("%s\t%s\t%s\n" % (a, t, s))


if __name__ == "__main__":
    main()
