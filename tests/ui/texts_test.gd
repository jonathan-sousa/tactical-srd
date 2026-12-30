## Format des lignes du journal de combat.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")
const TestAttacks := preload("res://tests/helpers/test_attacks.gd")
const TreasureFixtures := preload("res://tests/helpers/treasure_fixtures.gd")
## Capacité du jeu, pour son nom court dans le journal.
const NIMBLE_ESCAPE := preload("res://data/features/nimble_escape.tres")
const THORGRIM_LVL2 := preload("res://data/characters/thorgrim_lvl2.tres")
const MALEVIR_LVL2 := preload("res://data/characters/malevir_lvl2.tres")


## Les codes déclarés par un script : ses constantes StringName, sans les
## lister à la main (une énumération ou un preload est aussi une constante).
func _codes(script: Script) -> Array[StringName]:
	var codes: Array[StringName] = []
	for value: Variant in script.get_script_constant_map().values():
		if value is StringName:
			codes.append(value)
	return codes


func _goblin_attacks(values: Array[int], mode: Dice.RollMode = Dice.RollMode.NORMAL) -> AttackResult:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	return TestAttacks.resolve(goblin, fighter, Fixtures.scimitar(), FixedDice.new(values), mode)


func test_hit_lines_split_outcome_and_roll_detail() -> void:
	var result := _goblin_attacks([14, 3])
	assert_str(LogTexts.attack_summary(result)).is_equal(
		"Gobelin guerrier attaque (Cimeterre) : touché, 5 dégâts tranchants"
	)
	assert_str(LogTexts.attack_detail(result)).is_equal("14 + 4 = 18 contre CA 16 ; 1d6+2 : 3 + 2")


func test_miss_lines() -> void:
	var result := _goblin_attacks([5])
	assert_str(LogTexts.attack_summary(result)).is_equal("Gobelin guerrier attaque (Cimeterre) : raté")
	assert_str(LogTexts.attack_detail(result)).is_equal("5 + 4 = 9 contre CA 16")


func test_natural_one_line() -> void:
	assert_str(LogTexts.attack_summary(_goblin_attacks([1]))).ends_with(" : 1 naturel, raté")


func test_critical_line_shows_doubled_dice() -> void:
	var result := _goblin_attacks([20, 6, 5])
	assert_str(LogTexts.attack_summary(result)).ends_with("20 naturel, coup critique, 13 dégâts tranchants")
	assert_str(LogTexts.attack_detail(result)).ends_with("2d6+2 : 6 + 5 + 2")


func test_advantage_line_shows_both_dice() -> void:
	assert_str(LogTexts.attack_detail(_goblin_attacks([7, 15, 3], Dice.RollMode.ADVANTAGE))).starts_with(
		"15 [7, 15] + 4 = 19"
	)


func test_every_action_reason_has_a_text() -> void:
	# Une nouvelle raison sans texte fait échouer ce test.
	for code in _codes(Action):
		assert_bool(Texts.REASONS.has(code)).override_failure_message("Raison sans texte : %s" % code).is_true()


func test_every_cost_has_a_word() -> void:
	for cost: Action.Cost in Action.Cost.values():
		assert_bool(Texts.COST_NAMES.has(cost)).override_failure_message("Coût sans mot : %d" % cost).is_true()


func test_every_standard_action_and_effect_has_texts() -> void:
	for kind in StandardAction.ALL:
		assert_bool(Texts.ACTION_NAMES.has(kind)).is_true()
		assert_bool(Texts.ACTION_DESCRIPTIONS.has(kind)).is_true()
		assert_bool(Texts.ACTION_LOG.has(kind)).is_true()
	for code in _codes(AdvantageResolver):
		(
			assert_bool(Texts.ADVANTAGE_REASONS.has(code))
			. override_failure_message("Raison d'avantage sans texte : %s" % code)
			. is_true()
		)
	for reason in _codes(CombatantDiedEvent):
		(
			assert_bool(Texts.DEATH_REASONS.has(reason))
			. override_failure_message("Cause de mort sans texte : %s" % reason)
			. is_true()
		)
	for id: StringName in [SearchAction.ID, StandUpAction.ID, HideAction.ID]:
		assert_bool(Texts.ACTION_NAMES.has(id)).is_true()
		assert_bool(Texts.ACTION_DESCRIPTIONS.has(id)).is_true()
	for mastery: StringName in [WeaponDef.GRAZE, WeaponDef.SAP, WeaponDef.SLOW, WeaponDef.NICK, WeaponDef.VEX]:
		assert_bool(Texts.MASTERY_DESCRIPTIONS.has(mastery)).is_true()


func test_opportunity_attack_line_shows_disadvantage_reason() -> void:
	var result := _goblin_attacks([18, 3], Dice.RollMode.DISADVANTAGE)
	result.opportunity = true
	result.advantage = AdvantageResult.new()
	result.advantage.mode = Dice.RollMode.DISADVANTAGE
	result.advantage.disadvantages = [AdvantageResolver.TARGET_DODGING]
	assert_str(LogTexts.attack_summary(result)).is_equal("Gobelin guerrier attaque d'opportunité (Cimeterre) : raté")
	assert_str(LogTexts.attack_detail(result)).is_equal(
		"3 [18, 3] + 4 = 7 contre CA 16 (désavantage : la cible esquive)"
	)


func test_great_weapon_fighting_shows_raised_dice() -> void:
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var result := TestAttacks.roll(fighter, goblin, Fixtures.greatsword(), FixedDice.new([15]))
	TestAttacks.roll_damage(result, FixedDice.new([1, 5]), 3)
	assert_str(LogTexts.attack_summary(result)).ends_with("touché, 11 dégâts tranchants")
	assert_str(LogTexts.attack_detail(result)).ends_with("2d6+3 : 1→3 + 5 + 3")


