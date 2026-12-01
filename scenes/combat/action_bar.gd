## Barre de commandes de la scène de combat : boutons des armes et des
## actions (rangés par coût, volet Plus), raccourcis, bulles et aperçus au
## survol d'un bouton. Nœud enfant de la scène : il lit l'état partagé
## (CombatSession) ; un bouton pressé passe par les services de la session.
class_name ActionBar
extends Node

## Rangs des actions dans la barre (voir CommandBar.Tier), dans l'ordre
## d'affichage. Les actions bonus de classe suivent les actions courantes.
const COMMON_ACTIONS: Array[StringName] = [
	StandardAction.DASH, StandardAction.DISENGAGE, StandardAction.DODGE, HideAction.ID
]
const SITUATIONAL_ACTIONS: Array[StringName] = [
	MagicAction.ID,
	SearchAction.ID,
	InteractAction.PICK_UP_ID,
	StandUpAction.ID,
	EscapeGrappleAction.ID,
	ReleaseGrappleAction.ID
]
const MORE_ACTIONS: Array[StringName] = [
	ReadyAction.ID, HelpAction.ID, StudyAction.ID, InfluenceAction.ID, InteractAction.ID
]
## Options de la frappe à mains nues : Dégâts (« Frapper »), Agripper, Pousser.
const UNARMED_MODES: Array[StringName] = [
	WeaponDef.UNARMED_STRIKE, UnarmedStrikeAction.GRAPPLE_ID, UnarmedStrikeAction.SHOVE_ID
]

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession

var state: CombatState:
	get:
		return session.state
	set(value):
		session.state = value

var _action_buttons: Dictionary[StringName, Button]:
	get:
		return session.action_buttons
	set(value):
		session.action_buttons = value
var _action_factories: Dictionary[StringName, Callable]:
	get:
		return session.action_factories
	set(value):
		session.action_factories = value
var _action_tip: BoardTooltip:
	get:
		return session.action_tip
	set(value):
		session.action_tip = value
var _board: BoardView:
	get:
		return session.board
	set(value):
		session.board = value
var _command_bar: CommandBar:
	get:
		return session.command_bar
	set(value):
		session.command_bar = value
var _hovered_action: StringName:
	get:
		return session.hovered_action
	set(value):
		session.hovered_action = value
var _hovered_action_button: Button:
	get:
		return session.hovered_action_button
	set(value):
		session.hovered_action_button = value
var _knock_out_button: Button:
	get:
		return session.knock_out_button
	set(value):
		session.knock_out_button = value
var _player: Combatant:
	get:
		return session.player
	set(value):
		session.player = value
var _tokens: Dictionary[Combatant, TokenView]:
	get:
		return session.tokens
	set(value):
		session.tokens = value
var _unarmed_buttons: Dictionary[StringName, Button]:
	get:
		return session.unarmed_buttons
	set(value):
		session.unarmed_buttons = value
var _unarmed_mode: StringName:
	get:
		return session.unarmed_mode
	set(value):
		session.unarmed_mode = value
var _weapon: WeaponDef:
	get:
		return session.weapon
	set(value):
		session.weapon = value
var _weapon_buttons: Dictionary[WeaponDef, Button]:
	get:
		return session.weapon_buttons
	set(value):
		session.weapon_buttons = value

@onready var _side_panel: Control = %SidePanel


## Service du contrôleur (voir CombatSession.help_for_button).
func _help_for_button() -> Action:
	return session.help_for_button.call()


## Service du contrôleur (voir CombatSession.help_targets).
func _help_targets() -> Array[HelpAction]:
	return session.help_targets.call()


## Service du contrôleur (voir CombatSession.influence_for_button).
func _influence_for_button() -> Action:
	return session.influence_for_button.call()


## Service du contrôleur (voir CombatSession.influence_targets).
func _influence_targets() -> Array[Combatant]:
	return session.influence_targets.call()


