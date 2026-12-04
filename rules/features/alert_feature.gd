## Don Alert (SRD « Origin Feats ») : la maîtrise s'ajoute à l'initiative
## (comptée dans CharacterDef.initiative_bonus) et, juste après le jet, le
## personnage peut échanger son initiative avec un allié consentant
## (InitiativeSwapWindow). Ni lui ni l'allié ne doivent être neutralisés.
class_name AlertFeature
extends Feature


func initiative_decision(state: CombatState, owner: Combatant) -> PendingDecision:
	if owner.is_down():
		return null
	return InitiativeSwapWindow.for_owner(state, owner)
