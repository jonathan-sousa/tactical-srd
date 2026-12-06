## Choix laissés au joueur par les règles : ordre des personnages à égalité
## d'initiative, arme de l'attaque d'opportunité, Inspiration héroïque selon
## le réglage (après un échec, après chaque dé, jamais), et leur
## enregistrement pour le rejeu.
extends "res://tests/helpers/rules_suite.gd"


static func _first(events: Array[CombatEvent], script: Script) -> CombatEvent:
	for event in events:
		if event.get_script() == script:
			return event
	return null


## Deux Guerriers et un gobelin ; `rolls` : initiative dans l'ordre.
func _party_state(rolls: Array, grid := Vector2i(12, 8)) -> CombatState:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var encounter := Fixtures.party_encounter(grid, starts, [Vector2i(11, 7)] as Array[Vector2i])
	var second := Fixtures.bare_fighter()
	second.id = &"fighter_b"
	second.display_name = "Guerrière"
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), second]
	var state := CombatState.create_party(encounter, party)
	state.start(_dice(rolls))
	return state


# --- Égalité d'initiative (SRD « Ties ») --------------------------------------------


func test_tied_characters_let_the_player_choose_the_order() -> void:
	# Les deux personnages font 10 + 1 ; le gobelin 1 + 2.
	var state := _party_state([10, 10, 1])
	var window := state.pending as InitiativeTieWindow
	assert_object(window).is_not_null()
	assert_int(window.tied.size()).is_equal(2)
	var second := state.combatants[1]
	var events := OrderInitiativeAction.new(window.decider, second).execute(state, _dice([]))
	assert_object(_first(events, InitiativeRolledEvent)).is_not_null()
	assert_object(state.initiative[0].combatant).is_same(second)
	assert_object(state.active()).is_same(second)


## `count` Guerriers et un gobelin ; `rolls` : initiative dans l'ordre.
func _fighters_state(count: int, rolls: Array) -> CombatState:
	var starts: Array[Vector2i] = []
	var party: Array[CharacterDef] = []
	for i in count:
		starts.append(Vector2i(0, i * 2))
		var fighter := Fixtures.bare_fighter()
		fighter.id = StringName("fighter_%d" % i)
		party.append(fighter)
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(11, 7)] as Array[Vector2i])
	var state := CombatState.create_party(encounter, party)
	state.start(_dice(rolls))
	return state


## Trois personnages à égalité : le joueur choisit le premier, puis l'ordre
## des deux autres (« the players decide the order among tied characters »).
func test_three_tied_characters_are_ordered_one_by_one() -> void:
	var state := _fighters_state(3, [10, 10, 10, 1])
	var a := state.combatants[0]
	var b := state.combatants[1]
	var c := state.combatants[2]
	OrderInitiativeAction.new(a, c).execute(state, _dice([]))
	var window := state.pending as InitiativeTieWindow
	assert_object(window).is_not_null()
	assert_array(window.tied).contains_exactly([a, b])
	OrderInitiativeAction.new(window.decider, b).execute(state, _dice([]))
	assert_object(state.pending).is_null()
	var order: Array[Combatant] = []
	for entry in state.initiative:
		order.append(entry.combatant)
	assert_array(order.slice(0, 3)).contains_exactly([c, b, a])
	assert_object(state.active()).is_same(c)


## Deux égalités : la seconde est posée après la première.
func test_each_tie_is_asked_in_turn() -> void:
	# Deux Guerriers à 10 + 1, deux à 5 + 1, gobelin 1 + 2.
	var state := _fighters_state(4, [10, 10, 5, 5, 1])
	var first := state.pending as InitiativeTieWindow
	assert_array(first.tied).contains_exactly([state.combatants[0], state.combatants[1]])
	OrderInitiativeAction.new(first.decider, state.combatants[1]).execute(state, _dice([]))
	var second := state.pending as InitiativeTieWindow
	assert_object(second).is_not_null()
	assert_array(second.tied).contains_exactly([state.combatants[2], state.combatants[3]])
	OrderInitiativeAction.new(second.decider, state.combatants[3]).execute(state, _dice([]))
	assert_object(state.pending).is_null()
	assert_object(state.initiative[2].combatant).is_same(state.combatants[3])


func test_no_tie_question_between_a_monster_and_a_character() -> void:
	# Guerrier 10 + 1 = 11, Guerrière 5 + 1 = 6, gobelin 9 + 2 = 11 : le MJ
	# fait passer le personnage d'abord, sans question.
	var state := _party_state([10, 5, 9])
	assert_object(state.pending).is_null()
	assert_object(state.initiative[0].combatant).is_same(state.combatants[0])


func test_ai_keeps_the_tied_order() -> void:
	var state := _party_state([10, 10, 1])
	var answer := EnemyAI.decide(state) as OrderInitiativeAction
	assert_object(answer.first).is_same(state.combatants[0])


# --- Arme de l'attaque d'opportunité --------------------------------------------------


