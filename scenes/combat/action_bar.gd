## Barre de commandes de la scène de combat : boutons des armes et des
## actions (rangés par coût, volet Plus), leur état (grisé, visible, arme
## choisie), raccourcis, bulles et aperçus au survol d'un bouton. Nœud enfant
## de la scène : il lit l'état partagé (CombatSession) ; un bouton pressé
## passe à ActionFlows.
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

## Voir CombatHud (rafraîchi quand l'arme change).
@export var hud: CombatHud
## Voir ActionFlows (bouton pressé).
@export var action_flows: ActionFlows

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession

@onready var _side_panel: Control = %SidePanel


## Branche ce qui ne change pas d'un personnage à l'autre : le bouton
## Attaque (sa bulle au survol) et la fermeture d'un volet.
func connect_views() -> void:
	var attack_button := session.command_bar.attack_button
	attack_button.mouse_entered.connect(on_attack_hovered)
	attack_button.mouse_exited.connect(func() -> void: session.action_tip.hide_content())
	attack_button.pressed.connect(func() -> void: session.action_tip.hide_content())
	session.command_bar.flyout_closed.connect(clear_action_preview)


## Barre de commandes du personnage commandé (voir CommandBar) : le volet
## Attaque (ses armes, puis la frappe à mains nues et ses options), puis les
## actions à leur rang, chacune avec sa touche fixe. L'arme choisie sert à
## attaquer ; en changer ne coûte rien (voir docs/rules-deviations.md).
func build_command_bar() -> void:
	session.command_bar.clear()
	session.weapon_buttons.clear()
	session.unarmed_buttons.clear()
	session.action_buttons.clear()
	session.action_factories.clear()
	clear_action_preview()
	# Armes et options à mains nues forment un seul choix.
	var group := ButtonGroup.new()
	session.command_bar.add_attack_header(Texts.SECTION_WEAPONS)
	var weapons := PlayerOptions.attack_weapons(session)
	for i in weapons.size():
		var weapon := weapons[i]
		var button := _make_choice_button(group)
		button.icon = weapon.icon
		button.pressed.connect(_on_weapon_pressed.bind(weapon))
		button.mouse_entered.connect(_on_weapon_hovered.bind(weapon, button))
		if i < KeyMap.WEAPON_KEYS.size():
			session.command_bar.add_action(
				button,
				CommandBar.Tier.ATTACK,
				KeyMap.shortcut(KeyMap.WEAPON_KEYS[i], true),
				KeyMap.physical_label(KeyMap.WEAPON_KEYS[i])
			)
		else:
			session.command_bar.add_action(button, CommandBar.Tier.ATTACK, null, "")
		session.weapon_buttons[weapon] = button
	session.command_bar.add_attack_header(Texts.UNARMED_SECTION)
	for i in UNARMED_MODES.size():
		var mode := UNARMED_MODES[i]
		var button := _make_choice_button(group)
		button.text = Texts.UNARMED_DAMAGE if mode == WeaponDef.UNARMED_STRIKE else Texts.UNARMED_MODE_NAMES[mode]
		button.icon = Icons.of(mode)
		button.pressed.connect(_on_unarmed_pressed.bind(mode))
		button.mouse_entered.connect(_on_unarmed_hovered.bind(mode, button))
		session.command_bar.add_action(
			button,
			CommandBar.Tier.ATTACK,
			KeyMap.shortcut(KeyMap.UNARMED_KEYS[i], true),
			KeyMap.physical_label(KeyMap.UNARMED_KEYS[i])
		)
		session.unarmed_buttons[mode] = button
	# Option : assommer plutôt que tuer. Hors du choix d'arme (pas de groupe).
	session.command_bar.add_attack_header(Texts.SECTION_ATTACK_OPTION)
	session.knock_out_button = _make_bar_button()
	session.knock_out_button.toggle_mode = true
	session.knock_out_button.text = Texts.KNOCK_OUT
	session.knock_out_button.icon = Icons.of(SetLethalAction.ID)
	session.knock_out_button.add_child(_cost_stripe(Palette.FREE))
	session.knock_out_button.pressed.connect(action_flows.on_knock_out_pressed)
	session.knock_out_button.mouse_entered.connect(
		func() -> void:
			_show_button_tip(
				HudTexts.action_tip_title(Texts.KNOCK_OUT, Texts.COST_FREE, Palette.FREE),
				Texts.KNOCK_OUT_TOOLTIP,
				session.knock_out_button
			)
	)
	session.knock_out_button.mouse_exited.connect(func() -> void: session.action_tip.hide_content())
	session.command_bar.add_action(
		session.knock_out_button,
		CommandBar.Tier.ATTACK,
		KeyMap.shortcut(KeyMap.KNOCK_OUT_KEY, true),
		KeyMap.physical_label(KeyMap.KNOCK_OUT_KEY)
	)

	for kind in StandardAction.ALL:
		session.action_factories[kind] = func() -> Action: return StandardAction.new(session.player, kind)
	session.action_factories[SearchAction.ID] = func() -> Action: return SearchAction.new(session.player)
	session.action_factories[HideAction.ID] = func() -> Action: return HideAction.new(session.player)
	session.action_factories[HelpAction.ID] = func() -> Action: return PlayerOptions.help_for_button(session)
	session.action_factories[StandUpAction.ID] = func() -> Action: return StandUpAction.new(session.player)
	session.action_factories[InteractAction.ID] = func() -> Action: return PlayerOptions.interaction_for_button(session)
	session.action_factories[InteractAction.PICK_UP_ID] = func() -> Action:
		return PlayerOptions.pick_up_for_button(session)
	session.action_factories[EscapeGrappleAction.ID] = func() -> Action: return EscapeGrappleAction.new(session.player)
	session.action_factories[StudyAction.ID] = func() -> Action: return PlayerOptions.study_for_button(session)
	session.action_factories[InfluenceAction.ID] = func() -> Action: return PlayerOptions.influence_for_button(session)
	session.action_factories[MagicAction.ID] = func() -> Action: return PlayerOptions.magic_for_button(session)
	session.action_factories[ReleaseGrappleAction.ID] = func() -> Action:
		return PlayerOptions.release_for_button(session)
	# Préparer : sa réponse et son déclencheur se choisissent ensuite ; le
	# bouton ne vérifie que l'action du tour.
	session.action_factories[ReadyAction.ID] = func() -> Action:
		return ReadyAction.new(session.player, AttackAction.ID, ReadyAction.ADJACENT)
	var common: Array[StringName] = COMMON_ACTIONS.duplicate()
	if session.player.definition.has_feature(Feature.SECOND_WIND):
		session.action_factories[SecondWindAction.ID] = func() -> Action: return SecondWindAction.new(session.player)
		common.append(SecondWindAction.ID)
	for id in common:
		_add_action_button(id, CommandBar.Tier.COMMON)
	for id in SITUATIONAL_ACTIONS:
		_add_action_button(id, CommandBar.Tier.SITUATIONAL)
	for id in MORE_ACTIONS:
		_add_action_button(id, CommandBar.Tier.MORE)