## Service du contrôleur (voir CombatSession.interaction_for_button).
func _interaction_for_button() -> Action:
	return session.interaction_for_button.call()


## Service du contrôleur (voir CombatSession.interactions).
func _interactions() -> Array[InteractAction]:
	return session.interactions.call()


## Service du contrôleur (voir CombatSession.is_player_turn).
func _is_player_turn() -> bool:
	return session.is_player_turn.call()


## Service du contrôleur (voir CombatSession.magic_for_button).
func _magic_for_button() -> Action:
	return session.magic_for_button.call()


## Service du contrôleur (voir CombatSession.on_action_pressed).
func _on_action_pressed(id: StringName) -> void:
	await session.on_action_pressed.call(id)


## Service du contrôleur (voir CombatSession.on_knock_out_pressed).
func _on_knock_out_pressed() -> void:
	session.on_knock_out_pressed.call()


## Service du contrôleur (voir CombatSession.pick_up_for_button).
func _pick_up_for_button() -> Action:
	return session.pick_up_for_button.call()


## Service du contrôleur (voir CombatSession.pick_ups).
func _pick_ups() -> Array[InteractAction]:
	return session.pick_ups.call()


## Service du contrôleur (voir CombatSession.refresh).
func _refresh() -> void:
	session.refresh.call()


## Service du contrôleur (voir CombatSession.release_for_button).
func _release_for_button() -> Action:
	return session.release_for_button.call()


## Service du contrôleur (voir CombatSession.study_for_button).
func _study_for_button() -> Action:
	return session.study_for_button.call()


