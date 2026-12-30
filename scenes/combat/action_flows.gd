## Parcours des actions du joueur : bouton pressé, clic sur le plateau, et
## les actions en plusieurs temps (Magie et Lancer un sort, et leurs
## fléchettes, Aider, Étudier, Potion,
## Influencer, Interagir, Préparer). Nœud enfant de la scène : il lit
## l'état partagé (CombatSession) et fait jouer les actions par le
## contrôleur ; c'est le moteur (rules/) qui les valide.
class_name ActionFlows
extends Node

## Émis quand le joueur choisit la case d'un déplacement préparé
## (CombatState.NO_CELL : il reste où il est).
signal ready_cell_picked(cell: Vector2i)

## Préparer : la réponse « Se déplacer… » regroupe ces trois-là.
const READY_MOVE_GROUP := &"ready_move_group"
## Ligne d'aide de chaque mode qui attend une créature désignée d'un clic.
const TARGETING_HINTS: Dictionary[CombatSession.TargetingMode, String] = {
	CombatSession.TargetingMode.HELP: Texts.HELP_ARMED_HINT,
	CombatSession.TargetingMode.STUDY: Texts.STUDY_ARMED_HINT,
	CombatSession.TargetingMode.INFLUENCE: Texts.INFLUENCE_ARMED_HINT,
	CombatSession.TargetingMode.POTION: Texts.POTION_ARMED_HINT,
	CombatSession.TargetingMode.DIVINE_SPARK: Texts.DIVINE_SPARK_ARMED_HINT,
}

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


func on_action_pressed(id: StringName) -> void:
	if not PlayerOptions.is_player_turn(session):
		return
	# Une autre action quitte la visée en cours : son clic ne doit pas
	# avaler le suivant.
	stop_aiming()
	if id == InteractAction.ID or id == InteractAction.PICK_UP_ID:
		var possible := (
			PlayerOptions.interactions(session) if id == InteractAction.ID else PlayerOptions.pick_ups(session)
		)
		if possible.size() == 1:
			controller.try_action(possible[0])
		elif possible.size() > 1:
			var options: PackedStringArray = []
			for action in possible:
				options.append(PromptTexts.hand_step_option(action.step))
			var picked := await decision_prompt.ask_choice(Texts.INTERACT_PROMPT, options, true)
			if picked >= 0:
				controller.try_action(possible[picked])
		else:
			hud.set_hint(Texts.reason(PlayerOptions.action_from_factory(session, id).validate(session.state)), true)
		return
	if id == ReadyAction.ID:
		if PlayerOptions.action_from_factory(session, id).validate(session.state).is_empty():
			await _choose_ready()
		else:
			hud.set_hint(Texts.reason(PlayerOptions.action_from_factory(session, id).validate(session.state)), true)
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
			_aim_or_explain(
				not urged.is_empty(), CombatSession.TargetingMode.INFLUENCE, PlayerOptions.influence_for_button(session)
			)
		return
	if id == StudyAction.ID:
		# Un seul ennemi à étudier : on l'étudie. Sinon, on le désigne.
		var studies := PlayerOptions.study_targets(session)
		if studies.size() == 1:
			controller.try_action(studies[0])
		else:
			_aim_or_explain(
				not studies.is_empty(), CombatSession.TargetingMode.STUDY, PlayerOptions.study_for_button(session)
			)
		return
	if id == PotionAction.ID:
		# Seul à pouvoir la boire : il la boit. Sinon, on désigne qui.
		var drinkers := PlayerOptions.potion_targets(session)
		if drinkers.size() == 1:
			controller.try_action(drinkers[0])
		else:
			_aim_or_explain(
				not drinkers.is_empty(), CombatSession.TargetingMode.POTION, PlayerOptions.potion_for_button(session)
			)
		return
	if id == DivineSparkAction.ID:
		# Soigner ou frapper : la cible se désigne toujours, même seule.
		var probe := PlayerOptions.divine_spark_for_button(session)
		_aim_or_explain(probe.validate(session.state).is_empty(), CombatSession.TargetingMode.DIVINE_SPARK, probe)
		return
	if id == HelpAction.ID:
		# Une seule créature à aider : on l'aide. Sinon, on la désigne.
		var targets := PlayerOptions.help_targets(session)
		if targets.size() == 1:
			await _help(targets[0].target)
		else:
			_aim_or_explain(
				not targets.is_empty(), CombatSession.TargetingMode.HELP, PlayerOptions.help_for_button(session)
			)
		return
	controller.try_action(PlayerOptions.action_from_factory(session, id))


