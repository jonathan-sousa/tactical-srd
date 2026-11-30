## Fiche du personnage joueur : PV et CA, budget du tour (pastilles action,
## action bonus, réaction et jauge de déplacement, voir TurnBudget),
## ressources (Second Wind, Inspiration) et effets.
class_name CharacterPanel
extends VBoxContainer

@onready var _name_label: Label = %NameLabel
@onready var _hp_label: Label = %HpLabel
@onready var _resources_label: Label = %ResourcesLabel
@onready var _effects_label: Label = %EffectsLabel

## Émis quand le joueur coche ou décoche « Attaque létale ».
signal lethal_toggled(enabled: bool)

var budget: TurnBudget
## Case « Attaque létale » du personnage commandé.
var lethal_check: CheckBox
## Ligne « Mains : … » (les gestes des mains sont dans la barre de
## commandes : Interagir, Ramasser, Lâcher prise).
var hands_row: HBoxContainer
var hands_label: Label


func _ready() -> void:
	budget = TurnBudget.new()
	add_child(budget)
	move_child(budget, _hp_label.get_index() + 1)
	var budget_index := budget.get_index()
	lethal_check = CheckBox.new()
	lethal_check.text = Texts.LETHAL
	lethal_check.tooltip_text = Texts.LETHAL_TOOLTIP
	lethal_check.focus_mode = Control.FOCUS_NONE
	# Note Godot : `flat` retire le fond de bouton du thème ; la case reste
	# une simple ligne, pour laisser la place au journal.
	lethal_check.flat = true
	lethal_check.add_theme_font_size_override(&"font_size", 14)
	lethal_check.add_theme_constant_override(&"h_separation", 6)
	for state_color: StringName in [&"font_color", &"font_pressed_color", &"font_hover_color", &"font_hover_pressed_color", &"font_focus_color"]:
		lethal_check.add_theme_color_override(state_color, Palette.TEXT)
	lethal_check.toggled.connect(func(enabled: bool) -> void: lethal_toggled.emit(enabled))
	# Sur la ligne des PV, à droite : une ligne de moins dans le panneau.
	var hp_row := HBoxContainer.new()
	add_child(hp_row)
	move_child(hp_row, _hp_label.get_index())
	# Note Godot : reparent garde le propriétaire du nœud (et son nom unique
	# %HpLabel), puisqu'il reste dans la même scène.
	_hp_label.reparent(hp_row)
	_hp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(lethal_check)
	hands_row = HBoxContainer.new()
	hands_row.add_theme_constant_override(&"separation", 8)
	hands_label = Label.new()
	hands_label.add_theme_font_size_override(&"font_size", 14)
	# Une ligne : à côté d'un bouton, un texte à retour automatique n'aurait
	# pas de largeur et s'étirerait en hauteur. Trop long, il finit par « … »
	# (le texte entier est dans l'infobulle).
	hands_label.clip_text = true
	hands_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hands_label.mouse_filter = Control.MOUSE_FILTER_PASS
	hands_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hands_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hands_row.add_child(hands_label)
	add_child(hands_row)
	move_child(hands_row, budget_index + 1)


func refresh(combatant: Combatant, state: CombatState) -> void:
	var definition := combatant.definition
	var speed := state.speed_in_squares(combatant)
	var is_turn := state.active() == combatant and not state.is_over
	_name_label.text = combatant.display_name
	_hp_label.text = "%s : %d / %d · %s : %d" % [Texts.HIT_POINTS, combatant.hp, definition.max_hp, Texts.ARMOR_CLASS, combatant.armor_class()]
	var movement := state.movement_left if is_turn else speed
	budget.set_budget(not (is_turn and state.action_used), not (is_turn and state.bonus_action_used), combatant.reaction_available, movement, speed)
	# Note Godot : set_pressed_no_signal change l'état sans émettre `toggled`.
	lethal_check.set_pressed_no_signal(combatant.lethal)
	lethal_check.disabled = not is_turn
	hands_label.text = Texts.hands_line(combatant, state)
	hands_label.tooltip_text = hands_label.text
	_resources_label.text = Texts.resources_line(combatant, combatant.sneak_attack_turn == state.turn_count)
	if combatant.is_dying():
		_resources_label.text = Texts.death_saves_line(combatant)
	_resources_label.visible = not _resources_label.text.is_empty()
	var effects := state.effects_on(combatant)
	_effects_label.visible = not effects.is_empty()
	_effects_label.text = Texts.effects_line(effects)
