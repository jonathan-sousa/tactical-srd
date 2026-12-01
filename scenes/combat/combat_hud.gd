## Affichage de la scène de combat : panneaux et pions rafraîchis après
## chaque changement, pions qui partagent une case, ligne d'aide sous le
## plateau, bouton Fin de tour qui pulse, taille du texte. Nœud enfant de
## la scène : il lit l'état partagé (CombatSession).
class_name CombatHud
extends Node

## Un refus reste affiché ce temps-là sous le plateau, puis s'efface.
const HINT_WARNING_SECONDS := 3.0
## Rounds pendant lesquels le rappel des gestes s'affiche sous le plateau.
const HINT_GESTURE_ROUNDS := 2

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession

var state: CombatState:
	get:
		return session.state
	set(value):
		session.state = value

## Numéro du dernier message de la ligne d'aide : un refus ne s'efface que
## s'il est encore affiché.
var _hint_serial := 0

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
var _board: BoardView:
	get:
		return session.board
	set(value):
		session.board = value
var _busy: bool:
	get:
		return session.busy
	set(value):
		session.busy = value
var _command_bar: CommandBar:
	get:
		return session.command_bar
	set(value):
		session.command_bar = value
var _end_turn_button: Button:
	get:
		return session.end_turn_button
	set(value):
		session.end_turn_button = value
var _hint_label: Label:
	get:
		return session.hint_label
	set(value):
		session.hint_label = value
var _hint_warning: bool:
	get:
		return session.hint_warning
	set(value):
		session.hint_warning = value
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
var _hovered_cell: Vector2i:
	get:
		return session.hovered_cell
	set(value):
		session.hovered_cell = value
var _initiative_bar: InitiativeBar:
	get:
		return session.initiative_bar
	set(value):
		session.initiative_bar = value
var _knock_out_button: Button:
	get:
		return session.knock_out_button
	set(value):
		session.knock_out_button = value
var _panel: CharacterPanel:
	get:
		return session.panel
	set(value):
		session.panel = value
var _player: Combatant:
	get:
		return session.player
	set(value):
		session.player = value
var _pulse: Tween:
	get:
		return session.pulse
	set(value):
		session.pulse = value
var _tactical: bool:
	get:
		return session.tactical
	set(value):
		session.tactical = value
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


func refresh() -> void:
	# Une arme ramassée rejoint le volet Attaque : on reconstruit la barre.
	if _weapon_buttons.size() != _attack_weapons().size():
		_build_command_bar()
	_panel.refresh(_player, state)
	_initiative_bar.refresh(state, _player)
	for combatant: Combatant in _tokens:
		_tokens[combatant].conditions = Effects.effects_on(state, combatant)
	_spread_shared_tokens()

	var player_turn := _is_player_turn()
	var reachable: Dictionary[Vector2i, int] = {}
	if player_turn:
		reachable = Movement.reachable_cells(state)
	_board.reachable = reachable
	var attackable: Array[Vector2i] = []
	if player_turn:
		for enemy in state.living_enemies_of(_player):
			var cell := _tokens[enemy].cell
			var action := _action_for_cell(cell)
			if (action is AttackAction or action is UnarmedStrikeAction) and action.validate(state).is_empty():
				attackable.append(cell)
	_board.attackable = attackable

	# Barre d'actions : grisée si l'action est impossible, avec la raison.
	for id: StringName in _action_buttons:
		var button := _action_buttons[id]
		var action: Action = _action_factories[id].call()
		var reason := action.validate(state)
		button.disabled = not player_turn or not reason.is_empty()

	# Armes au sol, sur le plateau.
	var ground_map: Dictionary[Vector2i, Array] = {}
	for item in state.ground:
		if not ground_map.has(item.cell):
			ground_map[item.cell] = []
		ground_map[item.cell].append(item.weapon.id)
	_board.ground_items = ground_map

	# Armes : plus de javelots, on revient à l'arme de corps à corps.
	if _weapon == null or not AttackAction.weapon_available(state, _player, _weapon):
		_weapon = _player.melee_weapon()
		if _weapon == null:
			for weapon in _player.weapons:
				if AttackAction.weapon_available(state, _player, weapon):
					_weapon = weapon
					break
	for weapon: WeaponDef in _weapon_buttons:
		var button := _weapon_buttons[weapon]
		button.text = HudTexts.weapon_button(_player, weapon)
		button.set_pressed_no_signal(weapon == _weapon)
		button.disabled = not AttackAction.weapon_available(state, _player, weapon)
	for mode: StringName in _unarmed_buttons:
		_unarmed_buttons[mode].set_pressed_no_signal(_weapon.is_unarmed() and _unarmed_mode == mode)
	var attack_name: String = (
		Texts.UNARMED_MODE_NAMES[_unarmed_mode] if _weapon.is_unarmed() else HudTexts.weapon_button(_player, _weapon)
	)
	_command_bar.attack_button.text = HudTexts.attack_button(attack_name)
	var attack_icon := _unarmed_mode if _weapon.is_unarmed() else _weapon.id
	_command_bar.attack_button.icon = Icons.of(attack_icon) if Icons.has_icon(attack_icon) else null
	# Assommer : la case suit l'intention ; le bouton Attaque la rappelle.
	_knock_out_button.set_pressed_no_signal(not _player.lethal)
	_knock_out_button.disabled = (
		not player_turn or not SetLethalAction.new(_player, not _player.lethal).validate(state).is_empty()
	)
	_command_bar.set_attack_note(Texts.KNOCK_OUT if not _player.lethal else "")
	# Actions de situation : seulement quand elles servent.
	for id in ActionBar.SITUATIONAL_ACTIONS:
		_action_buttons[id].visible = SituationalActions.applies(state, _player, id)
	_command_bar.fit()

	# Bouton « Fin de tour » grisé hors du tour du joueur, avec la raison.
	var end_turn_reason := EndTurnAction.new(_player).validate(state)
	_end_turn_button.disabled = _busy or not end_turn_reason.is_empty()
	_end_turn_button.tooltip_text = Texts.reason(end_turn_reason) if not end_turn_reason.is_empty() else ""

	# La bulle et les aperçus suivent le nouvel état.
	_on_cell_hovered(_hovered_cell)
	if not _hovered_action.is_empty() and is_instance_valid(_hovered_action_button):
		_show_action_preview()
	if _tactical:
		_set_tactical(true)

	# Plus rien à faire : le bouton pulse pour inviter à finir le tour.
	var nothing_left := player_turn and state.action_used and state.movement_left == 0 and attackable.is_empty()
	set_pulse(nothing_left)
	if nothing_left:
		set_hint(Texts.NOTHING_LEFT)


