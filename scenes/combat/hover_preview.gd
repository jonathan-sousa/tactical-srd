## Survol et prévisions de la scène de combat : bulle sur un ennemi (chances
## de toucher, dégâts), un allié ou le décor, chemin et zones de menace,
## curseur, fiche au clic droit, vue tactique (Alt). Nœud enfant de la
## scène : il lit l'état partagé (CombatSession) et écrit dans la ligne
## d'aide (CombatHud) ; il ne calcule aucune règle.
class_name HoverPreview
extends Node

## Clic droit pendant le choix d'une case préparée : pas de case
## (CombatState.NO_CELL). Le contrôleur le relaie.
signal ready_cell_picked(cell: Vector2i)

## Voir CombatHud (ligne d'aide).
@export var hud: CombatHud

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession

## Forme du curseur choisie au survol du plateau (lue par les tests).
var cursor_shape := Input.CURSOR_ARROW


func on_cell_hovered(cell: Vector2i) -> void:
	session.hovered_cell = cell
	# Hors de son tour, la ligne d'aide garde son message (« Tour de
	# l'adversaire… ») : seuls la bulle et les aperçus s'effacent.
	clear_hover(PlayerOptions.is_player_turn(session))
	if not PlayerOptions.is_player_turn(session) or cell == CombatState.NO_CELL or session.sheet.visible:
		return
	if ActionFlows.TARGETING_HINTS.has(session.mode):
		hud.set_hint(ActionFlows.TARGETING_HINTS[session.mode])
		return
	if session.mode == CombatSession.TargetingMode.AREA:
		_hover_area(cell)
		return
	if session.mode == CombatSession.TargetingMode.MAGIC:
		var spell := PlayerOptions.aimed_spell(session)
		hud.set_hint(HudTexts.magic_aim_hint(spell, session.magic_targets, PlayerOptions.aimed_darts(session)))
		if spell.has_attack_roll():
			_hover_spell_target(spell, session.state.combatant_at(cell))
		elif spell.is_healing():
			_hover_healing_target(spell, session.state.combatant_at(cell))
		elif spell.has_target_save():
			_hover_save_target(spell, session.state.combatant_at(cell))
		return
	var shown := PlayerOptions.enemy_token_at(session, cell)
	if shown != null:
		_hover_enemy(shown, cell)
		return
	var occupant := session.state.combatant_at(cell)
	if occupant != null and occupant.side == session.player.side:
		_hover_ally(occupant)
		return
	_hover_ground(cell)


## Clic droit : la fiche du combattant visible sur cette case (un ennemi
## caché n'en a pas : on ne sait pas qui il est ni s'il est là).
func on_cell_right_clicked(cell: Vector2i) -> void:
	if session.mode == CombatSession.TargetingMode.READY_CELL:
		ready_cell_picked.emit(CombatState.NO_CELL)
		return
	if not PlayerOptions.is_player_turn(session):
		return
	var combatant := session.state.combatant_at(cell)
	if combatant != null:
		open_sheet(combatant)


## Fiche d'un combattant (clic droit sur son pion ou sa pastille), pendant
## son tour.
func open_sheet(combatant: Combatant) -> void:
	if not PlayerOptions.is_player_turn(session) or Stealth.is_hidden_from(session.state, combatant, session.player):
		return
	var is_enemy := combatant.side != session.player.side
	session.tooltip.hide_content()
	session.action_tip.hide_content()
	session.sheet.open(
		session.state,
		combatant,
		is_enemy,
		Knowledge.shows_exact_hp(session.state, combatant),
		session.board_area.get_global_rect()
	)


