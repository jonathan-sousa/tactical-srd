## Dégâts, chute à 0 PV et jets contre la mort (SRD 5.2.1, « Damage and
## Healing »).
##
## - Un monstre meurt dès qu'il tombe à 0 PV.
## - Un personnage perd connaissance (Unconscious, donc à terre) et fait un
##   jet contre la mort au début de chacun de ses tours : 10 ou plus est une
##   réussite ; 1 compte pour deux échecs ; 20 lui rend 1 PV.
## - Trois réussites : il est stabilisé. Trois échecs : il meurt.
## - Des dégâts à 0 PV comptent pour un échec, deux sur un coup critique.
## - Dégâts massifs : il meurt sur le coup si le reste des dégâts (ou les
##   dégâts subis à 0 PV) atteint ses PV maximum.
class_name HitPoints
extends RefCounted

const DEATH_SAVE_DC := 10
## Réussites ou échecs nécessaires pour être stabilisé ou mourir.
const DEATH_SAVES_NEEDED := 3


## Part des PV qui restent, de 0 (aucun) à 1 (tous). `hp` peut être une
## valeur animée, entre deux nombres entiers.
static func fraction(hp: float, max_hp: int) -> float:
	return clampf(hp / max_hp, 0.0, 1.0)


## Inflige des dégâts et applique tout ce qui en découle.
static func apply_damage(
	state: CombatState,
	target: Combatant,
	amount: int,
	type: DamageType.Type,
	graze: bool = false,
	critical: bool = false,
	knock_out: bool = false,
	then: Callable = Callable(),
) -> Array[CombatEvent]:
	var events := _apply_damage(state, target, amount, type, graze, critical, knock_out)
	# Un sort préparé : les dégâts mettent la Concentration à l'épreuve ;
	# `then`, s'il est donné, est la suite une fois la sauvegarde jouée (voir
	# Concentration.after_damage).
	events.append_array(Concentration.after_damage(state, target, DamageDefenses.adjust(target, amount, type), then))
	return events


## Comme `apply_damage` (sans critique ni Graze), mais la suite `then`
## attend la sauvegarde de Concentration de `target` : voir
## Concentration.after_damage.
static func apply_damage_then(
	state: CombatState, target: Combatant, amount: int, type: DamageType.Type, then: Callable
) -> Array[CombatEvent]:
	var events := _apply_damage(state, target, amount, type, false, false, false)
	events.append_array(Concentration.after_damage(state, target, DamageDefenses.adjust(target, amount, type), then))
	return events


## Les dégâts `rolled` passent d'abord par la résistance, la vulnérabilité
## ou l'immunité de la cible (DamageDefenses) ; le reste ne voit que ce
## qu'elle subit vraiment.
static func _apply_damage(
	state: CombatState,
	target: Combatant,
	rolled: int,
	type: DamageType.Type,
	graze: bool,
	critical: bool,
	knock_out: bool,
) -> Array[CombatEvent]:
	var amount := DamageDefenses.adjust(target, rolled, type)
	# Sommeil : des dégâts le réveillent (SleepSpell), avant de le blesser ;
	# renvoyé par un Clerc, il ne l'est plus (TurnUndeadAction).
	var woken: Array[CombatEvent] = []
	if amount > 0:
		woken = SleepSpell.wake(state, target)
		woken.append_array(TurnUndeadAction.end_on_damage(state, target))
	var events := _take_damage(state, target, amount, type, graze, critical, knock_out)
	var dealt := events[0] as DamageDealtEvent
	dealt.rolled = rolled
	dealt.defense = DamageDefenses.of(target, type)
	for i in woken.size():
		events.insert(1 + i, woken[i])
	return events


static func _take_damage(
	state: CombatState,
	target: Combatant,
	amount: int,
	type: DamageType.Type,
	graze: bool,
	critical: bool,
	knock_out: bool,
) -> Array[CombatEvent]:
	var max_hp := target.definition.max_hp
	# Immunité : aucun dégât, et donc rien de ce qui en découle.
	if amount <= 0:
		var none: Array[CombatEvent] = [DamageDealtEvent.new(target, 0, type, maxi(target.hp, 0), graze)]
		return none
	if target.dead or target.hp <= 0:
		var at_zero: Array[CombatEvent] = [DamageDealtEvent.new(target, amount, type, 0, graze)]
		if target.dead:
			return at_zero
		if amount >= max_hp:
			at_zero.append_array(_die(state, target, CombatantDiedEvent.MASSIVE_DAMAGE))
			return at_zero
		# Un combattant stabilisé qui subit des dégâts recommence ses jets.
		target.stable = false
		target.death_save_failures += 2 if critical else 1
		at_zero.append(DeathSaveRolledEvent.new(target, null, critical))
		at_zero.append_array(_check_death_saves(state, target))
		return at_zero

	var hp_before := target.hp
	# Assommer (SRD « Knocking Out a Creature ») : une attaque au corps à
	# corps qui ferait tomber la cible à 0 PV la laisse à 1 PV, inconsciente.
	if knock_out and amount >= hp_before:
		target.take_damage(hp_before - 1)
		var knocked: Array[CombatEvent] = [DamageDealtEvent.new(target, amount, type, target.hp, graze)]
		target.knocked_out = true
		Effects.add_effect(state, Effect.new(Effect.PRONE, target, target, Effect.Expiry.UNTIL_REMOVED))
		Effects.remove_effect(state, target, Effect.HIDDEN)
		knocked.append(CombatantKnockedOutEvent.new(target))
		knocked.append_array(TurnUndeadAction.end_from(state, target))
		knocked.append_array(GroundItems.drop_held(state, target))
		knocked.append_array(Grappling.release_grapples_of(state, target, GrappleEndedEvent.GRAPPLER_DOWN))
		knocked.append_array(state.check_end())
		return knocked
	target.take_damage(amount)
	target.knocked_out = false
	var events: Array[CombatEvent] = [DamageDealtEvent.new(target, amount, type, target.hp, graze)]
	if target.hp > 0:
		return events

	if target.definition.monster:
		events.append_array(_die(state, target, CombatantDiedEvent.MONSTER_AT_ZERO))
	elif amount - hp_before >= max_hp:
		events.append_array(_die(state, target, CombatantDiedEvent.MASSIVE_DAMAGE))
	else:
		target.reset_death_saves()
		target.stable = false
		# Inconscient : à terre, et plus caché (il ne se cache plus de rien).
		Effects.add_effect(state, Effect.new(Effect.PRONE, target, target, Effect.Expiry.UNTIL_REMOVED))
		Effects.remove_effect(state, target, Effect.HIDDEN)
		events.append(CombatantDownedEvent.new(target))
		events.append_array(TurnUndeadAction.end_from(state, target))
		events.append_array(GroundItems.drop_held(state, target))
		events.append_array(Grappling.release_grapples_of(state, target, GrappleEndedEvent.GRAPPLER_DOWN))
		events.append_array(state.check_end())
	return events


