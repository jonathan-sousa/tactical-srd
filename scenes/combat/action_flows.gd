## Parcours des actions du joueur : bouton pressé, clic sur le plateau, et
## les actions en plusieurs temps (Magie et ses fléchettes, Aider, Étudier,
## Influencer, Interagir, Préparer). Nœud enfant de la scène : il lit
## l'état partagé (CombatSession) et fait jouer les actions par le
## contrôleur ; c'est le moteur (rules/) qui les valide.
class_name ActionFlows
extends Node

## Émis quand le joueur choisit la case d'un déplacement préparé
## (BoardView.NO_CELL : il reste où il est).
signal ready_cell_picked(cell: Vector2i)

## Préparer : la réponse « Se déplacer… » regroupe ces trois-là.
const READY_MOVE_GROUP := &"ready_move_group"
const READY_MOVES: Array[StringName] = [ReadyAction.MOVE, StandardAction.DASH, StandardAction.DISENGAGE]

# Note Godot : une variable @export d'un type de nœud se règle dans la scène
# (combat.tscn) : Godot y garde le chemin du nœud et donne la référence avant
# `_ready`. Les composants se connaissent ainsi par leur type.
## Le contrôleur, qui joue les actions.
@export var controller: CombatController
## Voir CombatHud (ligne d'aide, rafraîchissement).
@export var hud: CombatHud
## Voir DecisionPrompt (questions à choix).
@export var decision_prompt: DecisionPrompt
## Voir HoverPreview (survol effacé pendant une question).
@export var hover_preview: HoverPreview
## Voir ActionBar (aperçu d'un bouton effacé pendant une question).
@export var action_bar: ActionBar

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession

var state: CombatState:
	get:
		return session.state
	set(value):
		session.state = value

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
var _help_armed: bool:
	get:
		return session.help_armed
	set(value):
		session.help_armed = value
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
var _study_armed: bool:
	get:
		return session.study_armed
	set(value):
		session.study_armed = value
var _tokens: Dictionary[Combatant, TokenView]:
	get:
		return session.tokens
	set(value):
		session.tokens = value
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


func on_action_pressed(id: StringName) -> void:
	if not PlayerOptions.is_player_turn(session):
		return
	if id == InteractAction.ID or id == InteractAction.PICK_UP_ID:
		var possible := (
			PlayerOptions.interactions(session) if id == InteractAction.ID else PlayerOptions.pick_ups(session)
		)
		if possible.size() == 1:
			controller.perform(possible[0])
		elif possible.size() > 1:
			var options: PackedStringArray = []
			for action in possible:
				options.append(PromptTexts.hand_step_option(action.step))
			var picked := await decision_prompt.ask_choice(Texts.INTERACT_PROMPT, options, true)
			if picked >= 0:
				controller.perform(possible[picked])
		else:
			hud.set_hint(Texts.reason(PlayerOptions.action_from_factory(session, id).validate(state)), true)
		return
	if id == ReadyAction.ID:
		if PlayerOptions.action_from_factory(session, id).validate(state).is_empty():
			await _choose_ready()
		else:
			hud.set_hint(Texts.reason(PlayerOptions.action_from_factory(session, id).validate(state)), true)
		return
	if id == MagicAction.ID:
		await _choose_magic()
		return
	if id == InfluenceAction.ID:
		# Un seul ennemi prêt à céder : on lui parle. Sinon, on le désigne.
		var urged := PlayerOptions.influence_targets(session)
		if urged.size() == 1:
			await _influence(urged[0])
		else:
			_influence_armed = not urged.is_empty()
			hud.set_hint(
				(
					Texts.INFLUENCE_ARMED_HINT
					if _influence_armed
					else Texts.reason(PlayerOptions.influence_for_button(session).validate(state))
				),
				not _influence_armed
			)
		return
	if id == StudyAction.ID:
		# Un seul ennemi à étudier : on l'étudie. Sinon, on le désigne.
		var studies := PlayerOptions.study_targets(session)
		if studies.size() == 1:
			controller.perform(studies[0])
		else:
			_study_armed = not studies.is_empty()
			hud.set_hint(
				(
					Texts.STUDY_ARMED_HINT
					if _study_armed
					else Texts.reason(PlayerOptions.study_for_button(session).validate(state))
				),
				not _study_armed
			)
		return
	if id == HelpAction.ID:
		# Une seule créature à aider : on l'aide. Sinon, on la désigne.
		var targets := PlayerOptions.help_targets(session)
		if targets.size() == 1:
			await _help(targets[0].target)
		else:
			_help_armed = not targets.is_empty()
			hud.set_hint(
				(
					Texts.HELP_ARMED_HINT
					if _help_armed
					else Texts.reason(PlayerOptions.help_for_button(session).validate(state))
				),
				not _help_armed
			)
		return
	controller.perform(PlayerOptions.action_from_factory(session, id))


