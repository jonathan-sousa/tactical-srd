## Chef d'orchestre de la scène de combat.
##
## Il traduit les clics en actions, les fait valider et exécuter par le
## moteur (rules/), puis rejoue les événements renvoyés : journal, animations,
## rafraîchissement des vues. Il ne calcule jamais une règle lui-même.
##
## Dans l'histoire, la rencontre vient de l'étape courante (GameState). La
## scène se lance aussi seule (F6 dans l'éditeur) avec la rencontre et le
## personnage indiqués dans l'inspecteur.
class_name CombatController
extends Node

## Émis quand le joueur répond à une question (réaction, relance).
signal decision_answered(accepted: bool)
## Émis quand le joueur choisit une réponse parmi plusieurs (arme, jet…).
signal choice_made(index: int)
## Émis quand le joueur choisit la case d'un déplacement préparé
## (CombatState.NO_CELL : il reste où il est).
signal ready_cell_picked(cell: Vector2i)

## Pas à pas : un clic ou Espace fait jouer l'action adverse suivante.
signal step_continued

# Note Godot : @export rend la variable réglable dans l'inspecteur, pour
# chaque instance de la scène.
@export var encounter_id: StringName = &"goblin_ambush"
## Fiches du groupe, dans l'ordre des cases de départ de la rencontre.
@export var party_ids: Array[StringName] = [&"fighter_lvl1"]
## Pause avant chaque action de l'adversaire, en secondes.
@export var enemy_action_delay := 0.45

## Pause avant de quitter le combat, le temps de lire la dernière ligne.
@export var end_delay := 1.5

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
## Ce qui se passe quand le combat demandé ne peut pas se monter (rencontre
## ou fiche introuvable), reçoit le CombatSetup. Par défaut, un rejeu ou une
## escarmouche de la ligne de commande quitte le jeu avec le code 1, sans
## quoi le processus ne finirait jamais ; les tests le remplacent.
var on_invalid_setup: Callable
## État partagé avec les composants de la scène (voir CombatSession). En
## lecture seule : la scène le crée et le garde.
var session: CombatSession:
	get:
		return _session
## Pas à pas : une action adverse attend le clic ou Espace du joueur (en
## lecture, pour les tests).
var awaiting_step: bool:
	get:
		return _awaiting_step

## État partagé avec les composants de la scène (voir CombatSession).
var _session := CombatSession.new()
## Pas à pas : une action adverse attend le clic ou Espace du joueur.
var _awaiting_step := false

## Vrai quand le combat fait partie de l'histoire (et non lancé seul).
var _story_mode := false
## Enregistrement du combat en cours, ou `null` (démo, rejeu, dés truqués).
var _record: CombatRecord
## Rejeu : l'enregistrement à rejouer et le prochain choix à lire.
var _replay: CombatRecord
var _replay_index := 0
## Arme et option à mains nues choisies par chaque personnage : il les
## retrouve quand il reprend la main (voir take_command).
var _chosen_weapons: Dictionary[Combatant, WeaponDef] = {}
var _chosen_unarmed: Dictionary[Combatant, StringName] = {}
## Dernier round annoncé dans le journal.
var _logged_round := 0

# Note Godot : `%Nom` retrouve un nœud marqué « nom unique » dans la scène,
# sans dépendre de son chemin exact. @onready attend que la scène soit prête.
## Lecture des événements du moteur (journal, pions, textes flottants).
@onready var _event_player: EventPlayer = %EventPlayer
## Voir CombatHud.
@onready var _combat_hud: CombatHud = %CombatHud
## Voir DecisionPrompt.
@onready var _decision_prompt: DecisionPrompt = %DecisionPrompt
## Voir ActionFlows.
@onready var _action_flows: ActionFlows = %ActionFlows
## Voir ActionBar.
@onready var _action_bar: ActionBar = %ActionBar
## Voir HoverPreview.
@onready var _hover_preview: HoverPreview = %HoverPreview
@onready var _tokens: Node2D = %Tokens

@onready var _last_roll_panel: LastRollPanel = %LastRollPanel