## Barre de commandes du personnage commandé (voir CommandBar) : le volet
## Attaque (ses armes, puis la frappe à mains nues et ses options), puis les
## actions à leur rang, chacune avec sa touche fixe. L'arme choisie sert à
## attaquer ; en changer ne coûte rien (voir docs/rules-deviations.md).
func build_command_bar() -> void:
	_command_bar.clear()
	_weapon_buttons.clear()
	_unarmed_buttons.clear()
	_action_buttons.clear()
	_action_factories.clear()
	clear_action_preview()
	# Armes et options à mains nues forment un seul choix.
	var group := ButtonGroup.new()
	_command_bar.add_attack_header(Texts.SECTION_WEAPONS)
	var weapons := attack_weapons()
	for i in weapons.size():
		var weapon := weapons[i]
		var button := _make_choice_button(group)
		if Icons.has_icon(weapon.id):
			button.icon = Icons.of(weapon.id)
		button.pressed.connect(on_weapon_pressed.bind(weapon))
		button.mouse_entered.connect(_on_weapon_hovered.bind(weapon, button))
		if i < KeyMap.WEAPON_KEYS.size():
			_command_bar.add_action(
				button,
				CommandBar.Tier.ATTACK,
				key_shortcut(KeyMap.WEAPON_KEYS[i], true),
				KeyMap.physical_label(KeyMap.WEAPON_KEYS[i])
			)
		else:
			_command_bar.add_action(button, CommandBar.Tier.ATTACK, null, "")
		_weapon_buttons[weapon] = button
	_command_bar.add_attack_header(Texts.UNARMED_SECTION)
	for i in UNARMED_MODES.size():
		var mode := UNARMED_MODES[i]
		var button := _make_choice_button(group)
		button.text = Texts.UNARMED_DAMAGE if mode == WeaponDef.UNARMED_STRIKE else Texts.UNARMED_MODE_NAMES[mode]
		button.icon = Icons.of(mode)
		button.pressed.connect(_on_unarmed_pressed.bind(mode))
		button.mouse_entered.connect(_on_unarmed_hovered.bind(mode, button))
		_command_bar.add_action(
			button,
			CommandBar.Tier.ATTACK,
			key_shortcut(KeyMap.UNARMED_KEYS[i], true),
			KeyMap.physical_label(KeyMap.UNARMED_KEYS[i])
		)
		_unarmed_buttons[mode] = button
	# Option : assommer plutôt que tuer. Hors du choix d'arme (pas de groupe).
	_command_bar.add_attack_header(Texts.SECTION_ATTACK_OPTION)
	_knock_out_button = _make_bar_button()
	_knock_out_button.toggle_mode = true
	_knock_out_button.text = Texts.KNOCK_OUT
	_knock_out_button.icon = Icons.of(Texts.KNOCK_OUT_ID)
	_knock_out_button.add_child(_cost_stripe(Palette.FREE))
	_knock_out_button.pressed.connect(_on_knock_out_pressed)
	_knock_out_button.mouse_entered.connect(
		func() -> void:
			_show_button_tip(
				HudTexts.action_tip_title(Texts.KNOCK_OUT, Texts.COST_FREE, Palette.FREE),
				Texts.KNOCK_OUT_TOOLTIP,
				_knock_out_button
			)
	)
	_knock_out_button.mouse_exited.connect(func() -> void: _action_tip.hide_content())
	_command_bar.add_action(
		_knock_out_button,
		CommandBar.Tier.ATTACK,
		key_shortcut(KeyMap.KNOCK_OUT_KEY, true),
		KeyMap.physical_label(KeyMap.KNOCK_OUT_KEY)
	)

	for kind in StandardAction.ALL:
		_action_factories[kind] = func() -> Action: return StandardAction.new(_player, kind)
	_action_factories[SearchAction.ID] = func() -> Action: return SearchAction.new(_player)
	_action_factories[HideAction.ID] = func() -> Action: return HideAction.new(_player)
	_action_factories[HelpAction.ID] = _help_for_button
	_action_factories[StandUpAction.ID] = func() -> Action: return StandUpAction.new(_player)
	_action_factories[InteractAction.ID] = _interaction_for_button
	_action_factories[InteractAction.PICK_UP_ID] = _pick_up_for_button
	_action_factories[EscapeGrappleAction.ID] = func() -> Action: return EscapeGrappleAction.new(_player)
	_action_factories[StudyAction.ID] = _study_for_button
	_action_factories[InfluenceAction.ID] = _influence_for_button
	_action_factories[MagicAction.ID] = _magic_for_button
	_action_factories[ReleaseGrappleAction.ID] = _release_for_button
	# Préparer : sa réponse et son déclencheur se choisissent ensuite ; le
	# bouton ne vérifie que l'action du tour.
	_action_factories[ReadyAction.ID] = func() -> Action:
		return ReadyAction.new(_player, ReadyAction.ATTACK, ReadyAction.ADJACENT)
	var common: Array[StringName] = COMMON_ACTIONS.duplicate()
	if _player.definition.second_wind_uses > 0:
		_action_factories[Texts.SECOND_WIND_ID] = func() -> Action: return SecondWindAction.new(_player)
		common.append(Texts.SECOND_WIND_ID)
	for id in common:
		_add_action_button(id, CommandBar.Tier.COMMON)
	for id in SITUATIONAL_ACTIONS:
		_add_action_button(id, CommandBar.Tier.SITUATIONAL)
	for id in MORE_ACTIONS:
		_add_action_button(id, CommandBar.Tier.MORE)


## Bouton d'arme ou d'option à mains nues, dans le volet Attaque.
func _make_choice_button(group: ButtonGroup) -> Button:
	var button := _make_bar_button()
	button.toggle_mode = true
	button.button_group = group
	button.add_child(_cost_stripe(Palette.FREE))
	button.mouse_exited.connect(func() -> void: _action_tip.hide_content())
	return button


func _on_unarmed_pressed(mode: StringName) -> void:
	_weapon = WeaponDef.unarmed_strike()
	_unarmed_mode = mode
	_refresh()


func _on_unarmed_hovered(mode: StringName, button: Button) -> void:
	clear_action_preview()
	var title := HudTexts.action_tip_title(Texts.UNARMED_MODE_NAMES[mode], Texts.COST_FREE, Palette.FREE)
	var body := HudTexts.unarmed_mode_tooltip(_player, mode, UnarmedStrikeAction.dc(_player))
	_show_button_tip(title, body, button)


