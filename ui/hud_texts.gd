# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
## Textes de l'interface du combat : bulles au survol, menu d'actions,
## fiche au clic droit, vue tactique, panneau du personnage et pastilles
## d'initiative (voir Texts pour les mots et les couleurs communs).
class_name HudTexts
extends RefCounted


## Phrase de la bulle d'une action, avec les valeurs de la fiche de
## `combatant` : soins et utilisations de Second Wind, coût pour se relever,
## charges et fléchettes de son objet magique, potions qui restent. Vide si
## la fiche n'a pas ce qu'il faut (Second Wind sans la capacité, Magie sans
## objet magique, Potion sans potion).
static func action_description(state: CombatState, combatant: Combatant, id: StringName) -> String:
	var text: String = Texts.ACTION_DESCRIPTIONS[id]
	match id:
		SecondWindAction.ID:
			var feature := combatant.definition.feature(Feature.SECOND_WIND) as SecondWindFeature
			if feature == null:
				return ""
			var healing := DiceExpression.parse(feature.healing_dice).with_modifier(combatant.definition.level)
			return text % [_spaced(healing), feature.uses_at(combatant.definition.level), feature.short_rest_regain]
		ActionSurgeAction.ID:
			var surge := combatant.definition.feature(Feature.ACTION_SURGE)
			if surge == null:
				return ""
			return text % surge.uses_at(combatant.definition.level)
		CreateSpellSlotAction.ID, ConvertSpellSlotAction.ID:
			var font := combatant.definition.feature(Feature.FONT_OF_MAGIC)
			if font == null:
				return ""
			var points := count(combatant.uses_left(Feature.FONT_OF_MAGIC), "point")
			if id == ConvertSpellSlotAction.ID:
				return text % [font.uses_at(combatant.definition.level), points]
			return text % [CreateSpellSlotAction.COST, CreateSpellSlotAction.max_slots(combatant), points]
		DivineSparkAction.ID:
			var channel := combatant.definition.feature(Feature.CHANNEL_DIVINITY)
			if channel == null:
				return ""
			return (
				text
				% [
					DivineSparkAction.RANGE_FEET,
					Texts.squares(DivineSparkAction.RANGE_FEET / Movement.FEET_PER_SQUARE),
					_spaced(DivineSparkAction.expression(combatant)),
					AreaSpells.save_dc(state, combatant),
					channel.uses_at(combatant.definition.level),
					channel.short_rest_regain,
				]
			)
		TurnUndeadAction.ID:
			var channel := combatant.definition.feature(Feature.CHANNEL_DIVINITY)
			if channel == null:
				return ""
			return (
				text
				% [
					TurnUndeadAction.RANGE_FEET,
					Texts.squares(TurnUndeadAction.RANGE_FEET / Movement.FEET_PER_SQUARE),
					AreaSpells.save_dc(state, combatant),
					channel.uses_at(combatant.definition.level),
					channel.short_rest_regain,
				]
			)
		InnateSorceryAction.ID:
			var sorcery := combatant.definition.feature(Feature.INNATE_SORCERY)
			if sorcery == null:
				return ""
			var dc := AreaSpells.save_dc(state, combatant)
			if not Effects.has_effect(state, combatant, Effect.INNATE_SORCERY):
				dc += 1
			return text % [dc, sorcery.uses_at(combatant.definition.level)]
		StandUpAction.ID:
			return text % Texts.squares(StandUpAction.squares_needed(state, combatant))
		MagicAction.ID:
			var item := MagicAction.magic_item_of(combatant)
			if item == null:
				return ""
			return (
				text
				% [
					item.button_name(),
					item.spell.display_name,
					item.max_charges_per_use,
					MagicAction.darts_for(item, 1),
					MagicAction.darts_for(item, item.max_charges_per_use),
					_spaced(DiceExpression.parse(item.spell.damage_dice)),
					Texts.squares(Movement.squares(item.spell.range_feet)),
				]
			)
		PotionAction.ID:
			var potion := PotionAction.potion_of(combatant)
			if potion == null:
				return ""
			return (
				text
				% [
					potion.display_name.to_lower(),
					_spaced(DiceExpression.parse(potion.healing_dice)),
					count(combatant.quantity_of(potion.id), "potion"),
				]
			)
	return text


