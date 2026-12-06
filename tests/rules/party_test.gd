## Combat à plusieurs personnages joueurs : création du groupe, déplacement
## à travers les alliés (SRD « Moving Around Other Creatures »), fin du
## combat quand un camp n'a plus personne en lice.
extends "res://tests/helpers/rules_suite.gd"

## Initiative : 20 pour le premier personnage, 1 pour les autres ; le
## premier personnage commence toujours.
const FIRST_PC_STARTS: Array[int] = [20, 1, 1, 1, 1]

## Personnage enregistré (PartyMember.from_dict) : un seul champ faux à la
## fois, sur une fiche de Roublard valide.
const BAD_MEMBER_FIELDS: Array[Dictionary] = [
	{"hit_dice": 1.5},
	{"hit_dice": -2},
	{"hit_dice": "1"},
	{"lethal": 1},
	{"ammunition": []},
	{"ammunition": {"shortbow": -1}},
	{"ammunition": {"shortbow": "20"}},
	{"ammunition": {1: 20}},
	{"resources": []},
	{"resources": {"second_wind": -1}},
	{"resources": {"second_wind": 1.5}},
	{"resources": {"second_wind": "1"}},
	{"resources": {"second_wind": null}},
	{"resources": {1: 1}},
	{"extra_items": "dagger"},
	{"item_charges": []},
	{"item_charges": {"no_such_item": 3}},
	{"item_charges": {"wand_of_magic_missiles": -1}},
	{"item_charges": {"wand_of_magic_missiles": 2.5}},
]


## Un deuxième Guerrier, pour former un groupe sans nouvelle classe.
static func _second_fighter() -> CharacterDef:
	var definition := Fixtures.bare_fighter()
	definition.id = &"fighter_b"
	definition.display_name = "Guerrière"
	return definition


func _party_state(
	starts: Array[Vector2i], enemy_cells: Array[Vector2i], blocked: Array[Vector2i] = [], grid := Vector2i(7, 1)
) -> CombatState:
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), _second_fighter()]
	var state := CombatState.create_party(Fixtures.party_encounter(grid, starts, enemy_cells, blocked), party)
	var dice := FixedDice.new(FIRST_PC_STARTS.slice(0, state.combatants.size()))
	state.start(dice)
	return state


static func _moves(events: Array[CombatEvent]) -> Array[CombatantMovedEvent]:
	var moves: Array[CombatantMovedEvent] = []
	for event: CombatEvent in events:
		if event is CombatantMovedEvent:
			moves.append(event as CombatantMovedEvent)
	return moves


# --- Création du groupe ------------------------------------------------------


func test_party_members_start_on_their_cells_in_order() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(6, 0)])
	var party := state.party()
	assert_int(party.size()).is_equal(2)
	assert_str(party[0].definition.id).is_equal("fighter_lvl1")
	assert_str(party[1].definition.id).is_equal("fighter_b")
	assert_that(party[0].cell).is_equal(Vector2i(0, 0))
	assert_that(party[1].cell).is_equal(Vector2i(1, 0))
	for member in party:
		assert_int(member.side).is_equal(Combatant.Side.PLAYER)
	assert_int(state.combatants[2].side).is_equal(Combatant.Side.ENEMY)


# --- Se déplacer à travers un allié ------------------------------------------


func test_can_move_through_an_ally() -> void:
	# Couloir d'une case de large : la Guerrière barre le passage.
	var state := _party_state([Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(6, 0)])
	var fighter := state.party()[0]
	_run_on(state, MoveAction.new(fighter, Vector2i(2, 0)))
	assert_that(fighter.cell).is_equal(Vector2i(2, 0))
	assert_int(state.movement_left).is_equal(4)


func test_cannot_end_a_move_on_an_ally() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(6, 0)])
	var fighter := state.party()[0]
	assert_str(MoveAction.new(fighter, Vector2i(1, 0)).validate(state)).is_equal(Action.CELL_UNREACHABLE)
	var reachable := Movement.reachable_cells(state)
	assert_bool(reachable.has(Vector2i(1, 0))).is_false()
	assert_int(reachable.get(Vector2i(2, 0), -1)).is_equal(2)


