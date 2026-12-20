## Déroulé d'un test d20 (voir D20Test) : le dé est lancé, son lanceur peut
## encore le changer (Chance du Halfelin, Inspiration héroïque), puis la
## suite du test (`finish`) se joue avec le dé définitif.
##
## Quand proposer l'Inspiration héroïque dépend d'un réglage du joueur
## (CombatState.inspiration_offer) : après un échec, après chaque dé, jamais.
class_name D20Tests
extends RefCounted


## Lance un test d20 et le joue jusqu'au bout, sauf si son lanceur peut
## encore changer le dé : la décision attend alors, et sa réponse reprend
## le test (`resume`).
static func roll(state: CombatState, test: D20Test, dice: Dice) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	if (
		test.kind == D20Test.Kind.ABILITY_CHECK
		and test.combatant != null
		and Conditions.has_check_disadvantage(state, test.combatant)
	):
		# Empoisonné, ou effrayé en vue de sa peur : un désavantage de plus,
		# qui annule un avantage.
		var advantage := 1 if test.mode == Dice.RollMode.ADVANTAGE else 0
		test.mode = AdvantageResolver.combine(advantage, 1)
	var assist := (
		Effects.assist_for(state, test.combatant, test.label) if test.kind == D20Test.Kind.ABILITY_CHECK else null
	)
	if assist != null:
		# Action Aider : avantage, qui annule un désavantage (armure lourde).
		state.effects.erase(assist)
		var disadvantage := 1 if test.mode == Dice.RollMode.DISADVANTAGE else 0
		test.mode = AdvantageResolver.combine(1, disadvantage)
		events.append(CheckAssistedEvent.new(test.combatant, assist.source, assist.skill))
	test.roll = dice.roll_d20(test.mode)
	events.append_array(resume(state, test, dice))
	return events


## Reprend un test d20 dont le dé est lancé : décision d'une capacité
## (Chance du Halfelin sur un 1, voir Features.d20_decision), puis
## Inspiration héroïque selon le réglage, puis la suite du test.
static func resume(state: CombatState, test: D20Test, dice: Dice) -> Array[CombatEvent]:
	var decision := Features.d20_decision(state, test)
	if decision != null:
		state.pending = decision
		return []
	if (
		not test.inspiration_used
		and test.combatant.uses_left(Feature.HEROIC_INSPIRATION) > 0
		and _offers_inspiration(state, not test.is_success())
	):
		state.pending = InspirationWindow.for_test(test)
		return []
	return test.finish.call(test, dice)


## Propose-t-on de relancer un dé de dégâts (Inspiration héroïque, réglage
## « après chaque dé ») ?
static func offers_damage_inspiration(state: CombatState, attacker: Combatant) -> bool:
	return (
		attacker.uses_left(Feature.HEROIC_INSPIRATION) > 0
		and state.inspiration_offer == CombatState.InspirationOffer.ON_EVERY_DIE
	)


## Propose-t-on l'Inspiration héroïque après ce jet ?
static func _offers_inspiration(state: CombatState, failed: bool) -> bool:
	match state.inspiration_offer:
		CombatState.InspirationOffer.ON_FAILURE:
			return failed
		CombatState.InspirationOffer.ON_EVERY_DIE:
			return true
	return false
