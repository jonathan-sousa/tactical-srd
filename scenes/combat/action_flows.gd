## Parcours des actions du joueur : bouton pressé, clic sur le plateau, et
## les actions en plusieurs temps (Magie et ses fléchettes, Aider, Étudier,
## Influencer, Interagir, Préparer). Nœud enfant de la scène : il lit
## l'état partagé (CombatSession) et fait jouer les actions par les
## services du contrôleur ; c'est le moteur (rules/) qui les valide.
class_name ActionFlows
extends Node

## Émis quand le joueur choisit la case d'un déplacement préparé
## (BoardView.NO_CELL : il reste où il est).
signal ready_cell_picked(cell: Vector2i)

## Préparer : la réponse « Se déplacer… » regroupe ces trois-là.
const READY_MOVE_GROUP := &"ready_move_group"
const READY_MOVES: Array[StringName] = [ReadyAction.MOVE, StandardAction.DASH, StandardAction.DISENGAGE]
## Compétences proposées pour aider un allié à un test : celles des tests du
## combat (se cacher, chercher, se libérer, stabiliser).
const ASSIST_SKILLS: Array[StringName] = [
	CharacterDef.PERCEPTION,
	CharacterDef.STEALTH,
	CharacterDef.ATHLETICS,
	CharacterDef.ACROBATICS,
	CharacterDef.MEDICINE,
	CharacterDef.INTIMIDATION,
	CharacterDef.PERSUASION,
]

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


## Service du contrôleur (voir CombatSession.action_from_factory).
func _action_from_factory(id: StringName) -> Action:
	return session.action_from_factory.call(id)


## Service du contrôleur (voir CombatSession.ask_choice).
func _ask_choice(question: String, options: PackedStringArray, can_decline: bool = false) -> int:
	return await session.ask_choice.call(question, options, can_decline)


## Service du contrôleur (voir CombatSession.perform).
func _perform(action: Action) -> void:
	await session.perform.call(action)


## Service du contrôleur (voir CombatSession.refresh).
func _refresh() -> void:
	session.refresh.call()


## Service du contrôleur (voir CombatSession.set_hint).
func _set_hint(text: String, warning: bool = false) -> void:
	await session.set_hint.call(text, warning)


func on_action_pressed(id: StringName) -> void:
	if not is_player_turn():
		return
	if id == InteractAction.ID or id == InteractAction.PICK_UP_ID:
		var possible := interactions() if id == InteractAction.ID else pick_ups()
		if possible.size() == 1:
			_perform(possible[0])
		elif possible.size() > 1:
			var options: PackedStringArray = []
			for action in possible:
				options.append(PromptTexts.hand_step_option(action.step))
			var picked := await _ask_choice(Texts.INTERACT_PROMPT, options, true)
			if picked >= 0:
				_perform(possible[picked])
		else:
			_set_hint(Texts.reason(_action_from_factory(id).validate(state)), true)
		return
	if id == ReadyAction.ID:
		if _action_from_factory(id).validate(state).is_empty():
			await _choose_ready()
		else:
			_set_hint(Texts.reason(_action_from_factory(id).validate(state)), true)
		return
	if id == MagicAction.ID:
		await _choose_magic()
		return
	if id == InfluenceAction.ID:
		# Un seul ennemi prêt à céder : on lui parle. Sinon, on le désigne.
		var urged := influence_targets()
		if urged.size() == 1:
			await _influence(urged[0])
		else:
			_influence_armed = not urged.is_empty()
			_set_hint(
				(
					Texts.INFLUENCE_ARMED_HINT
					if _influence_armed
					else Texts.reason(influence_for_button().validate(state))
				),
				not _influence_armed
			)
		return
	if id == StudyAction.ID:
		# Un seul ennemi à étudier : on l'étudie. Sinon, on le désigne.
		var studies := _study_targets()
		if studies.size() == 1:
			_perform(studies[0])
		else:
			_study_armed = not studies.is_empty()
			_set_hint(
				Texts.STUDY_ARMED_HINT if _study_armed else Texts.reason(study_for_button().validate(state)),
				not _study_armed
			)
		return
	if id == HelpAction.ID:
		# Une seule créature à aider : on l'aide. Sinon, on la désigne.
		var targets := help_targets()
		if targets.size() == 1:
			await _help(targets[0].target)
		else:
			_help_armed = not targets.is_empty()
			_set_hint(
				Texts.HELP_ARMED_HINT if _help_armed else Texts.reason(help_for_button().validate(state)),
				not _help_armed
			)
		return
	_perform(_action_factories[id].call())