func test_savage_attacker_shows_the_discarded_roll() -> void:
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var result := TestAttacks.roll(fighter, goblin, Fixtures.greatsword(), FixedDice.new([15]))
	# Savage Attacker : deux jets, le plus bas gardé (KeepDamageRollAction).
	var dice := FixedDice.new([6, 5, 1, 3])
	result.discarded_damage_roll = AttackResolver.roll_weapon_damage(result, dice, 1)
	AttackResolver.set_weapon_damage(result, AttackResolver.roll_weapon_damage(result, dice, 1))
	# « use either roll » : le jet gardé est un choix, pas forcément le meilleur.
	assert_str(LogTexts.attack_detail(result)).ends_with("2d6+3 : 1 + 3 + 3 ; gardé sur deux jets, l'autre faisait 14")


func test_thrown_javelin_line() -> void:
	var fighter := Combatant.new(Fixtures.fighter_lvl1(), Combatant.Side.PLAYER)
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var result := TestAttacks.resolve(fighter, goblin, Fixtures.javelin(), FixedDice.new([5]))
	result.ranged = true
	assert_str(LogTexts.attack_summary(result)).starts_with("Guerrier lance (Javelot) : ")
	assert_str(LogTexts.attack_detail(result)).starts_with("5 + 5 = 10")


func test_every_damage_type_has_a_label() -> void:
	for type: int in DamageType.Type.values():
		assert_bool(Texts.DAMAGE_TYPES.has(type)).is_true()


func test_goblin_advantage_die_is_shown() -> void:
	var goblin := Combatant.new(Fixtures.goblin_warrior(), Combatant.Side.ENEMY)
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var result := TestAttacks.resolve(
		goblin, fighter, Fixtures.scimitar(), FixedDice.new([7, 15, 3]), Dice.RollMode.ADVANTAGE
	)
	var advantage_damage := goblin.definition.feature(Feature.ADVANTAGE_DAMAGE)
	AttackResolver.roll_extra_damage(result, advantage_damage, DiceExpression.parse("1d4"), FixedDice.new([2]))
	assert_str(LogTexts.attack_summary(result)).ends_with("7 dégâts tranchants")
	assert_str(LogTexts.attack_detail(result)).contains("1d6+2 : 3 + 2 ; avec l'avantage, 1d4 : 2")


func test_automatic_critical_on_an_unconscious_target_is_explained() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var result := TestAttacks.roll(
		goblin, fighter, Fixtures.scimitar(), FixedDice.new([12]), Dice.RollMode.NORMAL, true
	)
	TestAttacks.roll_damage(result, FixedDice.new([1, 1]))
	assert_str(LogTexts.attack_summary(result)).contains("coup critique (cible inconsciente au contact)")


func test_death_save_lines() -> void:
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	fighter.death_save_successes = 1
	fighter.death_save_failures = 2
	(
		assert_str(
			LogTexts.death_save_rolled_line(
				DeathSaveRolledEvent.new(fighter, D20Roll.new(Dice.RollMode.NORMAL, [1], 1))
			)
		)
		. is_equal("Jet contre la mort de Guerrier : 1, 1 naturel, deux échecs (1 réussite, 2 échecs).")
	)
	assert_str(LogTexts.death_save_rolled_line(DeathSaveRolledEvent.new(fighter, null, true))).is_equal(
		"Guerrier est frappé à 0 PV : deux échecs (coup critique) aux jets contre la mort (1 réussite, 2 échecs)."
	)
	assert_str(HudTexts.death_saves_line(fighter)).is_equal("Jets contre la mort : 1 réussite, 2 échecs")


## L'action bonus d'une capacité nomme la capacité (nom court du .tres).
func test_action_line_names_the_feature_behind_a_bonus_action() -> void:
	var goblin := Combatant.new(Fixtures.goblin_warrior(), Combatant.Side.ENEMY)
	(
		assert_str(LogTexts.action_line(ActionTakenEvent.new(goblin, StandardAction.DISENGAGE, NIMBLE_ESCAPE)))
		. is_equal(
			"Gobelin guerrier se désengage : pas d'attaque d'opportunité contre lui ce tour-ci. (Nimble Escape, action bonus)"
		)
	)
	assert_str(LogTexts.action_line(ActionTakenEvent.new(goblin, StandardAction.DODGE))).is_equal(
		"Gobelin guerrier esquive : les attaques contre lui auront le désavantage."
	)


func test_hide_line_keeps_the_successful_total_secret() -> void:
	var goblin := Combatant.new(Fixtures.goblin_warrior(), Combatant.Side.ENEMY)
	var hidden := LogTexts.hide_line(
		HideAttemptedEvent.new(goblin, D20Roll.new(Dice.RollMode.NORMAL, [12], 12), 6, true, NIMBLE_ESCAPE)
	)
	assert_str(hidden).is_equal("Gobelin guerrier se cache (Nimble Escape) : invisible tant qu'on ne l'a pas trouvé.")
	assert_str(hidden).not_contains("18")
	(
		assert_str(
			LogTexts.hide_line(
				HideAttemptedEvent.new(goblin, D20Roll.new(Dice.RollMode.NORMAL, [5], 5), 6, false, null)
			)
		)
		. is_equal("Gobelin guerrier tente de se cacher : Discrétion 5 + 6 = 11 contre DD 15, raté.")
	)


