class_name ClueBook
extends RefCounted
## Il punto solo in cui un evento che il giocatore vive già (un oggetto trovato, una
## cosa guardata da vicino, una voce sentita) viene confrontato con gli indizi dei
## segreti (scheda 18, S3). Lo chiama PlayerKnowledge: nessuna porta nuova.
## Ogni funzione restituisce gli indizi trovati adesso per la prima volta.


## Ha trovato, raccolto o letto un oggetto.
static func item(catalog: SecretCatalog, knowledge: PlayerKnowledge, item_id: StringName, hour: float) -> Array[Clue]:
	return _find(knowledge, catalog.clues_for(Clue.Kind.ITEM, item_id), hour, SecretRules.HOW_FOUND)


## Ha guardato da vicino una cosa (PlayerKnowledge.thing_id, o l'id di un world/indizio.gd).
static func seen(catalog: SecretCatalog, knowledge: PlayerKnowledge, thing: StringName, hour: float) -> Array[Clue]:
	var valid: Array[Clue] = []
	for c in catalog.clues_for(Clue.Kind.PLACE, thing):
		if c.valid_at(fposmod(hour, 24.0)):
			valid.append(c)
	return _find(knowledge, valid, hour, SecretRules.HOW_SEEN)


## Ha esaminato un oggetto che è un indizio (world/indizio.gd, tasto E): segna la cosa
## come vista (e gli indizi che valgono adesso) e dice cosa scrivere nella pagina: le righe degli indizi che il giocatore ha di questa cosa e
## la nota in fondo. Gli indizi appena trovati escono dagli avvisi (li dice già la pagina).
static func examine(knowledge: PlayerKnowledge, thing: StringName, hour: float) -> Dictionary:
	var clues := knowledge.secrets_catalog().clues_for(Clue.Kind.PLACE, thing)
	var had: Dictionary = {}
	for c in clues:
		had[c.id] = knowledge.has_clue(c.id)
	knowledge.see(thing, hour)
	var rows: Array[String] = []
	var fresh := false
	for c in clues:
		if not knowledge.has_clue(c.id):
			continue
		rows.append(c.note)
		if not had[c.id]:
			fresh = true
			knowledge.fresh_clues.erase(c.id)
	var footer := ""
	if rows.is_empty():
		rows.append("Lo guardi bene da tutte le parti, ma adesso non ti dice niente di strano.")
	elif fresh:
		footer = "Segnato nel taccuino (J)."
	else:
		footer = "È già nel taccuino (J)."
	return {"rows": rows, "footer": footer}


## Ha sentito una voce (raccontata a lui o origliata): se è il fatto di un segreto,
## da adesso è almeno un sospetto.
static func heard(catalog: SecretCatalog, knowledge: PlayerKnowledge, m: Memory, hour: float) -> Array[Clue]:
	var out: Array[Clue] = []
	var secret := catalog.by_fact(m.key())
	if secret != null and secret.holders().has(m.heard_from):
		# l'ha detto uno che c'è dentro: era un discorso riservato, origliato
		for c in secret.clues:
			if c.kind == Clue.Kind.OVERHEARD and knowledge.find_clue(c.id, hour, SecretRules.HOW_HEARD):
				out.append(c)
		if not out.is_empty():
			return out
	if secret != null and knowledge.find_clue(Clue.heard_id(secret.id), hour, SecretRules.HOW_HEARD):
		var c := Clue.new()
		c.id = Clue.heard_id(secret.id)
		c.secret_id = secret.id
		c.kind = Clue.Kind.TESTIMONY
		c.ref = m.heard_from
		c.strength = SecretRules.HEARD_STRENGTH
		out.append(c)
	return out


## `speaker` si è lasciato scappare qualcosa di un segreto altrui (SecretSlip): l'indizio
## scritto per lui se c'è, altrimenti quello generico "l'ho sentito dire".
static func testimony(knowledge: PlayerKnowledge, secret: Secret, speaker: StringName, hour: float) -> bool:
	var written := secret.clue_for(Clue.Kind.TESTIMONY, speaker)
	if written != null:
		return knowledge.find_clue(written.id, hour, SecretRules.HOW_TOLD)
	return knowledge.find_clue(Clue.heard_id(secret.id), hour, SecretRules.HOW_TOLD)


static func _find(knowledge: PlayerKnowledge, clues: Array[Clue], hour: float, how: String) -> Array[Clue]:
	var out: Array[Clue] = []
	for c in clues:
		if knowledge.find_clue(c.id, hour, how):
			out.append(c)
	return out
