# Exemption temporaire (plan qualité 1.7.2) : à retirer au découpage de Q3.
# gdlint: disable=max-file-lines
## Chef d'orchestre de la scène de combat.
##
## Il traduit les clics en actions, les fait valider et exécuter par le
## moteur (rules/), puis rejoue les événements renvoyés : journal, animations,
## rafraîchissement des vues. Il ne calcule jamais une règle lui-même.
##
## Dans l'histoire, la rencontre vient de l'étape courante (GameState). La
## scène se lance aussi seule (F6 dans l'éditeur) avec la rencontre et le
## personnage indiqués dans l'inspecteur.
extends Node

## Émis quand le combat se termine.
signal combat_finished(winner: Combatant.Side)
## Émis quand le joueur répond à une question (réaction, relance).
signal decision_answered(accepted: bool)
## Émis quand le joueur choisit une réponse parmi plusieurs (arme, jet…).
signal choice_made(index: int)
## Émis quand le joueur choisit la case d'un déplacement préparé
## (BoardView.NO_CELL : il reste où il est).
signal ready_cell_picked(cell: Vector2i)

## Pas à pas : un clic ou Espace fait jouer l'action adverse suivante.
signal step_continued

## Touches des réponses d'une question à choix, dans l'ordre des réponses.
const CHOICE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
## Un refus reste affiché ce temps-là sous le plateau, puis s'efface.
const HINT_WARNING_SECONDS := 3.0
## Rounds pendant lesquels le rappel des gestes s'affiche sous le plateau.
const HINT_GESTURE_ROUNDS := 2

# Note Godot : @export rend la variable réglable dans l'inspecteur, pour
# chaque instance de la scène.
@export var encounter_id: StringName = &"goblin_ambush"
## Fiches du groupe, dans l'ordre des cases de départ de la rencontre.
@export var party_ids: Array[StringName] = [&"fighter_lvl1"]
## Pause avant chaque action de l'adversaire, en secondes.
@export var enemy_action_delay := 0.45

## Pause avant de quitter le combat, le temps de lire la dernière ligne.
@export var end_delay := 1.5

## Voir CombatSession.state.
var state: CombatState:
	get:
		return _session.state
	set(value):
		_session.state = value
## Source de hasard du combat. Les tests la remplacent par des dés truqués
## avant d'ajouter la scène à l'arbre ; sinon `_ready` crée des dés à graine
## (voir `seed_value`).
var dice: Dice
## Graine des dés : tirée au hasard pour chaque combat (-1), imposée en mode
## démo ou en rejeu, ou par un test.
var seed_value := -1
## Fichier où le combat est enregistré au fil des choix du joueur (voir
## CombatRecord). Les tests en donnent un autre.
var record_path := "user://replays/last_combat.json"
## Rencontre imposée par un test, à la place de `encounter_id` (hors
## histoire et hors rejeu).
var encounter_override: EncounterDef
## Ce qui se passe à la fin d'un combat de l'histoire. Par défaut,
## GameState.finish_step ; les tests le remplacent pour ne pas changer de scène.
var on_story_end: Callable

## État partagé avec les composants de la scène (voir CombatSession).
var _session := CombatSession.new()
## Pas à pas : une action adverse attend le clic ou Espace du joueur.
var _awaiting_step := false

## Voir CombatSession.player.
var _player: Combatant:
	get:
		return _session.player
	set(value):
		_session.player = value
## Voir CombatSession.tokens.
var _tokens: Dictionary[Combatant, TokenView]:
	get:
		return _session.tokens
	set(value):
		_session.tokens = value
## Voir CombatSession.busy.
var _busy: bool:
	get:
		return _session.busy
	set(value):
		_session.busy = value
var _pulse: Tween
## Vrai quand le combat fait partie de l'histoire (et non lancé seul).
var _story_mode := false
## Enregistrement du combat en cours, ou `null` (démo, rejeu, dés truqués).
var _record: CombatRecord
## Rejeu : l'enregistrement à rejouer et le prochain choix à lire.
var _replay: CombatRecord
var _replay_index := 0

## Voir CombatSession.action_buttons.
var _action_buttons: Dictionary[StringName, Button]:
	get:
		return _session.action_buttons
	set(value):
		_session.action_buttons = value
## Voir CombatSession.action_factories.
var _action_factories: Dictionary[StringName, Callable]:
	get:
		return _session.action_factories
	set(value):
		_session.action_factories = value
## Voir CombatSession.weapon.
var _weapon: WeaponDef:
	get:
		return _session.weapon
	set(value):
		_session.weapon = value
var _chosen_weapons: Dictionary[Combatant, WeaponDef] = {}
## Voir CombatSession.weapon_buttons.
var _weapon_buttons: Dictionary[WeaponDef, Button]:
	get:
		return _session.weapon_buttons
	set(value):
		_session.weapon_buttons = value
## Voir CombatSession.unarmed_mode.
var _unarmed_mode: StringName:
	get:
		return _session.unarmed_mode
	set(value):
		_session.unarmed_mode = value
var _chosen_unarmed: Dictionary[Combatant, StringName] = {}
## Voir CombatSession.unarmed_buttons.
var _unarmed_buttons: Dictionary[StringName, Button]:
	get:
		return _session.unarmed_buttons
	set(value):
		_session.unarmed_buttons = value
## Numéro du dernier message de la ligne d'aide : un refus ne s'efface que
## s'il est encore affiché.
var _hint_serial := 0
## Voir CombatSession.hint_warning.
var _hint_warning: bool:
	get:
		return _session.hint_warning
	set(value):
		_session.hint_warning = value
## Voir CombatSession.knock_out_button.
var _knock_out_button: Button:
	get:
		return _session.knock_out_button
	set(value):
		_session.knock_out_button = value
## Voir CombatSession.hovered_cell.
var _hovered_cell: Vector2i:
	get:
		return _session.hovered_cell
	set(value):
		_session.hovered_cell = value
## Voir CombatSession.tooltip.
var _tooltip: BoardTooltip:
	get:
		return _session.tooltip
	set(value):
		_session.tooltip = value
## Voir CombatSession.sheet.
var _sheet: CombatantSheet:
	get:
		return _session.sheet
	set(value):
		_session.sheet = value
## Voir CombatSession.tactical.
var _tactical: bool:
	get:
		return _session.tactical
	set(value):
		_session.tactical = value
## Voir CombatSession.action_tip.
var _action_tip: BoardTooltip:
	get:
		return _session.action_tip
	set(value):
		_session.action_tip = value
## Voir CombatSession.hovered_action.
var _hovered_action: StringName:
	get:
		return _session.hovered_action
	set(value):
		_session.hovered_action = value
