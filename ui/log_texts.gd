# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
## Textes du journal de combat : une ligne par événement du moteur, avec le
## détail des jets (voir Texts pour les mots et les couleurs communs).
class_name LogTexts
extends RefCounted


## Journal : « Roublard prépare son action : attaquer (Arc court), si un
## ennemi apparaît. »
static func action_readied_line(event: ActionReadiedEvent) -> String:
	return (
		"%s prépare son action : %s, %s."
		% [
			event.plan.combatant.display_name,
			PromptTexts.ready_response(event.plan),
			PromptTexts.ready_trigger(event.plan)
		]
	)


static func ready_trigger_occurred_line(event: ReadyTriggerOccurredEvent) -> String:
	return (
		"Déclencheur : %s. %s peut réagir (action préparée)."
		% [trigger_happened(event.plan, event.enemy), event.readier.display_name]
	)


static func trigger_happened(plan: ReadiedPlan, enemy: Combatant) -> String:
	match plan.trigger:
		ReadyAction.ADJACENT:
			return "%s arrive au contact de %s" % [enemy.display_name, plan.combatant.display_name]
		ReadyAction.IN_RANGE:
			return "%s entre à portée de %s" % [enemy.display_name, plan.combatant.display_name]
	return "%s apparaît : %s le voit" % [enemy.display_name, plan.combatant.display_name]


static func readied_action_taken_line(event: ReadiedActionTakenEvent) -> String:
	return "%s réagit : %s (action préparée)." % [event.combatant.display_name, PromptTexts.ready_response(event.plan)]


## « Attaque : 7 contre CA 15, ratée » ; « Discrétion : 12 contre DD 15,
## réussie » ; « Initiative : 14 » ; « Jet contre la mort : 4, un échec ».
static func test_summary(test: D20Test) -> String:
	var name: String = Texts.TEST_NAMES.get(test.label, str(test.label))
	if test.label == D20Test.DEATH_SAVE:
		var natural := test.roll.natural
		if natural == 20:
			return "%s : 20, il se relève" % name
		if natural >= HitPoints.DEATH_SAVE_DC:
			return "%s : %d, une réussite" % [name, natural]
		return "%s : %d, %s" % [name, natural, "deux échecs" if natural == 1 else "un échec"]
	if test.target_number <= 0:
		return "%s : %d" % [name, test.total()]
	var against := Texts.ARMOR_CLASS if test.kind == D20Test.Kind.ATTACK else "DD"
	var outcome := "réussi" if test.is_success() else "raté"
	if test.kind == D20Test.Kind.ATTACK:
		outcome = "touché" if test.is_success() else "raté"
	return "%s : %d contre %s %d, %s" % [name, test.total(), against, test.target_number, outcome]


## Journal : « Guerrier sort son fléau. », « Guerrier ramasse un javelot
## (action Utiliser). »
static func hands_changed_line(event: HandsChangedEvent) -> String:
	var name := event.step.item.display_name.to_lower()
	var line := ""
	match event.step.kind:
		HandStep.Kind.DRAW:
			line = "%s sort : %s." % [event.combatant.display_name, name]
		HandStep.Kind.STOW:
			line = "%s range : %s." % [event.combatant.display_name, name]
		HandStep.Kind.PICK_UP:
			line = "%s ramasse : %s." % [event.combatant.display_name, name]
	if event.utilize:
		line = line.trim_suffix(".") + " (action Utiliser)."
	return line


## Journal : « Guerrier, inconscient, lâche : épée à deux mains. »
static func items_dropped_line(event: ItemsDroppedEvent) -> String:
	var names: PackedStringArray = []
	for item in event.items:
		names.append(item.display_name.to_lower())
	return "%s, inconscient, lâche ce qu'il tient : %s." % [event.combatant.display_name, ", ".join(names)]


## En-tête d'un nouveau round dans le journal.
static func round_header(round: int) -> String:
	return "Round %d" % round


static func initiative_line(entries: Array[InitiativeEntry]) -> String:
	var parts: PackedStringArray = []
	for entry in entries:
		var roll := str(entry.roll.natural)
		if entry.roll.rolls.size() > 1:
			var why := "caché, avantage" if entry.roll.mode == Dice.RollMode.ADVANTAGE else "surpris, désavantage"
			roll = "%d [%s ; %s]" % [entry.roll.natural, ", ".join(entry.roll.rolls.map(str)), why]
		if entry.roll.luck_rerolls > 0:
			roll += Texts.LUCK_NOTE
		if entry.swapped:
			parts.append("%s %d (échange Alert)" % [entry.combatant.display_name, entry.total()])
		else:
			parts.append("%s %d (%s %s)" % [entry.combatant.display_name, entry.total(), roll, signed(entry.bonus)])
	return "Initiative : %s." % ", ".join(parts)


static func initiative_of(state: CombatState, combatant: Combatant) -> int:
	for entry in state.initiative:
		if entry.combatant == combatant:
			return entry.total()
	return 0


static func initiative_swapped_line(event: InitiativeSwappedEvent) -> String:
	return "Alert : %s échange son initiative avec %s." % [event.combatant.display_name, event.ally.display_name]


static func turn_line(event: TurnStartedEvent) -> String:
	return "Tour de %s" % event.combatant.display_name


