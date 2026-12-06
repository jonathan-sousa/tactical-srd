## Questions posées au joueur pendant le combat : réaction (oui ou non),
## choix parmi plusieurs réponses dans la barre, action préparée qui se
## déclenche (case d'un déplacement, cibles des fléchettes). Nœud enfant de
## la scène : il lit l'état partagé (CombatSession) et règle lui-même ses
## boutons Oui et Non ; la case d'un déplacement préparé lui arrive par le
## contrôleur, qui la relaie.
class_name DecisionPrompt
extends Node

## Émis quand le joueur répond à une question (réaction, relance).
signal decision_answered(accepted: bool)
## Émis quand le joueur choisit une réponse parmi plusieurs (arme, jet…).
signal choice_made(index: int)
## Émis quand le joueur choisit la case d'un déplacement préparé
## (CombatState.NO_CELL : il reste où il est).
signal ready_cell_picked(cell: Vector2i)

## Le contrôleur, qui change de personnage commandé.
@export var controller: CombatController
## Voir CombatHud (ligne d'aide, rafraîchissement).
@export var hud: CombatHud

## État partagé de la scène (donné par le contrôleur).
var session: CombatSession

## La question à poser pour chaque type de décision.
var _askers: Dictionary[Script, Callable] = {}

@onready var _decision_question_label: Label = %DecisionQuestionLabel


func _init() -> void:
	_register_askers()


## Règle les boutons Oui et Non du panneau de question (touches O et N), et
## cache le panneau jusqu'à la première question.
func connect_views() -> void:
	session.decision_yes_button.text = PromptTexts.answer_label(true)
	session.decision_no_button.text = PromptTexts.answer_label(false)
	session.decision_yes_button.shortcut = KeyMap.shortcut(KEY_O)
	session.decision_no_button.shortcut = KeyMap.shortcut(KEY_N)
	session.decision_yes_button.pressed.connect(func() -> void: decision_answered.emit(true))
	session.decision_no_button.pressed.connect(func() -> void: decision_answered.emit(false))
	session.decision_panel.hide()


## Pose au joueur la question qui correspond à la décision, et renvoie
## l'action qui traduit sa réponse. La question nomme le personnage qui
## décide quand le groupe en compte plusieurs.
func ask_player(decision: PendingDecision) -> Action:
	var prefix := PromptTexts.decider_prefix(decision.decider) if session.state.party().size() > 1 else ""
	var asker: Callable = _askers.get(decision.get_script(), Callable())
	if not asker.is_valid():
		push_error(
			"Combat : aucune question pour la décision %s." % (decision.get_script() as Script).get_global_name()
		)
		return decision.decline()
	# Note GDScript : `await` sur un appel qui n'attend rien rend la main
	# aussitôt ; toutes les questions se traitent de la même façon.
	return await asker.call(decision, prefix)


# Note Godot : un nom de classe (`class_name`) désigne aussi son script, qui
# sert de clé, comme dans EventPlayer.
func _register_askers() -> void:
	_askers = {
		InitiativeSwapWindow: _ask_swap,
		InitiativeTieWindow: _ask_tie,
		LuckWindow: _ask_luck,
		InspirationWindow: _ask_inspiration,
		SavageAttackerWindow: _ask_savage_attacker,
		ReadyWindow: _ask_readied,
		ShoveWindow: _ask_shove,
		ReactionWindow: _ask_reaction,
	}


## Alert, avant le premier tour : on montre la fiche de celui qui décide, et
## on propose un allié à la fois, dans l'ordre d'initiative.
func _ask_swap(window: InitiativeSwapWindow, prefix: String) -> Action:
	var decider := window.decider
	if decider != session.player:
		controller.take_command(decider)
	hud.refresh()
	for ally in window.allies:
		if await _ask(prefix + PromptTexts.initiative_swap_prompt(session.state, decider, ally)):
			return SwapInitiativeAction.new(decider, ally)
	return window.decline()


func _ask_tie(tie: InitiativeTieWindow, _prefix: String) -> Action:
	var names: PackedStringArray = []
	for combatant in tie.tied:
		names.append(combatant.display_name)
	var first := await ask_choice(PromptTexts.initiative_tie_prompt(session.state, tie), names)
	return OrderInitiativeAction.new(tie.decider, tie.tied[maxi(first, 0)])


func _ask_luck(window: LuckWindow, prefix: String) -> Action:
	if await _ask(prefix + PromptTexts.luck_prompt(window)):
		return UseLuckAction.new(window.decider)
	return window.decline()


func _ask_inspiration(window: InspirationWindow, prefix: String) -> Action:
	var question := (
		PromptTexts.inspiration_prompt(window.test)
		if window.test != null
		else PromptTexts.damage_inspiration_prompt(window.damage)
	)
	if await _ask(prefix + question):
		return UseInspirationAction.new(window.decider)
	return window.decline()


