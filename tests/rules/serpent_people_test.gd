## Les hommes-serpents dégénérés (Mort à Freeport, partie III) : le bloc du
## Warrior Infantry, un bouclier et une lance, et une morsure venimeuse, une
## arme naturelle (WeaponDef.natural) qui ne demande pas de main. Le Guerrier
## en (2, 2) contre un homme-serpent par case de `cells`, qui jouent d'abord.
extends "res://tests/helpers/rules_suite.gd"

const FreeportFixtures := preload("res://tests/helpers/freeport_fixtures.gd")

var _fighter: Combatant


func _fight(cells: Array[Vector2i]) -> Array[Combatant]:
	var encounter := Fixtures.encounter(
		Vector2i(12, 8), Vector2i(2, 2), cells, [], FreeportFixtures.serpent_degenerate()
	)
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	_state = Fixtures.solo_combat(encounter, fighter)
	var initiative: Array = [1]
	for i in cells.size():
		initiative.append(20 - i)
	_state.start(_dice(initiative))
	_fighter = _state.party()[0]
	var serpents: Array[Combatant] = []
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			serpents.append(combatant)
	return serpents


func _bite(serpent: Combatant) -> WeaponDef:
	return serpent.weapon_by_id(&"serpent_bite")


## La lance en main, le bouclier dans l'autre : la morsure ne demande rien.
func test_the_serpent_bites_without_a_free_hand() -> void:
	var serpent := _fight([Vector2i(3, 2)])[0]
	assert_array(serpent.held).has_size(1)
	assert_str(serpent.held[0].id).is_equal("spear")
	assert_int(ArmorClass.of(_state, serpent)).is_equal(13)
	var bite := AttackAction.new(serpent, _fighter, _bite(serpent))
	assert_str(bite.validate(_state)).is_empty()
	assert_bool(bite.hands_plan(_state).steps.is_empty()).is_true()


## Morsure : 1d4 + 1 de poison, et Empoisonné sur une sauvegarde de
## Constitution DD 11 ratée.
func test_the_bite_poisons_on_a_failed_save() -> void:
	var serpent := _fight([Vector2i(3, 2)])[0]
	var events := _run(AttackAction.new(serpent, _fighter, _bite(serpent)), [19, 3, 2])
	var damage := _events_of(events, DamageDealtEvent)[0] as DamageDealtEvent
	assert_int(damage.amount).is_equal(4)
	assert_int(damage.damage_type).is_equal(DamageType.Type.POISON)
	assert_bool(Effects.has_effect_from(_state, _fighter, Effect.POISONED, serpent)).is_true()


## Au contact, il mord ; de loin, il lance sa lance.
func test_the_ai_bites_up_close_and_throws_its_spear_from_afar() -> void:
	var serpents := _fight([Vector2i(3, 2), Vector2i(8, 2)])
	var close := EnemyAI.next_action(_state, serpents[0])
	assert_object(close).is_instanceof(AttackAction)
	assert_str((close as AttackAction).weapon.id).is_equal("serpent_bite")
	_end_turns_until(serpents[1])
	var far := EnemyAI.next_action(_state, serpents[1])
	assert_object(far).is_instanceof(AttackAction)
	assert_str((far as AttackAction).weapon.id).is_equal("spear")


## Une attaque d'opportunité peut mordre.
func test_an_opportunity_attack_can_bite() -> void:
	var serpent := _fight([Vector2i(3, 2)])[0]
	var weapons := OpportunityAttacks.opportunity_weapons(_state, serpent)
	assert_str(weapons[0].id).is_equal("serpent_bite")
	assert_str(OpportunityAttackAction.new(serpent).weapon.id).is_equal("serpent_bite")
