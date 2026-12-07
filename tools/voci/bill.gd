extends RefCounted
## La voce di bill (VoiceProfile + frasi), in data/dialogue/voci/bill.tres.
## Si rigenera con tools/build_voices.gd (vedi tools/voci/_base.gd per la sintassi delle chiavi).

const V := preload("res://tools/voci/_base.gd")
const A := VoiceProfile.Address


## Bill, 29 anni, vive sotto una tettoia vicino alla fermata. Parla a scatti e salta di
## palo in frasca: frasi spezzate, parole ripetute due volte, una risatina da solo ("eh
## eh"), e chiama tutti "capo". Dà del tu a chiunque, sindaco compreso. Chiede sempre un
## euro. Di "quello della corriera" e di cosa ha in tasca parla per giri di parole ("roba",
## "le caramelle", "una cosa"). Non è cattivo: è storto.
static func voice() -> VoiceProfile:
	var v := V.voice(&"bill", A.TU, 0.0, "",
		"Tossico di strada. Frasi spezzate, ripete le parole, ride da solo ('eh eh'), chiama tutti 'capo', dà del tu a tutti. Chiede sempre un euro. Della roba parla per giri di parole.")
	v.openers = ["Capo.", "Oh, capo.", "Eh eh.", "Senti.", "Aspetta, aspetta."]
	v.low_mood_openers = ["Capo, no.", "Uff, capo.", "Non oggi."]
	v.opener_chance = 0.35
	v.fillers = ["cioè", "tipo", "no?"]
	v.filler_chance = 0.15
	v.closers = [", capo.", ", eh eh.", ". Giuro.", ", capo, giuro."]
	v.closer_chance = 0.35
	v.cut_chance = 0.2
	# le frasi di Bill sono dati: tools/voci/testi/bill.json (si cambiano con la scheda
	# "Dialoghi" di Godot, l'editor dei dialoghi). Qui resta solo come parla.
	v.book = PhraseBook.new()
	return v