## Gestes possibles avec le bouton Interagir : sortir une arme rangée,
## ranger une arme tenue, ramasser une arme à portée de main.
func interactions() -> Array[InteractAction]:
	var found: Array[InteractAction] = []
	var candidates: Array[InteractAction] = []
	for weapon in _player.weapons:
		candidates.append(InteractAction.draw(_player, weapon))
	var stowable: Array[WeaponDef] = []
	for weapon in _player.held:
		if not stowable.has(weapon):
			stowable.append(weapon)
			candidates.append(InteractAction.stow(_player, weapon))
	var offered: Dictionary[String, bool] = {}
	for item in GroundItems.items_in_reach(state, _player):
		var key := "%s %s" % [item.weapon.id, item.cell]
		if not offered.has(key):
			offered[key] = true
			candidates.append(InteractAction.pick_up(_player, item.weapon.id, item.cell))
	for action in candidates:
		if action.validate(state).is_empty():
			found.append(action)
	return found


## Pour le bouton Interagir : un geste possible s'il y en a, sinon un
## ramassage sans objet, refusé avec sa raison.
func interaction_for_button() -> Action:
	var possible := interactions()
	if not possible.is_empty():
		return possible[0]
	return InteractAction.new(_player, HandStep.new(HandStep.Kind.PICK_UP, null, _player.position))


## Ramassages possibles maintenant (une arme à portée de main).
func pick_ups() -> Array[InteractAction]:
	var found: Array[InteractAction] = []
	for action in interactions():
		if action.step.kind == HandStep.Kind.PICK_UP:
			found.append(action)
	return found


## Pour le bouton Ramasser : un ramassage possible s'il y en a, sinon celui
## d'une arme à portée, refusé avec sa raison (interaction déjà faite…).
func pick_up_for_button() -> Action:
	var possible := pick_ups()
	if not possible.is_empty():
		return possible[0]
	var items := GroundItems.items_in_reach(state, _player)
	if not items.is_empty():
		return InteractAction.pick_up(_player, items[0].weapon.id, items[0].cell)
	return InteractAction.new(_player, HandStep.new(HandStep.Kind.PICK_UP, null, _player.position))


## Pour le bouton Lâcher prise : la première créature agrippée, ou aucune
## (refusé avec sa raison).
func release_for_button() -> Action:
	var held := Grappling.grappled_by(state, _player)
	return ReleaseGrappleAction.new(_player, held[0] if not held.is_empty() else null)


## Pour le bouton Magie : une action valide (une charge, toutes les
## fléchettes sur le premier ennemi possible) s'il y en a une, sinon une
## action refusée avec sa raison.
func magic_for_button() -> Action:
	var item := MagicAction.magic_item_of(_player)
	var targets: Array[Combatant] = []
	for enemy in state.living_enemies_of(_player):
		if MagicAction.can_target(state, _player, enemy).is_empty():
			for i in MagicAction.darts_for(1):
				targets.append(enemy)
			break
	return MagicAction.new(_player, item, 1, targets)


