## Action Préparer (SRD 5.2.1 « Ready ») : on dépense son action pour agir
## plus tard par sa réaction, avant le début de son prochain tour (« First,
## you decide what perceivable circumstance will trigger your Reaction.
## Then, you choose the action you will take in response to that trigger,
## or you choose to move up to your Speed »).
##
## Le déclencheur, au choix (décision de MJ : trois circonstances qu'on
## perçoit sur la grille) :
## - ADJACENT : un ennemi arrive à son contact ;
## - IN_RANGE : un ennemi entre à portée de l'arme choisie (en vue, dans
##   l'allonge ou la portée) ;
## - APPEARS : un ennemi apparaît (sort de sa cachette, entre dans son
##   champ de vision).
## Seul un ennemi qui remplit la condition sans la remplir auparavant
## déclenche (voir ReadiedPlan.seen), jamais pendant son propre tour.
##
## Quand il se produit, le tour en cours s'interrompt juste après (« right
## after the trigger finishes ») : ReadyWindow. Le combattant joue sa
## réponse (TriggerReadiedAction) ou ignore le déclencheur
## (DeclineReadiedAction) et garde son action préparée.
class_name ReadyAction
extends Action

const ID := &"ready"

## Réponses : attaquer (l'action Attaque, une attaque), se déplacer jusqu'à
## sa vitesse, ou une autre action de la barre.
const RESPONSES: Array[StringName] = [
	AttackAction.ID,
	MoveAction.ID,
	StandardAction.DASH,
	StandardAction.DISENGAGE,
	StandardAction.DODGE,
	SearchAction.ID,
	HideAction.ID,
	HelpAction.ID,
	StudyAction.ID,
	InfluenceAction.ID,
	MagicAction.ID,
	CastSpellAction.ID,
	InteractAction.ID,
	EscapeGrappleAction.ID,
]

## Réponses qui se jouent en se déplaçant : la case se choisit au
## déclencheur (voir ReadiedPlan.move_to).
const MOVES: Array[StringName] = [MoveAction.ID, StandardAction.DASH, StandardAction.DISENGAGE]

## Déclencheurs.
const ADJACENT := &"adjacent"
const IN_RANGE := &"in_range"
const APPEARS := &"appears"
const TRIGGERS: Array[StringName] = [ADJACENT, IN_RANGE, APPEARS]

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "ready"

var response: StringName
var trigger: StringName
## Arme de l'attaque préparée et de « à portée » ; par défaut, la première
## arme de corps à corps, sinon la frappe à mains nues.
var weapon: WeaponDef
## Agripper ou Pousser avec la frappe à mains nues (voir ReadiedPlan).
var unarmed_mode: StringName
## Magie préparée (SRD « When you Ready a spell, you cast it as normal
## (expending any resources used to cast it) but hold its energy ») : les
## charges de la baguette, dépensées tout de suite ; la Concentration garde
## le sort (voir Concentration).
var charges: int = 0
## Sort préparé (réponse Lancer un sort) : son emplacement est dépensé tout
## de suite, comme les charges ; un sort mineur n'en demande pas.
var spell: SpellDef


func _init(
	p_actor: Combatant,
	p_response: StringName,
	p_trigger: StringName,
	p_weapon: WeaponDef = null,
	p_unarmed_mode: StringName = &"",
	p_charges: int = 0,
	p_spell: SpellDef = null
) -> void:
	super(p_actor)
	response = p_response
	trigger = p_trigger
	charges = p_charges
	spell = p_spell
	weapon = p_weapon
	if weapon == null:
		weapon = p_actor.melee_weapon() if p_actor.melee_weapon() != null else WeaponDef.unarmed_strike()
	unarmed_mode = p_unarmed_mode if weapon.is_unarmed() else &""


## Réponses que `actor` peut préparer maintenant, dans l'ordre de RESPONSES :
## Se libérer seulement s'il est agrippé, Magie seulement avec une baguette
## qui a encore des charges, Lancer un sort seulement avec un sort qu'il
## peut lancer.
static func available_responses(state: CombatState, actor: Combatant) -> Array[StringName]:
	var found: Array[StringName] = []
	var wand := MagicAction.magic_item_of(actor)
	for id in RESPONSES:
		if id == EscapeGrappleAction.ID and not Grappling.is_grappled(state, actor):
			continue
		if id == MagicAction.ID and (wand == null or actor.quantity_of(wand.id) <= 0):
			continue
		if id == CastSpellAction.ID and ready_spells(state, actor).is_empty():
			continue
		found.append(id)
	return found