func test_initiative_line_explains_surprise() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var surprised := InitiativeEntry.new(fighter, D20Roll.new(Dice.RollMode.DISADVANTAGE, [15, 4], 4), 1)
	var hidden := InitiativeEntry.new(goblin, D20Roll.new(Dice.RollMode.ADVANTAGE, [3, 12], 12), 2)
	var expected := (
		"Initiative : Gobelin guerrier 14 (12 [3, 12 ; caché, avantage] + 2), "
		+ "Guerrier 5 (4 [15, 4 ; surpris, désavantage] + 1)."
	)
	assert_str(LogTexts.initiative_line([hidden, surprised])).is_equal(expected)


func test_attack_tooltip_shows_the_estimate() -> void:
	var estimate := AttackEstimate.new()
	estimate.hit_chance = 0.55
	estimate.critical_chance = 0.05
	estimate.damage_min = 9
	estimate.damage_max = 15
	estimate.graze_damage = 3
	estimate.cover_bonus = 2
	estimate.advantage = AdvantageResult.new()
	estimate.advantage.disadvantages = [AdvantageResolver.LONG_RANGE]
	var text := _plain(Texts.attack_tooltip(Fixtures.greatsword(), estimate, false))
	assert_str(text).contains("Épée à deux mains")
	assert_str(text).contains("55 % pour toucher · 9 à 15 dégâts")
	assert_str(text).contains("Graze : 3 si raté")
	assert_str(text).contains("Abri partiel : +2 CA")
	assert_str(text).contains("Désavantage : longue portée")


func test_opportunity_warning_names_the_attackers() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	assert_str(_plain(HudTexts.opportunity_warning([goblin]))).is_equal(
		"▼ Attaque d'opportunité de Gobelin guerrier (Se désengager l'évite)."
	)


func test_chip_status_puts_the_state_before_hit_points() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	goblin.hp = 7
	assert_str(HudTexts.chip_status(goblin, true, false)).is_equal("7 / 10")
	assert_str(HudTexts.chip_status(goblin, false, false)).is_equal("Blessé")
	assert_str(HudTexts.chip_status(goblin, false, true)).is_equal("Caché")
	goblin.hp = 0
	goblin.death_save_successes = 2
	assert_str(HudTexts.chip_status(goblin, true, false)).is_equal("Mourant")
	goblin.stable = true
	assert_str(HudTexts.chip_status(goblin, true, false)).is_equal("Stabilisé")
	goblin.knocked_out = true
	assert_str(HudTexts.chip_status(goblin, true, true)).is_equal("Assommé")
	goblin.dead = true
	assert_str(HudTexts.chip_status(goblin, true, false)).is_equal("Mort")


func test_roll_card_mood_reads_from_the_players_side() -> void:
	assert_int(RollCardContent.mood_of(true)).is_equal(RollCardContent.Mood.GOOD)
	assert_int(RollCardContent.mood_of(true, true)).is_equal(RollCardContent.Mood.CRITICAL)
	assert_int(RollCardContent.mood_of(false, true)).is_equal(RollCardContent.Mood.BAD)


func test_health_text_exact_or_approximate() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	goblin.hp = 7
	assert_str(Texts.health_text(goblin, true)).is_equal("PV 7 / 10")
	assert_str(Texts.health_text(goblin, false)).is_equal("Blessé")
	goblin.hp = 5
	assert_str(Texts.health_text(goblin, false)).is_equal("En sang")
	goblin.dead = true
	assert_str(Texts.health_text(goblin, false)).is_equal("mort")


func test_unit_title_and_body() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	goblin.hp = 7
	var effects: Array[StringName] = [Effect.SAPPED]
	# La CA et les PV sont dans le cartouche (CombatantSummary), pas dans le texte.
	assert_str(_plain(Texts.unit_title(goblin, true))).is_equal("Gobelin guerrier")
	assert_str(_plain(Texts.unit_body(goblin, effects, 3))).is_equal("à 3 cases\nSapé")
	assert_str(_plain(Texts.unit_body(goblin, [], 1))).is_equal("au contact")
	assert_str(_plain(Texts.unit_body(goblin, [], 0))).is_empty()


func test_kind_line_names_the_type_and_size() -> void:
	assert_str(Texts.kind_line(Fixtures.bare_goblin(), true)).is_equal("Fée de taille petite · ennemi")


func test_every_creature_type_and_size_has_a_name() -> void:
	for creature_type: StringName in CharacterDef.KNOWLEDGE_SKILLS:
		(
			assert_bool(Texts.CREATURE_TYPE_NAMES.has(creature_type))
			. override_failure_message("Type sans nom : %s" % creature_type)
			. is_true()
		)
	for size: CharacterDef.Size in CharacterDef.Size.values():
		assert_bool(Texts.SIZE_NAMES.has(size)).is_true()
	assert_int(Texts.ABILITY_ABBREVIATIONS.size()).is_equal(Abilities.Ability.size())


func test_every_terrain_with_a_rule_has_a_name_and_a_rule() -> void:
	for terrain: CellInfo.Terrain in [CellInfo.Terrain.OBSTACLE, CellInfo.Terrain.LOW_WALL, CellInfo.Terrain.DIFFICULT]:
		assert_str(HudTexts.terrain_title(terrain)).is_not_empty()
		assert_str(HudTexts.terrain_rule(terrain)).is_not_empty()


## Texte sans balises BBCode.
static func _plain(bbcode: String) -> String:
	var regex := RegEx.create_from_string("\\[[^\\]]*\\]")
	return regex.sub(bbcode, "", true)


## Chaque effet du moteur (constantes de Effect) a son entrée complète :
## nom, lignes du journal, description (la sienne, ou celle du glossaire
## pour une condition). Son pictogramme : voir icons_test.
func test_every_effect_has_its_texts() -> void:
	var ids := _codes(Effect)
	assert_array(EffectTexts.ids()).contains_exactly_in_any_order(ids)
	for id in ids:
		var entry := EffectTexts.of(id)
		for text: String in [entry.name, entry.applied_log, entry.ended_log, EffectTexts.description_of(id)]:
			assert_str(text).override_failure_message("Texte manquant : %s" % id).is_not_empty()
		assert_str(entry.applied_log).contains("%s")
		assert_str(entry.ended_log).contains("%s")