## Magie : les charges se choisissent dans la barre, puis on clique une
## cible par fléchette.
func _choose_magic() -> void:
	var item := MagicAction.magic_item_of(_player)
	var probe := magic_for_button()
	var reason := probe.validate(state)
	if not reason.is_empty() and reason != Action.INVALID_CHOICE:
		_set_hint(Texts.reason(reason), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for charges in range(1, mini(MagicAction.MAX_CHARGES, _player.quantity_of(item.id)) + 1):
		labels.append(LogTexts.magic_charges_option(charges, MagicAction.darts_for(charges)))
	var was_busy := _busy
	_busy = true
	_clear_hover()
	_clear_action_preview()
	_refresh()
	_set_hint(LogTexts.magic_prompt(_player.quantity_of(item.id)))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	_busy = was_busy
	_refresh()
	if picked < 0:
		_set_hint("")
		return
	_magic_charges = picked + 1
	_magic_targets.clear()
	_set_hint(LogTexts.magic_aim_hint(_magic_targets, MagicAction.darts_for(_magic_charges)))
	_board.ring_cells = _token_cells(_magic_candidates())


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
		_set_hint("")
		return
	_magic_targets.append(target)
	var darts := MagicAction.darts_for(_magic_charges)
	if _magic_targets.size() < darts:
		_set_hint(LogTexts.magic_aim_hint(_magic_targets, darts))
		return
	var cast := MagicAction.new(_player, MagicAction.magic_item_of(_player), _magic_charges, _magic_targets.duplicate())
	_magic_charges = 0
	_magic_targets.clear()
	_board.ring_cells = []
	_set_hint("")
	_perform(cast)


## Façons possibles d'influencer `target` maintenant (Intimidation,
## Persuasion).
func _influences(target: Combatant) -> Array[InfluenceAction]:
	var found: Array[InfluenceAction] = []
	for skill in InfluenceAction.SKILLS:
		var influence := InfluenceAction.new(_player, target, skill)
		if influence.validate(state).is_empty():
			found.append(influence)
	return found


## Ennemis que l'on peut influencer maintenant.
func influence_targets() -> Array[Combatant]:
	var found: Array[Combatant] = []
	for enemy in state.living_enemies_of(_player):
		if not _influences(enemy).is_empty():
			found.append(enemy)
	return found


## Pour le bouton Influencer : une action valide s'il y en a, sinon une
## action refusée avec sa raison (personne ne cèdera, action prise…).
func influence_for_button() -> Action:
	for enemy in influence_targets():
		return _influences(enemy)[0]
	for enemy in state.living_enemies_of(_player):
		if Targeting.can_see(state, _player, enemy) and not enemy.is_down():
			return InfluenceAction.new(_player, enemy, InfluenceAction.SKILLS[0])
	return InfluenceAction.new(_player, null, InfluenceAction.SKILLS[0])


## Influence `target` : la façon (Intimider ou Persuader) se choisit dans la
## barre de commandes.
func _influence(target: Combatant) -> void:
	var options := _influences(target)
	if options.is_empty():
		_set_hint(Texts.reason(InfluenceAction.new(_player, target, InfluenceAction.SKILLS[0]).validate(state)), true)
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
	_clear_hover()
	_clear_action_preview()
	_refresh()
	_set_hint(LogTexts.influence_prompt(target))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	_set_hint("")
	_busy = was_busy
	_refresh()
	if picked >= 0:
		_perform(options[picked])


## Actions Étudier possibles maintenant : un ennemi en vue par type de
## monstre encore inconnu.
func _study_targets() -> Array[StudyAction]:
	var found: Array[StudyAction] = []
	var kinds: Array[StringName] = []
	for enemy in state.living_enemies_of(_player):
		var study := StudyAction.new(_player, enemy)
		if not kinds.has(enemy.definition.id) and study.validate(state).is_empty():
			kinds.append(enemy.definition.id)
			found.append(study)
	return found


## Pour le bouton Étudier : une action valide s'il y en a, sinon une
## action refusée avec sa raison (action prise, tous connus…).
func study_for_button() -> Action:
	var studies := _study_targets()
	if not studies.is_empty():
		return studies[0]
	for enemy in state.living_enemies_of(_player):
		if Targeting.can_see(state, _player, enemy):
			return StudyAction.new(_player, enemy)
	return StudyAction.new(_player, null)


## Actions Aider possibles maintenant, une par créature : distraire un
## ennemi ou stabiliser un mourant au contact, ou aider un allié en vue à
## un test (avec la première compétence possible).
func help_targets() -> Array[HelpAction]:
	var found: Array[HelpAction] = []
	for combatant in state.combatants:
		if combatant == _player:
			continue
		var help := HelpAction.new(_player, combatant)
		if help.validate(state).is_empty():
			found.append(help)
			continue
		var assists := _assists(combatant)
		if not assists.is_empty():
			found.append(assists[0])
	return found


## Aider à un test : une action par compétence de l'aidant que l'allié
## peut utiliser en combat (ASSIST_SKILLS), dans cet ordre.
func _assists(ally: Combatant) -> Array[HelpAction]:
	var found: Array[HelpAction] = []
	for skill in ASSIST_SKILLS:
		var assist := HelpAction.assist(_player, ally, skill)
		if assist.validate(state).is_empty():
			found.append(assist)
	return found


## Aide `target` : un ennemi ou un mourant directement, un allié debout
## après le choix de la compétence, dans la barre de commandes.
func _help(target: Combatant) -> void:
	var direct := HelpAction.new(_player, target)
	if direct.validate(state).is_empty():
		_perform(direct)
		return
	var assists := _assists(target)
	if assists.is_empty():
		_set_hint(Texts.reason(direct.validate(state)), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for assist in assists:
		labels.append(Texts.SKILL_NAMES[assist.skill])
	var was_busy := _busy
	_busy = true
	_clear_hover()
	_clear_action_preview()
	_refresh()
	_set_hint(LogTexts.assist_prompt(target))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	_set_hint("")
	_busy = was_busy
	_refresh()
	if picked >= 0:
		_perform(assists[picked])


## Pour le bouton Aider : une action valide s'il y en a, sinon une action
## sans cible, refusée avec sa raison (action déjà prise, personne à aider).
func help_for_button() -> Action:
	var targets := help_targets()
	return targets[0] if not targets.is_empty() else HelpAction.new(_player, null)


func on_end_turn_pressed() -> void:
	_help_armed = false
	_magic_charges = 0
	_study_armed = false
	_influence_armed = false
	if is_player_turn():
		_perform(EndTurnAction.new(_player))


func on_cell_clicked(cell: Vector2i) -> void:
	if _picking_ready_cell:
		ready_cell_picked.emit(cell)
		return
	if not is_player_turn():
		return
	if _magic_charges > 0:
		_aim_dart(cell)
		return
	if _influence_armed:
		_influence_armed = false
		var urged := enemy_token_at(cell)
		if urged != null:
			await _influence(urged)
		else:
			_set_hint("")
		return
	if _study_armed:
		_study_armed = false
		var studied := enemy_token_at(cell)
		if studied != null:
			_perform(StudyAction.new(_player, studied))
		else:
			_set_hint("")
		return
	if _help_armed:
		_help_armed = false
		var occupant := state.combatant_at(cell)
		if occupant != null and not Stealth.is_hidden_from(state, occupant, _player):
			await _help(occupant)
		else:
			_set_hint("")
		return
	var action := action_for_cell(cell)
	if action != null:
		_perform(action)


## Ce que fait un clic sur une case, d'après ce que le joueur voit :
## attaquer l'ennemi affiché, attaquer à l'aveugle la dernière position
## connue d'un ennemi caché (ou toute case avec Maj), sinon s'y déplacer.
func action_for_cell(cell: Vector2i) -> Action:
	if cell == _player.position:
		return null
	# Un allié mourant au contact : on le stabilise (action Aider).
	var ally := state.combatant_at(cell)
	if ally != null and ally.side == _player.side and ally.is_dying():
		return HelpAction.new(_player, ally)
	var shown := enemy_token_at(cell)
	# Agripper ou Pousser : seulement un ennemi qu'on voit.
	if _weapon.is_unarmed() and _unarmed_mode != WeaponDef.UNARMED_STRIKE and shown != null:
		var mode := (
			UnarmedStrikeAction.Mode.GRAPPLE
			if _unarmed_mode == UnarmedStrikeAction.GRAPPLE_ID
			else UnarmedStrikeAction.Mode.SHOVE
		)
		return UnarmedStrikeAction.new(_player, shown, mode)
	if shown != null and not Stealth.is_hidden_from(state, shown, _player):
		return _off_hand_or(AttackAction.new(_player, shown, _weapon))
	var hidden_enemy := not Stealth.hidden_enemies_of(state, _player).is_empty()
	if shown != null or (hidden_enemy and Input.is_key_pressed(KEY_SHIFT)):
		return _off_hand_or(AttackAction.at_cell(_player, cell, _weapon))
	return MoveAction.new(_player, cell)


## Action déjà utilisée : la même attaque, de la main libre (propriété
## Light), avec l'arme choisie si elle convient, sinon la première autre
## arme Légère possible. Sinon `attack`, refusée avec sa raison.
func _off_hand_or(attack: AttackAction) -> AttackAction:
	if not state.action_used or state.light_attack_weapon == null:
		return attack
	var candidates: Array[WeaponDef] = [_weapon]
	candidates.append_array(_player.weapons)
	var first: AttackAction = null
	for weapon in candidates:
		var off_hand := AttackAction.new(_player, attack.target, weapon)
		off_hand.cell = attack.cell
		off_hand.off_hand = true
		if first == null:
			first = off_hand
		if off_hand.validate(state).is_empty():
			return off_hand
	return first


## Ennemi vivant dont le pion est affiché sur cette case (éventuellement à
## sa dernière position connue, s'il est caché), ou `null`.
func enemy_token_at(cell: Vector2i) -> Combatant:
	for combatant: Combatant in _tokens:
		if combatant.side != _player.side and not combatant.is_dead and _tokens[combatant].cell == cell:
			return combatant
	return null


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
	_clear_hover()
	_clear_action_preview()
	_refresh()
	var picked := -1
	var when := -1
	var response: StringName = &""
	var charges := 0
	var no_icons: Array[Texture2D] = []
	while true:
		_set_hint(Texts.READY_RESPONSE_PROMPT)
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
			_set_hint(Texts.READY_MOVE_PROMPT)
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
			_set_hint(Texts.READY_MAGIC_PROMPT)
			var count_picked := await _command_bar.choose(charge_labels, no_icons, Texts.CHOICE_BACK)
			if count_picked < 0:
				continue
			charges = count_picked + 1
			chosen_label = charge_labels[count_picked]
		_set_hint(PromptTexts.ready_trigger_prompt(chosen_label))
		when = await _command_bar.choose(triggers, no_icons, Texts.CHOICE_BACK)
		if when >= 0:
			break
	_set_hint("")
	_busy = was_busy
	_refresh()
	if picked >= 0 and when >= 0:
		var ready := ReadyAction.new(_player, response, ReadyAction.TRIGGERS[when], weapon, mode, charges)
		var reason := ready.validate(state)
		if reason.is_empty():
			_perform(ready)
		else:
			_set_hint(Texts.reason(reason), true)


func is_player_turn() -> bool:
	return not _busy and not state.is_over and state.active() == _player


## Service (voir CombatSession.clear_action_preview).
func _clear_action_preview() -> void:
	session.clear_action_preview.call()


## Service (voir CombatSession.clear_hover).
func _clear_hover(clear_hint: bool = true) -> void:
	session.clear_hover.call(clear_hint)


## Service (voir CombatSession.token_cells).
func _token_cells(combatants: Array[Combatant]) -> Array[Vector2i]:
	return session.token_cells.call(combatants)