## Bulle d'un sort de la page Sorts : « Sort de niveau 1 · composantes V,
## S » (ou « Sort mineur »), ce qu'il fait, puis les emplacements qui
## restent à `combatant` (ou « à volonté » pour un sort mineur).
static func spell_tooltip(state: CombatState, combatant: Combatant, spell: SpellDef) -> String:
	var components: PackedStringArray = []
	if spell.verbal:
		components.append("V")
	if spell.somatic:
		components.append("S")
	var kind := "Sort mineur" if spell.is_cantrip() else "Sort de niveau %d" % spell.level
	if spell.casting_time != SpellDef.CastingTime.ACTION:
		kind += " · %s" % Texts.COST_NAMES[CastSpellAction.cost_of(spell)].to_lower()
	var lines: PackedStringArray = ["%s · composantes %s" % [kind, ", ".join(components)]]
	if spell.has_area_effect():
		(
			lines
			. append(
				(
					Texts.SLEEP_SPELL_LINE
					% [
						spell.area_feet,
						Texts.squares(Movement.squares(spell.area_feet)),
						Texts.squares(Movement.squares(spell.range_feet)),
						Texts.SAVE_NAMES[spell.save_ability],
						AreaSpells.save_dc(state, combatant),
					]
				)
			)
		)
	elif spell.has_area():
		lines.append_array(_area_lines(state, combatant, spell))
	elif spell.is_healing():
		lines.append(_healing_line(combatant, spell))
	elif spell.target_effect == Effect.SHIELD_OF_FAITH:
		lines.append(
			(
				Texts.SHIELD_OF_FAITH_SPELL_LINE
				% [Texts.squares(Movement.squares(spell.range_feet)), ArmorClass.SHIELD_OF_FAITH_BONUS]
			)
		)
	elif spell.has_target_effect():
		(
			lines
			. append(
				(
					Texts.BLESS_SPELL_LINE
					% [
						count(CastSpellAction.targets_for(spell), "créature"),
						Texts.squares(Movement.squares(spell.range_feet)),
						BlessSpell.DIE,
					]
				)
			)
		)
	elif spell.casting_time == SpellDef.CastingTime.REACTION:
		lines.append(Texts.SHIELD_SPELL_LINE % ShieldSpell.ARMOR_CLASS_BONUS)
	elif spell.has_target_save():
		(
			lines
			. append(
				(
					Texts.SAVE_SPELL_LINE
					% [
						Texts.squares(Movement.squares(spell.range_feet)),
						Texts.SAVE_NAMES[spell.save_ability],
						AreaSpells.save_dc(state, combatant),
						_spaced(DiceExpression.parse(spell.damage_dice)),
						Texts.damage_type(spell.damage_type),
					]
				)
			)
		)
	elif spell.has_attack_roll():
		(
			lines
			. append(
				(
					"%s (%s) : %s dégâts %s, %s."
					% [
						Texts.SPELL_ATTACK_NAMES[spell.attack],
						Texts.compact_signed(combatant.attack_bonus(spell.as_weapon())),
						_spaced(DiceExpression.parse(spell.damage_dice)),
						Texts.damage_type(spell.damage_type),
						(
							Texts.SPELL_TOUCH
							if spell.attack == SpellDef.Attack.MELEE
							else "jusqu'à %s" % Texts.squares(Movement.squares(spell.range_feet))
						),
					]
				)
			)
		)
		if Texts.SPELL_EFFECT_ON_HIT.has(spell.effect_on_hit):
			lines.append(Texts.SPELL_EFFECT_ON_HIT[spell.effect_on_hit])
	else:
		(
			lines
			. append(
				(
					"%s de %s dégâts %s, qui touchent toujours, à répartir entre les créatures en vue (%s)."
					% [
						count(CastSpellAction.targets_for(spell), "fléchette"),
						_spaced(DiceExpression.parse(spell.damage_dice)),
						Texts.damage_type(spell.damage_type),
						Texts.squares(Movement.squares(spell.range_feet)),
					]
				)
			)
		)
	if spell.is_cantrip():
		lines.append(Texts.SPELL_AT_WILL)
	else:
		(
			lines
			. append(
				(
					"%s : %d / %d."
					% [
						Texts.SPELL_SLOTS,
						combatant.uses_left(Feature.SPELLCASTING),
						combatant.definition.feature(Feature.SPELLCASTING).uses_at(combatant.definition.level),
					]
				)
			)
		)
		var free_cast := Features.free_cast_feature(combatant, spell)
		if free_cast != null:
			lines.append(Texts.SPELL_FREE_CAST % free_cast.display_name)
	return "\n".join(lines)


## Ce que fait un sort de soins : « Une créature au contact regagne 2d8 + 2
## PV (11 en moyenne). », « Une créature mourante à 3 cases ou moins devient
## stable : plus de jet contre la mort. »
static func _healing_line(combatant: Combatant, spell: SpellDef) -> String:
	var reach := (
		Texts.HEALING_TOUCH
		if spell.range_feet <= Movement.FEET_PER_SQUARE
		else Texts.HEALING_IN_SIGHT % Texts.squares(Movement.squares(spell.range_feet))
	)
	if spell.stabilizes:
		return Texts.STABILIZE_SPELL_LINE % Texts.squares(Movement.squares(spell.range_feet))
	return "%s regagne %s." % [reach, _healing_amount(combatant, spell)]


## « 2d8 + 2 PV (11 en moyenne) ».
static func _healing_amount(caster: Combatant, spell: SpellDef) -> String:
	var expression := HealingSpells.healing_expression(caster, spell)
	return (
		"%s %s (%d en moyenne)"
		% [_spaced(expression), Texts.HIT_POINTS, roundi(HealingSpells.expected_healing(caster, spell))]
	)


