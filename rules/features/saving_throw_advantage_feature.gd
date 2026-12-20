## Avantage à certains jets de sauvegarde : ceux de certaines
## caractéristiques (Ruse gnome, SRD « Gnomish Cunning » : « Advantage on
## Intelligence, Wisdom, and Charisma saving throws »), ou ceux qui évitent
## certaines conditions (Résistance naine : « Advantage on saving throws you
## make to avoid or end the Poisoned condition » ; Fey Ancestry : de même
## pour l'état Charmé).
class_name SavingThrowAdvantageFeature
extends Feature

@export var abilities: Array[Abilities.Ability] = []
## Conditions évitées avec l'avantage (Effect.POISONED…).
@export var conditions: Array[StringName] = []


func grants_saving_throw_advantage(ability: Abilities.Ability) -> bool:
	return abilities.has(ability)


func grants_condition_save_advantage(condition: StringName) -> bool:
	return conditions.has(condition)