## Survol d'une pastille d'initiative : son pion s'illumine, et une bulle
## sous la pastille dit qui il est (comme au survol du pion).
func on_chip_hovered(combatant: Combatant, rect: Rect2) -> void:
	on_chip_unhovered()
	var token := session.tokens[combatant]
	token.highlighted = true
	var body := (
		Texts
		. unit_body(
			combatant,
			Effects.effects_on(session.state, combatant),
			GridPathfinder.chebyshev(session.player.cell, token.cell),
		)
	)
	var hidden := (
		combatant.side != session.player.side and Stealth.is_hidden_from(session.state, combatant, session.player)
	)
	if hidden:
		body = Texts.TOOLTIP_HIDDEN
	session.action_tip.show_near(Texts.unit_title(combatant, combatant.side != session.player.side), body, rect)
	if not hidden:
		session.action_tip.show_summary(session.state, combatant, Knowledge.shows_exact_hp(session.state, combatant))


func on_chip_unhovered() -> void:
	for combatant: Combatant in session.tokens:
		session.tokens[combatant].highlighted = false
	session.action_tip.hide_content()


## Vue tactique : nature des cases, zones de menace de tous les ennemis
## (pour le personnage commandé), nom et PV au-dessus de chaque pion.
func set_tactical(enabled: bool) -> void:
	session.tactical = enabled and session.state != null
	session.board.tactical = session.tactical
	var threats: Array[Vector2i] = []
	if session.tactical:
		threats.assign(OpportunityAttacks.threat_cells(session.state, session.player).keys())
	session.board.tactical_threats = threats
	for combatant: Combatant in session.tokens:
		var visible_token := not combatant.dead and not Stealth.is_hidden_from(session.state, combatant, session.player)
		session.tokens[combatant].label_text = (
			HudTexts.tactical_label(combatant, Knowledge.shows_exact_hp(session.state, combatant))
			if session.tactical and visible_token
			else ""
		)
		session.tokens[combatant].label_below = session.tokens[combatant].cell.y == 0
	if session.tactical:
		hud.set_hint(Texts.TACTICAL_LEGEND)
	elif session.state != null:
		on_cell_hovered(session.hovered_cell)


## Curseur de la souris : une main si le clic fait quelque chose, un sens
## interdit s'il serait refusé, la flèche ailleurs.
func _set_cursor(shape: Input.CursorShape) -> void:
	cursor_shape = shape
	Input.set_default_cursor_shape(shape)


## Efface la bulle et les aperçus du survol précédent. `clear_hint` : la
## ligne d'aide revient au rappel des gestes (pendant son tour) ou se vide.
func clear_hover(clear_hint: bool = true) -> void:
	_set_cursor(Input.CURSOR_ARROW)
	session.tooltip.hide_content()
	session.tooltip.keep_clear = Rect2()
	session.board.path_preview = []
	session.board.path_warning = false
	session.board.path_cost = 0
	session.board.threat_preview = []
	session.board.aim = []
	session.board.cover_marks = []
	if clear_hint and not session.hint_warning:
		hud.set_hint(hud.idle_hint())


## Survol d'un ennemi (ou de sa dernière position connue s'il est caché) :
## qui il est, puis la prévision de l'attaque avec l'arme choisie. Tout vient
## du moteur (AttackEstimate).
func _hover_enemy(enemy: Combatant, cell: Vector2i) -> void:
	var body := Texts.unit_body(
		enemy, Effects.effects_on(session.state, enemy), GridPathfinder.chebyshev(session.player.cell, cell)
	)
	var hidden := Stealth.is_hidden_from(session.state, enemy, session.player)
	if hidden:
		body = Texts.TOOLTIP_HIDDEN
	var action := PlayerOptions.action_for_cell(session, cell)
	var attack := action as AttackAction
	var reason := action.validate(session.state)
	_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	if not reason.is_empty():
		body += "\n" + HudTexts.refusal(reason)
	elif action is UnarmedStrikeAction:
		body += "\n" + _unarmed_estimate(action as UnarmedStrikeAction)
	elif attack.is_blind():
		body += "\n" + HudTexts.blind_attack_hint(attack.weapon)
	else:
		var estimate := AttackEstimate.of(session.state, session.player, attack.target, attack.weapon, attack.off_hand)
		body += "\n" + Texts.attack_tooltip(attack.weapon, estimate, attack.off_hand, attack.uses_nick())
		var plan := attack.hands_plan(session.state)
		if not plan.steps.is_empty():
			body += "\n" + Texts.colored(HudTexts.hands_plan_line(plan), Palette.MUTED)
		if GridPathfinder.chebyshev(session.player.cell, enemy.cell) > 1:
			session.board.aim = [session.player.cell, enemy.cell]
		session.board.cover_marks = estimate.cover_cells
		session.tooltip.keep_clear = _cells_rect([session.player.cell, enemy.cell])
	_show_unit_tooltip(enemy, body, not hidden)


