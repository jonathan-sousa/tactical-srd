## Fiche du personnage joueur : PV et CA, budget du tour (pastilles action,
## action bonus, réaction et jauge de déplacement, voir TurnBudget),
## ressources (Second Wind, Inspiration) et effets.
class_name CharacterPanel
extends VBoxContainer

var budget: TurnBudget
## Ligne « Mains : … » (les gestes des mains sont dans la barre de
## commandes : Interagir, Ramasser, Lâcher prise).
var hands_row: HBoxContainer
var hands_label: Label

@onready var _name_label: Label = %NameLabel
@onready var _hp_label: Label = %HpLabel
@onready var _resources_label: Label = %ResourcesLabel
@onready var _effects_label: Label = %EffectsLabel


func _ready() -> void:
	# Les ressources (Attaque sournoise, charges de la baguette…) passent à la
	# ligne plutôt que d'élargir le panneau, et l'écran avec lui.
	_resources_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	budget = TurnBudget.new()
	add_child(budget)
	move_child(budget, _hp_label.get_index() + 1)
	var budget_index := budget.get_index()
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
	var speed := Movement.speed_in_squares(state, combatant)
	var is_turn := state.active() == combatant and not state.is_over
	_name_label.text = combatant.display_name
	_hp_label.text = (
		"%s : %d / %d · %s : %d"
		% [Texts.HIT_POINTS, combatant.hp, definition.max_hp, Texts.ARMOR_CLASS, combatant.armor_class()]
	)
	var movement := state.movement_left if is_turn else speed
	budget.set_budget(
		not (is_turn and state.action_used),
		not (is_turn and state.bonus_action_used),
		combatant.reaction_available,
		movement,
		speed
	)
	hands_label.text = HudTexts.hands_line(combatant, state)
	hands_label.tooltip_text = hands_label.text
	_resources_label.text = HudTexts.resources_line(
		combatant, combatant.has_used_on_turn(Feature.SNEAK_ATTACK, state.turn_count)
	)
	if combatant.is_dying():
		_resources_label.text = HudTexts.death_saves_line(combatant)
	_resources_label.visible = not _resources_label.text.is_empty()
	var effects := Effects.effects_on(state, combatant)
	_effects_label.visible = not effects.is_empty()
	_effects_label.text = HudTexts.effects_line(effects)
