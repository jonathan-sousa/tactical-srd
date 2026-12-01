## Survol et prévisions de la scène de combat : bulle sur un ennemi (chances
## de toucher, dégâts), un allié ou le décor, chemin et zones de menace,
## curseur, fiche au clic droit, vue tactique (Alt). Nœud enfant de la
## scène : il lit l'état partagé (CombatSession) et appelle les services
## du contrôleur par la session ; il ne calcule aucune règle.
class_name HoverPreview
extends Node

## Clic droit pendant le choix d'une case préparée : pas de case
## (BoardView.NO_CELL). Le contrôleur le relaie.
signal ready_cell_picked(cell: Vector2i)

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession

var state: CombatState:
	get:
		return session.state
	set(value):
		session.state = value

## Forme du curseur choisie au survol du plateau (lue par les tests).
var _cursor_shape := Input.CURSOR_ARROW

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
var _board_area: Control:
	get:
		return session.board_area
	set(value):
		session.board_area = value
var _help_armed: bool:
	get:
		return session.help_armed
	set(value):
		session.help_armed = value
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
var _hovered_cell: Vector2i:
	get:
		return session.hovered_cell
	set(value):
		session.hovered_cell = value
var _influence_armed: bool:
	get:
		return session.influence_armed
	set(value):
		session.influence_armed = value
var _magic_charges: int:
	get:
		return session.magic_charges
	set(value):
		session.magic_charges = value
var _magic_targets: Array[Combatant]:
	get:
		return session.magic_targets
	set(value):
		session.magic_targets = value
var _picking_ready_cell: bool:
	get:
		return session.picking_ready_cell
	set(value):
		session.picking_ready_cell = value
var _player: Combatant:
	get:
		return session.player
	set(value):
		session.player = value
var _sheet: CombatantSheet:
	get:
		return session.sheet
	set(value):
		session.sheet = value
var _study_armed: bool:
	get:
		return session.study_armed
	set(value):
		session.study_armed = value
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
var _tooltip: BoardTooltip:
	get:
		return session.tooltip
	set(value):
		session.tooltip = value
var _unarmed_mode: StringName:
	get:
		return session.unarmed_mode
	set(value):
		session.unarmed_mode = value


## Service du contrôleur (voir CombatSession.action_for_cell).
func _action_for_cell(cell: Vector2i) -> Action:
	return session.action_for_cell.call(cell)


## Service du contrôleur (voir CombatSession.enemy_token_at).
func _enemy_token_at(cell: Vector2i) -> Combatant:
	return session.enemy_token_at.call(cell)


## Service du contrôleur (voir CombatSession.idle_hint).
func _idle_hint() -> String:
	return session.idle_hint.call()


## Service du contrôleur (voir CombatSession.is_player_turn).
func _is_player_turn() -> bool:
	return session.is_player_turn.call()


## Service du contrôleur (voir CombatSession.set_hint).
func _set_hint(text: String, warning: bool = false) -> void:
	await session.set_hint.call(text, warning)


func on_cell_hovered(cell: Vector2i) -> void:
	_hovered_cell = cell
	# Hors de son tour, la ligne d'aide garde son message (« Tour de
	# l'adversaire… ») : seuls la bulle et les aperçus s'effacent.
	clear_hover(_is_player_turn())
	if not _is_player_turn() or cell == BoardView.NO_CELL or _sheet.visible:
		return
	if _help_armed:
		_set_hint(Texts.HELP_ARMED_HINT)
		return
	if _study_armed:
		_set_hint(Texts.STUDY_ARMED_HINT)
		return
	if _magic_charges > 0:
		_set_hint(LogTexts.magic_aim_hint(_magic_targets, MagicAction.darts_for(_magic_charges)))
		return
	if _influence_armed:
		_set_hint(Texts.INFLUENCE_ARMED_HINT)
		return
	var shown := _enemy_token_at(cell)
	if shown != null:
		_hover_enemy(shown, cell)
		return
	var occupant := state.combatant_at(cell)
	if occupant != null and occupant.side == _player.side:
		_hover_ally(occupant)
		return
	_hover_ground(cell)


## Clic droit : la fiche du combattant visible sur cette case (un ennemi
## caché n'en a pas : on ne sait pas qui il est ni s'il est là).
func on_cell_right_clicked(cell: Vector2i) -> void:
	if _picking_ready_cell:
		ready_cell_picked.emit(BoardView.NO_CELL)
		return
	if not _is_player_turn():
		return
	var combatant := state.combatant_at(cell)
	if combatant != null:
		open_sheet(combatant)


## Fiche d'un combattant (clic droit sur son pion ou sa pastille), pendant
## son tour.
func open_sheet(combatant: Combatant) -> void:
	if not _is_player_turn() or Stealth.is_hidden_from(state, combatant, _player):
		return
	var is_enemy := combatant.side != _player.side
	_tooltip.hide_content()
	_action_tip.hide_content()
	_sheet.open(
		HudTexts.combatant_sheet(combatant, state, is_enemy, Knowledge.shows_exact_hp(state, combatant)),
		_board_area.get_global_rect()
	)


