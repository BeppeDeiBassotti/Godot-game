extends CanvasLayer
## Mostra a schermo i malesseri del giocatore (AgentState.condition, sim/nature/):
## nausea (verde e ondeggiare), allucinazioni (colori che girano), fegato o reni
## che cedono (buio ai bordi), i colpi presi (buio ai bordi quando la salute cala,
## schermo nero quando si finisce a terra) e la morte. Creato da player.gd, non va nelle scene.
## Fa anche scorrere il tempo della condizione (update) a ogni frame.

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float nausea = 0.0;
uniform float trip = 0.0;
uniform float dark = 0.0;
uniform float green = 0.0;
uniform float drunk = 0.0;
uniform float wired = 0.0;
uniform float wasted = 0.0;
uniform float time = 0.0;

vec3 hue_shift(vec3 c, float a) {
	const vec3 k = vec3(0.57735);
	float ca = cos(a);
	return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 6.0 + time * 1.3) * 0.006 * nausea;
	uv.y += cos(uv.x * 5.0 + time * 0.9) * 0.004 * nausea;
	uv += vec2(sin(uv.y * 20.0 + time * 2.0), cos(uv.x * 18.0 + time * 1.7)) * 0.004 * trip;
	// alcol: la vista ondeggia lenta e si sdoppia un po'
	uv += vec2(sin(time * 0.7), cos(time * 0.53)) * 0.012 * drunk;
	// metanfetamina: tremolio fitto
	uv += vec2(sin(time * 41.0), cos(time * 37.0)) * 0.0025 * wasted;
	vec3 c = textureLod(screen_tex, uv, 0.0).rgb;
	vec3 ghost = textureLod(screen_tex, uv + vec2(0.01 + 0.006 * sin(time * 0.9), 0.0) * drunk, 0.0).rgb;
	c = mix(c, (c + ghost) * 0.5, drunk * 0.8);
	// canapa: tutto verde e un po' slavato
	c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * vec3(0.55, 1.15, 0.5) + vec3(0.0, 0.05, 0.0), green * 0.55);
	// cocaina: colori duri e contrasto
	c = mix(c, clamp((c - 0.5) * 1.4 + 0.5, 0.0, 1.0), wired * 0.6);
	// metanfetamina: colori sparati e un battito rosso ai bordi
	c = mix(c, clamp(c * 1.25 + vec3(0.06, -0.02, -0.02), 0.0, 1.0), wasted * 0.7);
	c = mix(c, c * vec3(0.8, 1.05, 0.7), nausea * 0.6);
	c = mix(c, hue_shift(c, time * 0.8 + uv.x * 3.0), trip * 0.7);
	c = mix(c, c * 1.3, trip * 0.2);
	float v = smoothstep(0.25, 0.85, length(SCREEN_UV - 0.5) * 1.4);
	c *= 1.0 - v * dark;
	c = mix(c, vec3(0.6, 0.0, 0.0), v * wasted * (0.25 + 0.2 * sin(time * 9.0)));
	COLOR = vec4(c, 1.0);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var _message: Label
var _message_left := 0.0
var _seen: Array[StringName] = []
var _dead_left := -1.0
var _was_down := false
var _t := 0.0
var _inverted_told := false
var _craving_told: StringName = &""
## Survival: secondi al prossimo avviso mentre si perde sangue.
const BLOOD_WARNING_SECONDS := 15.0
var _blood_left := 0.0


func _ready() -> void:
	layer = 5
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)
	_message = Label.new()
	_message.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_message.position.y -= 160
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.add_theme_font_size_override("font_size", 26)
	_message.add_theme_constant_override("outline_size", 8)
	_message.add_theme_color_override("font_outline_color", Color.BLACK)
	_message.visible = false
	add_child(_message)