static func combatant_moved_line(event: CombatantMovedEvent) -> String:
	if event.pushed and event.path.size() > 1:
		return "%s est repoussé de %s." % [event.combatant.display_name, Texts.squares(event.path.size())]
	if event.pushed:
		return "%s est repoussé d'une case." % event.combatant.display_name
	if event.forced:
		return "%s est traîné de %s." % [event.combatant.display_name, Texts.squares(event.path.size())]
	return "%s se déplace de %s." % [event.combatant.display_name, Texts.squares(event.path.size())]


## « Guerrier tente d'agripper Gobelin guerrier : Dextérité 5 + 2 = 7
## contre DD 13, raté. » Contre une zone d'effet : « Gobelin 1 : sauvegarde
## de Dextérité 9 + 4 = 13 (abri partiel, +2) contre DD 12, réussie. »
## Contre une condition : « Thorgrim, contre l'état Empoisonné : sauvegarde
## de Constitution… »
static func saving_throw_rolled_line(event: SavingThrowRolledEvent) -> String:
	var verb := "d'agripper" if event.reason == UnarmedStrikeAction.GRAPPLE_ID else "de pousser"
	var head := "%s tente %s %s" % [event.source.display_name, verb, event.combatant.display_name]
	if event.reason == AreaSpells.REASON:
		head = event.combatant.display_name
	elif Conditions.ON_HIT.has(event.reason):
		head = "%s, contre l'état %s" % [event.combatant.display_name, EffectTexts.of(event.reason).name]
	if event.auto_failed:
		return "%s : inconscient, sa sauvegarde échoue d'office." % head
	var roll := str(event.roll.natural)
	if event.roll.rolls.size() > 1:
		roll = "%d [%s]" % [event.roll.natural, ", ".join(event.roll.rolls.map(str))]
	if event.lucky:
		roll += Texts.LUCK_NOTE
	var cover := " (%s)" % HudTexts.save_cover_text(event.cover) if event.cover > 0 else ""
	if event.blessing > 0:
		cover += " (%s)" % blessing_text(event.blessing)
	return (
		"%s : sauvegarde de %s %s %s = %d%s contre DD %d, %s."
		% [
			head,
			Texts.SAVE_NAMES[event.ability],
			roll,
			signed(event.bonus),
			event.total(),
			cover,
			event.dc,
			"réussie" if event.success else "ratée",
		]
	)


## « Gobelin guerrier tente de se libérer : Acrobaties 11 + 2 = 13 contre
## DD 13, réussi. »
static func escape_line(event: EscapeAttemptedEvent) -> String:
	var roll := str(event.roll.natural) + (Texts.LUCK_NOTE if event.lucky else "")
	var outcome := "il se libère" if event.success else "raté"
	return (
		"%s tente de se libérer de %s : %s %s %s = %d contre DD %d, %s."
		% [
			event.combatant.display_name,
			event.grappler.display_name,
			Texts.SKILL_NAMES[event.skill],
			roll,
			signed(event.bonus),
			event.total(),
			event.dc,
			outcome,
		]
	)


## Fin d'une prise. Vide quand la cible s'est libérée : la ligne de sa
## tentative le dit déjà.
static func grapple_ended_line(event: GrappleEndedEvent) -> String:
	var target := event.target.display_name
	var grappler := event.grappler.display_name
	match event.reason:
		GrappleEndedEvent.RELEASED:
			return "%s lâche prise : %s n'est plus agrippé." % [grappler, target]
		GrappleEndedEvent.GRAPPLER_DOWN:
			return "%s, hors de combat, lâche %s." % [grappler, target]
		GrappleEndedEvent.DISTANCE:
			return "%s n'est plus à portée de %s : il n'est plus agrippé." % [target, grappler]
	return ""


## Ligne principale du journal : qui attaque, avec quoi, et le résultat.
## Exemple : « Gobelin guerrier attaque (Cimeterre) : touché, 5 dégâts
## tranchants ». Le détail des jets suit sur une ligne à part.
static func attack_summary(result: AttackResult) -> String:
	var outcome := "raté"
	if result.roll.is_natural_1():
		outcome = "1 naturel, raté"
	elif result.hit:
		var hit := "touché"
		if result.critical:
			hit = (
				"20 naturel, coup critique"
				if result.roll.is_natural_20()
				else "coup critique (cible inconsciente au contact)"
			)
		outcome = "%s, %d dégâts %s" % [hit, result.damage, Texts.damage_type(result.damage_type)]
	return "%s : %s" % [attack_headline(result), outcome]


## « Gobelin guerrier attaque (Cimeterre) », « Tobin tire (Arc court) »,
## « Malevir lance (Trait de feu) » : qui attaque, comment, avec quoi.
static func attack_headline(result: AttackResult) -> String:
	var verb := "attaque"
	if result.advantage != null and result.advantage.disadvantages.has(AdvantageResolver.TARGET_UNSEEN):
		verb = "attaque à l'aveugle"
	elif result.opportunity:
		verb = "attaque d'opportunité"
	elif result.off_hand:
		verb = "attaque de la main libre"
	elif result.readied:
		verb = "attaque préparée"
	elif result.weapon.spell != null:
		verb = "lance"
	elif result.ranged:
		verb = "lance" if result.weapon.has_property(WeaponDef.THROWN) else "tire"
	return "%s %s (%s)" % [result.attacker.display_name, verb, result.weapon.display_name]


