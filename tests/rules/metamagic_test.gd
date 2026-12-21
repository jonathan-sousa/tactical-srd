## Métamagie (Ensorceleur niveau 2, SRD « Metamagic ») : Sort prudent
## (1 point de sorcellerie) et Sort accéléré (2 points). Malevir au niveau 2
## (Charisme 15, +2 ; DD des sorts 12) en (2, 3), qui joue en premier ; le
## Guerrier en (3, 3), dans le cône de Mains brûlantes vers l'est ; un
## gobelin à 40 PV.
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")
const EAST := Vector2i(1, 0)

var _malevir: Combatant
var _fighter: Combatant
var _goblin: Combatant


func before_test() -> void:
	_fight(LevelTwo.malevir_lvl2())


## Malevir (20 à l'initiative), puis le Guerrier (10), puis le gobelin (5) ;
## d'autres alliés en `ally_cells` jouent après le Guerrier.
func _fight(malevir: CharacterDef, goblin_cell: Vector2i = Vector2i(4, 3), more_allies: int = 0) -> void:
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	var party: Array[CharacterDef] = [malevir, fighter]
	var starts: Array[Vector2i] = [Vector2i(2, 3), Vector2i(3, 3)]
	var rolls := [20, 10]
	for i in more_allies:
		var other := Fixtures.fighter_lvl1()
		Fixtures.remove_feature(other, Feature.HEROIC_INSPIRATION)
		Fixtures.remove_feature(other, Feature.SAVAGE_ATTACKER)
		party.append(other)
		starts.append(Vector2i(5, 2 + 2 * i))
		rolls.append(9 - i)
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [goblin_cell])
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice(rolls + [5]))
	_malevir = _state.combatants[0]
	_fighter = _state.combatants[1]
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			_goblin = combatant
			combatant.definition.max_hp = 40
			combatant.hp = 40
	assert_object(_state.active()).is_same(_malevir)


func _spell(id: StringName) -> SpellDef:
	for known in CastSpellAction.spells_of(_malevir):
		if known.id == id:
			return known
	return null


func _area(id: StringName, metamagic: StringName) -> CastSpellAction:
	var none: Array[Combatant] = []
	return CastSpellAction.new(_malevir, _spell(id), none, EAST, metamagic)


func _at_goblin(id: StringName, metamagic: StringName = &"") -> CastSpellAction:
	var targets: Array[Combatant] = []
	for i in CastSpellAction.targets_for(_spell(id)):
		targets.append(_goblin)
	return CastSpellAction.new(_malevir, _spell(id), targets, Vector2i.ZERO, metamagic)


func test_metamagic_is_a_level_two_sorcerer_feature() -> void:
	var feature := load("res://data/features/metamagic.tres") as MetamagicFeature
	assert_array(feature.options).contains_exactly([MetamagicFeature.CAREFUL_SPELL, MetamagicFeature.QUICKENED_SPELL])
	assert_int(Metamagic.cost_of(MetamagicFeature.CAREFUL_SPELL)).is_equal(1)
	assert_int(Metamagic.cost_of(MetamagicFeature.QUICKENED_SPELL)).is_equal(2)
	var sheet := load("res://data/characters/malevir_lvl2.tres") as CharacterDef
	assert_bool(sheet.has_feature(Feature.METAMAGIC)).is_true()
	assert_bool(Fixtures.malevir_lvl1().has_feature(Feature.METAMAGIC)).is_false()


# --- Sort prudent ------------------------------------------------------------


