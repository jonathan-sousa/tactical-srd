# test_parameters est imposé par gdUnit4 (tests paramétrés), sans être lu.
# gdlint: disable=unused-argument
## L'IA des lanceurs de sorts (SpellTactics, par EnemyAI.next_action) :
## Thorgrim soigne et garde un emplacement pour cela, Malevir libère sa
## Sorcellerie innée puis préfère ses sorts à ses dagues.
extends "res://tests/helpers/rules_suite.gd"


## `caster` en (2, 3), Rollo en (2, 4) ; un gobelin de base par case de
## `goblins`. Le lanceur joue le premier.
func _fight(caster: CharacterDef, goblins: Array[Vector2i]) -> Combatant:
	var starts: Array[Vector2i] = [Vector2i(2, 3), Vector2i(2, 4)]
	var definitions: Array[CharacterDef] = [caster, Fixtures.rollo_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(14, 8), starts, goblins), definitions)
	var initiative: Array = [20, 2]
	for i in goblins.size():
		initiative.append(1)
	_state.start(_dice(initiative))
	assert_object(_state.active()).is_same(_state.party()[0])
	return _state.party()[0]


func _next(actor: Combatant) -> Action:
	return EnemyAI.next_action(_state, actor)


func _spell_id(action: Action) -> StringName:
	assert_object(action).is_instanceof(CastSpellAction)
	return (action as CastSpellAction).spell.id if action is CastSpellAction else &""


func test_the_cleric_brings_a_dying_ally_back_with_healing_word() -> void:
	var cleric := _fight(Fixtures.thorgrim_lvl1(), [Vector2i(10, 3)])
	var rollo := _state.party()[1]
	rollo.hp = 0
	var action := _next(cleric)
	assert_str(_spell_id(action)).is_equal("healing_word")
	assert_array((action as CastSpellAction).targets).contains_exactly([rollo])


func test_the_cleric_blesses_first_then_keeps_a_slot_for_healing() -> void:
	var cleric := _fight(Fixtures.thorgrim_lvl1(), [Vector2i(12, 3)])
	var bless := _next(cleric)
	assert_str(_spell_id(bless)).is_equal("bless")
	assert_array((bless as CastSpellAction).targets).contains_exactly_in_any_order(_state.party())
	_run(bless)
	_end_turns_until_next(cleric)
	# Un seul emplacement : gardé ; le gobelin est trop loin pour l'épée.
	assert_str(_spell_id(_next(cleric))).is_equal("sacred_flame")


func test_the_cleric_spends_a_slot_on_guiding_bolt_while_concentrating() -> void:
	var cleric := _fight(Fixtures.thorgrim_lvl1(), [Vector2i(12, 3)])
	var concentrating := Effect.new(Effect.CONCENTRATING, cleric, cleric, Effect.Expiry.ROUND_REACHED, 11)
	concentrating.spell = Fixtures.bless()
	Effects.add_effect(_state, concentrating)
	assert_str(_spell_id(_next(cleric))).is_equal("guiding_bolt")


func test_the_cleric_prefers_his_sword_within_reach() -> void:
	var cleric := _fight(Fixtures.thorgrim_lvl1(), [Vector2i(5, 3)])
	cleric.spend_use(Feature.SPELLCASTING)
	var action := _next(cleric)
	assert_bool(action is CastSpellAction).is_false()


func test_the_sorcerer_unleashes_innate_sorcery_first() -> void:
	var sorcerer := _fight(Fixtures.malevir_lvl1(), [Vector2i(12, 3)])
	var action := _next(sorcerer)
	assert_object(action).is_instanceof(InnateSorceryAction)
	_run(action)
	# Puis Trait de feu, de loin, plutôt que ses dagues (le gobelin a trop de
	# PV pour Projectile magique).
	_state.combatants[2].hp = 40
	assert_str(_spell_id(_next(sorcerer))).is_equal("fire_bolt")


func test_the_sorcerer_uses_shocking_grasp_in_melee() -> void:
	var sorcerer := _fight(Fixtures.malevir_lvl1(), [Vector2i(3, 2)])
	_state.bonus_action_used = true
	_state.combatants[2].hp = 40
	assert_str(_spell_id(_next(sorcerer))).is_equal("shocking_grasp")


func test_the_sorcerer_burns_two_goblins_but_not_an_ally() -> void:
	var sorcerer := _fight(Fixtures.malevir_lvl1(), [Vector2i(4, 3), Vector2i(5, 3)])
	_state.bonus_action_used = true
	var action := _next(sorcerer)
	assert_str(_spell_id(action)).is_equal("burning_hands")
	var caught := AreaSpells.targets(
		_state, sorcerer, (action as CastSpellAction).spell, (action as CastSpellAction).direction
	)
	assert_bool(caught.has(_state.party()[1])).is_false()


func test_magic_missile_finishes_a_wounded_goblin() -> void:
	var sorcerer := _fight(Fixtures.malevir_lvl1(), [Vector2i(12, 3)])
	_state.bonus_action_used = true
	_state.combatants[2].hp = 5
	var action := _next(sorcerer)
	assert_str(_spell_id(action)).is_equal("magic_missile")
	assert_int((action as CastSpellAction).targets.size()).is_equal(3)


## Les quatre prétirés, joués par l'IA contre les vraies rencontres : aucun
## refus du moteur, le combat finit, et des sorts partent.
func test_the_four_pregens_play_whole_fights(seed_value: int, test_parameters := [[1], [7], [42], [2024]]) -> void:
	var registry := DataRegistry.load_from()
	var party: Array[CharacterDef] = []
	for id: StringName in [&"thorgrim_lvl1", &"rollo_lvl1", &"alaina_lvl1", &"malevir_lvl1"]:
		party.append(registry.character(id))
	for encounter_id: StringName in [&"goblin_ambush", &"goblin_band", &"press_gang"]:
		var encounter := registry.encounter(encounter_id)
		var state := CombatState.create_party(encounter, party)
		var simulator := CombatSimulator.new(state, Dice.seeded(seed_value))
		simulator.start()
		while not simulator.is_finished():
			simulator.step()
		assert_array(simulator.refused).override_failure_message(str(simulator.refused)).is_empty()
		assert_bool(state.over).override_failure_message("%s, graine %d" % [encounter_id, seed_value]).is_true()
		assert_bool(simulator.actions.any(func(a: Action) -> bool: return a is CastSpellAction)).is_true()
