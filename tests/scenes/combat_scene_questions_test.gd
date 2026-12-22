## Scène de combat : les questions posées au joueur pendant un combat, jouées
## de bout en bout comme un joueur. La question s'affiche (%DecisionPanel,
## %DecisionQuestionLabel), le joueur répond par sa touche (1, 2…, O, N) ou
## d'un clic sur le plateau, et le moteur reçoit l'action qui traduit sa
## réponse.
extends "res://tests/helpers/combat_scene_suite.gd"

## Case où le Gobelin est posé avant de marcher sur le Guerrier (1, 3) : à
## quatre cases, sans remplir le déclencheur « au contact ».
const GOBLIN_FAR := Vector2i(5, 4)
## Première case au contact du Guerrier sur le chemin du Gobelin : c'est là
## que l'action préparée se déclenche.
const TRIGGER_CELL := Vector2i(2, 4)
## Au-delà, toujours au contact du Guerrier : le Gobelin y finit sa marche
## quand rien ne l'arrête.
const GOBLIN_DESTINATION := Vector2i(0, 4)


func _question() -> String:
	return (_scene.get_node("%DecisionQuestionLabel") as RichTextLabel).get_parsed_text()


## Boutons de réponse d'une question à choix, dans l'ordre (sans Oui ni Non).
func _choice_buttons() -> Array[Button]:
	var found: Array[Button] = []
	for button: Button in _reaction_panel().find_children("*", "Button", true, false):
		if button != _scene.session.decision_yes_button and button != _scene.session.decision_no_button:
			found.append(button)
	return found


func _choice_texts() -> PackedStringArray:
	var texts: PackedStringArray = []
	for button in _choice_buttons():
		texts.append(button.text)
	return texts


## Attend que la question soit répondue et la réponse jouée par le moteur.
func _until_answered() -> void:
	for _frame: int in 50:
		await _runner.simulate_frames(1, 20)
		if not _reaction_panel().visible and (_state().pending == null or _state().over):
			return
	fail("La question reste ouverte.")


# --- Actions préparées (_ask_readied) --------------------------------------------


## À son tour (le combat démarré avec FIGHTER_FIRST), le Guerrier prépare
## `action`, puis finit son tour. Le tour du Gobelin s'ouvre et attend (long
## délai avant chaque action de l'IA) : le test le fait marcher lui-même dans
## le moteur, sans dépendre des choix de l'IA.
func _fighter_readies(action: ReadyAction) -> void:
	# Note Godot : une coroutine appelée sans `await` s'exécute jusqu'à sa
	# première attente, puis la main revient ici ; _settle attend la suite.
	_scene.try_action(action)
	await _settle()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.READIED)).is_true()
	_scene.enemy_action_delay = 100.0
	_scene.end_turn_key_guard = 0.0
	_flows().on_end_turn_pressed()
	await _runner.simulate_frames(5, 20)
	assert_object(_state().active()).is_same(_goblin())


## Le Gobelin, posé en GOBLIN_FAR, marche vers `destination` : en
## TRIGGER_CELL, il arrive au contact du Guerrier et l'action préparée se
## déclenche. La question s'affiche ; renvoie la décision en attente.
func _goblin_triggers(destination: Vector2i) -> ReadyWindow:
	_place_goblin(GOBLIN_FAR)
	MoveAction.new(_goblin(), destination).execute(_state(), _scene.dice)
	var window := _state().pending as ReadyWindow
	assert_object(window).is_not_null()
	assert_that(_goblin().cell).is_equal(TRIGGER_CELL)
	# Son pion le suit (ses événements ne sont pas rejoués) : les cibles des
	# fléchettes se lisent sur les pions.
	_place_goblin(TRIGGER_CELL)
	# Sans `await` : la question attend la réponse du joueur, qui suit.
	_scene.answer_pending()
	await _runner.simulate_frames(2)
	assert_bool(_reaction_panel().visible).is_true()
	assert_str(_question()).is_equal(PromptTexts.ready_prompt(window))
	return window