@onready var _combat_log: CombatLog = %CombatLog

@onready var _result_panel: PanelContainer = %ResultPanel
@onready var _result_label: Label = %ResultLabel
@onready var _replay_button: Button = %ReplayButton


## Branche les composants de la scène (nœuds enfants à nom unique) : les
## vues communes, l'état partagé (CombatSession) et les signaux relayés. Les
## composants se connaissent déjà entre eux : leurs références sont réglées
## dans combat.tscn. Faux si un composant manque : la scène ne se lance pas.
func _wire_components() -> bool:
	# Une scène mal montée échoue ici, tout de suite, plutôt qu'au premier
	# clic (assert disparaît des exports : push_error reste).
	for component: Node in [_event_player, _combat_hud, _decision_prompt, _action_flows, _action_bar, _hover_preview]:
		if component == null:
			push_error("Scène de combat : un composant manque.")
			return false
	# Les références entre composants, réglées dans combat.tscn : un nœud
	# renommé les laisse vides sans autre message.
	var references: Array[Node] = [
		_action_bar.hud,
		_action_bar.action_flows,
		_action_flows.controller,
		_action_flows.hud,
		_action_flows.decision_prompt,
		_action_flows.hover_preview,
		_action_flows.action_bar,
		_combat_hud.action_bar,
		_combat_hud.hover_preview,
		_decision_prompt.controller,
		_decision_prompt.hud,
		_hover_preview.hud,
	]
	if references.has(null):
		push_error("Scène de combat : une référence entre composants manque (voir combat.tscn).")
		return false
	_session.panel = %CharacterPanel
	_session.end_turn_button = %EndTurnButton
	_session.initiative_bar = %InitiativeBar
	_session.board = %Board
	_session.command_bar = %CommandBar
	_session.hint_label = %HintLabel
	_session.decision_panel = %DecisionPanel
	_session.decision_yes_button = %DecisionYesButton
	_session.decision_no_button = %DecisionNoButton
	_session.board_area = %BoardArea
	_combat_hud.session = _session
	_decision_prompt.session = _session
	_action_flows.session = _session
	_action_bar.session = _session
	_hover_preview.session = _session
	# Note Godot : un signal se connecte à n'importe quel Callable, y compris
	# `emit` d'un autre signal : il est alors relayé. Les réponses du joueur
	# descendent du contrôleur vers DecisionPrompt ; les cases choisies et les
	# choix remontent des composants vers le contrôleur.
	decision_answered.connect(_decision_prompt.decision_answered.emit)
	_decision_prompt.choice_made.connect(choice_made.emit)
	ready_cell_picked.connect(_decision_prompt.ready_cell_picked.emit)
	_action_flows.ready_cell_picked.connect(ready_cell_picked.emit)
	_hover_preview.ready_cell_picked.connect(ready_cell_picked.emit)
	return true


func _ready() -> void:
	if not _wire_components():
		return
	var setup := _choose_setup()
	if not setup.is_valid():
		_report_invalid_setup(setup)
		if not on_invalid_setup.is_valid():
			on_invalid_setup = _quit_after_invalid_setup
		on_invalid_setup.call(setup)
		return
	setup.settle(dice != null, Autoplay.enabled, Autoplay.seed_value, seed_value, Settings.inspiration_offer)
	_story_mode = setup.mode == CombatSetup.Mode.STORY
	_replay = setup.replay
	seed_value = setup.seed_value
	if dice == null:
		dice = Dice.seeded(seed_value)
	if not on_story_end.is_valid():
		on_story_end = GameState.finish_step
	_start_state(setup)
	_build_views(setup.encounter)
	_connect_views()
	_start_combat()


