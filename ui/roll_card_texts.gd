## Textes de la carte de jet : un contenu (RollCardContent) par événement
## qui lance des dés. Les nombres viennent de l'événement, le détail du bonus
## d'une question posée aux règles (BonusPart) : rien n'est recalculé ici.
class_name RollCardTexts
extends RefCounted

const DIFFICULTY := "DD"
const HIT := "TOUCHÉ"
const MISS := "RATÉ"
const CRITICAL := "CRITIQUE"
const SUCCESS := "RÉUSSI"
const FAILURE := "ÉCHEC"
const FOUND := "TROUVÉ"
const NOTHING_FOUND := "PERSONNE"
const AUTO_FAILED := "Échec automatique."
const LUCK := "Chance du Halfelin : le 1 est relancé."
const HELPED := "Aidé par %s : avantage."
## Un bonus que les règles ne détaillent pas : une seule ligne.
const BONUS := "bonus"
## Abri partiel contre une zone d'effet (sauvegarde de Dextérité).
const COVER := "abri"
const ABILITY_NAMES: Dictionary[Abilities.Ability, String] = {
	Abilities.Ability.STRENGTH: "Force",
	Abilities.Ability.DEXTERITY: "Dextérité",
	Abilities.Ability.CONSTITUTION: "Constitution",
	Abilities.Ability.INTELLIGENCE: "Intelligence",
	Abilities.Ability.WISDOM: "Sagesse",
	Abilities.Ability.CHARISMA: "Charisme",
}
const SOURCE_NAMES: Dictionary[BonusPart.Source, String] = {
	BonusPart.Source.PROFICIENCY: "maîtrise",
	BonusPart.Source.EXPERTISE: "expertise",
	BonusPart.Source.OTHER: "autre",
	BonusPart.Source.MAGIC: "magie",
}


static func attack(result: AttackResult) -> RollCardContent:
	var content := RollCardContent.new()
	content.headline = LogTexts.attack_headline(result)
	_roll(content, result.roll, result.total(), result.roll.luck_rerolls > 0)
	_against(content, Texts.ARMOR_CLASS, result.target_armor_class, result.target)
	if result.cover_bonus > 0:
		content.against_name += " (%s)" % HudTexts.cover_text(result.cover_bonus)
	_bonus(content, result.attacker.attack_bonus_parts(result.weapon), result.bonus - result.blessing)
	_blessing(content, result.blessing)
	content.stamp = MISS
	if result.hit:
		content.stamp = CRITICAL if result.critical else HIT
		content.detail_lines.insert(0, _damage_line(result))
	var by_player := result.attacker.side == Combatant.Side.PLAYER
	content.mood = RollCardContent.mood_of(by_player == result.hit, by_player and result.critical)
	var advantage := LogTexts.advantage_text(result.advantage)
	if not advantage.is_empty():
		content.detail_lines.append(_sentence(advantage))
	return content


static func concentration(event: SavingThrowRolledEvent) -> RollCardContent:
	var name := "%s (concentration)" % Texts.TEST_NAMES[D20Test.CONSTITUTION_SAVE]
	var content := _check(event.combatant, name, event.roll, event.total(), event.lucky)
	_against(content, DIFFICULTY, event.dc, null)
	var ability := Abilities.Ability.CONSTITUTION
	_bonus(content, event.combatant.definition.saving_throw_bonus_parts(ability), event.bonus - event.blessing)
	_blessing(content, event.blessing)
	return _outcome(content, event.combatant, event.success)


static func influence(event: InfluenceAttemptedEvent) -> RollCardContent:
	var content := _skill_check(event.combatant, event.skill, event.roll, event.bonus, event.total(), event.lucky)
	_against(content, DIFFICULTY, event.dc, event.target)
	return _outcome(content, event.combatant, event.success)


static func study(event: StudyAttemptedEvent) -> RollCardContent:
	var content := _skill_check(event.combatant, event.skill, event.roll, event.bonus, event.total(), event.lucky)
	_against(content, DIFFICULTY, event.dc, event.target)
	return _outcome(content, event.combatant, event.success)


