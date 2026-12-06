## Suite de base des tests de la scène de combat : préparation, dés truqués
## et accès aux vues. Les suites combat_scene_*_test.gd en héritent.
##
## La scène est instanciée à la main pour lui donner des dés truqués avant son
## `_ready`, qui lance aussitôt l'initiative. Les clics sont simulés en
## appelant directement les gestionnaires des composants (ActionFlows,
## HoverPreview…) : on teste ce qu'ils déclenchent, pas la conversion pixel →
## case (celle de BoardView). Tout passe par les types : le contrôleur
## (CombatController), sa session et ses composants, jamais un nom en texte.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")
const CombatScene := preload("res://scenes/combat/combat.tscn")

## Embuscade : le Gobelin tente d'abord de se cacher (1 + 6 = 7, raté, pas
## de surprise). Puis l'initiative : le d20 du Guerrier, puis celui du Gobelin.
const FIGHTER_FIRST: Array[int] = [1, 20, 1]
const GOBLIN_FIRST: Array[int] = [1, 1, 20]

## Embuscade réussie (12 + 6 = 18) : Guerrier surpris (20 et 20), Gobelin
## caché (1 et 1). Le Guerrier commence quand même.
const AMBUSHED_FIGHTER_FIRST: Array[int] = [12, 20, 20, 1, 1]
const TestFiles := preload("res://tests/helpers/test_files.gd")

var _runner: GdUnitSceneRunner
## Enregistrement du combat, quand un test le demande.
var _record_path := TestFiles.user_path("last_combat.json")
var _scene: CombatController
var _saved_step: StringName
var _saved_party: Array[PartyMember]
var _saved_choices: Dictionary
var _saved_offer: CombatState.InspirationOffer
var _saved_speed: Settings.CombatSpeed
var _saved_autoplay_seed: int


func before_test() -> void:
	# Sans étape d'histoire en cours, la scène se lance en mode autonome.
	_saved_step = GameState.current_step_id
	_saved_party = GameState.party
	_saved_autoplay_seed = Autoplay.seed_value
	GameState.current_step_id = &""
	# Réglages connus, quels que soient ceux du joueur : le jeu demande, sauf
	# pour Savage Attacker (meilleur jet gardé, pour ne pas brouiller les
	# tests de dégâts ; un test dédié vérifie la question).
	_saved_choices = Settings.choices.duplicate()
	_saved_offer = Settings.inspiration_offer
	for key: String in Settings.CHOICE_KEYS:
		Settings.choices[key] = Settings.Choice.ASK
	Settings.choices[Settings.SAVAGE_ATTACKER] = Settings.Choice.ALWAYS
	Settings.inspiration_offer = CombatState.InspirationOffer.ON_FAILURE
	# Allure d'avant la 1.7.1 : les tests attendent les animations en images.
	_saved_speed = Settings.combat_speed
	Settings.combat_speed = Settings.CombatSpeed.FAST


func after_test() -> void:
	get_tree().paused = false
	Autoplay.enabled = false
	Autoplay.replay = null
	Autoplay.seed_value = _saved_autoplay_seed
	AudioManager.last_effect = &""
	if FileAccess.file_exists(_record_path):
		DirAccess.remove_absolute(_record_path)
	GameState.current_step_id = _saved_step
	GameState.party = _saved_party
	Settings.choices.assign(_saved_choices)
	Settings.inspiration_offer = _saved_offer
	Settings.combat_speed = _saved_speed


## Instancie la scène avec ces dés, sans délais, et attend la main du joueur
## (ou la fin du tour adverse).
func _start(dice: Array, enemy_delay := 0.0) -> void:
	_scene = auto_free(CombatScene.instantiate())
	_scene.dice = _fixed_dice(dice)
	_scene.enemy_action_delay = enemy_delay
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	if enemy_delay == 0.0:
		await _settle()


func _fixed_dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


func _reaction_panel() -> Control:
	return _scene.get_node("%DecisionPanel")


func _state() -> CombatState:
	return _scene.session.state


func _fighter() -> Combatant:
	return _state().combatants[0]


func _goblin() -> Combatant:
	return _state().combatants[1]


## Avance le jeu jusqu'à ce que le contrôleur attende le joueur ou que le
## combat soit fini. Échoue si cela prend plus de 15 s de jeu simulé.
func _settle() -> void:
	for _frame: int in 300:
		await _runner.simulate_frames(1, 50)
		if not _scene.session.busy and (_state().over or PlayerOptions.is_player_turn(_scene.session)):
			return
		if _reaction_panel().visible:
			return
	fail("Le combat ne rend jamais la main.")


## Place le Gobelin juste à droite du Guerrier, pour tester une attaque sans
## dépendre des déplacements.
func _put_goblin_next_to_fighter() -> void:
	var cell := _fighter().cell + Vector2i(1, 0)
	assert_object(_state().combatant_at(cell)).is_null()
	_place_goblin(cell)
	# Embusqué, il tient son arc ; au contact, son cimeterre (sinon, pas
	# d'attaque d'opportunité : une réaction ne sort pas d'arme).
	_goblin().held.assign([_goblin().definition.weapon_by_id(&"scimitar")])


