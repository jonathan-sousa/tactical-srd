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
## retrouve quand il reprend la main (voir command).
var _chosen_weapons: Dictionary[Combatant, WeaponDef] = {}
var _chosen_unarmed: Dictionary[Combatant, StringName] = {}
## Dernier round annoncé dans le journal.
var _logged_round := 0

# Note Godot : `%Nom` retrouve un nœud marqué « nom unique » dans la scène,
# sans dépendre de son chemin exact. @onready attend que la scène soit prête.
## Lecture des événements du moteur (journal, pions, textes flottants).
@onready var _events: EventPlayer = %EventPlayer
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
@onready var _tokens_root: Node2D = %Tokens

@onready var _last_roll: LastRollPanel = %LastRollPanel

@onready var _log: CombatLog = %CombatLog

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
	for component: Node in [_events, _combat_hud, _decision_prompt, _action_flows, _action_bar, _hover_preview]:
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
	_session.decision_yes = %DecisionYesButton
	_session.decision_no = %DecisionNoButton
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
	_events.bind_views(_log, _last_roll, _session.initiative_bar, _session.board, _tokens_root)
	_events.handle(TurnStartedEvent, _on_turn_started)
	_events.handle(CombatEndedEvent, _on_combat_ended)
	_events.handle(ReadiedEvent, _on_readied)
	_events.handle(ReadyTriggeredEvent, _on_ready_triggered)
	_events.handle(ReadiedTakenEvent, _on_readied_taken)
	_events.view_changed.connect(_combat_hud.refresh)
	_events.knowledge_changed.connect(_on_knowledge_changed)

	# Les monstres étudiés plus tôt dans l'histoire restent connus.
	var known: Array[StringName] = []
	if _story_mode:
		known = GameState.known_monsters
	_session.state = CombatState.create_party(encounter, definitions, members, known)
	_events.setup(_session.state, _session.tokens, _story_mode)
	# Quand proposer l'Inspiration héroïque : le réglage du joueur, celui de
	# l'enregistrement en rejeu, le réglage par défaut en mode démo (le
	# combat doit rester celui du simulateur).
	if _replay != null:
		_session.state.inspiration_offer = _replay.inspiration_offer
	elif not Autoplay.enabled:
		_session.state.inspiration_offer = Settings.inspiration_offer
	_session.player = _session.state.party()[0]
	if _replay != null:
		Autoplay.report("rejeu : graine %d, %d choix du joueur." % [_replay.seed_value, _replay.entries.size()])
	if record_choices:
		_record = CombatRecord.new()
		_record.seed_value = seed_value
		_record.encounter_id = encounter.id
		for member in _session.state.party():
			_record.party.append(PartyMember.of(member))
		_record.inspiration_offer = _session.state.inspiration_offer
		_save_record()
	for member in _session.state.party():
		_chosen_weapons[member] = member.melee_weapon()
	_session.weapon = _chosen_weapons[_session.player]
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
		token.setup(combatant, combatant.position, _session.board.cell_center(combatant.position))
		_tokens_root.add_child(token)
		_session.tokens[combatant] = token
		token.exact_hp = Knowledge.shows_exact_hp(_session.state, combatant)
		token.stepped.connect(AudioManager.play.bind(AudioManager.STEP))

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
	_session.decision_yes.text = "%s (O)" % Texts.YES
	_session.decision_no.text = "%s (N)" % Texts.NO
	_session.decision_yes.shortcut = ActionBar.key_shortcut(KEY_O)
	_session.decision_no.shortcut = ActionBar.key_shortcut(KEY_N)
	_session.decision_yes.pressed.connect(func() -> void: decision_answered.emit(true))
	_session.decision_no.pressed.connect(func() -> void: decision_answered.emit(false))
	_session.decision_panel.hide()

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
	await resolve_decisions()
	_session.busy = false
	await continue_combat()


## Après chaque action : fin de combat, tour de l'IA, rejeu, tour d'un
## personnage inconscient, ou main au joueur. En rejeu, la fin du tour d'un
## inconscient est lue dans l'enregistrement, qui l'a notée comme un choix.
## Public : les tests le relancent après un changement fait à la main.
func continue_combat() -> void:
	_combat_hud.refresh()
	if _session.state.is_over:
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
		if _session.state.is_over or _session.state.active() != actor:
			break
		await _enemy_pause()
		var action := EnemyAI.next_action(_session.state, actor)
		var reason := action.validate(_session.state)
		if not reason.is_empty():
			push_error("IA : action refusée (%s), fin du tour." % reason)
			action = EndTurnAction.new(actor)
		await _play(action.execute(_session.state, dice))
		await resolve_decisions()
	_session.busy = false
	_combat_hud.set_hint("")
	await continue_combat()


