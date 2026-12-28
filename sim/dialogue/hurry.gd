class_name Hurry
extends RefCounted
## Chi ha fretta e il giocatore che lo trattiene (logica pura, aiutante di TalkEnd e
## DialogueSession). Con un impegno importante (la scuola, la messa, il lavoro) o un
## bisogno che non aspetta, un abitante taglia corto dopo poche battute (TalkEnd). Prima
## bastava riaprire il dialogo per avere altre tre battute; adesso la pazienza consumata
## resta finché dura l'impegno: ogni volta che lo fermi di nuovo concede una battuta in
## meno, te lo fa notare, e alla fine ti dice di lasciarlo andare e chiude subito, a modo
## suo. Ogni volta che lo trattieni ancora se lo ricorda (`pestered`, sempre più forte).
## Stato in NpcMind.hurry: {"volte": quante volte ha dovuto tagliare corto, "fino": ora}.
## Situazioni facoltative `fretta_ancora` e `fretta_basta`, con ripiego in LINES.

## Peso del ricordo "mi ha trattenuto" per ogni volta che l'ha fermato di nuovo...
const PESTER_WEIGHT := -4.0
## ...fino a questo.
const PESTER_CAP := -18.0
## Affetto perso sul momento quando gli fai perdere la pazienza del tutto.
const LAST_STRAW := -3.0
## Ore per cui conta un bisogno urgente (il tempo di andare e tornare).
const NEED_HOURS := 1.0

const LINES := {
	&"fretta_ancora": "Ancora? <<Gliel'ho|Te l'ho>> detto: {motivo}. <<Faccia|Fai>> presto.",
	&"fretta_basta": "Adesso basta, <<mi lasci|lasciami>> andare: {motivo}!",
}


## Quante volte ha già dovuto tagliare corto per questa fretta (0 se è passata).
static func times(mind: NpcMind, now: float) -> int:
	if mind.hurry.is_empty():
		return 0
	if now >= float(mind.hurry.get("fino", 0.0)):
		mind.hurry.clear()
		return 0
	return int(mind.hurry.get("volte", 0))


## Cosa gli mette fretta adesso: {"motivo": testo, "fino": ora} o {} se niente.
static func reason(mind: NpcMind, now: float) -> Dictionary:
	var entry := TalkEnd.pressing(mind, now)
	if not entry.is_empty():
		return {"motivo": "ho un impegno, %s" % String(entry["label"]).to_lower(), "fino": Agenda.deadline(entry)}
	var need := mind.lowest_need()
	if need != null and need.value < NpcMind.URGENT_NEED and TalkEnd.NEEDS.has(need.id):
		return {"motivo": TalkEnd.NEEDS[need.id], "fino": now + NEED_HOURS}
	return {}


## Ha appena tagliato corto per la fretta: la pazienza consumata resta fino a `until`.
static func note(mind: NpcMind, until: float) -> void:
	mind.hurry["volte"] = float(int(mind.hurry.get("volte", 0)) + 1)
	mind.hurry["fino"] = maxf(until, float(mind.hurry.get("fino", 0.0)))


## All'inizio di una conversazione: se lo stai fermando di nuovo mentre ha ancora
## fretta, te lo fa notare (e se lo ricorda); quando le battute concesse sono finite
## ti manda via e chiude. Restituisce la battuta da mettere al posto del saluto, o "".
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if s.at_counter:
		return ""  # al banco non ha fretta: il turno è servire te (CounterTalk)
	var mind := s.mind
	var now := ctx.total_hours()
	var n := times(mind, now)
	if n == 0:
		return ""
	var why := reason(mind, now)
	if why.is_empty():
		mind.hurry.clear()
		return ""
	s.remember(&"pestered", maxf(PESTER_CAP, PESTER_WEIGHT * n))
	var values := {"motivo": why["motivo"], Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	if TalkEnd.hurried_turns(s) - n <= 0:
		note(mind, float(why["fino"]))
		mind.relationship_with(AgentState.PLAYER_ID).adjust(LAST_STRAW, 0.0)
		ReactionRules.react(mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
		s.over = true
		return s.say_or(&"fretta_basta", ctx, rng, LINES[&"fretta_basta"], values)
	return s.say_or(&"fretta_ancora", ctx, rng, LINES[&"fretta_ancora"], values)
