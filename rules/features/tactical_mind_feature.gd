## Esprit tactique (Guerrier niveau 2, SRD « Tactical Mind ») : « When you
## fail an ability check, you can expend a use of your Second Wind to push
## yourself toward success. Rather than regaining Hit Points, you roll 1d10
## and add the number rolled to the ability check, potentially turning it
## into a success. If the check still fails, this use of Second Wind isn't
## expended. »
##
## En combat, la question passe par une fenêtre (TacticalMindWindow) ; dans
## le récit, StoryTest la pose lui-même.
class_name TacticalMindFeature
extends Feature


## Un test de caractéristique raté, pas encore aidé, et une utilisation de
## Second souffle qui reste.
func d20_decision(_state: CombatState, test: D20Test) -> PendingDecision:
	if not offers(test, test.combatant.uses_left(Feature.SECOND_WIND)):
		return null
	return TacticalMindWindow.new(test)


## Propose-t-on le d10 sur ce test, avec `second_wind_left` utilisations de
## Second souffle ? En combat comme dans le récit.
static func offers(test: D20Test, second_wind_left: int) -> bool:
	return (
		test.kind == D20Test.Kind.ABILITY_CHECK
		and not test.tactical_mind_used
		and second_wind_left > 0
		and not test.is_success()
	)
