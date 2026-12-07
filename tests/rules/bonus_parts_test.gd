## Le détail d'un bonus de jet (caractéristique, maîtrise, expertise) : la
## carte de jet l'affiche ligne à ligne, et le bonus du jet en est la somme.
## Une seule version du calcul : le détail est la règle, le bonus son total.
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")
const CHARACTERS := "res://data/characters"


func _sources(parts: Array[BonusPart]) -> Array:
	return parts.map(func(part: BonusPart) -> Array: return [part.source, part.value])


## Épée à deux mains du Guerrier : Force +3, maîtrise +2.
func test_attack_bonus_is_ability_then_proficiency() -> void:
	var fighter := Combatant.new(Fixtures.fighter_lvl1(), Combatant.Side.PLAYER)
	var greatsword := fighter.definition.weapon_by_id(&"greatsword")
	var parts := fighter.attack_bonus_parts(greatsword)
	assert_array(_sources(parts)).is_equal([[BonusPart.Source.ABILITY, 3], [BonusPart.Source.PROFICIENCY, 2]])
	assert_int(parts[0].ability).is_equal(Abilities.Ability.STRENGTH)
	assert_int(fighter.attack_bonus(greatsword)).is_equal(5)


## Finesse : la meilleure des deux, ici la Dextérité du Roublard.
func test_finesse_attack_names_the_ability_it_uses() -> void:
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	var shortsword := rogue.definition.weapon_by_id(&"shortsword")
	var parts := rogue.attack_bonus_parts(shortsword)
	assert_int(parts[0].ability).is_equal(Abilities.Ability.DEXTERITY)
	assert_int(parts[0].value).is_equal(3)
	assert_int(rogue.attack_bonus(shortsword)).is_equal(BonusPart.total(parts))


## Sans maîtrise de l'arme : la caractéristique seule.
func test_an_unproficient_weapon_has_no_proficiency_part() -> void:
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	var greataxe := WeaponDef.new()
	greataxe.id = &"test_greataxe"
	greataxe.category = WeaponDef.Category.MARTIAL
	greataxe.ability = Abilities.Ability.STRENGTH
	var parts := rogue.attack_bonus_parts(greataxe)
	assert_array(_sources(parts)).is_equal([[BonusPart.Source.ABILITY, -1]])


## Sauvegarde maîtrisée : caractéristique et maîtrise ; sinon la
## caractéristique seule.
func test_saving_throw_parts() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var strength := fighter.saving_throw_bonus_parts(Abilities.Ability.STRENGTH)
	assert_array(_sources(strength)).is_equal([[BonusPart.Source.ABILITY, 3], [BonusPart.Source.PROFICIENCY, 2]])
	var wisdom := fighter.saving_throw_bonus_parts(Abilities.Ability.WISDOM)
	assert_array(_sources(wisdom)).is_equal([[BonusPart.Source.ABILITY, 1]])
	assert_int(fighter.saving_throw_bonus(Abilities.Ability.STRENGTH)).is_equal(5)


## Discrétion du Roublard (+7 sur sa fiche) : Dextérité +3, expertise +4.
## Une compétence non notée : la caractéristique seule.
func test_skill_parts_read_the_sheet() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var stealth := rogue.skill_bonus_parts(CharacterDef.STEALTH)
	assert_array(_sources(stealth)).is_equal([[BonusPart.Source.ABILITY, 3], [BonusPart.Source.EXPERTISE, 4]])
	assert_int(stealth[0].ability).is_equal(Abilities.Ability.DEXTERITY)
	var athletics := rogue.skill_bonus_parts(CharacterDef.ATHLETICS)
	assert_array(_sources(athletics)).is_equal([[BonusPart.Source.ABILITY, -1]])
	assert_int(rogue.skill_bonus(CharacterDef.STEALTH)).is_equal(7)


## Un bloc de monstre qui ne suit pas la maîtrise : le reste sans nom.
func test_a_skill_bonus_off_the_proficiency_scale_is_other() -> void:
	var goblin := Fixtures.goblin_warrior()
	goblin.skill_bonuses[CharacterDef.PERCEPTION] = 0
	var parts := goblin.skill_bonus_parts(CharacterDef.PERCEPTION)
	assert_array(_sources(parts)).is_equal([[BonusPart.Source.ABILITY, -1], [BonusPart.Source.OTHER, 1]])


## Pour chaque fiche du jeu, chaque compétence, chaque sauvegarde, chaque
## arme : le bonus est la somme de son détail.
func test_every_bonus_is_the_sum_of_its_parts() -> void:
	var registry := DataRegistry.load_from()
	assert_array(ResourceLoader.list_directory(CHARACTERS)).is_not_empty()
	for file: String in ResourceLoader.list_directory(CHARACTERS):
		var definition := registry.character(StringName(file.get_basename()))
		var combatant := Combatant.new(definition, Combatant.Side.PLAYER)
		for weapon in definition.weapons:
			var parts := combatant.attack_bonus_parts(weapon)
			assert_int(BonusPart.total(parts)).is_equal(combatant.attack_bonus(weapon))
		for skill: StringName in CharacterDef.SKILL_ABILITIES:
			assert_int(BonusPart.total(definition.skill_bonus_parts(skill))).is_equal(definition.skill_bonus(skill))
		for ability: int in Abilities.Ability.values():
			var save := definition.saving_throw_bonus_parts(ability as Abilities.Ability)
			assert_int(BonusPart.total(save)).is_equal(definition.saving_throw_bonus(ability as Abilities.Ability))