## Jet contre la mort au début du tour d'un combattant mourant. Avec
## l'Inspiration héroïque, un échec ouvre une décision : relancer ou non.
## Béni, il ajoute le d4 de Bénédiction (un jet de sauvegarde) ; le 1 et le
## 20 se lisent sur le d20.
static func roll_death_save(state: CombatState, combatant: Combatant, dice: Dice) -> Array[CombatEvent]:
	var blessing := BlessSpell.bonus(state, combatant, dice)
	var test := D20Test.new(
		combatant, D20Test.Kind.SAVING_THROW, D20Test.DEATH_SAVE, Dice.RollMode.NORMAL, blessing, DEATH_SAVE_DC
	)
	test.finish = func(rolled: D20Test, _dice: Dice) -> Array[CombatEvent]:
		return resolve_death_save(state, combatant, rolled)
	return D20Tests.roll(state, test, dice)


## Applique le résultat définitif d'un jet contre la mort.
static func resolve_death_save(state: CombatState, combatant: Combatant, test: D20Test) -> Array[CombatEvent]:
	var roll := test.roll
	var natural := roll.natural
	if natural == 20:
		combatant.heal(1)
		# Debout ou presque : il joue ce tour-ci, mais reste à terre.
		if combatant == state.active():
			Movement.reset_movement(state, combatant)
		var revived_event := DeathSaveRolledEvent.new(combatant, roll, false, true)
		revived_event.success = true
		revived_event.lucky = test.is_lucky()
		var revived: Array[CombatEvent] = [revived_event]
		# Après le combat, le dernier mourant relevé : c'est fini.
		revived.append_array(state.check_end())
		return revived

	var success := natural != 1 and test.total() >= DEATH_SAVE_DC
	if success:
		combatant.death_save_successes += 1
	else:
		combatant.death_save_failures += 2 if natural == 1 else 1
	var save := DeathSaveRolledEvent.new(combatant, roll)
	save.success = success
	save.lucky = test.is_lucky()
	save.blessing = test.bonus
	var events: Array[CombatEvent] = [save]
	events.append_array(_check_death_saves(state, combatant))
	return events


static func _check_death_saves(state: CombatState, combatant: Combatant) -> Array[CombatEvent]:
	if combatant.death_save_failures >= DEATH_SAVES_NEEDED:
		return _die(state, combatant, CombatantDiedEvent.DEATH_SAVES)
	if combatant.death_save_successes >= DEATH_SAVES_NEEDED:
		var events: Array[CombatEvent] = [CombatantStabilizedEvent.new(combatant)]
		events.append_array(stabilize(state, combatant))
		return events
	return []


## Un mourant devient stable (trois réussites aux jets contre la mort, ou
## Médecine par l'action Aider) : il ne fait plus de jets, ses compteurs
## repartent de zéro. Sans ennemi debout, le combat peut finir.
static func stabilize(state: CombatState, combatant: Combatant) -> Array[CombatEvent]:
	combatant.stable = true
	combatant.reset_death_saves()
	return state.check_end()


static func _die(state: CombatState, combatant: Combatant, reason: StringName) -> Array[CombatEvent]:
	combatant.hp = 0
	combatant.dead = true
	combatant.stable = false
	# Ceux qu'il agrippait sont libres ; on l'annonce avant sa mort.
	var released := Grappling.release_grapples_of(state, combatant, GrappleEndedEvent.GRAPPLER_DOWN)
	# Sa Concentration cesse (Bénédiction prend fin pour tous) ; les autres
	# effets sur un mort, ou qui devaient finir à son tour, n'ont plus
	# d'objet.
	released.append_array(Concentration.lose(state, combatant, ConcentrationLostEvent.DOWN))
	# Un Clerc mort : ceux qu'il a renvoyés ne le sont plus.
	released.append_array(TurnUndeadAction.end_from(state, combatant))
	Effects.remove_all_of(state, combatant)
	var events := released
	events.append(CombatantDiedEvent.new(combatant, reason))
	events.append_array(state.check_end())
	return events