## La façon de lancer ce combat, d'après les autoloads : un rejeu, une
## escarmouche de la ligne de commande (Autoplay), l'étape en cours de
## l'histoire, sinon la scène seule (réglages de l'inspecteur ou d'un test).
func _choose_setup() -> CombatSetup:
	var registry := GameState.registry
	var step := GameState.current_step()
	if Autoplay.replay != null:
		return CombatSetup.for_replay(registry, Autoplay.replay)
	if not Autoplay.encounter_id.is_empty():
		return CombatSetup.for_skirmish(registry, Autoplay.encounter_id, Autoplay.party_ids, party_ids)
	if step != null and step.kind == StoryStep.Kind.ENCOUNTER:
		return CombatSetup.for_story(
			registry, step.encounter, GameState.story.party, GameState.party, GameState.known_monsters
		)
	return CombatSetup.standalone(registry, encounter_id, encounter_override, party_ids)


func _report_invalid_setup(setup: CombatSetup) -> void:
	if setup.mode == CombatSetup.Mode.STORY:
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
				% [setup.encounter_id, setup.party_ids]
			)
		)


## Rejeu ou escarmouche lancés en ligne de commande, impossibles à monter :
## le jeu quitte avec le code 1 (comme pour un fichier de rejeu illisible).
func _quit_after_invalid_setup(setup: CombatSetup) -> void:
	if setup.mode == CombatSetup.Mode.REPLAY or setup.mode == CombatSetup.Mode.SKIRMISH:
		get_tree().quit.call_deferred(1)


## Crée l'état du combat et, si le combat s'enregistre, son enregistrement.
## Branche d'abord l'EventPlayer : les vues qu'il anime, et les événements
## que le contrôleur rejoue lui-même (ils changent le déroulé du combat).
func _start_state(setup: CombatSetup) -> void:
	_event_player.bind_views(_combat_log, _last_roll_panel, _session.initiative_bar, _session.board, _tokens)
	_event_player.handle(TurnStartedEvent, _on_turn_started)
	_event_player.handle(CombatEndedEvent, _on_combat_ended)
	_event_player.handle(ActionReadiedEvent, _on_action_readied)
	_event_player.handle(ReadyTriggerOccurredEvent, _on_ready_trigger_occurred)
	_event_player.handle(ReadiedActionTakenEvent, _on_readied_action_taken)
	_event_player.view_changed.connect(_combat_hud.refresh)
	_event_player.knowledge_changed.connect(_on_knowledge_changed)

	_session.state = CombatState.create_party(setup.encounter, setup.definitions, setup.members, setup.known_monsters)
	_event_player.setup(_session.state, _session.tokens, _story_mode)
	_session.state.inspiration_offer = setup.inspiration_offer
	_session.player = _session.state.party()[0]
	if _replay != null:
		Autoplay.report("rejeu : graine %d, %d choix du joueur." % [_replay.seed_value, _replay.entries.size()])
	if setup.recorded:
		_record = CombatRecord.new()
		_record.seed_value = seed_value
		_record.encounter_id = setup.encounter.id
		for member in _session.state.party():
			_record.party.append(PartyMember.of(member))
		_record.inspiration_offer = _session.state.inspiration_offer
		_save_record()
	for member in _session.state.party():
		_chosen_weapons[member] = member.melee_weapon()
	_session.weapon = _chosen_weapons[_session.player]


## Plateau, bulles, fiche et pions.
func _build_views(encounter: EncounterDef) -> void:
	_session.board.setup(encounter)
	_session.tooltip = BoardTooltip.new()
	$Hud.add_child(_session.tooltip)
	_session.sheet = CombatantSheet.new()
	$Hud.add_child(_session.sheet)
	_session.action_tip = BoardTooltip.new()
	$Hud.add_child(_session.action_tip)
	# Le plateau (un Node2D) suit la place que lui réserve l'interface.
	# Note Godot : `item_rect_changed` est émis quand un Control change de
	# position ou de taille, par exemple quand son conteneur le place. Il ne
	# l'est pas quand seul un conteneur parent bouge : on les écoute tous.
	var area: Node = _session.board_area
	while area is Control:
		(area as Control).item_rect_changed.connect(_place_board)
		area = area.get_parent()
	_place_board()
	_combat_hud.apply_text_size()
	Settings.large_text_changed.connect(func(_enabled: bool) -> void: _combat_hud.apply_text_size())
	for combatant in _session.state.combatants:
		var token := TokenView.new()
		token.setup(combatant, combatant.cell, _session.board.cell_center(combatant.cell))
		_tokens.add_child(token)
		_session.tokens[combatant] = token
		token.exact_hp = Knowledge.shows_exact_hp(_session.state, combatant)
		token.stepped.connect(AudioManager.play.bind(AudioManager.STEP))


