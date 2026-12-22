## Ce que le joueur peut faire maintenant, lu dans l'état partagé de la scène
## (CombatSession) : est-ce son tour, l'action d'un clic sur une case, les
## gestes et les cibles possibles des boutons du menu. Des lectures
## seules : aucune ne change l'état ni ne touche à l'affichage, et c'est le
## moteur (rules/) qui valide chaque action.
##
## Les fonctions sont statiques et reçoivent la session : PlayerOptions ne
## garde aucune référence, si bien que la session et ses composants ne
## forment pas de cycle (un RefCounted pris dans un cycle n'est jamais
## libéré).
##
## Note Godot : une fonction `static` s'appelle sur la classe elle-même
## (`PlayerOptions.interactions(session)`), sans instance, comme une méthode
## de classe en Ruby (`def self.interactions`).
class_name PlayerOptions
extends RefCounted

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


## Le joueur a-t-il la main : rien ne se joue, le combat continue, et c'est le
## tour du personnage commandé ?
static func is_player_turn(session: CombatSession) -> bool:
	return not session.busy and not session.state.over and session.state.active() == session.player


## L'arme avec laquelle attaquer : celle qui est choisie tant qu'elle peut
## servir ; sinon (plus de javelots) l'arme de corps à corps, ou à défaut la
## première arme utilisable ; sans aucune (ses deux dagues lancées), la
## frappe à mains nues.
static func usable_weapon(session: CombatSession) -> WeaponDef:
	var player := session.player
	if session.weapon != null and AttackAction.is_weapon_available(session.state, player, session.weapon):
		return session.weapon
	var melee := player.melee_weapon()
	if melee != null:
		return melee
	for weapon in player.weapons():
		if AttackAction.is_weapon_available(session.state, player, weapon):
			return weapon
	return WeaponDef.unarmed_strike()


## Cases des ennemis que le personnage commandé peut attaquer maintenant,
## avec l'arme ou l'option à mains nues choisie. Aucune hors de son tour.
static func attackable_cells(session: CombatSession) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not is_player_turn(session):
		return cells
	for enemy in session.state.living_enemies_of(session.player):
		var cell := session.tokens[enemy].cell
		var action := action_for_cell(session, cell)
		if (action is AttackAction or action is UnarmedStrikeAction) and action.validate(session.state).is_empty():
			cells.append(cell)
	return cells


## Le tour est-il épuisé : action utilisée, plus de déplacement, personne
## à attaquer (`attackable`, voir attackable_cells), ni Fougue pour une action
## de plus, ni Ruse pour foncer encore ?
static func has_nothing_left(session: CombatSession, attackable: Array[Vector2i]) -> bool:
	return (
		is_player_turn(session)
		and session.state.action_used
		and session.state.movement_left == 0
		and attackable.is_empty()
		and not ActionSurgeAction.new(session.player).validate(session.state).is_empty()
		and not StandardAction.new(session.player, StandardAction.DASH, true).validate(session.state).is_empty()
	)


## L'action que propose le bouton `id` (voir CombatSession.action_factories).
static func action_from_factory(session: CombatSession, id: StringName) -> Action:
	return session.action_factories[id].call()


## Une capacité (Ruse) permet-elle de prendre cette action par l'action
## bonus, encore libre ? Le bouton la prend alors ainsi, et garde l'action
## du tour.
static func is_bonus_action_first(session: CombatSession, id: StringName) -> bool:
	return not session.state.bonus_action_used and Features.allows_bonus_action(session.player, id)


## Gestes possibles avec le bouton Interagir : sortir un objet rangé,
## ranger un objet tenu, ramasser un objet à portée de main.
static func interactions(session: CombatSession) -> Array[InteractAction]:
	var state := session.state
	var player := session.player
	var found: Array[InteractAction] = []
	var candidates: Array[InteractAction] = []
	for item in player.items:
		candidates.append(InteractAction.draw(player, item))
	var stowable: Array[ItemDef] = []
	for item in player.held:
		if not stowable.has(item):
			stowable.append(item)
			candidates.append(InteractAction.stow(player, item))
	var offered: Dictionary[String, bool] = {}
	for ground_item in GroundItems.items_in_reach(state, player):
		var key := "%s %s" % [ground_item.item.id, ground_item.cell]
		if not offered.has(key):
			offered[key] = true
			candidates.append(InteractAction.pick_up(player, ground_item.item.id, ground_item.cell))
	for action in candidates:
		if action.validate(state).is_empty():
			found.append(action)
	return found