## Détail des jets d'une attaque : « 14 + 4 = 18 contre CA 16 ; 1d6+2 : 3 + 2 ».
static func attack_detail(result: AttackResult) -> String:
	var roll := str(result.roll.natural)
	if result.roll.rolls.size() > 1:
		roll = "%d [%s]" % [result.roll.natural, ", ".join(result.roll.rolls.map(str))]
	if result.roll.luck_rerolls > 0:
		roll += Texts.LUCK_NOTE
	var line := (
		"%s %s = %d contre %s %d"
		% [roll, signed(result.bonus), result.total(), Texts.ARMOR_CLASS, result.target_armor_class]
	)
	if result.blessing > 0:
		line += " (%s)" % blessing_text(result.blessing)
	if result.cover_bonus > 0:
		line += " (%s)" % HudTexts.cover_text(result.cover_bonus)
	if result.hit:
		line += " ; %s" % damage_detail(result.damage_roll)
		if result.discarded_damage_roll != null:
			line += " ; gardé sur deux jets, l'autre faisait %d" % result.discarded_damage_roll.total
		for feature in result.extra_damage:
			line += " ; %s, %s" % [extra_damage_label(feature), damage_detail(result.extra_damage[feature])]
	return line + _advantage_detail(result.advantage)


## Ce qui précède les dés en plus d'une capacité dans le détail d'une
## attaque : son nom (« Attaque sournoise »), ou « avec l'avantage » pour
## les dés du Gobelin, dont le nom répéterait les « dégâts ».
static func extra_damage_label(feature: Feature) -> String:
	return "avec l'avantage" if feature is AdvantageDamageFeature else feature.display_name


static func _advantage_detail(advantage: AdvantageResult) -> String:
	var text := advantage_text(advantage)
	return " (%s)" % text if not text.is_empty() else ""


## « avantage : cible à terre » ; les deux, et qu'ils s'annulent ; vide
## sans avantage ni désavantage.
static func advantage_text(advantage: AdvantageResult) -> String:
	if advantage == null:
		return ""
	var parts: PackedStringArray = []
	if not advantage.advantages.is_empty():
		parts.append("avantage : %s" % reasons(advantage.advantages))
	if not advantage.disadvantages.is_empty():
		parts.append("désavantage : %s" % reasons(advantage.disadvantages))
	if parts.is_empty():
		return ""
	var cancelled := " ; ils s'annulent" if parts.size() == 2 else ""
	return " ; ".join(parts) + cancelled


static func reasons(codes: Array[StringName]) -> String:
	var texts: PackedStringArray = []
	for code in codes:
		texts.append(Texts.ADVANTAGE_REASONS.get(code, str(code)))
	return ", ".join(texts)


static func action_line(event: ActionTakenEvent) -> String:
	var line: String = Texts.ACTION_LOG[event.action] % event.combatant.display_name
	if event.bonus_action_feature != null:
		line += " (%s, action bonus)" % Texts.feature_short_name(event.bonus_action_feature)
	return line


## « Gobelin guerrier se cache (Nimble Escape). » Le total du jet reste
## secret tant qu'on ne l'a pas trouvé : c'est le DD pour le trouver.
static func hide_line(event: HideAttemptedEvent) -> String:
	var name := event.combatant.display_name
	var feature := event.bonus_action_feature
	var how := " (%s)" % Texts.feature_short_name(feature) if feature != null else ""
	if event.success:
		return "%s se cache%s : invisible tant qu'on ne l'a pas trouvé." % [name, how]
	return (
		"%s tente de se cacher%s : Discrétion %d%s %s = %d contre DD %d, raté."
		% [
			name,
			how,
			event.roll.natural,
			Texts.LUCK_NOTE if event.lucky else "",
			signed(event.bonus),
			event.total(),
			Stealth.HIDE_DC,
		]
	)


static func combatant_revealed_line(event: CombatantRevealedEvent) -> String:
	var name := event.combatant.display_name
	var observer := event.observer.display_name if event.observer != null else ""
	match event.reason:
		CombatantRevealedEvent.ATTACKED:
			return "%s sort de sa cachette pour attaquer !" % name
		CombatantRevealedEvent.SEEN:
			return "%s voit %s à découvert : il n'est plus caché." % [observer, name]
		CombatantRevealedEvent.NOTICED:
			return "%s remarque %s qui se faufile (Perception passive) : il n'est plus caché." % [observer, name]
		CombatantRevealedEvent.BUMPED:
			return "%s heurte %s, caché sur son chemin !" % [observer, name]
		CombatantRevealedEvent.CAST:
			return "%s prononce les mots du sort : il n'est plus caché." % name
	return "%s est trouvé : il n'est plus caché." % name


## « Roublard étudie Gobelin guerrier 1 (Arcanes 9 + 1 = 10 contre DD 10) :
## il connaît désormais les gobelins guerriers. »
static func study_attempted_line(event: StudyAttemptedEvent) -> String:
	var roll := (
		"%s %d%s %s = %d contre DD %d"
		% [
			Texts.SKILL_NAMES.get(event.skill, str(event.skill)),
			event.roll.natural,
			Texts.LUCK_NOTE if event.lucky else "",
			signed(event.bonus),
			event.total(),
			event.dc
		]
	)
	if event.success:
		return (
			"%s étudie %s (%s) : sa fiche est désormais connue (%s)."
			% [event.combatant.display_name, event.target.display_name, roll, event.target.definition.display_name]
		)
	return "%s étudie %s (%s) : rien ne lui revient." % [event.combatant.display_name, event.target.display_name, roll]


