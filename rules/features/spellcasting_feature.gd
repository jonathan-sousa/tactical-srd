## Incantation d'un lanceur de sorts (SRD « Spellcasting », capacité de
## classe de l'Ensorceleur) : les sorts qu'il a préparés, et ses emplacements
## de sort de niveau 1, comptés comme les utilisations d'une capacité
## (`uses`) : un sort lancé en dépense un, le repos long les rend tous
## (« You regain all expended spell slots when you finish a Long Rest »).
##
## Les sorts mineurs (niveau 0) se lancent à volonté, sans emplacement.
##
## La 2.0 s'arrête au niveau 2 : il n'y a que des emplacements de niveau 1,
## et un sort se lance toujours à son niveau. Les sorts mineurs gardent
## leurs dés du niveau 1 (« Cantrip Upgrade » commence au niveau 5).
class_name SpellcastingFeature
extends Feature

## Sorts mineurs et sorts préparés, dans l'ordre du menu.
@export var spells: Array[SpellDef] = []
## Caractéristique d'incantation (le Charisme de l'Ensorceleur) : elle donne
## le bonus des jets d'attaque de sort et le DD de ses sorts.
@export var ability: Abilities.Ability = Abilities.Ability.CHARISMA


## DD des sauvegardes contre les sorts de `caster` (SRD « Spell save DC = 8
## + your spellcasting ability modifier + your Proficiency Bonus »).
func save_dc(caster: CharacterDef) -> int:
	return 8 + Abilities.modifier(caster.ability_score(ability)) + caster.proficiency_bonus
