## Une action préparée (action Préparer) : la réponse choisie, son
## déclencheur, et l'arme visée par « à portée de mon arme » ou par
## l'attaque. Elle vaut jusqu'au début du prochain tour de `combatant`
## (voir Effect.READIED), et se joue par sa réaction.
class_name ReadiedPlan
extends RefCounted

## Réponses qui demandent, au déclencheur, une créature ou un geste parmi
## plusieurs (voir `responses`).
const CHOICE_RESPONSES: Array[StringName] = [HelpAction.ID, StudyAction.ID, InfluenceAction.ID, InteractAction.ID]

var combatant: Combatant
## Réponse : AttackAction.ID, MoveAction.ID, ou l'identifiant d'une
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
## Sort préparé (Lancer un sort) : son emplacement est déjà dépensé.
var spell: SpellDef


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


## Se déplacer, Foncer ou Se désengager : la case se choisit au déclencheur.
func is_move() -> bool:
	return ReadyAction.MOVES.has(response)


## Aider, Étudier, Influencer ou Interagir : une créature ou un geste à
## choisir au déclencheur.
func has_choices() -> bool:
	return CHOICE_RESPONSES.has(response)


## Le déplacement préparé jusqu'à `cell`, joué par la réaction : Se
## désengager ne provoque pas d'attaque d'opportunité (décision de MJ).
func move_to(cell: Vector2i) -> MoveAction:
	return MoveAction.readied_move(combatant, cell, response == StandardAction.DISENGAGE)


## Le sort préparé libéré sur `targets`, une créature par fléchette : ses
## charges sont déjà dépensées.
func release_magic(targets: Array[Combatant]) -> MagicAction:
	var release := MagicAction.new(combatant, item, charges, targets)
	release.readied = true
	return release


## Le sort préparé libéré sur `targets`, une créature par fléchette ou la
## cible du jet d'attaque : son emplacement est déjà dépensé.
func release_spell(targets: Array[Combatant]) -> CastSpellAction:
	var release := CastSpellAction.new(combatant, spell, targets)
	release.readied = true
	return release


## L'arme dont la portée compte pour « à portée » : celle du sort préparé
## s'il a un jet d'attaque, sinon l'arme de l'action préparée.
func range_weapon() -> WeaponDef:
	if spell != null and spell.has_attack_roll():
		return spell.as_weapon()
	return weapon


## Le sort préparé, d'emplacement ou de la baguette, attend ses cibles.
func is_spell() -> bool:
	return response == MagicAction.ID or response == CastSpellAction.ID


## Les actions qui jouent la réponse contre `enemy`, celui qui a déclenché,
## marquées `readied` et encore à valider : l'attaque (ou Agripper,
## Pousser), Esquiver, Chercher, Se cacher, Se libérer ; pour Aider et
## Étudier, une par autre créature ; pour Influencer, une par créature et
## par façon ; pour Interagir, un geste par objet. Vide pour un déplacement
## ou un sort, qui attendent une case ou des cibles (`move_to`,
## `release_magic`, `release_spell`).
func responses(state: CombatState, enemy: Combatant) -> Array[Action]:
	var found: Array[Action] = []
	if is_move() or is_spell():
		return found
	match response:
		AttackAction.ID:
			if is_grapple_or_shove():
				found.append(UnarmedStrikeAction.new(combatant, enemy, UnarmedStrikeAction.mode_of(unarmed_mode)))
			else:
				found.append(AttackAction.new(combatant, enemy, weapon))
		StandardAction.DODGE:
			found.append(StandardAction.new(combatant, StandardAction.DODGE))
		SearchAction.ID:
			found.append(SearchAction.new(combatant))
		HideAction.ID:
			found.append(HideAction.new(combatant))
		HelpAction.ID:
			for other in state.combatants:
				if other != combatant:
					found.append(HelpAction.new(combatant, other))
		StudyAction.ID:
			for other in state.combatants:
				if other != combatant:
					found.append(StudyAction.new(combatant, other))
		InfluenceAction.ID:
			for other in state.combatants:
				for skill in InfluenceAction.SKILLS:
					if other != combatant:
						found.append(InfluenceAction.new(combatant, other, skill))
		InteractAction.ID:
			for owned in combatant.items:
				found.append(InteractAction.draw(combatant, owned))
				found.append(InteractAction.stow(combatant, owned))
			for ground_item in GroundItems.items_in_reach(state, combatant):
				found.append(InteractAction.pick_up(combatant, ground_item.item.id, ground_item.cell))
		_:
			found.append(EscapeGrappleAction.new(combatant))
	for action in found:
		action.readied = true
	return found


## `action` est-elle la réponse préparée, jouée en réaction contre `enemy`,
## la créature qui a rempli le déclencheur (pour une attaque) ? Foncer
## préparé est un déplacement jusqu'à sa vitesse ; Se désengager préparé, un
## déplacement qui ne provoque pas d'attaque d'opportunité (décisions de MJ).
func accepts(action: Action, enemy: Combatant) -> bool:
	if action == null or not action.readied or action.actor != combatant:
		return false
	match response:
		AttackAction.ID:
			if is_grapple_or_shove():
				var strike := action as UnarmedStrikeAction
				var mode := UnarmedStrikeAction.mode_of(unarmed_mode)
				return strike != null and not strike.opportunity and strike.mode == mode and strike.target == enemy
			var attack := action as AttackAction
			return attack != null and not attack.off_hand and attack.weapon == weapon and attack.target == enemy
		MoveAction.ID, StandardAction.DASH:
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
		CastSpellAction.ID:
			return action is CastSpellAction and (action as CastSpellAction).spell == spell
		InfluenceAction.ID:
			return action is InfluenceAction
		InteractAction.ID:
			return action is InteractAction
		EscapeGrappleAction.ID:
			return action is EscapeGrappleAction
	return false