## La barre suit l'état du combat : reconstruite si les armes ont changé,
## chaque bouton grisé quand son action est impossible, l'arme choisie
## remplacée si elle ne peut plus servir, les actions de situation montrées
## seulement quand elles servent.
func refresh() -> void:
	# Une arme ramassée rejoint le volet Attaque : on reconstruit la barre.
	if session.weapon_buttons.size() != PlayerOptions.attack_weapons(session).size():
		build_command_bar()
	var player_turn := PlayerOptions.is_player_turn(session)
	for id: StringName in session.action_buttons:
		var action := PlayerOptions.action_from_factory(session, id)
		session.action_buttons[id].disabled = not player_turn or not action.validate(session.state).is_empty()

	# Armes : plus de javelots, on revient à l'arme de corps à corps.
	session.weapon = PlayerOptions.usable_weapon(session)
	for weapon: WeaponDef in session.weapon_buttons:
		var button := session.weapon_buttons[weapon]
		button.text = HudTexts.weapon_button(session.player, weapon)
		button.set_pressed_no_signal(weapon == session.weapon)
		button.disabled = not AttackAction.is_weapon_available(session.state, session.player, weapon)
	for mode: StringName in session.unarmed_buttons:
		session.unarmed_buttons[mode].set_pressed_no_signal(
			session.weapon.is_unarmed() and session.unarmed_mode == mode
		)
	var attack_name: String = (
		Texts.UNARMED_MODE_NAMES[session.unarmed_mode]
		if session.weapon.is_unarmed()
		else HudTexts.weapon_button(session.player, session.weapon)
	)
	session.command_bar.attack_button.text = HudTexts.attack_button(attack_name)
	session.command_bar.attack_button.icon = Icons.of_attack(session.weapon, session.unarmed_mode)
	# Assommer : la case suit l'intention ; le bouton Attaque la rappelle.
	session.knock_out_button.set_pressed_no_signal(not session.player.lethal)
	session.knock_out_button.disabled = (
		not player_turn
		or not SetLethalAction.new(session.player, not session.player.lethal).validate(session.state).is_empty()
	)
	session.command_bar.set_attack_note(Texts.KNOCK_OUT if not session.player.lethal else "")
	# Actions de situation : seulement quand elles servent.
	for id in SITUATIONAL_ACTIONS:
		session.action_buttons[id].visible = SituationalActions.applies(session.state, session.player, id)
	session.command_bar.fit()