## Voir CombatSession.hovered_action_button.
var _hovered_action_button: Button:
	get:
		return _session.hovered_action_button
	set(value):
		_session.hovered_action_button = value
## Dernier round annoncé dans le journal.
var _logged_round := 0
## Voir CombatSession.help_armed.
var _help_armed: bool:
	get:
		return _session.help_armed
	set(value):
		_session.help_armed = value
## Voir CombatSession.study_armed.
var _study_armed: bool:
	get:
		return _session.study_armed
	set(value):
		_session.study_armed = value
## Voir CombatSession.influence_armed.
var _influence_armed: bool:
	get:
		return _session.influence_armed
	set(value):
		_session.influence_armed = value
## Voir CombatSession.magic_charges.
var _magic_charges: int:
	get:
		return _session.magic_charges
	set(value):
		_session.magic_charges = value
## Voir CombatSession.magic_targets.
var _magic_targets: Array[Combatant]:
	get:
		return _session.magic_targets
	set(value):
		_session.magic_targets = value
## Voir CombatSession.picking_ready_cell.
var _picking_ready_cell: bool:
	get:
		return _session.picking_ready_cell
	set(value):
		_session.picking_ready_cell = value

# Note Godot : `%Nom` retrouve un nœud marqué « nom unique » dans la scène,
# sans dépendre de son chemin exact. @onready attend que la scène soit prête.
## Voir CombatSession.board.
var _board: BoardView:
	get:
		return _session.board
	set(value):
		_session.board = value

## Voir CombatSession.command_bar.
var _command_bar: CommandBar:
	get:
		return _session.command_bar
	set(value):
		_session.command_bar = value

## Voir CombatSession.hint_label.
var _hint_label: Label:
	get:
		return _session.hint_label
	set(value):
		_session.hint_label = value

## Voir CombatSession.decision_panel.
var _decision_panel: PanelContainer:
	get:
		return _session.decision_panel
	set(value):
		_session.decision_panel = value

## Voir CombatSession.decision_yes.
var _decision_yes: Button:
	get:
		return _session.decision_yes
	set(value):
		_session.decision_yes = value
## Voir CombatSession.decision_no.
var _decision_no: Button:
	get:
		return _session.decision_no
	set(value):
		_session.decision_no = value
## Voir CombatSession.board_area.
var _board_area: Control:
	get:
		return _session.board_area
	set(value):
		_session.board_area = value

## Lecture des événements du moteur (journal, pions, textes flottants).
@onready var _events: EventPlayer = %EventPlayer
## Voir ActionFlows.
@onready var _action_flows: ActionFlows = %ActionFlows
## Voir ActionBar.
@onready var _action_bar: ActionBar = %ActionBar
## Voir HoverPreview.
@onready var _hover_preview: HoverPreview = %HoverPreview
@onready var _tokens_root: Node2D = %Tokens
@onready var _initiative_bar: InitiativeBar = %InitiativeBar
@onready var _last_roll: LastRollPanel = %LastRollPanel
@onready var _panel: CharacterPanel = %CharacterPanel
@onready var _log: CombatLog = %CombatLog

@onready var _end_turn_button: Button = %EndTurnButton

@onready var _result_panel: PanelContainer = %ResultPanel
@onready var _result_label: Label = %ResultLabel
@onready var _replay_button: Button = %ReplayButton

@onready var _decision_question: Label = %DecisionQuestionLabel


