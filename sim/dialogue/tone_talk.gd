class_name ToneTalk
extends RefCounted
## Il tono (logica pura, aiutante di DialogueSession): il giocatore può dire una cosa
## con un tono, e il carattere di chi ascolta decide come la prende. Una battuta piace
## a chi è caloroso e di buon umore e cade nel vuoto con un burbero; un complimento
## scalda l'orgoglioso e insospettisce chi fiuta la lusinga; parlare chiaro piace al
## burbero e ferisce l'ansioso. C'è sempre un po' di caso: la stessa battuta non
## riesce due volte uguale. Le parole le scrive il thread delle voci: situazioni
## facoltative `tono_<tono>_bene` / `tono_<tono>_male`, con ripiego in LINES.
## Vedi docs/schede/11_dialoghi.md, sezione 3.

const JOKE := &"scherzo"
const KIND := &"gentile"
const BLUNT := &"diretto"
const TONES: Array[StringName] = [JOKE, KIND, BLUNT]
const LABELS := {
	JOKE: "(Fai una battuta.)",
	KIND: "(Fai un complimento.)",
	BLUNT: "(Parla chiaro, senza giri di parole.)",
}
## Quanto piace ogni tono a chi ha un tratto (si somma alla probabilità che vada bene).
const TRAIT_TASTE := {
	JOKE: {&"caloroso": 0.15, &"burbero": -0.2, &"orgoglioso": -0.1, &"taciturno": -0.1, &"ansioso": -0.05},
	KIND: {&"vanitoso": 0.15, &"orgoglioso": 0.15, &"caloroso": 0.1, &"brillante": -0.15, &"calcolatore": -0.15},
	BLUNT: {&"burbero": 0.25, &"idealista": 0.15, &"taciturno": 0.1, &"ansioso": -0.2, &"gentile": -0.1, &"orgoglioso": -0.15},
}
const BASE := {JOKE: 0.5, KIND: 0.7, BLUNT: 0.45}
## Affetto guadagnato se va bene (con l'attesa del tono e il tetto del giorno: Warmth).
## Un complimento o una battuta riusciti diventano anche un ricordo bello (Warmth.KIND_MEMORIES).
const GAIN := 3.0
## Il ricordo bello di ogni tono riuscito (il parlare chiaro dà fiducia, non un ricordo).
const MEMORY := {KIND: &"complimented", JOKE: &"amused"}
## Affetto perso sul momento se va male.
const LOSS := -2.0
const FLATTERY_SUSPICION := 3.0
const BLUNT_TRUST := 1.0

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"tono_scherzo_bene": "Ah! Questa è buona. Me la segno.",
	&"tono_scherzo_male": "…Sarebbe una battuta?",
	&"tono_gentile_bene": "Be', grazie. Fa piacere sentirselo dire.",
	&"tono_gentile_male": "Sì, sì. E adesso cosa <<vuole|vuoi>> da me?",
	&"tono_diretto_bene": "Ecco, così si parla. Almeno con <<Lei|te>> si capisce.",
	&"tono_diretto_male": "Non c'è bisogno di dirlo in quel modo.",
}


## Le righe dei toni non ancora usati in questa conversazione.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for tone in TONES:
		if s.tones.has(tone):
			continue
		var o := DialogueOption.make(DialogueOption.Kind.TONE, LABELS[tone])
		o.tone = tone
		out.append(o)
	return out


## Probabilità (0..1) che `mind` prenda bene quel tono dal giocatore, adesso.
static func taste(mind: NpcMind, tone: StringName) -> float:
	var p := mind.personality
	var chance: float = BASE.get(tone, 0.5)
	var regard := mind.regard_for(AgentState.PLAYER_ID)
	match tone:
		JOKE:
			chance += (p.sociability - 50.0) / 200.0 + (p.impulsivity - 50.0) / 400.0
			chance += (mind.satisfaction - 50.0) / 200.0 + regard / 200.0
		KIND:
			var rel: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
			chance += regard / 300.0 - (50.0 - p.trust) / 200.0
			chance -= (rel.suspicion if rel != null else 0.0) / 100.0
		BLUNT:
			chance += (50.0 - p.sociability) / 200.0 + regard / 400.0
	var by_trait: Dictionary = TRAIT_TASTE.get(tone, {})
	for t: StringName in p.traits:
		chance += float(by_trait.get(t, 0.0))
	return clampf(chance, 0.05, 0.95)


## Il giocatore usa `tone`. Restituisce la battuta dell'abitante.
static func use(s: DialogueSession, tone: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.tones.append(tone)
	var mind := s.mind
	var rel := mind.relationship_with(AgentState.PLAYER_ID)
	var well := rng.randf() < taste(mind, tone)
	if well:
		PlayerTalk.gain_affection(mind, GAIN, ctx.total_hours(), StringName("tono_" + String(tone)))
		if MEMORY.has(tone):
			Warmth.remember_kindness(s, MEMORY[tone], ctx.total_hours())
		if tone == BLUNT:
			rel.adjust_lasting(0.0, BLUNT_TRUST)
	else:
		s.soured = true
		rel.adjust(LOSS, 0.0)
		if tone == KIND:
			rel.add_suspicion(FLATTERY_SUSPICION)
	var situation := StringName("tono_%s_%s" % [tone, "bene" if well else "male"])
	return s.say_or(situation, ctx, rng, LINES[situation], {Challenge.LISTENER: Challenge.LISTENER_PLAYER})
