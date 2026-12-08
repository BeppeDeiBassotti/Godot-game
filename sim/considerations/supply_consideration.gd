class_name SupplyConsideration
extends Consideration
## Vale solo quando il giro della roba è (broken = true) o non è (false) rotto
## (DrugSupply): quello della corriera porta la roba a Bill finché il giro va; se si
## rompe, Bill va da Ernesto, se c'è.

@export var broken: bool = false


func input(_mind: NpcMind, ctx: WorldContext) -> float:
	if DrugSupply.chain_broken(ctx) != broken:
		return 0.0
	return 1.0 if not broken or DrugSupply.fallback_open(ctx) else 0.0