## Pour le bouton Interagir : un geste possible s'il y en a, sinon un
## ramassage sans objet, refusé avec sa raison.
static func interaction_for_button(session: CombatSession) -> Action:
	var possible := interactions(session)
	if not possible.is_empty():
		return possible[0]
	var player := session.player
	return InteractAction.new(player, HandStep.new(HandStep.Kind.PICK_UP, null, player.cell))


## Ramassages possibles maintenant (un objet à portée de main).
static func pick_ups(session: CombatSession) -> Array[InteractAction]:
	var found: Array[InteractAction] = []
	for action in interactions(session):
		if action.step.kind == HandStep.Kind.PICK_UP:
			found.append(action)
	return found


## Pour le bouton Ramasser : un ramassage possible s'il y en a, sinon celui
## d'un objet à portée, refusé avec sa raison (interaction déjà faite…).
static func pick_up_for_button(session: CombatSession) -> Action:
	var possible := pick_ups(session)
	if not possible.is_empty():
		return possible[0]
	var player := session.player
	var in_reach := GroundItems.items_in_reach(session.state, player)
	if not in_reach.is_empty():
		return InteractAction.pick_up(player, in_reach[0].item.id, in_reach[0].cell)
	return InteractAction.new(player, HandStep.new(HandStep.Kind.PICK_UP, null, player.cell))


## Pour le bouton Lâcher prise : la première créature agrippée, ou aucune
## (refusé avec sa raison).
static func release_for_button(session: CombatSession) -> Action:
	var held := Grappling.grappled_by(session.state, session.player)
	return ReleaseGrappleAction.new(session.player, held[0] if not held.is_empty() else null)


## Pour le bouton Magie : une action valide (une charge, toutes les
## fléchettes sur le premier ennemi possible) s'il y en a une, sinon une
## action refusée avec sa raison.
static func magic_for_button(session: CombatSession) -> Action:
	var state := session.state
	var player := session.player
	var item := MagicAction.magic_item_of(player)
	var targets: Array[Combatant] = []
	if item == null:
		return MagicAction.new(player, item, 1, targets)
	for enemy in state.living_enemies_of(player):
		if MagicAction.validate_target(state, player, item, enemy).is_empty():
			for i in MagicAction.darts_for(item, 1):
				targets.append(enemy)
			break
	return MagicAction.new(player, item, 1, targets)


## Pour la ligne d'un sort : une action valide (toutes les fléchettes, ou
## le jet d'attaque, sur le premier ennemi possible ; une direction pour un
## sort de zone ; des soins sur la première créature possible, soi-même
## d'abord) s'il y en a une, sinon une action refusée avec sa raison.
static func spell_for_button(session: CombatSession, spell: SpellDef) -> CastSpellAction:
	var state := session.state
	var player := session.player
	# Sommeil : centré sur un coin de sa case, le sort se lance toujours ;
	# le vrai centre se choisit ensuite.
	if spell.has_area_effect():
		return CastSpellAction.centered_on(player, spell, player.cell, session.metamagic)
	if spell.has_area():
		var none: Array[Combatant] = []
		return CastSpellAction.new(player, spell, none, Area.DIRECTIONS[0], session.metamagic)
	if spell.is_healing():
		var patient: Combatant = player
		var candidates: Array[Combatant] = [player]
		candidates.append_array(state.combatants)
		for combatant in candidates:
			if CastSpellAction.validate_target(state, player, spell, combatant).is_empty():
				patient = combatant
				break
		var single: Array[Combatant] = [patient]
		return CastSpellAction.new(player, spell, single, Vector2i.ZERO, session.metamagic)
	# Bénédiction : le lanceur se vise toujours lui-même ; les autres cibles
	# se choisissent ensuite (#182 : trois fois le même ennemi, refusé, la
	# grisait).
	if spell.has_target_effect():
		var caster_only: Array[Combatant] = [player]
		return CastSpellAction.new(player, spell, caster_only, Vector2i.ZERO, session.metamagic)
	var targets: Array[Combatant] = []
	for enemy in state.living_enemies_of(player):
		if CastSpellAction.validate_target(state, player, spell, enemy).is_empty():
			for i in CastSpellAction.targets_for(spell):
				targets.append(enemy)
			break
	return CastSpellAction.new(player, spell, targets, Vector2i.ZERO, session.metamagic)