func _process(delta: float) -> void:
	var player := get_parent() as Character
	if player == null or player.agent == null:
		return
	var cond := player.agent.condition
	var now := NatureWorld.now()
	if cond.harsh != WorldState.survival:
		cond.harsh = WorldState.survival
		player.lose_grip.call_deferred()  # cambiata la modalità con un braccio ferito
	cond.update(now)
	_warn_blood(cond, delta)
	_t += delta
	var active := cond.active_effects(now)
	for e in active:
		if not _seen.has(e):
			_say("Ti senti strano: %s." % AgentCondition.SYMPTOMS.get(e, SubstanceRules.SYMPTOMS.get(e, String(e))))
	_seen = active
	var nausea := 1.0 if active.has(&"gastro") or active.has(&"epatico") or active.has(&"panterinico") else 0.0
	var trip := 1.0 if active.has(&"allucinazioni") else (0.6 if active.has(&"panterinico") else 0.0)
	var dark := clampf((60.0 - cond.health) / 60.0, 0.0, 1.0)
	# le sostanze (SubstanceRules, scheda 16)
	var green := 1.0 if active.has(SubstanceRules.CANNABIS) else 0.0
	var drunk := SubstanceRules.sway(cond, now)
	var wired := 1.0 if active.has(SubstanceRules.COCAINE) else 0.0
	var wasted := 1.0 if active.has(SubstanceRules.METH) else 0.0
	_mat.set_shader_parameter("green", green)
	_mat.set_shader_parameter("drunk", drunk)
	_mat.set_shader_parameter("wired", wired)
	_mat.set_shader_parameter("wasted", wasted)
	# la voglia e l'astinenza (Dependence): un avviso, poi buio ai bordi e tremolio
	var want := Dependence.strongest(cond, now)
	var craving: float = want["craving"]
	if craving >= 0.3 and want["effect"] != _craving_told:
		_say("Ti serve %s." % Dependence.WANT_TEXT.get(want["effect"], "qualcosa"))
	_craving_told = want["effect"] if craving >= 0.3 else &""
	if craving >= Dependence.WITHDRAWAL_AT:
		dark = maxf(dark, 0.35 * craving)
		wasted = maxf(wasted, 0.25 * craving)
		_mat.set_shader_parameter("wasted", wasted)
	if SubstanceRules.inverts_look(cond, now) and not _inverted_told:
		_say("Il mondo è sottosopra. Anche il collo.")
	_inverted_told = SubstanceRules.inverts_look(cond, now)
	_mat.set_shader_parameter("nausea", nausea)
	_mat.set_shader_parameter("trip", trip)
	_mat.set_shader_parameter("dark", dark)
	_mat.set_shader_parameter("time", _t)
	_rect.visible = nausea > 0.0 or trip > 0.0 or dark > 0.0 or green > 0.0 or drunk > 0.0 or wired > 0.0 or wasted > 0.0
	if cond.is_dying():
		# il giocatore non resta moribondo: chi si dissangua muore e si risveglia (Wounds)
		cond.die_now(Wounds.CAUSE_BLED, cond.dying_by)
	if cond.is_dead() and _dead_left < 0.0:
		_dead_left = 6.0
		player.lock_controls(&"morte", true)
		_say("Sei morto. %s" % _cause_text(cond), 6.0)
	# A terra dopo una rissa (CombatRules): buio, comandi fermi, poi ci si rialza.
	var down := cond.is_knocked_out(now) and not cond.is_dead()
	if down != _was_down:
		_was_down = down
		player.lock_controls(&"a_terra", down)
		if down:
			_say("Sei a terra. Ti gira tutto...", 5.0)
		else:
			_say("Ti rialzi a fatica. Meglio non riprovarci.")
	if down:
		_mat.set_shader_parameter("dark", 1.0)
		_rect.visible = true
	if _dead_left >= 0.0:
		_mat.set_shader_parameter("dark", 1.0)
		_rect.visible = true
		if cond.harsh and _dead_left - delta < 0.0:
			_dead_left = 0.0  # Survival: non ci si risveglia, si carica o si ricomincia
			for c in player.get_children():
				if c is PauseMenu:
					(c as PauseMenu).open_death("Sei morto. %s" % _cause_text(cond))
			return
		_dead_left -= delta
		if _dead_left < 0.0:
			# La morte del giocatore non è permanente (quella degli abitanti sì): ci si risveglia, malconci.
			var killed := cond.killed_by != &""
			var starved := cond.cause_of_death == NeedRules.CAUSE_STARVED
			var overdose := SubstanceRules.is_substance(cond.cause_of_death)
			cond.revive(40.0)
			# chi si risveglia non deve ricadere subito: fame e sete almeno a metà strada
			for id: StringName in [&"fame", &"sete"]:
				var need: Need = player.agent.needs.get(id)
				if need != null:
					need.value = maxf(need.value, 40.0)
			player.lock_controls(&"morte", false)
			if overdose:
				_say("Ti risvegli sul selciato, con la bocca impastata. Qualcuno ti ha girato su un fianco.")
			elif starved:
				_say("Ti risvegli a terra, debole. Qualcuno ti ha lasciato un tozzo di pane e un po' d'acqua.")
			else:
				_say("Ti risvegli dolorante, coperto di sangue secco. Ti è andata bene." if killed else "Ti risvegli dolorante. Forse non era un fungo buono.")
	if _message_left > 0.0:
		_message_left -= delta
		_message.visible = _message_left > 0.0


## In Survival il sangue uccide in pochi minuti: lo si ricorda finché non ci si fascia.
func _warn_blood(cond: AgentCondition, delta: float) -> void:
	if not cond.harsh or cond.is_dead() or not cond.wounds.is_bleeding():
		_blood_left = 0.0
		return
	_blood_left -= delta
	if _blood_left <= 0.0:
		_blood_left = BLOOD_WARNING_SECONDS
		_say("Stai perdendo sangue. Fasciati subito o muori.")


## Di cosa è morto il giocatore, a parole: un fungo, o chi l'ha ucciso e con cosa.
static func _cause_text(cond: AgentCondition) -> String:
	if cond.cause_of_death == Wounds.CAUSE_BLED:
		return "Hai perso troppo sangue."
	if cond.cause_of_death == NeedRules.CAUSE_STARVED:
		return "Non mangiavi e non bevevi da troppo."
	if cond.killed_by != &"":
		if ZombieData.is_zombie_id(cond.killed_by):
			return "Ti hanno sbranato."
		var mind: NpcMind = WorldState.minds.get(cond.killed_by)
		if mind == null or not Acquaintance.knows_name(WorldState.player_knowledge, mind.npc_id):
			return "Ti ha ucciso uno sconosciuto."
		return "Ti ha ucciso %s." % mind.display_name
	if SubstanceRules.is_substance(cond.cause_of_death):
		var def := ItemDefinition.find(cond.cause_of_death)
		return "Troppa roba (%s)." % (def.display_name.to_lower() if def != null else String(cond.cause_of_death))
	var s := NatureSpecies.for_item(cond.cause_of_death)
	return s.label() if s != null else String(cond.cause_of_death)


func _say(text: String, seconds: float = 4.0) -> void:
	_message.text = text
	_message.visible = true
	_message_left = seconds