func _ready_attack() -> ReadyAction:
	var greatsword := _fighter().definition.weapon_by_id(&"greatsword")
	return ReadyAction.new(_fighter(), AttackAction.ID, ReadyAction.ADJACENT, greatsword)


func test_a_readied_attack_answered_yes_strikes_the_enemy() -> void:
	# 15 + 5 = 20 contre CA 15 : touché. 2d6 + 3, deux fois (Savage
	# Attacker) : des 1 relevés à 3 par Great Weapon Fighting, 9 dégâts.
	await _start(FIGHTER_FIRST + [15, 1, 1, 1, 1])
	await _fighter_readies(_ready_attack())
	await _goblin_triggers(GOBLIN_DESTINATION)
	# La question prend la place du menu, dans la colonne de gauche : le
	# plateau reste dégagé.
	assert_bool(_command_menu().visible).is_false()
	var column := (_scene.get_node("%LeftColumn") as Control).get_global_rect()
	assert_bool(column.encloses(_reaction_panel().get_global_rect())).is_true()
	_runner.simulate_key_pressed(KEY_O)
	await _until_answered()
	assert_bool(_reaction_panel().visible).is_false()
	assert_bool(_command_menu().visible).is_true()
	assert_int(_goblin().hp).is_equal(1)
	assert_bool(_fighter().reaction_available).is_false()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.READIED)).is_false()
	# Son déplacement reprend ensuite jusqu'au bout.
	assert_that(_goblin().cell).is_equal(GOBLIN_DESTINATION)


func test_a_readied_attack_answered_no_lets_the_enemy_walk_on() -> void:
	await _start(FIGHTER_FIRST)
	await _fighter_readies(_ready_attack())
	await _goblin_triggers(GOBLIN_DESTINATION)
	_runner.simulate_key_pressed(KEY_N)
	await _until_answered()
	# DeclineReadiedAction : rien ne frappe, la réaction et l'action préparée
	# restent, et le Gobelin finit sa marche.
	assert_int(_goblin().hp).is_equal(10)
	assert_bool(_fighter().reaction_available).is_true()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.READIED)).is_true()
	assert_that(_goblin().cell).is_equal(GOBLIN_DESTINATION)


func test_a_readied_dodge_is_asked_then_played() -> void:
	await _start(FIGHTER_FIRST)
	var greatsword := _fighter().definition.weapon_by_id(&"greatsword")
	await _fighter_readies(ReadyAction.new(_fighter(), StandardAction.DODGE, ReadyAction.ADJACENT, greatsword))
	await _goblin_triggers(GOBLIN_DESTINATION)
	# Une seule réponse possible : Oui ou Non, sans liste de choix.
	assert_array(_choice_buttons()).is_empty()
	_runner.simulate_key_pressed(KEY_O)
	await _until_answered()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.DODGING)).is_true()
	assert_bool(_fighter().reaction_available).is_false()


func test_a_readied_escape_with_nothing_to_escape_is_not_asked() -> void:
	await _start(FIGHTER_FIRST)
	var greatsword := _fighter().definition.weapon_by_id(&"greatsword")
	await _fighter_readies(ReadyAction.new(_fighter(), EscapeGrappleAction.ID, ReadyAction.ADJACENT, greatsword))
	_place_goblin(GOBLIN_FAR)
	MoveAction.new(_goblin(), GOBLIN_DESTINATION).execute(_state(), _scene.dice)
	assert_object(_state().pending).is_instanceof(ReadyWindow)
	# Personne ne l'agrippe : la question n'est pas posée, il laisse passer.
	_scene.answer_pending()
	await _until_answered()
	assert_bool(_reaction_panel().visible).is_false()
	assert_bool(_fighter().reaction_available).is_true()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.READIED)).is_true()


# --- Déplacement préparé (_pick_ready_cell) ----------------------------------------