func _ready() -> void:
	_action_flows.session = _session
	_action_flows.ready_cell_picked.connect(ready_cell_picked.emit)
	_session.action_from_factory = _action_from_factory
	_session.ask_choice = _ask_choice
	_session.perform = _perform
	_action_bar.session = _session
	_session.help_for_button = _action_flows.help_for_button
	_session.help_targets = _action_flows.help_targets
	_session.influence_for_button = _action_flows.influence_for_button
	_session.influence_targets = _action_flows.influence_targets
	_session.interaction_for_button = _action_flows.interaction_for_button
	_session.interactions = _action_flows.interactions
	_session.magic_for_button = _action_flows.magic_for_button
	_session.on_action_pressed = _action_flows.on_action_pressed
	_session.on_knock_out_pressed = _on_knock_out_pressed
	_session.pick_up_for_button = _action_flows.pick_up_for_button
	_session.pick_ups = _action_flows.pick_ups
	_session.refresh = _refresh
	_session.release_for_button = _action_flows.release_for_button
	_session.study_for_button = _action_flows.study_for_button
	_hover_preview.session = _session
	_hover_preview.ready_cell_picked.connect(ready_cell_picked.emit)
	_session.action_for_cell = _action_flows.action_for_cell
	_session.enemy_token_at = _action_flows.enemy_token_at
	_session.idle_hint = _idle_hint
	_session.is_player_turn = _action_flows.is_player_turn
	_session.set_hint = _set_hint
	_session.clear_action_preview = _action_bar.clear_action_preview
	_session.token_cells = _action_bar.token_cells
	_session.clear_hover = _hover_preview.clear_hover
	_session.board = %Board
	_session.command_bar = %CommandBar
	_session.hint_label = %HintLabel
	_session.decision_panel = %DecisionPanel
	_session.decision_yes = %DecisionYesButton
	_session.decision_no = %DecisionNoButton
	_session.board_area = %BoardArea
	var encounter: EncounterDef
	var registry := GameState.registry
	var ids: Array[StringName] = party_ids
	# Situation de départ du groupe : PV et ressources de leurs fiches, sauf
	# dans l'histoire (ressources sans repos) et en rejeu (celle du fichier).
	var members: Array[PartyMember] = []
	var step := GameState.current_step()
	_replay = Autoplay.replay
	if _replay != null:
		encounter = registry.encounter(_replay.encounter_id)
		members = _replay.party
		ids = []
		for member in members:
			ids.append(member.id)
	elif not Autoplay.encounter_id.is_empty():
		# Escarmouche lancée depuis la ligne de commande (voir Autoplay).
		encounter = registry.encounter(Autoplay.encounter_id)
		if not Autoplay.party_ids.is_empty():
			ids = Autoplay.party_ids
	elif step != null and step.kind == StoryStep.Kind.ENCOUNTER:
		_story_mode = true
		encounter = step.encounter
		members = GameState.party
		ids = GameState.PARTY_IDS
	else:
		encounter = encounter_override if encounter_override != null else registry.encounter(encounter_id)
	var definitions: Array[CharacterDef] = []
	for id in ids:
		if registry.character(id) != null:
			definitions.append(registry.character(id))
	if (
		encounter == null
		or definitions.size() != ids.size()
		or ids.is_empty()
		or encounter.player_starts.size() < ids.size()
	):
		if _story_mode:
			push_error(
				(
					"Combat : l'étape « %s » n'a pas de rencontre, ou une fiche du groupe est introuvable."
					% GameState.current_step_id
				)
			)
		else:
			push_error(
				(
					"Combat : rencontre « %s » introuvable, sans assez de cases de départ, ou fiche introuvable parmi %s."
					% [encounter_id if Autoplay.encounter_id.is_empty() else Autoplay.encounter_id, ids]
				)
			)
		return
	if not on_story_end.is_valid():
		on_story_end = GameState.finish_step
	var record_choices := dice == null and not Autoplay.enabled and _replay == null
	if dice == null:
		if _replay != null:
			seed_value = _replay.seed_value
		elif Autoplay.enabled:
			seed_value = Autoplay.seed_value
		elif seed_value < 0:
			seed_value = randi()
		dice = Dice.seeded(seed_value)
	# Les vues que l'EventPlayer anime, et les événements que le contrôleur
	# rejoue lui-même (ils changent le déroulé du combat).
	_events.bind_views(_log, _last_roll, _initiative_bar, _board, _tokens_root)
	_events.handle(TurnStartedEvent, _on_turn_started)
	_events.handle(CombatEndedEvent, _on_combat_ended)
	_events.handle(ReadiedEvent, _on_readied)
	_events.handle(ReadyTriggeredEvent, _on_ready_triggered)
	_events.handle(ReadiedTakenEvent, _on_readied_taken)
	_events.view_changed.connect(_refresh)
	_events.knowledge_changed.connect(_on_knowledge_changed)

	# Les monstres étudiés plus tôt dans l'histoire restent connus.
	var known: Array[StringName] = []
	if _story_mode:
		known = GameState.known_monsters
	state = CombatState.create_party(encounter, definitions, members, known)
	_events.setup(state, _tokens, _story_mode)
	# Quand proposer l'Inspiration héroïque : le réglage du joueur, celui de
	# l'enregistrement en rejeu, le réglage par défaut en mode démo (le
	# combat doit rester celui du simulateur).
	if _replay != null:
		state.inspiration_offer = _replay.inspiration_offer
	elif not Autoplay.enabled:
		state.inspiration_offer = Settings.inspiration_offer
	_player = state.party()[0]
	if _replay != null:
		Autoplay.report("rejeu : graine %d, %d choix du joueur." % [_replay.seed_value, _replay.entries.size()])
	if record_choices:
		_record = CombatRecord.new()
		_record.seed_value = seed_value
		_record.encounter_id = encounter.id
		for member in state.party():
			_record.party.append(PartyMember.of(member))
		_record.inspiration_offer = state.inspiration_offer
		_save_record()
	for member in state.party():
		_chosen_weapons[member] = member.melee_weapon()
	_weapon = _chosen_weapons[_player]
	_board.setup(encounter)
	_tooltip = BoardTooltip.new()
	$Hud.add_child(_tooltip)
	_sheet = CombatantSheet.new()
	$Hud.add_child(_sheet)
	_action_tip = BoardTooltip.new()
	$Hud.add_child(_action_tip)
	# Le plateau (un Node2D) suit la place que lui réserve l'interface.
	# Note Godot : `item_rect_changed` est émis quand un Control change de
	# position ou de taille, par exemple quand son conteneur le place. Il ne
	# l'est pas quand seul un conteneur parent bouge : on les écoute tous.
	var area: Node = _board_area
	while area is Control:
		(area as Control).item_rect_changed.connect(_place_board)
		area = area.get_parent()
	_place_board()
	_apply_text_size()
	Settings.large_text_changed.connect(func(_enabled: bool) -> void: _apply_text_size())
	for combatant in state.combatants:
		var token := TokenView.new()
		token.setup(combatant, combatant.position, _board.cell_center(combatant.position))
		_tokens_root.add_child(token)
		_tokens[combatant] = token
		token.exact_hp = Knowledge.shows_exact_hp(state, combatant)
		token.stepped.connect(AudioManager.play.bind(AudioManager.STEP))

	# Note Godot : connecter un signal = s'abonner à un événement (callback).
	_board.cell_clicked.connect(_action_flows.on_cell_clicked)
	_board.cell_hovered.connect(_hover_preview.on_cell_hovered)
	_board.cell_right_clicked.connect(_hover_preview.on_cell_right_clicked)
	_initiative_bar.chip_hovered.connect(_hover_preview.on_chip_hovered)
	_initiative_bar.chip_unhovered.connect(_hover_preview.on_chip_unhovered)
	_initiative_bar.chip_right_clicked.connect(_hover_preview.open_sheet)
	_end_turn_button.pressed.connect(_action_flows.on_end_turn_pressed)
	_command_bar.attack_button.mouse_entered.connect(_action_bar.on_attack_hovered)
	_command_bar.attack_button.mouse_exited.connect(func() -> void: _action_tip.hide_content())
	_command_bar.attack_button.pressed.connect(func() -> void: _action_tip.hide_content())
	_command_bar.flyout_closed.connect(_action_bar.clear_action_preview)
	_replay_button.text = Texts.REPLAY
	_replay_button.pressed.connect(_on_replay_pressed)
	_result_panel.hide()
	_action_bar.build_command_bar()
	_decision_yes.text = "%s (O)" % Texts.YES
	_decision_no.text = "%s (N)" % Texts.NO
	_decision_yes.shortcut = ActionBar.key_shortcut(KEY_O)
	_decision_no.shortcut = ActionBar.key_shortcut(KEY_N)
	_decision_yes.pressed.connect(func() -> void: decision_answered.emit(true))
	_decision_no.pressed.connect(func() -> void: decision_answered.emit(false))
	_decision_panel.hide()

	_start_combat()


func _input(event: InputEvent) -> void:
	if not _awaiting_step:
		return
	var click := (
		event is InputEventMouseButton
		and (event as InputEventMouseButton).pressed
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	)
	var key := (
		event is InputEventKey
		and (event as InputEventKey).pressed
		and not (event as InputEventKey).echo
		and ((event as InputEventKey).keycode == KEY_SPACE or (event as InputEventKey).keycode == KEY_ENTER)
	)
	if click or key:
		get_viewport().set_input_as_handled()
		step_continued.emit()


func _unhandled_input(event: InputEvent) -> void:
	# Alt maintenu : vue tactique, tant que la touche reste enfoncée.
	if event.is_action("tactical_view") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_hover_preview.set_tactical(event.is_pressed())
		return
	if event.is_action_pressed("end_turn"):
		get_viewport().set_input_as_handled()
		_action_flows.on_end_turn_pressed()


