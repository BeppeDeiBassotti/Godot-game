class_name GoalDefinition
extends Resource
## Il modello di un obiettivo a medio termine: qualcosa che un NPC vuole ottenere in
## giorni o settimane ("legna per l'inverno", "imparare a suonare la chitarra"),
## spezzato in passi in ordine. Vedi docs/schede/06_obiettivi.md.
##
## Tre orizzonti: il breve termine sono bisogni e voglie del momento (Utility AI e
## agenda), il medio è questo, il lungo è lo scopo di vita (NpcDefinition.life_goal,
## per ora solo raccontato).

@export var id: StringName
## Come si legge in F3 e nelle frasi: "Legna per l'inverno".
@export var label: String
@export var steps: Array[GoalStep] = []
## Giorni a disposizione dalla nascita; oltre, l'obiettivo fallisce. 0 = senza scadenza.
@export var deadline_days: int = 7
## Quanto ci tiene (0..1): passa alle voci d'agenda dei suoi passi.
@export_range(0, 1) var importance: float = 0.5
## Punti di umore quando riesce o quando fallisce.
@export var reward_mood: float = 15.0
@export var fail_mood: float = -18.0
## Se vero l'NPC se lo dà da solo all'inizio della partita (gli inneschi veri: PR O3).
@export var starts_active: bool = false
## Se da 0 a 6, rinasce da solo ogni settimana in quel giorno (0 = lunedì): la cena
## speciale del sabato si prepara dal venerdì. -1 = mai (gli altri inneschi: PR O3).
@export_range(-1, 6) var repeat_weekday: int = -1
## Punti di umore per la persona di cui parla l'obiettivo, quando riesce (la visita
## di Don Livio a chi sta male). 0 = non riguarda nessuno.
@export var about_mood: float = 0.0
## Il ricordo che resta all'altro quando l'obiettivo riesce (vedi GoalTriggers.comfort):
## &"comforted" per la visita a chi sta male, &"visited" per una visita ricambiata,
## &"told_off" per chi è andato a dirgliene quattro.
@export var about_verb: StringName = &"comforted"
## Se vero, a obiettivo riuscito si è sfogato: il rancore verso quella persona si
## dimezza (MindMemory.vent).
@export var vents: bool = false

@export_group("Favore chiesto dal giocatore")
## Come lo chiede il giocatore ("Mi terrebbe da parte un po' di verdura?"). Vuoto = non è un favore.
@export var ask_text: String = ""
## Intesa minima (DialogueSession.rapport()) perché dica di sì.
@export var min_rapport: float = 8.0

@export_group("Quando nasce da solo")
## Se vero l'NPC se lo dà da solo quando valgono TUTTE le condizioni qui sotto
## (quelle lasciate vuote non contano). Vedi GoalTriggers.
@export var auto: bool = false
## Stagioni in cui può nascere (&"autunno"...). Vuoto = tutte.
@export var seasons: Array[StringName] = []
## Serve un carattere così: asse della Personality (&"curiosity"...) e valore minimo.
@export var min_trait: StringName = &""
@export var min_trait_value: float = 60.0
## Serve un ricordo fresco con questo verbo (e, se indicato, questo oggetto):
## aver saltato la mungitura fa venire voglia di rimettersi in pari.
@export var remembers_verb: StringName = &""
@export var remembers_object: StringName = &""
## Il ricordo deve riguardare lui (qualcuno l'ha fatto A LUI): per ricambiare.
@export var remembers_me: bool = false
## Serve qualcuno in paese che stima meno di così (MindMemory.most_resented): è la
## persona di cui parla l'obiettivo. 0 = non conta. Guarda solo gli abitanti: il giocatore
## non ha una casa dove andare a cercarlo, con lui il rancore passa dal dialogo (GrudgeTalk).
@export var resents_below: float = 0.0
## Serve un'intenzione sociale di questo tipo (Intention.THANK, TELL_OFF...) verso un
## abitante: è la persona di cui parla l'obiettivo, e a obiettivo riuscito l'intenzione
## è realizzata (SocialIntentions.done). Vuoto = non conta.
@export var intention: StringName = &""
## Se > 0: nasce quando nello stesso luogo c'è qualcuno con l'umore sotto questa
## soglia. L'obiettivo parla di lui (Goal.about, "{chi}" nei testi).
@export var sees_sad_below: float = 0.0
## Probabilità che gli venga in mente, tirata una volta al giorno (1 = subito).
@export_range(0, 1) var daily_chance: float = 1.0
## Giorni di pausa prima di poterlo ricominciare.
@export var cooldown_days: int = 7
## Se vero lo fa una volta sola in tutta la partita.
@export var once: bool = false


static func create(p_id: StringName, p_label: String, p_steps: Array[GoalStep], p_deadline_days: int = 7, p_importance: float = 0.5) -> GoalDefinition:
	var g := GoalDefinition.new()
	g.id = p_id
	g.label = p_label
	g.steps = p_steps
	g.deadline_days = p_deadline_days
	g.importance = p_importance
	return g