func test_every_reveal_reason_has_its_own_line() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var lines: Array[String] = []
	for reason in _codes(CombatantRevealedEvent):
		var line := LogTexts.combatant_revealed_line(CombatantRevealedEvent.new(goblin, Vector2i.ZERO, reason, fighter))
		assert_str(line).contains(goblin.definition.display_name)
		assert_array(lines).override_failure_message("Même ligne pour %s" % reason).not_contains([line])
		lines.append(line)
	assert_int(lines.size()).is_equal(6)
	var seen := LogTexts.combatant_revealed_line(
		CombatantRevealedEvent.new(goblin, Vector2i.ZERO, CombatantRevealedEvent.SEEN, fighter)
	)
	assert_str(seen).contains(fighter.definition.display_name)


func test_cover_is_shown_next_to_the_armor_class() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var result := TestAttacks.roll(
		goblin, fighter, Fixtures.scimitar(), FixedDice.new([13]), Dice.RollMode.NORMAL, false, Cover.HALF_COVER_BONUS
	)
	assert_str(LogTexts.attack_detail(result)).is_equal("13 + 4 = 17 contre CA 18 (abri partiel, +2 CA)")


func test_feature_titles_show_their_dice() -> void:
	var registry := DataRegistry.load_from()
	var rogue := registry.character(&"rogue_lvl1")
	var goblin := registry.character(&"goblin_warrior")
	assert_str(HudTexts.feature_title(rogue.feature(Feature.SNEAK_ATTACK))).is_equal("Attaque sournoise (1d6)")
	assert_str(HudTexts.feature_title(goblin.feature(Feature.ADVANTAGE_DAMAGE))).is_equal(
		"Dégâts avec l'avantage (+1d4)"
	)
	assert_str(HudTexts.feature_title(rogue.feature(Feature.ALERT))).is_equal("Alert")


func test_resources_of_the_fighter_and_the_rogue() -> void:
	var registry := DataRegistry.load_from()
	var fighter := Combatant.new(registry.character(&"fighter_lvl1"), Combatant.Side.PLAYER)
	fighter.spend_use(Feature.SECOND_WIND)
	fighter.spend_use(Feature.HEROIC_INSPIRATION)
	assert_str(HudTexts.resources_line(fighter)).is_equal("Second souffle : 1 / 2 · Inspiration : non")
	var rogue := Combatant.new(registry.character(&"rogue_lvl1"), Combatant.Side.PLAYER)
	assert_str(HudTexts.resources_line(rogue, true)).is_equal("Attaque sournoise (1d6) : utilisée ce tour-ci")


func test_tactical_label() -> void:
	var goblin := Combatant.new(Fixtures.goblin_minion(), Combatant.Side.ENEMY)
	goblin.number = 2
	goblin.hp = 3
	assert_str(HudTexts.tactical_label(goblin, false)).ends_with("2 · En sang")
	assert_str(HudTexts.tactical_label(goblin, true)).ends_with("2 · 3 / 7")


func test_weapon_tooltip_tells_when_a_picked_up_weapon_is_not_proficient_or_too_heavy() -> void:
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	var tooltip := HudTexts.weapon_tooltip(rogue, Fixtures.greatsword())
	assert_str(tooltip).contains(Texts.WEAPON_NOT_PROFICIENT).contains("Trop lourde (Force sous 13)")
	var fighter := Combatant.new(Fixtures.fighter_lvl1(), Combatant.Side.PLAYER)
	tooltip = HudTexts.weapon_tooltip(fighter, fighter.weapon_by_id(&"greatsword"))
	assert_str(tooltip).not_contains(Texts.WEAPON_NOT_PROFICIENT).not_contains("Trop lourde")
	# Une dague ramassée : maîtrisée, mais sans sa propriété Nick.
	tooltip = HudTexts.weapon_tooltip(fighter, Fixtures.dagger())
	assert_str(tooltip).not_contains(Texts.WEAPON_NOT_PROFICIENT).not_contains(
		Texts.MASTERY_DESCRIPTIONS[WeaponDef.NICK]
	)


## Ce que disent les capacités, par leur nom : prévision du Roublard,
## Chance du Halfelin, Savage Attacker.
func test_feature_names_in_the_tooltip_and_the_prompts() -> void:
	var registry := DataRegistry.load_from()
	var rogue := Combatant.new(registry.character(&"rogue_lvl1"), Combatant.Side.PLAYER)
	var fighter := Combatant.new(registry.character(&"fighter_lvl1"), Combatant.Side.PLAYER)
	var estimate := AttackEstimate.new()
	estimate.extra_damage.append(rogue.definition.feature(Feature.SNEAK_ATTACK))
	var shortsword := rogue.weapon_by_id(&"shortsword")
	assert_str(Texts.attack_tooltip(shortsword, estimate, false)).contains("★ Attaque sournoise comprise")
	var test := D20Test.new(rogue, D20Test.Kind.ABILITY_CHECK, CharacterDef.PERCEPTION, Dice.RollMode.NORMAL, 5, 15)
	test.roll = D20Roll.new(Dice.RollMode.NORMAL, [1], 1)
	var luck := rogue.definition.feature(Feature.HALFLING_LUCK)
	assert_str(PromptTexts.luck_prompt(LuckWindow.new(test, luck))).ends_with(
		"Chance du Halfelin : relancer le 1 ? (le nouveau jet s'impose)"
	)
	var result := AttackResult.new()
	result.attacker = fighter
	result.weapon = fighter.weapon_by_id(&"greatsword")
	var expression := DiceExpression.new(2, 6)
	var low := DiceRoll.new(expression, [1, 2] as Array[int])
	var high := DiceRoll.new(expression, [5, 6] as Array[int])
	var resume := func(_kept: DiceRoll, _dice: Dice) -> Array[CombatEvent]: return []
	var savage := fighter.definition.feature(Feature.SAVAGE_ATTACKER)
	var window := SavageAttackerWindow.new(result, low, high, resume, savage)
	assert_str(PromptTexts.savage_attacker_prompt(window)).is_equal(
		"Savage Attacker (Épée à deux mains) : deux jets de dégâts. Lequel garder ?"
	)


