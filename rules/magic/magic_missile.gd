## Projectile magique (SRD « Magic Missile »), d'où qu'il soit lancé : un
## emplacement de sort (CastSpellAction) ou les charges d'un objet magique
## (MagicAction, la baguette).
##
## « You create three glowing darts of magical force. Each dart strikes a
## creature of your choice that you can see within range. A dart deals 1d4 +
## 1 Force damage to its target. The darts all strike simultaneously, and
## you can direct them to hit one creature or several. » Pas de jet
## d'attaque : chaque fléchette touche.
##
## Les dés se lancent fléchette par fléchette, dans l'ordre des cibles, puis
## chaque cible subit la somme des siennes : les traces de dés de la
## baguette sont celles d'avant ce découpage.
class_name MagicMissile
extends RefCounted


## Créature que l'on peut viser avec `spell` : vivante, vue, à portée.
static func validate_target(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> StringName:
	if target == null or target.dead:
		return Action.NO_TARGET
	if target != caster and not Targeting.can_see(state, caster, target):
		return Action.TARGET_NOT_VISIBLE
	if Targeting.distance_feet(caster, target) > spell.range_feet:
		return Action.TARGET_OUT_OF_RANGE
	return &""


## Les dégâts de `darts` fléchettes, une valeur par fléchette, dans l'ordre.
static func roll(spell: SpellDef, darts: int, dice: Dice) -> Array[int]:
	var damage: Array[int] = []
	var dart_damage := DiceExpression.parse(spell.damage_dice)
	for i in darts:
		var dart := dart_damage.modifier
		for die in dart_damage.count:
			dart += dice.roll_die(dart_damage.sides)
		damage.append(dart)
	return damage


## Les fléchettes frappent en même temps : chaque cible subit leur somme.
## `targets` et `damage` vont de pair, une entrée par fléchette.
static func strike(
	state: CombatState, spell: SpellDef, targets: Array[Combatant], damage: Array[int]
) -> Array[CombatEvent]:
	var totals: Dictionary[Combatant, int] = {}
	for i in targets.size():
		totals[targets[i]] = totals.get(targets[i], 0) + damage[i]
	var events: Array[CombatEvent] = []
	for target: Combatant in totals:
		# Une cible qui a fui entre-temps (seuil de fuite de la rencontre,
		# CombatState.check_end) a quitté le combat.
		if not state.combatants.has(target):
			continue
		# Bouclier : « you take no damage from Magic Missile ».
		var amount := 0 if Effects.has_effect(state, target, Effect.SHIELDED) else totals[target]
		events.append_array(HitPoints.apply_damage(state, target, amount, spell.damage_type))
	return events
