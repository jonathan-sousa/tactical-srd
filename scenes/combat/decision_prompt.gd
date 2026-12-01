## Questions posées au joueur pendant le combat : réaction (oui ou non),
## choix parmi plusieurs réponses dans la barre, action préparée qui se
## déclenche (case d'un déplacement, cibles des fléchettes). Nœud enfant de
## la scène : il lit l'état partagé (CombatSession) ; les réponses
## arrivent par les signaux du contrôleur, qu'il relaie.
class_name DecisionPrompt
extends Node

## Émis quand le joueur répond à une question (réaction, relance).
signal decision_answered(accepted: bool)
## Émis quand le joueur choisit une réponse parmi plusieurs (arme, jet…).
signal choice_made(index: int)
## Émis quand le joueur choisit la case d'un déplacement préparé
## (BoardView.NO_CELL : il reste où il est).
signal ready_cell_picked(cell: Vector2i)

## Touches des réponses d'une question à choix, dans l'ordre des réponses.
const CHOICE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession

var state: CombatState:
	get:
		return session.state
	set(value):
		session.state = value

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
var _busy: bool:
	get:
		return session.busy
	set(value):
		session.busy = value
var _decision_no: Button:
	get:
		return session.decision_no
	set(value):
		session.decision_no = value
var _decision_panel: PanelContainer:
	get:
		return session.decision_panel
	set(value):
		session.decision_panel = value
var _decision_yes: Button:
	get:
		return session.decision_yes
	set(value):
		session.decision_yes = value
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

@onready var _decision_question: Label = %DecisionQuestionLabel


## Service du contrôleur (voir CombatSession.command).
func _command(member: Combatant) -> void:
	session.command.call(member)


## Service du contrôleur (voir CombatSession.refresh).
func _refresh() -> void:
	session.refresh.call()


## Service du contrôleur (voir CombatSession.set_hint).
func _set_hint(text: String, warning: bool = false) -> void:
	await session.set_hint.call(text, warning)


## Pose au joueur la question qui correspond à la décision, et renvoie
## l'action qui traduit sa réponse. La question nomme le personnage qui
## décide quand le groupe en compte plusieurs.
func ask_player(decision: PendingDecision) -> Action:
	var decider := decision.decider
	var prefix := "%s : " % decider.display_name if state.party().size() > 1 else ""
	if decision is InitiativeSwapWindow:
		# Avant le premier tour : on montre la fiche de celui qui décide. Un
		# allié à la fois, dans l'ordre d'initiative.
		if decider != _player:
			_command(decider)
		_refresh()
		for ally in (decision as InitiativeSwapWindow).allies:
			if await _ask(prefix + LogTexts.initiative_swap_prompt(decider, ally, state)):
				return SwapInitiativeAction.new(decider, ally)
		return DeclineSwapAction.new(decider)
	if decision is InitiativeTieWindow:
		var tie := decision as InitiativeTieWindow
		var names: PackedStringArray = []
		for combatant in tie.tied:
			names.append(combatant.display_name)
		var first := await ask_choice(PromptTexts.initiative_tie_prompt(tie, state), names)
		return OrderInitiativeAction.new(decider, tie.tied[maxi(first, 0)])
	if decision is LuckWindow:
		if await _ask(prefix + PromptTexts.luck_prompt((decision as LuckWindow).test)):
			return UseLuckAction.new(decider)
		return DeclineLuckAction.new(decider)
	if decision is InspirationWindow:
		var window := decision as InspirationWindow
		var question := (
			PromptTexts.inspiration_prompt(window.test)
			if window.test != null
			else PromptTexts.damage_inspiration_prompt(window.damage)
		)
		if await _ask(prefix + question):
			return UseInspirationAction.new(decider)
		return DeclineInspirationAction.new(decider)
	if decision is SavageAttackerWindow:
		var savage := decision as SavageAttackerWindow
		var rolls: PackedStringArray = [
			PromptTexts.damage_choice(savage.rolls[0]), PromptTexts.damage_choice(savage.rolls[1])
		]
		var kept := await ask_choice(prefix + PromptTexts.savage_attacker_prompt(savage), rolls)
		return KeepDamageRollAction.new(decider, maxi(kept, 0))
	if decision is ReadyWindow:
		return await _ask_readied(decision as ReadyWindow, prefix)
	if decision is ShoveWindow:
		var options: PackedStringArray = [Texts.SHOVE_PUSH, Texts.SHOVE_PRONE]
		var picked := await ask_choice(prefix + PromptTexts.shove_prompt(decision as ShoveWindow), options)
		return ChooseShoveAction.new(decider, picked == 0)
	# Attaque d'opportunité : une arme en main, la frappe à mains nues, ou
	# Agripper et Pousser quand ils sont possibles ; ou ne pas réagir.
	var mover := (decision as ReactionWindow).mover
	var answers: Array[Action] = []
	var labels: PackedStringArray = []
	for weapon in OpportunityAttacks.opportunity_weapons(state, decider):
		answers.append(OpportunityAttackAction.new(decider, weapon))
		labels.append(PromptTexts.reaction_option(weapon))
	for mode: UnarmedStrikeAction.Mode in [UnarmedStrikeAction.Mode.GRAPPLE, UnarmedStrikeAction.Mode.SHOVE]:
		var strike := UnarmedStrikeAction.reaction(decider, mode)
		if strike.validate(state).is_empty():
			answers.append(strike)
			labels.append(Texts.UNARMED_MODE_NAMES[ActionBar.UNARMED_MODES[mode + 1]])
	var picked_answer := await ask_choice(prefix + PromptTexts.reaction_weapon_prompt(mover), labels, true)
	if picked_answer < 0:
		return DeclineReactionAction.new(decider)
	return answers[picked_answer]