## Branche le plateau, la barre d'initiative et les boutons sur les composants.
func _connect_views() -> void:
	# Note Godot : connecter un signal = s'abonner à un événement (callback).
	_session.board.cell_clicked.connect(_action_flows.on_cell_clicked)
	_session.board.cell_hovered.connect(_hover_preview.on_cell_hovered)
	_session.board.cell_right_clicked.connect(_hover_preview.on_cell_right_clicked)
	_session.initiative_bar.chip_hovered.connect(_hover_preview.on_chip_hovered)
	_session.initiative_bar.chip_unhovered.connect(_hover_preview.on_chip_unhovered)
	_session.initiative_bar.chip_right_clicked.connect(_hover_preview.open_sheet)
	_session.end_turn_button.pressed.connect(_action_flows.on_end_turn_pressed)
	_session.command_bar.attack_button.mouse_entered.connect(_action_bar.on_attack_hovered)
	_session.command_bar.attack_button.mouse_exited.connect(func() -> void: _session.action_tip.hide_content())
	_session.command_bar.attack_button.pressed.connect(func() -> void: _session.action_tip.hide_content())
	_session.command_bar.flyout_closed.connect(_action_bar.clear_action_preview)
	_replay_button.text = Texts.REPLAY
	_replay_button.pressed.connect(_on_replay_pressed)
	_result_panel.hide()
	_action_bar.build_command_bar()
	_session.decision_yes_button.text = PromptTexts.answer_label(true)
	_session.decision_no_button.text = PromptTexts.answer_label(false)
	_session.decision_yes_button.shortcut = ActionBar.key_shortcut(KEY_O)
	_session.decision_no_button.shortcut = ActionBar.key_shortcut(KEY_N)
	_session.decision_yes_button.pressed.connect(func() -> void: decision_answered.emit(true))
	_session.decision_no_button.pressed.connect(func() -> void: decision_answered.emit(false))
	_session.decision_panel.hide()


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


# Note Godot : _notification reçoit les avis du moteur, chacun avec son code
# (NOTIFICATION_…).
func _notification(what: int) -> void:
	# La fenêtre perd le focus (Alt+Tab) : on ne recevra pas le relâchement
	# d'Alt, on éteint donc la vue tactique.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _session.tactical:
		_hover_preview.set_tactical(false)
	# NOTIFICATION_PREDELETE arrive juste avant que le nœud soit libéré (scène
	# quittée) : un combat abandonné en pleine question y lâche ses questions
	# en suspens, sans quoi il resterait en mémoire.
	elif what == NOTIFICATION_PREDELETE and _session.state != null:
		_session.state.release()


# --- Déroulement -------------------------------------------------------------


func _start_combat() -> void:
	AudioManager.play_music(AudioManager.COMBAT_MUSIC)
	_session.busy = true
	await _play(_session.state.start(dice))
	# Alert : l'échange d'initiative se décide avant le premier tour.
	await answer_pending()
	_session.busy = false
	await after_action()


## Après chaque action : fin de combat, tour de l'IA, rejeu, tour d'un
## personnage inconscient, ou main au joueur. En rejeu, la fin du tour d'un
## inconscient est lue dans l'enregistrement, qui l'a notée comme un choix.
## Public : les tests le relancent après un changement fait à la main.
func after_action() -> void:
	_combat_hud.refresh()
	if _session.state.over:
		_show_result()
	elif _session.state.active().side == Combatant.Side.ENEMY:
		await _play_enemy_turn()
	elif _replay != null:
		await _play_replay_turn()
	elif _session.state.active().is_down():
		await _play_unconscious_turn()
	elif Autoplay.enabled:
		# Mode démo : l'IA joue aussi les personnages joueurs.
		await _play_ai_turn()


