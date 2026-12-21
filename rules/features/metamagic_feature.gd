## Métamagie (Ensorceleur niveau 2, SRD « Metamagic ») : des options qui
## changent un sort au moment de le lancer, payées en points de sorcellerie
## (les utilisations de Feature.FONT_OF_MAGIC). « You can use only one
## Metamagic option on a spell when you cast it. » Les règles des options
## sont dans Metamagic.
class_name MetamagicFeature
extends Feature

## Sort prudent (« Careful Spell ») : des créatures choisies réussissent
## d'office leur sauvegarde contre le sort, et ne subissent aucun dégât là
## où une réussite en ferait subir la moitié.
const CAREFUL_SPELL := &"careful_spell"
## Sort accéléré (« Quickened Spell ») : un sort d'une action se lance par
## l'action bonus.
const QUICKENED_SPELL := &"quickened_spell"
## Points de sorcellerie que coûte chaque option.
const COSTS: Dictionary[StringName, int] = {CAREFUL_SPELL: 1, QUICKENED_SPELL: 2}

## Options connues (« You gain two Metamagic options of your choice »).
@export var options: Array[StringName] = []


func knows(option: StringName) -> bool:
	return options.has(option)