## Survol du bouton Attaque : l'arme ou l'option choisie, et comment s'en
## servir. Rien quand son volet est ouvert (la bulle le cacherait).
func on_attack_hovered() -> void:
	if _command_bar.is_flyout_open() or state == null:
		return
	clear_action_preview()
	var body := ""
	if _weapon.is_unarmed():
		body = HudTexts.unarmed_mode_tooltip(_player, _unarmed_mode, UnarmedStrikeAction.dc(_player))
	else:
		body = HudTexts.weapon_tooltip(_player, _weapon)
	body += "\n" + Texts.colored(Texts.ATTACK_SLOT_HINT, Palette.MUTED)
	if _has_off_hand():
		body += "\n" + Texts.colored(Texts.OFF_HAND_REMINDER_TOOLTIP, Palette.MUTED)
	_show_button_tip(
		HudTexts.action_tip_title(Texts.ATTACK_TITLE, Texts.COST_ACTION, Palette.ACTION),
		body,
		_command_bar.attack_button
	)


## Bulle d'un bouton de la barre : au-dessus du bouton, ou à droite de son
## volet.
## Bulle d'un bouton de la barre : en bas du panneau droit, jamais sur le
## plateau (l'aperçu de l'action s'y dessine). Au-dessus d'un volet ouvert
## qui déborde sur le panneau.
func _show_button_tip(title: String, body: String, _button: Button) -> void:
	var area := _side_panel.get_global_rect()
	var flyout := _command_bar.open_flyout_rect()
	if flyout.has_area() and flyout.intersects(area):
		area.size.y = minf(area.size.y, flyout.position.y - area.position.y)
	_action_tip.show_in(title, body, area)


## Couleur du coût d'une action : son liseré et le titre de sa bulle.
static func _cost_color(id: StringName) -> Color:
	match Texts.ACTION_COSTS[id]:
		Texts.COST_ACTION:
			return Palette.ACTION
		Texts.COST_BONUS:
			return Palette.BONUS_ACTION
		Texts.COST_FREE:
			return Palette.FREE
	return Palette.MOVEMENT


## Bouton d'une action, rangé à son rang dans la barre, avec sa touche fixe
## et un liseré à la couleur de son coût.
func _add_action_button(id: StringName, tier: CommandBar.Tier) -> Button:
	var button := _make_bar_button()
	button.text = Texts.action_name(id)
	button.icon = Icons.of(id)
	button.add_child(_cost_stripe(_cost_color(id)))
	button.pressed.connect(_on_action_pressed.bind(id))
	button.mouse_entered.connect(on_action_hovered.bind(id, button))
	button.mouse_exited.connect(on_action_unhovered.bind(button))
	if KeyMap.ACTION_KEYS.has(id):
		_command_bar.add_action(
			button, tier, key_shortcut(KeyMap.ACTION_KEYS[id]), OS.get_keycode_string(KeyMap.ACTION_KEYS[id])
		)
	elif KeyMap.PHYSICAL_ACTION_KEYS.has(id):
		_command_bar.add_action(
			button,
			tier,
			key_shortcut(KeyMap.PHYSICAL_ACTION_KEYS[id], true),
			KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[id])
		)
	else:
		_command_bar.add_action(button, tier, null, "")
	_action_buttons[id] = button
	return button


## Liseré coloré sur le bord gauche d'un bouton : le coût se lit sans texte.
static func _cost_stripe(color: Color) -> ColorRect:
	var stripe := ColorRect.new()
	stripe.color = color
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Note Godot : les ancres collent le liseré au bord gauche, sur toute la
	# hauteur du bouton, quelle que soit sa taille.
	stripe.anchor_bottom = 1.0
	stripe.offset_left = 3.0
	stripe.offset_top = 4.0
	stripe.offset_right = 7.0
	stripe.offset_bottom = -4.0
	return stripe