## L'IA choisit une action à la fois, jusqu'à finir son tour.
func _play_enemy_turn() -> void:
	_combat_hud.set_hint(Texts.ENEMY_TURN)
	await _play_ai_turn()


## Tour joué par l'IA : celui d'un ennemi, ou d'un personnage joueur en mode
## démo.
func _play_ai_turn() -> void:
	_session.busy = true
	_combat_hud.refresh()
	var actor := _session.state.active()
	for i in EnemyAI.MAX_ACTIONS_PER_TURN:
		if _session.state.over or _session.state.active() != actor:
			break
		await _enemy_pause()
		var action := EnemyAI.next_action(_session.state, actor)
		var reason := action.validate(_session.state)
		if not reason.is_empty():
			push_error("IA : action refusée (%s), fin du tour." % reason)
			action = EndTurnAction.new(actor)
		await _play(action.execute(_session.state, dice))
		await answer_pending()
	_session.busy = false
	_combat_hud.set_hint("")
	await after_action()


## Rejeu : les choix du joueur sont lus dans l'enregistrement, un à un.
func _play_replay_turn() -> void:
	_session.busy = true
	var actor := _session.state.active()
	while not _session.state.over and _session.state.active() == actor:
		await _wait(enemy_action_delay)
		var action := _next_replay_action()
		if action == null:
			_session.busy = false
			_stop_replay()
			return
		await _play(action.execute(_session.state, dice))
		await answer_pending()
	_session.busy = false
	await after_action()


## Prochain choix enregistré, prêt à jouer, ou `null` si l'enregistrement
## est fini ou ne correspond plus au combat (règles ou IA modifiées).
func _next_replay_action() -> Action:
	if _replay_index >= _replay.entries.size():
		Autoplay.report("rejeu : fin de l'enregistrement avant la fin du combat.")
		return null
	var entry := _replay.entries[_replay_index]
	_replay_index += 1
	var deciding := _session.state.pending.decider if _session.state.pending != null else _session.state.active()
	var action := CombatRecord.action_from_dict(_session.state, deciding, entry)
	var reason := "choix illisible" if action == null else Texts.reason(action.validate(_session.state))
	if action == null or not action.validate(_session.state).is_empty():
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
	_record.entries.append(action.to_dict())
	_save_record()


func _save_record() -> void:
	var error := SaveManager.write_text(record_path, _record.to_json())
	if error != OK:
		push_error("Enregistrement du combat impossible (%s)." % error_string(error))


## Inconscient, un personnage joueur ne peut rien faire : son jet contre la
## mort a déjà eu lieu au début du tour, qui se termine tout seul.
func _play_unconscious_turn() -> void:
	_session.busy = true
	_combat_hud.set_hint(Texts.UNCONSCIOUS_TURN)
	await _wait(enemy_action_delay)
	_session.busy = false
	await try_action(EndTurnAction.new(_session.state.active()))


## Tant qu'une décision est en attente : le joueur choisit si elle le
## concerne, l'IA sinon. Une réponse peut en ouvrir une autre (attaque
## d'opportunité ratée, puis relance), d'où la boucle. Public : les tests
## et le banc de scénarios posent ainsi une question qu'ils ont provoquée.
func answer_pending() -> void:
	while _session.state.pending != null and not _session.state.over:
		var decision := _session.state.pending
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
				answer = await _decision_prompt.ask_player(decision)
			answer = _allowed_or_declined(decision, answer)
			_remember(answer)
		else:
			await _wait(enemy_action_delay)
			answer = _allowed_or_declined(decision, EnemyAI.decide(_session.state))
		await _play(answer.execute(_session.state, dice))


## Garde-fou : une réponse que les règles refusent n'est jamais jouée (elle
## passerait outre la règle dans un jeu exporté) ; la décision est déclinée.
func _allowed_or_declined(decision: PendingDecision, answer: Action) -> Action:
	if answer.validate(_session.state).is_empty():
		return answer
	return decision.decline()


