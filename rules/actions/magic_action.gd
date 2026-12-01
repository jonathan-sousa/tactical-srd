## Action Magie (SRD « Magic ») : « you cast a spell that has a casting time
## of an action or use a feature or magic item that requires a Magic
## action ». Dans le jeu, la seule source de magie est la Baguette de
## projectiles magiques (SRD « Wand of Magic Missiles ») :
## - « While holding it, you can expend no more than 3 charges to cast
##   Magic Missile from it » : une charge, le sort de niveau 1 ; une charge
##   de plus, un niveau de plus ;
## - Projectile magique (« Magic Missile ») : trois fléchettes, une de plus
##   par niveau ; chacune frappe une créature que l'on voit à 120 ft, sans
##   jet d'attaque, pour 1d4 + 1 dégâts de force ; elles frappent en même
##   temps ;
## - un sort lancé depuis un objet ne demande pas de composantes (« requires
##   no components ») : il ne fait pas sortir de sa cachette ;
## - la dernière charge dépensée, on lance 1d20 : sur un 1, la baguette
##   tombe en poussière.
## Il faut tenir la baguette : la sortir prend l'interaction gratuite du tour
## (Hands), avec une main libre.
class_name MagicAction
extends Action

const ID := &"magic"
const MAX_CHARGES := 3
## Fléchettes du sort de niveau 1.
const BASE_DARTS := 3
const RANGE_FEET := 120
## Dégâts d'une fléchette : 1d4 + 1.
const DART_DIE := 4
const DART_BONUS := 1

var item: WeaponDef
var charges: int
## Une cible par fléchette, dans l'ordre ; la même autant de fois qu'on veut.
var targets: Array[Combatant] = []


func _init(p_actor: Combatant, p_item: WeaponDef, p_charges: int, p_targets: Array[Combatant]) -> void:
	super(p_actor)
	item = p_item
	charges = p_charges
	targets = p_targets


## Fléchettes pour ce nombre de charges : 3, 4 ou 5.
static func darts_for(p_charges: int) -> int:
	return BASE_DARTS + p_charges - 1


## Objet magique que `combatant` porte (la baguette), ou `null`.
static func magic_item_of(combatant: Combatant) -> WeaponDef:
	for weapon in combatant.weapons:
		if weapon.kind == WeaponDef.Kind.ITEM and weapon.charges > 0 and combatant.carried(weapon) > 0:
			return weapon
	return null


## Créature que l'on peut viser : vivante, vue, à 120 ft.
static func can_target(state: CombatState, caster: Combatant, target: Combatant) -> StringName:
	if target == null or target.is_dead:
		return NO_TARGET
	if target != caster and not state.can_see(caster, target):
		return TARGET_NOT_VISIBLE
	if state.distance_feet(caster, target) > RANGE_FEET:
		return TARGET_OUT_OF_RANGE
	return &""


## Faut-il sortir la baguette avant de lancer ? Vide si elle est en main ou
## si l'interaction gratuite peut la sortir, sinon la raison du refus.
func hands_reason(state: CombatState) -> StringName:
	if actor.held.has(item):
		return &""
	if readied or state.active() != actor or state.object_interaction_used:
		return NOT_HELD
	if state.free_hands(actor) <= 0:
		return NO_FREE_HAND
	return &""


func _validate(state: CombatState) -> StringName:
	if _action_spent(state):
		return ACTION_ALREADY_USED
	if item == null or item.kind != WeaponDef.Kind.ITEM or actor.carried(item) <= 0:
		return NO_WEAPON
	if charges < 1 or charges > MAX_CHARGES:
		return INVALID_CHOICE
	if actor.quantity_of(item.id) < charges:
		return NO_USES_LEFT
	if targets.size() != darts_for(charges):
		return INVALID_CHOICE
	for target in targets:
		var reason := can_target(state, actor, target)
		if not reason.is_empty():
			return reason
	return hands_reason(state)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var events: Array[CombatEvent] = []
	if not actor.held.has(item):
		state.object_interaction_used = true
		var draw := HandStep.new(HandStep.Kind.DRAW, item)
		Hands.perform(state, actor, draw)
		events.append(HandsChangedEvent.new(actor, draw))
	var left := actor.quantity_of(item.id) - charges
	actor.quantities[item.id] = left
	var damage: Array[int] = []
	var totals: Dictionary[Combatant, int] = {}
	for target in targets:
		var dart := dice.roll_die(DART_DIE) + DART_BONUS
		damage.append(dart)
		totals[target] = totals.get(target, 0) + dart
	var missile := MagicMissileEvent.new(actor, item, charges, targets, damage, left)
	if left == 0:
		missile.last_charge_roll = dice.roll_die(20)
		if missile.last_charge_roll == 1:
			missile.destroyed = true
			actor.held.erase(item)
			actor.weapons.erase(item)
			actor.found.erase(item.id)
			actor.quantities.erase(item.id)
	events.append(missile)
	# Les fléchettes frappent en même temps : chaque cible subit leur somme.
	for target: Combatant in totals:
		events.append_array(HitPoints.apply_damage(state, target, totals[target], DamageType.Type.FORCE))
	events.append_array(state.check_end())
	return events