## Petites phrases des scènes, passées dans les classes de textes en 1.8.3 :
## mêmes textes qu'avant.
func test_short_phrases_of_the_scenes() -> void:
	assert_str(PromptTexts.answer_label(true)).is_equal("Oui (O)")
	assert_str(PromptTexts.answer_label(false)).is_equal("Non (N)")
	assert_str(PromptTexts.choice_option("Frapper", 1)).is_equal("Frapper (1)")
	assert_str(PromptTexts.influence_option(CharacterDef.INTIMIDATION, 2)).is_equal("Intimider : fuir (+ 2)")
	assert_str(HudTexts.hit_points_line(7, 12, 16)).is_equal("PV : 7 / 12 · CA : 16")
	assert_str(Texts.license_line("MIT")).is_equal("Licence : MIT")


## Une question nomme la capacité qui l'a ouverte, quel que soit son id :
## une autre capacité qui reprend le script de la Chance s'affiche sous son
## nom (avant la 1.8.3, l'invite cherchait la Chance par son id et plantait).
func test_a_question_names_the_feature_that_opened_it() -> void:
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	var test := D20Test.new(rogue, D20Test.Kind.ABILITY_CHECK, CharacterDef.PERCEPTION, Dice.RollMode.NORMAL, 5, 15)
	test.roll = D20Roll.new(Dice.RollMode.NORMAL, [1], 1)
	var other := HalflingLuckFeature.new()
	other.id = &"lucky_charm"
	other.display_name = "Porte-bonheur"
	assert_str(PromptTexts.luck_prompt(LuckWindow.new(test, other))).contains("Porte-bonheur : relancer le 1 ?")


## Les bulles des actions lisent leurs valeurs dans les fiches : une autre
## vitesse, un autre niveau, et la bulle suit.
func test_action_descriptions_read_the_values_of_the_sheets() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var party: Array[CharacterDef] = [Fixtures.fighter_lvl1(), Fixtures.rogue_lvl1()]
	var encounter := Fixtures.party_encounter(Vector2i(8, 8), starts, [Vector2i(5, 5)])
	var state := CombatState.create_party(encounter, party)
	var fighter := state.combatants[0]
	var rogue := state.combatants[1]
	var wand := Fixtures.wand_of_magic_missiles()
	Inventory.keep_found(rogue, wand, 1)
	rogue.quantities[wand.id] = wand.charges
	assert_str(HudTexts.action_description(state, fighter, SecondWindAction.ID)).is_equal(
		"Regagnez 1d10 + 1 PV. 2 utilisations ; un repos court en rend 1."
	)
	assert_str(HudTexts.action_description(state, fighter, StandUpAction.ID)).is_equal(
		"Coûte la moitié de votre vitesse (3 cases)."
	)
	assert_str(HudTexts.action_description(state, rogue, MagicAction.ID)).is_equal(
		(
			"Baguette : Projectile magique, 1 à 3 charges, 3 à 5 fléchettes de 1d4 + 1 qui touchent toujours,"
			+ " à répartir entre les créatures en vue (24 cases)."
		)
	)
	assert_str(HudTexts.action_description(state, fighter, StandardAction.DODGE)).is_equal(
		Texts.ACTION_DESCRIPTIONS[StandardAction.DODGE]
	)
	fighter.definition.level = 3
	fighter.definition.speed_feet = 20
	assert_str(HudTexts.action_description(state, fighter, SecondWindAction.ID)).starts_with("Regagnez 1d10 + 3 PV.")
	assert_str(HudTexts.action_description(state, fighter, StandUpAction.ID)).contains("(2 cases)")


func test_demo_console_lines() -> void:
	var encounter := Fixtures.encounter(Vector2i(8, 8), Vector2i(0, 0), [Vector2i(5, 5)])
	var state := Fixtures.solo_combat(encounter, Fixtures.bare_fighter())
	state.round = 3
	state.combatants[1].hp = 0
	state.winner = Combatant.Side.PLAYER
	assert_str(DemoTexts.summary(state)).is_equal(
		"Résumé : victoire au round 3, Guerrier 12 / 12 PV, Gobelin guerrier 0 / 10 PV."
	)
	state.winner = Combatant.Side.ENEMY
	assert_str(DemoTexts.summary(state)).starts_with("Résumé : défaite au round 3,")
	var record := CombatRecord.new()
	record.seed_value = 42
	record.entries = [{"action": &"end_turn"}]
	assert_str(DemoTexts.replay_started(record)).is_equal("rejeu : graine 42, 1 choix du joueur.")
	assert_str(DemoTexts.replay_diverged(2, {}, DemoTexts.UNREADABLE_CHOICE)).is_equal(
		"rejeu : le choix 2 ({  }) ne correspond plus au combat : choix illisible."
	)


# --- Récit : bourse et repos long --------------------------------------------


