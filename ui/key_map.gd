## Touches du combat, au même endroit : le menu de commandes les attache à
## ses boutons, la page « Commandes » du menu Pause les liste. Et la fabrique
## du raccourci d'un bouton, pour tous les écrans (`shortcut`).
class_name KeyMap
extends RefCounted

## Touches fixes des actions : la même touche pour le même geste, quel que
## soit le personnage (7 : la capacité propre à sa classe).
const ACTION_KEYS: Dictionary[StringName, Key] = {
	StandardAction.DASH: KEY_1,
	StandardAction.DISENGAGE: KEY_2,
	StandardAction.DODGE: KEY_3,
	HideAction.ID: KEY_4,
	SearchAction.ID: KEY_5,
	HelpAction.ID: KEY_6,
	SecondWindAction.ID: KEY_7,
	InnateSorceryAction.ID: KEY_7,
	DivineSparkAction.ID: KEY_7,
	# Seul le Guerrier l'a, et son 7 est Second souffle.
	ActionSurgeAction.ID: KEY_U,
	StandUpAction.ID: KEY_8,
	ReadyAction.ID: KEY_9,
	EscapeGrappleAction.ID: KEY_0,
}
## Touches repérées par leur position physique (R et F en QWERTY comme en
## AZERTY). Ramasser, quand il est proposé, passe avant Interagir.
const PHYSICAL_ACTION_KEYS: Dictionary[StringName, Key] = {
	InteractAction.PICK_UP_ID: KEY_R,
	InteractAction.ID: KEY_R,
	ReleaseGrappleAction.ID: KEY_F,
	StudyAction.ID: KEY_T,
	InfluenceAction.ID: KEY_G,
	MagicAction.ID: KEY_V,
	PotionAction.ID: KEY_P,
}
## Touches des armes, par position physique (les trois premières lettres de
## la rangée du haut : A Z E en AZERTY, Q W E en QWERTY).
const WEAPON_KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E]
## Touches des options à mains nues, sous celles des armes (positions
## physiques, comme les armes).
const UNARMED_KEYS: Array[Key] = [KEY_A, KEY_S, KEY_D]
## Touche de l'option « Assommer » (position physique, comme les armes).
const KNOCK_OUT_KEY := KEY_X
## Touches des sorts de la page Sorts, dans l'ordre (positions physiques :
## sur la rangée du bas, autour de V, la baguette, puis K et L).
const SPELL_KEYS: Array[Key] = [KEY_C, KEY_B, KEY_Z, KEY_M, KEY_K, KEY_L]


## Nom de la touche à cette position physique, dans la disposition du
## clavier du joueur (A en AZERTY pour la position de Q en QWERTY). Sans
## écran (tests, CI), la disposition est inconnue : on garde QWERTY.
static func physical_label(key: Key) -> String:
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(key)
	var label := DisplayServer.keyboard_get_label_from_physical(key)
	return OS.get_keycode_string(label if label != KEY_NONE else key)


## Le raccourci clavier d'un bouton.
##
## Note Godot : un Shortcut associé à un bouton le déclenche quand la touche
## est pressée, même sans focus, tant que le bouton est actif et visible.
## `physical` : la touche est repérée par sa position sur le clavier, quelle
## que soit la disposition (AZERTY, QWERTY…).
static func shortcut(key: Key, physical: bool = false) -> Shortcut:
	var event := InputEventKey.new()
	if physical:
		event.physical_keycode = key
	else:
		event.keycode = key
	var found := Shortcut.new()
	found.events = [event]
	return found
