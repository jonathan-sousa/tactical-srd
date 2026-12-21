## Commandes de la scène de combat : lignes des armes, des sorts, des
## capacités et des actions dans le menu (CommandMenu), leur état (grisé, visible, arme
## choisie, coût dépensé), raccourcis, bulles et aperçus au survol d'une
## ligne. Nœud enfant de la scène : il lit l'état partagé (CombatSession) ; une
## ligne choisie passe à ActionFlows.
class_name ActionBar
extends Node

## Actions de la page Actions du menu, dans l'ordre d'affichage : celles de
## la situation en tête (visibles seulement quand elles servent), puis les
## courantes, puis les plus rares. Les capacités de classe (Second souffle)
## ont leur page.
const COMMON_ACTIONS: Array[StringName] = [
	StandardAction.DASH, StandardAction.DISENGAGE, StandardAction.DODGE, HideAction.ID
]
const SITUATIONAL_ACTIONS: Array[StringName] = [
	MagicAction.ID,
	PotionAction.ID,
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


## Branche ce qui ne change pas d'un personnage à l'autre : la ligne
## Attaquer (sa bulle au survol) et le retour au menu principal.
func connect_views() -> void:
	var attack_button := session.command_menu.attack_button
	attack_button.mouse_entered.connect(on_attack_hovered)
	attack_button.mouse_exited.connect(func() -> void: session.action_tip.release())
	attack_button.pressed.connect(func() -> void: session.action_tip.hide_content())
	session.command_menu.page_closed.connect(clear_action_preview)


## Menu de commandes du personnage commandé (voir CommandMenu) : la page
## Attaquer (ses armes, puis la frappe à mains nues et ses options), ses
## sorts, puis les capacités et les actions, chacune avec sa touche fixe. L'arme choisie sert
## à attaquer ; en changer ne coûte rien (voir docs/rules-deviations.md).
func build_command_menu() -> void:
	session.command_menu.clear()
	session.weapon_buttons.clear()
	session.unarmed_buttons.clear()
	session.action_buttons.clear()
	session.action_factories.clear()
	session.spell_buttons.clear()
	session.metamagic_buttons.clear()
	session.metamagic = &""
	clear_action_preview()
	# Armes et options à mains nues forment un seul choix.
	var group := ButtonGroup.new()
	session.command_menu.add_header(CommandMenu.Category.ATTACK, Texts.SECTION_WEAPONS)
	var weapons := PlayerOptions.attack_weapons(session)
	for i in weapons.size():
		var weapon := weapons[i]
		var button := _make_choice_button(group)
		button.icon = Art.texture(weapon.icon)
		button.pressed.connect(_on_weapon_pressed.bind(weapon))
		button.mouse_entered.connect(_on_weapon_hovered.bind(weapon, button))
		if i < KeyMap.WEAPON_KEYS.size():
			session.command_menu.add_action(
				button,
				CommandMenu.Category.ATTACK,
				KeyMap.shortcut(KeyMap.WEAPON_KEYS[i], true),
				KeyMap.physical_label(KeyMap.WEAPON_KEYS[i])
			)
		else:
			session.command_menu.add_action(button, CommandMenu.Category.ATTACK, null, "")
		session.weapon_buttons[weapon] = button
	session.command_menu.add_header(CommandMenu.Category.ATTACK, Texts.UNARMED_SECTION)
	for i in UNARMED_MODES.size():
		var mode := UNARMED_MODES[i]
		var button := _make_choice_button(group)
		button.text = Texts.UNARMED_DAMAGE if mode == WeaponDef.UNARMED_STRIKE else Texts.UNARMED_MODE_NAMES[mode]
		button.icon = Icons.of(mode)
		button.pressed.connect(_on_unarmed_pressed.bind(mode))
		button.mouse_entered.connect(_on_unarmed_hovered.bind(mode, button))
		session.command_menu.add_action(
			button,
			CommandMenu.Category.ATTACK,
			KeyMap.shortcut(KeyMap.UNARMED_KEYS[i], true),
			KeyMap.physical_label(KeyMap.UNARMED_KEYS[i])
		)
		session.unarmed_buttons[mode] = button
	# Option : assommer plutôt que tuer. Hors du choix d'arme (pas de groupe).
	session.command_menu.add_header(CommandMenu.Category.ATTACK, Texts.SECTION_ATTACK_OPTION)
	session.knock_out_button = CommandMenu.make_row()
	session.knock_out_button.toggle_mode = true
	session.knock_out_button.text = Texts.KNOCK_OUT
	session.knock_out_button.icon = Icons.of(SetLethalAction.ID)
	session.knock_out_button.pressed.connect(action_flows.on_knock_out_pressed)
	session.knock_out_button.mouse_entered.connect(
		func() -> void:
			_show_button_tip(
				HudTexts.action_tip_title(Texts.KNOCK_OUT, Texts.COST_FREE, Palette.FREE),
				Texts.KNOCK_OUT_TOOLTIP,
				session.knock_out_button
			)
	)
	session.knock_out_button.mouse_exited.connect(func() -> void: session.action_tip.release())
	session.command_menu.add_action(
		session.knock_out_button,
		CommandMenu.Category.ATTACK,
		KeyMap.shortcut(KeyMap.KNOCK_OUT_KEY, true),
		KeyMap.physical_label(KeyMap.KNOCK_OUT_KEY)
	)

	var spells := CastSpellAction.spells_of(session.player)
	for i in spells.size():
		_add_spell_button(spells[i], i)
	var metamagic := session.player.definition.feature(Feature.METAMAGIC) as MetamagicFeature
	if metamagic != null:
		session.command_menu.add_header(CommandMenu.Category.SPELLS, Texts.SECTION_METAMAGIC)
		for option in metamagic.options:
			_add_metamagic_button(option)

	# Ruse : Foncer, Se désengager et Se cacher prennent l'action bonus tant
	# qu'elle reste, puis l'action du tour.
	for kind in StandardAction.ALL:
		session.action_factories[kind] = func() -> Action:
			return StandardAction.new(session.player, kind, PlayerOptions.is_bonus_action_first(session, kind))
	session.action_factories[SearchAction.ID] = func() -> Action: return SearchAction.new(session.player)
	session.action_factories[HideAction.ID] = func() -> Action:
		return HideAction.new(session.player, PlayerOptions.is_bonus_action_first(session, HideAction.ID))
	session.action_factories[HelpAction.ID] = func() -> Action: return PlayerOptions.help_for_button(session)
	session.action_factories[StandUpAction.ID] = func() -> Action: return StandUpAction.new(session.player)
	session.action_factories[InteractAction.ID] = func() -> Action: return PlayerOptions.interaction_for_button(session)
	session.action_factories[InteractAction.PICK_UP_ID] = func() -> Action:
		return PlayerOptions.pick_up_for_button(session)
	session.action_factories[EscapeGrappleAction.ID] = func() -> Action: return EscapeGrappleAction.new(session.player)
	session.action_factories[StudyAction.ID] = func() -> Action: return PlayerOptions.study_for_button(session)
	session.action_factories[InfluenceAction.ID] = func() -> Action: return PlayerOptions.influence_for_button(session)
	session.action_factories[MagicAction.ID] = func() -> Action: return PlayerOptions.magic_for_button(session)
	session.action_factories[PotionAction.ID] = func() -> Action: return PlayerOptions.potion_for_button(session)
	session.action_factories[ReleaseGrappleAction.ID] = func() -> Action:
		return PlayerOptions.release_for_button(session)
	# Préparer : sa réponse et son déclencheur se choisissent ensuite ; le
	# bouton ne vérifie que l'action du tour.
	session.action_factories[ReadyAction.ID] = func() -> Action:
		return ReadyAction.new(session.player, AttackAction.ID, ReadyAction.ADJACENT)
	if session.player.definition.has_feature(Feature.SECOND_WIND):
		session.action_factories[SecondWindAction.ID] = func() -> Action: return SecondWindAction.new(session.player)
		_add_action_button(SecondWindAction.ID, CommandMenu.Category.FEATURES)
	if session.player.definition.has_feature(Feature.ACTION_SURGE):
		session.action_factories[ActionSurgeAction.ID] = func() -> Action: return ActionSurgeAction.new(session.player)
		_add_action_button(ActionSurgeAction.ID, CommandMenu.Category.FEATURES)
	if session.player.definition.has_feature(Feature.CHANNEL_DIVINITY):
		session.action_factories[DivineSparkAction.ID] = func() -> Action:
			return PlayerOptions.divine_spark_for_button(session)
		_add_action_button(DivineSparkAction.ID, CommandMenu.Category.FEATURES)
		session.action_factories[TurnUndeadAction.ID] = func() -> Action: return TurnUndeadAction.new(session.player)
		_add_action_button(TurnUndeadAction.ID, CommandMenu.Category.FEATURES)
	if session.player.definition.has_feature(Feature.FONT_OF_MAGIC):
		session.action_factories[CreateSpellSlotAction.ID] = func() -> Action:
			return CreateSpellSlotAction.new(session.player)
		_add_action_button(CreateSpellSlotAction.ID, CommandMenu.Category.FEATURES)
		session.action_factories[ConvertSpellSlotAction.ID] = func() -> Action:
			return ConvertSpellSlotAction.new(session.player)
		_add_action_button(ConvertSpellSlotAction.ID, CommandMenu.Category.FEATURES)
	if session.player.definition.has_feature(Feature.INNATE_SORCERY):
		session.action_factories[InnateSorceryAction.ID] = func() -> Action:
			return InnateSorceryAction.new(session.player)
		_add_action_button(InnateSorceryAction.ID, CommandMenu.Category.FEATURES)
	for id in SITUATIONAL_ACTIONS:
		_add_action_button(id, CommandMenu.Category.ACTIONS, true)
	for id in COMMON_ACTIONS + MORE_ACTIONS:
		_add_action_button(id, CommandMenu.Category.ACTIONS)


## Le menu suit l'état du combat : reconstruit si les armes ont changé,
## chaque ligne grisée quand son action est impossible, la case de son coût
## tramée quand ce coût est dépensé, l'arme choisie remplacée si elle ne peut
## plus servir, les actions de situation montrées seulement quand elles
## servent.
func refresh() -> void:
	# Une arme ramassée rejoint la page Attaquer : on reconstruit le menu.
	if session.weapon_buttons.size() != PlayerOptions.attack_weapons(session).size():
		build_command_menu()
	var player_turn := PlayerOptions.is_player_turn(session)
	for id: StringName in session.action_buttons:
		var action := PlayerOptions.action_from_factory(session, id)
		var button := session.action_buttons[id]
		button.disabled = not player_turn or not action.validate(session.state).is_empty()
		var cost := action.cost(session.state)
		session.command_menu.set_cost(button, cost, player_turn and _is_spent(cost))

	# Métamagie : une option à la fois, oubliée hors du tour ou sans points.
	if session.state.over or session.state.active() != session.player:
		session.metamagic = &""
	for option: StringName in session.metamagic_buttons:
		var option_button := session.metamagic_buttons[option]
		var unavailable := not Metamagic.reason(session.state, session.player, null, option).is_empty()
		if unavailable and session.metamagic == option:
			session.metamagic = &""
		option_button.disabled = not player_turn or unavailable
		option_button.set_pressed_no_signal(session.metamagic == option)
	for spell: SpellDef in session.spell_buttons:
		var spell_button := session.spell_buttons[spell]
		var cast := PlayerOptions.spell_for_button(session, spell)
		spell_button.disabled = not player_turn or not cast.validate(session.state).is_empty()
		var spell_cost := cast.cost(session.state)
		session.command_menu.set_cost(spell_button, spell_cost, player_turn and _is_spent(spell_cost))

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
	var menu := session.command_menu
	menu.attack_button.icon = Icons.of_attack(session.weapon, session.unarmed_mode)
	menu.set_attack_detail(HudTexts.attack_detail(attack_name, not session.player.lethal))
	menu.set_cost(menu.attack_button, Action.Cost.ACTION, player_turn and _is_spent(Action.Cost.ACTION))
	# Assommer : la case suit l'intention ; la ligne Attaquer la rappelle.
	session.knock_out_button.set_pressed_no_signal(not session.player.lethal)
	session.knock_out_button.disabled = (
		not player_turn
		or not SetLethalAction.new(session.player, not session.player.lethal).validate(session.state).is_empty()
	)
	# Actions de situation : seulement quand elles servent.
	for id in SITUATIONAL_ACTIONS:
		session.action_buttons[id].visible = SituationalActions.applies(session.state, session.player, id)
	menu.update_categories()


## Ce coût est-il déjà dépensé ce tour-ci ?
func _is_spent(cost: Action.Cost) -> bool:
	match cost:
		Action.Cost.ACTION:
			return session.state.action_used
		Action.Cost.BONUS_ACTION:
			return session.state.bonus_action_used
		Action.Cost.REACTION:
			return not session.player.reaction_available
		Action.Cost.MOVEMENT:
			return session.state.movement_left <= 0
	return false


## Ligne d'arme ou d'option à mains nues, dans la page Attaquer.
func _make_choice_button(group: ButtonGroup) -> Button:
	var button := CommandMenu.make_row()
	button.toggle_mode = true
	button.button_group = group
	button.mouse_exited.connect(func() -> void: session.action_tip.release())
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


## Survol de la ligne Attaquer : l'arme ou l'option choisie, et comment s'en
## servir.
func on_attack_hovered() -> void:
	if session.state == null:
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
		session.command_menu.attack_button
	)


