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
		var roll := str(entry.d20)
		if entry.roll.rolls.size() > 1:
			var why := "caché, avantage" if entry.roll.mode == Dice.RollMode.ADVANTAGE else "surpris, désavantage"
			roll = "%d [%s ; %s]" % [entry.d20, ", ".join(entry.roll.rolls.map(str)), why]
		if entry.roll.luck_rerolls > 0:
			roll += Texts.LUCK_NOTE
		if entry.swapped:
			parts.append("%s %d (échange Alert)" % [entry.combatant.display_name, entry.total])
		else:
			parts.append("%s %d (%s %s)" % [entry.combatant.display_name, entry.total, roll, signed(entry.bonus)])
	return "Initiative : %s." % ", ".join(parts)


## Question d'Alert, juste après l'initiative.
static func initiative_swap_prompt(state: CombatState, decider: Combatant, ally: Combatant) -> String:
	return (
		"Échanger votre initiative (%d) avec celle de %s (%d) ? (Alert)"
		% [
			initiative_of(state, decider),
			ally.display_name,
			initiative_of(state, ally),
		]
	)


static func initiative_of(state: CombatState, combatant: Combatant) -> int:
	for entry in state.initiative:
		if entry.combatant == combatant:
			return entry.total
	return 0


static func initiative_swapped_line(event: InitiativeSwappedEvent) -> String:
	return "Alert : %s échange son initiative avec %s." % [event.combatant.display_name, event.ally.display_name]


static func turn_line(event: TurnStartedEvent) -> String:
	return "Tour de %s" % event.combatant.display_name


static func move_line(event: CombatantMovedEvent) -> String:
	if event.pushed:
		return "%s est repoussé d'une case." % event.combatant.display_name
	if event.forced:
		return "%s est traîné de %s." % [event.combatant.display_name, Texts.squares(event.path.size())]
	return "%s se déplace de %s." % [event.combatant.display_name, Texts.squares(event.path.size())]