## Sorts que `actor` peut préparer maintenant : ceux qu'il pourrait lancer
## (un emplacement libre pour un sort de niveau 1, une main libre) et que
## l'on prépare (`can_ready`).
static func ready_spells(state: CombatState, actor: Combatant) -> Array[SpellDef]:
	var found: Array[SpellDef] = []
	for known in CastSpellAction.spells_of(actor):
		if can_ready(known) and CastSpellAction.cast_reason(state, actor, known).is_empty():
			found.append(known)
	return found


## Un sort se prépare s'il se lance par une action (SRD « Ready » : « a
## casting time of an action ») et vise l'ennemi qui déclenche : ni sort de
## zone (il faudrait choisir sa direction au déclencheur), ni soins (les
## déclencheurs sont ceux d'un ennemi), ni sort à sauvegarde sur une cible
## (Flamme sacrée), ni sort qui bénit des alliés (Bénédiction). Voir
## docs/rules-deviations.md.
static func can_ready(p_spell: SpellDef) -> bool:
	return (
		p_spell.casting_time == SpellDef.CastingTime.ACTION
		and not p_spell.has_area()
		and not p_spell.is_healing()
		and not p_spell.has_target_save()
		and not p_spell.has_target_effect()
	)


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if not RESPONSES.has(response) or not TRIGGERS.has(trigger):
		return INVALID_CHOICE
	if not weapon.is_unarmed() and not actor.items.has(weapon):
		return NO_WEAPON
	if response == MagicAction.ID:
		return _validate_magic(state)
	if response == CastSpellAction.ID:
		if spell != null and not can_ready(spell):
			return INVALID_CHOICE
		return CastSpellAction.cast_reason(state, actor, spell)
	return &""


## Magie préparée : lancer le sort maintenant, comme l'action Magie (la
## baguette en main ou sortie par l'interaction gratuite, assez de charges).
func _validate_magic(state: CombatState) -> StringName:
	var item := MagicAction.magic_item_of(actor)
	if item == null:
		return NO_WEAPON
	var reason := MagicAction.charges_reason_for(actor, item, charges)
	if not reason.is_empty():
		return reason
	return MagicAction.hands_reason_for(state, actor, item)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var plan := ReadiedPlan.new(actor, response, trigger, weapon, unarmed_mode)
	var events: Array[CombatEvent] = []
	if response == MagicAction.ID:
		var item := MagicAction.magic_item_of(actor)
		plan.charges = charges
		plan.item = item
		events.append_array(MagicAction.draw_if_needed(state, actor, item))
		events.append(MagicAction.spend_charges(state, actor, item, charges, dice))
	if response == CastSpellAction.ID:
		plan.spell = spell
		var slot_spent := not spell.is_cantrip() and CastSpellAction.free_cast_of(actor, spell) == null
		events.append_array(CastSpellAction.begin_casting(state, actor, spell))
		if slot_spent:
			events.append(SpellSlotSpentEvent.new(actor, spell, actor.uses_left(Feature.SPELLCASTING)))
	# Préparer un sort demande la Concentration : celle d'un autre sort cesse.
	if response == MagicAction.ID or response == CastSpellAction.ID:
		events.append_array(Concentration.lose(state, actor, ConcentrationLostEvent.REPLACED))
	events.append_array(Ready.ready(state, plan))
	if response == MagicAction.ID or response == CastSpellAction.ID:
		events.append_array(Concentration.begin(state, actor, null, 0))
	return events


func to_dict() -> Dictionary:
	var entry := {
		"type": RECORD,
		"response": str(response),
		"trigger": str(trigger),
		"weapon": str(weapon.id),
		"mode": str(unarmed_mode),
	}
	if charges > 0:
		entry["charges"] = charges
	if spell != null:
		entry["spell"] = str(spell.id)
	return entry


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var record_response: Variant = entry.get("response")
	var record_trigger: Variant = entry.get("trigger")
	var ready_weapon := RecordFields.weapon(actor, entry.get("weapon"))
	var record_mode: Variant = entry.get("mode", "")
	if (
		typeof(record_response) != TYPE_STRING
		or typeof(record_trigger) != TYPE_STRING
		or ready_weapon == null
		or typeof(record_mode) != TYPE_STRING
	):
		return null
	var ready_charges: Variant = entry.get("charges", 0)
	if not RecordFields.is_whole_number(ready_charges):
		return null
	# `spell` : absent des préparations sans sort d'emplacement.
	var spell_id: Variant = entry.get("spell", "")
	if typeof(spell_id) != TYPE_STRING:
		return null
	var ready_spell: SpellDef = null
	for known in CastSpellAction.spells_of(actor):
		if known.id == StringName(spell_id):
			ready_spell = known
	if not (spell_id as String).is_empty() and ready_spell == null:
		return null
	return ReadyAction.new(
		actor,
		StringName(record_response),
		StringName(record_trigger),
		ready_weapon,
		StringName(record_mode),
		int(ready_charges),
		ready_spell
	)
