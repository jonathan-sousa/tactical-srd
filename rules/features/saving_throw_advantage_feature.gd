## Avantage aux jets de sauvegarde de certaines caractéristiques (Ruse gnome,
## SRD « Gnomish Cunning » : « Advantage on Intelligence, Wisdom, and
## Charisma saving throws »).
class_name SavingThrowAdvantageFeature
extends Feature

@export var abilities: Array[Abilities.Ability] = []


func grants_saving_throw_advantage(ability: Abilities.Ability) -> bool:
	return abilities.has(ability)
