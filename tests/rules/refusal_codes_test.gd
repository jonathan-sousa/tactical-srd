## Codes de refus : chaque action refuse ce qu'elle ne peut pas faire avec
## le bon code, que la présentation traduit en phrase. Les codes déjà
## vérifiés par la suite d'une action n'y sont pas repris.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _rogue: Combatant


## Guerrier en (0, 0) et Roublard en (0, 2), qui joue en premier ; un gobelin
## au contact du Roublard en (1, 2), un autre au loin en (6, 2).
func before_test() -> void:
	_fight([Vector2i(1, 2), Vector2i(6, 2)])


func after_test() -> void:
	_state.pending = null
	_state.release()


func _fight(goblins: Array[Vector2i], blocked: Array[Vector2i] = []) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblins, blocked)
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [fighter, Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([2, 20, 2, 2]))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	if _state.pending is InitiativeSwapWindow:
		DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	assert_object(_state.active()).is_same(_rogue)


func _goblin(index: int = 0) -> Combatant:
	return _state.combatants[2 + index]


func _item(owner: Combatant, id: StringName) -> ItemDef:
	return owner.item_by_id(id)


func _weapon(owner: Combatant, id: StringName) -> WeaponDef:
	return owner.item_by_id(id) as WeaponDef


## Le Roublard porte la baguette (rangée, 7 charges).
func _wand() -> MagicItemDef:
	var wand := Fixtures.wand_of_magic_missiles()
	Inventory.keep_found(_rogue, wand, 1)
	_rogue.quantities[wand.id] = wand.charges
	return _item(_rogue, wand.id) as MagicItemDef


func _darts_at(target: Combatant) -> Array[Combatant]:
	var targets: Array[Combatant] = [target, target, target]
	return targets


func _assert_refused(action: Action, code: StringName) -> void:
	assert_str(action.validate(_state)).is_equal(code)


func test_attack_refuses_a_dead_target() -> void:
	_goblin().dead = true
	_assert_refused(AttackAction.new(_rogue, _goblin(), _weapon(_rogue, &"shortsword")), Action.TARGET_DEAD)


## Une arme qu'il ne porte pas (celle du Guerrier) : pas d'attaque.
func test_attack_refuses_a_weapon_the_attacker_does_not_carry() -> void:
	_assert_refused(AttackAction.new(_rogue, _goblin(), _weapon(_fighter, &"greatsword")), Action.NO_WEAPON)


## Viser à l'aveugle la case d'un ennemi qu'on voit : il faut l'attaquer
## lui. L'autre gobelin, caché, permet de viser une case.
func test_a_blind_attack_refuses_the_cell_of_a_visible_enemy() -> void:
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _goblin(1), _goblin(1), Effect.Expiry.UNTIL_REMOVED, 20))
	var blind := AttackAction.at_cell(_rogue, _goblin().cell, _weapon(_rogue, &"shortsword"))
	_assert_refused(blind, Action.NO_TARGET)


func test_off_hand_attack_needs_the_bonus_action() -> void:
	# Une attaque à l'épée courte (Légère) a ouvert la main libre ; l'action
	# bonus est déjà prise.
	_state.action_used = true
	_state.light_attack_weapon = _weapon(_rogue, &"shortsword")
	_state.bonus_action_used = true
	var off_hand := AttackAction.new(_rogue, _goblin(), _weapon(_rogue, &"dagger"))
	off_hand.off_hand = true
	_assert_refused(off_hand, Action.BONUS_ACTION_ALREADY_USED)


func test_hide_search_and_influence_need_the_action() -> void:
	_state.action_used = true
	_assert_refused(HideAction.new(_rogue), Action.ACTION_ALREADY_USED)
	_assert_refused(SearchAction.new(_rogue), Action.ACTION_ALREADY_USED)
	_assert_refused(InfluenceAction.new(_rogue, _goblin(), CharacterDef.PERSUASION), Action.ACTION_ALREADY_USED)


func test_interact_needs_an_item() -> void:
	var nothing := InteractAction.new(_rogue, HandStep.new(HandStep.Kind.PICK_UP, null, _rogue.cell))
	_assert_refused(nothing, Action.NOTHING_TO_HANDLE)


func test_drawing_needs_a_stowed_item() -> void:
	# Sa seule épée courte est déjà en main.
	var shortsword := _item(_rogue, &"shortsword")
	_rogue.held.clear()
	_rogue.held.append(shortsword)
	_assert_refused(InteractAction.draw(_rogue, shortsword), Action.NO_WEAPON)


func test_stowing_needs_a_held_item() -> void:
	_rogue.held.clear()
	_assert_refused(InteractAction.stow(_rogue, _item(_rogue, &"shortsword")), Action.NOT_HELD)


func test_picking_up_needs_an_item_on_the_ground() -> void:
	_assert_refused(InteractAction.pick_up(_rogue, &"dagger", Vector2i(1, 3)), Action.NOTHING_TO_PICK_UP)


func test_magic_needs_the_action() -> void:
	var wand := _wand()
	_state.action_used = true
	_assert_refused(MagicAction.new(_rogue, wand, 1, _darts_at(_goblin())), Action.ACTION_ALREADY_USED)


func test_magic_needs_a_carried_magic_item() -> void:
	_assert_refused(MagicAction.new(_rogue, null, 1, _darts_at(_goblin())), Action.NO_WEAPON)
	# Une baguette qu'il n'a pas (relue d'un enregistrement trafiqué, avant
	# la 1.8.2 elle passait).
	var elsewhere := Fixtures.wand_of_magic_missiles()
	_assert_refused(MagicAction.new(_rogue, elsewhere, 1, _darts_at(_goblin())), Action.NO_WEAPON)
	# Baguette lâchée : il ne la porte plus.
	var wand := _wand()
	Inventory.release(_rogue, wand)
	_assert_refused(MagicAction.new(_rogue, wand, 1, _darts_at(_goblin())), Action.NO_WEAPON)


