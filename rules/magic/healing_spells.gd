## Sorts de soins du Clerc, sur une seule créature, sans jet d'attaque ni
## sauvegarde :
## - Soins (SRD « Cure Wounds ») : « A creature you touch regains a number
##   of Hit Points equal to 2d8 plus your spellcasting ability modifier » ;
## - Mot de guérison (SRD « Healing Word ») : « A creature of your choice
##   that you can see within range regains Hit Points equal to 2d4 plus your
##   spellcasting ability modifier » (action bonus, 60 pieds) ;
## - Épargner les mourants (SRD « Spare the Dying ») : « Choose a creature
##   within range that has 0 Hit Points and isn't dead. The creature
##   becomes Stable » (sort mineur, 15 pieds).
##
## Regagner des PV à 0 PV fait reprendre connaissance (Combatant.heal) ; la
## créature reste à terre. Le sort vise n'importe quelle créature, alliée
## ou ennemie, et le lanceur lui-même.
class_name HealingSpells
extends RefCounted


## Créature que l'on peut viser avec `spell` : vivante, vue, à portée (au
## contact pour Soins) ; mourante pour Épargner les mourants. On ne lance
## pas un sort sur une créature qu'on ne voit pas (voir
## docs/rules-deviations.md).
static func validate_target(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> StringName:
	if target == null:
		return Action.NO_TARGET
	if target.dead:
		return Action.TARGET_DEAD
	if target != caster and not Targeting.can_see(state, caster, target):
		return Action.TARGET_NOT_VISIBLE
	if Targeting.distance_feet(caster, target) > spell.range_feet:
		return (
			Action.TARGET_OUT_OF_REACH if spell.range_feet <= Movement.FEET_PER_SQUARE else Action.TARGET_OUT_OF_RANGE
		)
	if spell.stabilizes and not target.is_dying():
		return Action.NOT_DYING
	return &""


## Dés des soins de `spell` lancé par `caster` : ceux du sort, plus son
## modificateur de caractéristique d'incantation.
static func healing_expression(caster: Combatant, spell: SpellDef) -> DiceExpression:
	var ability := caster.definition.spellcasting_ability
	var modifier := Abilities.modifier(caster.definition.ability_score(ability))
	return DiceExpression.parse(spell.healing_dice).with_modifier(modifier)


## Soins moyens de `spell` lancé par `caster`, pour l'aperçu.
static func expected_healing(caster: Combatant, spell: SpellDef) -> float:
	return healing_expression(caster, spell).average()


## Le sort fait son effet sur `target` ; l'emplacement est déjà dépensé.
static func cast(
	state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant, free_cast: Feature, dice: Dice
) -> Array[CombatEvent]:
	var slots_left := caster.uses_left(Feature.SPELLCASTING)
	var events: Array[CombatEvent] = []
	if spell.stabilizes:
		events.append(SpellStabilizedEvent.new(caster, target, spell))
		events.append_array(HitPoints.stabilize(state, target))
		return events
	var roll := dice.roll(healing_expression(caster, spell))
	var healed := target.heal(maxi(0, roll.total))
	var healed_event := SpellHealedEvent.new(caster, target, spell, roll, healed, slots_left)
	healed_event.free_cast = free_cast
	events.append(healed_event)
	# Après le combat, le dernier mourant relevé : c'est fini.
	events.append_array(state.check_end())
	return events