func test_a_readied_move_waits_for_the_clicked_cell() -> void:
	await _start(FIGHTER_FIRST)
	await _fighter_readies(ReadyAction.new(_fighter(), MoveAction.ID, ReadyAction.ADJACENT))
	await _goblin_triggers(TRIGGER_CELL)
	_runner.simulate_key_pressed(KEY_O)
	await _runner.simulate_frames(2)
	# Oui : les cases à portée s'allument, la ligne d'aide dit quoi faire.
	assert_bool(_reaction_panel().visible).is_false()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	assert_bool(_board().reachable.is_empty()).is_false()
	assert_str(_hint()).is_equal(Texts.READY_CELL_HINT)
	# Une case hors de portée est refusée : la question attend toujours.
	_flows().on_cell_clicked(Vector2i(11, 7))
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	assert_object(_state().pending).is_instanceof(ReadyWindow)
	# (2, 3) : à portée, et toujours au contact du Gobelin (pas d'attaque
	# d'opportunité à jouer).
	var cell := Vector2i(2, 3)
	_flows().on_cell_clicked(cell)
	await _until_answered()
	assert_that(_fighter().cell).is_equal(cell)
	assert_bool(_fighter().reaction_available).is_false()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_dict(_board().reachable).is_empty()


## Une case hors de portée est refusée et la question de la case reste
## posée ; la ligne d'aide dit pourquoi (avant la 1.8.3, la consigne
## reposée effaçait le refus dans la même image).
func test_a_refused_readied_cell_says_why() -> void:
	await _start(FIGHTER_FIRST)
	await _fighter_readies(ReadyAction.new(_fighter(), MoveAction.ID, ReadyAction.ADJACENT))
	await _goblin_triggers(TRIGGER_CELL)
	_runner.simulate_key_pressed(KEY_O)
	await _runner.simulate_frames(2)
	_flows().on_cell_clicked(Vector2i(11, 7))
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	assert_str(_hint()).is_equal(Texts.warning(Texts.READY_CELL_REFUSED))


func test_a_right_click_keeps_the_readied_mover_in_place() -> void:
	await _start(FIGHTER_FIRST)
	await _fighter_readies(ReadyAction.new(_fighter(), MoveAction.ID, ReadyAction.ADJACENT))
	await _goblin_triggers(TRIGGER_CELL)
	var start := _fighter().cell
	_runner.simulate_key_pressed(KEY_O)
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	# Clic droit (CombatState.NO_CELL) : il reste où il est, comme s'il
	# laissait passer le déclencheur.
	_hover().on_cell_right_clicked(Vector2i(3, 3))
	await _until_answered()
	assert_that(_fighter().cell).is_equal(start)
	assert_bool(_fighter().reaction_available).is_true()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.READIED)).is_true()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)


# --- Magie préparée (_pick_readied_darts) -------------------------------------------


func test_readied_magic_aims_one_dart_per_click() -> void:
	# Trois fléchettes de 1d4 + 1 : 2 + 1 chacune, 9 dégâts au Gobelin.
	await _start(FIGHTER_FIRST + [2, 2, 2])
	var wand := GameState.registry.item(&"wand_of_magic_missiles")
	# Le Guerrier lâche son espadon : la baguette prendra une main libre.
	_fighter().held.clear()
	Inventory.keep_found(_fighter(), wand, 1)
	_fighter().quantities[wand.id] = 7
	# Une charge, dépensée tout de suite : il en reste 6 (pas de d20, ce
	# n'est pas la dernière).
	await _fighter_readies(ReadyAction.new(_fighter(), MagicAction.ID, ReadyAction.ADJACENT, null, &"", 1))
	assert_int(_fighter().quantity_of(wand.id)).is_equal(6)
	await _goblin_triggers(TRIGGER_CELL)
	_runner.simulate_key_pressed(KEY_O)
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	assert_array(_board().aim_cells).contains_exactly([TRIGGER_CELL])
	var none: Array[Combatant] = []
	assert_str(_hint()).is_equal(HudTexts.readied_magic_hint(Fixtures.magic_missile(), none, 3))
	# Un clic sans cible ne compte pas.
	_flows().on_cell_clicked(Vector2i(3, 2))
	await _runner.simulate_frames(1)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	for dart in 2:
		_flows().on_cell_clicked(TRIGGER_CELL)
		await _runner.simulate_frames(1)
		assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	_flows().on_cell_clicked(TRIGGER_CELL)
	await _until_answered()
	assert_int(_goblin().hp).is_equal(1)
	assert_bool(_fighter().reaction_available).is_false()
	assert_int(_fighter().quantity_of(wand.id)).is_equal(6)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_array(_board().aim_cells).is_empty()


