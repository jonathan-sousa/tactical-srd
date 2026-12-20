## Résistance, vulnérabilité et immunité aux types de dégâts (SRD 5.2.1,
## « Resistance and Vulnerability », « Immunity ») : des dégâts d'un type
## auquel on résiste sont divisés par deux (arrondi en bas), doublés si on y
## est vulnérable, nuls si on y est immunisé. Les autres modificateurs
## passent avant (ils sont déjà dans le montant reçu) ; la résistance
## avant la vulnérabilité ; deux résistances au même type n'en font qu'une.
class_name DamageDefenses
extends RefCounted

enum Defense { NONE, RESISTANT, VULNERABLE, BOTH, IMMUNE }


## Ce que la fiche de `target` oppose à des dégâts de ce type.
static func of(target: Combatant, type: DamageType.Type) -> Defense:
	var definition := target.definition
	if definition.damage_immunities.has(type):
		return Defense.IMMUNE
	var resistant := definition.damage_resistances.has(type)
	var vulnerable := definition.damage_vulnerabilities.has(type)
	if resistant and vulnerable:
		return Defense.BOTH
	if resistant:
		return Defense.RESISTANT
	if vulnerable:
		return Defense.VULNERABLE
	return Defense.NONE


## Dégâts que subit vraiment `target`.
static func adjust(target: Combatant, amount: int, type: DamageType.Type) -> int:
	match of(target, type):
		Defense.IMMUNE:
			return 0
		Defense.RESISTANT:
			return floori(amount / 2.0)
		Defense.VULNERABLE:
			return amount * 2
		Defense.BOTH:
			return floori(amount / 2.0) * 2
	return amount
