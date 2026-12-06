## Mémoire : un combat terminé puis lâché est libéré. Les objets du moteur
## sont des RefCounted ; un cycle de références (par exemple une fonction de
## suite qui pointe vers l'état qui la garde) les retiendrait à jamais.
extends GdUnitTestSuite


func test_a_finished_combat_is_freed() -> void:
	for seed_value: int in [1, 42, 99]:
		for ref: WeakRef in _finished_combat(seed_value):
			assert_object(ref.get_ref()).override_failure_message("Objet du combat non libéré").is_null()


## Un combat simulé jusqu'au bout, construit dans sa propre fonction : ses
## variables sont lâchées au retour ; seules les WeakRef, qui ne retiennent
## rien, regardent encore l'état et un combattant.
func _finished_combat(seed_value: int) -> Array[WeakRef]:
	var registry := DataRegistry.load_from()
	var fighter: Array[CharacterDef] = [registry.character(&"fighter_lvl1")]
	var state := CombatState.create_party(registry.encounter(&"goblin_ambush"), fighter)
	var sim := CombatSimulator.new(state, Dice.seeded(seed_value))
	sim.start()
	while not sim.is_finished():
		sim.step()
	return [weakref(state), weakref(state.combatants[0])]


func test_a_combat_left_on_an_open_question_is_freed_once_released() -> void:
	assert_object(_abandoned_combat(true).get_ref()).is_null()


## Sans release(), la question en suspens retient l'état : c'est ce que le
## contrôleur évite en quittant la scène.
func test_without_release_the_open_question_keeps_the_combat() -> void:
	var watched := _abandoned_combat(false)
	assert_object(watched.get_ref()).is_not_null()
	# Nettoyage : on rompt le cycle à la main.
	var kept := watched.get_ref() as CombatState
	if kept != null:
		kept.release()


## Un combat lancé puis abandonné sur une question dont la suite pointe vers
## l'état. Construit dans sa propre fonction : les variables locales (et la
## fonction de suite) sont lâchées au retour ; seule la WeakRef reste.
func _abandoned_combat(release: bool) -> WeakRef:
	var registry := DataRegistry.load_from()
	var fighter: Array[CharacterDef] = [registry.character(&"fighter_lvl1")]
	var state := CombatState.create_party(registry.encounter(&"goblin_ambush"), fighter)
	CombatSimulator.new(state, Dice.seeded(7)).start()
	var test := D20Test.new(
		state.combatants[0], D20Test.Kind.ABILITY_CHECK, CharacterDef.STEALTH, Dice.RollMode.NORMAL, 0, 10
	)
	test.finish = func(_rolled: D20Test, _dice: Dice) -> Array[CombatEvent]: return state.check_end()
	state.pending = InspirationWindow.for_test(test)
	if release:
		state.release()
	return weakref(state)
