## Affichage de la scène de combat : panneaux, pions et plateau rafraîchis
## après chaque changement (le menu de commandes se rafraîchit lui-même,
## voir ActionBar.refresh), pions qui partagent une case, colonne de droite
## (l'aide du moment, puis la narration), tiroir du journal, bouton
## Fin de tour qui pulse, taille du texte. Nœud enfant de la scène : il lit
## l'état partagé (CombatSession).
class_name CombatHud
extends Node

## Un refus reste affiché ce temps-là dans la colonne de droite, puis s'efface (voir
## `warning_seconds`).
const HINT_WARNING_SECONDS := 3.0
## Rounds pendant lesquels le rappel des gestes s'affiche dans la colonne de droite :
## le premier seulement, pour laisser ensuite la place à la narration.
const HINT_GESTURE_ROUNDS := 1

## Voir ActionBar (menu rafraîchi, aperçu d'un bouton).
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
	session.panel.refresh(session.state, session.player)
	session.initiative_bar.refresh(session.state, session.player)
	for combatant: Combatant in session.tokens:
		var token := session.tokens[combatant]
		token.conditions = Effects.effects_on(session.state, combatant)
		# Un type de monstre étudié : ses PV s'affichent en chiffres.
		token.exact_hp = Knowledge.shows_exact_hp(session.state, combatant)
	_spread_shared_tokens()

	var reachable: Dictionary[Vector2i, int] = {}
	if PlayerOptions.is_player_turn(session):
		reachable = Movement.reachable_cells(session.state)
	session.board.reachable = reachable
	var attackable := PlayerOptions.attackable_cells(session)
	session.board.attackable = attackable

	# Objets au sol, sur le plateau.
	var ground_map: Dictionary[Vector2i, Array] = {}
	for ground_item in session.state.ground:
		if not ground_map.has(ground_item.cell):
			ground_map[ground_item.cell] = []
		ground_map[ground_item.cell].append(ground_item.item)
	session.board.ground_items = ground_map

	action_bar.refresh()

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
	var nothing_left := PlayerOptions.has_nothing_left(session, attackable)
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
			if token.position.distance_to(center) < session.board.cell_size / 2.0:
				token.position = center
			continue
		var side := (
			-1.0 if session.state.combatants.find(combatant) < session.state.combatants.find(sharing[0]) else 1.0
		)
		token.position = center + Vector2(side * session.board.cell_size * 0.22, 0)


## Le bouton Journal, ou la touche J, ouvre et ferme le tiroir du journal.
func connect_log() -> void:
	session.log_button.text = Texts.LOG_BUTTON
	session.log_button.shortcut = KeyMap.shortcut(KEY_J)
	session.log_button.toggled.connect(func(open: bool) -> void: session.log_drawer.visible = open)


## Ligne de narration : la dernière ligne principale du journal, sous le
## plateau, quand aucune aide ne s'y affiche.
func narrate(text: String) -> void:
	session.narration_label.show_text(text)


## Ligne d'aide dans la colonne de droite : seulement ce qui sert sur le moment (un
## mode en cours, le tour adverse, un refus…). Elle prend la place de la
## narration, qui revient quand l'aide s'efface. `warning` : un refus, en
## rouge et précédé de « ▼ », qui s'efface de lui-même au bout de
## `warning_seconds`.
func set_hint(text: String, warning: bool = false) -> void:
	session.hint_label.show_text(Texts.warning(text) if warning and not text.is_empty() else text)
	session.narration_label.visible = text.is_empty()
	_hint_serial += 1
	session.hint_warning = warning
	if not warning:
		session.hint_label.remove_theme_color_override(&"default_color")
		return
	session.hint_label.add_theme_color_override(&"default_color", Palette.DANGER)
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
	# Aide et narration, dans la colonne de droite : elles passent à la ligne.
	session.hint_label.set_font_size(Settings.font_size(16, 17))
	session.narration_label.set_font_size(Settings.font_size(16, 17))


func set_pulse(enabled: bool) -> void:
	if session.pulse != null:
		session.pulse.kill()
		session.pulse = null
	session.end_turn_button.modulate = Color.WHITE
	if enabled:
		session.pulse = create_tween().set_loops()
		session.pulse.tween_property(session.end_turn_button, "modulate", Color(1.4, 1.25, 0.6), 0.5)
		session.pulse.tween_property(session.end_turn_button, "modulate", Color.WHITE, 0.5)