## Bulle d'une créature visée par un sort de soins : « Soins : regagne 2d8
## + 2 PV (11 en moyenne). », « Épargner les mourants : devient stable. »
static func healing_preview(caster: Combatant, spell: SpellDef) -> String:
	if spell.stabilizes:
		return "%s : %s" % [spell.display_name, Texts.STABILIZE_SPELL_PREVIEW]
	return "%s : regagne %s." % [spell.display_name, _healing_amount(caster, spell)]


## Ce que fait un sort de zone : « Cône de 15 ft (3 cases) depuis vous :
## sauvegarde de Dextérité DD 12, 3d6 dégâts de feu, la moitié si elle est
## réussie. », la poussée, et qu'il touche aussi les alliés.
static func _area_lines(state: CombatState, combatant: Combatant, spell: SpellDef) -> PackedStringArray:
	var lines: PackedStringArray = [
		(
			"%s de %d ft (%s) depuis vous : sauvegarde de %s DD %d, %s dégâts %s, la moitié si elle est réussie."
			% [
				Texts.AREA_SHAPE_NAMES[spell.area_shape],
				spell.area_feet,
				Texts.squares(Movement.squares(spell.area_feet)),
				Texts.SAVE_NAMES[spell.save_ability],
				AreaSpells.save_dc(state, combatant),
				_spaced(DiceExpression.parse(spell.damage_dice)),
				Texts.damage_type(spell.damage_type),
			]
		)
	]
	if spell.push_feet > 0:
		lines.append(
			(
				"Ratée, la créature est repoussée de %d ft (%s) en s'éloignant de vous."
				% [spell.push_feet, Texts.squares(Movement.squares(spell.push_feet))]
			)
		)
	lines.append(Texts.AREA_ALLIES)
	return lines