## Visée d'un sort à jet d'attaque : sur une cible possible, la prévision de
## l'attaque, comme pour une arme (AttackEstimate avec SpellDef.as_weapon).
func _hover_spell_target(spell: SpellDef, target: Combatant) -> void:
	if target == null or not CastSpellAction.validate_target(session.state, session.player, spell, target).is_empty():
		_set_cursor(Input.CURSOR_FORBIDDEN)
		return
	_set_cursor(Input.CURSOR_POINTING_HAND)
	var weapon := spell.as_weapon()
	var estimate := AttackEstimate.of(session.state, session.player, target, weapon)
	var body := Texts.unit_body(
		target, Effects.effects_on(session.state, target), GridPathfinder.chebyshev(session.player.cell, target.cell)
	)
	body += "\n" + Texts.attack_tooltip(weapon, estimate, false)
	if GridPathfinder.chebyshev(session.player.cell, target.cell) > 1:
		session.board.aim = [session.player.cell, target.cell]
	session.board.cover_marks = estimate.cover_cells
	session.tooltip.keep_clear = _cells_rect([session.player.cell, target.cell])
	_show_unit_tooltip(target, body, true)


## Visée d'un sort à sauvegarde (Flamme sacrée) : la bulle de la créature
## dit sa chance de rater et les dégâts (SaveSpells).
func _hover_save_target(spell: SpellDef, target: Combatant) -> void:
	if target == null or not CastSpellAction.validate_target(session.state, session.player, spell, target).is_empty():
		_set_cursor(Input.CURSOR_FORBIDDEN)
		return
	_set_cursor(Input.CURSOR_POINTING_HAND)
	var body := Texts.unit_body(
		target, Effects.effects_on(session.state, target), GridPathfinder.chebyshev(session.player.cell, target.cell)
	)
	body += "\n" + HudTexts.save_spell_preview(session.state, session.player, spell, target)
	if GridPathfinder.chebyshev(session.player.cell, target.cell) > 1:
		session.board.aim = [session.player.cell, target.cell]
	session.tooltip.keep_clear = _cells_rect([session.player.cell, target.cell])
	_show_unit_tooltip(target, body, true)


## Visée d'un sort de soins : la bulle de la créature dit ce qu'elle
## regagnerait (HealingSpells).
func _hover_healing_target(spell: SpellDef, target: Combatant) -> void:
	if target == null or not CastSpellAction.validate_target(session.state, session.player, spell, target).is_empty():
		_set_cursor(Input.CURSOR_FORBIDDEN)
		return
	_set_cursor(Input.CURSOR_POINTING_HAND)
	var body := Texts.unit_body(
		target, Effects.effects_on(session.state, target), GridPathfinder.chebyshev(session.player.cell, target.cell)
	)
	body += "\n" + HudTexts.healing_preview(session.player, spell)
	session.tooltip.keep_clear = _cells_rect([session.player.cell, target.cell])
	_show_unit_tooltip(target, body, true)