## « Roublard persuade Gobelin guerrier 1 de se rendre (Persuasion 14 + 2
## = 16 contre DD 15, désavantage) : il quitte le combat. »
static func influence_attempted_line(event: InfluenceAttemptedEvent) -> String:
	var roll := (
		"%s %d%s %s = %d contre DD %d, désavantage"
		% [
			Texts.SKILL_NAMES.get(event.skill, str(event.skill)),
			event.roll.natural,
			Texts.LUCK_NOTE if event.lucky else "",
			signed(event.bonus),
			event.total(),
			event.dc
		]
	)
	var name := event.target.display_name
	if event.skill == CharacterDef.INTIMIDATION:
		if event.success:
			return "%s intimide %s (%s) : il s'enfuit et quitte le combat." % [event.combatant.display_name, name, roll]
		return "%s tente d'intimider %s (%s) : il tient bon." % [event.combatant.display_name, name, roll]
	if event.success:
		return "%s persuade %s de se rendre (%s) : il quitte le combat." % [event.combatant.display_name, name, roll]
	return "%s tente de persuader %s de se rendre (%s) : il refuse." % [event.combatant.display_name, name, roll]


## « Roublard lance Projectile magique (baguette, 2 charges) : Gobelin 1
## 3 + 5, Gobelin 2 4 + 2. Reste 5 charges. »
static func magic_missile_cast_line(event: MagicMissileCastEvent) -> String:
	var per_target: Dictionary[Combatant, PackedStringArray] = {}
	for i in event.targets.size():
		var target := event.targets[i]
		if not per_target.has(target):
			per_target[target] = PackedStringArray()
		per_target[target].append(str(event.dart_damage[i]))
	var hits: PackedStringArray = []
	for target: Combatant in per_target:
		hits.append("%s %s" % [target.short_name(), " + ".join(per_target[target])])
	if event.item == null:
		return _spell_cast_line(event, ", ".join(hits))
	var line := (
		"%s lance %s (%s, %s, %s) : %s. Reste %s."
		% [
			event.combatant.display_name,
			event.spell.display_name,
			event.item.short_name.to_lower(),
			HudTexts.count(event.charges, "charge"),
			HudTexts.count(event.targets.size(), "fléchette"),
			", ".join(hits),
			HudTexts.count(event.charges_left, "charge"),
		]
	)
	if event.last_charge_roll > 0 and not event.destroyed:
		line += " Dernière charge : d20 = %d, la baguette tient bon." % event.last_charge_roll
	return line


## Sort d'emplacement : « Ensorceleur lance Projectile magique (emplacement
## de niveau 1, 3 fléchettes) : Gobelin 1 3 + 4 + 5. Reste 1 emplacement. »
## Libéré par la réaction, l'emplacement était déjà dépensé.
static func _spell_cast_line(event: MagicMissileCastEvent, hits: String) -> String:
	var darts := HudTexts.count(event.targets.size(), "fléchette")
	if event.readied:
		return "%s libère %s (%s) : %s." % [event.combatant.display_name, event.spell.display_name, darts, hits]
	return (
		"%s lance %s (%s, %s) : %s. Reste %s."
		% [
			event.combatant.display_name,
			event.spell.display_name,
			spell_slot_text(event.spell, event.free_cast),
			darts,
			hits,
			HudTexts.count(event.slots_left, "emplacement"),
		]
	)


## Sort à sauvegarde : « Thorgrim lance Flamme sacrée sur Gobelin 1 :
## sauvegarde de Dextérité DD 13. »
static func save_spell_cast_line(event: SaveSpellCastEvent) -> String:
	return (
		"%s lance %s sur %s : sauvegarde de %s DD %d."
		% [
			event.combatant.display_name,
			event.spell.display_name,
			event.target.display_name,
			Texts.SAVE_NAMES[event.spell.save_ability],
			event.dc,
		]
	)


## Sort de zone : « Ensorceleur lance Mains brûlantes (emplacement de
## niveau 1) : 2 créatures dans la zone, sauvegarde de Dextérité DD 12.
## Reste 1 emplacement. »
static func area_spell_cast_line(event: AreaSpellCastEvent) -> String:
	var caught := (
		"personne dans la zone"
		if event.targets.is_empty()
		else (
			"%s dans la zone, sauvegarde de %s DD %d"
			% [HudTexts.count(event.targets.size(), "créature"), Texts.SAVE_NAMES[event.spell.save_ability], event.dc]
		)
	)
	return (
		"%s lance %s (%s) : %s. Reste %s."
		% [
			event.combatant.display_name,
			event.spell.display_name,
			spell_slot_text(event.spell, event.free_cast),
			caught,
			HudTexts.count(event.slots_left, "emplacement"),
		]
	)


