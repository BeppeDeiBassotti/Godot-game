class_name PlayerAlias
extends RefCounted
## Come un abitante chiama il giocatore (stato puro, in NpcMind.player_alias): il nome che
## il giocatore gli ha detto presentandosi, e se ha scoperto che in giro ne usa altri.
## Le regole stanno in PlayerNames (sim/social/player_names.gd) e, nel dialogo, in
## NameTalk. Vedi docs/sistemi/dialoghi.md, "Il nome del giocatore".

## Cosa pensa del nome che gli è stato detto.
enum Doubt {
	NONE,     ## niente da dire: è il suo nome
	NOTICED,  ## ha scoperto che in giro si fa chiamare in un altro modo: glielo chiederà
	CLEARED,  ## gliel'ha chiesto e la spiegazione l'ha convinto
	LIAR,     ## gliel'ha chiesto e non ci crede: per lui è uno che dà nomi falsi
}

## Il nome che il giocatore gli ha detto ("" = non gliel'ha detto).
var name: String = ""
var doubt: Doubt = Doubt.NONE
## Quanti nomi diversi del giocatore aveva già messo in conto (un nome nuovo in più
## fa ripartire il dubbio, anche dopo un chiarimento).
var counted: int = 0
## Il giocatore non ha voluto dirgli come si chiama.
var refused: bool = false


## Lo chiama per nome senza riserve.
func trusts_name() -> bool:
	return name != "" and (doubt == Doubt.NONE or doubt == Doubt.CLEARED)


func to_dict() -> Dictionary:
	return {"name": name, "doubt": Doubt.keys()[doubt], "counted": counted, "refused": refused}


static func from_dict(d: Dictionary) -> PlayerAlias:
	var a := PlayerAlias.new()
	a.name = String(d.get("name", ""))
	a.doubt = Doubt.get(String(d.get("doubt", "NONE")), Doubt.NONE) as Doubt
	a.counted = int(d.get("counted", 0))
	a.refused = bool(d.get("refused", false))
	return a