## Bouton d'arme ou d'option à mains nues, dans le volet Attaque.
func _make_choice_button(group: ButtonGroup) -> Button:
	var button := _make_bar_button()
	button.toggle_mode = true
	button.button_group = group
	button.add_child(_cost_stripe(Palette.FREE))
	button.mouse_exited.connect(func() -> void: session.action_tip.hide_content())
	return button


func _on_unarmed_pressed(mode: StringName) -> void:
	session.weapon = WeaponDef.unarmed_strike()
	session.unarmed_mode = mode
	hud.refresh()


func _on_unarmed_hovered(mode: StringName, button: Button) -> void:
	clear_action_preview()
	var title := HudTexts.action_tip_title(Texts.UNARMED_MODE_NAMES[mode], Texts.COST_FREE, Palette.FREE)
	var body := HudTexts.unarmed_mode_tooltip(session.player, mode, UnarmedStrikeAction.dc(session.player))
	_show_button_tip(title, body, button)


## Survol du bouton Attaque : l'arme ou l'option choisie, et comment s'en
## servir. Rien quand son volet est ouvert (la bulle le cacherait).
func on_attack_hovered() -> void:
	if session.command_bar.is_flyout_open() or session.state == null:
		return
	clear_action_preview()
	var body := ""
	if session.weapon.is_unarmed():
		body = HudTexts.unarmed_mode_tooltip(
			session.player, session.unarmed_mode, UnarmedStrikeAction.dc(session.player)
		)
	else:
		body = HudTexts.weapon_tooltip(session.player, session.weapon)
	body += "\n" + Texts.colored(Texts.ATTACK_SLOT_HINT, Palette.MUTED)
	if AttackAction.has_off_hand_weapons(session.player):
		body += "\n" + Texts.colored(Texts.OFF_HAND_REMINDER_TOOLTIP, Palette.MUTED)
	_show_button_tip(
		HudTexts.action_tip_title(Texts.ATTACK_TITLE, Texts.COST_ACTION, Palette.ACTION),
		body,
		session.command_bar.attack_button
	)


## Bulle d'un bouton de la barre : en bas du panneau droit, jamais sur le
## plateau (l'aperçu de l'action s'y dessine). Au-dessus d'un volet ouvert
## qui déborde sur le panneau.
func _show_button_tip(title: String, body: String, _button: Button) -> void:
	var area := _side_panel.get_global_rect()
	var flyout := session.command_bar.open_flyout_rect()
	if flyout.has_area() and flyout.intersects(area):
		area.size.y = minf(area.size.y, flyout.position.y - area.position.y)
	session.action_tip.show_in(title, body, area)