func _ask_savage_attacker(savage: SavageAttackerWindow, prefix: String) -> Action:
	var rolls: PackedStringArray = [
		PromptTexts.damage_choice(savage.rolls[0]), PromptTexts.damage_choice(savage.rolls[1])
	]
	var kept := await ask_choice(prefix + PromptTexts.savage_attacker_prompt(savage), rolls)
	return KeepDamageRollAction.new(savage.decider, maxi(kept, 0))


func _ask_shove(window: ShoveWindow, prefix: String) -> Action:
	var options: PackedStringArray = [Texts.SHOVE_PUSH, Texts.SHOVE_PRONE]
	var picked := await ask_choice(prefix + PromptTexts.shove_prompt(window), options)
	return ChooseShoveAction.new(window.decider, picked == 0)


## Attaque d'opportunité : une arme en main, la frappe à mains nues, ou
## Agripper et Pousser quand ils sont possibles ; ou ne pas réagir.
func _ask_reaction(window: ReactionWindow, prefix: String) -> Action:
	var decider := window.decider
	var answers: Array[Action] = []
	var labels: PackedStringArray = []
	for weapon in OpportunityAttacks.opportunity_weapons(session.state, decider):
		answers.append(OpportunityAttackAction.new(decider, weapon))
		labels.append(PromptTexts.reaction_option(weapon))
	for mode: UnarmedStrikeAction.Mode in [UnarmedStrikeAction.Mode.GRAPPLE, UnarmedStrikeAction.Mode.SHOVE]:
		var strike := UnarmedStrikeAction.reaction(decider, mode)
		if strike.validate(session.state).is_empty():
			answers.append(strike)
			labels.append(Texts.UNARMED_MODE_NAMES[UnarmedStrikeAction.MODE_IDS[mode]])
	var picked := await ask_choice(prefix + PromptTexts.reaction_weapon_prompt(window.mover), labels, true)
	if picked < 0:
		return window.decline()
	return answers[picked]


## Le déclencheur d'une action préparée : jouer la réponse, ou laisser
## passer. Selon la réponse, il faut aussi une case (déplacement), une
## créature (Aider) ou un geste (Interagir). Sans réponse possible, on laisse
## passer sans demander.
func _ask_readied(window: ReadyWindow, prefix: String) -> Action:
	var readier := window.decider
	var plan := window.plan
	var decline := window.decline()
	var question := prefix + PromptTexts.ready_prompt(window)
	match plan.response:
		MagicAction.ID:
			if not await _ask(question):
				return decline
			var darts := await _pick_readied_darts(readier, plan.item, plan.charges)
			if darts.is_empty():
				return decline
			var release := MagicAction.new(readier, plan.item, plan.charges, darts)
			release.readied = true
			return TriggerReadiedAction.new(readier, release)
		MoveAction.ID, StandardAction.DASH, StandardAction.DISENGAGE:
			if Movement.speed_in_squares(session.state, readier) <= 0 or not await _ask(question):
				return decline
			var disengage := plan.response == StandardAction.DISENGAGE
			var refused := false
			while true:
				var cell := await _pick_ready_cell(readier, refused)
				if cell == CombatState.NO_CELL:
					return decline
				var move := TriggerReadiedAction.new(readier, MoveAction.readied_move(readier, cell, disengage))
				if move.validate(session.state).is_empty():
					return move
				refused = true
		HelpAction.ID, StudyAction.ID, InfluenceAction.ID, InteractAction.ID:
			var answers: Array[Action] = []
			var labels: PackedStringArray = []
			for response in _readied_choices(readier, plan.response):
				var answer := TriggerReadiedAction.new(readier, response)
				if answer.validate(session.state).is_empty():
					answers.append(answer)
					labels.append(_readied_choice_label(response))
			if answers.is_empty():
				return decline
			var picked := await ask_choice(question, labels, true)
			return answers[picked] if picked >= 0 else decline
	var single := TriggerReadiedAction.new(readier, _readied_response(readier, window))
	if not single.validate(session.state).is_empty() or not await _ask(question):
		return decline
	return single


## La réponse préparée, en action concrète (sauf celles qui demandent un
## choix : déplacement, Aider, Interagir).
func _readied_response(readier: Combatant, window: ReadyWindow) -> Action:
	var plan := window.plan
	var response: Action
	match plan.response:
		AttackAction.ID:
			if plan.is_grapple_or_shove():
				var mode := (
					UnarmedStrikeAction.Mode.GRAPPLE
					if plan.unarmed_mode == UnarmedStrikeAction.GRAPPLE_ID
					else UnarmedStrikeAction.Mode.SHOVE
				)
				response = UnarmedStrikeAction.new(readier, window.enemy, mode)
			else:
				response = AttackAction.new(readier, window.enemy, plan.weapon)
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
		return PromptTexts.readied_influence_option(influence.skill, influence.target)
	return PromptTexts.hand_step_option((response as InteractAction).step)


