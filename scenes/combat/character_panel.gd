## Fiche du personnage commandé, en tête de la colonne de gauche, au-dessus
## du menu de commandes : nom, PV et CA, budget du tour (cases de l'action, de
## l'action bonus et de la réaction, déplacement, voir TurnBudget), ressources
## (Second souffle, Inspiration…), mains, effets. Une ligne par sujet, qui
## passe à la ligne plutôt que de se couper.
class_name CharacterPanel
extends PanelContainer

var budget: TurnBudget
## « Mains : … » (les gestes des mains sont dans le menu : Interagir,
## Ramasser, Lâcher prise).
var hands_label: Label

@onready var _lines: VBoxContainer = %Lines
@onready var _name_label: Label = %NameLabel
@onready var _hp_label: Label = %HpLabel
@onready var _resources_label: Label = %ResourcesLabel
@onready var _effects_label: Label = %EffectsLabel


func _ready() -> void:
	budget = TurnBudget.new()
	_lines.add_child(budget)
	_lines.move_child(budget, _hp_label.get_index() + 1)
	hands_label = Label.new()
	hands_label.add_theme_font_size_override(&"font_size", 8)
	hands_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hands_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_lines.add_child(hands_label)
	_lines.move_child(hands_label, _effects_label.get_index())


func refresh(state: CombatState, combatant: Combatant) -> void:
	var definition := combatant.definition
	var speed := Movement.speed_in_squares(state, combatant)
	var is_turn := state.active() == combatant and not state.over
	_name_label.text = combatant.display_name
	_hp_label.text = HudTexts.hit_points_line(combatant.hp, definition.max_hp, combatant.armor_class())
	var movement := state.movement_left if is_turn else speed
	budget.set_budget(
		not (is_turn and state.action_used),
		not (is_turn and state.bonus_action_used),
		combatant.reaction_available,
		movement,
		speed
	)
	hands_label.text = HudTexts.hands_line(state, combatant)
	_resources_label.text = HudTexts.resources_line(
		combatant, combatant.has_used_on_turn(Feature.SNEAK_ATTACK, state.turn_count)
	)
	if combatant.is_dying():
		_resources_label.text = HudTexts.death_saves_line(combatant)
	_resources_label.visible = not _resources_label.text.is_empty()
	var effects := Effects.effects_on(state, combatant)
	_effects_label.visible = not effects.is_empty()
	_effects_label.text = HudTexts.effects_line(effects)
