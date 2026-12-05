## Action préparée (ReadiedPlan) : quelle action jouée en réaction
## correspond à la réponse préparée (SRD « Ready »), et décisions de MJ
## (Foncer préparé = déplacement, Se désengager préparé = déplacement sans
## attaque d'opportunité).
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _fighter: Combatant
var _goblin: Combatant
var _greatsword: WeaponDef


func before_test() -> void:
	_fighter = Combatant.new(Fixtures.fighter_lvl1(), Combatant.Side.PLAYER, Vector2i(0, 0))
	_goblin = Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY, Vector2i(1, 0))
	_greatsword = _fighter.weapon_by_id(&"greatsword")


func _plan(response: StringName, unarmed_mode: StringName = &"") -> ReadiedPlan:
	return ReadiedPlan.new(_fighter, response, ReadyAction.ADJACENT, _greatsword, unarmed_mode)


func _readied(action: Action) -> Action:
	action.readied = true
	return action


func test_a_readied_attack_must_hit_the_trigger_with_the_chosen_weapon() -> void:
	var plan := _plan(AttackAction.ID)
	assert_bool(plan.is_grapple_or_shove()).is_false()
	assert_bool(plan.accepts(_readied(AttackAction.new(_fighter, _goblin, _greatsword)), _goblin)).is_true()
	# Pas jouée en réaction, une autre cible, une autre arme : refusé.
	assert_bool(plan.accepts(AttackAction.new(_fighter, _goblin, _greatsword), _goblin)).is_false()
	var other := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY, Vector2i(0, 1))
	assert_bool(plan.accepts(_readied(AttackAction.new(_fighter, other, _greatsword)), _goblin)).is_false()
	var flail := _fighter.weapon_by_id(&"flail")
	assert_bool(plan.accepts(_readied(AttackAction.new(_fighter, _goblin, flail)), _goblin)).is_false()


func test_a_readied_grapple_must_grapple_the_trigger() -> void:
	var plan := _plan(AttackAction.ID, UnarmedStrikeAction.GRAPPLE_ID)
	assert_bool(plan.is_grapple_or_shove()).is_true()
	var grapple := _readied(UnarmedStrikeAction.new(_fighter, _goblin, UnarmedStrikeAction.Mode.GRAPPLE))
	assert_bool(plan.accepts(grapple, _goblin)).is_true()
	var shove := _readied(UnarmedStrikeAction.new(_fighter, _goblin, UnarmedStrikeAction.Mode.SHOVE))
	assert_bool(plan.accepts(shove, _goblin)).is_false()


func test_dash_and_disengage_are_moves_with_or_without_disengaging() -> void:
	var walk := _readied(MoveAction.new(_fighter, Vector2i(0, 3)))
	var careful := _readied(MoveAction.new(_fighter, Vector2i(0, 3)))
	(careful as MoveAction).disengage = true
	assert_bool(_plan(StandardAction.DASH).accepts(walk, _goblin)).is_true()
	assert_bool(_plan(StandardAction.DASH).accepts(careful, _goblin)).is_false()
	assert_bool(_plan(StandardAction.DISENGAGE).accepts(careful, _goblin)).is_true()
	assert_bool(_plan(StandardAction.DISENGAGE).accepts(walk, _goblin)).is_false()


func test_other_responses_match_their_action() -> void:
	(
		assert_bool(
			_plan(StandardAction.DODGE).accepts(_readied(StandardAction.new(_fighter, StandardAction.DODGE)), null)
		)
		. is_true()
	)
	assert_bool(_plan(SearchAction.ID).accepts(_readied(SearchAction.new(_fighter)), null)).is_true()
	assert_bool(_plan(HideAction.ID).accepts(_readied(HideAction.new(_fighter, false)), null)).is_true()
	# Se cacher en action bonus n'est pas l'action préparée.
	assert_bool(_plan(HideAction.ID).accepts(_readied(HideAction.new(_fighter, true)), null)).is_false()
	assert_bool(_plan(SearchAction.ID).accepts(_readied(HideAction.new(_fighter, false)), null)).is_false()


func test_study_influence_interact_and_escape_match_their_action() -> void:
	var study := _readied(StudyAction.new(_fighter, _goblin))
	var influence := _readied(InfluenceAction.new(_fighter, _goblin, CharacterDef.PERSUASION))
	var interact := _readied(InteractAction.draw(_fighter, _fighter.weapon_by_id(&"flail")))
	var escape := _readied(EscapeGrappleAction.new(_fighter))
	assert_bool(_plan(StudyAction.ID).accepts(study, null)).is_true()
	assert_bool(_plan(InfluenceAction.ID).accepts(influence, null)).is_true()
	assert_bool(_plan(InteractAction.ID).accepts(interact, null)).is_true()
	assert_bool(_plan(EscapeGrappleAction.ID).accepts(escape, null)).is_true()
	# Une autre action que celle préparée.
	assert_bool(_plan(StudyAction.ID).accepts(escape, null)).is_false()
	assert_bool(_plan(EscapeGrappleAction.ID).accepts(study, null)).is_false()


func test_an_unknown_response_accepts_nothing() -> void:
	assert_bool(_plan(&"fly").accepts(_readied(SearchAction.new(_fighter)), null)).is_false()


func test_a_readied_spell_releases_exactly_its_charges() -> void:
	var plan := _plan(MagicAction.ID)
	plan.charges = 2
	var wand := Fixtures.wand_of_magic_missiles()
	var two := _readied(MagicAction.new(_fighter, wand, 2, [_goblin, _goblin, _goblin, _goblin]))
	var one := _readied(MagicAction.new(_fighter, wand, 1, [_goblin, _goblin, _goblin]))
	assert_bool(plan.accepts(two, _goblin)).is_true()
	assert_bool(plan.accepts(one, _goblin)).is_false()


func test_only_the_readier_can_take_it() -> void:
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER, Vector2i(2, 2))
	assert_bool(_plan(SearchAction.ID).accepts(_readied(SearchAction.new(rogue)), null)).is_false()
	assert_bool(_plan(SearchAction.ID).accepts(null, null)).is_false()