## Visée d'un sort de zone : la case survolée donne la direction ; la zone
## s'allume, et la bulle dit qui elle prend, avec la chance de chacun de
## rater sa sauvegarde et ses dégâts moyens (AreaSpells).
func _hover_area(cell: Vector2i) -> void:
	var spell := session.magic_spell
	if spell.has_area_effect():
		_hover_sphere(cell)
		return
	hud.set_hint(Texts.AREA_AIM_HINT % spell.display_name)
	var direction := Area.direction_toward(session.player.cell, cell)
	if direction == Vector2i.ZERO:
		session.board.area_cells = []
		_set_cursor(Input.CURSOR_ARROW)
		return
	_set_cursor(Input.CURSOR_POINTING_HAND)
	var cells := AreaSpells.cells(session.state, session.player, spell, direction)
	session.board.area_cells = cells
	# Un ennemi caché est pris aussi, mais la bulle ne le trahit pas.
	var caught: Array[Combatant] = []
	for target in AreaSpells.targets(session.state, session.player, spell, direction):
		if not Stealth.is_hidden_from(session.state, target, session.player):
			caught.append(target)
	var spared: Array[Combatant] = []
	if session.metamagic == MetamagicFeature.CAREFUL_SPELL:
		spared = Metamagic.careful_targets(session.state, session.player, spell, direction)
	var body := HudTexts.area_aim_lines(session.state, session.player, spell, caught, spared)
	var keep: Array[Vector2i] = [session.player.cell]
	keep.append_array(cells)
	session.tooltip.keep_clear = _cells_rect(keep)
	session.tooltip.show_content(spell.display_name, body)


## Visée de Sommeil : le coin le plus proche du pointeur centre la sphère ;
## ses cases s'allument, et la bulle dit qui elle prend (ou pourquoi ce
## centre est refusé).
func _hover_sphere(cell: Vector2i) -> void:
	var spell := session.magic_spell
	hud.set_hint(Texts.SPHERE_AIM_HINT % spell.display_name)
	if cell == session.player.cell:
		session.board.area_cells = []
		_set_cursor(Input.CURSOR_ARROW)
		return
	var point := session.board.corner_toward(cell)
	var cells := SleepSpell.cells(session.state, spell, point)
	session.board.area_cells = cells
	var reason := SleepSpell.validate_point(session.state, session.player, spell, point)
	_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	var caught: Array[Combatant] = []
	for target in SleepSpell.targets(session.state, session.player, spell, point):
		if not Stealth.is_hidden_from(session.state, target, session.player):
			caught.append(target)
	var body := HudTexts.sleep_aim_lines(session.state, session.player, spell, caught)
	if not reason.is_empty():
		body = HudTexts.refusal(reason)
	var keep: Array[Vector2i] = [session.player.cell]
	keep.append_array(cells)
	session.tooltip.keep_clear = _cells_rect(keep)
	session.tooltip.show_content(spell.display_name, body)


## Prévision d'Agripper ou de Pousser : chance que la cible rate sa
## sauvegarde (avec le jet qu'elle choisira), et ce qui l'attend. Tout vient
## du moteur (SavingThrows, Grappling.push_cell).
func _unarmed_estimate(strike: UnarmedStrikeAction) -> String:
	var target := strike.target
	var dc := UnarmedStrikeAction.dc(session.player)
	var ability := SavingThrows.choice(session.state, target, dc)
	var text := HudTexts.unarmed_tooltip(
		session.unarmed_mode,
		dc,
		ability,
		SavingThrows.bonus(target, ability),
		SavingThrows.fail_chance(session.state, target, dc),
		SavingThrows.auto_fails(target, ability),
		Grappling.push_cell(session.state, session.player, target) != CombatState.NO_CELL
	)
	var plan := strike.hands_plan(session.state)
	if not plan.steps.is_empty():
		text += "\n" + Texts.colored(HudTexts.hands_plan_line(plan), Palette.MUTED)
	return text


## Survol d'un allié (ou du personnage commandé) : PV, effets, jets contre la
## mort ; s'il est mourant, la chance de le stabiliser.
func _hover_ally(ally: Combatant) -> void:
	var distance := GridPathfinder.chebyshev(session.player.cell, ally.cell)
	var body := Texts.unit_body(ally, Effects.effects_on(session.state, ally), distance)
	if ally == session.player:
		body += "\n" + Texts.colored(Texts.TOOLTIP_YOUR_TURN, Palette.MUTED)
	else:
		var action := PlayerOptions.action_for_cell(session, ally.cell)
		if action is HelpAction:
			var reason := action.validate(session.state)
			body += (
				"\n"
				+ (
					HudTexts.stabilize_hint(session.state, session.player, ally)
					if reason.is_empty()
					else HudTexts.refusal(reason)
				)
			)
			_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	_show_unit_tooltip(ally, body, true)


