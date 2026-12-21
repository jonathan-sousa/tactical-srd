## Lignes du journal des capacités de classe du niveau 2 (Fougue, Esprit
## tactique, Étincelle divine, Source de magie), à côté de LogTexts, qui
## garde les règles communes.
class_name FeatureLogTexts
extends RefCounted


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
		var line := (
			"%s : +%d PV (%s), %d PV." % [head, event.amount, LogTexts.damage_detail(event.roll), event.hp_after]
		)
		if event.woke():
			line += " %s reprend connaissance, à terre." % event.target.display_name
		return line
	return (
		"%s : %d dégâts %s (%s), sauvegarde de %s DD %d pour la moitié."
		% [
			head,
			maxi(0, event.roll.total),
			Texts.damage_type(event.damage_type),
			LogTexts.damage_detail(event.roll),
			Texts.SAVE_NAMES[Abilities.Ability.CONSTITUTION],
			event.dc,
		]
	)


## « Malevir crée un emplacement de sort avec 2 points de sorcellerie : 3
## emplacements, 0 point. » ; « Malevir change un emplacement de sort en
## point de sorcellerie : 2 emplacements, 2 points. »
static func font_of_magic_used_line(event: FontOfMagicUsedEvent) -> String:
	var what := (
		"crée un emplacement de sort avec %d points de sorcellerie" % CreateSpellSlotAction.COST
		if event.created
		else "change un emplacement de sort en point de sorcellerie"
	)
	return (
		"%s %s : %s, %s."
		% [
			event.combatant.display_name,
			what,
			HudTexts.count(event.slots_left, "emplacement"),
			HudTexts.count(event.points_left, "point"),
		]
	)