## Bulle d'une ligne du menu : en bas de la colonne de droite, jamais sur le
## plateau (l'aperçu de l'action s'y dessine).
func _show_button_tip(title: String, body: String, _button: Button) -> void:
	session.action_tip.show_in(title, body, _side_panel.get_global_rect())


## Couleur du coût d'une action : le titre de sa bulle.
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


## Ligne d'une action, rangée dans sa page du menu, avec sa touche fixe.
## `situational` : visible seulement quand elle sert (voir refresh).
func _add_action_button(id: StringName, category: CommandMenu.Category, situational: bool = false) -> Button:
	var button := CommandMenu.make_row()
	button.text = Texts.action_name(id)
	button.icon = Icons.of(id)
	button.pressed.connect(action_flows.on_action_pressed.bind(id))
	button.mouse_entered.connect(_on_action_hovered.bind(id, button))
	button.mouse_exited.connect(_on_action_unhovered.bind(button))
	if KeyMap.ACTION_KEYS.has(id):
		session.command_menu.add_action(
			button,
			category,
			KeyMap.shortcut(KeyMap.ACTION_KEYS[id]),
			OS.get_keycode_string(KeyMap.ACTION_KEYS[id]),
			situational
		)
	elif KeyMap.PHYSICAL_ACTION_KEYS.has(id):
		session.command_menu.add_action(
			button,
			category,
			KeyMap.shortcut(KeyMap.PHYSICAL_ACTION_KEYS[id], true),
			KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[id]),
			situational
		)
	else:
		session.command_menu.add_action(button, category, null, "", situational)
	session.action_buttons[id] = button
	return button