## Visée d'un sort à sauvegarde : « Rate sa sauvegarde de Dextérité (DD 13)
## à 55 % : 1d8 dégâts radiants. »
static func save_spell_preview(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> String:
	return (
		Texts.SAVE_SPELL_PREVIEW
		% [
			Texts.SAVE_NAMES[spell.save_ability],
			AreaSpells.save_dc(state, caster),
			Texts.percent(SaveSpells.fail_chance(state, caster, spell, target)),
			_spaced(DiceExpression.parse(spell.damage_dice)),
			Texts.damage_type(spell.damage_type),
		]
	)


## Visée d'un sort de zone : qui est pris dedans, et pour chacun la chance
## de rater sa sauvegarde et les dégâts moyens.
## `spared` : les alliés épargnés par Sort prudent.
static func area_aim_lines(
	state: CombatState, caster: Combatant, spell: SpellDef, caught: Array[Combatant], spared: Array[Combatant]
) -> String:
	if caught.is_empty():
		return Texts.colored(Texts.AREA_NOBODY, Palette.MUTED)
	var lines: PackedStringArray = []
	for target in caught:
		if spared.has(target):
			lines.append(Texts.AREA_SPARED % target.short_name())
			continue
		var cover := AreaSpells.cover(state, caster, spell, target)
		(
			lines
			. append(
				(
					"%s : rate sa sauvegarde à %s%s, ~%d dégâts"
					% [
						target.short_name(),
						Texts.percent(AreaSpells.fail_chance(state, caster, spell, target)),
						" (%s)" % save_cover_text(cover) if cover > 0 else "",
						roundi(AreaSpells.expected_damage(state, caster, spell, target)),
					]
				)
			)
		)
	return "\n".join(lines)


## Visée de Sommeil : chaque ennemi pris, et sa chance de rater sa
## première sauvegarde.
static func sleep_aim_lines(state: CombatState, caster: Combatant, spell: SpellDef, caught: Array[Combatant]) -> String:
	if caught.is_empty():
		return Texts.colored(Texts.AREA_NOBODY, Palette.MUTED)
	var lines: PackedStringArray = []
	for target in caught:
		lines.append(
			(
				Texts.SLEEP_AIM_LINE
				% [target.short_name(), Texts.percent(SleepSpell.fail_chance(state, caster, spell, target))]
			)
		)
	return "\n".join(lines)


## Liste des effets d'un combattant : « Effets : Esquive, Désengagé ».
static func effects_line(ids: Array[StringName]) -> String:
	var names: PackedStringArray = []
	for id in ids:
		names.append(Texts.effect_name(id))
	return "%s : %s" % [Texts.EFFECTS, ", ".join(names)]


## Compétences d'une fiche, avec leur bonus : « Acrobaties + 3, Athlétisme
## + 5… » (par ordre alphabétique). Vide sans compétence notée.
static func skills_line(definition: CharacterDef) -> String:
	var parts: PackedStringArray = []
	for skill: StringName in definition.skill_bonuses:
		parts.append(
			"%s %s" % [Texts.SKILL_NAMES.get(skill, str(skill)), LogTexts.signed(definition.skill_bonus(skill))]
		)
	parts.sort()
	return ", ".join(parts)


## « Jets contre la mort : 1 réussite, 2 échecs ».
static func death_saves_line(combatant: Combatant) -> String:
	return (
		"%s : %s, %s"
		% [
			Texts.DEATH_SAVES,
			count(combatant.death_save_successes, "réussite"),
			count(combatant.death_save_failures, "échec"),
		]
	)


static func count(value: int, noun: String) -> String:
	return "%d %s%s" % [value, noun, "" if value <= 1 else "s"]


## Bulle d'une option de Métamagie : ce qu'elle fait au prochain sort, son
## coût en points de sorcellerie et ce qu'il en reste.
static func metamagic_tooltip(combatant: Combatant, option: StringName) -> String:
	var text: String = Texts.METAMAGIC_DESCRIPTIONS[option]
	if option == MetamagicFeature.CAREFUL_SPELL:
		text = text % Metamagic.careful_count(combatant)
	var cost := count(Metamagic.cost_of(option), "point") + " de sorcellerie"
	return "%s\n%s" % [text, Texts.METAMAGIC_COST % [cost, combatant.uses_left(Feature.FONT_OF_MAGIC)]]


## « Second souffle : 2 / 2 · Inspiration : oui » : chaque capacité qui
## compte ses utilisations, dans l'ordre de la fiche. Pour le Roublard :
## « Attaque sournoise (1d6) : disponible ». `sneak_attack_used` : déjà
## servie ce tour-ci.
static func resources_line(combatant: Combatant, sneak_attack_used: bool = false) -> String:
	var parts: PackedStringArray = []
	for feature in combatant.definition.features:
		if feature is SneakAttackFeature:
			parts.append(
				"%s : %s" % [feature_title(feature), "utilisée ce tour-ci" if sneak_attack_used else "disponible"]
			)
		elif feature.id == Feature.HEROIC_INSPIRATION:
			# Une seule utilisation : « oui » ou « non », sous un nom court.
			parts.append("%s : %s" % ["Inspiration", "oui" if combatant.uses_left(feature.id) > 0 else "non"])
		elif feature is SpellcastingFeature:
			var slots := feature.uses_at(combatant.definition.level)
			parts.append("%s : %d / %d" % [Texts.SPELL_SLOTS, combatant.uses_left(feature.id), slots])
		elif feature.uses > 0:
			var uses := feature.uses_at(combatant.definition.level)
			parts.append("%s : %d / %d" % [feature.display_name, combatant.uses_left(feature.id), uses])
	for item in combatant.items:
		if item is MagicItemDef and Inventory.carried(combatant, item) > 0:
			parts.append("%s : %s" % [item.short_name, count(combatant.quantity_of(item.id), "charge")])
	return " · ".join(parts)


## Ce qu'il tient : « Mains : Épée à deux mains · libre », « Mains : Épée
## à deux mains · agrippe Gobelin guerrier », « Mains : Épée longue ·
## Bouclier ».
static func hands_line(state: CombatState, combatant: Combatant) -> String:
	var names: PackedStringArray = []
	for weapon in combatant.held:
		names.append(weapon.display_name)
	if combatant.shield != null:
		names.append(combatant.shield.display_name)
	for target in Grappling.grappled_by(state, combatant):
		names.append("agrippe %s" % target.display_name)
	var free := Grappling.free_hands(state, combatant)
	if free == 1:
		names.append(Texts.HAND_FREE)
	elif free >= 2:
		names.append(Texts.HANDS_FREE)
	return "%s : %s" % [Texts.HANDS_LABEL, " · ".join(names)]


## Où est cette arme : « En main. », « 7 rangés. », « Au sol, à portée de
## main. »
static func weapon_whereabouts(state: CombatState, combatant: Combatant, weapon: WeaponDef) -> String:
	var parts: PackedStringArray = []
	var held := combatant.held.count(weapon)
	var stowed := Inventory.stowed(combatant, weapon)
	if held > 0:
		parts.append("en main" if held == 1 else "%d en main" % held)
	if stowed > 0:
		if Inventory.stacks(combatant, weapon):
			parts.append("%d rangé%s" % [stowed, "s" if stowed > 1 else ""])
		else:
			parts.append("rangée")
	if GroundItems.item_in_reach(state, combatant, weapon.id) != null:
		parts.append("au sol à portée de main")
	elif held == 0 and stowed == 0:
		parts.append("au sol, hors de portée" if _lies_on_ground(state, weapon) else "plus aucune")
	var text := ", ".join(parts)
	return text.left(1).to_upper() + text.substr(1) + "."


static func _lies_on_ground(state: CombatState, weapon: WeaponDef) -> bool:
	for ground_item in state.ground:
		if ground_item.item.id == weapon.id:
			return true
	return false


## Objets posés sur une case : « Au sol : Javelot ×2, Dague ».
static func ground_line(items: Array[GroundItem]) -> String:
	var counts: Dictionary[String, int] = {}
	for ground_item in items:
		counts[ground_item.item.display_name] = counts.get(ground_item.item.display_name, 0) + 1
	var names: PackedStringArray = []
	for name: String in counts:
		names.append(name if counts[name] == 1 else "%s ×%d" % [name, counts[name]])
	return "%s : %s" % [Texts.GROUND_LABEL, ", ".join(names)]


## Gestes faits avant une attaque, pour sa bulle : « Range le fléau
## (pendant l'attaque) ».
static func hands_plan_line(plan: HandsPlan) -> String:
	var parts: PackedStringArray = []
	for i in plan.steps.size():
		var step := plan.steps[i]
		var during := plan.during_attack and i == 0
		parts.append(
			(
				"%s %s (%s)"
				% [
					_step_verb(step.kind),
					step.item.display_name.to_lower(),
					"pendant l'attaque" if during else "interaction gratuite"
				]
			)
		)
	return "Avant de frapper : " + ", ".join(parts) + "."


static func _step_verb(kind: HandStep.Kind) -> String:
	match kind:
		HandStep.Kind.DRAW:
			return "sort"
		HandStep.Kind.STOW:
			return "range"
	return "ramasse"


## Texte d'un bouton d'arme : « Javelot ×8 ».
static func weapon_button(combatant: Combatant, weapon: WeaponDef) -> String:
	var name := weapon.button_name()
	if combatant.quantities.has(weapon.id):
		return "%s ×%d" % [name, combatant.quantity(weapon)]
	return name


## Détail de la ligne Attaquer du menu : l'arme choisie, et « Assommer »
## quand l'option est active (« Gourdin · Assommer »).
static func attack_detail(weapon_name: String, knock_out: bool) -> String:
	if knock_out:
		return "%s · %s" % [weapon_name, Texts.KNOCK_OUT]
	return weapon_name


## Fiche d'une arme pour l'infobulle : bonus, dégâts, portée, propriétés,
## maîtrise, et ce qui la gêne (non maîtrisée, trop lourde).
## « Touché : sauvegarde de Constitution DD 11, ou Empoisonné jusqu'au
## début du prochain tour de l'attaquant. »
static func on_hit_condition_line(weapon: WeaponDef) -> String:
	return (
		"Touché : sauvegarde de %s DD %d, ou %s jusqu'au début du prochain tour de l'attaquant."
		% [
			Texts.SAVE_NAMES[weapon.on_hit_save_ability],
			weapon.on_hit_save_dc,
			EffectTexts.of(weapon.on_hit_condition).name,
		]
	)


static func weapon_tooltip(combatant: Combatant, weapon: WeaponDef) -> String:
	var dice := WeaponDamage.dice(combatant, weapon, weapon.kind == WeaponDef.Kind.RANGED)
	var expression := dice.with_modifier(WeaponDamage.modifier(combatant, weapon, false))
	var lines: PackedStringArray = [
		(
			"%s : %s au toucher, %s dégâts %s"
			% [
				weapon.display_name,
				LogTexts.signed(combatant.attack_bonus(weapon)),
				expression,
				Texts.damage_type(weapon.damage_type)
			]
		),
	]
	if weapon.has_range():
		(
			lines
			. append(
				(
					"Portée %d / %d ft (%s / %s)"
					% [
						weapon.range_normal_feet,
						weapon.range_long_feet,
						Texts.squares(Movement.squares(weapon.range_normal_feet)),
						Texts.squares(Movement.squares(weapon.range_long_feet)),
					]
				)
			)
		)
	var properties: PackedStringArray = []
	for property in weapon.properties:
		var property_name: String = Texts.PROPERTY_NAMES.get(property, str(property))
		if property == WeaponDef.VERSATILE and not weapon.versatile_damage_dice.is_empty():
			property_name += " (%s à deux mains)" % weapon.versatile_damage_dice
		properties.append(property_name)
	if not properties.is_empty():
		lines.append("Propriétés : %s" % ", ".join(properties))
	if combatant.definition.masters(weapon):
		lines.append(Texts.MASTERY_DESCRIPTIONS.get(weapon.mastery, str(weapon.mastery)))
	if not weapon.on_hit_condition.is_empty():
		lines.append(on_hit_condition_line(weapon))
	if not combatant.definition.is_proficient(weapon):
		lines.append(Texts.WEAPON_NOT_PROFICIENT)
	if AdvantageResolver.is_too_heavy(combatant, weapon):
		lines.append(
			(
				Texts.WEAPON_TOO_HEAVY
				% (
					Texts.SAVE_NAMES[Abilities.Ability.DEXTERITY]
					if weapon.kind == WeaponDef.Kind.RANGED
					else Texts.SAVE_NAMES[Abilities.Ability.STRENGTH]
				)
			)
		)
	return "\n".join(lines)


## État d'un combattant sur sa pastille d'initiative, sous sa barre de PV :
## ce qui prime (mort, assommé, caché, stabilisé, mourant et ses jets contre
## la mort, dessinés en cases à la place de la barre), sinon ses PV exacts ou
## approximatifs.
static func chip_status(combatant: Combatant, exact: bool, hidden: bool) -> String:
	if combatant.dead:
		return "Mort"
	if combatant.knocked_out:
		return "Assommé"
	if hidden:
		return "Caché"
	if combatant.stable:
		return "Stabilisé"
	if combatant.is_dying():
		return "Mourant"
	if not exact:
		return Texts.HEALTH_STATUS_NAMES[HealthStatus.of_combatant(combatant)]
	return "%d / %d" % [combatant.hp, combatant.definition.max_hp]


## « abri partiel, +2 CA ».
static func cover_text(bonus: int) -> String:
	return "abri partiel, +%d %s" % [bonus, Texts.ARMOR_CLASS]


## « abri partiel, +2 » : l'abri contre une zone d'effet, sur la
## sauvegarde de Dextérité.
static func save_cover_text(bonus: int) -> String:
	return "abri partiel, +%d" % bonus


static func range_text(low: int, high: int) -> String:
	return str(low) if low == high else "%d à %d" % [low, high]


## Prévision d'Agripper ou de Pousser, d'après le moteur : « 50 % qu'il
## rate sa sauvegarde (Dextérité + 2 contre DD 13) », puis l'effet.
## `push_possible` : il y a une case où le repousser.
static func unarmed_tooltip(
	mode: StringName,
	dc: int,
	ability: Abilities.Ability,
	bonus: int,
	fail_chance: float,
	auto_fail: bool,
	push_possible: bool
) -> String:
	var lines: PackedStringArray = []
	lines.append(Texts.colored("%s · %s" % [Texts.UNARMED_SECTION, Texts.UNARMED_MODE_NAMES[mode]], Palette.MUTED))
	var save := (
		"inconscient : échec d'office"
		if auto_fail
		else "%s %s contre DD %d" % [Texts.SAVE_NAMES[ability], LogTexts.signed(bonus), dc]
	)
	lines.append(
		(
			"%s qu'il rate sa sauvegarde (%s)"
			% [Texts.colored("[b]%s[/b]" % Texts.percent(fail_chance), Palette.GOLD), save]
		)
	)
	if mode == UnarmedStrikeAction.GRAPPLE_ID:
		lines.append("Raté : agrippé, vitesse 0 ; vous le traînez.")
	elif push_possible:
		lines.append("Raté : repoussé d'une case ou à terre, au choix.")
	else:
		lines.append("Raté : à terre (pas de place pour le repousser).")
	return "\n".join(lines)


## Bulle d'un bouton « Mains nues » : ce que fait l'option, avec les
## nombres du personnage.
static func unarmed_mode_tooltip(combatant: Combatant, mode: StringName, dc: int) -> String:
	var lines: PackedStringArray = [Texts.UNARMED_MODE_DESCRIPTIONS[mode]]
	if mode == WeaponDef.UNARMED_STRIKE:
		lines.append(weapon_tooltip(combatant, WeaponDef.unarmed_strike()))
	else:
		lines.append(
			"DD %d (8 + Force + maîtrise). Une attaque de l'action Attaque, ou une attaque d'opportunité." % dc
		)
	return "\n".join(lines)


## Bulle d'un trajet en traînant une créature agrippée.
static func drag_note(dragged: Array[Combatant]) -> String:
	return "Vous traînez %s : chaque case coûte 1 de plus." % _names(dragged)


## Aide au survol de la dernière position connue d'un ennemi caché.
static func blind_attack_hint(weapon: WeaponDef) -> String:
	return "Attaque à l'aveugle (%s) : désavantage, et ratée si personne n'est là." % weapon.display_name


## Ligne d'alerte : le trajet provoque une attaque d'opportunité.
static func opportunity_warning(attackers: Array[Combatant]) -> String:
	var names: PackedStringArray = []
	for attacker in attackers:
		names.append(attacker.display_name)
	return Texts.colored("▼ Attaque d'opportunité de %s (Se désengager l'évite)." % ", ".join(names), Palette.DANGER)


## Ligne d'erreur dans la bulle : la raison d'un refus.
static func refusal(code: StringName) -> String:
	return Texts.colored(Texts.reason(code), Palette.DANGER)


## Refus d'un sort ou de l'action Magie, essayés sur une cible plausible :
## sans cible possible (INVALID_CHOICE), c'est qu'aucun ennemi n'est à portée
## et en vue (#190 : la Magie disait « Choix impossible. »).
static func targeted_refusal(code: StringName) -> String:
	if code == Action.INVALID_CHOICE:
		return Texts.colored(Texts.SPELL_NO_TARGET, Palette.DANGER)
	return refusal(code)


static func terrain_title(terrain: CellInfo.Terrain) -> String:
	return Texts.colored("[b]%s[/b]" % Texts.TERRAIN_NAMES[terrain], Palette.TERRAIN)


static func terrain_rule(terrain: CellInfo.Terrain) -> String:
	return Texts.TERRAIN_RULES[terrain]


## « Déplacement 4 / 6 ».
static func budget_movement(left: int, speed: int) -> String:
	return "%s %d / %d" % [Texts.MOVEMENT, left, speed]


## Titre de la bulle d'un bouton : « Foncer · Action ».
static func action_tip_title(name: String, cost: String, color: Color) -> String:
	return "%s · %s" % [Texts.colored("[b]%s[/b]" % name, Palette.GOLD), Texts.colored(cost, color)]


static func preview_dash(left: int, extended: int) -> String:
	return "Portée : %s → %s." % [Texts.squares(left), Texts.squares(extended)]


static func preview_disengage(threatening: Array[Combatant]) -> String:
	if threatening.is_empty():
		return Texts.PREVIEW_NO_THREAT
	return "Plus d'attaque d'opportunité de : %s." % _names(threatening)


static func preview_dodge(seeing: Array[Combatant]) -> String:
	if seeing.is_empty():
		return "Aucun ennemi ne vous voit : Esquiver ne servirait à rien d'ici."
	return "%s : %s attaquera avec le désavantage." % [_names(seeing), "chacun" if seeing.size() > 1 else "il"]


static func preview_hide_seen(seeing: Array[Combatant]) -> String:
	return "Ici, vous êtes vu par : %s." % _names(seeing)


static func preview_search(hidden_count: int) -> String:
	if hidden_count == 0:
		return Texts.PREVIEW_NO_HIDDEN
	return "%d ennemi%s caché%s." % [hidden_count, "s" if hidden_count > 1 else "", "s" if hidden_count > 1 else ""]


static func preview_stand_up(cost_squares: int) -> String:
	return "Coûte %s de déplacement." % Texts.squares(cost_squares)


static func _names(combatants: Array[Combatant]) -> String:
	var names: PackedStringArray = []
	for combatant in combatants:
		names.append(combatant.display_name)
	return ", ".join(names)


## Nom d'une capacité, avec ses dés quand elle en a : « Attaque sournoise
## (1d6) », « Dégâts avec l'avantage (+1d4) ».
static func feature_title(feature: Feature) -> String:
	if feature is SneakAttackFeature:
		return "%s (%s)" % [feature.display_name, (feature as SneakAttackFeature).dice]
	if feature is AdvantageDamageFeature:
		return "%s (+%s)" % [feature.display_name, (feature as AdvantageDamageFeature).dice]
	return feature.display_name


## « Attaque sournoise (1d6) : une fois par tour… ».
static func feature_line(feature: Feature) -> String:
	return "%s : %s" % [Texts.colored(feature_title(feature), Palette.GOLD), feature.description]


## Une attaque sur la fiche d'un combattant, en BBCode : « Cimeterre : +4
## au toucher, 1d6+2 dégâts tranchants », puis la portée, les propriétés et
## la botte en gris. Pour un monstre non étudié (`known` faux) : le nom de
## l'arme seulement.
static func sheet_attack(combatant: Combatant, weapon: WeaponDef, known: bool) -> String:
	if not known:
		return weapon.display_name
	var detail := weapon_tooltip(combatant, weapon).split("\n")
	var lines: PackedStringArray = [detail[0]]
	for i in range(1, detail.size()):
		lines.append(Texts.colored(detail[i], Palette.MUTED))
	return "\n".join(lines)


## Bas de la fiche d'un combattant, en BBCode, sous ses attaques :
## compétences, traits, ressources (d'un allié). Pour un monstre non étudié
## (`known` faux) : ce que l'action Étudier révélerait.
static func sheet_details(combatant: Combatant, is_enemy: bool, known: bool) -> String:
	if not known:
		return Texts.colored(Texts.SHEET_UNKNOWN, Palette.MUTED)
	var lines: PackedStringArray = []
	var skills := skills_line(combatant.definition)
	if not skills.is_empty():
		lines.append("%s : %s" % [Texts.colored("[b]%s[/b]" % Texts.SHEET_SKILLS, Palette.GOLD), skills])
	var definition := combatant.definition
	for row: Array in [
		[Texts.SHEET_RESISTANCES, definition.damage_resistances],
		[Texts.SHEET_VULNERABILITIES, definition.damage_vulnerabilities],
		[Texts.SHEET_IMMUNITIES, definition.damage_immunities],
	]:
		var types: Array = row[1]
		if not types.is_empty():
			lines.append("%s : %s" % [Texts.colored("[b]%s[/b]" % row[0], Palette.GOLD), damage_types_line(types)])
	if not combatant.definition.features.is_empty():
		lines.append("")
		lines.append(Texts.colored("[b]%s[/b]" % Texts.SHEET_TRAITS, Palette.GOLD))
		for feature in combatant.definition.features:
			lines.append("• " + feature_line(feature))
	if not is_enemy:
		var resources := resources_line(combatant)
		if not resources.is_empty():
			lines.append("")
			lines.append("%s : %s" % [Texts.colored("[b]%s[/b]" % Texts.SHEET_RESOURCES, Palette.GOLD), resources])
	return "\n".join(lines).strip_edges()


## « dégâts de poison, contondants » : les types de dégâts d'une
## résistance, d'une vulnérabilité ou d'une immunité.
static func damage_types_line(types: Array) -> String:
	var names: PackedStringArray = []
	for type: DamageType.Type in types:
		names.append(Texts.damage_type(type))
	return "dégâts " + ", ".join(names)


## Une ligne des effets sur la fiche : « À terre : … » ; l'état d'un
## combattant à 0 PV (inconscient, assommé), qui n'est pas un effet, aussi.
static func sheet_effect(id: StringName) -> String:
	return "%s : %s" % [Texts.colored(Texts.effect_name(id), Palette.EFFECT), EffectTexts.description_of(id)]


## L'état d'un combattant à 0 PV sur la fiche, ou "" s'il est debout ou mort.
static func sheet_down_line(combatant: Combatant) -> String:
	if combatant.knocked_out:
		return Texts.SHEET_KNOCKED_OUT
	if combatant.is_down() and not combatant.dead:
		return Texts.SHEET_DOWN
	return ""


## Étiquette d'un pion en vue tactique : « Sbire 1 · En sang ».
static func tactical_label(combatant: Combatant, exact: bool) -> String:
	var name := (
		combatant.definition.short_name if not combatant.definition.short_name.is_empty() else combatant.display_name
	)
	if combatant.number > 0:
		name += " %d" % combatant.number
	var health := Texts.health_text(combatant, exact).replace(Texts.HIT_POINTS + " ", "")
	return "%s · %s" % [name, health]


## Visée des fléchettes : « Projectile magique : fléchette 2 / 4, cliquez
## une cible (Gobelin 1) ; clic ailleurs pour annuler. » Un sort à jet
## d'attaque n'a qu'une cible : « Trait de feu : cliquez une cible ; … ».
## Sort préparé, au déclencheur : « fléchette 1 / 3, cliquez une cible ;
## clic droit pour garder le sort ».
static func readied_magic_hint(spell: SpellDef, targets: Array[Combatant], darts: int) -> String:
	return "%s préparé : %s ; clic droit pour garder le sort." % [spell.display_name, _aim_step(spell, targets, darts)]


static func magic_aim_hint(spell: SpellDef, targets: Array[Combatant], darts: int) -> String:
	return "%s : %s ; clic ailleurs pour annuler." % [spell.display_name, _aim_step(spell, targets, darts)]


# « fléchette 2 / 4, cliquez une cible (Gobelin 1) », ou « cliquez une
# cible » pour un sort à jet d'attaque.
static func _aim_step(spell: SpellDef, targets: Array[Combatant], darts: int) -> String:
	if spell.stabilizes:
		return Texts.STABILIZE_AIM_STEP
	if spell.is_healing():
		return Texts.HEALING_AIM_STEP
	if spell.has_attack_roll() or spell.has_target_save():
		return "cliquez une cible"
	var chosen: PackedStringArray = []
	for target in targets:
		chosen.append(target.short_name())
	var so_far := " (%s)" % ", ".join(chosen) if not chosen.is_empty() else ""
	if spell.has_target_effect():
		return "créature %d / %d, cliquez un allié ou vous-même%s" % [targets.size() + 1, darts, so_far]
	return "fléchette %d / %d, cliquez une cible%s" % [targets.size() + 1, darts, so_far]


## Aide au survol d'un allié mourant au contact.
static func stabilize_hint(state: CombatState, helper: Combatant, patient: Combatant) -> String:
	var bonus := helper.definition.skill_bonus(CharacterDef.MEDICINE)
	var chance := HelpAction.stabilize_chance(state, helper)
	return (
		"Stabiliser %s (action Aider) : Médecine %s contre DD %d, %s de réussite."
		% [
			patient.display_name,
			LogTexts.signed(bonus),
			HelpAction.STABILIZE_DC,
			Texts.percent(chance),
		]
	)


## Points de vie et CA du panneau du personnage : « PV : 7 / 12 · CA : 16 ».
static func hit_points_line(hp: int, max_hp: int, armor_class: int) -> String:
	return "%s : %d / %d · %s : %d" % [Texts.HIT_POINTS, hp, max_hp, Texts.ARMOR_CLASS, armor_class]


# Une expression de dés lisible : « 1d10 + 1 » plutôt que « 1d10+1 ».
static func _spaced(expression: DiceExpression) -> String:
	return str(expression).replace("+", " + ").replace("-", " - ")
