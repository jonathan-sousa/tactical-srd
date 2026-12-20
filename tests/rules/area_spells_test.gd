## Sorts de zone (AreaSpells) : Mains brûlantes (cône de 15 ft, Dextérité,
## 3d6 de feu) et Vague tonnante (cube de 15 ft, Constitution, 2d8 de
## tonnerre, poussée de 10 ft). DD des sorts de l'Ensorceleur : 8 + 2 + 2 =
## 12. Une sauvegarde ratée, tous les dégâts ; réussie, la moitié. Les
## sauvegardes se jouent dans l'ordre d'initiative, la Chance du Halfelin
## peut s'intercaler ; les dégâts se lancent une fois pour tous.
extends "res://tests/helpers/rules_suite.gd"

const SORCERER_CELL := Vector2i(2, 3)
const EAST := Vector2i(1, 0)

var _sorcerer: Combatant


## Malevir en (2, 3), qui joue en premier (20 à l'initiative), puis
## `allies` (dés d'initiative `ally_rolls`), puis les gobelins de
## `goblin_cells` (dés `goblin_rolls`), tous à 40 PV.
func _fight(
	goblin_cells: Array[Vector2i],
	goblin_rolls: Array,
	allies: Array[CharacterDef] = [],
	ally_cells: Array[Vector2i] = [],
	ally_rolls: Array = [],
	blocked: Array[Vector2i] = [],
) -> void:
	# Malevir prépare Mains brûlantes ; Vague tonnante, ajoutée ici, est
	# l'autre forme de zone du jeu.
	var sorcerer := Fixtures.malevir_lvl1()
	sorcerer.spells.append(Fixtures.thunderwave())
	var party: Array[CharacterDef] = [sorcerer]
	party.append_array(allies)
	var starts: Array[Vector2i] = [SORCERER_CELL]
	starts.append_array(ally_cells)
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells, blocked)
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20] + ally_rolls + goblin_rolls))
	_sorcerer = _state.combatants[0]
	assert_object(_state.active()).is_same(_sorcerer)
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			combatant.definition.max_hp = 40
			combatant.hp = 40


func _goblins() -> Array[Combatant]:
	var found: Array[Combatant] = []
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			found.append(combatant)
	return found


func _spell(id: StringName) -> SpellDef:
	for known in CastSpellAction.spells_of(_sorcerer):
		if known.id == id:
			return known
	return null


func _cast(id: StringName, direction: Vector2i) -> CastSpellAction:
	var none: Array[Combatant] = []
	return CastSpellAction.new(_sorcerer, _spell(id), none, direction)


func _saves(events: Array[CombatEvent]) -> Array[SavingThrowRolledEvent]:
	var found: Array[SavingThrowRolledEvent] = []
	for event in _events_of(events, SavingThrowRolledEvent):
		found.append(event as SavingThrowRolledEvent)
	return found


## Fighter sans Inspiration héroïque, ni Savage Attacker.
func _fighter() -> CharacterDef:
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	return fighter


# --- DD et chances -----------------------------------------------------------


func test_the_sorcerers_spell_save_dc_is_twelve() -> void:
	_fight([Vector2i(3, 3)], [10])
	assert_int(AreaSpells.save_dc(_state, _sorcerer)).is_equal(12)


func test_the_chance_to_fail_counts_half_cover_against_dexterity() -> void:
	# Le second gobelin est derrière le premier : abri partiel, +2.
	_fight([Vector2i(3, 3), Vector2i(5, 3)], [10, 5])
	var spell := _spell(&"burning_hands")
	var front := _goblins()[0]
	var back := _goblins()[1]
	assert_int(AreaSpells.cover(_state, _sorcerer, spell, front)).is_equal(0)
	assert_int(AreaSpells.cover(_state, _sorcerer, spell, back)).is_equal(2)
	# Dextérité +2 contre DD 12 : rate sur 1 à 9 ; avec l'abri, sur 1 à 7.
	assert_float(AreaSpells.fail_chance(_state, _sorcerer, spell, front)).is_equal_approx(0.45, 0.0001)
	assert_float(AreaSpells.fail_chance(_state, _sorcerer, spell, back)).is_equal_approx(0.35, 0.0001)
	# 3d6 font 10,5 en moyenne, 5,25 sur une réussite.
	var expected := 0.45 * 10.5 + 0.55 * 5.25
	assert_float(AreaSpells.expected_damage(_state, _sorcerer, spell, front)).is_equal_approx(expected, 0.0001)
	# Vague tonnante (Constitution) ne connaît pas l'abri.
	assert_int(AreaSpells.cover(_state, _sorcerer, _spell(&"thunderwave"), back)).is_equal(0)