## Le déclencheur d'une action préparée : jouer la réponse, ou laisser
## passer. Selon la réponse, il faut aussi une case (déplacement), une
## créature (Aider) ou un geste (Interagir). Sans réponse possible, on laisse
## passer sans demander.
func _ask_readied(window: ReadyWindow, prefix: String) -> Action:
	var readier := window.decider
	var plan := window.plan
	var decline := DeclineReadiedAction.new(readier)
	var question := prefix + PromptTexts.ready_prompt(window)
	match plan.response:
		MagicAction.ID:
			if not await _ask(question):
				return decline
			var darts := await _pick_readied_darts(readier, plan.charges)
			if darts.is_empty():
				return decline
			var release := MagicAction.new(readier, plan.item, plan.charges, darts)
			release.readied = true
			return TriggerReadiedAction.new(readier, release)
		ReadyAction.MOVE, StandardAction.DASH, StandardAction.DISENGAGE:
			if state.speed_in_squares(readier) <= 0 or not await _ask(question):
				return decline
			var disengage := plan.response == StandardAction.DISENGAGE
			while true:
				var cell := await _pick_ready_cell(readier)
				if cell == BoardView.NO_CELL:
					return decline
				var move := TriggerReadiedAction.new(readier, MoveAction.readied_move(readier, cell, disengage))
				if move.validate(state).is_empty():
					return move
				_set_hint(Texts.READY_CELL_REFUSED, true)
		HelpAction.ID, StudyAction.ID, InfluenceAction.ID, InteractAction.ID:
			var answers: Array[Action] = []
			var labels: PackedStringArray = []
			for response in _readied_choices(readier, plan.response):
				var answer := TriggerReadiedAction.new(readier, response)
				if answer.validate(state).is_empty():
					answers.append(answer)
					labels.append(_readied_choice_label(response))
			if answers.is_empty():
				return decline
			var picked := await ask_choice(question, labels, true)
			return answers[picked] if picked >= 0 else decline
	var single := TriggerReadiedAction.new(readier, _readied_response(readier, window))
	if not single.validate(state).is_empty() or not await _ask(question):
		return decline
	return single


## La réponse préparée, en action concrète (sauf celles qui demandent un
## choix : déplacement, Aider, Interagir).
func _readied_response(readier: Combatant, window: ReadyWindow) -> Action:
	var plan := window.plan
	var response: Action
	match plan.response:
		ReadyAction.ATTACK:
			if plan.is_grapple_or_shove():
				var mode := (
					UnarmedStrikeAction.Mode.GRAPPLE
					if plan.unarmed_mode == UnarmedStrikeAction.GRAPPLE_ID
					else UnarmedStrikeAction.Mode.SHOVE
				)
				response = UnarmedStrikeAction.new(readier, window.trigger, mode)
			else:
				response = AttackAction.new(readier, window.trigger, plan.weapon)
		StandardAction.DODGE:
			response = StandardAction.new(readier, StandardAction.DODGE)
		SearchAction.ID:
			response = SearchAction.new(readier)
		HideAction.ID:
			response = HideAction.new(readier)
		_:
			response = EscapeGrappleAction.new(readier)
	response.readied = true
	return response


## Nom d'une réponse préparée à choisir : la créature aidée ou étudiée, ou
## le geste.
static func _readied_choice_label(response: Action) -> String:
	if response is HelpAction:
		return (response as HelpAction).target.display_name
	if response is StudyAction:
		return (response as StudyAction).target.display_name
	if response is InfluenceAction:
		var influence := response as InfluenceAction
		return "%s : %s" % [Texts.INFLUENCE_OPTIONS[influence.skill], influence.target.display_name]
	return PromptTexts.hand_step_option((response as InteractAction).step)