func test_cannot_move_through_an_enemy() -> void:
	# Le gobelin, derrière les deux personnages, ne peut pas passer.
	var state := _party_state([Vector2i(1, 0), Vector2i(2, 0)], [Vector2i(6, 0)])
	var goblin := state.combatants[2]
	goblin.cell = Vector2i(3, 0)
	assert_array(Movement.find_path(state, goblin, Vector2i(0, 0))).is_empty()


func test_enemies_move_through_each_other() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(5, 0), Vector2i(6, 0)])
	var back_goblin := state.combatants[3]
	assert_array(Movement.find_path(state, back_goblin, Vector2i(4, 0))).contains_exactly(
		[Vector2i(5, 0), Vector2i(4, 0)]
	)


func test_bumping_a_hidden_enemy_from_an_ally_cell_stops_there() -> void:
	# Le Guerrier traverse la Guerrière et heurte le gobelin caché juste
	# derrière : il s'arrête dans la case de son alliée (SRD : « If you
	# somehow end a turn in a space with another creature… »).
	var state := _party_state([Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(2, 0)])
	var fighter := state.party()[0]
	var goblin := state.combatants[2]
	Effects.add_effect(state, Effect.new(Effect.HIDDEN, goblin, goblin, Effect.Expiry.UNTIL_REMOVED, 20))
	var events := _run_on(state, MoveAction.new(fighter, Vector2i(3, 0)))
	assert_that(fighter.cell).is_equal(Vector2i(1, 0))
	assert_int(state.movement_left).is_equal(5)
	assert_object(events.back()).is_instanceof(CombatantRevealedEvent)
	assert_str((events.back() as CombatantRevealedEvent).reason).is_equal(CombatantRevealedEvent.BUMPED)
	assert_array(Movement.sharing_cell(state, fighter)).contains_exactly([state.party()[1]])


func test_ending_a_turn_in_an_ally_space_knocks_prone() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(2, 0)])
	var fighter := state.party()[0]
	var goblin := state.combatants[2]
	Effects.add_effect(state, Effect.new(Effect.HIDDEN, goblin, goblin, Effect.Expiry.UNTIL_REMOVED, 20))
	_run_on(state, MoveAction.new(fighter, Vector2i(3, 0)))
	# Même taille que la Guerrière : à la fin de son tour, il est à terre.
	var events := _run_on(state, EndTurnAction.new(fighter))
	assert_bool(Effects.has_effect(state, fighter, Effect.PRONE)).is_true()
	var applied := false
	for event: CombatEvent in events:
		if event is EffectAppliedEvent and (event as EffectAppliedEvent).effect_id == Effect.PRONE:
			applied = true
	assert_bool(applied).is_true()


func test_leaving_the_shared_space_before_the_end_of_turn_avoids_falling() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(2, 0)], [], Vector2i(7, 2))
	var fighter := state.party()[0]
	var goblin := state.combatants[2]
	Effects.add_effect(state, Effect.new(Effect.HIDDEN, goblin, goblin, Effect.Expiry.UNTIL_REMOVED, 20))
	_run_on(state, MoveAction.new(fighter, Vector2i(3, 0)))
	# Il ressort par la case libre du dessous.
	_run_on(state, MoveAction.new(fighter, Vector2i(1, 1)))
	_run_on(state, EndTurnAction.new(fighter))
	assert_bool(Effects.has_effect(state, fighter, Effect.PRONE)).is_false()


