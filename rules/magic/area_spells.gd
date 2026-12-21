## Sorts de zone (SRD 5.2.1 « Areas of Effect », « Saving Throws ») : Mains
## brûlantes (cône, Dextérité) et Vague tonnante (cube, Constitution, et
## poussée). Chaque créature dans la zone fait un jet de sauvegarde contre
## le DD des sorts du lanceur : un échec, tous les dégâts ; une réussite, la
## moitié (« half as much damage only »).
##
## La zone (Area) s'arrête au bord du plateau et au décor : une case que la
## case du lanceur ne voit pas est derrière un abri total (« if no
## unblocked straight line extends from the point of origin to a location
## within the area of effect, that location isn't included »). Un abri
## partiel donne +2 aux sauvegardes de Dextérité (SRD « Cover »), comme à la
## CA contre une attaque (Cover).
##
## Déroulé, toujours dans le même ordre (le rejeu en dépend) :
## 1. les créatures de la zone font leur sauvegarde l'une après l'autre,
##    dans l'ordre d'initiative ; un jet peut attendre une décision (Chance
##    du Halfelin, Inspiration héroïque), la suite reprend après ;
## 2. les dégâts sont lancés une fois pour toutes, puis subis dans le même
##    ordre (chaque sauvegarde de Concentration peut, elle aussi, attendre) ;
## 3. Vague tonnante repousse ceux qui ont raté leur sauvegarde, le plus
##    éloigné du lanceur d'abord, pour que chacun ait la place de reculer.
## Ordre et poussée sont des décisions de MJ (docs/rules-deviations.md).
class_name AreaSpells
extends RefCounted

## Raison de la sauvegarde (SavingThrowRolledEvent.reason).
const REASON := &"area_spell"