## Magie : les charges se choisissent dans la barre, puis on clique une
## cible par fléchette.
func _choose_magic() -> void:
	var item := MagicAction.magic_item_of(_player)
	var probe := PlayerOptions.magic_for_button(session)
	var reason := probe.validate(state)
	if not reason.is_empty() and reason != Action.INVALID_CHOICE:
		hud.set_hint(Texts.reason(reason), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for charges in range(1, mini(MagicAction.MAX_CHARGES, _player.quantity_of(item.id)) + 1):
		labels.append(LogTexts.magic_charges_option(charges, MagicAction.darts_for(charges)))
	var was_busy := _busy
	_busy = true
	hover_preview.clear_hover()
	action_bar.clear_action_preview()
	hud.refresh()
	hud.set_hint(LogTexts.magic_prompt(_player.quantity_of(item.id)))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	_busy = was_busy
	hud.refresh()
	if picked < 0:
		hud.set_hint("")
		return
	_magic_charges = picked + 1
	_magic_targets.clear()
	hud.set_hint(LogTexts.magic_aim_hint(_magic_targets, MagicAction.darts_for(_magic_charges)))
	_board.ring_cells = PlayerOptions.token_cells(session, _magic_candidates())


## Créatures que les fléchettes peuvent viser maintenant.
func _magic_candidates() -> Array[Combatant]:
	var found: Array[Combatant] = []
	for combatant in state.combatants:
		if combatant != _player and MagicAction.can_target(state, _player, combatant).is_empty():
			found.append(combatant)
	return found


## Une fléchette de plus sur la créature de cette case ; toutes visées, le
## sort part. Un clic sans cible possible annule.
func _aim_dart(cell: Vector2i) -> void:
	var target := state.combatant_at(cell)
	if target == null or target == _player or not MagicAction.can_target(state, _player, target).is_empty():
		_magic_charges = 0
		_magic_targets.clear()
		_board.ring_cells = []
		hud.set_hint("")
		return
	_magic_targets.append(target)
	var darts := MagicAction.darts_for(_magic_charges)
	if _magic_targets.size() < darts:
		hud.set_hint(LogTexts.magic_aim_hint(_magic_targets, darts))
		return
	var cast := MagicAction.new(_player, MagicAction.magic_item_of(_player), _magic_charges, _magic_targets.duplicate())
	_magic_charges = 0
	_magic_targets.clear()
	_board.ring_cells = []
	hud.set_hint("")
	controller.perform(cast)


## Influence `target` : la façon (Intimider ou Persuader) se choisit dans la
## barre de commandes.
func _influence(target: Combatant) -> void:
	var options := PlayerOptions.influences(session, target)
	if options.is_empty():
		hud.set_hint(
			Texts.reason(InfluenceAction.new(_player, target, InfluenceAction.SKILLS[0]).validate(state)), true
		)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for option in options:
		labels.append(
			(
				"%s (%s)"
				% [Texts.INFLUENCE_OPTIONS[option.skill], LogTexts.signed(_player.definition.skill_bonus(option.skill))]
			)
		)
	var was_busy := _busy
	_busy = true
	hover_preview.clear_hover()
	action_bar.clear_action_preview()
	hud.refresh()
	hud.set_hint(LogTexts.influence_prompt(target))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	hud.set_hint("")
	_busy = was_busy
	hud.refresh()
	if picked >= 0:
		controller.perform(options[picked])


## Aide `target` : un ennemi ou un mourant directement, un allié debout
## après le choix de la compétence, dans la barre de commandes.
func _help(target: Combatant) -> void:
	var direct := HelpAction.new(_player, target)
	if direct.validate(state).is_empty():
		controller.perform(direct)
		return
	var assists := PlayerOptions.assists(session, target)
	if assists.is_empty():
		hud.set_hint(Texts.reason(direct.validate(state)), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for assist in assists:
		labels.append(Texts.SKILL_NAMES[assist.skill])
	var was_busy := _busy
	_busy = true
	hover_preview.clear_hover()
	action_bar.clear_action_preview()
	hud.refresh()
	hud.set_hint(LogTexts.assist_prompt(target))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	hud.set_hint("")
	_busy = was_busy
	hud.refresh()
	if picked >= 0:
		controller.perform(assists[picked])


## Option « Assommer » du volet Attaque : une intention, enregistrée comme
## un choix. Bascule l'intention du personnage (action gratuite).
func on_knock_out_pressed() -> void:
	if PlayerOptions.is_player_turn(session):
		controller.perform(SetLethalAction.new(_player, not _player.lethal))


func on_end_turn_pressed() -> void:
	_help_armed = false
	_magic_charges = 0
	_study_armed = false
	_influence_armed = false
	if PlayerOptions.is_player_turn(session):
		controller.perform(EndTurnAction.new(_player))


func on_cell_clicked(cell: Vector2i) -> void:
	if _picking_ready_cell:
		ready_cell_picked.emit(cell)
		return
	if not PlayerOptions.is_player_turn(session):
		return
	if _magic_charges > 0:
		_aim_dart(cell)
		return
	if _influence_armed:
		_influence_armed = false
		var urged := PlayerOptions.enemy_token_at(session, cell)
		if urged != null:
			await _influence(urged)
		else:
			hud.set_hint("")
		return
	if _study_armed:
		_study_armed = false
		var studied := PlayerOptions.enemy_token_at(session, cell)
		if studied != null:
			controller.perform(StudyAction.new(_player, studied))
		else:
			hud.set_hint("")
		return
	if _help_armed:
		_help_armed = false
		var occupant := state.combatant_at(cell)
		if occupant != null and not Stealth.is_hidden_from(state, occupant, _player):
			await _help(occupant)
		else:
			hud.set_hint("")
		return
	var action := PlayerOptions.action_for_cell(session, cell)
	if action != null:
		controller.perform(action)


## Préparer, en deux étapes dans la barre de commandes (le plateau reste
## visible) : la réponse (l'attaque avec l'arme choisie, se déplacer, une
## action), puis le déclencheur. Échap : l'étape d'avant, ou renoncer.
func _choose_ready() -> void:
	var weapon := _weapon if _weapon != null else WeaponDef.unarmed_strike()
	var mode := _unarmed_mode if weapon.is_unarmed() else &""
	var responses: Array[StringName] = [ReadyAction.ATTACK]
	var labels: PackedStringArray = [PromptTexts.ready_attack_option(weapon, mode)]
	var attack_icon := mode if weapon.is_unarmed() else weapon.id
	var icons: Array[Texture2D] = [Icons.of(attack_icon) if Icons.has_icon(attack_icon) else null]
	# Les trois déplacements : une seule réponse, précisée ensuite.
	responses.append(READY_MOVE_GROUP)
	labels.append(Texts.READY_MOVE_GROUP)
	icons.append(Icons.of(ReadyAction.MOVE))
	var wand := MagicAction.magic_item_of(_player)
	for id: StringName in Texts.READY_RESPONSE_NAMES:
		if id == EscapeGrappleAction.ID and not Grappling.is_grappled(state, _player):
			continue
		if id in READY_MOVES:
			continue
		if id == MagicAction.ID and (wand == null or _player.quantity_of(wand.id) <= 0):
			continue
		responses.append(id)
		labels.append(Texts.READY_RESPONSE_NAMES[id])
		icons.append(Icons.of(id) if Icons.has_icon(id) else null)
	var triggers: PackedStringArray = []
	for trigger: StringName in ReadyAction.TRIGGERS:
		triggers.append(PromptTexts.ready_trigger_option(trigger, weapon))
	# Pendant la question, le plateau ne répond plus aux clics.
	var was_busy := _busy
	_busy = true
	hover_preview.clear_hover()
	action_bar.clear_action_preview()
	hud.refresh()
	var picked := -1
	var when := -1
	var response: StringName = &""
	var charges := 0
	var no_icons: Array[Texture2D] = []
	while true:
		hud.set_hint(Texts.READY_RESPONSE_PROMPT)
		picked = await _command_bar.choose(labels, icons, Texts.CHOICE_CANCEL)
		if picked < 0:
			break
		response = responses[picked]
		var chosen_label := labels[picked]
		charges = 0
		if response == READY_MOVE_GROUP:
			# Se déplacer, Foncer ou Se désengager.
			var move_labels: PackedStringArray = []
			var move_icons: Array[Texture2D] = []
			for id in READY_MOVES:
				move_labels.append(Texts.READY_RESPONSE_NAMES[id])
				move_icons.append(Icons.of(id) if Icons.has_icon(id) else null)
			hud.set_hint(Texts.READY_MOVE_PROMPT)
			var move := await _command_bar.choose(move_labels, move_icons, Texts.CHOICE_BACK)
			if move < 0:
				continue
			response = READY_MOVES[move]
			chosen_label = move_labels[move]
		elif response == MagicAction.ID:
			# Le sort se lance maintenant : combien de charges ?
			var charge_labels: PackedStringArray = []
			for count in range(1, mini(MagicAction.MAX_CHARGES, _player.quantity_of(wand.id)) + 1):
				charge_labels.append(LogTexts.magic_charges_option(count, MagicAction.darts_for(count)))
			hud.set_hint(Texts.READY_MAGIC_PROMPT)
			var count_picked := await _command_bar.choose(charge_labels, no_icons, Texts.CHOICE_BACK)
			if count_picked < 0:
				continue
			charges = count_picked + 1
			chosen_label = charge_labels[count_picked]
		hud.set_hint(PromptTexts.ready_trigger_prompt(chosen_label))
		when = await _command_bar.choose(triggers, no_icons, Texts.CHOICE_BACK)
		if when >= 0:
			break
	hud.set_hint("")
	_busy = was_busy
	hud.refresh()
	if picked >= 0 and when >= 0:
		var ready := ReadyAction.new(_player, response, ReadyAction.TRIGGERS[when], weapon, mode, charges)
		var reason := ready.validate(state)
		if reason.is_empty():
			controller.perform(ready)
		else:
			hud.set_hint(Texts.reason(reason), true)