## « Mains brûlantes : 4 + 5 + 6 = 15 dégâts de feu, 7 sur une sauvegarde
## réussie. » Sur une cible (Flamme sacrée) : « Flamme sacrée : 5 = 5 dégâts
## radiants. »
static func spell_damage_rolled_line(event: SpellDamageRolledEvent) -> String:
	var dice := " + ".join(event.rolls.map(str))
	var modifier := DiceExpression.parse(event.spell.damage_dice).modifier
	if modifier != 0:
		dice += " %s" % signed(modifier)
	if event.spell.has_target_save():
		return (
			"%s : %s = %d dégâts %s."
			% [event.spell.display_name, dice, event.total, Texts.damage_type(event.spell.damage_type)]
		)
	return (
		"%s : %s = %d dégâts %s, %d sur une sauvegarde réussie."
		% [event.spell.display_name, dice, event.total, Texts.damage_type(event.spell.damage_type), event.half()]
	)


## Sort d'emplacement préparé : l'emplacement part tout de suite, le sort
## est gardé.
static func spell_slot_spent_line(event: SpellSlotSpentEvent) -> String:
	return (
		"%s lance %s et le garde (emplacement de niveau %d ; reste %s) : Concentration jusqu'à son prochain tour."
		% [
			event.combatant.display_name,
			event.spell.display_name,
			event.spell.level,
			HudTexts.count(event.slots_left, "emplacement"),
		]
	)


## Ce qu'a coûté un sort : « emplacement de niveau 1 », ou « Magic
## Initiate, sans emplacement ».
static func spell_slot_text(spell: SpellDef, free_cast: Feature) -> String:
	if free_cast != null:
		return "%s, sans emplacement" % _short_name(free_cast)
	return "emplacement de niveau %d" % spell.level


static func _short_name(feature: Feature) -> String:
	return feature.short_name if not feature.short_name.is_empty() else feature.display_name


static func wand_crumbled_line(event: MagicMissileCastEvent) -> String:
	return "Dernière charge : d20 = 1, la %s tombe en poussière." % event.item.short_name.to_lower()


## Magie préparée : les charges partent tout de suite, le sort est gardé.
static func charges_spent_line(event: ChargesSpentEvent) -> String:
	var line := (
		"%s lance Projectile magique et le garde (%s de la %s ; reste %s) : Concentration jusqu'à son prochain tour."
		% [
			event.combatant.display_name,
			HudTexts.count(event.charges, "charge"),
			event.item.short_name.to_lower(),
			HudTexts.count(event.charges_left, "charge"),
		]
	)
	if event.destroyed:
		line += " Dernière charge : d20 = 1, la %s tombe en poussière." % event.item.short_name.to_lower()
	elif event.last_charge_roll > 0:
		line += (
			" Dernière charge : d20 = %d, la %s tient bon." % [event.last_charge_roll, event.item.short_name.to_lower()]
		)
	return line


## « Roublard garde sa Concentration (Constitution 9 + 2 = 11 contre DD 10). »
static func concentration_save_rolled_line(event: SavingThrowRolledEvent) -> String:
	var roll := (
		"Constitution %d%s %s = %d contre DD %d"
		% [event.roll.natural, Texts.LUCK_NOTE if event.lucky else "", signed(event.bonus), event.total(), event.dc]
	)
	if event.blessing > 0:
		roll += ", %s" % blessing_text(event.blessing)
	if event.success:
		return "%s garde sa Concentration (%s)." % [event.combatant.display_name, roll]
	return "%s perd sa Concentration (%s)." % [event.combatant.display_name, roll]


## « Thorgrim tombe : sa Concentration cesse, Bénédiction prend fin. » Pour
## un sort préparé : « le sort préparé se dissipe ».
static func concentration_lost_line(event: ConcentrationLostEvent) -> String:
	var name := event.combatant.display_name
	var ended := "le sort préparé se dissipe"
	if event.spell != null:
		ended = "%s prend fin" % event.spell.display_name
	match event.reason:
		ConcentrationLostEvent.DOWN:
			return "%s tombe : sa Concentration cesse, %s." % [name, ended]
		ConcentrationLostEvent.REPLACED:
			return "%s se concentre sur un autre sort : %s." % [name, ended]
	if event.spell != null:
		return "%s de %s prend fin." % [event.spell.display_name, name]
	return "Le sort préparé de %s se dissipe." % name


## « Bénédiction, +3 ».
static func blessing_text(blessing: int) -> String:
	return "%s %s" % [Texts.BLESSING, signed(blessing)]


## « Thorgrim lance Bénédiction (emplacement de niveau 1) sur Thorgrim, Rollo
## et Alaina : +1d4 à leurs jets d'attaque et de sauvegarde, tant qu'il garde
## sa Concentration (une minute au plus). Reste 1 emplacement. » ; Bouclier
## de la foi : « … sur Rollo : +2 à sa CA, tant qu'il garde sa Concentration
## (10 minutes au plus). … »
static func effect_spell_cast_line(event: EffectSpellCastEvent) -> String:
	var names: PackedStringArray = []
	for target in event.targets:
		names.append(target.display_name)
	var their := "leurs" if names.size() > 1 else "sa" if event.spell.target_effect == Effect.SHIELD_OF_FAITH else "ses"
	var gain := "+%s à %s jets d'attaque et de sauvegarde" % [BlessSpell.DIE, their]
	if event.spell.target_effect == Effect.SHIELD_OF_FAITH:
		gain = "+%d à %s CA" % [ArmorClass.SHIELD_OF_FAITH_BONUS, their]
	return (
		"%s lance %s (%s) sur %s : %s, tant qu'il garde sa Concentration (%s au plus). Reste %s."
		% [
			event.combatant.display_name,
			event.spell.display_name,
			spell_slot_text(event.spell, event.free_cast),
			join_names(names),
			gain,
			Texts.minutes(event.spell.concentration_rounds),
			HudTexts.count(event.slots_left, "emplacement"),
		]
	)