## « Guerrier tente d'agripper Gobelin guerrier : Dextérité 5 + 2 = 7
## contre DD 13, raté. »
static func saving_throw_rolled_line(event: SavingThrowRolledEvent) -> String:
	var verb := "d'agripper" if event.reason == UnarmedStrikeAction.GRAPPLE_REASON else "de pousser"
	var head := "%s tente %s %s" % [event.source.display_name, verb, event.combatant.display_name]
	if event.auto_failed:
		return "%s : inconscient, sa sauvegarde échoue d'office." % head
	var roll := str(event.roll.natural)
	if event.roll.rolls.size() > 1:
		roll = "%d [%s]" % [event.roll.natural, ", ".join(event.roll.rolls.map(str))]
	if event.lucky:
		roll += Texts.LUCK_NOTE
	return (
		"%s : sauvegarde de %s %s %s = %d contre DD %d, %s."
		% [
			head,
			Texts.SAVE_NAMES[event.ability],
			roll,
			signed(event.bonus),
			event.total(),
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
	var verb := "attaque"
	if result.advantage != null and result.advantage.disadvantages.has(AdvantageResolver.TARGET_UNSEEN):
		verb = "attaque à l'aveugle"
	elif result.opportunity:
		verb = "attaque d'opportunité"
	elif result.off_hand:
		verb = "attaque de la main libre"
	elif result.readied:
		verb = "attaque préparée"
	elif result.ranged:
		verb = "lance" if result.weapon.has_property(WeaponDef.THROWN) else "tire"
	var outcome := "raté"
	if result.d20.is_natural_1():
		outcome = "1 naturel, raté"
	elif result.hit:
		var hit := "touché"
		if result.critical:
			hit = (
				"20 naturel, coup critique"
				if result.d20.is_natural_20()
				else "coup critique (cible inconsciente au contact)"
			)
		outcome = "%s, %d dégâts %s" % [hit, result.damage, Texts.damage_type(result.damage_type)]
	return "%s %s (%s) : %s" % [result.attacker.display_name, verb, result.weapon.display_name, outcome]


## Détail des jets d'une attaque : « 14 + 4 = 18 contre CA 16 ; 1d6+2 : 3 + 2 ».
static func attack_detail(result: AttackResult) -> String:
	var roll := str(result.d20.natural)
	if result.d20.rolls.size() > 1:
		roll = "%d [%s]" % [result.d20.natural, ", ".join(result.d20.rolls.map(str))]
	if result.d20.luck_rerolls > 0:
		roll += Texts.LUCK_NOTE
	var line := (
		"%s %s = %d contre %s %d"
		% [roll, signed(result.attack_bonus), result.attack_total, Texts.ARMOR_CLASS, result.target_armor_class]
	)
	if result.cover_bonus > 0:
		line += " (%s)" % HudTexts.cover_text(result.cover_bonus)
	if result.hit:
		line += " ; %s" % damage_detail(result.damage_roll)
		if result.discarded_damage_roll != null:
			line += " ; meilleur de deux jets, l'autre faisait %d" % result.discarded_damage_roll.total
		for feature in result.extra_damage:
			line += " ; %s, %s" % [extra_damage_label(feature), damage_detail(result.extra_damage[feature])]
	return line + _advantage_detail(result.advantage)


## Ce qui précède les dés en plus d'une capacité dans le détail d'une
## attaque : son nom (« Attaque sournoise »), ou « avec l'avantage » pour
## les dés du Gobelin, dont le nom répéterait les « dégâts ».
static func extra_damage_label(feature: Feature) -> String:
	return "avec l'avantage" if feature is AdvantageDamageFeature else feature.display_name


static func _advantage_detail(advantage: AdvantageResult) -> String:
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
	return " (%s%s)" % [" ; ".join(parts), cancelled]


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
	var line := (
		"%s lance Projectile magique (%s, %s, %s) : %s. Reste %s."
		% [
			event.combatant.display_name,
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
static func concentration_save_rolled_line(event: ConcentrationSaveRolledEvent) -> String:
	var roll := (
		"Constitution %d%s %s = %d contre DD %d"
		% [event.roll.natural, Texts.LUCK_NOTE if event.lucky else "", signed(event.bonus), event.total(), event.dc]
	)
	if event.success:
		return "%s garde sa Concentration (%s)." % [event.combatant.display_name, roll]
	return "%s perd sa Concentration (%s)." % [event.combatant.display_name, roll]


static func concentration_lost_line(event: ConcentrationLostEvent) -> String:
	if event.reason == ConcentrationLostEvent.DOWN:
		return "%s tombe : sa Concentration cesse, le sort préparé se dissipe." % event.combatant.display_name
	return "Le sort préparé de %s se dissipe." % event.combatant.display_name


## Magie : le nombre de charges, dans la barre.
static func magic_charges_option(charges: int, darts: int) -> String:
	return "%s : %s" % [HudTexts.count(charges, "charge"), HudTexts.count(darts, "fléchette")]


static func magic_prompt(left: int) -> String:
	return "Projectile magique : combien de charges ? (il en reste %d)" % left


## Visée des fléchettes : « Projectile magique : fléchette 2 / 4, cliquez
## une cible (Gobelin 1) ; clic ailleurs pour annuler. »
## Sort préparé, au déclencheur : « fléchette 1 / 3, cliquez une cible ;
## clic droit pour garder le sort ».
static func readied_magic_hint(targets: Array[Combatant], darts: int) -> String:
	var chosen: PackedStringArray = []
	for target in targets:
		chosen.append(target.short_name())
	var so_far := " (%s)" % ", ".join(chosen) if not chosen.is_empty() else ""
	return (
		"Projectile magique préparé : fléchette %d / %d, cliquez une cible%s ; clic droit pour garder le sort."
		% [targets.size() + 1, darts, so_far]
	)


static func magic_aim_hint(targets: Array[Combatant], darts: int) -> String:
	var chosen: PackedStringArray = []
	for target in targets:
		chosen.append(target.short_name())
	var so_far := " (%s)" % ", ".join(chosen) if not chosen.is_empty() else ""
	return (
		"Projectile magique : fléchette %d / %d, cliquez une cible%s ; clic ailleurs pour annuler."
		% [targets.size() + 1, darts, so_far]
	)


## Question d'Influencer : la façon.
static func influence_prompt(target: Combatant) -> String:
	return "Influencer %s : comment ?" % target.display_name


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


static func empty_cell_attack_line(event: EmptyCellAttackedEvent) -> String:
	return (
		"%s attaque à l'aveugle (%s) : il n'y a personne, raté."
		% [event.attacker.display_name, event.weapon.display_name]
	)


static func death_save_rolled_line(event: DeathSaveRolledEvent) -> String:
	var name := event.combatant.display_name
	var tally := "%s, %s" % [HudTexts.count(event.successes, "réussite"), HudTexts.count(event.failures, "échec")]
	if event.natural == 0:
		var hit := "deux échecs (coup critique)" if event.critical else "un échec"
		return "%s est frappé à 0 PV : %s aux jets contre la mort (%s)." % [name, hit, tally]
	if event.revived:
		return "Jet contre la mort de %s : 20 naturel ! Il reprend connaissance avec 1 PV, toujours à terre." % name
	var outcome := "réussite"
	if event.natural == 1:
		outcome = "1 naturel, deux échecs"
	elif event.natural < HitPoints.DEATH_SAVE_DC:
		outcome = "échec"
	return (
		"Jet contre la mort de %s : %d%s, %s (%s)."
		% [name, event.natural, Texts.LUCK_NOTE if event.lucky else "", outcome, tally]
	)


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


## Aide au survol d'un allié mourant au contact.
static func stabilize_hint(helper: Combatant, patient: Combatant) -> String:
	var bonus := helper.definition.skill_bonus(CharacterDef.MEDICINE)
	var chance := clampf((21.0 - (HelpAction.STABILIZE_DC - bonus)) / 20.0, 0.05, 1.0)
	return (
		"Stabiliser %s (action Aider) : Médecine %s contre DD %d, %s de réussite."
		% [
			patient.display_name,
			signed(bonus),
			HelpAction.STABILIZE_DC,
			Texts.percent(chance),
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


## Question de l'action Aider sur un allié debout : la compétence.
static func assist_prompt(ally: Combatant) -> String:
	return "Aider %s : avec quelle compétence ?" % ally.display_name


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