## Clic droit pendant la visée des fléchettes : le sort reste gardé (la
## Concentration le tient), la réaction aussi.
func test_a_right_click_keeps_the_readied_spell() -> void:
	await _start(FIGHTER_FIRST)
	var wand := GameState.registry.item(&"wand_of_magic_missiles")
	_fighter().held.clear()
	Inventory.keep_found(_fighter(), wand, 1)
	_fighter().quantities[wand.id] = 7
	await _fighter_readies(ReadyAction.new(_fighter(), MagicAction.ID, ReadyAction.ADJACENT, null, &"", 1))
	await _goblin_triggers(TRIGGER_CELL)
	_runner.simulate_key_pressed(KEY_O)
	await _runner.simulate_frames(2)
	# Une fléchette visée, puis clic droit : les fléchettes visées sont oubliées.
	_flows().on_cell_clicked(TRIGGER_CELL)
	await _runner.simulate_frames(1)
	_hover().on_cell_right_clicked(TRIGGER_CELL)
	await _until_answered()
	assert_int(_goblin().hp).is_equal(10)
	assert_bool(_fighter().reaction_available).is_true()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.READIED)).is_true()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.CONCENTRATING)).is_true()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_array(_board().aim_cells).is_empty()


# --- Réponses préparées à choisir (_readied_choices) --------------------------------


func test_a_readied_interaction_offers_a_gesture_per_weapon() -> void:
	await _start(FIGHTER_FIRST)
	# Les mains vides : il peut sortir chacune de ses armes.
	_fighter().held.clear()
	await _fighter_readies(ReadyAction.new(_fighter(), InteractAction.ID, ReadyAction.ADJACENT))
	await _goblin_triggers(TRIGGER_CELL)
	# Un geste par arme, et seulement les possibles : rien à ranger.
	var expected: PackedStringArray = []
	for id: StringName in [&"greatsword", &"flail", &"javelin"]:
		var step := HandStep.new(HandStep.Kind.DRAW, _fighter().definition.weapon_by_id(id))
		expected.append(PromptTexts.choice_option(PromptTexts.hand_step_option(step), expected.size() + 1))
	assert_array(_choice_texts()).is_equal(expected)
	# 2 : sortir le fléau.
	var flail := _fighter().definition.weapon_by_id(&"flail")
	_runner.simulate_key_pressed(KEY_2)
	await _until_answered()
	assert_array(_fighter().held).contains_exactly([flail])
	assert_bool(_fighter().reaction_available).is_false()


func test_a_readied_influence_offers_each_way() -> void:
	# Persuader, avec le désavantage : 20 et 20, réussi. Le Gobelin se rend.
	await _start(FIGHTER_FIRST + [20, 20])
	await _fighter_readies(ReadyAction.new(_fighter(), InfluenceAction.ID, ReadyAction.ADJACENT))
	await _goblin_triggers(TRIGGER_CELL)
	var expected: PackedStringArray = []
	for i in InfluenceAction.SKILLS.size():
		var option := PromptTexts.readied_influence_option(InfluenceAction.SKILLS[i], _goblin())
		expected.append(PromptTexts.choice_option(option, i + 1))
	assert_array(_choice_texts()).is_equal(expected)
	# Non reste possible.
	assert_bool(_scene.session.decision_no_button.visible).is_true()
	_runner.simulate_key_pressed(KEY_2)
	await _until_answered()
	assert_bool(_state().over).is_true()
	assert_int(_state().winner).is_equal(Combatant.Side.PLAYER)


func test_a_readied_choice_can_be_declined() -> void:
	await _start(FIGHTER_FIRST)
	await _fighter_readies(ReadyAction.new(_fighter(), InfluenceAction.ID, ReadyAction.ADJACENT))
	await _goblin_triggers(TRIGGER_CELL)
	_runner.simulate_key_pressed(KEY_N)
	await _until_answered()
	assert_bool(_state().over).is_false()
	assert_bool(_fighter().reaction_available).is_true()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.READIED)).is_true()
	assert_array(_choice_buttons()).is_empty()