# --- Mains brûlantes ---------------------------------------------------------


func test_burning_hands_saves_in_initiative_order_then_rolls_damage_once() -> void:
	# Initiative : le gobelin du fond (19 + 2) avant celui de devant (5 + 2).
	_fight([Vector2i(3, 3), Vector2i(5, 3)], [5, 19])
	var front := _goblins()[0]
	var back := _goblins()[1]
	# Fond : 9 + 2 + 2 (abri) = 13, réussi ; devant : 5 + 2 = 7, raté.
	# Dégâts : 4 + 5 + 6 = 15, la moitié (7) pour le fond.
	var events := _run(_cast(&"burning_hands", EAST), [9, 5, 4, 5, 6])
	var cast := _events_of(events, AreaSpellCastEvent)[0] as AreaSpellCastEvent
	assert_array(cast.targets).contains_exactly([back, front])
	assert_int(cast.dc).is_equal(12)
	assert_int(cast.slots_left).is_equal(1)
	var saves := _saves(events)
	assert_object(saves[0].combatant).is_same(back)
	assert_bool(saves[0].success).is_true()
	assert_int(saves[0].cover).is_equal(2)
	assert_int(saves[0].total()).is_equal(13)
	assert_object(saves[1].combatant).is_same(front)
	assert_bool(saves[1].success).is_false()
	var rolled := _events_of(events, SpellDamageRolledEvent)[0] as SpellDamageRolledEvent
	assert_array(rolled.rolls).contains_exactly([4, 5, 6])
	assert_int(rolled.total).is_equal(15)
	assert_int(rolled.half()).is_equal(7)
	assert_int(back.hp).is_equal(33)
	assert_int(front.hp).is_equal(25)
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(1)


## Le premier pris dans le cône tombe, et les autres fuient (seuil de
## fuite de la rencontre) : un fuyard a quitté le combat, la suite du sort
## ne le touche plus.
func test_an_enemy_fleeing_in_the_middle_of_the_spell_takes_no_more_damage() -> void:
	_fight([Vector2i(3, 3), Vector2i(5, 3)], [19, 5])
	_state.encounter.flee_threshold = 1
	var front := _goblins()[0]
	var back := _goblins()[1]
	front.hp = 1
	# Devant : 5 + 2 = 7, raté ; fond : 9 + 2 + 2 = 13, réussi ; 15 dégâts.
	var events := _run(_cast(&"burning_hands", EAST), [5, 9, 4, 5, 6])
	assert_bool(_has_event(events, EnemiesFledEvent)).is_true()
	assert_bool(_state.combatants.has(back)).is_false()
	assert_int(back.hp).is_equal(40)
	for event in _events_of(events, DamageDealtEvent):
		assert_object((event as DamageDealtEvent).target).is_not_same(back)


func test_burning_hands_hits_allies_in_the_cone_too() -> void:
	var allies: Array[CharacterDef] = [_fighter()]
	var cells: Array[Vector2i] = [Vector2i(4, 3)]
	_fight([Vector2i(5, 2)], [5], allies, cells, [10])
	var fighter := _state.combatants[1]
	var hp := fighter.hp
	# Guerrier (11) : 15 + 1 = 16, réussi ; gobelin : 3 + 2 = 5, raté.
	var events := _run(_cast(&"burning_hands", EAST), [15, 3, 2, 2, 2])
	assert_int(_saves(events).size()).is_equal(2)
	assert_int(fighter.hp).is_equal(hp - 3)
	assert_int(_goblins()[0].hp).is_equal(34)