## Réponse donnée sans question, selon les réglages « Choix en combat »
## (voir Settings), ou `null` s'il faut demander.
func _automatic_answer(decision: PendingDecision) -> Action:
	var key := decision.choice_key()
	if key.is_empty():
		return null
	match Settings.choice(key):
		Settings.Choice.ALWAYS:
			return decision.automatic_answer(true)
		Settings.Choice.NEVER:
			return decision.automatic_answer(false)
	return null


func _on_action_readied(event: ActionReadiedEvent) -> void:
	_combat_log.add_line(LogTexts.action_readied_line(event))
	_combat_hud.refresh()


func _on_ready_trigger_occurred(event: ReadyTriggerOccurredEvent) -> void:
	_combat_log.add_line(LogTexts.ready_trigger_occurred_line(event), EventPlayer.LOG_MUTED_COLOR)


func _on_readied_action_taken(event: ReadiedActionTakenEvent) -> void:
	_combat_log.add_line(LogTexts.readied_action_taken_line(event))


## Le joueur tente une action : refusée avec sa raison, ou jouée.
func try_action(action: Action) -> void:
	var reason := action.validate(_session.state)
	if not reason.is_empty():
		_combat_hud.set_hint(Texts.reason(reason), true)
		AudioManager.play(AudioManager.REFUSED)
		return
	_session.busy = true
	_hover_preview.clear_hover()
	# La fiche ouverte deviendrait périmée : on la ferme.
	_session.sheet.close()
	_combat_hud.refresh()
	if action.actor.side == Combatant.Side.PLAYER:
		_remember(action)
	await _play(action.execute(_session.state, dice))
	await answer_pending()
	_session.busy = false
	await after_action()


## Rejoue les événements du moteur, dans l'ordre (voir EventPlayer).
func _play(events: Array[CombatEvent]) -> void:
	await _event_player.play(events)


# --- Rejeu des événements ----------------------------------------------------


func _on_turn_started(event: TurnStartedEvent) -> void:
	_action_flows.stop_aiming()
	_session.sheet.close()
	if event.round != _logged_round:
		_logged_round = event.round
		_combat_log.add_header(LogTexts.round_header(event.round))
	_combat_log.add_line(LogTexts.turn_line(event), EventPlayer.LOG_TURN_COLOR)
	for combatant: Combatant in _session.tokens:
		_session.tokens[combatant].active = combatant == event.combatant
	if event.combatant.side == Combatant.Side.PLAYER and event.combatant != _session.player:
		take_command(event.combatant)
	_combat_hud.refresh()


## Passe la main à un autre personnage joueur : ses armes et ses actions
## remplacent celles du précédent, qui garde l'arme qu'il avait choisie.
func take_command(member: Combatant) -> void:
	_chosen_weapons[_session.player] = _session.weapon
	_chosen_unarmed[_session.player] = _session.unarmed_mode
	_session.player = member
	_session.weapon = _chosen_weapons[member]
	_session.unarmed_mode = _chosen_unarmed.get(member, WeaponDef.UNARMED_STRIKE)
	_action_bar.build_command_bar()


func _on_combat_ended(event: CombatEndedEvent) -> void:
	if Autoplay.enabled:
		var standings: Array[String] = []
		for combatant in _session.state.combatants:
			standings.append("%s %d / %d PV" % [combatant.display_name, combatant.hp, combatant.definition.max_hp])
		(
			Autoplay
			. report(
				(
					"Résumé : %s au round %d, %s."
					% [
						(Texts.VICTORY if event.winner == Combatant.Side.PLAYER else Texts.DEFEAT).to_lower(),
						_session.state.round,
						", ".join(standings),
					]
				)
			)
		)
	if _record != null:
		_record.outcome = CombatRecord.outcome_of(_session.state)
		_save_record()
	if _replay != null:
		_check_replay_outcome()
	_combat_log.add_line(LogTexts.end_line(event.winner), EventPlayer.LOG_TURN_COLOR)
	AudioManager.play_jingle(
		AudioManager.VICTORY_JINGLE if event.winner == Combatant.Side.PLAYER else AudioManager.DEFEAT_JINGLE
	)


