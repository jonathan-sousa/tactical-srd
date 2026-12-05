## Une action préparée (action Préparer) : la réponse choisie, son
## déclencheur, et l'arme visée par « à portée de mon arme » ou par
## l'attaque. Elle vaut jusqu'au début du prochain tour de `combatant`
## (voir Effect.READIED), et se joue par sa réaction.
class_name ReadiedPlan
extends RefCounted

var combatant: Combatant
## Réponse : ReadyAction.ATTACK, ReadyAction.MOVE, ou l'identifiant d'une
## action (StandardAction.DODGE, SearchAction.ID…).
var response: StringName
## Déclencheur : ReadyAction.ADJACENT, IN_RANGE ou APPEARS.
var trigger: StringName
## Arme de l'attaque préparée (ou la frappe à mains nues), et celle dont la
## portée compte pour IN_RANGE.
var weapon: WeaponDef
## Avec la frappe à mains nues : Agripper ou Pousser
## (UnarmedStrikeAction.GRAPPLE_ID, SHOVE_ID) ; vide pour des dégâts.
var unarmed_mode: StringName = &""
## Ennemis qui remplissaient déjà le déclencheur au dernier coup d'œil : le
## déclencheur, c'est un ennemi qui le remplit et n'y était pas.
var seen: Array[Combatant] = []
## Magie préparée : les charges déjà dépensées (le sort est lancé, gardé par
## Concentration), et l'objet qui l'a lancé.
var charges: int = 0
var item: MagicItemDef


func _init(
	p_combatant: Combatant,
	p_response: StringName,
	p_trigger: StringName,
	p_weapon: WeaponDef,
	p_unarmed_mode: StringName = &""
) -> void:
	combatant = p_combatant
	response = p_response
	trigger = p_trigger
	weapon = p_weapon
	unarmed_mode = p_unarmed_mode


## Agripper ou Pousser plutôt qu'une attaque avec des dégâts ?
func is_grapple_or_shove() -> bool:
	return unarmed_mode == UnarmedStrikeAction.GRAPPLE_ID or unarmed_mode == UnarmedStrikeAction.SHOVE_ID


## `action` est-elle la réponse préparée, jouée en réaction contre
## `trigger_creature` (pour une attaque) ? Foncer préparé est un
## déplacement jusqu'à sa vitesse ; Se désengager préparé, un déplacement
## qui ne provoque pas d'attaque d'opportunité (décisions de MJ).
func accepts(action: Action, trigger_creature: Combatant) -> bool:
	if action == null or not action.readied or action.actor != combatant:
		return false
	match response:
		ReadyAction.ATTACK:
			if is_grapple_or_shove():
				var strike := action as UnarmedStrikeAction
				var mode := (
					UnarmedStrikeAction.Mode.GRAPPLE
					if unarmed_mode == UnarmedStrikeAction.GRAPPLE_ID
					else UnarmedStrikeAction.Mode.SHOVE
				)
				return (
					strike != null
					and not strike.opportunity
					and strike.mode == mode
					and strike.target == trigger_creature
				)
			var attack := action as AttackAction
			return (
				attack != null and not attack.off_hand and attack.weapon == weapon and attack.target == trigger_creature
			)
		ReadyAction.MOVE, StandardAction.DASH:
			return action is MoveAction and not (action as MoveAction).disengage
		StandardAction.DISENGAGE:
			return action is MoveAction and (action as MoveAction).disengage
		StandardAction.DODGE:
			return action is StandardAction and (action as StandardAction).kind == StandardAction.DODGE
		SearchAction.ID:
			return action is SearchAction
		HideAction.ID:
			return action is HideAction and not (action as HideAction).bonus_action
		HelpAction.ID:
			return action is HelpAction
		StudyAction.ID:
			return action is StudyAction
		MagicAction.ID:
			return action is MagicAction and (action as MagicAction).charges == charges
		InfluenceAction.ID:
			return action is InfluenceAction
		InteractAction.ID:
			return action is InteractAction
		EscapeGrappleAction.ID:
			return action is EscapeGrappleAction
	return false