func test_an_obstacle_shelters_the_cells_behind_it() -> void:
	var blocked: Array[Vector2i] = [Vector2i(4, 3)]
	_fight([Vector2i(5, 3), Vector2i(5, 2)], [5, 10], [], [], [], blocked)
	var spell := _spell(&"burning_hands")
	var cells := AreaSpells.cells(_state, _sorcerer, spell, EAST)
	assert_array(cells).contains_exactly_in_any_order([Vector2i(3, 3), Vector2i(5, 2), Vector2i(5, 4)])
	assert_array(AreaSpells.targets(_state, _sorcerer, spell, EAST)).contains_exactly([_goblins()[1]])


func test_an_unconscious_creature_fails_its_dexterity_save_without_a_die() -> void:
	var allies: Array[CharacterDef] = [_fighter()]
	var cells: Array[Vector2i] = [Vector2i(3, 3)]
	_fight([Vector2i(9, 7)], [5], allies, cells, [10])
	var fighter := _state.combatants[1]
	fighter.hp = 0
	var events := _run(_cast(&"burning_hands", EAST), [1, 1, 1])
	assert_bool(_saves(events)[0].auto_failed).is_true()


func test_an_empty_area_rolls_no_damage_but_spends_the_slot() -> void:
	_fight([Vector2i(9, 7)], [5])
	var events := _run(_cast(&"burning_hands", EAST), [])
	assert_bool(_has_event(events, AreaSpellCastEvent)).is_true()
	assert_bool(_has_event(events, SpellDamageRolledEvent)).is_false()
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(1)


# --- Décisions au milieu de la série ----------------------------------------


func test_the_halfling_luck_pauses_the_series_then_it_resumes() -> void:
	var rogue := Fixtures.rogue_lvl1()
	Fixtures.remove_feature(rogue, Feature.ALERT)
	var allies: Array[CharacterDef] = [rogue]
	var cells: Array[Vector2i] = [Vector2i(4, 3)]
	# Ordre : gobelin (18 + 2), Roublard (10 + 3), gobelin (1 + 2).
	_fight([Vector2i(3, 3), Vector2i(5, 3)], [18, 1], allies, cells, [10])
	var halfling := _state.combatants[1]
	var events := _cast(&"burning_hands", EAST).execute(_state, _dice([15, 1]))
	# Le premier gobelin a fait son jet ; le Roublard a fait 1 : on attend.
	assert_int(_saves(events).size()).is_equal(1)
	assert_object(_state.pending).is_instanceof(LuckWindow)
	assert_object(_state.pending.decider).is_same(halfling)
	# Relance : 12 + 3 + 2 (abri du premier gobelin) = 17 ; dernier gobelin
	# 2 + 2 + 2 = 6 ; dégâts 3 + 3 + 3.
	var answered := UseLuckAction.new(halfling).execute(_state, _dice([12, 2, 3, 3, 3]))
	var saves := _saves(answered)
	assert_int(saves.size()).is_equal(2)
	assert_object(saves[0].combatant).is_same(halfling)
	assert_bool(saves[0].lucky).is_true()
	assert_bool(saves[0].success).is_true()
	assert_object(saves[1].combatant).is_same(_goblins()[1])
	assert_bool(_has_event(answered, SpellDamageRolledEvent)).is_true()
	assert_int(_goblins()[0].hp).is_equal(36)
	assert_int(_goblins()[1].hp).is_equal(31)


func test_a_concentration_save_takes_its_turn_in_the_damage_order() -> void:
	var allies: Array[CharacterDef] = [_fighter()]
	var cells: Array[Vector2i] = [Vector2i(3, 3)]
	_fight([Vector2i(4, 3)], [5], allies, cells, [10])
	var fighter := _state.combatants[1]
	_state.effects.append(Effect.new(Effect.CONCENTRATING, fighter, fighter, Effect.Expiry.UNTIL_REMOVED))
	# Sauvegardes : Guerrier 20, gobelin 20 ; dégâts 1 + 1 + 1, moitié 1 ;
	# Concentration du Guerrier : 2 + 2 = 4 contre DD 10, perdue.
	var events := _run(_cast(&"burning_hands", EAST), [20, 20, 1, 1, 1, 2])
	assert_bool(_has_event(events, ConcentrationLostEvent)).is_true()
	assert_int(_goblins()[0].hp).is_equal(39)