## Ligne d'un sort dans la page Sorts, avec sa touche (C, B…).
func _add_spell_button(spell: SpellDef, index: int) -> void:
	var button := CommandMenu.make_row()
	button.text = spell.display_name
	button.icon = Icons.of(CastSpellAction.ID)
	button.pressed.connect(action_flows.on_spell_pressed.bind(spell))
	button.mouse_entered.connect(_on_spell_hovered.bind(spell, button))
	button.mouse_exited.connect(func() -> void: session.action_tip.release())
	if index < KeyMap.SPELL_KEYS.size():
		session.command_menu.add_action(
			button,
			CommandMenu.Category.SPELLS,
			KeyMap.shortcut(KeyMap.SPELL_KEYS[index], true),
			KeyMap.physical_label(KeyMap.SPELL_KEYS[index])
		)
	else:
		session.command_menu.add_action(button, CommandMenu.Category.SPELLS, null, "")
	session.spell_buttons[spell] = button


## Ligne d'une option de Métamagie dans la page Sorts : une case à cocher
## (comme Assommer), sans touche.
func _add_metamagic_button(option: StringName) -> void:
	var button := CommandMenu.make_row()
	button.toggle_mode = true
	button.text = Texts.METAMAGIC_NAMES[option]
	button.icon = Icons.of(option)
	button.pressed.connect(action_flows.on_metamagic_pressed.bind(option))
	button.mouse_entered.connect(_on_metamagic_hovered.bind(option, button))
	button.mouse_exited.connect(func() -> void: session.action_tip.release())
	session.command_menu.add_action(button, CommandMenu.Category.SPELLS, null, "")
	session.metamagic_buttons[option] = button


