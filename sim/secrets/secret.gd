class_name Secret
extends Resource
## Un segreto (scheda 18): un fatto che ancora non gira. È solo un MODELLO, condiviso
## e mai modificato in partita: quanto è esposto si calcola dalle menti
## (SecretRules.exposure), cosa ne sa il giocatore sta in PlayerKnowledge.clues.
## Quando qualcuno lo viene a sapere diventa un ricordo normale (fact_memory), e da lì
## stima, voci, Offense e Justice fanno il resto: il grado viene dal verbo.
## I dati si scrivono in tools/segreti/<abitante>.gd.

enum Kind { SMALL, ABSURD, DARK }
const KIND_NAMES := {Kind.SMALL: "piccolo", Kind.ABSURD: "assurdo", Kind.DARK: "scuro"}

@export var id: StringName
@export var owner_id: StringName
## Come lo chiama il taccuino quando lo sai, e quando hai solo un sospetto.
@export var title: String = ""
@export var vague_title: String = ""
## Serve al tono delle battute, non alle regole.
@export var kind: Kind = Kind.SMALL
## La storia per esteso, per chi scrive (F3). Non compare in gioco.
@export_multiline var description: String
## Il fatto che il segreto diventa quando si sa: soggetto = padrone.
@export var fact_verb: StringName
@export var fact_object: StringName
@export var fact_place: StringName
## La frase con cui il fatto si racconta, e le versioni annacquate.
@export var told_as: String = ""
@export var vague_as: Array[String] = []
## Complici: per loro il fatto vale uguale.
@export var involved: Array[StringName] = []
## Chi lo sa dall'inizio senza esserci dentro: parte con il ricordo già in testa.
@export var known_by: Array[StringName] = []
## Quanto ha da perdere il padrone, 0–100.
@export_range(0, 100) var stake: float = 50.0
## Cosa racconta al posto della verità.
@export var cover: String = ""
## Cosa succede quando è di dominio pubblico (elenco chiuso di SecretAftermath, S6).
@export var aftermath: Array[StringName] = []
@export var clues: Array[Clue] = []
## Bozza: dati ancora da scrivere (niente fatto, niente strade complete). Le prove
## del catalogo sono più larghe con le bozze; in gioco una bozza non circola.
@export var draft: bool = false


## Ha un fatto che può girare come ricordo.
func has_fact() -> bool:
	return fact_verb != &""


## La chiave del fatto, la stessa di Memory.key().
func fact_key() -> String:
	return "%s|%s|%s" % [owner_id, fact_verb, fact_object]


## Chi ci è dentro: il padrone e i complici.
func holders() -> Array[StringName]:
	var out: Array[StringName] = [owner_id]
	out.append_array(involved)
	return out


func clue(clue_id: StringName) -> Clue:
	for c in clues:
		if c.id == clue_id:
			return c
	return null


## L'indizio di questo tipo agganciato a `ref`, o null.
func clue_for(clue_kind: Clue.Kind, ref: StringName) -> Clue:
	for c in clues:
		if c.kind == clue_kind and c.ref == ref:
			return c
	return null


## Il titolo da mostrare a chi lo sa (`known`) o lo sospetta soltanto.
func shown_title(known: bool) -> String:
	if known and title != "":
		return title
	if vague_title != "":
		return vague_title
	return title if title != "" else String(id)


## Il fatto come ricordo di chi lo sa per certo (vuoto se non ha un fatto).
func fact_memory(now: float) -> Memory:
	if not has_fact():
		return null
	var m := Memory.new()
	m.id = StringName("segreto_%s" % id)
	m.subject = owner_id
	m.verb = fact_verb
	m.object = fact_object
	m.place = fact_place
	m.game_time = now
	m.source = Memory.Source.DEDUCED
	m.origin = owner_id
	m.reliability = 1.0
	return m