## Réponses possibles d'Aider ou d'Étudier (une par créature) ou
## d'Interagir (un geste par arme), marquées `readied`.
func _readied_choices(readier: Combatant, response_id: StringName) -> Array[Action]:
	var found: Array[Action] = []
	if response_id == HelpAction.ID:
		for combatant in session.state.combatants:
			if combatant != readier:
				found.append(HelpAction.new(readier, combatant))
	elif response_id == StudyAction.ID:
		for combatant in session.state.combatants:
			if combatant != readier:
				found.append(StudyAction.new(readier, combatant))
	elif response_id == InfluenceAction.ID:
		for combatant in session.state.combatants:
			for skill in InfluenceAction.SKILLS:
				if combatant != readier:
					found.append(InfluenceAction.new(readier, combatant, skill))
	else:
		for item in readier.items:
			found.append(InteractAction.draw(readier, item))
			found.append(InteractAction.stow(readier, item))
		for ground_item in GroundItems.items_in_reach(session.state, readier):
			found.append(InteractAction.pick_up(readier, ground_item.item.id, ground_item.cell))
	for action in found:
		action.readied = true
	return found


## Attend la case d'un déplacement préparé : les cases à portée de sa
## vitesse s'allument ; clic gauche pour choisir, clic droit pour rester.
## Après une case refusée, la ligne d'aide dit pourquoi au lieu de répéter
## la consigne.
func _pick_ready_cell(readier: Combatant, refused: bool = false) -> Vector2i:
	var previous := session.mode
	session.mode = CombatSession.TargetingMode.READY_CELL
	session.action_tip.hide_content()
	session.board.reachable = Movement.reachable_from(
		session.state, readier, readier.cell, Movement.speed_in_squares(session.state, readier)
	)
	hud.set_hint(Texts.READY_CELL_REFUSED if refused else Texts.READY_CELL_HINT, refused)
	var cell: Vector2i = await ready_cell_picked
	session.mode = previous
	session.board.reachable = {}
	hud.set_hint("")
	return cell


## Sort préparé, au déclencheur : une cible par fléchette, d'un clic sur le
## plateau. Clic droit : garder le sort (liste vide).
func _pick_readied_darts(readier: Combatant, item: MagicItemDef, charges: int) -> Array[Combatant]:
	var darts := MagicAction.darts_for(item, charges)
	var targets: Array[Combatant] = []
	var previous := session.mode
	session.mode = CombatSession.TargetingMode.READY_CELL
	session.action_tip.hide_content()
	var candidates: Array[Combatant] = []
	for combatant in session.state.combatants:
		if combatant != readier and MagicAction.validate_target(session.state, readier, item, combatant).is_empty():
			candidates.append(combatant)
	session.board.aim_cells = PlayerOptions.token_cells(session, candidates)
	while targets.size() < darts:
		hud.set_hint(HudTexts.readied_magic_hint(targets, darts))
		var cell: Vector2i = await ready_cell_picked
		if cell == CombatState.NO_CELL:
			targets.clear()
			break
		var target := session.state.combatant_at(cell)
		if target != null and candidates.has(target):
			targets.append(target)
	session.mode = previous
	session.board.aim_cells = []
	hud.set_hint("")
	return targets


## Affiche une question avec une réponse par option (touches 1, 2…), plus
## « Non » (N) si `can_decline`. Renvoie l'indice choisi, -1 pour « Non ».
func ask_choice(question: String, options: PackedStringArray, can_decline: bool = false) -> int:
	# Pendant la question, la barre d'actions est grisée : ses touches 1, 2…
	# sont celles des réponses.
	var was_busy := session.busy
	session.busy = true
	hud.refresh()
	_decision_question_label.text = question
	session.decision_yes_button.hide()
	session.decision_no_button.visible = can_decline
	var buttons: Array[Button] = []
	for i in options.size():
		var button := Button.new()
		button.text = PromptTexts.choice_option(options[i], i + 1)
		button.custom_minimum_size = Vector2(120, 44)
		# Sans focus : Espace (fin de tour, Pas à pas) ne doit jamais valider
		# une réponse. On répond par un clic ou par sa touche.
		button.focus_mode = Control.FOCUS_NONE
		if i < CommandBar.CHOICE_KEYS.size():
			button.shortcut = KeyMap.shortcut(CommandBar.CHOICE_KEYS[i])
		else:
			button.text = options[i]
		button.pressed.connect(func() -> void: choice_made.emit(i))
		session.decision_yes_button.get_parent().add_child(button)
		session.decision_yes_button.get_parent().move_child(button, i)
		buttons.append(button)
	var on_no := func(_accepted: bool) -> void: choice_made.emit(-1)
	if can_decline:
		decision_answered.connect(on_no)
	session.decision_panel.show()
	var picked: int = await choice_made
	if can_decline:
		decision_answered.disconnect(on_no)
	for button in buttons:
		button.queue_free()
	session.decision_yes_button.show()
	session.decision_no_button.show()
	session.decision_panel.hide()
	session.busy = was_busy
	hud.refresh()
	return picked


## Affiche une question Oui / Non et attend la réponse du joueur.
func _ask(question: String) -> bool:
	_decision_question_label.text = question
	session.decision_panel.show()
	# Note GDScript : `await` sur un signal attend son émission et renvoie
	# ses arguments (ici le booléen de la réponse).
	var accepted: bool = await decision_answered
	session.decision_panel.hide()
	return accepted