func _on_metamagic_hovered(option: StringName, button: Button) -> void:
	clear_action_preview()
	var body := HudTexts.metamagic_tooltip(session.player, option)
	var reason := Metamagic.reason(session.state, session.player, null, option)
	if PlayerOptions.is_player_turn(session) and not reason.is_empty():
		body += "\n" + HudTexts.refusal(reason)
	_show_button_tip(
		HudTexts.action_tip_title(Texts.METAMAGIC_NAMES[option], Texts.COST_FREE, Palette.FREE), body, button
	)


## Survol d'un sort : ce qu'il fait, ses emplacements, et la raison d'un
## refus (aucun ennemi à portée, plus d'emplacement, pas de main libre).
func _on_spell_hovered(spell: SpellDef, button: Button) -> void:
	clear_action_preview()
	var body := HudTexts.spell_tooltip(session.state, session.player, spell)
	var cast := PlayerOptions.spell_for_button(session, spell)
	var reason := cast.validate(session.state)
	if PlayerOptions.is_player_turn(session) and not reason.is_empty():
		# Aucune cible possible : pas d'ennemi à portée.
		var refusal := Texts.colored(Texts.SPELL_NO_TARGET, Palette.DANGER)
		body += "\n" + (refusal if reason == Action.INVALID_CHOICE else HudTexts.refusal(reason))
	var cost := cast.cost(session.state)
	var title := HudTexts.action_tip_title(spell.display_name, Texts.COST_NAMES[cost], _cost_color(cost))
	_show_button_tip(title, body, button)


## Survol d'un bouton d'action : sa bulle (coût, effet, raison d'un refus) et
## son aperçu sur le plateau.
func _on_action_hovered(id: StringName, button: Button) -> void:
	session.hovered_action = id
	session.hovered_action_button = button
	show_action_preview()


## La souris quitte la ligne : l'aperçu s'efface ; la bulle reste un instant,
## le temps d'aller y lire un mot du glossaire (BoardTooltip.release).
func _on_action_unhovered(button: Button) -> void:
	if button == session.hovered_action_button:
		_clear_board_preview()
		session.action_tip.release()


func clear_action_preview() -> void:
	if session.action_tip != null:
		session.action_tip.hide_content()
	_clear_board_preview()


func _clear_board_preview() -> void:
	session.hovered_action = &""
	session.hovered_action_button = null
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
		PotionAction.ID:
			var drinkers: Array[Combatant] = []
			for potion in PlayerOptions.potion_targets(session):
				drinkers.append(potion.target)
			session.board.ring_cells = PlayerOptions.token_cells(session, drinkers)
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
