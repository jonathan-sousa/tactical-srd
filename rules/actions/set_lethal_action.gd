## Frapper pour tuer ou pour assommer (option « Assommer » du volet Attaque),
## pour le personnage dont c'est le tour. Gratuit : ce n'est pas une action
## de jeu, juste une intention qui vaudra pour ses prochaines attaques au
## corps à corps (y compris les attaques d'opportunité).
class_name SetLethalAction
extends Action

## L'option « Assommer » du volet Attaque.
const ID := &"knock_out"
## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "set_lethal"

var lethal: bool


func _init(p_actor: Combatant, p_lethal: bool) -> void:
	super(p_actor)
	lethal = p_lethal


# Une intention, pas une action : possible même à terre.
func is_usable_while_incapacitated() -> bool:
	return true


func _execute(_state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	actor.lethal = lethal
	return []


func to_record() -> Dictionary:
	return {"type": RECORD, "lethal": lethal}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(entry: Dictionary, actor: Combatant, _state: CombatState) -> Action:
	return SetLethalAction.new(actor, entry["lethal"]) if typeof(entry.get("lethal")) == TYPE_BOOL else null