func test_downed_on_an_ally_cell_stays_there() -> void:
	# Seul chemin vers (1, 2) : par la case de la Guerrière, en (1, 1), dans
	# l'allonge du gobelin. En la quittant, le Guerrier subit une attaque
	# d'opportunité qui le met à terre : il reste dans la case de son alliée.
	var blocked: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var state := _party_state([Vector2i(0, 1), Vector2i(1, 1)], [Vector2i(2, 0)], blocked, Vector2i(4, 3))
	var fighter := state.party()[0]
	var goblin := state.combatants[2]
	fighter.hp = 1
	_run_on(state, MoveAction.new(fighter, Vector2i(1, 2)))
	assert_that(fighter.cell).is_equal(Vector2i(1, 1))
	assert_object(state.pending).is_instanceof(ReactionWindow)
	# Attaque d'opportunité : 15 + 4 touche, 3 + 2 = 5 dégâts.
	_run_on(state, OpportunityAttackAction.new(goblin), [15, 3])
	assert_bool(fighter.is_dying()).is_true()
	assert_that(fighter.cell).is_equal(Vector2i(1, 1))


# --- Fin du combat -----------------------------------------------------------


func test_fight_goes_on_while_one_party_member_stands() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(2, 0)], [Vector2i(6, 0)])
	var second := state.party()[1]
	second.hp = 0
	second.stable = true
	assert_array(state.check_end()).is_empty()
	assert_bool(state.over).is_false()


func test_a_dead_companion_ends_the_adventure() -> void:
	# Décision de MJ : la mort d'un compagnon met fin à l'aventure.
	var state := _party_state([Vector2i(0, 0), Vector2i(2, 0)], [Vector2i(6, 0)])
	var second := state.party()[1]
	second.hp = 0
	second.dead = true
	state.check_end()
	assert_bool(state.over).is_true()
	assert_int(state.winner).is_equal(Combatant.Side.ENEMY)


func test_defeat_when_every_party_member_is_stable() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(2, 0)], [Vector2i(6, 0)])
	var party := state.party()
	for member in party:
		member.hp = 0
		member.stable = true
	var events := state.check_end()
	assert_bool(state.over).is_true()
	assert_int(state.winner).is_equal(Combatant.Side.ENEMY)
	assert_object(events.back()).is_instanceof(CombatEndedEvent)


func test_no_enemy_left_but_a_dying_companion_keeps_the_fight_going() -> void:
	# La Guerrière est mourante. Le Guerrier abat le dernier gobelin : le
	# combat continue, le temps de la stabiliser.
	var state := _party_state([Vector2i(0, 0), Vector2i(2, 0)], [Vector2i(1, 0)])
	var party := state.party()
	var goblin := state.combatants[2]
	party[1].hp = 0
	party[1].death_save_failures = 1
	Effects.add_effect(state, Effect.new(Effect.PRONE, party[1], party[1], Effect.Expiry.UNTIL_REMOVED))
	goblin.hp = 1
	# 15 + 5 touche ; 1 + 1 + 3 = 5 dégâts.
	var events := _run_on(state, AttackAction.new(party[0], goblin, party[0].definition.weapons[0]), [15, 1, 1])
	assert_bool(state.over).is_false()
	assert_bool(state.aftermath).is_true()
	var started := false
	for event: CombatEvent in events:
		if event is AftermathStartedEvent:
			started = true
			assert_array((event as AftermathStartedEvent).dying).contains_exactly([party[1]])
	assert_bool(started).is_true()
	assert_int(party[1].hp).is_equal(0)
	# Tant qu'elle est mourante, la fin du combat n'est pas rejouée.
	assert_array(state.check_end()).is_empty()
	assert_bool(state.over).is_false()


func test_stabilizing_the_last_dying_ends_in_victory_and_waking_later() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(1, 0)], [Vector2i(6, 0)])
	var party := state.party()
	var goblin := state.combatants[2]
	goblin.hp = 0
	goblin.dead = true
	party[1].hp = 0
	Effects.add_effect(state, Effect.new(Effect.PRONE, party[1], party[1], Effect.Expiry.UNTIL_REMOVED))
	state.check_end()
	assert_bool(state.aftermath).is_true()
	# Aider : Médecine 15 + 1, réussi ; puis 1d4 heures : 3.
	var events := _run_on(state, HelpAction.new(party[0], party[1]), [15, 3])
	assert_bool(state.over).is_true()
	assert_int(state.winner).is_equal(Combatant.Side.PLAYER)
	assert_int(party[1].hp).is_equal(1)
	var woke: CombatantRecoveredEvent = null
	for event: CombatEvent in events:
		if event is CombatantRecoveredEvent:
			woke = event
	assert_object(woke).is_not_null()
	assert_int(woke.hours).is_equal(3)