func _goblin_leaves_fighter() -> CombatState:
	var definition := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(definition, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(definition, Feature.HEROIC_INSPIRATION)
	var state := Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(12, 8), Vector2i(3, 3), [Vector2i(4, 3)] as Array[Vector2i]), definition
	)
	state.start(_dice([1, 20]))
	MoveAction.new(state.combatants[1], Vector2i(6, 3)).execute(state, _dice([]))
	assert_object(state.pending).is_instanceof(ReactionWindow)
	return state


func test_opportunity_attack_with_the_chosen_melee_weapon() -> void:
	var state := _goblin_leaves_fighter()
	var fighter := state.combatants[0]
	var flail: WeaponDef = fighter.definition.weapons[1]
	# Une réaction ne sort pas d'arme : le fléau doit être en main.
	fighter.held.append(flail)
	assert_array(OpportunityAttacks.opportunity_weapons(state, fighter)).contains([flail])
	# 15 + 5 = 20 : touché, Fléau 1d8 + 3.
	var events := OpportunityAttackAction.new(fighter, flail).execute(state, _dice([15, 4]))
	var result := (_first(events, AttackRolledEvent) as AttackRolledEvent).result
	assert_object(result.weapon).is_same(flail)
	assert_bool(result.opportunity).is_true()


func test_opportunity_attack_refuses_a_weapon_that_is_not_melee() -> void:
	var state := _goblin_leaves_fighter()
	var fighter := state.combatants[0]
	var bow := Fixtures.shortbow()
	assert_str(OpportunityAttackAction.new(fighter, bow).validate(state)).is_equal(Action.NO_WEAPON)


# --- Inspiration héroïque selon le réglage ------------------------------------------


func test_a_combat_is_created_with_the_inspiration_setting() -> void:
	var party: Array[CharacterDef] = [Fixtures.fighter_lvl1()]
	var starts: Array[Vector2i] = [Vector2i(0, 1)]
	var enemies: Array[Vector2i] = [Vector2i(6, 1)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, enemies)
	var never := CombatState.create_party(encounter, party, [], [], CombatState.InspirationOffer.NEVER)
	assert_int(never.inspiration_offer).is_equal(CombatState.InspirationOffer.NEVER)
	# Sans réglage : après un échec.
	var default_offer := CombatState.create_party(encounter, party).inspiration_offer
	assert_int(default_offer).is_equal(CombatState.InspirationOffer.ON_FAILURE)


func _inspired_fighter_state(offer: CombatState.InspirationOffer) -> CombatState:
	var definition := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(definition, Feature.SAVAGE_ATTACKER)
	var state := Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(12, 8), Vector2i(0, 1), [Vector2i(1, 1)] as Array[Vector2i]), definition
	)
	state.inspiration_offer = offer
	state.start(_dice([10, 5]))
	# Après chaque dé : même l'initiative propose l'Inspiration. Il la garde.
	if state.pending is InspirationWindow:
		assert_str((state.pending as InspirationWindow).test.label).is_equal(D20Test.INITIATIVE)
		DeclineInspirationAction.new(state.combatants[0]).execute(state, _dice([]))
	return state


func test_inspiration_after_a_failure_only_by_default() -> void:
	var state := _inspired_fighter_state(CombatState.InspirationOffer.ON_FAILURE)
	var fighter := state.combatants[0]
	# 15 + 5 = 20 : touché, pas de question ; 2d6 + 3.
	var events := AttackAction.new(fighter, state.combatants[1], fighter.definition.weapons[0]).execute(
		state, _dice([15, 4, 4])
	)
	assert_object(state.pending).is_null()
	assert_object(_first(events, AttackRolledEvent)).is_not_null()


func test_inspiration_after_every_die_is_offered_on_a_hit_and_on_damage() -> void:
	var state := _inspired_fighter_state(CombatState.InspirationOffer.ON_EVERY_DIE)
	var fighter := state.combatants[0]
	var goblin := state.combatants[1]
	goblin.hp = 50
	AttackAction.new(fighter, goblin, fighter.definition.weapons[0]).execute(state, _dice([15]))
	# Touché, mais l'Inspiration est proposée quand même.
	assert_object(state.pending).is_instanceof(InspirationWindow)
	DeclineInspirationAction.new(fighter).execute(state, _dice([4, 5]))
	# Dégâts 4 + 5 + 3 : la relance d'un dé de dégâts est proposée.
	var damage_window := state.pending as InspirationWindow
	assert_object(damage_window).is_not_null()
	assert_object(damage_window.damage).is_not_null()
	# Le plus bas (4) est relancé : 6. 6 + 5 + 3 = 14.
	var events := UseInspirationAction.new(fighter).execute(state, _dice([6]))
	var used := _first(events, InspirationUsedEvent) as InspirationUsedEvent
	assert_int(used.old_value).is_equal(4)
	assert_int(used.new_value).is_equal(6)
	assert_int((_first(events, AttackRolledEvent) as AttackRolledEvent).result.damage).is_equal(14)
	assert_int(goblin.hp).is_equal(36)
	assert_bool(fighter.uses_left(Feature.HEROIC_INSPIRATION) > 0).is_false()


