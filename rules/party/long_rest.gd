## Repos long (SRD « Long Rest »), quand le récit en donne un.
##
## - PV et dés de vie : tous reviennent (« you regain all lost Hit Points
##   and all spent Hit Dice »).
## - Capacités : toutes leurs utilisations reviennent (Second Wind, et
##   l'Inspiration héroïque que l'Humain regagne à chaque repos long).
## - Objets magiques : le récit fait passer une aube avec le repos long ;
##   un objet qui se recharge à l'aube (MagicItemDef.dawn_recharge, 1d6+1
##   pour la baguette) regagne ses charges dépensées, jamais plus que les
##   siennes. Pas de jet sans charge dépensée.
class_name LongRest
extends RefCounted


## Repos long d'un personnage. Modifie `member` et renvoie ce qui a changé.
static func take(member: PartyMember, definition: CharacterDef, dice: Dice) -> LongRestResult:
	var result := LongRestResult.new()
	result.member_id = member.id
	result.healed = definition.max_hp - member.hp
	member.hp = definition.max_hp
	member.hit_dice = definition.level
	for feature in definition.features:
		var uses := feature.uses_at(definition.level)
		var left: int = member.resources.get(feature.id, uses)
		if uses > 0 and left < uses:
			member.resources[feature.id] = uses
			result.regained.append(feature)
	for id: StringName in member.item_charges.keys():
		var item := DataRegistry.default().item(id) as MagicItemDef
		var recharge := DiceExpression.parse(item.dawn_recharge) if item != null else null
		var left: int = member.item_charges[id]
		if recharge == null or left >= item.charges:
			continue
		var gained := mini(dice.roll(recharge).total, item.charges - left)
		member.item_charges[id] = left + gained
		result.recharged[id] = gained
	return result