## Survol d'un bouton d'action : sa bulle (coût, effet, raison d'un refus) et
## son aperçu sur le plateau.
func on_action_hovered(id: StringName, button: Button) -> void:
	_hovered_action = id
	_hovered_action_button = button
	show_action_preview()


func on_action_unhovered(button: Button) -> void:
	if button == _hovered_action_button:
		clear_action_preview()


func clear_action_preview() -> void:
	_hovered_action = &""
	_hovered_action_button = null
	if _action_tip != null:
		_action_tip.hide_content()
	_board.reach_preview = []
	_board.hiding_preview = []
	_board.ring_cells = []
	_board.threats_faded = false
	_board.threat_preview = []


func show_action_preview() -> void:
	var id := _hovered_action
	if id.is_empty() or state == null:
		return
	_board.reach_preview = []
	_board.hiding_preview = []
	_board.ring_cells = []
	_board.threats_faded = false
	_board.threat_preview = []
	var action: Action = _action_factories[id].call()
	var reason := action.validate(state)
	var lines: PackedStringArray = [Texts.ACTION_DESCRIPTIONS[id]]
	if _is_player_turn():
		var preview := _action_preview_text(id)
		if not preview.is_empty():
			lines.append(Texts.colored(preview, Palette.ALLY))
	if not reason.is_empty():
		lines.append(HudTexts.refusal(reason))
	var cost: String = Texts.ACTION_COSTS[id]
	var color := _cost_color(id)
	if id == InteractAction.ID or id == InteractAction.PICK_UP_ID:
		var utilize := InteractAction.needs_utilize(state)
		cost = Texts.COST_UTILIZE if utilize else Texts.COST_FREE
		color = Palette.ACTION if utilize else Palette.FREE
	_show_button_tip(
		HudTexts.action_tip_title(Texts.action_name(id), cost, color), "\n".join(lines), _hovered_action_button
	)


## Aperçu d'une action sur le plateau, et sa phrase pour la bulle. Tout vient
## du moteur : portée, menaces, qui nous voit, cases pour se cacher.
func _action_preview_text(id: StringName) -> String:
	match id:
		StandardAction.DASH:
			var speed := state.speed_in_squares(_player)
			var current := Movement.reachable_cells(state)
			var extended := Movement.reachable_from(state, _player, _player.position, state.movement_left + speed)
			var extra: Array[Vector2i] = []
			for cell: Vector2i in extended:
				if not current.has(cell):
					extra.append(cell)
			_board.reach_preview = extra
			return HudTexts.preview_dash(state.movement_left, state.movement_left + speed)
		StandardAction.DISENGAGE:
			var threats := OpportunityAttacks.threat_cells(state, _player)
			var cells: Array[Vector2i] = []
			var threatening: Array[Combatant] = []
			for cell: Vector2i in threats:
				cells.append(cell)
				for enemy: Combatant in threats[cell]:
					if not threatening.has(enemy):
						threatening.append(enemy)
			_board.threat_preview = cells
			_board.threats_faded = true
			return HudTexts.preview_disengage(threatening)
		StandardAction.DODGE:
			var seeing := Stealth.enemies_seeing(state, _player)
			_board.ring_cells = token_cells(seeing)
			return HudTexts.preview_dodge(seeing)
		HideAction.ID:
			_board.hiding_preview = Stealth.hiding_cells(state, _player)
			var seeing := Stealth.enemies_seeing(state, _player)
			_board.ring_cells = token_cells(seeing)
			var here := Texts.PREVIEW_HIDE_HERE if seeing.is_empty() else HudTexts.preview_hide_seen(seeing)
			return "%s\n%s" % [Texts.PREVIEW_HIDE_CELLS, here]
		InfluenceAction.ID:
			var urged := _influence_targets()
			_board.ring_cells = token_cells(urged)
			return Texts.PREVIEW_INFLUENCE if not urged.is_empty() else ""
		StudyAction.ID:
			var unknown: Array[Combatant] = []
			for enemy in state.living_enemies_of(_player):
				if Targeting.can_see(state, _player, enemy) and not Knowledge.knows(state, enemy.definition):
					unknown.append(enemy)
			_board.ring_cells = token_cells(unknown)
			return Texts.PREVIEW_STUDY if not unknown.is_empty() else ""
		HelpAction.ID:
			var targets: Array[Combatant] = []
			for help in _help_targets():
				targets.append(help.target)
			_board.ring_cells = token_cells(targets)
			return Texts.PREVIEW_HELP if not targets.is_empty() else ""
		SearchAction.ID:
			var hidden := Stealth.hidden_enemies_of(state, _player)
			_board.ring_cells = token_cells(hidden)
			return HudTexts.preview_search(hidden.size())
		StandUpAction.ID:
			return HudTexts.preview_stand_up(StandUpAction.cost(state, _player))
		InteractAction.ID, InteractAction.PICK_UP_ID:
			var options: PackedStringArray = []
			var cells: Array[Vector2i] = []
			for action in _interactions() if id == InteractAction.ID else _pick_ups():
				options.append(PromptTexts.hand_step_option(action.step))
				if action.step.kind == HandStep.Kind.PICK_UP:
					cells.append(action.step.cell)
			_board.reach_preview = cells
			return "\n".join(options)
	return ""