static func escape(event: EscapeAttemptedEvent) -> RollCardContent:
	var content := _skill_check(event.combatant, event.skill, event.roll, event.bonus, event.total(), event.lucky)
	_against(content, DIFFICULTY, event.dc, event.grappler)
	return _outcome(content, event.combatant, event.success)


## Agripper, Pousser, zone d'effet : la cible fait son jet de sauvegarde,
## ou le rate d'office (inconsciente) sans lancer de dé.
static func saving_throw(event: SavingThrowRolledEvent) -> RollCardContent:
	var name := "Sauvegarde de %s" % ABILITY_NAMES[event.ability]
	var content := RollCardContent.new()
	content.headline = "%s : %s" % [event.combatant.display_name, name]
	_against(content, DIFFICULTY, event.dc, event.source)
	if event.auto_failed:
		content.detail_lines.append(AUTO_FAILED)
	else:
		_roll(content, event.roll, event.total(), event.lucky)
		var parts := event.combatant.definition.saving_throw_bonus_parts(event.ability)
		_bonus(content, parts, event.bonus - event.cover - event.blessing)
		if event.cover > 0:
			content.bonus_lines.append("%s %s" % [LogTexts.signed(event.cover), COVER])
		_blessing(content, event.blessing)
	return _outcome(content, event.combatant, event.success)


## Stabiliser : Médecine du soigneur, le jet arrange le camp du mourant.
static func stabilize(event: StabilizeAttemptedEvent) -> RollCardContent:
	var content := _skill_check(
		event.helper, CharacterDef.MEDICINE, event.roll, event.bonus, event.total(), event.lucky
	)
	_against(content, DIFFICULTY, HelpAction.STABILIZE_DC, event.patient)
	return _outcome(content, event.patient, event.success)


static func death_save(event: DeathSaveRolledEvent) -> RollCardContent:
	var content := _check(
		event.combatant,
		Texts.TEST_NAMES[D20Test.DEATH_SAVE],
		event.roll,
		event.roll.natural + event.blessing,
		event.lucky
	)
	_against(content, DIFFICULTY, HitPoints.DEATH_SAVE_DC, null)
	_blessing(content, event.blessing)
	_outcome(content, event.combatant, event.success)
	if event.revived:
		content.stamp = CRITICAL
		content.mood = RollCardContent.mood_of(event.combatant.side == Combatant.Side.PLAYER, true)
	content.detail_lines.append(
		"%s, %s." % [HudTexts.count(event.successes, "réussite"), HudTexts.count(event.failures, "échec")]
	)
	return content


static func hide(event: HideAttemptedEvent) -> RollCardContent:
	var content := _skill_check(
		event.combatant, CharacterDef.STEALTH, event.roll, event.bonus, event.total(), event.lucky
	)
	_against(content, DIFFICULTY, Stealth.HIDE_DC, null)
	return _outcome(content, event.combatant, event.success)


## Chercher : pas de difficulté fixe, le jet se compare à la Discrétion de
## chaque ennemi caché.
static func search(event: SearchAttemptedEvent) -> RollCardContent:
	var content := _skill_check(
		event.combatant, CharacterDef.PERCEPTION, event.roll, event.bonus, event.total(), event.lucky
	)
	var found := not event.found.is_empty()
	_outcome(content, event.combatant, found)
	content.stamp = FOUND if found else NOTHING_FOUND
	if found:
		var names: PackedStringArray = []
		for enemy in event.found:
			names.append(enemy.display_name)
		content.detail_lines.append("%s." % ", ".join(names))
	return content


