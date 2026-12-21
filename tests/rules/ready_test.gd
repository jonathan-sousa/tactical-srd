## Action Préparer (SRD 5.2.1 « Ready ») : dépenser son action pour agir
## plus tard par sa réaction, quand un déclencheur choisi se produit, avant
## le début de son prochain tour.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _rogue: Combatant


## Guerrier complet (sans Savage Attacker ni Inspiration), Roublard, et
## gobelins guerriers complets (40 PV). Initiative : Guerrier, Roublard,
## puis les gobelins.
func _fight(
	fighter_cell: Vector2i, rogue_cell: Vector2i, goblin_cells: Array[Vector2i], blocked: Array[Vector2i] = []
) -> void:
	var starts: Array[Vector2i] = [fighter_cell, rogue_cell]
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	var party: Array[CharacterDef] = [fighter, Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(
		Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells, blocked, Fixtures.goblin_warrior()), party
	)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	var rolls: Array = [20, 2]
	for cell in goblin_cells:
		rolls.append(1)
	_state.start(_dice(rolls))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	if _state.pending is InitiativeSwapWindow:
		DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	for goblin in _goblins():
		goblin.definition.max_hp = 40
		goblin.hp = 40


func _goblins() -> Array[Combatant]:
	return _state.combatants.slice(2)


func _goblin() -> Combatant:
	return _goblins()[0]


func _weapon(who: Combatant, id: StringName) -> WeaponDef:
	return who.definition.weapon_by_id(id)


func _readied(action: Action) -> Action:
	action.readied = true
	return action


## Le Guerrier en (2, 1) prépare `response` sur `trigger`, avec l'épée à
## deux mains ; puis c'est au gobelin, en (5, 0).
func _fighter_readies(response: StringName, trigger: StringName) -> void:
	_fight(Vector2i(2, 1), Vector2i(0, 6), [Vector2i(5, 0)])
	_run(ReadyAction.new(_fighter, response, trigger, _weapon(_fighter, &"greatsword")))
	_end_turns_until(_goblin())


# --- Préparer -------------------------------------------------------------------


func test_ready_spends_the_action_and_lasts_until_the_next_turn() -> void:
	_fight(Vector2i(2, 1), Vector2i(0, 6), [Vector2i(5, 0)])
	var events := _run(
		ReadyAction.new(_fighter, AttackAction.ID, ReadyAction.IN_RANGE, _weapon(_fighter, &"greatsword"))
	)
	assert_bool(_state.action_used).is_true()
	assert_bool(Effects.has_effect(_state, _fighter, Effect.READIED)).is_true()
	var readied := _events_of(events, ActionReadiedEvent)[0] as ActionReadiedEvent
	assert_str(readied.plan.response).is_equal(AttackAction.ID)
	assert_str(ReadyAction.new(_fighter, AttackAction.ID, ReadyAction.IN_RANGE).validate(_state)).is_equal(
		Action.ACTION_ALREADY_USED
	)
	# Au début de son prochain tour, c'est fini.
	_run(EndTurnAction.new(_fighter))
	_end_turns_until(_fighter)
	assert_bool(Effects.has_effect(_state, _fighter, Effect.READIED)).is_false()
	assert_object(Ready.readied_plan(_state, _fighter)).is_null()


func test_unknown_response_or_trigger_is_refused() -> void:
	_fight(Vector2i(2, 1), Vector2i(0, 6), [Vector2i(5, 0)])
	assert_str(ReadyAction.new(_fighter, &"fly", ReadyAction.IN_RANGE).validate(_state)).is_equal(Action.INVALID_CHOICE)
	assert_str(ReadyAction.new(_fighter, AttackAction.ID, &"sunrise").validate(_state)).is_equal(Action.INVALID_CHOICE)


