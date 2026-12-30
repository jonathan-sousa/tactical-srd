## Textes des tours : le bandeau qui dit qui joue, et l'intention d'un
## combattant joué par l'ordinateur, annoncée avant qu'il agisse.
class_name TurnTexts
extends RefCounted

const MOVE := "Se déplace"
const HELP := "Aide"
const WAKE := "Réveille"
## Un ennemi caché agit : on ne dit ni quoi ni où.
const UNSEEN := "Agit sans être vu"


static func turn_title(combatant: Combatant) -> String:
	return "Tour %s" % Texts.of(combatant.short_name())


## « Attaque Guerrier (Cimeterre) », « Se déplace », « Se cacher » : ce que
## va faire le combattant. Vide pour une fin de tour, qui n'annonce rien.
static func intent(action: Action) -> String:
	if action is AttackAction:
		var attack := action as AttackAction
		return "Attaque %s (%s)" % [attack.target.short_name(), attack.weapon.display_name]
	if action is MoveAction:
		return MOVE
	if action is HelpAction:
		return "%s %s" % [HELP, (action as HelpAction).target.short_name()]
	if action is WakeAction:
		return "%s %s" % [WAKE, (action as WakeAction).target.short_name()]
	if action is DivineSparkAction:
		var spark := action as DivineSparkAction
		return "%s sur %s" % [Texts.ACTION_NAMES[DivineSparkAction.ID], spark.target.short_name()]
	if action is StandardAction:
		return Texts.ACTION_NAMES[(action as StandardAction).kind]
	if action is InteractAction:
		var step := (action as InteractAction).step
		var id := InteractAction.PICK_UP_ID if step.kind == HandStep.Kind.PICK_UP else InteractAction.ID
		return "%s : %s" % [Texts.ACTION_NAMES[id], step.item.display_name.to_lower()]
	return _name_of(action)


## Actions sans cible, nommées comme dans le menu de commandes ; vide pour
## les autres (finir son tour).
static func _name_of(action: Action) -> String:
	var id := &""
	if action is HideAction:
		id = HideAction.ID
	elif action is SearchAction:
		id = SearchAction.ID
	elif action is SecondWindAction:
		id = SecondWindAction.ID
	elif action is InnateSorceryAction:
		id = InnateSorceryAction.ID
	elif action is TurnUndeadAction:
		id = TurnUndeadAction.ID
	elif action is ActionSurgeAction:
		id = ActionSurgeAction.ID
	elif action is CreateSpellSlotAction:
		id = CreateSpellSlotAction.ID
	elif action is ConvertSpellSlotAction:
		id = ConvertSpellSlotAction.ID
	elif action is StandUpAction:
		id = StandUpAction.ID
	elif action is EscapeGrappleAction:
		id = EscapeGrappleAction.ID
	return Texts.ACTION_NAMES.get(id, "")


## Cases à entourer sur le plateau : la cible, l'allié aidé, la destination.
static func intent_cells(action: Action) -> Array[Vector2i]:
	if action is AttackAction:
		return [(action as AttackAction).target.cell]
	if action is MoveAction:
		return [(action as MoveAction).destination]
	if action is HelpAction:
		return [(action as HelpAction).target.cell]
	if action is WakeAction:
		return [(action as WakeAction).target.cell]
	if action is DivineSparkAction:
		return [(action as DivineSparkAction).target.cell]
	return []