## Déplace le Gobelin dans le moteur et son pion avec lui : les clics visent
## les pions affichés.
func _place_goblin(cell: Vector2i) -> void:
	_goblin().cell = cell
	var token: TokenView = _scene.session.tokens[_goblin()]
	token.cell = cell
	token.position = (_scene.get_node("%Board") as BoardView).cell_center(cell)


## Le tour du Gobelin est mis en attente (long délai), puis on le fait
## s'éloigner du Guerrier directement dans le moteur, pour tester la question
## posée au joueur sans dépendre des choix de l'IA.
func _goblin_walks_away_from_fighter(dice: Array) -> void:
	await _start(GOBLIN_FIRST + dice, 100.0)
	await _runner.simulate_frames(2)
	_put_goblin_next_to_fighter()
	# (3,5) : libre, et le premier pas sort déjà de l'allonge du Guerrier en (1,3).
	var away := _goblin().cell + Vector2i(1, 2)
	MoveAction.new(_goblin(), away).execute(_state(), _scene.dice)
	assert_object(_state().pending).is_not_null()
	_scene.answer_pending()
	await _runner.simulate_frames(2)


func _hud() -> CombatHud:
	return _scene.get_node("%CombatHud")


func _flows() -> ActionFlows:
	return _scene.get_node("%ActionFlows")


func _action_bar() -> ActionBar:
	return _scene.get_node("%ActionBar")


func _hover() -> HoverPreview:
	return _scene.get_node("%HoverPreview")


func _events() -> EventPlayer:
	return _scene.get_node("%EventPlayer")


func _decision_prompt() -> DecisionPrompt:
	return _scene.get_node("%DecisionPrompt")


func _tooltip() -> BoardTooltip:
	return _scene.session.tooltip


func _board() -> BoardView:
	return _scene.get_node("%Board")


func _sheet() -> CombatantSheet:
	return _scene.session.sheet


func _budget() -> TurnBudget:
	return (_scene.get_node("%CharacterPanel") as CharacterPanel).budget


func _action_button(id: StringName) -> Button:
	return _scene.session.action_buttons[id]


func _action_tip() -> BoardTooltip:
	return _scene.session.action_tip


func _command_bar() -> CommandBar:
	return _scene.get_node("%CommandBar")


## Touche affichée dans le badge d'un bouton de la barre.
func _badge(button: Button) -> String:
	return (button.get_node("KeyBadge") as Label).text


func _hint() -> String:
	return (_scene.get_node("%HintLabel") as Label).text


## Deux Guerriers en (0, 0) et (1, 0), un gobelin sans arc ni cachette au
## loin. Initiative : 20 et 15 pour les Guerriers, 1 pour le gobelin.
func _start_party(party_ids: Array[StringName] = [&"fighter_lvl1", &"fighter_lvl1"]) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	var enemies: Array[Vector2i] = [Vector2i(11, 7)]
	var ids: Array[StringName] = party_ids
	_scene = auto_free(CombatScene.instantiate())
	_scene.encounter_override = Fixtures.party_encounter(Vector2i(12, 8), starts, enemies)
	_scene.party_ids = ids
	_scene.dice = _fixed_dice([20, 15, 1])
	_scene.enemy_action_delay = 0.0
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	await _settle()


func _initiative_bar() -> InitiativeBar:
	return _scene.get_node("%InitiativeBar")


func _last_roll() -> LastRollPanel:
	return _scene.get_node("%LastRollPanel")


## Guerrier et Roublard, puis le gobelin de base au loin. Dés : Guerrier 2
## (+1), Roublard 15 (+5), gobelin 1 (+2).
func _start_fighter_and_rogue() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	var enemies: Array[Vector2i] = [Vector2i(11, 7)]
	var ids: Array[StringName] = [&"fighter_lvl1", &"rogue_lvl1"]
	_scene = auto_free(CombatScene.instantiate())
	_scene.encounter_override = Fixtures.party_encounter(Vector2i(12, 8), starts, enemies)
	_scene.party_ids = ids
	_scene.dice = _fixed_dice([2, 15, 1])
	_scene.enemy_action_delay = 0.0
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	await _settle()


## Deux Guerriers, le premier joue ; `extra` : dés après l'initiative.
func _start_two_fighters(extra: Array) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	var enemies: Array[Vector2i] = [Vector2i(11, 7)]
	var ids: Array[StringName] = [&"fighter_lvl1", &"fighter_lvl1"]
	_scene = auto_free(CombatScene.instantiate())
	_scene.encounter_override = Fixtures.party_encounter(Vector2i(12, 8), starts, enemies)
	_scene.party_ids = ids
	_scene.dice = _fixed_dice([20, 15, 1] + extra)
	_scene.enemy_action_delay = 0.0
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	await _settle()