## Le sort visé en mode MAGIC : celui de l'emplacement, ou celui de la
## baguette.
static func aimed_spell(session: CombatSession) -> SpellDef:
	if session.magic_spell != null:
		return session.magic_spell
	return MagicAction.magic_item_of(session.player).spell


## Fléchettes à viser en mode MAGIC (une seule cible pour un jet
## d'attaque).
static func aimed_darts(session: CombatSession) -> int:
	if session.magic_spell != null:
		return CastSpellAction.targets_for(session.magic_spell)
	return MagicAction.darts_for(MagicAction.magic_item_of(session.player), session.magic_charges)


## Façons possibles d'influencer `target` maintenant (Intimidation,
## Persuasion).
static func influences(session: CombatSession, target: Combatant) -> Array[InfluenceAction]:
	var found: Array[InfluenceAction] = []
	for skill in InfluenceAction.SKILLS:
		var influence := InfluenceAction.new(session.player, target, skill)
		if influence.validate(session.state).is_empty():
			found.append(influence)
	return found


## Ennemis que l'on peut influencer maintenant.
static func influence_targets(session: CombatSession) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for enemy in session.state.living_enemies_of(session.player):
		if not influences(session, enemy).is_empty():
			found.append(enemy)
	return found


## Pour le bouton Influencer : une action valide s'il y en a, sinon une
## action refusée avec sa raison (personne ne cèdera, action prise…).
static func influence_for_button(session: CombatSession) -> Action:
	var state := session.state
	var player := session.player
	for enemy in influence_targets(session):
		return influences(session, enemy)[0]
	for enemy in state.living_enemies_of(player):
		if Targeting.can_see(state, player, enemy) and not enemy.is_down():
			return InfluenceAction.new(player, enemy, InfluenceAction.SKILLS[0])
	return InfluenceAction.new(player, null, InfluenceAction.SKILLS[0])


## Actions Étudier possibles maintenant : un ennemi en vue par type de
## monstre encore inconnu.
static func study_targets(session: CombatSession) -> Array[StudyAction]:
	var found: Array[StudyAction] = []
	var kinds: Array[StringName] = []
	for enemy in session.state.living_enemies_of(session.player):
		var study := StudyAction.new(session.player, enemy)
		if not kinds.has(enemy.definition.id) and study.validate(session.state).is_empty():
			kinds.append(enemy.definition.id)
			found.append(study)
	return found


## Étincelles divines possibles maintenant, une par créature à viser.
static func divine_spark_targets(session: CombatSession) -> Array[DivineSparkAction]:
	var found: Array[DivineSparkAction] = []
	for combatant in session.state.combatants:
		var spark := DivineSparkAction.new(session.player, combatant)
		if spark.validate(session.state).is_empty():
			found.append(spark)
	return found


## Pour le bouton Étincelle divine : une action valide s'il y en a, sinon
## une action refusée avec sa raison (action prise, plus d'utilisation…).
static func divine_spark_for_button(session: CombatSession) -> Action:
	var sparks := divine_spark_targets(session)
	return sparks[0] if not sparks.is_empty() else DivineSparkAction.new(session.player, null)


## Pour le bouton Étudier : une action valide s'il y en a, sinon une
## action refusée avec sa raison (action prise, tous connus…).
static func study_for_button(session: CombatSession) -> Action:
	var studies := study_targets(session)
	if not studies.is_empty():
		return studies[0]
	for enemy in session.state.living_enemies_of(session.player):
		if Targeting.can_see(session.state, session.player, enemy):
			return StudyAction.new(session.player, enemy)
	return StudyAction.new(session.player, null)


## Potions possibles maintenant, une par créature qui peut la boire : soi,
## puis les créatures vivantes au contact.
static func potion_targets(session: CombatSession) -> Array[PotionAction]:
	var found: Array[PotionAction] = []
	var potion := PotionAction.potion_of(session.player)
	if potion == null:
		return found
	for combatant in session.state.combatants:
		var action := PotionAction.new(session.player, potion, combatant)
		if action.validate(session.state).is_empty():
			if combatant == session.player:
				found.push_front(action)
			else:
				found.append(action)
	return found


## Pour le bouton Potion : soi s'il le peut, sinon une action refusée avec
## sa raison (action bonus prise, plus de potion).
static func potion_for_button(session: CombatSession) -> Action:
	return PotionAction.new(session.player, PotionAction.potion_of(session.player), session.player)