# Note Godot : _notification reçoit les avis du moteur. Si la fenêtre perd le
# focus (Alt+Tab), on ne recevra pas le relâchement d'Alt : on éteint la vue.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _tactical:
		_hover_preview.set_tactical(false)


# --- Déroulement -------------------------------------------------------------


func _start_combat() -> void:
	AudioManager.play_music(AudioManager.COMBAT_MUSIC)
	_busy = true
	await _play(state.start(dice))
	# Alert : l'échange d'initiative se décide avant le premier tour.
	await _resolve_decisions()
	_busy = false
	await _continue()


## Après chaque action : fin de combat, tour de l'IA, rejeu, tour d'un
## personnage inconscient, ou main au joueur. En rejeu, la fin du tour d'un
## inconscient est lue dans l'enregistrement, qui l'a notée comme un choix.
func _continue() -> void:
	_refresh()
	if state.is_over:
		_show_result()
	elif state.active().side == Combatant.Side.ENEMY:
		await _play_enemy_turn()
	elif _replay != null:
		await _play_replay_turn()
	elif state.active().is_down():
		await _play_unconscious_turn()
	elif Autoplay.enabled:
		# Mode démo : l'IA joue aussi les personnages joueurs.
		await _play_ai_turn()


## L'IA choisit une action à la fois, jusqu'à finir son tour.
func _play_enemy_turn() -> void:
	_set_hint(Texts.ENEMY_TURN)
	await _play_ai_turn()


## Tour joué par l'IA : celui d'un ennemi, ou d'un personnage joueur en mode
## démo.
func _play_ai_turn() -> void:
	_busy = true
	_refresh()
	var actor := state.active()
	for i in EnemyAI.MAX_ACTIONS_PER_TURN:
		if state.is_over or state.active() != actor:
			break
		await _enemy_pause()
		var action := EnemyAI.next_action(state, actor)
		var reason := action.validate(state)
		if not reason.is_empty():
			push_error("IA : action refusée (%s), fin du tour." % reason)
			action = EndTurnAction.new(actor)
		await _play(action.execute(state, dice))
		await _resolve_decisions()
	_busy = false
	_set_hint("")
	await _continue()


## Rejeu : les choix du joueur sont lus dans l'enregistrement, un à un.
func _play_replay_turn() -> void:
	_busy = true
	var actor := state.active()
	while not state.is_over and state.active() == actor:
		await _wait(enemy_action_delay)
		var action := _next_replay_action()
		if action == null:
			_busy = false
			_stop_replay()
			return
		await _play(action.execute(state, dice))
		await _resolve_decisions()
	_busy = false
	await _continue()


## Prochain choix enregistré, prêt à jouer, ou `null` si l'enregistrement
## est fini ou ne correspond plus au combat (règles ou IA modifiées).
func _next_replay_action() -> Action:
	if _replay_index >= _replay.entries.size():
		Autoplay.report("rejeu : fin de l'enregistrement avant la fin du combat.")
		return null
	var entry := _replay.entries[_replay_index]
	_replay_index += 1
	var deciding := state.pending.decider if state.pending != null else state.active()
	var action := CombatRecord.decode(entry, deciding, state)
	var reason := "choix illisible" if action == null else Texts.reason(action.validate(state))
	if action == null or not action.validate(state).is_empty():
		Autoplay.report("rejeu : le choix %d (%s) ne correspond plus au combat : %s." % [_replay_index, entry, reason])
		return null
	return action


## Arrête un rejeu qui ne peut pas continuer, puis quitte.
func _stop_replay() -> void:
	Autoplay.report("rejeu : arrêté.")
	Autoplay.later(self, AudioManager.quit_game, end_delay)


## Note le choix du joueur dans l'enregistrement, et l'écrit aussitôt : il
## reste exploitable même si le jeu est quitté en plein combat.
func _remember(action: Action) -> void:
	if _record == null:
		return
	_record.entries.append(CombatRecord.encode(action))
	_save_record()


func _save_record() -> void:
	DirAccess.make_dir_recursive_absolute(record_path.get_base_dir())
	var file := FileAccess.open(record_path, FileAccess.WRITE)
	if file == null:
		push_error("Enregistrement du combat impossible (%s)." % error_string(FileAccess.get_open_error()))
		return
	file.store_string(_record.to_json())


## Inconscient, un personnage joueur ne peut rien faire : son jet contre la
## mort a déjà eu lieu au début du tour, qui se termine tout seul.
func _play_unconscious_turn() -> void:
	_busy = true
	_set_hint(Texts.UNCONSCIOUS_TURN)
	await _wait(enemy_action_delay)
	_busy = false
	await _perform(EndTurnAction.new(state.active()))


## Tant qu'une décision est en attente : le joueur choisit si elle le
## concerne, l'IA sinon. Une réponse peut en ouvrir une autre (attaque
## d'opportunité ratée, puis relance), d'où la boucle.
func _resolve_decisions() -> void:
	while state.pending != null and not state.is_over:
		var decision := state.pending
		var answer: Action
		var players_choice := decision.decider.side == Combatant.Side.PLAYER
		if players_choice and _replay != null:
			await _wait(enemy_action_delay)
			answer = _next_replay_action()
			if answer == null:
				_stop_replay()
				return
		elif players_choice and not Autoplay.enabled:
			# Réglage « toujours » ou « jamais » : réponse sans question.
			answer = _automatic_answer(decision)
			if answer == null:
				answer = await _ask_player(decision)
			_remember(answer)
		else:
			await _wait(enemy_action_delay)
			answer = EnemyAI.decide(state)
		await _play(answer.execute(state, dice))


## Réponse donnée sans question, selon les réglages « Choix en combat »
## (voir Settings), ou `null` s'il faut demander.
func _automatic_answer(decision: PendingDecision) -> Action:
	var decider := decision.decider
	if decision is LuckWindow:
		match Settings.choice(Settings.HALFLING_LUCK):
			Settings.Choice.ALWAYS:
				return UseLuckAction.new(decider)
			Settings.Choice.NEVER:
				return DeclineLuckAction.new(decider)
	elif decision is SavageAttackerWindow:
		if Settings.choice(Settings.SAVAGE_ATTACKER) != Settings.Choice.ASK:
			return KeepDamageRollAction.new(decider, (decision as SavageAttackerWindow).best_index())
	elif decision is ReactionWindow:
		match Settings.choice(Settings.OPPORTUNITY_ATTACK):
			Settings.Choice.ALWAYS:
				return OpportunityAttackAction.new(decider)
			Settings.Choice.NEVER:
				return DeclineReactionAction.new(decider)
	return null