## Survol d'une pastille d'initiative : son pion s'illumine, et une bulle
## sous la pastille dit qui il est (comme au survol du pion).
func on_chip_hovered(combatant: Combatant, rect: Rect2) -> void:
	on_chip_unhovered()
	var token := _tokens[combatant]
	token.highlighted = true
	var body := Texts.unit_body(
		combatant,
		Effects.effects_on(state, combatant),
		GridPathfinder.chebyshev(_player.position, token.cell),
		Knowledge.shows_exact_hp(state, combatant)
	)
	if combatant.side != _player.side and Stealth.is_hidden_from(state, combatant, _player):
		body = Texts.TOOLTIP_HIDDEN
	_action_tip.show_near(Texts.unit_title(combatant, combatant.side != _player.side), body, rect)


func on_chip_unhovered() -> void:
	for combatant: Combatant in _tokens:
		_tokens[combatant].highlighted = false
	_action_tip.hide_content()


## Vue tactique : nature des cases, zones de menace de tous les ennemis
## (pour le personnage commandé), nom et PV au-dessus de chaque pion.
func set_tactical(enabled: bool) -> void:
	_tactical = enabled and state != null
	_board.tactical = _tactical
	var threats: Array[Vector2i] = []
	if _tactical:
		threats.assign(OpportunityAttacks.threat_cells(state, _player).keys())
	_board.tactical_threats = threats
	for combatant: Combatant in _tokens:
		var visible_token := not combatant.is_dead and not Stealth.is_hidden_from(state, combatant, _player)
		_tokens[combatant].label_text = (
			HudTexts.tactical_label(combatant, Knowledge.shows_exact_hp(state, combatant))
			if _tactical and visible_token
			else ""
		)
		_tokens[combatant].label_below = _tokens[combatant].cell.y == 0
	if _tactical:
		_set_hint(Texts.TACTICAL_LEGEND)
	elif state != null:
		on_cell_hovered(_hovered_cell)


## Curseur de la souris : une main si le clic fait quelque chose, un sens
## interdit s'il serait refusé, la flèche ailleurs.
func _set_cursor(shape: Input.CursorShape) -> void:
	_cursor_shape = shape
	Input.set_default_cursor_shape(shape)


## Efface la bulle et les aperçus du survol précédent. `clear_hint` : la
## ligne d'aide revient au rappel des gestes (pendant son tour) ou se vide.
func clear_hover(clear_hint: bool = true) -> void:
	_set_cursor(Input.CURSOR_ARROW)
	_tooltip.hide_content()
	_tooltip.keep_clear = Rect2()
	_board.path_preview = []
	_board.path_warning = false
	_board.path_cost = 0
	_board.threat_preview = []
	_board.aim = []
	_board.cover_marks = []
	if clear_hint and not _hint_warning:
		_set_hint(_idle_hint())


## Survol d'un ennemi (ou de sa dernière position connue s'il est caché) :
## qui il est, puis la prévision de l'attaque avec l'arme choisie. Tout vient
## du moteur (AttackEstimate).
func _hover_enemy(enemy: Combatant, cell: Vector2i) -> void:
	var body := Texts.unit_body(
		enemy,
		Effects.effects_on(state, enemy),
		GridPathfinder.chebyshev(_player.position, cell),
		Knowledge.shows_exact_hp(state, enemy)
	)
	if Stealth.is_hidden_from(state, enemy, _player):
		body = Texts.TOOLTIP_HIDDEN
	var action := _action_for_cell(cell)
	var attack := action as AttackAction
	var reason := action.validate(state)
	_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	if not reason.is_empty():
		body += "\n" + HudTexts.refusal(reason)
	elif action is UnarmedStrikeAction:
		body += "\n" + _unarmed_estimate(action as UnarmedStrikeAction)
	elif attack.is_blind():
		body += "\n" + HudTexts.blind_attack_hint(attack.weapon)
	else:
		var estimate := AttackEstimate.of(state, _player, attack.target, attack.weapon, attack.off_hand)
		body += "\n" + Texts.attack_tooltip(attack.weapon, estimate, attack.off_hand)
		var plan := attack.hands_plan(state)
		if not plan.steps.is_empty():
			body += "\n" + Texts.colored(HudTexts.hands_plan_line(plan), Palette.MUTED)
		if GridPathfinder.chebyshev(_player.position, enemy.position) > 1:
			_board.aim = [_player.position, enemy.position]
		_board.cover_marks = estimate.cover_cells
		_tooltip.keep_clear = _cells_rect([_player.position, enemy.position])
	_show_unit_tooltip(enemy, body)


## Prévision d'Agripper ou de Pousser : chance que la cible rate sa
## sauvegarde (avec le jet qu'elle choisira), et ce qui l'attend. Tout vient
## du moteur (SavingThrows, Grappling.push_cell).
func _unarmed_estimate(strike: UnarmedStrikeAction) -> String:
	var target := strike.target
	var dc := UnarmedStrikeAction.dc(_player)
	var ability := SavingThrows.choice(state, target, dc)
	var text := HudTexts.unarmed_tooltip(
		_unarmed_mode,
		dc,
		ability,
		SavingThrows.bonus(target, ability),
		SavingThrows.fail_chance(state, target, dc),
		SavingThrows.auto_fails(target, ability),
		Grappling.push_cell(state, _player, target) != CombatState.NO_CELL
	)
	var plan := strike.hands_plan(state)
	if not plan.steps.is_empty():
		text += "\n" + Texts.colored(HudTexts.hands_plan_line(plan), Palette.MUTED)
	return text