func test_a_readied_attack_strikes_the_enemy_entering_reach() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	var goblin := _goblin()
	# Il va de (5, 0) à (0, 0) : en (3, 0), il entre dans l'allonge.
	var events := _run(MoveAction.new(goblin, Vector2i(0, 0)))
	var window := _state.pending as ReadyWindow
	assert_object(window).is_not_null()
	assert_object(window.decider).is_same(_fighter)
	assert_object(window.enemy).is_same(goblin)
	assert_that(goblin.cell).is_equal(Vector2i(3, 0))
	assert_int(_events_of(events, ReadyTriggerOccurredEvent).size()).is_equal(1)
	# 15 + 5 = 20 : touché ; 2d6 à 3 et 3, + 3 : 9 dégâts.
	var attack := _readied(AttackAction.new(_fighter, goblin, _weapon(_fighter, &"greatsword")))
	events = _run(TriggerReadiedAction.new(_fighter, attack), [15, 3, 3])
	var taken := _events_of(events, ReadiedActionTakenEvent)
	assert_int(taken.size()).is_equal(1)
	assert_object((taken[0] as ReadiedActionTakenEvent).combatant).is_same(_fighter)
	assert_object((taken[0] as ReadiedActionTakenEvent).enemy).is_same(goblin)
	assert_str((taken[0] as ReadiedActionTakenEvent).plan.response).is_equal(AttackAction.ID)
	assert_int(goblin.hp).is_equal(31)
	assert_bool(_fighter.reaction_available).is_false()
	assert_bool(Effects.has_effect(_state, _fighter, Effect.READIED)).is_false()
	# Son déplacement reprend : la réaction du Guerrier est prise, pas
	# d'attaque d'opportunité en quittant son allonge.
	assert_that(goblin.cell).is_equal(Vector2i(0, 0))
	assert_object(_state.pending).is_null()
	# Le tour du gobelin n'a rien perdu : action intacte, 5 cases parcourues.
	assert_bool(_state.action_used).is_false()
	assert_int(_state.movement_left).is_equal(1)


func test_ignoring_the_trigger_keeps_the_readied_action() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	var goblin := _goblin()
	_run(MoveAction.new(goblin, Vector2i(3, 0)))
	assert_object(_state.pending).is_instanceof(ReadyWindow)
	_run(DeclineReadiedAction.new(_fighter))
	assert_object(_state.pending).is_null()
	assert_bool(_fighter.reaction_available).is_true()
	assert_bool(Effects.has_effect(_state, _fighter, Effect.READIED)).is_true()
	# Il ressort (le Guerrier le laisse partir) puis revient : le
	# déclencheur se reproduit.
	_run(MoveAction.new(goblin, Vector2i(4, 0)))
	_run(DeclineReactionAction.new(_fighter))
	_run(MoveAction.new(goblin, Vector2i(3, 0)))
	assert_object(_state.pending).is_instanceof(ReadyWindow)


## « or ignore the trigger » : le déplacement de l'ennemi, arrêté par le
## déclencheur, reprend jusqu'à sa case d'arrivée.
func test_ignoring_the_trigger_resumes_the_enemy_move() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	var goblin := _goblin()
	# Il va de (5, 0) à (1, 0) : en (3, 0), il entre dans l'allonge.
	_run(MoveAction.new(goblin, Vector2i(1, 0)))
	assert_object(_state.pending).is_instanceof(ReadyWindow)
	assert_that(goblin.cell).is_equal(Vector2i(3, 0))
	_run(DeclineReadiedAction.new(_fighter))
	assert_object(_state.pending).is_null()
	assert_that(goblin.cell).is_equal(Vector2i(1, 0))
	assert_int(_state.movement_left).is_equal(2)


## Le déclencheur est « a perceivable circumstance » qui se produit : un
## ennemi déjà au contact quand le Guerrier prépare ne le déclenche pas en
## restant là, ni en bougeant sans quitter le contact. Ready.ready le note
## elle-même : le test l'appelle sans passer par l'action, dont la suite
## (CombatState.after_action) relit aussi qui remplit le déclencheur.
func test_an_enemy_already_meeting_the_trigger_does_not_set_it_off() -> void:
	_fight(Vector2i(2, 1), Vector2i(0, 6), [Vector2i(3, 1)])
	Ready.ready(
		_state, ReadiedPlan.new(_fighter, AttackAction.ID, ReadyAction.ADJACENT, _weapon(_fighter, &"greatsword"))
	)
	# Tour du Roublard : le gobelin reste au contact, rien.
	_run(EndTurnAction.new(_fighter))
	assert_object(_state.pending).is_null()
	# Une fenêtre ouverte bloquerait la fin du tour suivant : on s'arrête là.
	if _state.pending != null:
		return
	_run(EndTurnAction.new(_rogue))
	assert_object(_state.active()).is_same(_goblin())
	# Il tourne autour du Guerrier, toujours au contact.
	_run(MoveAction.new(_goblin(), Vector2i(3, 2)))
	assert_object(_state.pending).is_null()
	assert_that(_goblin().cell).is_equal(Vector2i(3, 2))