## Pose au joueur la question qui correspond à la décision, et renvoie
## l'action qui traduit sa réponse. La question nomme le personnage qui
## décide quand le groupe en compte plusieurs.
func _ask_player(decision: PendingDecision) -> Action:
	var decider := decision.decider
	var prefix := "%s : " % decider.display_name if state.party().size() > 1 else ""
	if decision is InitiativeSwapWindow:
		# Avant le premier tour : on montre la fiche de celui qui décide. Un
		# allié à la fois, dans l'ordre d'initiative.
		if decider != _player:
			_command(decider)
		_refresh()
		for ally in (decision as InitiativeSwapWindow).allies:
			if await _ask(prefix + Texts.initiative_swap_prompt(decider, ally, state)):
				return SwapInitiativeAction.new(decider, ally)
		return DeclineSwapAction.new(decider)
	if decision is InitiativeTieWindow:
		var tie := decision as InitiativeTieWindow
		var names: PackedStringArray = []
		for combatant in tie.tied:
			names.append(combatant.display_name)
		var first := await _ask_choice(Texts.initiative_tie_prompt(tie, state), names)
		return OrderInitiativeAction.new(decider, tie.tied[maxi(first, 0)])
	if decision is LuckWindow:
		if await _ask(prefix + Texts.luck_prompt((decision as LuckWindow).test)):
			return UseLuckAction.new(decider)
		return DeclineLuckAction.new(decider)
	if decision is InspirationWindow:
		var window := decision as InspirationWindow
		var question := (
			Texts.inspiration_prompt(window.test)
			if window.test != null
			else Texts.damage_inspiration_prompt(window.damage)
		)
		if await _ask(prefix + question):
			return UseInspirationAction.new(decider)
		return DeclineInspirationAction.new(decider)
	if decision is SavageAttackerWindow:
		var savage := decision as SavageAttackerWindow
		var rolls: PackedStringArray = [Texts.damage_choice(savage.rolls[0]), Texts.damage_choice(savage.rolls[1])]
		var kept := await _ask_choice(prefix + Texts.savage_attacker_prompt(savage), rolls)
		return KeepDamageRollAction.new(decider, maxi(kept, 0))
	if decision is ReadyWindow:
		return await _ask_readied(decision as ReadyWindow, prefix)
	if decision is ShoveWindow:
		var options: PackedStringArray = [Texts.SHOVE_PUSH, Texts.SHOVE_PRONE]
		var picked := await _ask_choice(prefix + Texts.shove_prompt(decision as ShoveWindow), options)
		return ChooseShoveAction.new(decider, picked == 0)
	# Attaque d'opportunité : une arme en main, la frappe à mains nues, ou
	# Agripper et Pousser quand ils sont possibles ; ou ne pas réagir.
	var mover := (decision as ReactionWindow).mover
	var answers: Array[Action] = []
	var labels: PackedStringArray = []
	for weapon in OpportunityAttacks.opportunity_weapons(state, decider):
		answers.append(OpportunityAttackAction.new(decider, weapon))
		labels.append(Texts.reaction_option(weapon))
	for mode: UnarmedStrikeAction.Mode in [UnarmedStrikeAction.Mode.GRAPPLE, UnarmedStrikeAction.Mode.SHOVE]:
		var strike := UnarmedStrikeAction.reaction(decider, mode)
		if strike.validate(state).is_empty():
			answers.append(strike)
			labels.append(Texts.UNARMED_MODE_NAMES[ActionBar.UNARMED_MODES[mode + 1]])
	var picked_answer := await _ask_choice(prefix + Texts.reaction_weapon_prompt(mover), labels, true)
	if picked_answer < 0:
		return DeclineReactionAction.new(decider)
	return answers[picked_answer]


func _on_readied(event: ReadiedEvent) -> void:
	_log.add_line(Texts.readied_line(event))
	_refresh()


func _on_ready_triggered(event: ReadyTriggeredEvent) -> void:
	_log.add_line(Texts.ready_triggered_line(event), EventPlayer.LOG_MUTED_COLOR)


func _on_readied_taken(event: ReadiedTakenEvent) -> void:
	_log.add_line(Texts.readied_taken_line(event))


## Le déclencheur d'une action préparée : jouer la réponse, ou laisser
## passer. Selon la réponse, il faut aussi une case (déplacement), une
## créature (Aider) ou un geste (Interagir). Sans réponse possible, on laisse
## passer sans demander.
func _ask_readied(window: ReadyWindow, prefix: String) -> Action:
	var readier := window.decider
	var plan := window.plan
	var decline := DeclineReadiedAction.new(readier)
	var question := prefix + Texts.ready_prompt(window)
	match plan.response:
		MagicAction.ID:
			if not await _ask(question):
				return decline
			var darts := await _pick_readied_darts(readier, plan.charges)
			if darts.is_empty():
				return decline
			var release := MagicAction.new(readier, plan.item, plan.charges, darts)
			release.readied = true
			return TriggerReadiedAction.new(readier, release)
		ReadyAction.MOVE, StandardAction.DASH, StandardAction.DISENGAGE:
			if state.speed_in_squares(readier) <= 0 or not await _ask(question):
				return decline
			var disengage := plan.response == StandardAction.DISENGAGE
			while true:
				var cell := await _pick_ready_cell(readier)
				if cell == BoardView.NO_CELL:
					return decline
				var move := TriggerReadiedAction.new(readier, MoveAction.readied_move(readier, cell, disengage))
				if move.validate(state).is_empty():
					return move
				_set_hint(Texts.READY_CELL_REFUSED, true)
		HelpAction.ID, StudyAction.ID, InfluenceAction.ID, InteractAction.ID:
			var answers: Array[Action] = []
			var labels: PackedStringArray = []
			for response in _readied_choices(readier, plan.response):
				var answer := TriggerReadiedAction.new(readier, response)
				if answer.validate(state).is_empty():
					answers.append(answer)
					labels.append(_readied_choice_label(response))
			if answers.is_empty():
				return decline
			var picked := await _ask_choice(question, labels, true)
			return answers[picked] if picked >= 0 else decline
	var single := TriggerReadiedAction.new(readier, _readied_response(readier, window))
	if not single.validate(state).is_empty() or not await _ask(question):
		return decline
	return single


## La réponse préparée, en action concrète (sauf celles qui demandent un
## choix : déplacement, Aider, Interagir).
func _readied_response(readier: Combatant, window: ReadyWindow) -> Action:
	var plan := window.plan
	var response: Action
	match plan.response:
		ReadyAction.ATTACK:
			if plan.is_grapple_or_shove():
				var mode := (
					UnarmedStrikeAction.Mode.GRAPPLE
					if plan.unarmed_mode == UnarmedStrikeAction.GRAPPLE_ID
					else UnarmedStrikeAction.Mode.SHOVE
				)
				response = UnarmedStrikeAction.new(readier, window.trigger, mode)
			else:
				response = AttackAction.new(readier, window.trigger, plan.weapon)
		StandardAction.DODGE:
			response = StandardAction.new(readier, StandardAction.DODGE)
		SearchAction.ID:
			response = SearchAction.new(readier)
		HideAction.ID:
			response = HideAction.new(readier)
		_:
			response = EscapeGrappleAction.new(readier)
	response.readied = true
	return response