## Rejeu : les choix du joueur sont lus dans l'enregistrement, un à un.
func _play_replay_turn() -> void:
	_session.busy = true
	var actor := _session.state.active()
	while not _session.state.is_over and _session.state.active() == actor:
		await _wait(enemy_action_delay)
		var action := _next_replay_action()
		if action == null:
			_session.busy = false
			_stop_replay()
			return
		await _play(action.execute(_session.state, dice))
		await resolve_decisions()
	_session.busy = false
	await continue_combat()


## Prochain choix enregistré, prêt à jouer, ou `null` si l'enregistrement
## est fini ou ne correspond plus au combat (règles ou IA modifiées).
func _next_replay_action() -> Action:
	if _replay_index >= _replay.entries.size():
		Autoplay.report("rejeu : fin de l'enregistrement avant la fin du combat.")
		return null
	var entry := _replay.entries[_replay_index]
	_replay_index += 1
	var deciding := _session.state.pending.decider if _session.state.pending != null else _session.state.active()
	var action := CombatRecord.decode(entry, deciding, _session.state)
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
	_session.busy = true
	_combat_hud.set_hint(Texts.UNCONSCIOUS_TURN)
	await _wait(enemy_action_delay)
	_session.busy = false
	await perform(EndTurnAction.new(_session.state.active()))


## Tant qu'une décision est en attente : le joueur choisit si elle le
## concerne, l'IA sinon. Une réponse peut en ouvrir une autre (attaque
## d'opportunité ratée, puis relance), d'où la boucle. Public : les tests
## et le banc de scénarios posent ainsi une question qu'ils ont provoquée.
func resolve_decisions() -> void:
	while _session.state.pending != null and not _session.state.is_over:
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
			_remember(answer)
		else:
			await _wait(enemy_action_delay)
			answer = EnemyAI.decide(_session.state)
		await _play(answer.execute(_session.state, dice))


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


func _on_readied(event: ReadiedEvent) -> void:
	_log.add_line(LogTexts.readied_line(event))
	_combat_hud.refresh()


func _on_ready_triggered(event: ReadyTriggeredEvent) -> void:
	_log.add_line(LogTexts.ready_triggered_line(event), EventPlayer.LOG_MUTED_COLOR)


func _on_readied_taken(event: ReadiedTakenEvent) -> void:
	_log.add_line(LogTexts.readied_taken_line(event))


## Le joueur tente une action : refusée avec sa raison, ou jouée.
func perform(action: Action) -> void:
	var reason := action.validate(_session.state)
	if not reason.is_empty():
		_combat_hud.set_hint(Texts.reason(reason), true)
		AudioManager.play(AudioManager.REFUSED)
		return
	_session.busy = true
	_hover_preview.clear_hover()
	_combat_hud.refresh()
	if action.actor.side == Combatant.Side.PLAYER:
		_remember(action)
	await _play(action.execute(_session.state, dice))
	await resolve_decisions()
	_session.busy = false
	await continue_combat()


## Rejoue les événements du moteur, dans l'ordre (voir EventPlayer).
func _play(events: Array[CombatEvent]) -> void:
	await _events.play(events)


# --- Rejeu des événements ----------------------------------------------------


func _on_turn_started(event: TurnStartedEvent) -> void:
	_session.help_armed = false
	_session.magic_charges = 0
	_session.study_armed = false
	_session.influence_armed = false
	if event.round != _logged_round:
		_logged_round = event.round
		_log.add_header(LogTexts.round_header(event.round))
	_log.add_line(LogTexts.turn_line(event), EventPlayer.LOG_TURN_COLOR)
	for combatant: Combatant in _session.tokens:
		_session.tokens[combatant].is_active = combatant == event.combatant
	if event.combatant.side == Combatant.Side.PLAYER and event.combatant != _session.player:
		command(event.combatant)
	_combat_hud.refresh()


## Passe la main à un autre personnage joueur : ses armes et ses actions
## remplacent celles du précédent, qui garde l'arme qu'il avait choisie.
func command(member: Combatant) -> void:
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
	_log.add_line(LogTexts.end_line(event.winner), EventPlayer.LOG_TURN_COLOR)
	AudioManager.play_jingle(
		AudioManager.VICTORY_JINGLE if event.winner == Combatant.Side.PLAYER else AudioManager.DEFEAT_JINGLE
	)
	combat_finished.emit(event.winner)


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
	_events.board_origin = _session.board.position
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