func test_a_choice_label_tells_its_test_and_its_price() -> void:
	var choice := ChoiceDef.new()
	choice.text = "Payer le passeur"
	assert_str(StoryTexts.choice_label(choice)).is_equal("Payer le passeur")
	choice.cost = 5
	assert_str(StoryTexts.choice_label(choice)).is_equal("Payer le passeur (5 po)")
	choice.skill = &"persuasion"
	choice.dc = 12
	assert_str(StoryTexts.choice_label(choice)).is_equal("Payer le passeur (Persuasion, DD 12 ; 5 po)")


func test_a_long_rest_line_tells_what_came_back() -> void:
	var result := LongRestResult.new()
	assert_str(LogTexts.long_rest_line("Roublard", result)).is_equal("Repos long : Roublard n'a besoin de rien.")
	result.healed = 6
	result.regained.append(DataRegistry.default().character(&"fighter_lvl1").feature(Feature.SECOND_WIND))
	result.recharged[&"wand_of_magic_missiles"] = 4
	assert_str(LogTexts.long_rest_line("Guerrier", result)).is_equal(
		"Repos long : Guerrier regagne 6 PV et retrouve Second souffle. À l'aube : Baguette +4 charges."
	)


func test_enemies_fled_line_names_the_runaways() -> void:
	var ganger := Combatant.new(Fixtures.press_ganger(), Combatant.Side.ENEMY, Vector2i.ZERO)
	var boss := Combatant.new(Fixtures.press_boss(), Combatant.Side.ENEMY, Vector2i.ONE)
	var alone: Array[Combatant] = [boss]
	assert_str(LogTexts.enemies_fled_line(EnemiesFledEvent.new(alone))).is_equal(
		"Chef des racoleurs prend la fuite et quitte le combat."
	)
	var both: Array[Combatant] = [ganger, boss]
	assert_str(LogTexts.enemies_fled_line(EnemiesFledEvent.new(both))).is_equal(
		"Racoleur et Chef des racoleurs prennent la fuite et quittent le combat."
	)


func test_damage_defense_lines() -> void:
	var goblin := Combatant.new(Fixtures.goblin_warrior(), Combatant.Side.ENEMY, Vector2i.ZERO)
	var dealt := DamageDealtEvent.new(goblin, 3, DamageType.Type.FIRE, 7)
	dealt.rolled = 7
	dealt.defense = DamageDefenses.Defense.RESISTANT
	assert_str(LogTexts.damage_defense_line(dealt)).is_equal(
		"Gobelin guerrier résiste aux dégâts de feu : 3 au lieu de 7."
	)
	dealt.defense = DamageDefenses.Defense.IMMUNE
	assert_str(LogTexts.damage_defense_line(dealt)).is_equal(
		"Gobelin guerrier est immunisé contre les dégâts de feu : aucun dégât."
	)
	dealt.defense = DamageDefenses.Defense.NONE
	assert_str(LogTexts.damage_defense_line(dealt)).is_empty()


func test_the_sheet_lists_damage_resistances() -> void:
	var thorgrim := Combatant.new(Fixtures.thorgrim_lvl1(), Combatant.Side.PLAYER, Vector2i.ZERO)
	assert_str(HudTexts.sheet_details(thorgrim, false, true)).contains("Résistances[/b]")
	assert_str(HudTexts.sheet_details(thorgrim, false, true)).contains("dégâts de poison")


func test_condition_save_and_weapon_lines() -> void:
	var thorgrim := Combatant.new(Fixtures.thorgrim_lvl1(), Combatant.Side.PLAYER, Vector2i.ZERO)
	var goblin := Combatant.new(Fixtures.goblin_warrior(), Combatant.Side.ENEMY, Vector2i.ONE)
	var rolls: Array[int] = [7, 15]
	var roll := D20Roll.new(Dice.RollMode.ADVANTAGE, rolls, 15)
	var event := SavingThrowRolledEvent.new(
		thorgrim, Abilities.Ability.CONSTITUTION, roll, 4, 11, true, Effect.POISONED, goblin
	)
	assert_str(LogTexts.saving_throw_rolled_line(event)).is_equal(
		"Thorgrim, contre l'état Empoisonné : sauvegarde de Constitution 15 [7, 15] + 4 = 19 contre DD 11, réussie."
	)
	var weapon := Fixtures.scimitar()
	weapon.on_hit_condition = Effect.POISONED
	weapon.on_hit_save_dc = 11
	assert_str(HudTexts.on_hit_condition_line(weapon)).is_equal(
		"Touché : sauvegarde de Constitution DD 11, ou Empoisonné jusqu'au début du prochain tour de l'attaquant."
	)