## Couleur du coût d'une action : son liseré et le titre de sa bulle.
static func _cost_color(cost: Action.Cost) -> Color:
	match cost:
		Action.Cost.ACTION:
			return Palette.ACTION
		Action.Cost.BONUS_ACTION:
			return Palette.BONUS_ACTION
		Action.Cost.REACTION:
			return Palette.REACTION
		Action.Cost.MOVEMENT:
			return Palette.MOVEMENT
	return Palette.FREE


## Coût de l'action d'un bouton, tel que le moteur le donne.
func _cost_of(id: StringName) -> Action.Cost:
	var action: Action = session.action_factories[id].call()
	return action.cost(session.state)


## Bouton d'une action, rangé à son rang dans la barre, avec sa touche fixe
## et un liseré à la couleur de son coût.
func _add_action_button(id: StringName, tier: CommandBar.Tier) -> Button:
	var button := _make_bar_button()
	button.text = Texts.action_name(id)
	button.icon = Icons.of(id)
	button.add_child(_cost_stripe(_cost_color(_cost_of(id))))
	button.pressed.connect(action_flows.on_action_pressed.bind(id))
	button.mouse_entered.connect(_on_action_hovered.bind(id, button))
	button.mouse_exited.connect(_on_action_unhovered.bind(button))
	if KeyMap.ACTION_KEYS.has(id):
		session.command_bar.add_action(
			button, tier, KeyMap.shortcut(KeyMap.ACTION_KEYS[id]), OS.get_keycode_string(KeyMap.ACTION_KEYS[id])
		)
	elif KeyMap.PHYSICAL_ACTION_KEYS.has(id):
		session.command_bar.add_action(
			button,
			tier,
			KeyMap.shortcut(KeyMap.PHYSICAL_ACTION_KEYS[id], true),
			KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[id])
		)
	else:
		session.command_bar.add_action(button, tier, null, "")
	session.action_buttons[id] = button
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
func _on_action_hovered(id: StringName, button: Button) -> void:
	session.hovered_action = id
	session.hovered_action_button = button
	show_action_preview()


func _on_action_unhovered(button: Button) -> void:
	if button == session.hovered_action_button:
		clear_action_preview()


func clear_action_preview() -> void:
	session.hovered_action = &""
	session.hovered_action_button = null
	if session.action_tip != null:
		session.action_tip.hide_content()
	session.board.reach_preview = []
	session.board.hiding_preview = []
	session.board.ring_cells = []
	session.board.threats_faded = false
	session.board.threat_preview = []


func show_action_preview() -> void:
	var id := session.hovered_action
	if id.is_empty() or session.state == null:
		return
	session.board.reach_preview = []
	session.board.hiding_preview = []
	session.board.ring_cells = []
	session.board.threats_faded = false
	session.board.threat_preview = []
	var action: Action = session.action_factories[id].call()
	var reason := action.validate(session.state)
	var lines: PackedStringArray = []
	var description := HudTexts.action_description(session.state, session.player, id)
	if not description.is_empty():
		lines.append(description)
	if PlayerOptions.is_player_turn(session):
		var preview := _action_preview_text(id)
		if not preview.is_empty():
			lines.append(Texts.colored(preview, Palette.ALLY))
	if not reason.is_empty():
		lines.append(HudTexts.refusal(reason))
	var cost := action.cost(session.state)
	# Un deuxième geste avec un objet prend l'action Utiliser : on le dit.
	var cost_name: String = Texts.COST_NAMES[cost]
	if action is InteractAction and cost == Action.Cost.ACTION:
		cost_name = Texts.COST_UTILIZE
	_show_button_tip(
		HudTexts.action_tip_title(Texts.action_name(id), cost_name, _cost_color(cost)),
		"\n".join(lines),
		session.hovered_action_button
	)


