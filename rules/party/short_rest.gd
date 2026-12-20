## Repos court (SRD « Short Rest »), entre deux combats de l'histoire.
##
## - Dés de vie : un personnage blessé peut dépenser un dé de vie s'il lui
##   en reste (au choix du joueur). Il lance le dé de sa classe et ajoute son
##   modificateur de Constitution : il regagne ce total, au moins 1 PV. Au
##   niveau 1, on n'a qu'un dé de vie, et il ne revient qu'au repos long.
## - Capacités : celles qui en ont (Feature.short_rest_regain) retrouvent des
##   utilisations dépensées (Second Wind : une).
class_name ShortRest
extends RefCounted


## Peut-il dépenser un dé de vie ? Blessé, et un dé restant.
static func can_spend_hit_die(member: PartyMember, definition: CharacterDef) -> bool:
	return member.hp < definition.max_hp and member.hit_dice > 0


## Repos court d'un personnage. `spend_hit_die` : le joueur choisit de
## dépenser son dé de vie. Modifie `member` et renvoie ce qui a changé.
static func take(
	member: PartyMember, definition: CharacterDef, dice: Dice, spend_hit_die: bool = true
) -> ShortRestResult:
	var result := ShortRestResult.new()
	result.member_id = member.id
	if spend_hit_die and can_spend_hit_die(member, definition):
		member.hit_dice -= 1
		result.hit_die_roll = dice.roll_die(definition.hit_die)
		var total := maxi(result.hit_die_roll + Abilities.modifier(definition.constitution), 1)
		var before := member.hp
		member.hp = mini(member.hp + total, definition.max_hp)
		result.healed = member.hp - before
	for feature in definition.features:
		var uses := feature.uses_at(definition.level)
		var left: int = member.resources.get(feature.id, uses)
		if feature.short_rest_regain > 0 and left < uses:
			member.resources[feature.id] = mini(left + feature.short_rest_regain, uses)
			result.regained.append(feature)
	return result