func test_bless_lines() -> void:
	var thorgrim := Combatant.new(Fixtures.thorgrim_lvl1(), Combatant.Side.PLAYER, Vector2i.ZERO)
	var rollo := Combatant.new(Fixtures.rollo_lvl1(), Combatant.Side.PLAYER, Vector2i.ONE)
	var targets: Array[Combatant] = [thorgrim, rollo]
	var cast := EffectSpellCastEvent.new(thorgrim, Fixtures.bless(), targets, 1)
	var expected := (
		"Thorgrim lance Bénédiction (emplacement de niveau 1) sur Thorgrim et Rollo : +1d4 à leurs jets "
		+ "d'attaque et de sauvegarde, tant qu'il garde sa Concentration (une minute au plus). Reste 1 emplacement."
	)
	assert_str(LogTexts.effect_spell_cast_line(cast)).is_equal(expected)
	var shielded: Array[Combatant] = [rollo]
	var shield := EffectSpellCastEvent.new(thorgrim, THORGRIM_LVL2.spells.back(), shielded, 0)
	assert_str(LogTexts.effect_spell_cast_line(shield)).is_equal(
		(
			"Thorgrim lance Bouclier de la foi (emplacement de niveau 1) sur Rollo : +2 à sa CA, tant qu'il garde"
			+ " sa Concentration (10 minutes au plus). Reste 0 emplacement."
		)
	)
	(
		assert_str(
			LogTexts.concentration_lost_line(
				ConcentrationLostEvent.new(thorgrim, ConcentrationLostEvent.DOWN, Fixtures.bless())
			)
		)
		. is_equal("Thorgrim tombe : sa Concentration cesse, Bénédiction prend fin.")
	)
	(
		assert_str(
			LogTexts.concentration_lost_line(ConcentrationLostEvent.new(thorgrim, ConcentrationLostEvent.DAMAGE))
		)
		. is_equal("Le sort préparé de Thorgrim se dissipe.")
	)
	var rolls: Array[int] = [8]
	var save := DeathSaveRolledEvent.new(rollo, D20Roll.new(Dice.RollMode.NORMAL, rolls, 8))
	save.success = true
	save.blessing = 2
	assert_str(LogTexts.death_save_rolled_line(save)).is_equal(
		"Jet contre la mort de Rollo : 8 + 2 = 10 (Bénédiction), réussite (0 réussite, 0 échec)."
	)
	assert_str(LogTexts.join_names(PackedStringArray(["A", "B", "C"]))).is_equal("A, B et C")


func test_the_hands_line_shows_the_shield() -> void:
	var encounter := Fixtures.encounter(Vector2i(8, 8), Vector2i(0, 0), [Vector2i(5, 5)])
	var state := Fixtures.solo_combat(encounter, Fixtures.thorgrim_lvl1())
	assert_str(HudTexts.hands_line(state, state.combatants[0])).is_equal("Mains : Épée longue · Bouclier")


func test_potion_lines() -> void:
	var encounter := Fixtures.party_encounter(
		Vector2i(8, 8), [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], [Vector2i(5, 5)] as Array[Vector2i]
	)
	var party: Array[CharacterDef] = [Fixtures.thorgrim_lvl1(), Fixtures.fighter_lvl1()]
	var state := CombatState.create_party(encounter, party)
	var thorgrim := state.combatants[0]
	var fighter := state.combatants[1]
	var potion := TreasureFixtures.potion_of_healing()
	Inventory.keep_found(thorgrim, potion, 2)
	(
		assert_str(HudTexts.action_description(state, thorgrim, PotionAction.ID))
		. is_equal(
			"Boire une potion de soins, ou la faire boire à une créature au contact : elle regagne 2d4 + 2 PV. Reste 2 potions."
		)
	)
	assert_str(HudTexts.action_description(state, fighter, PotionAction.ID)).is_empty()
	var roll := DiceRoll.new(DiceExpression.parse("2d4+2"), [2, 3])
	thorgrim.hp = 8
	assert_str(LogTexts.potion_drunk_line(PotionDrunkEvent.new(thorgrim, thorgrim, potion, roll, 7, 1))).is_equal(
		"Thorgrim boit une potion de soins : +7 PV (2d4+2 : 2 + 3 + 2), 8 PV. Reste 1 potion."
	)
	fighter.hp = 7
	assert_str(LogTexts.potion_drunk_line(PotionDrunkEvent.new(thorgrim, fighter, potion, roll, 7, 0))).is_equal(
		(
			"Thorgrim fait boire une potion de soins à Guerrier : +7 PV (2d4+2 : 2 + 3 + 2), 7 PV."
			+ " Guerrier reprend connaissance, à terre. Plus de potion."
		)
	)


## Étincelle divine : sa bulle, avec les valeurs de la fiche, et ses lignes
## du journal, soins puis dégâts. La fiche du jeu, pour le nom de sa
## capacité.
func test_divine_spark_lines() -> void:
	var encounter := Fixtures.party_encounter(
		Vector2i(8, 8), [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], [Vector2i(5, 5)] as Array[Vector2i]
	)
	var party: Array[CharacterDef] = [THORGRIM_LVL2, Fixtures.fighter_lvl1()]
	var state := CombatState.create_party(encounter, party)
	var thorgrim := state.combatants[0]
	var fighter := state.combatants[1]
	var goblin := state.combatants[2]
	assert_str(HudTexts.action_description(state, thorgrim, DivineSparkAction.ID)).is_equal(
		(
			"Conduit divin, à 30 ft (6 cases) : 1d8 + 3 PV rendus à un allié, ou autant de dégâts radiants à un"
			+ " ennemi (sauvegarde de Constitution DD 13, la moitié si elle est réussie). 2 utilisations ; un"
			+ " repos court en rend 1."
		)
	)
	assert_str(HudTexts.action_description(state, fighter, DivineSparkAction.ID)).is_empty()
	var roll := DiceRoll.new(DiceExpression.parse("1d8+3"), [6])
	var healed := DivineSparkUsedEvent.new(thorgrim, fighter, roll)
	healed.healing = true
	healed.amount = 9
	healed.hp_after = 9
	assert_str(FeatureLogTexts.divine_spark_used_line(healed)).is_equal(
		(
			"Thorgrim lance une Étincelle divine sur Guerrier (Conduit divin) : +9 PV (1d8+3 : 6 + 3), 9 PV."
			+ " Guerrier reprend connaissance, à terre."
		)
	)
	var harmed := DivineSparkUsedEvent.new(thorgrim, goblin, roll)
	harmed.dc = 13
	(
		assert_str(FeatureLogTexts.divine_spark_used_line(harmed))
		. is_equal(
			(
				"Thorgrim lance une Étincelle divine sur Gobelin guerrier (Conduit divin) : 9 dégâts radiants (1d8+3 : 6 + 3),"
				+ " sauvegarde de Constitution DD 13 pour la moitié."
			)
		)
	)