static func search_attempted_line(event: SearchAttemptedEvent) -> String:
	var name := event.combatant.display_name
	var roll := (
		"Perception %d%s %s = %d"
		% [event.roll.natural, Texts.LUCK_NOTE if event.lucky else "", signed(event.bonus), event.total()]
	)
	if event.found.is_empty():
		return "%s cherche (%s) : rien." % [name, roll]
	var found: PackedStringArray = []
	for i in event.found.size():
		found.append("%s (Discrétion %d)" % [event.found[i].display_name, event.found_dcs[i]])
	return "%s cherche (%s) et trouve %s." % [name, roll, ", ".join(found)]


static func empty_cell_attacked_line(event: EmptyCellAttackedEvent) -> String:
	return (
		"%s attaque à l'aveugle (%s) : il n'y a personne, raté."
		% [event.attacker.display_name, event.weapon.display_name]
	)


static func death_save_rolled_line(event: DeathSaveRolledEvent) -> String:
	var name := event.combatant.display_name
	var tally := "%s, %s" % [HudTexts.count(event.successes, "réussite"), HudTexts.count(event.failures, "échec")]
	if event.roll == null:
		var hit := "deux échecs (coup critique)" if event.critical else "un échec"
		return "%s est frappé à 0 PV : %s aux jets contre la mort (%s)." % [name, hit, tally]
	if event.revived:
		return "Jet contre la mort de %s : 20 naturel ! Il reprend connaissance avec 1 PV, toujours à terre." % name
	var outcome := "réussite"
	var natural := event.roll.natural
	if natural == 1:
		outcome = "1 naturel, deux échecs"
	elif not event.success:
		outcome = "échec"
	var roll := "%d%s" % [natural, Texts.LUCK_NOTE if event.lucky else ""]
	if event.blessing > 0:
		roll += " %s = %d (%s)" % [signed(event.blessing), natural + event.blessing, Texts.BLESSING]
	return "Jet contre la mort de %s : %s, %s (%s)." % [name, roll, outcome, tally]


static func stabilized_line(event: CombatantStabilizedEvent) -> String:
	return "Trois réussites : %s est stabilisé, mais reste inconscient." % event.combatant.display_name


## « Guerrier soigne Roublard (Médecine 9 + 1 = 10 contre DD 10) : stabilisé. »
static func stabilize_line(event: StabilizeAttemptedEvent) -> String:
	return (
		"%s soigne %s (Médecine %d%s %s = %d contre DD %d) : %s"
		% [
			event.helper.display_name,
			event.patient.display_name,
			event.roll.natural,
			Texts.LUCK_NOTE if event.lucky else "",
			signed(event.bonus),
			event.total(),
			HelpAction.STABILIZE_DC,
			"stabilisé, il ne fait plus de jets contre la mort." if event.success else "raté, il est toujours mourant.",
		]
	)


## Repos court : « Repos court : le Guerrier panse ses plaies (dé de vie 6
## + 2 : +8 PV) et retrouve un Second souffle. »
static func short_rest_line(name: String, result: ShortRestResult) -> String:
	var parts: PackedStringArray = []
	if result.hit_die_roll > 0:
		parts.append("panse ses plaies (dé de vie %d, +%d PV)" % [result.hit_die_roll, result.healed])
	for feature in result.regained:
		parts.append("retrouve une utilisation de %s" % feature.display_name)
	if parts.is_empty():
		return "Repos court : %s n'a besoin de rien." % name
	return "Repos court : %s %s." % [name, " et ".join(parts)]


## Repos long : « Repos long : Roublard regagne 6 PV et retrouve
## Inspiration héroïque. À l'aube : Baguette +4 charges. »
static func long_rest_line(name: String, result: LongRestResult) -> String:
	var parts: PackedStringArray = []
	if result.healed > 0:
		parts.append("regagne %d PV" % result.healed)
	if not result.regained.is_empty():
		var names: PackedStringArray = []
		for feature in result.regained:
			names.append(feature.display_name)
		parts.append("retrouve %s" % ", ".join(names))
	var line := "Repos long : %s %s." % [name, " et ".join(parts)]
	if parts.is_empty():
		line = "Repos long : %s n'a besoin de rien." % name
	var charges: PackedStringArray = []
	for id: StringName in result.recharged:
		var item := DataRegistry.default().item(id)
		var count: int = result.recharged[id]
		var item_name := item.short_name if not item.short_name.is_empty() else item.display_name
		charges.append("%s +%d charge%s" % [item_name, count, "s" if count > 1 else ""])
	if not charges.is_empty():
		line += " À l'aube : %s." % ", ".join(charges)
	return line


static func recovered_line(event: CombatantRecoveredEvent) -> String:
	return (
		"%s, stabilisé, reprend connaissance au bout de %d heure%s, à 1 PV."
		% [
			event.combatant.display_name,
			event.hours,
			"s" if event.hours > 1 else "",
		]
	)


