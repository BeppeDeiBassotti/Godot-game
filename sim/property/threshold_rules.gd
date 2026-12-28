class_name ThresholdRules
extends RefCounted
## La soglia della parte privata (scheda 20, primo aggancio delle stanze): in una
## bottega o in un ufficio aperti il piano di sotto è di tutti, ma di sopra abita
## qualcuno. Chi comincia a salire sotto gli occhi di chi ci abita viene fermato e deve
## dire dove va (ThresholdTalk); se sale lo stesso è un intruso (VisitRules), subito.
## Finché non ci sono le stanze vere (RoomMap, con le piante nuove) la parte privata si
## riconosce dalla quota: più in alto del pavimento del locale pubblico, nello stesso
## edificio dove sta la casa. Vedi docs/sistemi/percezione_e_proprieta.md.

enum Step { NONE, ASK, INTRUSION }

## Metri sopra il pavimento del locale pubblico da cui "sta salendo" (due, tre gradini).
const CLIMB_START := 0.55
## La casa deve stare almeno così più in alto del locale per essere "di sopra".
const HOME_ABOVE := 1.5
## Ore di gioco in cui la domanda fatta vale ancora: chi risale prima è un intruso.
const ASK_AGAIN_HOURS := 1.0
## Ore di gioco lasciate per tornare giù dopo la domanda (circa sei secondi veri).
const GRACE_HOURS := 0.04

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"soglia_chiede": "[[Ehi, un momento|Fermo lì|Alt]]! [[Dove <<va|vai>>?|Dove <<crede|credi>> di andare?]] [[Di sopra è casa mia.|Lì sopra ci abito io.|Di sopra è privato.]]",
	&"soglia_chiede_dura": "[[Ehi! Giù da lì!|Fermo! Non un passo di più!]] [[Di sopra è casa mia. Cosa <<cerca|cerchi>>?|Cosa <<va|vai>> a fare in casa mia?]]",
	&"soglia_scusa": "[[Ecco, bravo. Di sopra non c'è niente per <<lei|te>>.|Può capitare. Ma di sopra non si sale.|Va bene, va bene. Qui sotto quanto <<vuole|vuoi>>.]]",
	&"soglia_occhiata": "[[Un'occhiata la <<dà|dai>> qui sotto. Di sopra è roba mia.|Da guardare, di sopra, non c'è niente. <<Resti|Resta>> giù.]]",
	&"soglia_permesso": "[[Mh. Va bene, ma un momento solo. E non <<tocchi|toccare>> niente.|Se proprio <<deve|devi>>. Ma <<faccia|fai>> in fretta, e mani a posto.]]",
	&"soglia_rifiuta": "[[No. Di sopra non sale nessuno.|Neanche per idea. Casa mia è casa mia.|No, <<guardi|guarda>>, no. Quello che <<le|ti>> serve è qui sotto.]]",
	&"soglia_scusa_creduta": "[[Ah. Ecco. <<Si figuri|Figurati>>, capita.|Ah, era quello. Va bene, va bene.|Mh. Allora giù, che di sopra non c'è niente del genere.]]",
	&"soglia_scusa_smascherata": "[[Sì, sì. E io sono la regina d'Inghilterra. Giù.|Ma <<mi faccia|fammi>> il piacere. Giù da lì, e alla larga.|Me la segno, questa. Giù.]]",
	&"soglia_ignorata": "[[Ehi! Dico a <<lei|te>>! Ehi!|Ma <<è|sei>> sordo? Giù da lì!|Non <<faccia|fare>> finta di niente! Torni giù!]]",
	&"soglia_sfida": "[[Ah, non sono affari miei? È casa mia! <<Provi|Prova>> a salire e vediamo.|Bella questa. Un gradino ancora e chiamo gente.]]",
}


## `public` è un locale aperto a tutti adesso (bottega con qualcuno al banco, ufficio
## in orario) e `home` una casa di qualcuno che gli sta sopra.
static func guards(public: PlaceInfo, home: PlaceInfo, hour: float, shop_open: bool = true) -> bool:
	if public == null or home == null or public.owner_id != &"" or home.owner_id == &"":
		return false
	if not (public.has_tag(&"pubblico") or public.has_tag(&"bottega")):
		return false
	if not public.is_open(hour) or (public.has_tag(&"bottega") and not shop_open):
		return false  # a locale chiuso è già casa d'altri dappertutto (PerceptionRules)
	return home.position.y - public.position.y >= HOME_ABOVE


## Chi sta a quota `y` ha cominciato a salire verso la parte privata.
static func is_private_side(public: PlaceInfo, y: float) -> bool:
	return public != null and y - public.position.y >= CLIMB_START


## Può salire senza che nessuno dica niente: ospite, o uno di cui si fida molto.
static func may_pass(host: NpcMind, who: StringName, now: float) -> bool:
	if VisitRules.is_guest(host, who, now):
		return true
	return host.trust_for(who) >= VisitRules.WELCOME_TRUST and host.hostility_toward(who) == Hostility.Level.NONE


## Cosa fa `host` adesso che `who` è oltre la soglia. `noticed` = lo vede o lo sente,
## `asked_hour` = quando gliel'ha chiesto l'ultima volta (negativo = mai).
static func step(host: NpcMind, who: StringName, noticed: bool, asked_hour: float, now: float) -> Step:
	if host == null or not noticed or host.is_asleep() or host.is_knocked_out():
		return Step.NONE
	if may_pass(host, who, now):
		return Step.NONE
	# con chi non gli rivolge più la parola non c'è niente da chiarire
	if Hostility.refuses_talk(host.hostility_toward(who)):
		return Step.INTRUSION
	if asked_hour < 0.0 or now - asked_hour > ASK_AGAIN_HOURS:
		return Step.ASK
	# ha fatto finta di niente (ThresholdTalk.ignore): niente tempo per tornare giù
	var rel: Relationship = host.relationships.get(who)
	if rel != null and rel.has_tag(&"threshold_ignored"):
		return Step.INTRUSION
	return Step.INTRUSION if now - asked_hour >= GRACE_HOURS else Step.NONE