## Actions Aider possibles maintenant, une par créature : distraire un
## ennemi ou stabiliser un mourant au contact, ou aider un allié en vue à
## un test (avec la première compétence possible).
static func help_targets(session: CombatSession) -> Array[HelpAction]:
	var found: Array[HelpAction] = []
	for combatant in session.state.combatants:
		if combatant == session.player:
			continue
		var help := HelpAction.new(session.player, combatant)
		if help.validate(session.state).is_empty():
			found.append(help)
			continue
		var possible := assists(session, combatant)
		if not possible.is_empty():
			found.append(possible[0])
	return found


## Aider à un test : une action par compétence de l'aidant que l'allié
## peut utiliser en combat (ASSIST_SKILLS), dans cet ordre.
static func assists(session: CombatSession, ally: Combatant) -> Array[HelpAction]:
	var found: Array[HelpAction] = []
	for skill in ASSIST_SKILLS:
		var assist := HelpAction.assist(session.player, ally, skill)
		if assist.validate(session.state).is_empty():
			found.append(assist)
	return found


## Pour le bouton Aider : une action valide s'il y en a, sinon une action
## sans cible, refusée avec sa raison (action déjà prise, personne à aider).
static func help_for_button(session: CombatSession) -> Action:
	var targets := help_targets(session)
	return targets[0] if not targets.is_empty() else HelpAction.new(session.player, null)


## Ce que fait un clic sur une case, d'après ce que le joueur voit :
## attaquer l'ennemi affiché, attaquer à l'aveugle la dernière position
## connue d'un ennemi caché (ou toute case avec Maj), sinon s'y déplacer.
static func action_for_cell(session: CombatSession, cell: Vector2i) -> Action:
	var state := session.state
	var player := session.player
	var weapon := session.weapon
	if cell == player.cell:
		return null
	# Un allié mourant au contact : on le stabilise (action Aider).
	var ally := state.combatant_at(cell)
	if ally != null and ally.side == player.side and ally.is_dying():
		return HelpAction.new(player, ally)
	var shown := enemy_token_at(session, cell)
	# Agripper ou Pousser : seulement un ennemi qu'on voit.
	if weapon.is_unarmed() and session.unarmed_mode != WeaponDef.UNARMED_STRIKE and shown != null:
		return UnarmedStrikeAction.new(player, shown, UnarmedStrikeAction.mode_of(session.unarmed_mode))
	if shown != null and not Stealth.is_hidden_from(state, shown, player):
		return _off_hand_or(session, AttackAction.new(player, shown, weapon))
	var hidden_enemy := not Stealth.hidden_enemies_of(state, player).is_empty()
	if shown != null or (hidden_enemy and Input.is_key_pressed(KEY_SHIFT)):
		return _off_hand_or(session, AttackAction.at_cell(player, cell, weapon))
	return MoveAction.new(player, cell)


## Action déjà utilisée : la même attaque, de la main libre (propriété
## Light), avec l'arme choisie si elle convient, sinon la première autre
## arme Légère possible. Sinon `attack`, refusée avec sa raison.
static func _off_hand_or(session: CombatSession, attack: AttackAction) -> AttackAction:
	var state := session.state
	if not AttackAction.is_off_hand_open(state):
		return attack
	var candidates: Array[WeaponDef] = [session.weapon]
	candidates.append_array(session.player.weapons())
	var first: AttackAction = null
	for weapon in candidates:
		var off_hand := AttackAction.new(session.player, attack.target, weapon)
		off_hand.cell = attack.cell
		off_hand.off_hand = true
		if first == null:
			first = off_hand
		if off_hand.validate(state).is_empty():
			return off_hand
	return first


## Ennemi vivant dont le pion est affiché sur cette case (éventuellement à
## sa dernière position connue, s'il est caché), ou `null`.
static func enemy_token_at(session: CombatSession, cell: Vector2i) -> Combatant:
	for combatant: Combatant in session.tokens:
		if combatant.side != session.player.side and not combatant.dead and session.tokens[combatant].cell == cell:
			return combatant
	return null


## Cases où sont affichés les pions de ces combattants (la dernière position
## connue pour un caché).
static func token_cells(session: CombatSession, combatants: Array[Combatant]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in combatants:
		cells.append(session.tokens[combatant].cell)
	return cells


## Armes de la page Attaquer : celles du personnage, sans ses objets (la
## baguette).
static func attack_weapons(session: CombatSession) -> Array[WeaponDef]:
	return session.player.weapons()
