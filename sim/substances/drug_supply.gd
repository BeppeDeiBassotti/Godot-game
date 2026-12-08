class_name DrugSupply
extends RefCounted
## Da dove arriva la roba di Bill (storia decisa dall'utente l'08/12/2026): la metanfetamina
## del laboratorio va in città con Aldo, al Biondo, e torna al dettaglio con "quello della
## corriera", che la porta a Bill alla fermata. Se il giro si rompe (Aldo morto o in cella),
## Bill la chiede a Ernesto, di nascosto, la domenica mattina (segreto `roba_a_bill`).

## Chi porta la roba in città: senza di lui il giro si ferma.
const RUNNER := &"aldo"
## A chi si rivolge Bill quando il giro è rotto.
const FALLBACK := &"ernesto"


## Il giro della città è rotto? (chi la porta giù non c'è più, è morto o è in cella)
static func chain_broken(ctx: WorldContext) -> bool:
	return not _free(ctx, RUNNER)


## C'è qualcuno in paese da cui prenderla quando il giro è rotto?
static func fallback_open(ctx: WorldContext) -> bool:
	return _free(ctx, FALLBACK)


static func _free(ctx: WorldContext, id: StringName) -> bool:
	if ctx == null:
		return true
	if ctx.minds.is_empty():
		return true  # nei test senza paese: il giro va come sempre
	var mind := ctx.minds.get(id) as NpcMind
	return mind != null and not mind.is_dead() and not ctx.jailed.has(id)