func test_only_enemies_trigger_and_not_on_its_own_turn() -> void:
	_fight(Vector2i(2, 1), Vector2i(6, 6), [Vector2i(9, 0)])
	_run(ReadyAction.new(_fighter, AttackAction.ID, ReadyAction.ADJACENT, _weapon(_fighter, &"greatsword")))
	# Le Guerrier s'approche lui-même : rien pendant son tour.
	_run(MoveAction.new(_fighter, Vector2i(7, 1)))
	_run(MoveAction.new(_fighter, Vector2i(8, 1)))
	assert_object(_state.pending).is_null()
	# Le Roublard arrive au contact : c'est un allié, rien non plus.
	_run(EndTurnAction.new(_fighter))
	_run(MoveAction.new(_rogue, Vector2i(7, 2)))
	assert_object(_state.pending).is_null()


func test_a_readied_reaction_needs_the_reaction() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	_fighter.reaction_available = false
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	assert_object(_state.pending).is_null()


## Neutralisé (paralysé), on ne prend pas de réaction (condition
## Incapacitated), même si elle est revenue à son tour.
func test_an_incapacitated_readier_lets_the_trigger_pass() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	Effects.add_effect(_state, Effect.new(Effect.PARALYZED, _fighter, _goblin(), Effect.Expiry.UNTIL_REMOVED))
	assert_bool(_fighter.reaction_available).is_true()
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	assert_object(_state.pending).is_null()


func test_the_attack_must_be_the_one_readied() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	var flail := _readied(AttackAction.new(_fighter, _goblin(), _weapon(_fighter, &"flail")))
	assert_str(TriggerReadiedAction.new(_fighter, flail).validate(_state)).is_equal(Action.NOT_READIED)
	var not_readied := AttackAction.new(_fighter, _goblin(), _weapon(_fighter, &"greatsword"))
	assert_str(TriggerReadiedAction.new(_fighter, not_readied).validate(_state)).is_equal(Action.NOT_READIED)


func test_a_readied_shot_at_an_enemy_who_appears() -> void:
	# Le gobelin, caché derrière l'arbre (3, 2), en sort : le Roublard le
	# remarque (Perception passive 15 contre 10) et tire.
	var tree: Array[Vector2i] = [Vector2i(3, 2)]
	_fight(Vector2i(0, 7), Vector2i(0, 2), [Vector2i(4, 2)], tree)
	var goblin := _goblin()
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, goblin, goblin, Effect.Expiry.UNTIL_REMOVED, 10))
	_end_turns_until(_rogue)
	_rogue.held.assign([_weapon(_rogue, &"shortbow")])
	_run(ReadyAction.new(_rogue, AttackAction.ID, ReadyAction.APPEARS, _weapon(_rogue, &"shortbow")))
	_end_turns_until(goblin)
	_run(MoveAction.new(goblin, Vector2i(4, 4)))
	var window := _state.pending as ReadyWindow
	assert_object(window).is_not_null()
	assert_object(window.decider).is_same(_rogue)
	assert_that(goblin.cell).is_equal(Vector2i(4, 3))
	# 15 + 5 = 20 : touché ; 1d6 + 3 : 4 + 3. Pas d'Attaque sournoise (ni
	# avantage, ni allié au contact).
	var shot := _readied(AttackAction.new(_rogue, goblin, _weapon(_rogue, &"shortbow")))
	_run(TriggerReadiedAction.new(_rogue, shot), [15, 4])
	assert_int(goblin.hp).is_equal(33)
	assert_that(goblin.cell).is_equal(Vector2i(4, 4))