## Cases que la zone de `spell` couvre vers `direction` : dans le plateau,
## hors décor, et vues de la case du lanceur.
static func cells(state: CombatState, caster: Combatant, spell: SpellDef, direction: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell in Area.cells(spell.area_shape, spell.area_feet, caster.cell, direction):
		if (
			state.pathfinder.is_inside(cell)
			and not state.pathfinder.is_blocked(cell)
			and state.line_of_sight.is_clear(caster.cell, cell)
		):
			found.append(cell)
	return found


## Créatures prises dans la zone, alliées comme ennemies, dans l'ordre
## d'initiative : l'ordre de leurs sauvegardes.
static func targets(state: CombatState, caster: Combatant, spell: SpellDef, direction: Vector2i) -> Array[Combatant]:
	var area := cells(state, caster, spell, direction)
	var found: Array[Combatant] = []
	for entry in state.initiative:
		if not entry.combatant.dead and area.has(entry.combatant.cell):
			found.append(entry.combatant)
	return found


## DD des sorts de `caster` (SpellcastingFeature.save_dc), +1 sous
## Sorcellerie innée.
static func save_dc(state: CombatState, caster: Combatant) -> int:
	var feature := caster.definition.feature(Feature.SPELLCASTING) as SpellcastingFeature
	var bonus := 1 if Effects.has_effect(state, caster, Effect.INNATE_SORCERY) else 0
	return feature.save_dc(caster.definition) + bonus


## Bonus d'abri de `target` à sa sauvegarde : seulement en Dextérité.
static func cover(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> int:
	if spell.save_ability != Abilities.Ability.DEXTERITY:
		return 0
	return Cover.cover_bonus(state, caster, target)


## Chance que `target` rate sa sauvegarde, de 0.0 à 1.0.
static func fail_chance(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> float:
	var success := SavingThrows.success_chance(
		state, target, spell.save_ability, save_dc(state, caster), cover(state, caster, spell, target)
	)
	return 1.0 - success


## Dégâts moyens que subira `target`, selon sa chance de rater.
static func expected_damage(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> float:
	var average := DiceExpression.parse(spell.damage_dice).average()
	var fail := fail_chance(state, caster, spell, target)
	return fail * average + (1.0 - fail) * average / 2.0


## Dégâts d'une sauvegarde réussie (la moitié, arrondie vers le bas :
## division entière voulue).
@warning_ignore("integer_division")
static func half(damage: int) -> int:
	return damage / 2


## Le sort part vers `direction` : les sauvegardes, puis les dégâts, puis
## la poussée, et la fin du combat s'il est fini. Les créatures épargnées
## par Sort prudent (`protected`, Metamagic) ne font pas de sauvegarde
## (réussie d'office) et ne subissent rien.
static func cast(
	state: CombatState,
	caster: Combatant,
	spell: SpellDef,
	direction: Vector2i,
	free_cast: Feature,
	protected: Array[Combatant],
	dice: Dice
) -> Array[CombatEvent]:
	var caught := targets(state, caster, spell, direction)
	var cast_event := AreaSpellCastEvent.new(
		caster,
		spell,
		direction,
		cells(state, caster, spell, direction),
		caught,
		save_dc(state, caster),
		caster.uses_left(Feature.SPELLCASTING)
	)
	cast_event.free_cast = free_cast
	var events: Array[CombatEvent] = [cast_event]
	var exposed: Array[Combatant] = []
	for target in caught:
		if not protected.has(target):
			exposed.append(target)
	var failed: Array[Combatant] = []
	events.append_array(_save_from(state, caster, spell, exposed, failed, 0, dice))
	return events


## Sauvegarde de la créature `index`, puis la suite.
static func _save_from(
	state: CombatState,
	caster: Combatant,
	spell: SpellDef,
	caught: Array[Combatant],
	failed: Array[Combatant],
	index: int,
	dice: Dice
) -> Array[CombatEvent]:
	if index == caught.size():
		return _strike(state, caster, spell, caught, failed, dice)
	var target := caught[index]
	var then := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		if not success:
			failed.append(target)
		return _save_from(state, caster, spell, caught, failed, index + 1, next_dice)
	return SavingThrows.roll(
		state,
		target,
		spell.save_ability,
		save_dc(state, caster),
		REASON,
		caster,
		then,
		dice,
		cover(state, caster, spell, target)
	)


## Les dégâts, lancés une fois pour toutes (aucun dé si la zone est vide).
static func _strike(
	state: CombatState,
	caster: Combatant,
	spell: SpellDef,
	caught: Array[Combatant],
	failed: Array[Combatant],
	dice: Dice
) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	if caught.is_empty():
		return events
	var expression := DiceExpression.parse(spell.damage_dice)
	var rolls: Array[int] = []
	var total := expression.modifier
	for die in expression.count:
		rolls.append(dice.roll_die(expression.sides))
		total += rolls.back()
	events.append(SpellDamageRolledEvent.new(caster, spell, rolls, total))
	events.append_array(_damage_from(state, caster, spell, caught, failed, total, 0))
	return events


## Dégâts subis par la créature `index`, puis la suite ; après la dernière,
## la poussée et la fin du combat.
static func _damage_from(
	state: CombatState,
	caster: Combatant,
	spell: SpellDef,
	caught: Array[Combatant],
	failed: Array[Combatant],
	total: int,
	index: int,
) -> Array[CombatEvent]:
	if index == caught.size():
		var events := _push(state, caster, spell, failed)
		events.append_array(state.check_end())
		return events
	var target := caught[index]
	# Pris dans la zone, il a fui pendant le sort (seuil de fuite de la
	# rencontre, CombatState.check_end) : il a quitté le combat.
	if not state.combatants.has(target):
		return _damage_from(state, caster, spell, caught, failed, total, index + 1)
	var amount := total if failed.has(target) else half(total)
	# Les dés d'une sauvegarde de Concentration sont ceux de l'action en
	# cours (CombatState.current_dice) : la suite n'en lance aucun.
	var then := func(_next_dice: Dice) -> Array[CombatEvent]:
		return _damage_from(state, caster, spell, caught, failed, total, index + 1)
	return HitPoints.apply_damage_then(state, target, amount, spell.damage_type, then)


## Vague tonnante : ceux qui ont raté leur sauvegarde sont repoussés, le
## plus éloigné du lanceur d'abord (à égalité, dans l'ordre d'initiative).
@warning_ignore("integer_division")
static func _push(
	state: CombatState, caster: Combatant, spell: SpellDef, failed: Array[Combatant]
) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	if spell.push_feet <= 0:
		return events
	var order: Array[Combatant] = []
	for target in failed:
		if not target.dead and state.combatants.has(target):
			order.append(target)
	var distance := func(combatant: Combatant) -> int: return GridPathfinder.chebyshev(caster.cell, combatant.cell)
	# Tri stable à la main : sort_custom ne garde pas l'ordre des égalités.
	var sorted: Array[Combatant] = []
	for target in order:
		var at := sorted.size()
		for i in sorted.size():
			if distance.call(target) > distance.call(sorted[i]):
				at = i
				break
		sorted.insert(at, target)
	for target in sorted:
		var path := push_path(state, caster, target, spell.push_feet / Movement.FEET_PER_SQUARE)
		if not path.is_empty():
			events.append_array(Grappling.push(state, target, path))
	return events


## Cases où `target` est repoussé de `squares` cases en s'éloignant de
## `caster`, en ligne droite : il s'arrête avant le bord, le décor, une
## créature ou un coin de décor en diagonale (comme un déplacement, voir
## GridPathfinder). Vide s'il ne peut pas bouger.
static func push_path(state: CombatState, caster: Combatant, target: Combatant, squares: int) -> Array[Vector2i]:
	var step := Vector2i(signi(target.cell.x - caster.cell.x), signi(target.cell.y - caster.cell.y))
	var path: Array[Vector2i] = []
	var cell := target.cell
	for i in squares:
		var next := cell + step
		if (
			not state.pathfinder.is_inside(next)
			or state.pathfinder.is_blocked(next)
			or state.combatant_at(next) != null
		):
			break
		if (
			step.x != 0
			and step.y != 0
			and (
				state.pathfinder.is_blocked(cell + Vector2i(step.x, 0))
				or state.pathfinder.is_blocked(cell + Vector2i(0, step.y))
			)
		):
			break
		path.append(next)
		cell = next
	return path