# --- Chance du Halfelin (_ask_luck) -------------------------------------------------


## Guerrier et Roublard (voir _start_fighter_and_rogue) : on refuse Alert,
## le Roublard joue en premier. Le gobelin est posé à son contact, loin du
## Guerrier (pas d'Attaque sournoise par l'allié voisin) ; le Roublard
## l'attaque d'un clic et fait 1.
func _rogue_rolls_a_one(extra: Array) -> LuckWindow:
	# Initiative : Guerrier 2 (+1), Roublard 15 (+5), gobelin 1 (+2).
	await _start_party([&"fighter_lvl1", &"rogue_lvl1"], [2, 15, 1])
	# Les dés de l'initiative sont lus : la suite du combat lit ceux-ci. 1 :
	# l'attaque du Roublard.
	_scene.dice = _fixed_dice([1] + extra)
	_runner.simulate_key_pressed(KEY_N)
	await _settle()
	var rogue := _state().party()[1]
	assert_object(_state().active()).is_same(rogue)
	var goblin := _state().combatants[2]
	goblin.cell = rogue.cell + Vector2i(1, 0)
	var token: TokenView = _scene.session.tokens[goblin]
	token.cell = goblin.cell
	_flows().on_cell_clicked(goblin.cell)
	await _settle()
	assert_bool(_reaction_panel().visible).is_true()
	var window := _state().pending as LuckWindow
	assert_object(window).is_not_null()
	# Deux personnages : la question nomme celui qui décide.
	assert_str(_question()).is_equal(PromptTexts.decider_prefix(rogue) + PromptTexts.luck_prompt(window))
	return window


func test_halfling_luck_answered_yes_rerolls_the_one() -> void:
	Settings.automatic_choices = false
	# Relance : 15 + 5 = 20, touché ; Épée courte 1d6 + 3 avec 1 : 4 dégâts.
	await _rogue_rolls_a_one([15, 1])
	var goblin := _state().combatants[2]
	_runner.simulate_key_pressed(KEY_O)
	await _until_answered()
	assert_int(goblin.hp).is_equal(goblin.definition.max_hp - 4)


func test_halfling_luck_answered_no_keeps_the_one() -> void:
	Settings.automatic_choices = false
	await _rogue_rolls_a_one([])
	var goblin := _state().combatants[2]
	_runner.simulate_key_pressed(KEY_N)
	await _until_answered()
	assert_int(goblin.hp).is_equal(goblin.definition.max_hp)
	assert_bool(_state().action_used).is_true()


# --- Pousser (_ask_shove) -------------------------------------------------------------


## Le Guerrier pousse le Gobelin à son contact (option Pousser de la frappe à
## mains nues, choisie dans le volet Attaque) ; le Gobelin rate sa
## sauvegarde (1). La question s'affiche.
func _fighter_shoves_the_goblin() -> ShoveWindow:
	await _start(FIGHTER_FIRST + [1])
	_put_goblin_next_to_fighter()
	_scene.session.unarmed_buttons[UnarmedStrikeAction.SHOVE_ID].pressed.emit()
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	assert_bool(_reaction_panel().visible).is_true()
	var window := _state().pending as ShoveWindow
	assert_object(window).is_not_null()
	assert_str(_question()).is_equal(PromptTexts.shove_prompt(window))
	var expected: PackedStringArray = [
		PromptTexts.choice_option(Texts.SHOVE_PUSH, 1), PromptTexts.choice_option(Texts.SHOVE_PRONE, 2)
	]
	assert_array(_choice_texts()).is_equal(expected)
	# Pas de « Non » : il faut choisir.
	assert_bool(_scene.session.decision_no_button.visible).is_false()
	return window


func test_a_shove_pushes_the_target_on_1() -> void:
	var window := await _fighter_shoves_the_goblin()
	_runner.simulate_key_pressed(KEY_1)
	await _until_answered()
	assert_that(_goblin().cell).is_equal(window.push_cell)
	assert_bool(Effects.has_effect(_state(), _goblin(), Effect.PRONE)).is_false()


