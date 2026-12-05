## Affichage de la scène de combat : panneaux et pions rafraîchis après
## chaque changement, pions qui partagent une case, ligne d'aide sous le
## plateau, bouton Fin de tour qui pulse, taille du texte. Nœud enfant de
## la scène : il lit l'état partagé (CombatSession).
class_name CombatHud
extends Node

## Un refus reste affiché ce temps-là sous le plateau, puis s'efface (voir
## `warning_seconds`).
const HINT_WARNING_SECONDS := 3.0
## Rounds pendant lesquels le rappel des gestes s'affiche sous le plateau.
const HINT_GESTURE_ROUNDS := 2

## Voir ActionBar (barre reconstruite, aperçu d'un bouton).
@export var action_bar: ActionBar
## Voir HoverPreview (bulle et vue tactique qui suivent l'état).
@export var hover_preview: HoverPreview

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession
## Durée d'affichage d'un refus ; un test la raccourcit.
var warning_seconds := HINT_WARNING_SECONDS

## Numéro du dernier message de la ligne d'aide : un refus ne s'efface que
## s'il est encore affiché.
var _hint_serial := 0


func refresh() -> void:
	# Une arme ramassée rejoint le volet Attaque : on reconstruit la barre.
	if session.weapon_buttons.size() != PlayerOptions.attack_weapons(session).size():
		action_bar.build_command_bar()
	session.panel.refresh(session.state, session.player)
	session.initiative_bar.refresh(session.state, session.player)
	for combatant: Combatant in session.tokens:
		session.tokens[combatant].conditions = Effects.effects_on(session.state, combatant)
	_spread_shared_tokens()

	var player_turn := PlayerOptions.is_player_turn(session)
	var reachable: Dictionary[Vector2i, int] = {}
	if player_turn:
		reachable = Movement.reachable_cells(session.state)
	session.board.reachable = reachable
	var attackable: Array[Vector2i] = []
	if player_turn:
		for enemy in session.state.living_enemies_of(session.player):
			var cell := session.tokens[enemy].cell
			var action := PlayerOptions.action_for_cell(session, cell)
			if (action is AttackAction or action is UnarmedStrikeAction) and action.validate(session.state).is_empty():
				attackable.append(cell)
	session.board.attackable = attackable

	# Barre d'actions : grisée si l'action est impossible, avec la raison.
	for id: StringName in session.action_buttons:
		var button := session.action_buttons[id]
		var action: Action = session.action_factories[id].call()
		var reason := action.validate(session.state)
		button.disabled = not player_turn or not reason.is_empty()

	# Objets au sol, sur le plateau.
	var ground_map: Dictionary[Vector2i, Array] = {}
	for ground_item in session.state.ground:
		if not ground_map.has(ground_item.cell):
			ground_map[ground_item.cell] = []
		ground_map[ground_item.cell].append(ground_item.item)
	session.board.ground_items = ground_map

	# Armes : plus de javelots, on revient à l'arme de corps à corps.
	if session.weapon == null or not AttackAction.is_weapon_available(session.state, session.player, session.weapon):
		session.weapon = session.player.melee_weapon()
		if session.weapon == null:
			for weapon in session.player.weapons():
				if AttackAction.is_weapon_available(session.state, session.player, weapon):
					session.weapon = weapon
					break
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
	for id in ActionBar.SITUATIONAL_ACTIONS:
		session.action_buttons[id].visible = SituationalActions.applies(session.state, session.player, id)
	session.command_bar.fit()

	# Bouton « Fin de tour » grisé hors du tour du joueur, avec la raison.
	var end_turn_reason := EndTurnAction.new(session.player).validate(session.state)
	session.end_turn_button.disabled = session.busy or not end_turn_reason.is_empty()
	session.end_turn_button.tooltip_text = Texts.reason(end_turn_reason) if not end_turn_reason.is_empty() else ""

	# La bulle et les aperçus suivent le nouvel état.
	hover_preview.on_cell_hovered(session.hovered_cell)
	if not session.hovered_action.is_empty() and is_instance_valid(session.hovered_action_button):
		action_bar.show_action_preview()
	if session.tactical:
		hover_preview.set_tactical(true)

	# Plus rien à faire : le bouton pulse pour inviter à finir le tour.
	var nothing_left := (
		player_turn and session.state.action_used and session.state.movement_left == 0 and attackable.is_empty()
	)
	set_pulse(nothing_left)
	if nothing_left:
		set_hint(Texts.NOTHING_LEFT)


## Deux combattants sur la même case (l'un arrêté dans la case de l'autre) :
## leurs pions sont décalés de part et d'autre du centre.
func _spread_shared_tokens() -> void:
	for combatant: Combatant in session.tokens:
		var token := session.tokens[combatant]
		if combatant.dead or token.cell != combatant.cell:
			continue
		var center := session.board.cell_center(token.cell)
		var sharing := Movement.sharing_cell(session.state, combatant)
		if sharing.is_empty():
			if token.position.distance_to(center) < BoardView.CELL_SIZE / 2.0:
				token.position = center
			continue
		var side := (
			-1.0 if session.state.combatants.find(combatant) < session.state.combatants.find(sharing[0]) else 1.0
		)
		token.position = center + Vector2(side * BoardView.CELL_SIZE * 0.22, 0)


## Ligne d'aide sous le plateau : seulement ce qui sert sur le moment (un
## mode en cours, le tour adverse, un refus…). `warning` : un refus, en
## rouge, qui s'efface de lui-même au bout de `warning_seconds`.
func set_hint(text: String, warning: bool = false) -> void:
	session.hint_label.text = text
	_hint_serial += 1
	session.hint_warning = warning
	if not warning:
		session.hint_label.remove_theme_color_override(&"font_color")
		return
	session.hint_label.add_theme_color_override(&"font_color", Palette.DANGER)
	var serial := _hint_serial
	# Note Godot : create_timer(durée, false) : le minuteur s'arrête pendant
	# la pause.
	await get_tree().create_timer(warning_seconds, false).timeout
	if serial == _hint_serial and is_inside_tree():
		set_hint(idle_hint())


## Aide au repos, pendant son tour : après le combat, stabiliser ; pendant
## les HINT_GESTURE_ROUNDS premiers rounds, le rappel des gestes (ensuite,
## il est dans le menu Pause, page « Commandes ») ; sinon rien.
func idle_hint() -> String:
	if session.state == null or not PlayerOptions.is_player_turn(session):
		return ""
	if session.state.aftermath:
		return Texts.AFTERMATH_HINT
	return Texts.TACTICAL_HINT if session.state.round <= HINT_GESTURE_ROUNDS else ""


func apply_text_size() -> void:
	# Deux lignes au plus, dans une hauteur fixe : la mise en page ne bouge
	# pas quand un message est plus long.
	session.hint_label.add_theme_font_size_override(&"font_size", Settings.font_size(16, 17))


func set_pulse(enabled: bool) -> void:
	if session.pulse != null:
		session.pulse.kill()
		session.pulse = null
	session.end_turn_button.modulate = Color.WHITE
	if enabled:
		session.pulse = create_tween().set_loops()
		session.pulse.tween_property(session.end_turn_button, "modulate", Color(1.4, 1.25, 0.6), 0.5)
		session.pulse.tween_property(session.end_turn_button, "modulate", Color.WHITE, 0.5)