## Nom d'une réponse préparée à choisir : la créature aidée ou étudiée, ou
## le geste.
static func _readied_choice_label(response: Action) -> String:
	if response is HelpAction:
		return (response as HelpAction).target.display_name
	if response is StudyAction:
		return (response as StudyAction).target.display_name
	if response is InfluenceAction:
		var influence := response as InfluenceAction
		return "%s : %s" % [Texts.INFLUENCE_OPTIONS[influence.skill], influence.target.display_name]
	return Texts.hand_step_option((response as InteractAction).step)


## Réponses possibles d'Aider ou d'Étudier (une par créature) ou
## d'Interagir (un geste par arme), marquées `readied`.
func _readied_choices(readier: Combatant, response_id: StringName) -> Array[Action]:
	var found: Array[Action] = []
	if response_id == HelpAction.ID:
		for combatant in state.combatants:
			if combatant != readier:
				found.append(HelpAction.new(readier, combatant))
	elif response_id == StudyAction.ID:
		for combatant in state.combatants:
			if combatant != readier:
				found.append(StudyAction.new(readier, combatant))
	elif response_id == InfluenceAction.ID:
		for combatant in state.combatants:
			for skill in InfluenceAction.SKILLS:
				if combatant != readier:
					found.append(InfluenceAction.new(readier, combatant, skill))
	else:
		for weapon in readier.weapons:
			found.append(InteractAction.draw(readier, weapon))
			found.append(InteractAction.stow(readier, weapon))
		for item in GroundItems.items_in_reach(state, readier):
			found.append(InteractAction.pick_up(readier, item.weapon.id, item.cell))
	for action in found:
		action.readied = true
	return found


## Attend la case d'un déplacement préparé : les cases à portée de sa
## vitesse s'allument ; clic gauche pour choisir, clic droit pour rester.
func _pick_ready_cell(readier: Combatant) -> Vector2i:
	_picking_ready_cell = true
	_action_tip.hide_content()
	_board.reachable = Movement.reachable_from(state, readier, readier.position, state.speed_in_squares(readier))
	_set_hint(Texts.READY_CELL_HINT)
	var cell: Vector2i = await ready_cell_picked
	_picking_ready_cell = false
	_board.reachable = {}
	_set_hint("")
	return cell


## Sort préparé, au déclencheur : une cible par fléchette, d'un clic sur le
## plateau. Clic droit : garder le sort (liste vide).
func _pick_readied_darts(readier: Combatant, charges: int) -> Array[Combatant]:
	var darts := MagicAction.darts_for(charges)
	var targets: Array[Combatant] = []
	_picking_ready_cell = true
	_action_tip.hide_content()
	var candidates: Array[Combatant] = []
	for combatant in state.combatants:
		if combatant != readier and MagicAction.can_target(state, readier, combatant).is_empty():
			candidates.append(combatant)
	_board.ring_cells = _action_bar.token_cells(candidates)
	while targets.size() < darts:
		_set_hint(Texts.readied_magic_hint(targets, darts))
		var cell: Vector2i = await ready_cell_picked
		if cell == BoardView.NO_CELL:
			targets.clear()
			break
		var target := state.combatant_at(cell)
		if target != null and candidates.has(target):
			targets.append(target)
	_picking_ready_cell = false
	_board.ring_cells = []
	_set_hint("")
	return targets


## Affiche une question avec une réponse par option (touches 1, 2…), plus
## « Non » (N) si `can_decline`. Renvoie l'indice choisi, -1 pour « Non ».
func _ask_choice(question: String, options: PackedStringArray, can_decline: bool = false) -> int:
	# Pendant la question, la barre d'actions est grisée : ses touches 1, 2…
	# sont celles des réponses.
	var was_busy := _busy
	_busy = true
	_refresh()
	_decision_question.text = question
	_decision_yes.hide()
	_decision_no.visible = can_decline
	var buttons: Array[Button] = []
	for i in options.size():
		var button := Button.new()
		button.text = "%s (%d)" % [options[i], i + 1]
		button.custom_minimum_size = Vector2(120, 44)
		if i < CHOICE_KEYS.size():
			button.shortcut = ActionBar.key_shortcut(CHOICE_KEYS[i])
		else:
			button.text = options[i]
		button.pressed.connect(func() -> void: choice_made.emit(i))
		_decision_yes.get_parent().add_child(button)
		_decision_yes.get_parent().move_child(button, i)
		buttons.append(button)
	var on_no := func(_accepted: bool) -> void: choice_made.emit(-1)
	if can_decline:
		decision_answered.connect(on_no)
	_decision_panel.show()
	buttons[0].grab_focus()
	var picked: int = await choice_made
	if can_decline:
		decision_answered.disconnect(on_no)
	for button in buttons:
		button.queue_free()
	_decision_yes.show()
	_decision_no.show()
	_decision_panel.hide()
	_busy = was_busy
	_refresh()
	return picked


## Affiche une question Oui / Non et attend la réponse du joueur.
func _ask(question: String) -> bool:
	_decision_question.text = question
	_decision_panel.show()
	_decision_yes.grab_focus()
	# Note GDScript : `await` sur un signal attend son émission et renvoie
	# ses arguments (ici le booléen de la réponse).
	var accepted: bool = await decision_answered
	_decision_panel.hide()
	return accepted


## Le joueur tente une action : refusée avec sa raison, ou jouée.
func _perform(action: Action) -> void:
	var reason := action.validate(state)
	if not reason.is_empty():
		_set_hint(Texts.reason(reason), true)
		AudioManager.play(AudioManager.REFUSED)
		return
	_busy = true
	_hover_preview.clear_hover()
	_refresh()
	if action.actor.side == Combatant.Side.PLAYER:
		_remember(action)
	await _play(action.execute(state, dice))
	await _resolve_decisions()
	_busy = false
	await _continue()


## Rejoue les événements du moteur, dans l'ordre (voir EventPlayer).
func _play(events: Array[CombatEvent]) -> void:
	await _events.play(events)


# --- Rejeu des événements ----------------------------------------------------


