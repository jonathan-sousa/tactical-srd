## Invariants vérifiés après chaque action, sur des centaines de combats
## automatiques (une graine par combat). Ce que le moteur ne doit jamais
## faire, quels que soient les dés.
extends GdUnitTestSuite

## Sauvegarde de référence à l'étape de la bande : le Guerrier et le
## Roublard, qui porte la baguette (voir tests/fixtures/saves/README.md).
const SAVE_AT_THE_BAND := "res://tests/fixtures/saves/save-v6-1.8.0.json"
## Combats par rencontre : une graine chacun.
const SEED_COUNT := 120
## Garde-fou contre un combat qui ne finirait jamais.
const MAX_ACTIONS := 2000


## L'embuscade : le Guerrier seul contre deux gobelins.
func test_rules_hold_in_the_ambush() -> void:
	var registry := DataRegistry.load_from()
	var fighter: Array[CharacterDef] = [registry.character(&"fighter_lvl1")]
	_assert_rules_hold(registry.encounter(&"goblin_ambush"), fighter, [])


## La bande : le groupe entier, la baguette, Préparer, Aider, Influencer...
func test_rules_hold_in_the_band_fight() -> void:
	var registry := DataRegistry.load_from()
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_AT_THE_BAND))
	var members := PartyMember.from_dict_list(save["party"])
	var definitions: Array[CharacterDef] = []
	for member in members:
		definitions.append(registry.character(member.id))
	_assert_rules_hold(registry.encounter(&"goblin_band"), definitions, members)


## Joue SEED_COUNT combats, les deux camps conduits par l'IA, et vérifie
## l'état après chaque action. Le coût d'une action se lit avant de la jouer
## (celui d'Interagir dépend de l'interaction gratuite encore libre).
func _assert_rules_hold(encounter: EncounterDef, definitions: Array[CharacterDef], members: Array[PartyMember]) -> void:
	var problems: Array[String] = []
	for seed_value in range(1, SEED_COUNT + 1):
		var state := CombatState.create_party(encounter, definitions, members)
		var dice := Dice.seeded(seed_value)
		state.start(dice)
		var tracker := _Tracker.new()
		var played := 0
		while not state.over and played < MAX_ACTIONS:
			var action := EnemyAI.decide(state) if state.pending != null else EnemyAI.next_action(state, state.active())
			var reason := action.validate(state)
			if not reason.is_empty():
				problems.append(
					(
						"graine %d : %s refusée (%s)"
						% [seed_value, (action.get_script() as Script).get_global_name(), reason]
					)
				)
				break
			tracker.record(state, action)
			action.execute(state, dice)
			played += 1
			_check_state(state, "graine %d, action %d" % [seed_value, played], problems)
		problems.append_array(
			tracker.problems.map(func(text: String) -> String: return "graine %d : %s" % [seed_value, text])
		)
		if not state.over:
			problems.append("graine %d : combat non terminé" % seed_value)
		state.release()
		if problems.size() > 20:
			break
	assert_array(problems).override_failure_message("\n".join(problems.slice(0, 20))).is_empty()


func _check_state(state: CombatState, where: String, problems: Array[String]) -> void:
	for combatant in state.combatants:
		var name := combatant.definition.display_name
		if combatant.hp < 0 or combatant.hp > combatant.definition.max_hp:
			problems.append("%s : %s a %d PV" % [where, name, combatant.hp])
		if combatant.dead and combatant.hp != 0:
			problems.append("%s : %s mort avec %d PV" % [where, name, combatant.hp])
		# Trois échecs : il est mort ; trois réussites : stabilisé (compteurs remis à zéro).
		if not combatant.dead and (combatant.death_save_successes > 2 or combatant.death_save_failures > 2):
			problems.append(
				(
					"%s : %s a %d réussites et %d échecs"
					% [where, name, combatant.death_save_successes, combatant.death_save_failures]
				)
			)
		if combatant.hp > 0 and (combatant.death_save_successes > 0 or combatant.death_save_failures > 0):
			problems.append("%s : %s debout avec des jets contre la mort en cours" % [where, name])
		for weapon_id: StringName in combatant.quantities:
			if combatant.quantities[weapon_id] < 0:
				problems.append("%s : %s a %d %s" % [where, name, combatant.quantities[weapon_id], weapon_id])
		if combatant.resources.values().any(func(left: int) -> bool: return left < 0):
			problems.append("%s : %s, utilisations de capacité négatives" % [where, name])
		if Stealth.is_hidden(state, combatant) and Stealth.hide_dc(state, combatant) < Stealth.HIDE_DC:
			problems.append("%s : %s caché avec un DD de %d" % [where, name, Stealth.hide_dc(state, combatant)])
		if combatant.is_down() and Stealth.is_hidden(state, combatant):
			problems.append("%s : %s à terre mais caché" % [where, name])
	if not state.over:
		if state.active().dead:
			problems.append("%s : c'est le tour d'un mort" % where)
		if state.movement_left < 0:
			problems.append("%s : déplacement restant négatif" % where)
	for effect in state.effects:
		if effect.target.dead:
			problems.append("%s : effet %s sur un mort" % [where, effect.id])


## Budget d'actions : une action et une action bonus par tour, une réaction
## entre deux tours du même combattant.
class _Tracker:
	extends RefCounted

	var problems: Array[String] = []
	var _turn := -1
	var _actions := 0
	var _bonus_actions := 0
	var _reactions: Dictionary[Combatant, int] = {}

	## À appeler avant de jouer l'action : son coût dépend de l'état.
	func record(state: CombatState, action: Action) -> void:
		if state.turn_count != _turn:
			# Début d'un tour : son combattant retrouve sa réaction.
			_turn = state.turn_count
			_actions = 0
			_bonus_actions = 0
			_reactions[state.active()] = 0
		match action.cost(state):
			Action.Cost.REACTION:
				var reactor := action.actor
				_reactions[reactor] = _reactions.get(reactor, 0) + 1
				if _reactions[reactor] > 1:
					problems.append("%s a réagi deux fois avant son tour" % reactor.definition.display_name)
			Action.Cost.BONUS_ACTION:
				_bonus_actions += 1
				if _bonus_actions > 1:
					problems.append("deux actions bonus au tour %d" % _turn)
			Action.Cost.ACTION:
				_actions += 1
				if _actions > 1:
					problems.append("deux actions au tour %d" % _turn)
