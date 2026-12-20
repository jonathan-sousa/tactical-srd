## Sorts à jet d'attaque (SRD « Attack Rolls » : « Make a ranged spell
## attack » / « melee spell attack ») : Trait de feu, Rayon de givre,
## Poigne électrique, Éclair traçant. Le jet se joue comme une attaque d'arme
## (AttackSequence, avec SpellDef.as_weapon) ; ici, la cible qu'on peut
## viser et ce qu'une touche fait de plus que ses dégâts.
class_name SpellAttacks
extends RefCounted


## Créature que l'on peut viser avec `spell` : une autre que le lanceur,
## vivante, vue, à portée (au contact pour un sort de contact). On ne lance
## pas un sort à l'aveugle sur une case (voir docs/rules-deviations.md).
static func validate_target(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> StringName:
	if target == null or target == caster:
		return Action.NO_TARGET
	if target.dead:
		return Action.TARGET_DEAD
	if not Targeting.can_see(state, caster, target):
		return Action.TARGET_NOT_VISIBLE
	if Targeting.attack_kind(caster, target, spell.as_weapon()) == Targeting.AttackKind.NONE:
		return Action.TARGET_OUT_OF_RANGE if spell.attack == SpellDef.Attack.RANGED else Action.TARGET_OUT_OF_REACH
	return &""


## Ce que fait la touche, en plus des dégâts :
## - Rayon de givre : « its Speed is reduced by 10 feet until the start of
##   your next turn » (comme la maîtrise Slow, sans cumul) ;
## - Poigne électrique : « it can't make Opportunity Attacks until the start
##   of its next turn » ;
## - Éclair traçant : « the next attack roll made against it before the end
##   of your next turn has Advantage ». Lancé pendant son tour, l'effet tient
##   jusqu'à la fin du suivant ; hors de son tour (sort préparé), jusqu'à la
##   fin de son prochain tour.
static func on_hit(state: CombatState, caster: Combatant, target: Combatant, spell: SpellDef) -> Array[CombatEvent]:
	match spell.effect_on_hit:
		Effect.SLOWED:
			return Effects.apply_effect(
				state, Effect.new(Effect.SLOWED, target, caster, Effect.Expiry.START_OF_SOURCE_TURN)
			)
		Effect.SHOCKED:
			return Effects.apply_effect(
				state, Effect.new(Effect.SHOCKED, target, target, Effect.Expiry.START_OF_SOURCE_TURN)
			)
		Effect.GUIDED:
			var expiry := Effect.Expiry.END_OF_SOURCE_NEXT_TURN
			if state.active() != caster:
				expiry = Effect.Expiry.END_OF_SOURCE_TURN
			return Effects.apply_effect(state, Effect.new(Effect.GUIDED, target, caster, expiry))
	var none: Array[CombatEvent] = []
	return none