func _on_turn_started(event: TurnStartedEvent) -> void:
	_help_armed = false
	_magic_charges = 0
	_study_armed = false
	_influence_armed = false
	if event.round != _logged_round:
		_logged_round = event.round
		_log.add_header(Texts.round_header(event.round))
	_log.add_line(Texts.turn_line(event), EventPlayer.LOG_TURN_COLOR)
	for combatant: Combatant in _tokens:
		_tokens[combatant].is_active = combatant == event.combatant
	if event.combatant.side == Combatant.Side.PLAYER and event.combatant != _player:
		_command(event.combatant)
	_refresh()


## Passe la main à un autre personnage joueur : ses armes et ses actions
## remplacent celles du précédent, qui garde l'arme qu'il avait choisie.
func _command(member: Combatant) -> void:
	_chosen_weapons[_player] = _weapon
	_chosen_unarmed[_player] = _unarmed_mode
	_player = member
	_weapon = _chosen_weapons[member]
	_unarmed_mode = _chosen_unarmed.get(member, WeaponDef.UNARMED_STRIKE)
	_action_bar.build_command_bar()


## Option « Assommer » du volet Attaque : une intention, enregistrée comme
## un choix. Bascule l'intention du personnage (action gratuite).
func _on_knock_out_pressed() -> void:
	if _action_flows.is_player_turn():
		_perform(SetLethalAction.new(_player, not _player.lethal))


func _on_combat_ended(event: CombatEndedEvent) -> void:
	if Autoplay.enabled:
		var standings: Array[String] = []
		for combatant in state.combatants:
			standings.append("%s %d / %d PV" % [combatant.display_name, combatant.hp, combatant.definition.max_hp])
		(
			Autoplay
			. report(
				(
					"Résumé : %s au round %d, %s."
					% [
						(Texts.VICTORY if event.winner == Combatant.Side.PLAYER else Texts.DEFEAT).to_lower(),
						state.round,
						", ".join(standings),
					]
				)
			)
		)
	if _record != null:
		_record.outcome = CombatRecord.outcome_of(state)
		_save_record()
	if _replay != null:
		_check_replay_outcome()
	_log.add_line(Texts.end_line(event.winner), EventPlayer.LOG_TURN_COLOR)
	AudioManager.play_jingle(
		AudioManager.VICTORY_JINGLE if event.winner == Combatant.Side.PLAYER else AudioManager.DEFEAT_JINGLE
	)
	combat_finished.emit(event.winner)


# --- Saisie du joueur ----------------------------------------------------------


## Un type de monstre vient d'être étudié : ses PV s'affichent en chiffres
## partout.
func _on_knowledge_changed() -> void:
	for combatant: Combatant in _tokens:
		_tokens[combatant].exact_hp = Knowledge.shows_exact_hp(state, combatant)
	if state != null:
		_initiative_bar.refresh(state, _player)
		_hover_preview.on_cell_hovered(_hovered_cell)
		if _tactical:
			_hover_preview.set_tactical(true)


# --- Affichage -----------------------------------------------------------------


func _refresh() -> void:
	# Une arme ramassée rejoint le volet Attaque : on reconstruit la barre.
	if _weapon_buttons.size() != _action_bar.attack_weapons().size():
		_action_bar.build_command_bar()
	_panel.refresh(_player, state)
	_initiative_bar.refresh(state, _player)
	for combatant: Combatant in _tokens:
		_tokens[combatant].conditions = Effects.effects_on(state, combatant)
	_spread_shared_tokens()

	var player_turn := _action_flows.is_player_turn()
	var reachable: Dictionary[Vector2i, int] = {}
	if player_turn:
		reachable = Movement.reachable_cells(state)
	_board.reachable = reachable
	var attackable: Array[Vector2i] = []
	if player_turn:
		for enemy in state.living_enemies_of(_player):
			var cell := _tokens[enemy].cell
			var action := _action_flows.action_for_cell(cell)
			if (action is AttackAction or action is UnarmedStrikeAction) and action.validate(state).is_empty():
				attackable.append(cell)
	_board.attackable = attackable

	# Barre d'actions : grisée si l'action est impossible, avec la raison.
	for id: StringName in _action_buttons:
		var button := _action_buttons[id]
		var action: Action = _action_factories[id].call()
		var reason := action.validate(state)
		button.disabled = not player_turn or not reason.is_empty()

	# Armes au sol, sur le plateau.
	var ground_map: Dictionary[Vector2i, Array] = {}
	for item in state.ground:
		if not ground_map.has(item.cell):
			ground_map[item.cell] = []
		ground_map[item.cell].append(item.weapon.id)
	_board.ground_items = ground_map

	# Armes : plus de javelots, on revient à l'arme de corps à corps.
	if _weapon == null or not AttackAction.weapon_available(state, _player, _weapon):
		_weapon = _player.melee_weapon()
		if _weapon == null:
			for weapon in _player.weapons:
				if AttackAction.weapon_available(state, _player, weapon):
					_weapon = weapon
					break
	for weapon: WeaponDef in _weapon_buttons:
		var button := _weapon_buttons[weapon]
		button.text = Texts.weapon_button(_player, weapon)
		button.set_pressed_no_signal(weapon == _weapon)
		button.disabled = not AttackAction.weapon_available(state, _player, weapon)
	for mode: StringName in _unarmed_buttons:
		_unarmed_buttons[mode].set_pressed_no_signal(_weapon.is_unarmed() and _unarmed_mode == mode)
	var attack_name: String = (
		Texts.UNARMED_MODE_NAMES[_unarmed_mode] if _weapon.is_unarmed() else Texts.weapon_button(_player, _weapon)
	)
	_command_bar.attack_button.text = Texts.attack_button(attack_name)
	var attack_icon := _unarmed_mode if _weapon.is_unarmed() else _weapon.id
	_command_bar.attack_button.icon = Icons.of(attack_icon) if Icons.has_icon(attack_icon) else null
	# Assommer : la case suit l'intention ; le bouton Attaque la rappelle.
	_knock_out_button.set_pressed_no_signal(not _player.lethal)
	_knock_out_button.disabled = (
		not player_turn or not SetLethalAction.new(_player, not _player.lethal).validate(state).is_empty()
	)
	_command_bar.set_attack_note(Texts.KNOCK_OUT if not _player.lethal else "")
	# Actions de situation : seulement quand elles servent.
	for id in ActionBar.SITUATIONAL_ACTIONS:
		_action_buttons[id].visible = SituationalActions.applies(state, _player, id)
	_command_bar.fit()

	# Bouton « Fin de tour » grisé hors du tour du joueur, avec la raison.
	var end_turn_reason := EndTurnAction.new(_player).validate(state)
	_end_turn_button.disabled = _busy or not end_turn_reason.is_empty()
	_end_turn_button.tooltip_text = Texts.reason(end_turn_reason) if not end_turn_reason.is_empty() else ""

	# La bulle et les aperçus suivent le nouvel état.
	_hover_preview.on_cell_hovered(_hovered_cell)
	if not _hovered_action.is_empty() and is_instance_valid(_hovered_action_button):
		_action_bar.show_action_preview()
	if _tactical:
		_hover_preview.set_tactical(true)

	# Plus rien à faire : le bouton pulse pour inviter à finir le tour.
	var nothing_left := player_turn and state.action_used and state.movement_left == 0 and attackable.is_empty()
	_set_pulse(nothing_left)
	if nothing_left:
		_set_hint(Texts.NOTHING_LEFT)