func test_an_enemy_revealed_by_its_attack_triggers_after_the_attack() -> void:
	# Le gobelin, caché derrière l'arbre (3, 2) avec une Discrétion de 20
	# (personne ne le remarque en passant), s'avance au contact du Guerrier,
	# toujours caché, puis l'attaque et se révèle : le Guerrier, qui attendait
	# qu'un ennemi apparaisse, réagit après l'attaque.
	var tree: Array[Vector2i] = [Vector2i(3, 2)]
	_fight(Vector2i(2, 2), Vector2i(0, 2), [Vector2i(4, 2)], tree)
	var goblin := _goblin()
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, goblin, goblin, Effect.Expiry.UNTIL_REMOVED, 20))
	_run(ReadyAction.new(_fighter, AttackAction.ID, ReadyAction.APPEARS, _weapon(_fighter, &"greatsword")))
	_end_turns_until(goblin)
	_run(MoveAction.new(goblin, Vector2i(3, 3)))
	assert_object(_state.pending).is_null()
	assert_bool(Stealth.is_hidden(_state, goblin)).is_true()
	# Caché : avantage, 2 et 2, raté.
	var events := _run(AttackAction.new(goblin, _fighter, goblin.melee_weapon()), [2, 2])
	var window := _state.pending as ReadyWindow
	assert_object(window).is_not_null()
	assert_object(window.enemy).is_same(goblin)
	assert_object(window.move).is_null()
	assert_int(_events_of(events, ReadyTriggerOccurredEvent).size()).is_equal(1)
	# 15 + 5 = 20 : touché ; 2d6 à 3 et 3, + 3 : 9 dégâts.
	var strike := _readied(AttackAction.new(_fighter, goblin, _weapon(_fighter, &"greatsword")))
	_run(TriggerReadiedAction.new(_fighter, strike), [15, 3, 3])
	assert_int(goblin.hp).is_equal(31)


func test_a_readied_move_then_the_enemy_moves_on() -> void:
	_fighter_readies(MoveAction.ID, ReadyAction.ADJACENT)
	var goblin := _goblin()
	_run(MoveAction.new(goblin, Vector2i(0, 0)))
	assert_object(_state.pending).is_instanceof(ReadyWindow)
	assert_that(goblin.cell).is_equal(Vector2i(3, 0))
	# Le Guerrier recule jusqu'à sa vitesse (6 cases) : il quitte l'allonge
	# du gobelin, qui peut faire une attaque d'opportunité.
	var away := MoveAction.readied_move(_fighter, Vector2i(2, 6))
	assert_str(away.validate(_state)).is_equal(Action.DECISION_PENDING)
	_run(TriggerReadiedAction.new(_fighter, away))
	var reaction := _state.pending as ReactionWindow
	assert_object(reaction).is_not_null()
	assert_object(reaction.decider).is_same(goblin)
	_run(DeclineReactionAction.new(goblin))
	# Le Guerrier arrive, puis le gobelin reprend son chemin.
	assert_that(_fighter.cell).is_equal(Vector2i(2, 6))
	assert_that(goblin.cell).is_equal(Vector2i(0, 0))
	assert_object(_state.pending).is_null()
	assert_int(_state.movement_left).is_equal(1)


## Le Guerrier se place sur le chemin du gobelin : le gobelin ne le
## traverse pas (SRD « Moving Around Other Creatures »), il recalcule un
## chemin vers la même case avec ce qu'il lui reste de déplacement.
func test_a_move_blocked_by_a_readied_move_takes_another_way() -> void:
	_fighter_readies(MoveAction.ID, ReadyAction.ADJACENT)
	var goblin := _goblin()
	_run(MoveAction.new(goblin, Vector2i(0, 0)))
	assert_that(goblin.cell).is_equal(Vector2i(3, 0))
	var events := _run(TriggerReadiedAction.new(_fighter, MoveAction.readied_move(_fighter, Vector2i(2, 0))))
	assert_that(_fighter.cell).is_equal(Vector2i(2, 0))
	assert_that(goblin.cell).is_equal(Vector2i(0, 0))
	for event in _events_of(events, CombatantMovedEvent):
		var moved := event as CombatantMovedEvent
		if moved.combatant == goblin:
			assert_bool(moved.path.has(Vector2i(2, 0))).override_failure_message(str(moved.path)).is_false()
	# Deux cases pour arriver en (3, 0), trois pour le détour.
	assert_int(_state.movement_left).is_equal(1)


