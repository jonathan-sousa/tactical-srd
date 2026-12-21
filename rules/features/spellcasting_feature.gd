## Incantation d'un lanceur de sorts (SRD « Spellcasting », capacité de
## classe de l'Ensorceleur et du Clerc) : ses emplacements de sort de niveau
## 1, comptés comme les utilisations d'une capacité
## (`uses`) : un sort lancé en dépense un, le repos long les rend tous
## (« You regain all expended spell slots when you finish a Long Rest »).
## Ses sorts et sa caractéristique d'incantation sont sur sa fiche
## (CharacterDef.spells, `spellcasting_ability`) : ils changent d'une classe
## et d'un personnage à l'autre.
##
## Les sorts mineurs (niveau 0) se lancent à volonté, sans emplacement.
##
## La 2.0 s'arrête au niveau 2 : il n'y a que des emplacements de niveau 1,
## et un sort se lance toujours à son niveau. Les sorts mineurs gardent
## leurs dés du niveau 1 (« Cantrip Upgrade » commence au niveau 5).
class_name SpellcastingFeature
extends Feature

## Emplacements de sort de niveau 1 par niveau de personnage, des niveaux 1
## et 2 (tableaux du Clerc et de l'Ensorceleur, « Spell Slots per Spell
## Level ») ; `uses`, écrit dans la fiche de la capacité, vaut celui du
## niveau 1.
const SLOTS_BY_LEVEL: Array[int] = [2, 3]


## Emplacements de sort d'un personnage de ce niveau ; au-delà du niveau 2,
## ceux du niveau 2 (la 2.0 s'y arrête). Aucun si la fiche de la capacité
## n'en donne aucun (`uses` à 0) : un monstre qui ne lance ses sorts que
## « X/Day », chacun par sa MagicInitiateFeature (Milos).
func uses_at(level: int) -> int:
	if uses == 0:
		return 0
	return SLOTS_BY_LEVEL[clampi(level, 1, SLOTS_BY_LEVEL.size()) - 1]


## DD des sauvegardes contre les sorts de `caster` (SRD « Spell save DC = 8
## + your spellcasting ability modifier + your Proficiency Bonus »).
func save_dc(caster: CharacterDef) -> int:
	return 8 + Abilities.modifier(caster.ability_score(caster.spellcasting_ability)) + caster.proficiency_bonus
