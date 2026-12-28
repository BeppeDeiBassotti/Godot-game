extends RefCounted
## Aiutanti per scrivere la voce di un abitante (VoiceProfile). Un file per abitante in
## questa cartella: `static func voice() -> VoiceProfile`. Poi
## `godot --headless --path . --script res://tools/build_voices.gd` scrive
## data/dialogue/voci/<abitante>.tres (si possono ritoccare nell'editor, ma rilanciare
## lo script li riscrive).
##
## Nelle frasi:
##   {segnaposto}   gli stessi della battuta di ripiego di quella situazione
##                  (+ {saluto}, {npc}, {azione}, {sto} per quelle dette nel dialogo; ((maschile|femminile)) si accorda con {oggetto} o {arma});
##   [[a|b]]        varianti, ne sceglie una;
##   <<Lei|tu>>     registro: la prima se dà del Lei a chi ascolta, la seconda se dà del tu.
## Chiave: "situazione", "lamentela:bisogno", "segreto_ammette:segreto" (anche `ricatto_*`
## e `denuncia_*`: la battuta per quel segreto preciso, vince su quella per tutti), e dopo @ le condizioni:
##   @bassa (umore sotto 35), @alta (umore sopra 70), @amico (affetto per il giocatore
##   da 30), @nemico (affetto sotto -15), @notte (21-5), @mattina (5-12), @sera (17-23),
##   @su=rosa (opinione su Rosa), @su=rosa+ (se le vuole bene), @su=rosa- (se no),
##   @scosso (le ore dopo uno spavento: MoodRules.SHAKEN),
##   @lavoro (solo al suo posto di lavoro: Rosa all'osteria), @casa (a casa sua),
##   @ospite (in casa d'altri), @fuori (in giro). Vedi RoleRules: una frase che nomina il
##   posto ("qui all'osteria", "un bicchiere?") va legata al ruolo, e il ruolo opposto
##   deve avere la sua, perché fuori dal lavoro l'abitante parli da paesano.

## Lo stato d'animo comanda (PhraseBook.narrow()): quando una frase @scosso va bene si
## dicono solo quelle; se no, quando ne va bene una @bassa o @nemico, solo quelle. Per
## questo saluto, come_va, congedo e chiacchiera ne hanno almeno tre o quattro per stato.

## Le frasi di una voce pesano più di quelle comuni (DialogueLine.effective_weight).
const WEIGHT := 4.0


static func voice(id: StringName, address: VoiceProfile.Address, tu_from: float, greeting: String, notes: String) -> VoiceProfile:
	var v := VoiceProfile.new()
	v.npc_id = id
	v.address = address
	v.tu_from_rapport = tu_from
	v.greeting = greeting
	v.notes = notes
	return v


static func book(npc_id: StringName, entries: Dictionary) -> PhraseBook:
	var b := PhraseBook.new()
	for key: String in entries:
		for text: String in entries[key]:
			b.lines.append(_line(npc_id, key, text))
	return b


## Aggiunge a un frasario le frasi di `entries` (stesse chiavi di book()).
static func extend(b: PhraseBook, npc_id: StringName, entries: Dictionary) -> void:
	b.lines.append_array(book(npc_id, entries).lines)


## Una frase dalla chiave "situazione[:bisogno][@condizione...]".
static func _line(npc_id: StringName, key: String, text: String) -> DialogueLine:
	var l := DialogueLine.new()
	l.npc_id = npc_id
	l.text = text
	l.weight = WEIGHT
	var parts := key.split("@")
	var head := parts[0].split(":")
	l.situation = StringName(head[0])
	if head.size() > 1:
		l.need_id = StringName(head[1])
	for i in range(1, parts.size()):
		var tag := parts[i]
		match tag:
			"bassa":
				l.max_satisfaction = 35.0
			"alta":
				l.min_satisfaction = 70.0
			"amico":
				l.min_affection = 30.0
			"nemico":
				l.max_affection = -15.0
			"notte":
				l.from_hour = 21.0
				l.to_hour = 5.0
			"mattina":
				l.from_hour = 5.0
				l.to_hour = 12.0
			"sera":
				l.from_hour = 17.0
				l.to_hour = 23.0
			"scosso":
				l.mood_state = MoodRules.SHAKEN
			"lavoro", "casa", "ospite", "fuori":
				l.role = StringName(tag)
			_:
				if tag.begins_with("su="):
					var who := tag.substr(3)
					if who.ends_with("+"):
						l.min_about_affection = 15.0
						who = who.trim_suffix("+")
					elif who.ends_with("-"):
						l.max_about_affection = 0.0
						who = who.trim_suffix("-")
					l.about_id = StringName(who)
				else:
					push_error("Condizione sconosciuta '%s' in %s" % [tag, key])
	return l