func test_magic_darts_need_a_living_target() -> void:
	var wand := _wand()
	_goblin(1).dead = true
	_assert_refused(MagicAction.new(_rogue, wand, 1, _darts_at(_goblin(1))), Action.NO_TARGET)


func test_a_bonus_action_needs_the_bonus_action() -> void:
	# Le Roublard reçoit Nimble Escape (celle des gobelins) : Se désengager en
	# action bonus, déjà prise.
	Fixtures.add_feature(_rogue.definition, Feature.NIMBLE_ESCAPE)
	_state.bonus_action_used = true
	_assert_refused(StandardAction.new(_rogue, StandardAction.DISENGAGE, true), Action.BONUS_ACTION_ALREADY_USED)


func test_only_dodge_is_readied_as_a_standard_action() -> void:
	# Foncer et Se désengager préparés sont des déplacements (MoveAction).
	var dash := StandardAction.new(_rogue, StandardAction.DASH)
	dash.readied = true
	_assert_refused(dash, Action.INVALID_CHOICE)
	var dodge := StandardAction.new(_rogue, StandardAction.DODGE)
	dodge.readied = true
	assert_str(dodge.validate(_state)).is_empty()


func test_study_needs_a_living_target() -> void:
	_assert_refused(StudyAction.new(_rogue, null), Action.NO_TARGET)
	_goblin(1).dead = true
	_assert_refused(StudyAction.new(_rogue, _goblin(1)), Action.NO_TARGET)


func test_only_one_of_two_damage_rolls_can_be_kept() -> void:
	# Savage Attacker : le Roublard a lancé deux fois ses dégâts.
	var result := AttackResult.new()
	result.attacker = _rogue
	result.target = _goblin()
	result.weapon = _weapon(_rogue, &"shortsword")
	var expression := DiceExpression.new(1, 6)
	var low := DiceRoll.new(expression, [2] as Array[int])
	var high := DiceRoll.new(expression, [5] as Array[int])
	var resume := func(_kept: DiceRoll, _dice: Dice) -> Array[CombatEvent]: return []
	_state.pending = SavageAttackerWindow.new(result, low, high, resume, null)
	_assert_refused(KeepDamageRollAction.new(_rogue, 2), Action.NO_TARGET)
	_assert_refused(KeepDamageRollAction.new(_rogue, -1), Action.NO_TARGET)
	assert_str(KeepDamageRollAction.new(_rogue, 1).validate(_state)).is_empty()


func test_the_first_to_play_is_one_of_the_tied_characters() -> void:
	var tied: Array[Combatant] = [_rogue, _fighter]
	_state.pending = InitiativeTieWindow.new(tied)
	_assert_refused(OrderInitiativeAction.new(_rogue, _goblin()), Action.NO_TARGET)
	assert_str(OrderInitiativeAction.new(_rogue, _fighter).validate(_state)).is_empty()


func test_initiative_is_swapped_with_an_offered_ally() -> void:
	var window := InitiativeSwapWindow.new(_rogue)
	window.allies.append(_fighter)
	_state.pending = window
	_assert_refused(SwapInitiativeAction.new(_rogue, _goblin()), Action.NO_TARGET)
	assert_str(SwapInitiativeAction.new(_rogue, _fighter).validate(_state)).is_empty()


func test_a_readied_attack_needs_a_carried_weapon() -> void:
	# Un espadon qui n'est pas le sien.
	var ready := ReadyAction.new(_rogue, AttackAction.ID, ReadyAction.IN_RANGE, Fixtures.greatsword())
	_assert_refused(ready, Action.NO_WEAPON)


func test_grapple_needs_the_action() -> void:
	_state.action_used = true
	_assert_refused(
		UnarmedStrikeAction.new(_rogue, _goblin(), UnarmedStrikeAction.Mode.SHOVE), Action.ACTION_ALREADY_USED
	)


func test_grapple_needs_a_living_target() -> void:
	_assert_refused(UnarmedStrikeAction.new(_rogue, null, UnarmedStrikeAction.Mode.SHOVE), Action.NO_TARGET)
	_goblin().dead = true
	_assert_refused(UnarmedStrikeAction.new(_rogue, _goblin(), UnarmedStrikeAction.Mode.SHOVE), Action.TARGET_DEAD)


func test_grapple_does_not_target_a_hidden_enemy() -> void:
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED, 20))
	_assert_refused(UnarmedStrikeAction.new(_rogue, _goblin(), UnarmedStrikeAction.Mode.SHOVE), Action.NO_TARGET)


## Au contact, rien ne coupe la vue : deux obstacles en coin ne cachent pas
## le gobelin en diagonale (la ligne passe par le coin). C'est pourquoi
## UnarmedStrikeAction ne vérifie pas la ligne de vue.
func test_a_creature_within_reach_is_always_in_sight() -> void:
	var goblins: Array[Vector2i] = [Vector2i(1, 3), Vector2i(6, 2)]
	var blocked: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 2)]
	_fight(goblins, blocked)
	assert_bool(Targeting.has_line_of_sight_to(_state, _rogue, _goblin().cell)).is_true()
	assert_str(UnarmedStrikeAction.new(_rogue, _goblin(), UnarmedStrikeAction.Mode.SHOVE).validate(_state)).is_empty()