## Bulle d'un combattant : son nom, son cartouche (CA, PV, effets) s'il est
## visible (`seen`), puis `body`.
func _show_unit_tooltip(combatant: Combatant, body: String, seen: bool) -> void:
	var items := GroundItems.items_at(session.state, combatant.cell)
	if not items.is_empty() and not Stealth.is_hidden_from(session.state, combatant, session.player):
		body += "\n" + Texts.colored(HudTexts.ground_line(items), Palette.MUTED)
	session.tooltip.show_content(Texts.unit_title(combatant, combatant.side != session.player.side), body)
	if seen:
		session.tooltip.show_summary(session.state, combatant, Knowledge.shows_exact_hp(session.state, combatant))


## Survol d'une case sans combattant visible : le trajet et son coût sur le
## plateau ; une bulle seulement si la case a une règle (arbre, palissade,
## broussailles) ou si le trajet provoque une attaque d'opportunité.
func _hover_ground(cell: Vector2i) -> void:
	var info := CellInfo.of(session.state, cell, session.player)
	var lines: PackedStringArray = []
	if info.has_rule():
		lines.append(HudTexts.terrain_rule(info.terrain))
	var items := GroundItems.items_at(session.state, cell)
	if not items.is_empty():
		lines.append(HudTexts.ground_line(items))
	var move := PlayerOptions.action_for_cell(session, cell)
	var reason := move.validate(session.state)
	_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	if move is MoveAction and reason.is_empty():
		var path := Movement.find_path(session.state, session.player, cell)
		var attackers := OpportunityAttacks.opportunity_attackers(session.state, session.player, path)
		session.board.path_preview = path
		session.board.path_cost = Movement.path_cost(session.state, session.player, path)
		session.board.path_warning = not attackers.is_empty()
		var shown: Array[Vector2i] = [session.player.cell]
		shown.append_array(path)
		session.tooltip.keep_clear = _cells_rect(shown)
		if not attackers.is_empty():
			lines.append(HudTexts.opportunity_warning(attackers))
			session.board.threat_preview = _threat_cells_of(attackers)
		var dragged := Grappling.grappled_by(session.state, session.player)
		if not dragged.is_empty():
			lines.append(HudTexts.drag_note(dragged))
	elif not info.blocks_movement:
		hud.set_hint(Texts.reason(reason))
	if not Stealth.hidden_enemies_of(session.state, session.player).is_empty():
		var hints: PackedStringArray = []
		var shown := session.hint_label.get_parsed_text()
		if not shown.is_empty() and shown != hud.idle_hint():
			hints.append(shown)
		hints.append(Texts.BLIND_ATTACK_SHIFT_HINT)
		hud.set_hint("\n".join(hints))
	if not lines.is_empty():
		var title := (
			HudTexts.terrain_title(info.terrain)
			if info.has_rule()
			else (Texts.GROUND_LABEL if not items.is_empty() else "")
		)
		session.tooltip.show_content(title, "\n".join(lines))


## Rectangle global qui englobe ces cases du plateau : ce que la bulle doit
## éviter de cacher.
func _cells_rect(cells: Array[Vector2i]) -> Rect2:
	var rect := Rect2(
		session.board.to_global(Vector2(cells[0]) * session.board.cell_size), Vector2.ONE * session.board.cell_size
	)
	for cell in cells:
		rect = rect.merge(
			Rect2(
				session.board.to_global(Vector2(cell) * session.board.cell_size), Vector2.ONE * session.board.cell_size
			)
		)
	return rect


## Cases menacées par ces ennemis : celles qu'on ne quitte pas sans risque.
func _threat_cells_of(attackers: Array[Combatant]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var threats := OpportunityAttacks.threat_cells(session.state, session.player)
	for cell: Vector2i in threats:
		for attacker: Combatant in threats[cell]:
			if attackers.has(attacker):
				cells.append(cell)
				break
	return cells