## Survol d'un allié (ou du personnage commandé) : PV, effets, jets contre la
## mort ; s'il est mourant, la chance de le stabiliser.
func _hover_ally(ally: Combatant) -> void:
	var distance := GridPathfinder.chebyshev(_player.position, ally.position)
	var body := Texts.unit_body(ally, Effects.effects_on(state, ally), distance, true)
	if ally == _player:
		body += "\n" + Texts.colored(Texts.TOOLTIP_YOUR_TURN, Palette.MUTED)
	else:
		var action := _action_for_cell(ally.position)
		if action is HelpAction:
			var reason := action.validate(state)
			body += "\n" + (LogTexts.stabilize_hint(_player, ally) if reason.is_empty() else HudTexts.refusal(reason))
			_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	_show_unit_tooltip(ally, body)


func _show_unit_tooltip(combatant: Combatant, body: String) -> void:
	var items := GroundItems.items_at(state, combatant.position)
	if not items.is_empty() and not Stealth.is_hidden_from(state, combatant, _player):
		body += "\n" + Texts.colored(HudTexts.ground_line(items), Palette.MUTED)
	var fraction := _hp_fraction(combatant)
	_tooltip.show_content(
		Texts.unit_title(combatant, combatant.side != _player.side), body, fraction, TokenView.hp_color(fraction)
	)


## Survol d'une case sans combattant visible : le trajet et son coût sur le
## plateau ; une bulle seulement si la case a une règle (arbre, palissade,
## broussailles) ou si le trajet provoque une attaque d'opportunité.
func _hover_ground(cell: Vector2i) -> void:
	var info := CellInfo.of(state, cell, _player)
	var lines: PackedStringArray = []
	if info.has_rule():
		lines.append(HudTexts.terrain_rule(info.terrain))
	var items := GroundItems.items_at(state, cell)
	if not items.is_empty():
		lines.append(HudTexts.ground_line(items))
	var move := _action_for_cell(cell)
	var reason := move.validate(state)
	_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	if move is MoveAction and reason.is_empty():
		var path := Movement.find_path(state, _player, cell)
		var attackers := OpportunityAttacks.opportunity_attackers(state, _player, path)
		_board.path_preview = path
		_board.path_cost = Movement.path_cost(state, _player, path)
		_board.path_warning = not attackers.is_empty()
		var shown: Array[Vector2i] = [_player.position]
		shown.append_array(path)
		_tooltip.keep_clear = _cells_rect(shown)
		if not attackers.is_empty():
			lines.append(HudTexts.opportunity_warning(attackers))
			_board.threat_preview = _threat_cells_of(attackers)
		var dragged := Grappling.grappled_by(state, _player)
		if not dragged.is_empty():
			lines.append(HudTexts.drag_note(dragged))
	elif not info.blocks_movement:
		_set_hint(Texts.reason(reason))
	if not Stealth.hidden_enemies_of(state, _player).is_empty():
		var hints: PackedStringArray = []
		if not _hint_label.text.is_empty() and _hint_label.text != _idle_hint():
			hints.append(_hint_label.text)
		hints.append(Texts.BLIND_ATTACK_SHIFT_HINT)
		_set_hint("\n".join(hints))
	if not lines.is_empty():
		var title := (
			HudTexts.terrain_title(info.terrain)
			if info.has_rule()
			else (Texts.GROUND_LABEL if not items.is_empty() else "")
		)
		_tooltip.show_content(title, "\n".join(lines))


## Rectangle global qui englobe ces cases du plateau : ce que la bulle doit
## éviter de cacher.
func _cells_rect(cells: Array[Vector2i]) -> Rect2:
	var rect := Rect2(_board.to_global(Vector2(cells[0]) * BoardView.CELL_SIZE), Vector2.ONE * BoardView.CELL_SIZE)
	for cell in cells:
		rect = rect.merge(
			Rect2(_board.to_global(Vector2(cell) * BoardView.CELL_SIZE), Vector2.ONE * BoardView.CELL_SIZE)
		)
	return rect


## Cases menacées par ces ennemis : celles qu'on ne quitte pas sans risque.
func _threat_cells_of(attackers: Array[Combatant]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var threats := OpportunityAttacks.threat_cells(state, _player)
	for cell: Vector2i in threats:
		for attacker: Combatant in threats[cell]:
			if attackers.has(attacker):
				cells.append(cell)
				break
	return cells


## Remplissage de la barre de PV montrée pour ce combattant.
func _hp_fraction(combatant: Combatant) -> float:
	if Knowledge.shows_exact_hp(state, combatant):
		return clampf(float(combatant.hp) / combatant.definition.max_hp, 0.0, 1.0)
	return HealthStatus.bar_fraction(HealthStatus.of_combatant(combatant))