## Sa case d'arrivée est prise : il s'arrête à la dernière case de son
## chemin où il peut finir, avant l'obstacle.
func test_a_move_whose_destination_was_taken_stops_before_it() -> void:
	_fighter_readies(MoveAction.ID, ReadyAction.ADJACENT)
	var goblin := _goblin()
	_run(MoveAction.new(goblin, Vector2i(0, 0)))
	_run(TriggerReadiedAction.new(_fighter, MoveAction.readied_move(_fighter, Vector2i(0, 0))))
	# Le Guerrier quitte l'allonge du gobelin, qui le laisse partir.
	_run(DeclineReactionAction.new(goblin))
	assert_that(_fighter.cell).is_equal(Vector2i(0, 0))
	assert_that(goblin.cell).is_equal(Vector2i(1, 0))
	assert_object(_state.pending).is_null()


func test_a_readied_move_is_limited_to_its_speed() -> void:
	_fighter_readies(MoveAction.ID, ReadyAction.ADJACENT)
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	var too_far := MoveAction.readied_move(_fighter, Vector2i(9, 7))
	assert_str(TriggerReadiedAction.new(_fighter, too_far).validate(_state)).is_equal(Action.NOT_ENOUGH_MOVEMENT)


func test_readied_disengage_moves_without_opportunity_attack() -> void:
	_fighter_readies(StandardAction.DISENGAGE, ReadyAction.ADJACENT)
	var goblin := _goblin()
	_run(MoveAction.new(goblin, Vector2i(3, 0)))
	_run(TriggerReadiedAction.new(_fighter, MoveAction.readied_move(_fighter, Vector2i(2, 6), true)))
	assert_object(_state.pending).is_null()
	assert_that(_fighter.cell).is_equal(Vector2i(2, 6))
	assert_bool(goblin.reaction_available).is_true()


func test_readied_dash_is_a_move_up_to_its_speed() -> void:
	_fighter_readies(StandardAction.DASH, ReadyAction.ADJACENT)
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	var move := MoveAction.readied_move(_fighter, Vector2i(2, 6))
	assert_str(TriggerReadiedAction.new(_fighter, move).validate(_state)).is_empty()
	var disengage := MoveAction.readied_move(_fighter, Vector2i(2, 6), true)
	assert_str(TriggerReadiedAction.new(_fighter, disengage).validate(_state)).is_equal(Action.NOT_READIED)


func test_readied_dodge_takes_the_reaction_not_the_action() -> void:
	_fighter_readies(StandardAction.DODGE, ReadyAction.ADJACENT)
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	_run(TriggerReadiedAction.new(_fighter, _readied(StandardAction.new(_fighter, StandardAction.DODGE))))
	assert_bool(Effects.has_effect(_state, _fighter, Effect.DODGING)).is_true()
	assert_bool(_state.action_used).is_false()


func test_readied_help_stabilizes_a_dying_ally() -> void:
	# Le Roublard mourant à côté du Guerrier ; un gobelin arrive au contact.
	_fight(Vector2i(2, 1), Vector2i(1, 1), [Vector2i(5, 0)])
	HitPoints.apply_damage(_state, _rogue, _rogue.hp, DamageType.Type.SLASHING)
	_run(ReadyAction.new(_fighter, HelpAction.ID, ReadyAction.ADJACENT, _weapon(_fighter, &"greatsword")))
	# Jet contre la mort du Roublard, au début de son tour : 12, une réussite.
	_run(EndTurnAction.new(_fighter), [12])
	_run(EndTurnAction.new(_rogue))
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	# Médecine + 3 (Skillful) : 7 + 3 = 10 contre DD 10.
	_run(TriggerReadiedAction.new(_fighter, _readied(HelpAction.new(_fighter, _rogue))), [7])
	assert_bool(_rogue.stable).is_true()


func test_readied_search_finds_a_hidden_enemy() -> void:
	# Un second gobelin caché derrière deux arbres ; le premier arrive au
	# contact du Guerrier, qui cherche.
	var trees: Array[Vector2i] = [Vector2i(10, 0), Vector2i(10, 1)]
	_fight(Vector2i(2, 1), Vector2i(0, 2), [Vector2i(5, 0), Vector2i(11, 0)], trees)
	var lurker := _goblins()[1]
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, lurker, lurker, Effect.Expiry.UNTIL_REMOVED, 12))
	_run(ReadyAction.new(_fighter, SearchAction.ID, ReadyAction.ADJACENT, _weapon(_fighter, &"greatsword")))
	_end_turns_until(_goblin())
	assert_bool(Stealth.is_hidden(_state, lurker)).is_true()
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	# Perception + 3 : 10 + 3 = 13 contre 12.
	_run(TriggerReadiedAction.new(_fighter, _readied(SearchAction.new(_fighter))), [10])
	assert_bool(Stealth.is_hidden(_state, lurker)).is_false()
	assert_bool(_state.action_used).is_false()