## Cases où sont affichés les pions de ces combattants (la dernière position
## connue pour un caché).
func token_cells(combatants: Array[Combatant]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in combatants:
		cells.append(_tokens[combatant].cell)
	return cells


## Vide une barre de boutons avant de la reconstruire pour un autre
## personnage.
##
## Note Godot : queue_free libère le nœud à la fin de l'image en cours ; on
## le retire d'abord de la barre pour qu'il n'y prenne plus de place.
static func _clear_bar(bar: Container) -> void:
	for child in bar.get_children():
		bar.remove_child(child)
		child.queue_free()


func _make_bar_button() -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, CommandBar.BUTTON_HEIGHT)
	button.add_theme_font_size_override(&"font_size", 16)
	# Le texte ne fixe pas la largeur : trop long, il est coupé par « … ».
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return button


# Note Godot : un Shortcut associé à un bouton le déclenche quand la touche
# est pressée, même sans focus, tant que le bouton est actif et visible.
# `physical` : la touche est repérée par sa position sur le clavier, quelle
# que soit la disposition (AZERTY, QWERTY…).
static func key_shortcut(key: Key, physical: bool = false) -> Shortcut:
	var event := InputEventKey.new()
	if physical:
		event.physical_keycode = key
	else:
		event.keycode = key
	var shortcut := Shortcut.new()
	shortcut.events = [event]
	return shortcut


func _on_weapon_hovered(weapon: WeaponDef, button: Button) -> void:
	clear_action_preview()
	var title := HudTexts.action_tip_title(weapon.display_name, Texts.COST_FREE, Palette.FREE)
	var body := (
		HudTexts.weapon_tooltip(_player, weapon)
		+ "\n"
		+ Texts.colored(HudTexts.weapon_whereabouts(_player, weapon, state), Palette.ALLY)
	)
	_show_button_tip(title, body, button)


## L'arme est-elle sous la main : portée, ou au sol à portée de main ?
## Armes du volet Attaque : celles du personnage, sans ses objets (la
## baguette).
func attack_weapons() -> Array[WeaponDef]:
	var found: Array[WeaponDef] = []
	for weapon in _player.weapons:
		if weapon.is_weapon():
			found.append(weapon)
	return found


func on_weapon_pressed(weapon: WeaponDef) -> void:
	_weapon = weapon
	_unarmed_mode = WeaponDef.UNARMED_STRIKE
	_refresh()


## Deux armes légères : l'attaque de la main libre est possible.
func _has_off_hand() -> bool:
	var light := 0
	for weapon in _player.weapons:
		if weapon.properties.has(WeaponDef.LIGHT):
			light += 1
	return light >= 2
