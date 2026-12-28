class_name TalkGate
extends RefCounted
## Se un abitante si ferma a parlare adesso, o tira dritto (scheda 24, pilastro 1: lo
## stato del momento comanda anche il dialogo). Regola dell'utente (09/12/2026): chi è
## terrorizzato, o chi cammina di fretta verso un impegno o un bisogno che non aspetta,
## la finestra del dialogo non la apre nemmeno: tira dritto e dice una battuta fuori
## dalla finestra (la scritta sopra la testa). Se il terrore arriva mentre parla, taglia
## e se ne va (interruption, chiesta da Npc.breaks_off).
## Qui si decide solo se e quale battuta; la dice il corpo (Npc.say_line). Le varianti
## per abitante andranno nei frasari con le stesse situazioni; qui c'è il ripiego.
## Chi tace per un fatto grave (Offense.shuns) o per ostilità lo decide prima il corpo:
## questo controllo viene dopo.

## Le situazioni del frasario: una per causa del terrore, poi la fretta e la porta.
const LINES := {
	&"tira_dritto_spari": "Non adesso! Hanno sparato... <<si chiuda|chiuditi>> in casa anche <<Lei|tu>>!",
	&"tira_dritto_morti": "C'è un morto... no, no, <<mi lasci|lasciami>> stare, vado a casa!",
	&"tira_dritto_zombie": "Via, via! Ce n'è uno in paese, <<scappi|scappa>>!",
	&"tira_dritto_terrore": "Non ora... non ora!",
	&"tira_dritto_rivede": "Stammi lontano! Aiuto!",
	&"tira_dritto_fretta": "Non posso fermarmi, {motivo}!",
	&"porta_terrore": "Non apro a nessuno! <<Se ne vada|Vattene>>!",
	&"scappa_dal_dialogo": "Basta, basta... devo andare!",
	&"tira_dritto_soccorso": "C'è qualcuno a terra! <<Mi lasci|Lasciami>> passare!",
	&"tira_dritto_denuncia": "Devo avvertire l'appuntato, subito!",
}

## Situazione per causa del terrore (Terror.CAUSE_*); le altre cause: tira_dritto_terrore.
const TERROR_SITUATIONS := {
	&"spari": &"tira_dritto_spari",
	&"morti": &"tira_dritto_morti",
	&"zombie": &"tira_dritto_zombie",
	&"rivede": &"tira_dritto_rivede",
}


## Se adesso si ferma a parlare con il giocatore: {} se sì, altrimenti
## {"situation": situazione del frasario, "values": segnaposto, "why": &"terrore"|&"fretta"}.
## `moving` = il corpo sta camminando (chi è fermo al suo posto un paio di battute le
## concede: lì vale Hurry, che taglia corto dopo poche righe).
## `at_counter`: è al banco della sua bottega (CounterTalk.at_counter): lì il lavoro è
## servire i clienti, quindi il turno non gli mette fretta (regola dell'utente, 14/12/2026).
static func check(mind: NpcMind, now: float, moving: bool, at_counter := false) -> Dictionary:
	if mind == null:
		return {}
	var urgent := _urgent(mind)
	if urgent != &"":
		return {"situation": urgent, "values": {}, "why": &"urgenza"}
	if Terror.is_terrified(mind, now):
		var situation: StringName = TERROR_SITUATIONS.get(Terror.cause_of(mind), &"tira_dritto_terrore")
		return {"situation": situation, "values": {}, "why": &"terrore"}
	# chi ti deve chiedere conto di un torto (ExplainTalk) si ferma anche se ha fretta
	if moving and not at_counter and ExplainTalk.pending(mind, AgentState.PLAYER_ID) == null:
		var hurry := Hurry.reason(mind, now)
		if not hurry.is_empty():
			return {"situation": &"tira_dritto_fretta", "values": {"motivo": hurry["motivo"]}, "why": &"fretta"}
	return {}


## Hanno bussato alla porta di casa sua: chi è terrorizzato non viene ad aprire, grida
## da dentro. Restituisce la situazione da dire, o &"" se si comporta come al solito.
static func door(mind: NpcMind, now: float) -> StringName:
	return &"porta_terrore" if Terror.is_terrified(mind, now) else &""


## Sta già parlando: la situazione da dire se deve tagliare e andarsene adesso (scheda 24,
## A4: una cosa più urgente interrompe anche il dialogo), &"" se resta. Il terrore (spari,
## un morto, uno zombie visto), qualcuno a terra da soccorrere, un morto da denunciare.
## La fretta no: a quella pensa TalkEnd dopo ogni battuta.
static func interruption(mind: NpcMind, now: float) -> StringName:
	if mind == null:
		return &""
	var urgent := _urgent(mind)
	if urgent != &"":
		return urgent
	return &"scappa_dal_dialogo" if Terror.is_terrified(mind, now) else &""


## Le cose che vengono prima di tutto, anche della paura: una vita da salvare, un morto
## da denunciare (la mente le ha già scelte: mind.rescuing, mind.reporting).
static func _urgent(mind: NpcMind) -> StringName:
	if mind.rescuing != &"":
		return &"tira_dritto_soccorso"
	if mind.reporting != &"":
		return &"tira_dritto_denuncia"
	return &""