func test_victory_wakes_a_stable_party_member_after_hours() -> void:
	var state := _party_state([Vector2i(0, 0), Vector2i(2, 0)], [Vector2i(6, 0)])
	var party := state.party()
	party[1].hp = 0
	party[1].stable = true
	state.combatants[2].hp = 0
	state.combatants[2].dead = true
	state.current_dice = FixedDice.new([2])
	state.check_end()
	assert_int(state.winner).is_equal(Combatant.Side.PLAYER)
	assert_int(party[1].hp).is_equal(1)
	assert_bool(party[1].stable).is_false()


# --- Personnage enregistré ----------------------------------------------------


func test_a_saved_member_with_one_bad_field_is_rejected() -> void:
	var good := PartyMember.fresh(Fixtures.rogue_lvl1()).to_dict()
	good["item_charges"] = {"wand_of_magic_missiles": 0}
	assert_object(PartyMember.from_dict(good)).is_not_null()
	for bad: Dictionary in BAD_MEMBER_FIELDS:
		var member := good.duplicate(true)
		member.merge(bad, true)
		var message := "Accepté : %s" % [bad]
		assert_object(PartyMember.from_dict(member)).override_failure_message(message).is_null()
	var without_resources := good.duplicate(true)
	without_resources.erase("resources")
	assert_object(PartyMember.from_dict(without_resources)).is_null()


## Un fichier modifié à la main ne donne pas plus que ce que le jeu permet :
## les charges d'un objet magique bornées aux siennes, pas de charges pour un
## objet qui n'en a pas, un seul exemplaire d'un objet qui ne se lance pas,
## et un nombre raisonnable d'armes de jet trouvées.
func test_a_saved_member_keeps_no_more_items_and_charges_than_possible() -> void:
	var raw := PartyMember.fresh(Fixtures.fighter_lvl1()).to_dict()
	raw["extra_items"] = {"wand_of_magic_missiles": 3, "dagger": 500}
	raw["item_charges"] = {"wand_of_magic_missiles": 9999, "javelin": 999}
	var member := PartyMember.from_dict(raw)
	assert_object(member).is_not_null()
	member.clamp_to(Fixtures.fighter_lvl1())
	assert_dict(member.item_charges).is_equal({&"wand_of_magic_missiles": 7})
	assert_int(member.extra_items[&"wand_of_magic_missiles"]).is_equal(1)
	assert_int(member.extra_items[&"dagger"]).is_equal(PartyMember.MAX_FOUND_ITEMS)


## Des munitions notées pour une arme qui n'en a pas (une dague trouvée) ne
## font pas planter la reprise.
func test_ammunition_for_a_weapon_without_any_is_ignored() -> void:
	var member := PartyMember.fresh(Fixtures.fighter_lvl1())
	member.extra_items[&"dagger"] = 3
	member.ammunition[&"dagger"] = 1
	var fighter := Combatant.new(Fixtures.fighter_lvl1(), Combatant.Side.PLAYER)
	await assert_error(func() -> void: member.apply_to(fighter)).is_success()
	assert_int(fighter.quantity_of(&"dagger")).is_equal(3)