## Une cible à désigner (`possible`) : le prochain clic la donne (`mode`), la
## ligne d'aide le dit. Sinon, la ligne d'aide dit pourquoi `probe` est
## impossible.
func _aim_or_explain(possible: bool, mode: CombatSession.TargetingMode, probe: Action) -> void:
	session.mode = mode if possible else CombatSession.TargetingMode.NONE
	if possible:
		hud.set_hint(TARGETING_HINTS[mode])
	else:
		hud.set_hint(Texts.reason(probe.validate(session.state)), true)


## Magie : les charges se choisissent dans le menu, puis on clique une
## cible par fléchette.
func _choose_magic() -> void:
	var item := MagicAction.magic_item_of(session.player)
	var probe := PlayerOptions.magic_for_button(session)
	var reason := probe.validate(session.state)
	if not reason.is_empty() and reason != Action.INVALID_CHOICE:
		hud.set_hint(Texts.reason(reason), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for charges in range(1, MagicAction.max_charges(session.player, item) + 1):
		labels.append(PromptTexts.magic_charges_option(charges, MagicAction.darts_for(item, charges)))
	var was_busy := session.busy
	session.busy = true
	hover_preview.clear_hover()
	action_bar.clear_action_preview()
	hud.refresh()
	hud.set_hint(PromptTexts.magic_prompt(session.player.quantity_of(item.id)))
	var picked := await session.command_menu.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	session.busy = was_busy
	hud.refresh()
	if picked < 0:
		hud.set_hint("")
		return
	_start_aiming(null, picked + 1)


## Ligne d'un sort de la page Sorts : on clique une cible par fléchette.
## Refusé (plus d'emplacement, pas de main libre), la ligne d'aide dit
## pourquoi.
func on_spell_pressed(spell: SpellDef) -> void:
	if not PlayerOptions.is_player_turn(session):
		return
	stop_aiming()
	var reason := PlayerOptions.spell_for_button(session, spell).validate(session.state)
	if not reason.is_empty() and reason != Action.INVALID_CHOICE:
		hud.set_hint(Texts.reason(reason), true)
		return
	if spell.has_area():
		_start_area(spell)
		return
	_start_aiming(spell, 0)


## Visée d'un sort de zone : la case survolée donne sa direction (voir
## HoverPreview), le clic le lance.
func _start_area(spell: SpellDef) -> void:
	session.mode = CombatSession.TargetingMode.AREA
	session.magic_spell = spell
	session.board.tracks_corners = spell.has_area_effect()
	hud.set_hint((Texts.SPHERE_AIM_HINT if spell.has_area_effect() else Texts.AREA_AIM_HINT) % spell.display_name)


## Lance le sort de zone vers la case cliquée (une sphère : centrée sur le
## coin le plus proche du pointeur) ; un clic sur soi annule.
func _cast_area(cell: Vector2i) -> void:
	var direction := Area.direction_toward(session.player.cell, cell)
	var spell := session.magic_spell
	var point := session.board.corner_toward(cell)
	stop_aiming()
	if spell.has_area_effect():
		if cell != session.player.cell:
			controller.try_action(CastSpellAction.centered_on(session.player, spell, point, session.metamagic))
		return
	if direction == Vector2i.ZERO:
		return
	var none: Array[Combatant] = []
	controller.try_action(CastSpellAction.new(session.player, spell, none, direction, session.metamagic))


## Visée des fléchettes de Projectile magique : `spell` lancé avec un
## emplacement, ou la baguette (`spell` nul) avec `charges`.
func _start_aiming(spell: SpellDef, charges: int) -> void:
	session.mode = CombatSession.TargetingMode.MAGIC
	session.magic_spell = spell
	session.magic_charges = charges
	session.magic_targets.clear()
	hud.set_hint(
		HudTexts.magic_aim_hint(
			PlayerOptions.aimed_spell(session), session.magic_targets, PlayerOptions.aimed_darts(session)
		)
	)
	session.board.aim_cells = PlayerOptions.token_cells(session, _magic_candidates())


## Créatures que les fléchettes peuvent viser maintenant. Les soins
## peuvent viser le lanceur, et n'entourent que les alliés blessés ou à
## terre : on peut soigner un ennemi, mais on ne le propose pas. Bénédiction
## entoure les alliés, le lanceur compris, pas encore choisis.
func _magic_candidates() -> Array[Combatant]:
	var found: Array[Combatant] = []
	var spell := PlayerOptions.aimed_spell(session)
	for combatant in session.state.combatants:
		if spell.is_healing():
			if combatant.side != session.player.side or combatant.hp >= combatant.definition.max_hp:
				continue
		elif spell.has_target_effect():
			if combatant.side != session.player.side or session.magic_targets.has(combatant):
				continue
		elif combatant == session.player:
			continue
		if CastSpellAction.validate_target(session.state, session.player, spell, combatant).is_empty():
			found.append(combatant)
	return found


## Une fléchette de plus sur la créature de cette case ; toutes visées, le
## sort part. Un clic sans cible possible annule. Bénédiction vise des
## créatures différentes : recliquer une créature déjà choisie la retire.
func _aim_dart(cell: Vector2i) -> void:
	var target := session.state.combatant_at(cell)
	var spell := PlayerOptions.aimed_spell(session)
	if target != null and spell.has_target_effect() and session.magic_targets.has(target):
		session.magic_targets.erase(target)
		hud.set_hint(HudTexts.magic_aim_hint(spell, session.magic_targets, PlayerOptions.aimed_darts(session)))
		session.board.aim_cells = PlayerOptions.token_cells(session, _magic_candidates())
		return
	if target == null or not _magic_candidates().has(target):
		stop_aiming()
		return
	session.magic_targets.append(target)
	var darts := PlayerOptions.aimed_darts(session)
	# Bénédiction part aussi quand il ne reste plus personne à bénir.
	var more := not spell.has_target_effect() or not _magic_candidates().is_empty()
	if session.magic_targets.size() < darts and more:
		hud.set_hint(HudTexts.magic_aim_hint(spell, session.magic_targets, darts))
		session.board.aim_cells = PlayerOptions.token_cells(session, _magic_candidates())
		return
	var cast: Action
	if session.magic_spell != null:
		cast = CastSpellAction.new(
			session.player, session.magic_spell, session.magic_targets.duplicate(), Vector2i.ZERO, session.metamagic
		)
	else:
		var item := MagicAction.magic_item_of(session.player)
		cast = MagicAction.new(session.player, item, session.magic_charges, session.magic_targets.duplicate())
	stop_aiming()
	controller.try_action(cast)


## Influence `target` : la façon (Intimider ou Persuader) se choisit dans la
## menu de commandes.
func _influence(target: Combatant) -> void:
	var options := PlayerOptions.influences(session, target)
	if options.is_empty():
		hud.set_hint(
			Texts.reason(
				InfluenceAction.new(session.player, target, InfluenceAction.SKILLS[0]).validate(session.state)
			),
			true
		)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for option in options:
		labels.append(PromptTexts.influence_option(option.skill, session.player.definition.skill_bonus(option.skill)))
	var was_busy := session.busy
	session.busy = true
	hover_preview.clear_hover()
	action_bar.clear_action_preview()
	hud.refresh()
	hud.set_hint(PromptTexts.influence_prompt(target))
	var picked := await session.command_menu.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	hud.set_hint("")
	session.busy = was_busy
	hud.refresh()
	if picked >= 0:
		controller.try_action(options[picked])


## Aide `target` : un ennemi ou un mourant directement, un allié debout
## après le choix de la compétence, dans le menu de commandes.
func _help(target: Combatant) -> void:
	var direct := HelpAction.new(session.player, target)
	if direct.validate(session.state).is_empty():
		controller.try_action(direct)
		return
	var assists := PlayerOptions.assists(session, target)
	if assists.is_empty():
		hud.set_hint(Texts.reason(direct.validate(session.state)), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for assist in assists:
		labels.append(Texts.SKILL_NAMES[assist.skill])
	var was_busy := session.busy
	session.busy = true
	hover_preview.clear_hover()
	action_bar.clear_action_preview()
	hud.refresh()
	hud.set_hint(PromptTexts.assist_prompt(target))
	var picked := await session.command_menu.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	hud.set_hint("")
	session.busy = was_busy
	hud.refresh()
	if picked >= 0:
		controller.try_action(assists[picked])


## Option « Assommer » de la page Attaquer : une intention, enregistrée comme
## un choix. Bascule l'intention du personnage (action gratuite).
## Une option de Métamagie (page Sorts) : choisie pour le prochain sort,
## ou oubliée si on la presse de nouveau.
func on_metamagic_pressed(option: StringName) -> void:
	if not PlayerOptions.is_player_turn(session):
		return
	stop_aiming()
	session.metamagic = &"" if session.metamagic == option else option
	hud.refresh()
	if not session.metamagic.is_empty():
		hud.set_hint(Texts.METAMAGIC_ARMED_HINT % Texts.METAMAGIC_NAMES[option])


func on_knock_out_pressed() -> void:
	if PlayerOptions.is_player_turn(session):
		controller.try_action(SetLethalAction.new(session.player, not session.player.lethal))


## Fin de tour (bouton ou Espace). Hors du tour du joueur, rien ne change :
## un mode de visée ouvert à ce moment-là appartient à une question en cours
## (la case d'une action préparée), qui attend toujours son clic.
func on_end_turn_pressed() -> void:
	if not PlayerOptions.is_player_turn(session):
		return
	stop_aiming()
	controller.try_action(EndTurnAction.new(session.player))


## Quitte la visée en cours (Aider, Étudier, Influencer, Magie, un sort) :
## le mode, le sort, les charges et les fléchettes choisies, leurs anneaux,
## la zone et la ligne d'aide.
## Jamais la case d'une action préparée : elle appartient à une question en
## cours, qui attend son clic.
func stop_aiming() -> void:
	if session.mode == CombatSession.TargetingMode.NONE or session.mode == CombatSession.TargetingMode.READY_CELL:
		return
	session.mode = CombatSession.TargetingMode.NONE
	session.magic_spell = null
	session.magic_charges = 0
	session.magic_targets.clear()
	session.board.aim_cells = []
	session.board.area_cells = []
	session.board.tracks_corners = false
	hud.set_hint("")


func on_cell_clicked(cell: Vector2i) -> void:
	if session.mode == CombatSession.TargetingMode.READY_CELL:
		ready_cell_picked.emit(cell)
		return
	if not PlayerOptions.is_player_turn(session):
		return
	var mode := session.mode
	if mode == CombatSession.TargetingMode.MAGIC:
		_aim_dart(cell)
		return
	if mode == CombatSession.TargetingMode.AREA:
		_cast_area(cell)
		return
	if mode != CombatSession.TargetingMode.NONE:
		session.mode = CombatSession.TargetingMode.NONE
	match mode:
		CombatSession.TargetingMode.INFLUENCE:
			var urged := PlayerOptions.enemy_token_at(session, cell)
			if urged != null:
				await _influence(urged)
			else:
				hud.set_hint("")
			return
		CombatSession.TargetingMode.STUDY:
			var studied := PlayerOptions.enemy_token_at(session, cell)
			if studied != null:
				controller.try_action(StudyAction.new(session.player, studied))
			else:
				hud.set_hint("")
			return
		CombatSession.TargetingMode.POTION:
			var drinker := session.state.combatant_at(cell)
			var potion := PotionAction.potion_of(session.player)
			if drinker != null and potion != null:
				controller.try_action(PotionAction.new(session.player, potion, drinker))
			else:
				hud.set_hint("")
			return
		CombatSession.TargetingMode.DIVINE_SPARK:
			var aimed := session.state.combatant_at(cell)
			if aimed != null:
				controller.try_action(DivineSparkAction.new(session.player, aimed))
			else:
				hud.set_hint("")
			return
		CombatSession.TargetingMode.HELP:
			var occupant := session.state.combatant_at(cell)
			if occupant != null and not Stealth.is_hidden_from(session.state, occupant, session.player):
				await _help(occupant)
			else:
				hud.set_hint("")
			return
	var action := PlayerOptions.action_for_cell(session, cell)
	if action != null:
		controller.try_action(action)


## Préparer, en deux étapes dans le menu de commandes (le plateau reste
## visible) : la réponse (l'attaque avec l'arme choisie, se déplacer, une
## action), puis le déclencheur. Échap : l'étape d'avant, ou renoncer.
func _choose_ready() -> void:
	var weapon := session.weapon if session.weapon != null else WeaponDef.unarmed_strike()
	var mode := session.unarmed_mode if weapon.is_unarmed() else &""
	var responses: Array[StringName] = [AttackAction.ID]
	var labels: PackedStringArray = [PromptTexts.ready_attack_option(weapon, mode)]
	var icons: Array[Texture2D] = [Icons.of_attack(weapon, mode)]
	# Les trois déplacements : une seule réponse, précisée ensuite.
	responses.append(READY_MOVE_GROUP)
	labels.append(Texts.READY_MOVE_GROUP)
	icons.append(Icons.of(MoveAction.ID))
	var wand := MagicAction.magic_item_of(session.player)
	# Le sort de chaque réponse « Lancer un sort » (un par sort préparé), nul
	# pour les autres.
	var ready_spells: Array[SpellDef] = [null, null]
	for id in ReadyAction.available_responses(session.state, session.player):
		if id == AttackAction.ID or id in ReadyAction.MOVES:
			continue
		var spells: Array[SpellDef] = [null]
		if id == CastSpellAction.ID:
			spells = ReadyAction.ready_spells(session.state, session.player)
		for spell in spells:
			responses.append(id)
			labels.append(Texts.READY_RESPONSE_NAMES[id] if spell == null else spell.display_name)
			icons.append(Icons.of(id) if Icons.has_icon(id) else null)
			ready_spells.append(spell)
	# Pendant la question, le plateau ne répond plus aux clics.
	var was_busy := session.busy
	session.busy = true
	hover_preview.clear_hover()
	action_bar.clear_action_preview()
	hud.refresh()
	var picked := -1
	var when := -1
	var response: StringName = &""
	var charges := 0
	var spell: SpellDef = null
	var no_icons: Array[Texture2D] = []
	while true:
		hud.set_hint(Texts.READY_RESPONSE_PROMPT)
		picked = await session.command_menu.choose(labels, icons, Texts.CHOICE_CANCEL)
		if picked < 0:
			break
		response = responses[picked]
		spell = ready_spells[picked]
		var chosen_label := labels[picked]
		charges = 0
		if response == READY_MOVE_GROUP:
			# Se déplacer, Foncer ou Se désengager.
			var move_labels: PackedStringArray = []
			var move_icons: Array[Texture2D] = []
			for id in ReadyAction.MOVES:
				move_labels.append(Texts.READY_RESPONSE_NAMES[id])
				move_icons.append(Icons.of(id) if Icons.has_icon(id) else null)
			hud.set_hint(Texts.READY_MOVE_PROMPT)
			var move := await session.command_menu.choose(move_labels, move_icons, Texts.CHOICE_BACK)
			if move < 0:
				continue
			response = ReadyAction.MOVES[move]
			chosen_label = move_labels[move]
		elif response == MagicAction.ID:
			# Le sort se lance maintenant : combien de charges ?
			var charge_labels: PackedStringArray = []
			for count in range(1, MagicAction.max_charges(session.player, wand) + 1):
				charge_labels.append(PromptTexts.magic_charges_option(count, MagicAction.darts_for(wand, count)))
			hud.set_hint(Texts.READY_MAGIC_PROMPT)
			var count_picked := await session.command_menu.choose(charge_labels, no_icons, Texts.CHOICE_BACK)
			if count_picked < 0:
				continue
			charges = count_picked + 1
			chosen_label = charge_labels[count_picked]
		# « À portée » : celle du sort préparé s'il a un jet d'attaque, sinon
		# celle de l'arme (voir ReadiedPlan.range_weapon).
		var range_weapon := spell.as_weapon() if spell != null and spell.has_attack_roll() else weapon
		var triggers: PackedStringArray = []
		for trigger: StringName in ReadyAction.TRIGGERS:
			triggers.append(PromptTexts.ready_trigger_option(trigger, range_weapon))
		hud.set_hint(PromptTexts.ready_trigger_prompt(chosen_label))
		when = await session.command_menu.choose(triggers, no_icons, Texts.CHOICE_BACK)
		if when >= 0:
			break
	hud.set_hint("")
	session.busy = was_busy
	hud.refresh()
	if picked >= 0 and when >= 0:
		var ready := ReadyAction.new(session.player, response, ReadyAction.TRIGGERS[when], weapon, mode, charges, spell)
		var reason := ready.validate(session.state)
		if reason.is_empty():
			controller.try_action(ready)
		else:
			hud.set_hint(Texts.reason(reason), true)
