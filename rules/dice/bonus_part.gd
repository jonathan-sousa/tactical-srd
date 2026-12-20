## Une part du bonus d'un jet de d20 : le modificateur d'une
## caractéristique, la maîtrise, l'expertise, le bonus d'une arme magique, ou
## un reste sans nom (un bloc de monstre qui ne suit pas l'échelle de
## maîtrise). Le bonus d'un jet est
## la somme de ses parts : la carte de jet les affiche une par ligne, sans
## rien recalculer.
class_name BonusPart
extends RefCounted

enum Source { ABILITY, PROFICIENCY, EXPERTISE, OTHER, MAGIC }

var source: Source
## La caractéristique d'une part `ABILITY` ; sans objet pour les autres.
var ability: Abilities.Ability = Abilities.Ability.STRENGTH
var value: int = 0


func _init(part_source: Source, part_value: int, part_ability: Abilities.Ability = Abilities.Ability.STRENGTH) -> void:
	source = part_source
	value = part_value
	ability = part_ability


static func of_ability(part_ability: Abilities.Ability, modifier: int) -> BonusPart:
	return BonusPart.new(Source.ABILITY, modifier, part_ability)


static func total(parts: Array[BonusPart]) -> int:
	var sum := 0
	for part in parts:
		sum += part.value
	return sum