func test_a_member_is_written_with_its_resources_by_feature() -> void:
	var member := PartyMember.fresh(Fixtures.fighter_lvl1())
	member.resources[Feature.SECOND_WIND] = 1
	member.extra_items[&"dagger"] = 1
	var written: Dictionary = JSON.parse_string(JSON.stringify(member.to_dict()))
	assert_dict(written["resources"]).is_equal({"second_wind": 1.0, "heroic_inspiration": 1.0})
	assert_dict(written["extra_items"]).is_equal({"dagger": 1.0})
	for legacy: String in ["second_wind_uses", "heroic_inspiration", "extra_weapons"]:
		assert_bool(written.has(legacy)).override_failure_message(legacy).is_false()
	var read := PartyMember.from_dict(written)
	assert_dict(read.resources).is_equal({Feature.SECOND_WIND: 1, Feature.HEROIC_INSPIRATION: 1})
	assert_dict(read.extra_items).is_equal({&"dagger": 1})


## Personnage d'avant la sauvegarde v6 et l'enregistrement v7 : ses
## capacités sous leurs anciennes clés, ses objets sous `extra_items`.
func test_a_legacy_member_is_upgraded_to_resources_and_extra_items() -> void:
	var legacy := {
		"def_id": "rogue_lvl1",
		"hp_current": 10.0,
		"second_wind_uses": 2.0,
		"heroic_inspiration": true,
		"extra_weapons": {"wand_of_magic_missiles": 1.0},
	}
	var upgraded: Dictionary = PartyMember.upgrade_legacy(legacy)
	assert_dict(upgraded["resources"]).is_equal({"second_wind": 2.0, "heroic_inspiration": 1})
	assert_dict(upgraded["extra_items"]).is_equal({"wand_of_magic_missiles": 1.0})
	for legacy_key: String in ["second_wind_uses", "heroic_inspiration", "extra_weapons"]:
		assert_bool(upgraded.has(legacy_key)).override_failure_message(legacy_key).is_false()
	# Fonction pure : l'original n'est pas touché.
	assert_bool(legacy.has("resources")).is_false()
	assert_object(PartyMember.from_dict(upgraded)).is_not_null()
	# L'Inspiration héroïque dépensée vaut 0.
	legacy["heroic_inspiration"] = false
	assert_int(PartyMember.upgrade_legacy(legacy)["resources"]["heroic_inspiration"]).is_equal(0)


func test_an_upgraded_member_with_a_missing_or_bad_value_is_still_rejected() -> void:
	var good := {"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": true}
	var bad_values: Array[Dictionary] = [
		{"second_wind_uses": -1},
		{"second_wind_uses": 1.5},
		{"second_wind_uses": "2"},
		{"heroic_inspiration": "oui"},
		{"extra_weapons": "dagger"},
	]
	for bad in bad_values:
		var legacy := good.duplicate()
		legacy.merge(bad, true)
		var message := "Accepté : %s" % [bad]
		var read := PartyMember.from_dict(PartyMember.upgrade_legacy(legacy))
		assert_object(read).override_failure_message(message).is_null()
	for missing: String in ["second_wind_uses", "heroic_inspiration"]:
		var legacy := good.duplicate()
		legacy.erase(missing)
		var read := PartyMember.from_dict(PartyMember.upgrade_legacy(legacy))
		assert_object(read).override_failure_message("Accepté sans %s" % missing).is_null()


func test_a_member_already_upgraded_or_not_a_dictionary_passes_unchanged() -> void:
	var current := PartyMember.fresh(Fixtures.rogue_lvl1()).to_dict()
	assert_dict(PartyMember.upgrade_legacy(current)).is_equal(current)
	assert_str(PartyMember.upgrade_legacy("voleur")).is_equal("voleur")


func test_a_member_receives_a_found_item_once_with_all_its_charges() -> void:
	var member := PartyMember.fresh(Fixtures.rogue_lvl1())
	var wand := Fixtures.wand_of_magic_missiles()
	member.receive(wand)
	member.item_charges[wand.id] = 2
	member.receive(wand)
	member.receive(Fixtures.dagger())
	assert_dict(member.extra_items).is_equal({wand.id: 1, &"dagger": 1})
	assert_dict(member.item_charges).is_equal({wand.id: 2})