## « A chosen creature automatically succeeds on its saving throw against
## the spell, and it takes no damage if it would normally take half damage
## on a successful save. »
func test_careful_spell_spares_the_allies_in_the_area() -> void:
	var hp := _fighter.hp
	# Seul le gobelin sauvegarde : 3 + 2 = 5, raté ; 2 + 2 + 2 de feu.
	var events := _run(_area(&"burning_hands", MetamagicFeature.CAREFUL_SPELL), [3, 2, 2, 2])
	var used := _events_of(events, MetamagicUsedEvent)[0] as MetamagicUsedEvent
	assert_str(used.option).is_equal(MetamagicFeature.CAREFUL_SPELL)
	assert_array(used.protected).contains_exactly([_fighter])
	assert_int(used.points_left).is_equal(1)
	var saves := _events_of(events, SavingThrowRolledEvent)
	assert_int(saves.size()).is_equal(1)
	assert_object((saves[0] as SavingThrowRolledEvent).combatant).is_same(_goblin)
	assert_int(_fighter.hp).is_equal(hp)
	assert_int(_goblin.hp).is_equal(34)
	assert_int(_malevir.uses_left(Feature.FONT_OF_MAGIC)).is_equal(1)
	assert_int(_malevir.uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_bool(_state.action_used).is_true()


## Vague tonnante : l'allié épargné n'est pas repoussé non plus (seul un
## échec repousse).
func test_careful_thunderwave_neither_hurts_nor_pushes_the_ally() -> void:
	var hp := _fighter.hp
	# Gobelin : 3 à la sauvegarde, raté ; 2d8 de tonnerre : 4 + 4.
	_run(_area(&"thunderwave", MetamagicFeature.CAREFUL_SPELL), [3, 4, 4])
	assert_int(_fighter.hp).is_equal(hp)
	assert_object(_fighter.cell).is_equal(Vector2i(3, 3))
	assert_int(_goblin.hp).is_equal(32)


## « choose a number of those creatures equal to your Charisma modifier
## (minimum of one Creature) » : Charisme 10, un seul allié épargné, le
## premier à sauvegarder.
func test_careful_spell_spares_as_many_allies_as_the_charisma_modifier() -> void:
	var malevir := LevelTwo.malevir_lvl2()
	malevir.charisma = 10
	_fight(malevir, Vector2i(9, 7), 1)
	var other := _state.combatants[2]
	var spell := _spell(&"burning_hands")
	assert_array(AreaSpells.targets(_state, _malevir, spell, EAST)).contains_exactly([_fighter, other])
	assert_array(Metamagic.careful_targets(_state, _malevir, spell, EAST)).contains_exactly([_fighter])


## Une option par sort : Sort prudent ne sert qu'aux sorts de zone, les
## seuls de Malevir qui font sauvegarder.
func test_careful_spell_needs_an_area_spell() -> void:
	var cast := _at_goblin(&"fire_bolt", MetamagicFeature.CAREFUL_SPELL)
	assert_str(cast.validate(_state)).is_equal(Action.METAMAGIC_UNSUITED)


func test_metamagic_needs_its_sorcery_points() -> void:
	_malevir.resources[Feature.FONT_OF_MAGIC] = 0
	assert_str(_area(&"burning_hands", MetamagicFeature.CAREFUL_SPELL).validate(_state)).is_equal(Action.NO_USES_LEFT)
	_malevir.resources[Feature.FONT_OF_MAGIC] = 1
	assert_str(_area(&"burning_hands", MetamagicFeature.CAREFUL_SPELL).validate(_state)).is_empty()
	assert_str(_at_goblin(&"fire_bolt", MetamagicFeature.QUICKENED_SPELL).validate(_state)).is_equal(
		Action.NO_USES_LEFT
	)


func test_metamagic_needs_the_feature() -> void:
	_fight(Fixtures.malevir_lvl1())
	assert_str(_area(&"burning_hands", MetamagicFeature.CAREFUL_SPELL).validate(_state)).is_equal(
		Action.FEATURE_UNAVAILABLE
	)


# --- Sort accéléré -----------------------------------------------------------


## « change the casting time to a Bonus Action for this casting » : un sort
## mineur par l'action bonus, puis un autre par l'action.
func test_quickened_spell_casts_with_the_bonus_action() -> void:
	var quickened := _at_goblin(&"fire_bolt", MetamagicFeature.QUICKENED_SPELL)
	assert_int(quickened.cost(_state)).is_equal(Action.Cost.BONUS_ACTION)
	var events := _run(quickened, [1])
	assert_bool(_state.bonus_action_used).is_true()
	assert_bool(_state.action_used).is_false()
	assert_int(_malevir.uses_left(Feature.FONT_OF_MAGIC)).is_equal(0)
	assert_int((_events_of(events, MetamagicUsedEvent)[0] as MetamagicUsedEvent).points_left).is_equal(0)
	_run(_at_goblin(&"ray_of_frost"), [1])
	assert_bool(_state.action_used).is_true()


## « nor can you cast a level 1+ spell on this turn after modifying a
## spell in this way » : ni Projectile magique, ni Bouclier.
func test_no_leveled_spell_after_a_quickened_spell() -> void:
	_run(_at_goblin(&"fire_bolt", MetamagicFeature.QUICKENED_SPELL), [1])
	assert_str(_at_goblin(&"magic_missile").validate(_state)).is_equal(Action.QUICKENED_SPELL_LIMIT)
	assert_str(CastSpellAction.cast_reason(_state, _malevir, _spell(&"shield"))).is_equal(Action.QUICKENED_SPELL_LIMIT)
	_end_turns_until_next(_malevir)
	assert_str(_at_goblin(&"magic_missile").validate(_state)).is_empty()


## « You can't modify a spell in this way if you've already cast a level 1+
## spell on the current turn » ; un sort mineur avant, si.
func test_no_quickened_spell_after_a_leveled_spell() -> void:
	_run(_at_goblin(&"magic_missile"), [1, 1, 1])
	_malevir.resources[Feature.FONT_OF_MAGIC] = 2
	assert_str(_at_goblin(&"fire_bolt", MetamagicFeature.QUICKENED_SPELL).validate(_state)).is_equal(
		Action.QUICKENED_SPELL_LIMIT
	)
	_end_turns_until_next(_malevir)
	_run(_at_goblin(&"ray_of_frost"), [1])
	assert_str(_at_goblin(&"fire_bolt", MetamagicFeature.QUICKENED_SPELL).validate(_state)).is_empty()


## Un sort de niveau 1 accéléré : son emplacement, puis plus que des sorts
## mineurs par l'action.
func test_a_quickened_magic_missile_leaves_the_action_to_cantrips() -> void:
	_run(_at_goblin(&"magic_missile", MetamagicFeature.QUICKENED_SPELL), [1, 1, 1])
	assert_bool(_state.bonus_action_used).is_true()
	assert_int(_malevir.uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_str(_area(&"burning_hands", &"").validate(_state)).is_equal(Action.QUICKENED_SPELL_LIMIT)
	assert_str(_at_goblin(&"fire_bolt").validate(_state)).is_empty()


func test_quickened_spell_needs_the_bonus_action() -> void:
	_state.bonus_action_used = true
	assert_str(_at_goblin(&"fire_bolt", MetamagicFeature.QUICKENED_SPELL).validate(_state)).is_equal(
		Action.BONUS_ACTION_ALREADY_USED
	)
	# Et non l'action : elle reste libre pour le sort qui suivrait.
	_state.bonus_action_used = false
	_state.action_used = true
	assert_str(_at_goblin(&"fire_bolt", MetamagicFeature.QUICKENED_SPELL).validate(_state)).is_empty()


## Bouclier se lance par la réaction : rien à accélérer.
func test_quickened_spell_needs_an_action_spell() -> void:
	assert_str(Metamagic.reason(_state, _malevir, _spell(&"shield"), MetamagicFeature.QUICKENED_SPELL)).is_equal(
		Action.METAMAGIC_UNSUITED
	)


# --- Enregistrement ----------------------------------------------------------


func test_the_record_keeps_the_option() -> void:
	var cast := _area(&"burning_hands", MetamagicFeature.CAREFUL_SPELL)
	var entry := cast.to_dict()
	assert_str(str(entry["metamagic"])).is_equal("careful_spell")
	var read := CastSpellAction.from_dict(_state, _malevir, entry) as CastSpellAction
	assert_str(read.metamagic).is_equal(MetamagicFeature.CAREFUL_SPELL)
	# Une entrée d'avant la Métamagie : aucune option.
	var plain := _at_goblin(&"fire_bolt").to_dict()
	assert_bool(plain.has("metamagic")).is_false()
	assert_str((CastSpellAction.from_dict(_state, _malevir, plain) as CastSpellAction).metamagic).is_empty()