# --- Saisie du joueur ----------------------------------------------------------


## Un type de monstre vient d'être étudié : ses PV s'affichent en chiffres
## partout.
func _on_knowledge_changed() -> void:
	for combatant: Combatant in _session.tokens:
		_session.tokens[combatant].exact_hp = Knowledge.shows_exact_hp(_session.state, combatant)
	if _session.state != null:
		_session.initiative_bar.refresh(_session.state, _session.player)
		_hover_preview.on_cell_hovered(_session.hovered_cell)
		if _session.tactical:
			_hover_preview.set_tactical(true)


# --- Affichage -----------------------------------------------------------------


func _place_board() -> void:
	_session.board.position = _session.board_area.global_position
	_event_player.board_origin = _session.board.position
	if _session.tooltip != null:
		_session.tooltip.bounds = _session.board_area.get_global_rect()


## Fin d'un rejeu : le résultat est-il celui de l'enregistrement ? Puis on
## quitte.
func _check_replay_outcome() -> void:
	var outcome := CombatRecord.outcome_of(_session.state)
	if _replay.outcome.is_empty():
		Autoplay.report("rejeu : combat terminé (l'enregistrement n'avait pas de résultat).")
	elif outcome == _replay.outcome:
		Autoplay.report("rejeu : conforme, même résultat que l'enregistrement.")
	else:
		Autoplay.report("rejeu : DIFFÉRENT de l'enregistrement (%s attendu, %s obtenu)." % [_replay.outcome, outcome])
	Autoplay.later(self, AudioManager.quit_game, end_delay + 1.0)


func _show_result() -> void:
	if _story_mode:
		await _leave_combat()
		return
	_combat_hud.set_pulse(false)
	var nothing: Dictionary[Vector2i, int] = {}
	_session.board.reachable = nothing
	_session.board.attackable = []
	_result_label.text = Texts.VICTORY if _session.state.winner == Combatant.Side.PLAYER else Texts.DEFEAT
	_result_panel.show()
	_replay_button.grab_focus()
	if Autoplay.enabled:
		# Escarmouche en mode démo : rien d'autre à jouer.
		Autoplay.later(self, AudioManager.quit_game, end_delay)


## Dans l'histoire : victoire → étape suivante, défaite → écran de défaite.
func _leave_combat() -> void:
	_combat_hud.set_pulse(false)
	await _wait(end_delay)
	if _session.state.winner == Combatant.Side.PLAYER:
		on_story_end.call(GameState.Outcome.VICTORY, _session.state.party())
	else:
		var nobody: Array[Combatant] = []
		on_story_end.call(GameState.Outcome.DEFEAT, nobody)


func _on_replay_pressed() -> void:
	SceneRouter.go_to(SceneRouter.COMBAT)


## Pause avant une action de l'IA, au rythme de la vitesse des combats
## (Settings.pace) ; en Pas à pas, elle attend aussi un clic ou Espace.
## Sans délai (tests), ni pause ni attente.
func _enemy_pause() -> void:
	if enemy_action_delay <= 0.0:
		return
	await _wait(enemy_action_delay * Settings.pace())
	if Settings.is_step_by_step() and not Autoplay.enabled and _replay == null:
		var hint := _session.hint_label.text
		_awaiting_step = true
		_combat_hud.set_hint(Texts.STEP_HINT)
		await step_continued
		_awaiting_step = false
		_combat_hud.set_hint(hint)


## Attend `seconds` secondes de jeu.
##
## Note Godot : un Tween créé par ce nœud lui est lié. Il s'arrête pendant la
## pause comme le reste de la scène, et disparaît avec elle : si le joueur
## quitte le combat pendant l'attente, la suite de la fonction ne reprend
## jamais sur un nœud détruit. Un timer de SceneTree, lui, continuerait.
func _wait(seconds: float) -> void:
	if seconds <= 0.0:
		return
	await create_tween().tween_interval(seconds).finished