## Réponses possibles d'Aider ou d'Étudier (une par créature) ou
## d'Interagir (un geste par arme), marquées `readied`.
func _readied_choices(readier: Combatant, response_id: StringName) -> Array[Action]:
	var found: Array[Action] = []
	if response_id == HelpAction.ID:
		for combatant in state.combatants:
			if combatant != readier:
				found.append(HelpAction.new(readier, combatant))
	elif response_id == StudyAction.ID:
		for combatant in state.combatants:
			if combatant != readier:
				found.append(StudyAction.new(readier, combatant))
	elif response_id == InfluenceAction.ID:
		for combatant in state.combatants:
			for skill in InfluenceAction.SKILLS:
				if combatant != readier:
					found.append(InfluenceAction.new(readier, combatant, skill))
	else:
		for weapon in readier.weapons:
			found.append(InteractAction.draw(readier, weapon))
			found.append(InteractAction.stow(readier, weapon))
		for item in GroundItems.items_in_reach(state, readier):
			found.append(InteractAction.pick_up(readier, item.weapon.id, item.cell))
	for action in found:
		action.readied = true
	return found


## Attend la case d'un déplacement préparé : les cases à portée de sa
## vitesse s'allument ; clic gauche pour choisir, clic droit pour rester.
func _pick_ready_cell(readier: Combatant) -> Vector2i:
	_picking_ready_cell = true
	_action_tip.hide_content()
	_board.reachable = Movement.reachable_from(state, readier, readier.position, state.speed_in_squares(readier))
	_set_hint(Texts.READY_CELL_HINT)
	var cell: Vector2i = await ready_cell_picked
	_picking_ready_cell = false
	_board.reachable = {}
	_set_hint("")
	return cell


## Sort préparé, au déclencheur : une cible par fléchette, d'un clic sur le
## plateau. Clic droit : garder le sort (liste vide).
func _pick_readied_darts(readier: Combatant, charges: int) -> Array[Combatant]:
	var darts := MagicAction.darts_for(charges)
	var targets: Array[Combatant] = []
	_picking_ready_cell = true
	_action_tip.hide_content()
	var candidates: Array[Combatant] = []
	for combatant in state.combatants:
		if combatant != readier and MagicAction.can_target(state, readier, combatant).is_empty():
			candidates.append(combatant)
	_board.ring_cells = _token_cells(candidates)
	while targets.size() < darts:
		_set_hint(LogTexts.readied_magic_hint(targets, darts))
		var cell: Vector2i = await ready_cell_picked
		if cell == BoardView.NO_CELL:
			targets.clear()
			break
		var target := state.combatant_at(cell)
		if target != null and candidates.has(target):
			targets.append(target)
	_picking_ready_cell = false
	_board.ring_cells = []
	_set_hint("")
	return targets


## Affiche une question avec une réponse par option (touches 1, 2…), plus
## « Non » (N) si `can_decline`. Renvoie l'indice choisi, -1 pour « Non ».
func ask_choice(question: String, options: PackedStringArray, can_decline: bool = false) -> int:
	# Pendant la question, la barre d'actions est grisée : ses touches 1, 2…
	# sont celles des réponses.
	var was_busy := _busy
	_busy = true
	_refresh()
	_decision_question.text = question
	_decision_yes.hide()
	_decision_no.visible = can_decline
	var buttons: Array[Button] = []
	for i in options.size():
		var button := Button.new()
		button.text = "%s (%d)" % [options[i], i + 1]
		button.custom_minimum_size = Vector2(120, 44)
		if i < CHOICE_KEYS.size():
			button.shortcut = ActionBar.key_shortcut(CHOICE_KEYS[i])
		else:
			button.text = options[i]
		button.pressed.connect(func() -> void: choice_made.emit(i))
		_decision_yes.get_parent().add_child(button)
		_decision_yes.get_parent().move_child(button, i)
		buttons.append(button)
	var on_no := func(_accepted: bool) -> void: choice_made.emit(-1)
	if can_decline:
		decision_answered.connect(on_no)
	_decision_panel.show()
	buttons[0].grab_focus()
	var picked: int = await choice_made
	if can_decline:
		decision_answered.disconnect(on_no)
	for button in buttons:
		button.queue_free()
	_decision_yes.show()
	_decision_no.show()
	_decision_panel.hide()
	_busy = was_busy
	_refresh()
	return picked


## Affiche une question Oui / Non et attend la réponse du joueur.
func _ask(question: String) -> bool:
	_decision_question.text = question
	_decision_panel.show()
	_decision_yes.grab_focus()
	# Note GDScript : `await` sur un signal attend son émission et renvoie
	# ses arguments (ici le booléen de la réponse).
	var accepted: bool = await decision_answered
	_decision_panel.hide()
	return accepted


## Service (voir CombatSession.token_cells).
func _token_cells(combatants: Array[Combatant]) -> Array[Vector2i]:
	return session.token_cells.call(combatants)