func test_a_readied_grapple() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.ADJACENT)
	Ready.readied_plan(_state, _fighter).unarmed_mode = UnarmedStrikeAction.GRAPPLE_ID
	var goblin := _goblin()
	_run(MoveAction.new(goblin, Vector2i(0, 0)))
	var grapple := _readied(UnarmedStrikeAction.new(_fighter, goblin, UnarmedStrikeAction.Mode.GRAPPLE))
	# Sauvegarde du gobelin : 3 + 2 = 5 contre DD 13 : agrippé, il s'arrête.
	_run(TriggerReadiedAction.new(_fighter, grapple), [3])
	assert_bool(Grappling.is_grappled(_state, goblin)).is_true()
	assert_that(goblin.cell).is_equal(Vector2i(3, 0))
	assert_int(_state.movement_left).is_equal(0)


# --- Ce qu'on peut préparer, et ce qui répond au déclencheur ------------------


func test_the_responses_offered_follow_the_situation() -> void:
	_fight(Vector2i(2, 1), Vector2i(0, 6), [Vector2i(5, 0)])
	# Ni agrippé, ni baguette, ni sort : ni Se libérer, ni Magie, ni Lancer un sort.
	var expected: Array[StringName] = ReadyAction.RESPONSES.duplicate()
	expected.erase(MagicAction.ID)
	expected.erase(CastSpellAction.ID)
	expected.erase(EscapeGrappleAction.ID)
	assert_array(ReadyAction.available_responses(_state, _fighter)).is_equal(expected)
	# Agrippé : Se libérer, en dernier comme dans RESPONSES.
	Effects.add_effect(_state, Effect.new(Effect.GRAPPLED, _fighter, _goblin(), Effect.Expiry.UNTIL_REMOVED, 13))
	assert_str(ReadyAction.available_responses(_state, _fighter).back()).is_equal(EscapeGrappleAction.ID)


func test_magic_is_offered_only_with_a_charged_wand() -> void:
	_fight(Vector2i(2, 1), Vector2i(0, 6), [Vector2i(5, 0)])
	var wand := Fixtures.wand_of_magic_missiles()
	Inventory.keep_found(_rogue, wand, 1)
	_rogue.quantities[wand.id] = 2
	assert_array(ReadyAction.available_responses(_state, _rogue)).contains([MagicAction.ID])
	_rogue.quantities[wand.id] = 0
	assert_array(ReadyAction.available_responses(_state, _rogue)).not_contains([MagicAction.ID])


func test_moves_are_the_three_responses_that_ask_for_a_cell() -> void:
	_fight(Vector2i(2, 1), Vector2i(0, 6), [Vector2i(5, 0)])
	var greatsword := _weapon(_fighter, &"greatsword")
	for id in ReadyAction.RESPONSES:
		var plan := ReadiedPlan.new(_fighter, id, ReadyAction.ADJACENT, greatsword)
		assert_bool(plan.is_move()).is_equal(ReadyAction.MOVES.has(id))
	# Se désengager préparé : un déplacement sans attaque d'opportunité.
	var careful := ReadiedPlan.new(_fighter, StandardAction.DISENGAGE, ReadyAction.ADJACENT, greatsword)
	var move := careful.move_to(Vector2i(2, 4))
	assert_bool(move.readied and move.disengage).is_true()
	assert_bool(careful.accepts(move, _goblin())).is_true()
	var dash := ReadiedPlan.new(_fighter, StandardAction.DASH, ReadyAction.ADJACENT, greatsword)
	assert_bool(dash.move_to(Vector2i(2, 4)).disengage).is_false()


func test_a_readied_attack_answers_with_one_attack_on_the_enemy() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	_run(MoveAction.new(_goblin(), Vector2i(0, 0)))
	var window := _state.pending as ReadyWindow
	var answers := window.answers(_state)
	assert_int(answers.size()).is_equal(1)
	var attack := (answers[0] as TriggerReadiedAction).response as AttackAction
	assert_object(attack.target).is_same(_goblin())
	assert_object(attack.weapon).is_same(_weapon(_fighter, &"greatsword"))
	assert_bool(attack.readied).is_true()