func test_a_shove_knocks_the_target_prone_on_2() -> void:
	var window := await _fighter_shoves_the_goblin()
	var cell := _goblin().cell
	assert_that(window.push_cell).is_not_equal(cell)
	_runner.simulate_key_pressed(KEY_2)
	await _until_answered()
	assert_that(_goblin().cell).is_equal(cell)
	assert_bool(Effects.has_effect(_state(), _goblin(), Effect.PRONE)).is_true()


# --- Égalité d'initiative (_ask_tie) ---------------------------------------------------


func test_an_initiative_tie_lets_the_player_pick_who_goes_first() -> void:
	# Deux Guerriers à égalité (12 + 1 chacun), puis le gobelin (1).
	await _start_party([&"fighter_lvl1", &"fighter_lvl1"], [12, 12, 1])
	assert_bool(_reaction_panel().visible).is_true()
	var window := _state().pending as InitiativeTieWindow
	assert_object(window).is_not_null()
	assert_str(_question()).is_equal(PromptTexts.initiative_tie_prompt(_state(), window))
	var tied := window.tied.duplicate()
	# Un bouton par personnage à égalité, à son nom (« Guerrier 1 », « Guerrier 2 »).
	var expected: PackedStringArray = []
	for i in tied.size():
		expected.append(PromptTexts.choice_option((tied[i] as Combatant).display_name, i + 1))
	assert_array(_choice_texts()).is_equal(expected)
	# 2 : le second joue en premier.
	_runner.simulate_key_pressed(KEY_2)
	await _settle()
	assert_bool(_reaction_panel().visible).is_false()
	assert_object(_state().initiative[0].combatant).is_same(tied[1])
	assert_object(_state().active()).is_same(tied[1])
	assert_object(_scene.session.player).is_same(tied[1])


# --- Influencer (ActionFlows._influence) -----------------------------------------------


## Le Guerrier face au seul Gobelin, en vue : dernier de son camp, il peut
## céder. Influencer demande la façon dans la barre de commandes.
func _fighter_urges_the_goblin(dice: Array) -> void:
	await _start(FIGHTER_FIRST + dice)
	_place_goblin(Vector2i(3, 3))
	_flows().on_action_pressed(InfluenceAction.ID)
	await _runner.simulate_frames(2)
	var menu := _command_menu()
	assert_bool(menu.is_choosing()).is_true()
	assert_str(_hint()).is_equal(PromptTexts.influence_prompt(_goblin()))
	# Une façon par bouton, avec son bonus : Intimider (1), Persuader (2).
	var buttons := menu.choice_buttons()
	assert_int(buttons.size()).is_equal(InfluenceAction.SKILLS.size())
	for i in buttons.size():
		var skill := InfluenceAction.SKILLS[i]
		var bonus := _fighter().definition.skill_bonus(skill)
		assert_str(buttons[i].text).is_equal(PromptTexts.influence_option(skill, bonus))


func test_influence_asks_the_way_and_persuades() -> void:
	# Persuader, avec le désavantage : 20 et 20, réussi. Le Gobelin se rend.
	await _fighter_urges_the_goblin([20, 20])
	_runner.simulate_key_pressed(KEY_2)
	await _settle()
	assert_bool(_command_menu().is_choosing()).is_false()
	assert_bool(_state().over).is_true()
	assert_int(_state().winner).is_equal(Combatant.Side.PLAYER)


func test_influence_failed_by_intimidation_is_noted() -> void:
	Settings.automatic_choices = false
	# Intimider, avec le désavantage : 1 et 1, raté. L'Inspiration héroïque
	# est proposée : on la refuse.
	await _fighter_urges_the_goblin([1, 1])
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	assert_bool(_reaction_panel().visible).is_true()
	assert_object(_state().pending).is_instanceof(InspirationWindow)
	_runner.simulate_key_pressed(KEY_N)
	await _until_answered()
	assert_bool(_state().over).is_false()
	assert_bool(_state().action_used).is_true()
	assert_bool(InfluenceAction.has_tried(_state(), _goblin(), CharacterDef.INTIMIDATION)).is_true()
