## Bénédiction (SRD « Bless ») : « You bless up to three creatures within
## range. Whenever a target makes an attack roll or a saving throw before
## the spell ends, the target adds 1d4 to the attack roll or save. »
## Concentration, une minute (10 rounds) ; une cible de plus par niveau
## d'emplacement au-dessus du premier.
##
## Le d4 se lance avant le d20, et s'ajoute au bonus du jet : jets
## d'attaque (AttackSequence), jets de sauvegarde (SavingThrows), jets
## contre la mort (HitPoints).
class_name BlessSpell
extends RefCounted

const DIE := "1d4"
const DIE_SIDES := 4


## Créature que Bénédiction peut viser : vivante, en vue (soi compris), à
## portée.
static func validate_target(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> StringName:
	if target.dead:
		return Action.TARGET_DEAD
	if Targeting.distance_feet(caster, target) > spell.range_feet:
		return Action.TARGET_OUT_OF_RANGE
	if target != caster and not Targeting.can_see(state, caster, target):
		return Action.TARGET_NOT_VISIBLE
	return &""


## Lance `spell` sur `targets` : la Concentration du lanceur commence (une
## autre cesse), et chaque cible est bénie jusqu'à sa fin.
static func cast(
	state: CombatState, caster: Combatant, spell: SpellDef, targets: Array[Combatant], free_cast: Feature
) -> Array[CombatEvent]:
	var events := Concentration.begin(state, caster, spell, spell.concentration_rounds)
	var end := Concentration.end_round(state, spell.concentration_rounds)
	for target in targets:
		Effects.add_effect(state, Effect.new(spell.target_effect, target, caster, Effect.Expiry.ROUND_REACHED, end))
	var cast_event := BlessCastEvent.new(caster, spell, targets, caster.uses_left(Feature.SPELLCASTING))
	cast_event.free_cast = free_cast
	events.append(cast_event)
	return events


## Le d4 de Bénédiction ajouté au jet de `combatant`, s'il est béni ; 0 sinon
## (sans lancer de dé).
static func bonus(state: CombatState, combatant: Combatant, dice: Dice) -> int:
	if combatant == null or not Effects.has_effect(state, combatant, Effect.BLESSED):
		return 0
	return dice.roll(DiceExpression.parse(DIE)).total


## Les bonus possibles de Bénédiction pour `combatant`, également probables
## (1 à 4), ou [0] s'il n'est pas béni : pour les chances affichées.
static func bonus_faces(state: CombatState, combatant: Combatant) -> Array[int]:
	if not Effects.has_effect(state, combatant, Effect.BLESSED):
		return [0]
	var faces: Array[int] = []
	for face in range(1, DIE_SIDES + 1):
		faces.append(face)
	return faces