## Chaque compétence a son nom, pour la fiche et les tests du récit.
func test_every_skill_has_a_name() -> void:
	for skill: StringName in CharacterDef.SKILL_ABILITIES:
		assert_bool(Texts.SKILL_NAMES.has(skill)).override_failure_message(skill).is_true()


func test_font_of_magic_lines() -> void:
	var state := Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(8, 8), Vector2i.ZERO, [Vector2i(5, 5)] as Array[Vector2i]), MALEVIR_LVL2
	)
	var malevir := state.combatants[0]
	assert_str(HudTexts.action_description(state, malevir, CreateSpellSlotAction.ID)).is_equal(
		(
			"Source de magie : 2 points de sorcellerie font un emplacement de sort de niveau 1, jusqu'à 3"
			+ " emplacements. Reste 2 points."
		)
	)
	assert_str(HudTexts.action_description(state, malevir, ConvertSpellSlotAction.ID)).is_equal(
		(
			"Source de magie, sans action : un emplacement de sort devient 1 point de sorcellerie, jusqu'à 2"
			+ " points. Reste 2 points."
		)
	)
	malevir.spend_use(Feature.SPELLCASTING)
	malevir.resources[Feature.FONT_OF_MAGIC] = 0
	malevir.resources[Feature.SPELLCASTING] = 3
	assert_str(FeatureLogTexts.font_of_magic_used_line(FontOfMagicUsedEvent.new(malevir, true))).is_equal(
		"Malevir crée un emplacement de sort avec 2 points de sorcellerie : 3 emplacements, 0 point."
	)
	malevir.resources[Feature.FONT_OF_MAGIC] = 1
	malevir.resources[Feature.SPELLCASTING] = 2
	assert_str(FeatureLogTexts.font_of_magic_used_line(FontOfMagicUsedEvent.new(malevir, false))).is_equal(
		"Malevir change un emplacement de sort en point de sorcellerie : 2 emplacements, 1 point."
	)


func test_metamagic_lines() -> void:
	var state := Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(8, 8), Vector2i.ZERO, [Vector2i(5, 5)] as Array[Vector2i]), MALEVIR_LVL2
	)
	var malevir := state.combatants[0]
	var other := state.combatants[1]
	assert_str(HudTexts.metamagic_tooltip(malevir, MetamagicFeature.CAREFUL_SPELL)).is_equal(
		(
			"Pour le prochain sort de zone : vos alliés pris dans la zone (jusqu'à 2) réussissent leur"
			+ " sauvegarde et ne subissent rien.\nCoûte 1 point de sorcellerie ; il vous en reste 2."
		)
	)
	var burning_hands := load("res://data/spells/burning_hands.tres") as SpellDef
	var nobody: Array[Combatant] = []
	malevir.resources[Feature.FONT_OF_MAGIC] = 1
	var careful := MetamagicUsedEvent.new(malevir, burning_hands, MetamagicFeature.CAREFUL_SPELL, nobody)
	assert_str(FeatureLogTexts.metamagic_used_line(careful)).is_equal(
		"Malevir lance Mains brûlantes en Sort prudent (1 point de sorcellerie, reste 1) : aucun allié dans la zone."
	)
	careful.protected = [malevir, other] as Array[Combatant]
	assert_str(FeatureLogTexts.metamagic_used_line(careful)).ends_with(
		": Malevir et %s sont épargnés." % other.display_name
	)


func test_sleep_lines() -> void:
	var state := Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(8, 8), Vector2i.ZERO, [Vector2i(5, 5)] as Array[Vector2i]), MALEVIR_LVL2
	)
	var malevir := state.combatants[0]
	var sleep := load("res://data/spells/sleep.tres") as SpellDef
	assert_str(HudTexts.spell_tooltip(state, malevir, sleep)).contains(
		(
			"Sphère de 5 ft de rayon (1 case), centrée à 12 cases : les ennemis pris dedans font une sauvegarde"
			+ " de Sagesse DD 12."
		)
	)
	var goblin := state.combatants[1]
	assert_str(LogTexts.fell_asleep_line(CombatantFellAsleepEvent.new(goblin))).is_equal(
		"%s rate encore sa sauvegarde et s'endort : inconscient, à terre." % goblin.display_name
	)
	var fighter := state.combatants[0]
	assert_str(LogTexts.woken_line(CombatantWokenEvent.new(goblin, fighter))).is_equal(
		"%s secoue %s pour le tirer du sommeil." % [fighter.display_name, goblin.display_name]
	)
	assert_str(TurnTexts.intent(WakeAction.new(goblin, fighter))).is_equal("Réveille %s" % fighter.short_name())


## Ticket #190 : un sort ou la Magie sans cible possible dit qu'aucun ennemi
## n'est à portée, et non « Choix impossible. » ; les autres refus gardent
## leur phrase.
func test_a_targeted_refusal_without_target_names_the_missing_enemy() -> void:
	assert_str(HudTexts.targeted_refusal(Action.INVALID_CHOICE)).contains(Texts.SPELL_NO_TARGET)
	assert_str(HudTexts.targeted_refusal(Action.NO_USES_LEFT)).is_equal(HudTexts.refusal(Action.NO_USES_LEFT))


## « Tour d'Alaina », pas « Tour de Alaina » (relevé du casseur, Q5).
func test_de_elides_before_a_vowel() -> void:
	assert_str(Texts.of("Alaina")).is_equal("d'Alaina")
	assert_str(Texts.of("Élise")).is_equal("d'Élise")
	assert_str(Texts.of("Rollo")).is_equal("de Rollo")
	assert_str(Texts.of("")).is_equal("de ")