static func knocked_out_line(event: CombatantKnockedOutEvent) -> String:
	return (
		"%s est assommé : à 1 PV, inconscient, il ne se relèvera pas avant la fin du combat."
		% event.combatant.display_name
	)


## Plus d'ennemi debout, des mourants à stabiliser.
static func aftermath_line(event: AftermathStartedEvent) -> String:
	var names: PackedStringArray = []
	for member in event.dying:
		names.append(member.display_name)
	return (
		"Plus d'ennemi debout, mais %s se meurt : stabilisez-le (Aider, Médecine DD 10) avant ses trois échecs."
		% ", ".join(names)
	)


## « Racoleur 4, Racoleur 5 et Chef des racoleurs prennent la fuite. »
static func enemies_fled_line(event: EnemiesFledEvent) -> String:
	var names: PackedStringArray = []
	for combatant in event.combatants:
		names.append(combatant.display_name)
	if names.size() == 1:
		return "%s prend la fuite et quitte le combat." % names[0]
	return "%s prennent la fuite et quittent le combat." % join_names(names)


## « A », « A et B », « A, B et C ».
static func join_names(names: PackedStringArray) -> String:
	if names.size() <= 1:
		return "".join(names)
	var head := names.slice(0, names.size() - 1)
	return "%s et %s" % [", ".join(head), names[names.size() - 1]]


static func died_line(event: CombatantDiedEvent) -> String:
	return Texts.DEATH_REASONS[event.reason] % event.combatant.display_name


static func effect_applied_line(event: EffectAppliedEvent) -> String:
	return EffectTexts.of(event.effect_id).applied_log % event.combatant.display_name


## Ligne du journal pour des dégâts sans jet propre (Graze). Les dégâts
## d'une attaque qui touche sont déjà sur la ligne de l'attaque.
static func graze_line(event: DamageDealtEvent) -> String:
	return (
		"Graze : %s subit quand même %d dégâts %s."
		% [event.target.display_name, event.amount, Texts.damage_type(event.damage_type)]
	)


## Résistance, vulnérabilité ou immunité de la cible : ce qu'elle subit
## vraiment, à côté des dégâts lancés. Vide sans rien de tel.
static func damage_defense_line(event: DamageDealtEvent) -> String:
	var name := event.target.display_name
	var type := Texts.damage_type(event.damage_type)
	match event.defense:
		DamageDefenses.Defense.IMMUNE:
			return "%s est immunisé contre les dégâts %s : aucun dégât." % [name, type]
		DamageDefenses.Defense.RESISTANT:
			return "%s résiste aux dégâts %s : %d au lieu de %d." % [name, type, event.amount, event.rolled]
		DamageDefenses.Defense.VULNERABLE:
			return "%s est vulnérable aux dégâts %s : %d au lieu de %d." % [name, type, event.amount, event.rolled]
		DamageDefenses.Defense.BOTH:
			return (
				"%s résiste aux dégâts %s, mais y est aussi vulnérable : %d au lieu de %d."
				% [name, type, event.amount, event.rolled]
			)
	return ""


static func combatant_healed_line(event: CombatantHealedEvent) -> String:
	return (
		"%s reprend son souffle : +%d PV (%s), %d PV."
		% [
			event.combatant.display_name,
			event.amount,
			damage_detail(event.roll),
			event.hp_after,
		]
	)


## « Thorgrim lance une Étincelle divine sur Rollo (Conduit divin) : +9 PV
## (6 + 3), 14 PV. » ; sur un ennemi : « … : 9 dégâts radiants (6 + 3),
## sauvegarde de Constitution DD 13 pour la moitié. »
static func divine_spark_used_line(event: DivineSparkUsedEvent) -> String:
	var head := (
		"%s lance une %s sur %s (%s)"
		% [
			event.combatant.display_name,
			Texts.ACTION_NAMES[DivineSparkAction.ID],
			event.target.display_name,
			Texts.feature_short_name(event.combatant.definition.feature(Feature.CHANNEL_DIVINITY)),
		]
	)
	if event.healing:
		var line := "%s : +%d PV (%s), %d PV." % [head, event.amount, damage_detail(event.roll), event.hp_after]
		if event.woke():
			line += " %s reprend connaissance, à terre." % event.target.display_name
		return line
	return (
		"%s : %d dégâts %s (%s), sauvegarde de %s DD %d pour la moitié."
		% [
			head,
			maxi(0, event.roll.total),
			Texts.damage_type(event.damage_type),
			damage_detail(event.roll),
			Texts.SAVE_NAMES[Abilities.Ability.CONSTITUTION],
			event.dc,
		]
	)


## « Ensorceleur lance Bouclier (réaction, emplacement de niveau 1) : CA 16
## jusqu'à son prochain tour. Reste 1 emplacement. »
static func shield_cast_line(event: ShieldCastEvent) -> String:
	return (
		"%s lance %s (réaction, %s) : CA %d jusqu'à son prochain tour. Reste %s."
		% [
			event.combatant.display_name,
			event.spell.display_name,
			spell_slot_text(event.spell, event.free_cast),
			event.armor_class,
			HudTexts.count(event.slots_left, "emplacement"),
		]
	)


