## Chance du Halfelin (SRD « Luck ») : quand un d20 d'un test d20 montre un
## 1, il peut le relancer, et le nouveau jet s'impose (LuckWindow). Une
## fois par test, un seul dé, et seulement si la relance peut changer le
## résultat (pas sur un 1 que l'avantage écarte déjà).
class_name HalflingLuckFeature
extends Feature


func d20_decision(_state: CombatState, test: D20Test) -> PendingDecision:
	if test.luck_used or not test.has_a_one_to_reroll():
		return null
	return LuckWindow.new(test, self)
