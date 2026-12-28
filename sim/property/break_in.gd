class_name BreakIn
extends RefCounted
## Una porta chiusa a chiave davanti a chi ha una cosa urgente da fare là dentro (richiesta
## dell'utente del 13/12/2026): l'appuntato che cerca qualcuno, chi è venuto a vedere dopo
## un allarme, chi corre a soccorrere un moribondo. Non resta lì impalato: bussa e chiama
## ("Aprite! Chi c'è là dentro?"); poi chi può la sfonda: l'appuntato sempre (è il suo
## mestiere), gli altri solo con un attrezzo adatto addosso (LockRules.FORCE_TOOLS:
## piccone, accetta, martello...). Chi non può continua a chiamare per un po' e poi
## rinuncia. Il corpo è in actors/npc/npc_break_in.gd.

## Secondi a bussare e chiamare prima di sfondare.
const KNOCK_SECONDS := 4.0
## Secondi di spallate (o di colpi d'accetta) per far saltare la serratura.
const FORCE_SECONDS := 3.5
## Ogni quanti secondi chi non può sfondare bussa e chiama di nuovo.
const CALL_EVERY := 7.0
## Dopo tanti secondi chi non può sfondare lascia perdere quella porta.
const GIVE_UP_SECONDS := 20.0
## Da più lontano di così (metri) non è più "alla porta".
const AT_DOOR := 3.5

const LINES := {
	&"porta_aprite": "[[Aprite! Chi c'è là dentro?|Ehi! Aprite questa porta!|C'è qualcuno? Aprite!]]",
	&"porta_sfondo": "[[Indietro! La butto giù!|Adesso la sfondo!|State indietro, la apro io!]]",
}


## L'attrezzo con cui `agent` può sfondare una porta, o null (cerca in tutto quello che ha
## addosso: in mano o in tasca).
static func tool_of(agent: AgentState) -> ItemInstance:
	if agent == null or agent.inventory == null:
		return null
	var best: ItemInstance = null
	for item: ItemInstance in agent.inventory.items:
		if LockRules.force_power(item) > 0.0 and (best == null or LockRules.force_power(item) > LockRules.force_power(best)):
			best = item
	return best


## Può sfondarla? L'autorità in servizio sempre, gli altri con un attrezzo adatto.
static func can_force(mind: NpcMind, is_officer: bool) -> bool:
	if mind == null or Childhood.is_child(mind):
		return false
	return is_officer or tool_of(mind.agent) != null