## Test du récit (StoryTest : compétence ou sauvegarde) : pas de
## combattant, le personnage du groupe et l'allié qui l'aide.
static func story_check(check: StoryTest, helper: CharacterDef) -> RollCardContent:
	var content := RollCardContent.new()
	var test := check.test
	content.headline = "%s : %s" % [check.definition.display_name, StoryTexts.test_name(test.label)]
	_roll(content, test.roll, test.total(), test.roll.luck_rerolls > 0)
	_bonus(content, check.bonus_parts, test.bonus - test.tactical_mind_roll)
	if test.tactical_mind_roll > 0:
		content.bonus_lines.append("%s %s" % [LogTexts.signed(test.tactical_mind_roll), Texts.TACTICAL_MIND])
	_against(content, DIFFICULTY, test.target_number, null)
	if helper != null:
		content.detail_lines.append(HELPED % helper.display_name)
	content.stamp = SUCCESS if test.is_success() else FAILURE
	content.mood = RollCardContent.mood_of(test.is_success())
	return content


## Un jet sans d20 (soins, projectiles magiques) : la phrase du journal.
static func line_only(line: String, good_for_player: bool) -> RollCardContent:
	var content := RollCardContent.new()
	content.headline = line
	content.mood = RollCardContent.mood_of(good_for_player)
	return content


## « + 3 Force », « + 2 maîtrise ».
static func bonus_line(part: BonusPart) -> String:
	var name: String = (
		ABILITY_NAMES[part.ability] if part.source == BonusPart.Source.ABILITY else SOURCE_NAMES[part.source]
	)
	return "%s %s" % [LogTexts.signed(part.value), name]


static func _check(combatant: Combatant, test_name: String, roll: D20Roll, total: int, lucky: bool) -> RollCardContent:
	var content := RollCardContent.new()
	content.headline = "%s : %s" % [combatant.display_name, test_name]
	_roll(content, roll, total, lucky)
	return content


static func _skill_check(
	combatant: Combatant, skill: StringName, roll: D20Roll, bonus: int, total: int, lucky: bool
) -> RollCardContent:
	var name: String = Texts.SKILL_NAMES.get(skill, str(skill))
	var content := _check(combatant, name, roll, total, lucky)
	_bonus(content, combatant.definition.skill_bonus_parts(skill), bonus)
	return content


static func _roll(content: RollCardContent, roll: D20Roll, total: int, lucky: bool) -> void:
	content.dice = roll.rolls.duplicate()
	content.kept = maxi(0, roll.rolls.find(roll.natural))
	content.total = total
	if lucky:
		content.detail_lines.append(LUCK)


static func _against(content: RollCardContent, label: String, number: int, who: Combatant) -> void:
	content.against_label = label
	content.against_number = number
	content.against_name = who.short_name() if who != null else ""


## Le détail des règles s'il donne bien le bonus du jet ; sinon (une
## capacité que le détail ne connaît pas encore) une seule ligne, juste.
static func _bonus(content: RollCardContent, parts: Array[BonusPart], bonus: int) -> void:
	if BonusPart.total(parts) != bonus:
		content.bonus_lines.append("%s %s" % [LogTexts.signed(bonus), BONUS])
		return
	for part in parts:
		content.bonus_lines.append(bonus_line(part))


## « +3 Bénédiction » : le d4 de Bénédiction, s'il y en a un.
static func _blessing(content: RollCardContent, blessing: int) -> void:
	if blessing > 0:
		content.bonus_lines.append("%s %s" % [LogTexts.signed(blessing), Texts.BLESSING])


static func _outcome(content: RollCardContent, combatant: Combatant, success: bool) -> RollCardContent:
	content.stamp = SUCCESS if success else FAILURE
	content.mood = RollCardContent.mood_of((combatant.side == Combatant.Side.PLAYER) == success)
	return content


## « 9 dégâts tranchants (2d6+3 : 4 + 2 + 3) », puis les dés en plus.
static func _damage_line(result: AttackResult) -> String:
	var line := (
		"%d dégâts %s (%s)"
		% [result.damage, Texts.damage_type(result.damage_type), LogTexts.damage_detail(result.damage_roll)]
	)
	for feature in result.extra_damage:
		line += (
			" ; %s, %s" % [LogTexts.extra_damage_label(feature), LogTexts.damage_detail(result.extra_damage[feature])]
		)
	return line + "."


static func _sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1) + "."