## Deux combattants sur la même case (l'un arrêté dans la case de l'autre) :
## leurs pions sont décalés de part et d'autre du centre.
func _spread_shared_tokens() -> void:
	for combatant: Combatant in _tokens:
		var token := _tokens[combatant]
		if combatant.is_dead or token.cell != combatant.position:
			continue
		var center := _board.cell_center(token.cell)
		var sharing := Movement.sharing_cell(state, combatant)
		if sharing.is_empty():
			if token.position.distance_to(center) < BoardView.CELL_SIZE / 2.0:
				token.position = center
			continue
		var side := -1.0 if state.combatants.find(combatant) < state.combatants.find(sharing[0]) else 1.0
		token.position = center + Vector2(side * BoardView.CELL_SIZE * 0.22, 0)


func _place_board() -> void:
	_board.position = _board_area.global_position
	_events.board_origin = _board.position
	if _tooltip != null:
		_tooltip.bounds = _board_area.get_global_rect()


## Fin d'un rejeu : le résultat est-il celui de l'enregistrement ? Puis on
## quitte.
func _check_replay_outcome() -> void:
	var outcome := CombatRecord.outcome_of(state)
	if _replay.outcome.is_empty():
		Autoplay.report("rejeu : combat terminé (l'enregistrement n'avait pas de résultat).")
	elif outcome == _replay.outcome:
		Autoplay.report("rejeu : conforme, même résultat que l'enregistrement.")
	else:
		Autoplay.report("rejeu : DIFFÉRENT de l'enregistrement (%s attendu, %s obtenu)." % [_replay.outcome, outcome])
	Autoplay.later(self, AudioManager.quit_game, end_delay + 1.0)


## Ligne d'aide sous le plateau : seulement ce qui sert sur le moment (un
## mode en cours, le tour adverse, un refus…). `warning` : un refus, en
## rouge, qui s'efface de lui-même au bout de HINT_WARNING_SECONDS.
func _set_hint(text: String, warning: bool = false) -> void:
	_hint_label.text = text
	_hint_serial += 1
	_hint_warning = warning
	if not warning:
		_hint_label.remove_theme_color_override(&"font_color")
		return
	_hint_label.add_theme_color_override(&"font_color", Palette.DANGER)
	var serial := _hint_serial
	# Note Godot : create_timer(durée, false) : le minuteur s'arrête pendant
	# la pause.
	await get_tree().create_timer(HINT_WARNING_SECONDS, false).timeout
	if serial == _hint_serial and is_inside_tree():
		_set_hint(_idle_hint())


## Aide au repos, pendant son tour : après le combat, stabiliser ; pendant
## les HINT_GESTURE_ROUNDS premiers rounds, le rappel des gestes (ensuite,
## il est dans le menu Pause, page « Commandes ») ; sinon rien.
func _idle_hint() -> String:
	if state == null or not _action_flows.is_player_turn():
		return ""
	if state.aftermath:
		return Texts.AFTERMATH_HINT
	return Texts.TACTICAL_HINT if state.round <= HINT_GESTURE_ROUNDS else ""


func _apply_text_size() -> void:
	# Deux lignes au plus, dans une hauteur fixe : la mise en page ne bouge
	# pas quand un message est plus long.
	_hint_label.add_theme_font_size_override(&"font_size", Settings.font_size(16, 17))


func _set_pulse(enabled: bool) -> void:
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	_end_turn_button.modulate = Color.WHITE
	if enabled:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(_end_turn_button, "modulate", Color(1.4, 1.25, 0.6), 0.5)
		_pulse.tween_property(_end_turn_button, "modulate", Color.WHITE, 0.5)


func _show_result() -> void:
	if _story_mode:
		await _leave_combat()
		return
	_set_pulse(false)
	var nothing: Dictionary[Vector2i, int] = {}
	_board.reachable = nothing
	_board.attackable = []
	_result_label.text = Texts.VICTORY if state.winner == Combatant.Side.PLAYER else Texts.DEFEAT
	_result_panel.show()
	_replay_button.grab_focus()
	if Autoplay.enabled:
		# Escarmouche en mode démo : rien d'autre à jouer.
		Autoplay.later(self, AudioManager.quit_game, end_delay)


## Dans l'histoire : victoire → étape suivante, défaite → écran de défaite.
func _leave_combat() -> void:
	_set_pulse(false)
	await _wait(end_delay)
	if state.winner == Combatant.Side.PLAYER:
		on_story_end.call(GameState.Outcome.VICTORY, state.party())
	else:
		var nobody: Array[Combatant] = []
		on_story_end.call(GameState.Outcome.DEFEAT, nobody)


func _on_replay_pressed() -> void:
	SceneRouter.go_to(SceneRouter.COMBAT)


## Attend `seconds` secondes de jeu.
##
## Note Godot : un Tween créé par ce nœud lui est lié. Il s'arrête pendant la
## pause comme le reste de la scène, et disparaît avec elle : si le joueur
## quitte le combat pendant l'attente, la suite de la fonction ne reprend
## jamais sur un nœud détruit. Un timer de SceneTree, lui, continuerait.
## Pause avant une action de l'IA, au rythme de la vitesse des combats
## (Settings.pace) ; en Pas à pas, elle attend aussi un clic ou Espace.
## Sans délai (tests), ni pause ni attente.
func _enemy_pause() -> void:
	if enemy_action_delay <= 0.0:
		return
	await _wait(enemy_action_delay * Settings.pace())
	if Settings.is_step_by_step() and not Autoplay.enabled and _replay == null:
		var hint := _hint_label.text
		_awaiting_step = true
		_set_hint(Texts.STEP_HINT)
		await step_continued
		_awaiting_step = false
		_set_hint(hint)


func _wait(seconds: float) -> void:
	if seconds <= 0.0:
		return
	await create_tween().tween_interval(seconds).finished


## L'action que propose le bouton `id` (voir _action_factories).
func _action_from_factory(id: StringName) -> Action:
	return _action_factories[id].call()
