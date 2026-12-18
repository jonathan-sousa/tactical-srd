## Lancer un sort avec un emplacement de sort (SRD « Casting Spells », par
## l'action Magie : « you cast a spell that has a casting time of an
## action »). Le lanceur a l'Incantation (SpellcastingFeature) : le sort est
## l'un de ses sorts préparés, et il dépense un emplacement de niveau 1.
##
## Composantes (SRD « Components ») :
## - verbale : on prononce des mots ; un lanceur caché sort de sa cachette
##   (SRD « Hide » : « you cast a spell with a Verbal component ») ;
## - somatique : « a spellcaster must have a hand free to perform these
##   gestures ».
##
## Seul sort jouable : Projectile magique (MagicMissile), une cible par
## fléchette. Un sort préparé (action Préparer) a déjà dépensé son
## emplacement : libéré par la réaction (`readied`), il n'en dépense pas.
class_name CastSpellAction
extends Action

const ID := &"cast_spell"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "cast_spell"

var spell: SpellDef
## Une cible par fléchette, dans l'ordre ; la même autant de fois qu'on veut.
var targets: Array[Combatant] = []


func _init(p_actor: Combatant, p_spell: SpellDef, p_targets: Array[Combatant]) -> void:
	super(p_actor)
	spell = p_spell
	targets = p_targets


## Sorts préparés de `combatant` (vide s'il n'a pas l'Incantation).
static func spells_of(combatant: Combatant) -> Array[SpellDef]:
	var feature := combatant.definition.feature(Feature.SPELLCASTING) as SpellcastingFeature
	if feature == null:
		var none: Array[SpellDef] = []
		return none
	return feature.spells


## Fléchettes de `spell` lancé avec un emplacement de niveau 1.
static func darts_for(p_spell: SpellDef) -> int:
	return p_spell.darts_at(p_spell.level)


## Refus de lancer `p_spell` maintenant, ou vide : un sort préparé, un
## emplacement libre, une main libre pour la composante somatique. Vaut pour
## Lancer un sort et pour le sort préparé (ReadyAction).
static func cast_reason(state: CombatState, caster: Combatant, p_spell: SpellDef) -> StringName:
	if p_spell == null or not spells_of(caster).has(p_spell):
		return INVALID_CHOICE
	if caster.uses_left(Feature.SPELLCASTING) <= 0:
		return NO_USES_LEFT
	if p_spell.somatic and Grappling.free_hands(state, caster) <= 0:
		return NO_FREE_HAND
	return &""


## Dépense l'emplacement ; la composante verbale fait sortir de sa
## cachette.
static func spend_slot(state: CombatState, caster: Combatant, p_spell: SpellDef) -> Array[CombatEvent]:
	caster.spend_use(Feature.SPELLCASTING)
	if p_spell.verbal:
		return Stealth.reveal(state, caster, CombatantRevealedEvent.CAST)
	var none: Array[CombatEvent] = []
	return none


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if spell == null:
		return INVALID_CHOICE
	if not readied:
		var reason := cast_reason(state, actor, spell)
		if not reason.is_empty():
			return reason
	if targets.size() != darts_for(spell):
		return INVALID_CHOICE
	for target in targets:
		var target_reason := MagicMissile.validate_target(state, actor, spell, target)
		if not target_reason.is_empty():
			return target_reason
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var events: Array[CombatEvent] = []
	if readied:
		# L'énergie gardée part : la Concentration n'a plus d'objet.
		Effects.remove_effect(state, actor, Effect.CONCENTRATING)
	else:
		events.append_array(spend_slot(state, actor, spell))
	var damage := MagicMissile.roll(spell, targets.size(), dice)
	var missile := MagicMissileCastEvent.new(actor, null, 0, targets, damage, 0)
	missile.spell = spell
	missile.slots_left = actor.uses_left(Feature.SPELLCASTING)
	missile.readied = readied
	events.append(missile)
	events.append_array(MagicMissile.strike(state, spell, targets, damage))
	events.append_array(state.check_end())
	return events


func to_dict() -> Dictionary:
	var cells: Array = []
	for dart_target in targets:
		cells.append(RecordFields.cell_to_array(dart_target.cell))
	return {"type": RECORD, "spell": str(spell.id), "targets": cells}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide (sort que le lanceur n'a pas, case sans créature).
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var spell_id: Variant = entry.get("spell")
	var cells: Variant = entry.get("targets")
	if typeof(spell_id) != TYPE_STRING or typeof(cells) != TYPE_ARRAY:
		return null
	var found: SpellDef = null
	for known in spells_of(actor):
		if known.id == StringName(spell_id):
			found = known
	if found == null:
		return null
	var cast_targets: Array[Combatant] = []
	for raw_cell: Variant in cells:
		var cast_target := RecordFields.combatant_at(state, raw_cell)
		if cast_target == null:
			return null
		cast_targets.append(cast_target)
	return CastSpellAction.new(actor, found, cast_targets)