# --- Vague tonnante ----------------------------------------------------------


func test_thunderwave_pushes_the_farthest_first() -> void:
	# Cube vers l'est : colonnes 3 à 5, lignes 2 à 4.
	_fight([Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 4)], [15, 10, 5])
	var near := _goblins()[0]
	var far := _goblins()[1]
	var saved := _goblins()[2]
	# Constitution +0 : 2 et 3 ratent, 18 réussit ; dégâts 5 + 3 = 8.
	var events := _run(_cast(&"thunderwave", EAST), [2, 3, 18, 5, 3])
	assert_int(near.hp).is_equal(32)
	assert_int(saved.hp).is_equal(36)
	var moves := _events_of(events, CombatantMovedEvent)
	assert_int(moves.size()).is_equal(2)
	assert_object((moves[0] as CombatantMovedEvent).combatant).is_same(far)
	assert_bool((moves[0] as CombatantMovedEvent).pushed).is_true()
	assert_object(far.cell).is_equal(Vector2i(6, 3))
	assert_object(near.cell).is_equal(Vector2i(5, 3))
	assert_object(saved.cell).is_equal(Vector2i(5, 4))


func test_thunderwave_pushes_diagonally_and_stops_at_an_obstacle() -> void:
	var blocked: Array[Vector2i] = [Vector2i(5, 3)]
	_fight([Vector2i(3, 4), Vector2i(4, 3)], [15, 10], [], [], [], blocked)
	var diagonal := _goblins()[0]
	var walled := _goblins()[1]
	_run(_cast(&"thunderwave", EAST), [1, 1, 1, 1])
	assert_object(diagonal.cell).is_equal(Vector2i(5, 6))
	assert_object(walled.cell).is_equal(Vector2i(4, 3))


func test_a_push_path_stops_before_the_edge_of_the_board() -> void:
	_fight([Vector2i(1, 3)], [15])
	_sorcerer.cell = Vector2i(2, 3)
	var path := AreaSpells.push_path(_state, _sorcerer, _goblins()[0], 2)
	assert_array(path).contains_exactly([Vector2i(0, 3)])


# --- Action, enregistrement, Préparer ----------------------------------------


func test_an_area_spell_needs_a_direction_and_no_target() -> void:
	_fight([Vector2i(3, 3)], [10])
	var spell := _spell(&"burning_hands")
	var none: Array[Combatant] = []
	assert_str(CastSpellAction.new(_sorcerer, spell, none).validate(_state)).is_equal(Action.INVALID_CHOICE)
	var targets: Array[Combatant] = [_goblins()[0]]
	assert_str(CastSpellAction.new(_sorcerer, spell, targets, EAST).validate(_state)).is_equal(Action.INVALID_CHOICE)
	assert_str(CastSpellAction.new(_sorcerer, spell, none, Vector2i(2, 0)).validate(_state)).is_equal(
		Action.INVALID_CHOICE
	)
	assert_int(CastSpellAction.targets_for(spell)).is_equal(0)


func test_an_area_spell_records_its_direction() -> void:
	_fight([Vector2i(3, 3)], [10])
	var entry := _cast(&"thunderwave", Vector2i(-1, 1)).to_dict()
	assert_array(entry["direction"]).contains_exactly([-1, 1])
	var read := CombatRecord.action_from_dict(_state, _sorcerer, entry) as CastSpellAction
	assert_object(read.spell).is_same(_spell(&"thunderwave"))
	assert_object(read.direction).is_equal(Vector2i(-1, 1))


func test_an_area_spell_cannot_be_readied() -> void:
	_fight([Vector2i(3, 3)], [10])
	var ids: Array[StringName] = []
	for spell in ReadyAction.ready_spells(_state, _sorcerer):
		ids.append(spell.id)
	assert_array(ids).not_contains([&"burning_hands", &"thunderwave"])
	assert_array(ids).contains([&"magic_missile"])