## « Clerc lance Soins sur Guerrier (emplacement de niveau 1) : +9 PV (2d8 :
## 3 + 4 + 2), 10 PV. Reste 1 emplacement. » ; à 0 PV, la créature reprend
## connaissance.
static func spell_healed_line(event: SpellHealedEvent) -> String:
	var line := (
		"%s lance %s sur %s (%s) : +%d PV (%s), %d PV."
		% [
			event.combatant.display_name,
			event.spell.display_name,
			"soi" if event.target == event.combatant else event.target.display_name,
			spell_slot_text(event.spell, event.free_cast),
			event.amount,
			damage_detail(event.roll),
			event.hp_after,
		]
	)
	if event.woke():
		line += " %s reprend connaissance, à terre." % event.target.display_name
	return line + " Reste %s." % HudTexts.count(event.slots_left, "emplacement")


## « Thorgrim boit une potion de soins : +7 PV (2d4+2 : 2 + 3 + 2), 8 PV.
## Reste 1 potion. » ; « Thorgrim fait boire une potion de soins à Rollo :
## … Rollo reprend connaissance, à terre. Plus de potion. »
static func potion_drunk_line(event: PotionDrunkEvent) -> String:
	var potion := event.potion.display_name.to_lower()
	var head := (
		"%s boit une %s" % [event.combatant.display_name, potion]
		if event.target == event.combatant
		else "%s fait boire une %s à %s" % [event.combatant.display_name, potion, event.target.display_name]
	)
	var line := "%s : +%d PV (%s), %d PV." % [head, event.amount, damage_detail(event.roll), event.hp_after]
	if event.woke():
		line += " %s reprend connaissance, à terre." % event.target.display_name
	if event.left == 0:
		return line + " Plus de potion."
	return line + " Reste %s." % HudTexts.count(event.left, "potion")


## « Clerc lance Épargner les mourants sur Guerrier : stabilisé, mais
## toujours inconscient. »
static func spell_stabilized_line(event: SpellStabilizedEvent) -> String:
	return (
		"%s lance %s sur %s : stabilisé, mais toujours inconscient."
		% [event.combatant.display_name, event.spell.display_name, event.target.display_name]
	)


static func inspiration_used_line(event: InspirationUsedEvent) -> String:
	return (
		"%s dépense son %s : le %d devient %d."
		% [
			event.combatant.display_name,
			Texts.HEROIC_INSPIRATION.to_lower(),
			event.old_value,
			event.new_value,
		]
	)


## « Roublard aide Guerrier : avantage à son prochain test de Perception. »
static func assist_given_line(event: AssistGivenEvent) -> String:
	return (
		"%s aide %s : avantage à son prochain test de %s."
		% [event.helper.display_name, event.ally.display_name, Texts.SKILL_NAMES.get(event.skill, str(event.skill))]
	)


## « Guerrier, aidé par Roublard : avantage en Perception. »
static func check_assisted_line(event: CheckAssistedEvent) -> String:
	return (
		"%s, aidé par %s : avantage en %s."
		% [
			event.combatant.display_name,
			event.helper.display_name,
			Texts.SKILL_NAMES.get(event.skill, str(event.skill))
		]
	)


static func effect_ended_line(event: EffectEndedEvent) -> String:
	return EffectTexts.of(event.effect_id).ended_log % event.combatant.display_name


static func reaction_triggered_line(event: ReactionTriggeredEvent) -> String:
	return "%s quitte l'allonge de %s." % [event.mover.display_name, event.reactor.display_name]


static func reaction_declined_line(event: ReactionDeclinedEvent) -> String:
	return "%s laisse passer %s." % [event.reactor.display_name, event.mover.display_name]


static func downed_line(combatant: Combatant) -> String:
	return "%s tombe à 0 PV : inconscient et à terre." % combatant.display_name


static func end_line(winner: Combatant.Side) -> String:
	return "%s !" % (Texts.VICTORY if winner == Combatant.Side.PLAYER else Texts.DEFEAT)


static func damage_detail(roll: DiceRoll) -> String:
	if roll.rolls.is_empty():
		return "1 + Force : %d" % roll.total
	var terms: PackedStringArray = []
	for i in roll.rolls.size():
		var value := roll.rolls[i]
		var natural := roll.natural_rolls[i]
		terms.append(str(value) if value == natural else "%d→%d" % [natural, value])
	var text := "%s : %s" % [roll.expression, " + ".join(terms)]
	if roll.modifier > 0:
		text += " + %d" % roll.modifier
	elif roll.modifier < 0:
		text += " − %d" % -roll.modifier
	return text


## Bonus avec son signe : « + 4 » ou « − 1 ».
static func signed(value: int) -> String:
	return "+ %d" % value if value >= 0 else "− %d" % -value


## « Rollo puise dans sa Fougue : une action de plus. »
static func action_surged_line(event: ActionSurgedEvent) -> String:
	return "%s puise dans sa Fougue : une action de plus." % event.combatant.display_name


## « Rollo : Esprit tactique, +7 au test. Réussi : une utilisation de
## Second souffle dépensée. » ou « Toujours raté : Second souffle gardé. »
static func tactical_mind_used_line(event: TacticalMindUsedEvent) -> String:
	var outcome := (
		"Réussi : une utilisation de %s dépensée." % Texts.SECOND_WIND
		if event.spent
		else "Toujours raté : %s gardé." % Texts.SECOND_WIND
	)
	return "%s : %s, +%d au test. %s" % [event.combatant.display_name, Texts.TACTICAL_MIND, event.roll, outcome]
