## Fiche du personnage commandé, en tête de la colonne de gauche, au-dessus
## du menu de commandes : nom, PV et CA, budget du tour (cases de l'action, de
## l'action bonus et de la réaction, déplacement, voir TurnBudget), ressources
## (Second souffle, Inspiration…), mains, effets. Une ligne par sujet, qui
## passe à la ligne plutôt que de se couper. Les mots des règles y sont
## soulignés et s'expliquent au survol (LinkedLabel, GlossaryLayer).
class_name CharacterPanel
extends PanelContainer

var budget: TurnBudget
## « Mains : … » (les gestes des mains sont dans le menu : Interagir,
## Ramasser, Lâcher prise).
var hands_label: LinkedLabel

@onready var _lines: VBoxContainer = %Lines
@onready var _name_label: Label = %NameLabel
@onready var _hp_label: LinkedLabel = %HpLabel
@onready var _resources_label: LinkedLabel = %ResourcesLabel
@onready var _effects_label: LinkedLabel = %EffectsLabel


func _ready() -> void:
	budget = TurnBudget.new()
	_lines.add_child(budget)
	_lines.move_child(budget, _hp_label.get_index() + 1)
	hands_label = LinkedLabel.new()
	hands_label.font_size = 8
	_lines.add_child(hands_label)
	_lines.move_child(hands_label, _effects_label.get_index())


func refresh(state: CombatState, combatant: Combatant) -> void:
	var definition := combatant.definition
	var speed := Movement.speed_in_squares(state, combatant)
	var is_turn := state.active() == combatant and not state.over
	_name_label.text = combatant.display_name
	_hp_label.show_text(HudTexts.hit_points_line(combatant.hp, definition.max_hp, ArmorClass.of(state, combatant)))
	var movement := state.movement_left if is_turn else speed
	budget.set_budget(
		not (is_turn and state.action_used),
		not (is_turn and state.bonus_action_used),
		combatant.reaction_available,
		movement,
		speed
	)
	hands_label.show_text(HudTexts.hands_line(state, combatant))
	var resources := HudTexts.resources_line(
		combatant, combatant.has_used_on_turn(Feature.SNEAK_ATTACK, state.turn_count)
	)
	if combatant.is_dying():
		resources = HudTexts.death_saves_line(combatant)
	_resources_label.visible = not resources.is_empty()
	_resources_label.show_text(resources)
	var effects := Effects.effects_on(state, combatant)
	_effects_label.visible = not effects.is_empty()
	_effects_label.show_text(HudTexts.effects_line(effects))