## Refuser la relance d'un dé de dégâts garde les dégâts tels quels.
func test_declining_inspiration_on_damage_keeps_the_damage() -> void:
	var state := _inspired_fighter_state(CombatState.InspirationOffer.ON_EVERY_DIE)
	var fighter := state.combatants[0]
	var goblin := state.combatants[1]
	goblin.hp = 50
	AttackAction.new(fighter, goblin, fighter.definition.weapons[0]).execute(state, _dice([15]))
	DeclineInspirationAction.new(fighter).execute(state, _dice([4, 5]))
	assert_object((state.pending as InspirationWindow).damage).is_not_null()
	# Dégâts 4 + 5 + 3, gardés : 12.
	var events := DeclineInspirationAction.new(fighter).execute(state, _dice([]))
	assert_object(state.pending).is_null()
	assert_object(_first(events, InspirationUsedEvent)).is_null()
	assert_int((_first(events, AttackRolledEvent) as AttackRolledEvent).result.damage).is_equal(12)
	assert_int(goblin.hp).is_equal(38)
	assert_bool(fighter.uses_left(Feature.HEROIC_INSPIRATION) > 0).is_true()


func test_inspiration_never_offered() -> void:
	var state := _inspired_fighter_state(CombatState.InspirationOffer.NEVER)
	var fighter := state.combatants[0]
	AttackAction.new(fighter, state.combatants[1], fighter.definition.weapons[0]).execute(state, _dice([2]))
	assert_object(state.pending).is_null()
	assert_bool(fighter.uses_left(Feature.HEROIC_INSPIRATION) > 0).is_true()


func test_inspiration_on_a_failed_ability_check() -> void:
	# Chercher raté : l'Inspiration est proposée (un test raté, pas seulement
	# une attaque).
	var state := _inspired_fighter_state(CombatState.InspirationOffer.ON_FAILURE)
	var fighter := state.combatants[0]
	var goblin := state.combatants[1]
	Effects.add_effect(state, Effect.new(Effect.HIDDEN, goblin, goblin, Effect.Expiry.UNTIL_REMOVED, 18))
	SearchAction.new(fighter).execute(state, _dice([3]))
	var window := state.pending as InspirationWindow
	assert_object(window).is_not_null()
	assert_str(window.test.label).is_equal(CharacterDef.PERCEPTION)
	var events := UseInspirationAction.new(fighter).execute(state, _dice([19]))
	var searched := _first(events, SearchAttemptedEvent) as SearchAttemptedEvent
	assert_int(searched.roll.natural).is_equal(19)
	assert_array(searched.found).contains([goblin])


# --- Enregistrement -------------------------------------------------------------------


func test_new_choices_are_recorded_and_read_back() -> void:
	var state := _party_state([10, 10, 1])
	var fighter := state.combatants[0]
	var second := state.combatants[1]
	var luck := CombatRecord.action_from_dict(state, fighter, UseLuckAction.new(fighter).to_dict())
	assert_object(luck).is_instanceof(UseLuckAction)
	(
		assert_object(CombatRecord.action_from_dict(state, fighter, DeclineLuckAction.new(fighter).to_dict()))
		. is_instanceof(DeclineLuckAction)
	)
	var kept := (
		CombatRecord.action_from_dict(state, fighter, KeepDamageRollAction.new(fighter, 1).to_dict())
		as KeepDamageRollAction
	)
	assert_int(kept.index).is_equal(1)
	var order := (
		CombatRecord.action_from_dict(state, fighter, OrderInitiativeAction.new(fighter, second).to_dict())
		as OrderInitiativeAction
	)
	assert_object(order.first).is_same(second)
	var reaction := (
		CombatRecord.action_from_dict(state, fighter, OpportunityAttackAction.new(fighter).to_dict())
		as OpportunityAttackAction
	)
	assert_object(reaction.weapon).is_same(fighter.melee_weapon())
	# Une arme que ce personnage n'a pas : entrée invalide.
	(
		assert_object(
			CombatRecord.action_from_dict(state, fighter, {"type": OpportunityAttackAction.RECORD, "weapon": "flail"})
		)
		. is_null()
	)
	# Sans arme dans l'entrée (enregistrement d'avant la v3) : la première.
	var old := (
		CombatRecord.action_from_dict(state, fighter, {"type": OpportunityAttackAction.RECORD})
		as OpportunityAttackAction
	)
	assert_object(old.weapon).is_same(fighter.melee_weapon())


func test_record_keeps_the_inspiration_setting() -> void:
	var record := CombatRecord.new()
	record.encounter_id = &"goblin_ambush"
	record.party = [PartyMember.fresh(Fixtures.bare_fighter())]
	record.inspiration_offer = CombatState.InspirationOffer.ON_EVERY_DIE
	var read := CombatRecord.from_json(record.to_json())
	assert_int(read.inspiration_offer).is_equal(CombatState.InspirationOffer.ON_EVERY_DIE)