## Aperçu d'une action sur le plateau, et sa phrase pour la bulle. Tout vient
## du moteur : portée, menaces, qui nous voit, cases pour se cacher.
func _action_preview_text(id: StringName) -> String:
	match id:
		StandardAction.DASH:
			var after_dash := Movement.movement_after_dash(session.state, session.player)
			var current := Movement.reachable_cells(session.state)
			var extended := Movement.reachable_from(session.state, session.player, session.player.cell, after_dash)
			var extra: Array[Vector2i] = []
			for cell: Vector2i in extended:
				if not current.has(cell):
					extra.append(cell)
			session.board.reach_preview = extra
			return HudTexts.preview_dash(session.state.movement_left, after_dash)
		StandardAction.DISENGAGE:
			var threats := OpportunityAttacks.threat_cells(session.state, session.player)
			var cells: Array[Vector2i] = []
			var threatening: Array[Combatant] = []
			for cell: Vector2i in threats:
				cells.append(cell)
				for enemy: Combatant in threats[cell]:
					if not threatening.has(enemy):
						threatening.append(enemy)
			session.board.threat_preview = cells
			session.board.threats_faded = true
			return HudTexts.preview_disengage(threatening)
		StandardAction.DODGE:
			var seeing := Stealth.enemies_seeing(session.state, session.player)
			session.board.ring_cells = PlayerOptions.token_cells(session, seeing)
			return HudTexts.preview_dodge(seeing)
		HideAction.ID:
			session.board.hiding_preview = Stealth.hiding_cells(session.state, session.player)
			var seeing := Stealth.enemies_seeing(session.state, session.player)
			session.board.ring_cells = PlayerOptions.token_cells(session, seeing)
			var here := Texts.PREVIEW_HIDE_HERE if seeing.is_empty() else HudTexts.preview_hide_seen(seeing)
			return "%s\n%s" % [Texts.PREVIEW_HIDE_CELLS, here]
		InfluenceAction.ID:
			var urged := PlayerOptions.influence_targets(session)
			session.board.ring_cells = PlayerOptions.token_cells(session, urged)
			return Texts.PREVIEW_INFLUENCE if not urged.is_empty() else ""
		StudyAction.ID:
			# Les ennemis que l'action accepte : c'est la règle qui le dit.
			var unknown: Array[Combatant] = []
			for enemy in session.state.living_enemies_of(session.player):
				if StudyAction.new(session.player, enemy).validate(session.state).is_empty():
					unknown.append(enemy)
			session.board.ring_cells = PlayerOptions.token_cells(session, unknown)
			return Texts.PREVIEW_STUDY if not unknown.is_empty() else ""
		HelpAction.ID:
			var targets: Array[Combatant] = []
			for help in PlayerOptions.help_targets(session):
				targets.append(help.target)
			session.board.ring_cells = PlayerOptions.token_cells(session, targets)
			return Texts.PREVIEW_HELP if not targets.is_empty() else ""
		SearchAction.ID:
			var hidden := Stealth.hidden_enemies_of(session.state, session.player)
			session.board.ring_cells = PlayerOptions.token_cells(session, hidden)
			return HudTexts.preview_search(hidden.size())
		StandUpAction.ID:
			return HudTexts.preview_stand_up(StandUpAction.squares_needed(session.state, session.player))
		InteractAction.ID, InteractAction.PICK_UP_ID:
			var options: PackedStringArray = []
			var cells: Array[Vector2i] = []
			for action in (
				PlayerOptions.interactions(session) if id == InteractAction.ID else PlayerOptions.pick_ups(session)
			):
				options.append(PromptTexts.hand_step_option(action.step))
				if action.step.kind == HandStep.Kind.PICK_UP:
					cells.append(action.step.cell)
			session.board.reach_preview = cells
			return "\n".join(options)
	return ""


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


func _on_weapon_hovered(weapon: WeaponDef, button: Button) -> void:
	clear_action_preview()
	var title := HudTexts.action_tip_title(weapon.display_name, Texts.COST_FREE, Palette.FREE)
	var body := (
		HudTexts.weapon_tooltip(session.player, weapon)
		+ "\n"
		+ Texts.colored(HudTexts.weapon_whereabouts(session.state, session.player, weapon), Palette.ALLY)
	)
	_show_button_tip(title, body, button)


func _on_weapon_pressed(weapon: WeaponDef) -> void:
	session.weapon = weapon
	session.unarmed_mode = WeaponDef.UNARMED_STRIKE
	hud.refresh()