## Deux combattants sur la même case (l'un arrêté dans la case de l'autre) :
## leurs pions sont décalés de part et d'autre du centre.
func _spread_shared_tokens() -> void:
	for combatant: Combatant in _tokens:
		var token := _tokens[combatant]
		if combatant.is_dead or token.cell != combatant.position:
			continue
		var center := _board.cell_center(token.cell)
		var sharing := Movement.sharing_cell(state, combatant)
		if sharing.is_empty():
			if token.position.distance_to(center) < BoardView.CELL_SIZE / 2.0:
				token.position = center
			continue
		var side := -1.0 if state.combatants.find(combatant) < state.combatants.find(sharing[0]) else 1.0
		token.position = center + Vector2(side * BoardView.CELL_SIZE * 0.22, 0)


## Ligne d'aide sous le plateau : seulement ce qui sert sur le moment (un
## mode en cours, le tour adverse, un refus…). `warning` : un refus, en
## rouge, qui s'efface de lui-même au bout de HINT_WARNING_SECONDS.
func set_hint(text: String, warning: bool = false) -> void:
	_hint_label.text = text
	_hint_serial += 1
	_hint_warning = warning
	if not warning:
		_hint_label.remove_theme_color_override(&"font_color")
		return
	_hint_label.add_theme_color_override(&"font_color", Palette.DANGER)
	var serial := _hint_serial
	# Note Godot : create_timer(durée, false) : le minuteur s'arrête pendant
	# la pause.
	await get_tree().create_timer(HINT_WARNING_SECONDS, false).timeout
	if serial == _hint_serial and is_inside_tree():
		set_hint(idle_hint())


## Aide au repos, pendant son tour : après le combat, stabiliser ; pendant
## les HINT_GESTURE_ROUNDS premiers rounds, le rappel des gestes (ensuite,
## il est dans le menu Pause, page « Commandes ») ; sinon rien.
func idle_hint() -> String:
	if state == null or not _is_player_turn():
		return ""
	if state.aftermath:
		return Texts.AFTERMATH_HINT
	return Texts.TACTICAL_HINT if state.round <= HINT_GESTURE_ROUNDS else ""


func apply_text_size() -> void:
	# Deux lignes au plus, dans une hauteur fixe : la mise en page ne bouge
	# pas quand un message est plus long.
	_hint_label.add_theme_font_size_override(&"font_size", Settings.font_size(16, 17))


func set_pulse(enabled: bool) -> void:
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	_end_turn_button.modulate = Color.WHITE
	if enabled:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(_end_turn_button, "modulate", Color(1.4, 1.25, 0.6), 0.5)
		_pulse.tween_property(_end_turn_button, "modulate", Color.WHITE, 0.5)


## Service (voir CombatSession.action_for_cell).
func _action_for_cell(cell: Vector2i) -> Action:
	return session.action_for_cell.call(cell)


## Service (voir CombatSession.attack_weapons).
func _attack_weapons() -> Array[WeaponDef]:
	return session.attack_weapons.call()


## Service (voir CombatSession.build_command_bar).
func _build_command_bar() -> void:
	session.build_command_bar.call()


## Service (voir CombatSession.is_player_turn).
func _is_player_turn() -> bool:
	return session.is_player_turn.call()


## Service (voir CombatSession.on_cell_hovered).
func _on_cell_hovered(cell: Vector2i) -> void:
	session.on_cell_hovered.call(cell)


## Service (voir CombatSession.set_tactical).
func _set_tactical(enabled: bool) -> void:
	session.set_tactical.call(enabled)


## Service (voir CombatSession.show_action_preview).
func _show_action_preview() -> void:
	session.show_action_preview.call()
