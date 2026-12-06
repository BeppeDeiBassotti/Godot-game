class_name StoryHeard
extends RefCounted
## Quello che un abitante sa della vita del giocatore (in NpcMind.story): le risposte
## che il giocatore gli ha dato alle sue domande, quelle sentite in giro e le
## contraddizioni da chiarire. Logica pura, salvabile (MindSave). Le regole stanno in
## PlayerStory (cosa si chiede, cosa vuol dire una risposta) e CuriousTalk (quando
## chiede e come reagisce). Vedi docs/sistemi/dialoghi.md, "Le domande al giocatore".

## Le risposte avute dal giocatore: chiave della domanda (PlayerStory.key()) ->
## {"a": id della risposta ("" = non ha voluto dire, "=testo" = scritta a mano),
##  "h": ore di gioco, "lie": era una bugia (lo sa solo il gioco, per F3 e i test)}.
var told: Dictionary = {}
## Le risposte sentite in giro (voci): chiave della domanda -> id della risposta.
var heard: Dictionary = {}
## Domande su cui ha sentito una versione diversa da quella che il giocatore gli ha
## dato: gliene chiederà conto al prossimo incontro (CuriousTalk.opening).
var doubts: Array[StringName] = []
## Ore di gioco dell'ultima domanda fatta al giocatore (-1 = mai).
var last_asked: float = -1.0
## Quante volte lo ha colto in contraddizione (pesa sul credergli ancora).
var caught: int = 0


func has_answer(key: StringName) -> bool:
	return told.has(key) and String((told[key] as Dictionary).get("a", "")) != ""


func answer(key: StringName) -> String:
	return String((told.get(key, {}) as Dictionary).get("a", ""))


func refused_at(key: StringName) -> float:
	if not told.has(key) or has_answer(key):
		return -1.0
	return float((told[key] as Dictionary).get("h", -1.0))


func to_dict() -> Dictionary:
	return {"told": SaveCodec.plain(told), "heard": SaveCodec.plain(heard), "doubts": SaveCodec.plain(doubts),
		"last_asked": last_asked, "caught": caught}


static func from_dict(d: Dictionary) -> StoryHeard:
	var s := StoryHeard.new()
	var t: Dictionary = d.get("told", {})
	for k: Variant in t:
		var row: Dictionary = t[k]
		s.told[StringName(k)] = {"a": String(row.get("a", "")), "h": float(row.get("h", 0.0)), "lie": bool(row.get("lie", false))}
	var h: Dictionary = d.get("heard", {})
	for k: Variant in h:
		s.heard[StringName(k)] = String(h[k])
	for q: Variant in d.get("doubts", []):
		s.doubts.append(StringName(q))
	s.last_asked = float(d.get("last_asked", -1.0))
	s.caught = int(d.get("caught", 0))
	return s