func test_a_readied_grapple_answers_with_a_grapple() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.ADJACENT)
	Ready.readied_plan(_state, _fighter).unarmed_mode = UnarmedStrikeAction.GRAPPLE_ID
	_run(MoveAction.new(_goblin(), Vector2i(0, 0)))
	var answers := (_state.pending as ReadyWindow).answers(_state)
	var grapple := (answers[0] as TriggerReadiedAction).response as UnarmedStrikeAction
	assert_int(grapple.mode).is_equal(UnarmedStrikeAction.Mode.GRAPPLE)
	assert_object(grapple.target).is_same(_goblin())


func test_readied_help_answers_with_each_creature_it_can_help() -> void:
	# Le Roublard mourant à côté du Guerrier : seul lui peut être aidé (le
	# gobelin au contact se distrait aussi, l'autre est trop loin).
	_fight(Vector2i(2, 1), Vector2i(1, 1), [Vector2i(5, 0)])
	HitPoints.apply_damage(_state, _rogue, _rogue.hp, DamageType.Type.SLASHING)
	_run(ReadyAction.new(_fighter, HelpAction.ID, ReadyAction.ADJACENT, _weapon(_fighter, &"greatsword")))
	_run(EndTurnAction.new(_fighter), [12])
	_run(EndTurnAction.new(_rogue))
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	var plan := Ready.readied_plan(_state, _fighter)
	assert_bool(plan.has_choices()).is_true()
	# Une réponse par autre créature, toutes jouées en réaction.
	assert_int(plan.responses(_state, _goblin()).size()).is_equal(_state.combatants.size() - 1)
	var helped: Array[Combatant] = []
	for answer in (_state.pending as ReadyWindow).answers(_state):
		helped.append(((answer as TriggerReadiedAction).response as HelpAction).target)
	assert_array(helped).contains_exactly_in_any_order([_rogue, _goblin()])


func test_a_readied_escape_that_cannot_be_played_has_no_answer() -> void:
	_fighter_readies(EscapeGrappleAction.ID, ReadyAction.ADJACENT)
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	# Personne ne l'agrippe : rien à jouer, la question n'a pas lieu d'être.
	assert_array((_state.pending as ReadyWindow).answers(_state)).is_empty()


func test_ai_never_readies_and_declines() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	_run(MoveAction.new(_goblin(), Vector2i(3, 0)))
	assert_object(EnemyAI.decide(_state)).is_instanceof(DeclineReadiedAction)


func test_ready_choices_are_recorded() -> void:
	_fighter_readies(AttackAction.ID, ReadyAction.IN_RANGE)
	var ready := ReadyAction.new(
		_fighter, AttackAction.ID, ReadyAction.APPEARS, WeaponDef.unarmed_strike(), UnarmedStrikeAction.SHOVE_ID
	)
	var decoded := CombatRecord.action_from_dict(_state, _fighter, _json(ready.to_dict())) as ReadyAction
	assert_str(str(decoded.response)).is_equal("attack")
	assert_str(str(decoded.trigger)).is_equal("appears")
	assert_object(decoded.weapon).is_same(WeaponDef.unarmed_strike())
	assert_str(str(decoded.unarmed_mode)).is_equal("shove")
	var reaction := TriggerReadiedAction.new(_fighter, MoveAction.readied_move(_fighter, Vector2i(2, 6), true))
	var decoded_reaction := (
		CombatRecord.action_from_dict(_state, _fighter, _json(reaction.to_dict())) as TriggerReadiedAction
	)
	var move := decoded_reaction.response as MoveAction
	assert_bool(move.readied).is_true()
	assert_bool(move.disengage).is_true()
	assert_that(move.destination).is_equal(Vector2i(2, 6))
	(
		assert_object(
			CombatRecord.action_from_dict(_state, _fighter, _json(DeclineReadiedAction.new(_fighter).to_dict()))
		)
		. is_instanceof(DeclineReadiedAction)
	)


func _json(entry: Dictionary) -> Dictionary:
	assert_dict(entry).is_not_empty()
	return JSON.parse_string(JSON.stringify(entry))
