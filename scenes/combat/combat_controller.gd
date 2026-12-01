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
## Rangs des actions dans la barre (voir CommandBar.Tier), dans l'ordre
## d'affichage. Les actions bonus de classe suivent les actions courantes.
const COMMON_ACTIONS: Array[StringName] = [
	StandardAction.DASH, StandardAction.DISENGAGE, StandardAction.DODGE, HideAction.ID
]
const SITUATIONAL_ACTIONS: Array[StringName] = [
	MagicAction.ID, SearchAction.ID, Texts.PICK_UP_ID, StandUpAction.ID, EscapeGrappleAction.ID, ReleaseGrappleAction.ID
]
## Préparer : la réponse « Se déplacer… » regroupe ces trois-là.
const READY_MOVE_GROUP := &"ready_move_group"
const READY_MOVES: Array[StringName] = [ReadyAction.MOVE, StandardAction.DASH, StandardAction.DISENGAGE]
const MORE_ACTIONS: Array[StringName] = [
	ReadyAction.ID, HelpAction.ID, StudyAction.ID, InfluenceAction.ID, InteractAction.ID
]
## Compétences proposées pour aider un allié à un test : celles des tests du
## combat (se cacher, chercher, se libérer, stabiliser).
const ASSIST_SKILLS: Array[StringName] = [
	CharacterDef.PERCEPTION,
	CharacterDef.STEALTH,
	CharacterDef.ATHLETICS,
	CharacterDef.ACROBATICS,
	CharacterDef.MEDICINE,
	CharacterDef.INTIMIDATION,
	CharacterDef.PERSUASION,
]
## Un refus reste affiché ce temps-là sous le plateau, puis s'efface.
const HINT_WARNING_SECONDS := 3.0
## Rounds pendant lesquels le rappel des gestes s'affiche sous le plateau.
const HINT_GESTURE_ROUNDS := 2
## Options de la frappe à mains nues : Dégâts (« Frapper »), Agripper, Pousser.
const UNARMED_MODES: Array[StringName] = [
	WeaponDef.UNARMED_STRIKE, UnarmedStrikeAction.GRAPPLE_ID, UnarmedStrikeAction.SHOVE_ID
]

const LOG_TURN_COLOR := Palette.GOLD
const LOG_MUTED_COLOR := Palette.MUTED
const LOG_DOWN_COLOR := Palette.DANGER
const LOG_HEAL_COLOR := Palette.HEAL
const FLOAT_DAMAGE_COLOR := Color(1.0, 0.45, 0.35)
const FLOAT_HEAL_COLOR := Color(0.5, 1.0, 0.55)
const FLOAT_MISS_COLOR := Color(0.85, 0.85, 0.9)
const FLOAT_CRITICAL_COLOR := Palette.GOLD
## Secousse du plateau sur un coup critique : amplitude en pixels, durée.
const SHAKE_STRENGTH := 6.0
const SHAKE_DURATION := 0.25

# Note Godot : @export rend la variable réglable dans l'inspecteur, pour
# chaque instance de la scène.
@export var encounter_id: StringName = &"goblin_ambush"
## Fiches du groupe, dans l'ordre des cases de départ de la rencontre.
@export var party_ids: Array[StringName] = [&"fighter_lvl1"]
## Pause avant chaque action de l'adversaire, en secondes.
@export var enemy_action_delay := 0.45

## Pause avant de quitter le combat, le temps de lire la dernière ligne.
@export var end_delay := 1.5

var state: CombatState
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

## Pas à pas : une action adverse attend le clic ou Espace du joueur.
var _awaiting_step := false

## Personnage joueur que l'on commande : celui dont c'est le tour, ou le
## dernier à avoir joué pendant le tour d'un ennemi.
var _player: Combatant
var _tokens: Dictionary[Combatant, TokenView] = {}
## Vrai pendant qu'une action se joue : les clics sont ignorés.
var _busy := false
var _pulse: Tween
## Vrai quand le combat fait partie de l'histoire (et non lancé seul).
var _story_mode := false
## Aiguillage des événements : type d'événement → méthode qui le rejoue.
var _event_handlers: Dictionary[Script, Callable] = {}
## Enregistrement du combat en cours, ou `null` (démo, rejeu, dés truqués).
var _record: CombatRecord
## Rejeu : l'enregistrement à rejouer et le prochain choix à lire.
var _replay: CombatRecord
var _replay_index := 0

## Boutons de la barre d'actions, par code d'action, et l'action que chacun
## propose (une fonction qui la construit).
var _action_buttons: Dictionary[StringName, Button] = {}
var _action_factories: Dictionary[StringName, Callable] = {}
## Arme choisie pour attaquer par le personnage commandé, et les boutons
## des armes. Chaque personnage retrouve l'arme qu'il avait choisie.
var _weapon: WeaponDef
var _chosen_weapons: Dictionary[Combatant, WeaponDef] = {}
var _weapon_buttons: Dictionary[WeaponDef, Button] = {}
## Option de la frappe à mains nues choisie, quand `_weapon` est la frappe à
## mains nues (une de UNARMED_MODES), et celle de chaque personnage.
var _unarmed_mode: StringName = WeaponDef.UNARMED_STRIKE
var _chosen_unarmed: Dictionary[Combatant, StringName] = {}
## Boutons des options à mains nues, dans le volet Attaque.
var _unarmed_buttons: Dictionary[StringName, Button] = {}
## Numéro du dernier message de la ligne d'aide : un refus ne s'efface que
## s'il est encore affiché.
var _hint_serial := 0
## Un refus est-il affiché (le survol ne l'efface pas avant son délai) ?
var _hint_warning := false
## Option « Assommer » du volet Attaque (au lieu de tuer, au corps à corps).
var _knock_out_button: Button
## Case survolée sur le plateau (BoardView.NO_CELL hors du plateau) : la
## bulle et les aperçus sont recalculés quand l'état change.
var _hovered_cell := BoardView.NO_CELL
## Bulle d'information au survol (voir BoardTooltip).
var _tooltip: BoardTooltip
## Fiche d'un combattant, au clic droit (voir CombatantSheet).
var _sheet: CombatantSheet
## Vue tactique affichée (touche Alt maintenue).
var _tactical := false
## Bulle d'un bouton de la barre : au-dessus du bouton, ou à droite de son
## volet.
var _action_tip: BoardTooltip
## Bouton d'action survolé (ou qui a le focus), et son code ; vide sinon.
var _hovered_action: StringName = &""
var _hovered_action_button: Button
## Forme du curseur choisie au survol du plateau (lue par les tests).
var _cursor_shape := Input.CURSOR_ARROW
## Dernier round annoncé dans le journal.
var _logged_round := 0
## Position de repos du plateau, que la secousse retrouve.
var _board_origin: Vector2
## Liste du groupe (PV et état de chaque personnage), au-dessus de la fiche
## du personnage commandé. Cachée quand il est seul.
## Bouton Aider pressé : le prochain clic désigne l'ennemi à distraire ou
## l'allié à stabiliser.
var _help_armed := false
## Étudier attend un clic sur l'ennemi à étudier.
var _study_armed := false
## Influencer attend un clic sur l'ennemi à influencer.
var _influence_armed := false
## Projectile magique : charges choisies, et les cibles des fléchettes déjà
## désignées. 0 charge : on ne vise pas.
var _magic_charges := 0
var _magic_targets: Array[Combatant] = []
## Un déplacement préparé attend sa case : le prochain clic la donne.
var _picking_ready_cell := false

# Note Godot : `%Nom` retrouve un nœud marqué « nom unique » dans la scène,
# sans dépendre de son chemin exact. @onready attend que la scène soit prête.
@onready var _board: BoardView = %Board
@onready var _tokens_root: Node2D = %Tokens
@onready var _initiative_bar: InitiativeBar = %InitiativeBar
@onready var _last_roll: LastRollPanel = %LastRollPanel
@onready var _side_panel: Control = %SidePanel
@onready var _panel: CharacterPanel = %CharacterPanel
@onready var _log: CombatLog = %CombatLog
@onready var _command_bar: CommandBar = %CommandBar
@onready var _end_turn_button: Button = %EndTurnButton
@onready var _hint_label: Label = %HintLabel
@onready var _result_panel: PanelContainer = %ResultPanel
@onready var _result_label: Label = %ResultLabel
@onready var _replay_button: Button = %ReplayButton
@onready var _decision_panel: PanelContainer = %DecisionPanel
@onready var _decision_question: Label = %DecisionQuestionLabel
@onready var _decision_yes: Button = %DecisionYesButton
@onready var _decision_no: Button = %DecisionNoButton
@onready var _board_area: Control = %BoardArea


func _ready() -> void:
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
	_register_event_handlers()

	# Les monstres étudiés plus tôt dans l'histoire restent connus.
	var known: Array[StringName] = []
	if _story_mode:
		known = GameState.known_monsters
	state = CombatState.create_party(encounter, definitions, members, known)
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
		token.exact_hp = _shows_exact_hp(combatant)
		token.stepped.connect(AudioManager.play.bind(AudioManager.STEP))

	# Note Godot : connecter un signal = s'abonner à un événement (callback).
	_board.cell_clicked.connect(_on_cell_clicked)
	_board.cell_hovered.connect(_on_cell_hovered)
	_board.cell_right_clicked.connect(_on_cell_right_clicked)
	_initiative_bar.chip_hovered.connect(_on_chip_hovered)
	_initiative_bar.chip_unhovered.connect(_on_chip_unhovered)
	_initiative_bar.chip_right_clicked.connect(_open_sheet)
	_end_turn_button.pressed.connect(_on_end_turn_pressed)
	_command_bar.attack_button.mouse_entered.connect(_on_attack_hovered)
	_command_bar.attack_button.mouse_exited.connect(func() -> void: _action_tip.hide_content())
	_command_bar.attack_button.pressed.connect(func() -> void: _action_tip.hide_content())
	_command_bar.flyout_closed.connect(_clear_action_preview)
	_replay_button.text = Texts.REPLAY
	_replay_button.pressed.connect(_on_replay_pressed)
	_result_panel.hide()
	_build_command_bar()
	_decision_yes.text = "%s (O)" % Texts.YES
	_decision_no.text = "%s (N)" % Texts.NO
	_decision_yes.shortcut = _key_shortcut(KEY_O)
	_decision_no.shortcut = _key_shortcut(KEY_N)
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
		_set_tactical(event.is_pressed())
		return
	if event.is_action_pressed("end_turn"):
		get_viewport().set_input_as_handled()
		_on_end_turn_pressed()


# Note Godot : _notification reçoit les avis du moteur. Si la fenêtre perd le
# focus (Alt+Tab), on ne recevra pas le relâchement d'Alt : on éteint la vue.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _tactical:
		_set_tactical(false)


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
			labels.append(Texts.UNARMED_MODE_NAMES[UNARMED_MODES[mode + 1]])
	var picked_answer := await _ask_choice(prefix + Texts.reaction_weapon_prompt(mover), labels, true)
	if picked_answer < 0:
		return DeclineReactionAction.new(decider)
	return answers[picked_answer]


func _on_readied(event: ReadiedEvent) -> void:
	_log.add_line(Texts.readied_line(event))
	_refresh()


func _on_ready_triggered(event: ReadyTriggeredEvent) -> void:
	_log.add_line(Texts.ready_triggered_line(event), LOG_MUTED_COLOR)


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
	_board.ring_cells = _token_cells(candidates)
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


## Préparer, en deux étapes dans la barre de commandes (le plateau reste
## visible) : la réponse (l'attaque avec l'arme choisie, se déplacer, une
## action), puis le déclencheur. Échap : l'étape d'avant, ou renoncer.
func _choose_ready() -> void:
	var weapon := _weapon if _weapon != null else WeaponDef.unarmed_strike()
	var mode := _unarmed_mode if weapon.is_unarmed() else &""
	var responses: Array[StringName] = [ReadyAction.ATTACK]
	var labels: PackedStringArray = [Texts.ready_attack_option(weapon, mode)]
	var attack_icon := mode if weapon.is_unarmed() else weapon.id
	var icons: Array[Texture2D] = [Icons.of(attack_icon) if Icons.has_icon(attack_icon) else null]
	# Les trois déplacements : une seule réponse, précisée ensuite.
	responses.append(READY_MOVE_GROUP)
	labels.append(Texts.READY_MOVE_GROUP)
	icons.append(Icons.of(ReadyAction.MOVE))
	var wand := MagicAction.magic_item_of(_player)
	for id: StringName in Texts.READY_RESPONSE_NAMES:
		if id == EscapeGrappleAction.ID and not Grappling.is_grappled(state, _player):
			continue
		if id in READY_MOVES:
			continue
		if id == MagicAction.ID and (wand == null or _player.quantity_of(wand.id) <= 0):
			continue
		responses.append(id)
		labels.append(Texts.READY_RESPONSE_NAMES[id])
		icons.append(Icons.of(id) if Icons.has_icon(id) else null)
	var triggers: PackedStringArray = []
	for trigger: StringName in ReadyAction.TRIGGERS:
		triggers.append(Texts.ready_trigger_option(trigger, weapon))
	# Pendant la question, le plateau ne répond plus aux clics.
	var was_busy := _busy
	_busy = true
	_clear_hover()
	_clear_action_preview()
	_refresh()
	var picked := -1
	var when := -1
	var response: StringName = &""
	var charges := 0
	var no_icons: Array[Texture2D] = []
	while true:
		_set_hint(Texts.READY_RESPONSE_PROMPT)
		picked = await _command_bar.choose(labels, icons, Texts.CHOICE_CANCEL)
		if picked < 0:
			break
		response = responses[picked]
		var chosen_label := labels[picked]
		charges = 0
		if response == READY_MOVE_GROUP:
			# Se déplacer, Foncer ou Se désengager.
			var move_labels: PackedStringArray = []
			var move_icons: Array[Texture2D] = []
			for id in READY_MOVES:
				move_labels.append(Texts.READY_RESPONSE_NAMES[id])
				move_icons.append(Icons.of(id) if Icons.has_icon(id) else null)
			_set_hint(Texts.READY_MOVE_PROMPT)
			var move := await _command_bar.choose(move_labels, move_icons, Texts.CHOICE_BACK)
			if move < 0:
				continue
			response = READY_MOVES[move]
			chosen_label = move_labels[move]
		elif response == MagicAction.ID:
			# Le sort se lance maintenant : combien de charges ?
			var charge_labels: PackedStringArray = []
			for count in range(1, mini(MagicAction.MAX_CHARGES, _player.quantity_of(wand.id)) + 1):
				charge_labels.append(Texts.magic_charges_option(count, MagicAction.darts_for(count)))
			_set_hint(Texts.READY_MAGIC_PROMPT)
			var count_picked := await _command_bar.choose(charge_labels, no_icons, Texts.CHOICE_BACK)
			if count_picked < 0:
				continue
			charges = count_picked + 1
			chosen_label = charge_labels[count_picked]
		_set_hint(Texts.ready_trigger_prompt(chosen_label))
		when = await _command_bar.choose(triggers, no_icons, Texts.CHOICE_BACK)
		if when >= 0:
			break
	_set_hint("")
	_busy = was_busy
	_refresh()
	if picked >= 0 and when >= 0:
		var ready := ReadyAction.new(_player, response, ReadyAction.TRIGGERS[when], weapon, mode, charges)
		var reason := ready.validate(state)
		if reason.is_empty():
			_perform(ready)
		else:
			_set_hint(Texts.reason(reason), true)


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
			button.shortcut = _key_shortcut(CHOICE_KEYS[i])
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
	_clear_hover()
	_refresh()
	if action.actor.side == Combatant.Side.PLAYER:
		_remember(action)
	await _play(action.execute(state, dice))
	await _resolve_decisions()
	_busy = false
	await _continue()


# --- Rejeu des événements ----------------------------------------------------


func _play(events: Array[CombatEvent]) -> void:
	for event in events:
		await _play_event(event)


func _play_event(event: CombatEvent) -> void:
	var handler: Callable = _event_handlers.get(event.get_script(), Callable())
	if not handler.is_valid():
		push_error("Combat : aucun affichage pour l'événement %s." % (event.get_script() as Script).get_global_name())
		return
	# Note GDScript : `await` sur un appel qui n'attend rien rend la main
	# aussitôt ; on peut donc traiter tous les gestionnaires de la même façon.
	await handler.call(event)


# Note Godot : un nom de classe (`class_name`) désigne aussi son script, qui
# sert ici de clé. `event.get_script()` renvoie le script exact de l'objet.
func _register_event_handlers() -> void:
	_event_handlers = {
		InitiativeRolledEvent: _on_initiative_rolled,
		TurnStartedEvent: _on_turn_started,
		MovedEvent: _on_moved,
		AttackRolledEvent: _on_attack_rolled,
		DamageDealtEvent: _on_damage_dealt,
		CombatantDownedEvent: _on_combatant_downed,
		CombatEndedEvent: _on_combat_ended,
		ActionTakenEvent: _on_action_taken,
		EffectEndedEvent: _on_effect_ended,
		ReactionTriggeredEvent: _on_reaction_triggered,
		ReactionDeclinedEvent: _on_reaction_declined,
		EffectAppliedEvent: _on_effect_applied,
		HealedEvent: _on_healed,
		InspirationUsedEvent: _on_inspiration_used,
		HideAttemptedEvent: _on_hide_attempted,
		RevealedEvent: _on_revealed,
		SearchedEvent: _on_searched,
		AttackedEmptyCellEvent: _on_attacked_empty_cell,
		DeathSaveEvent: _on_death_save,
		CombatantStabilizedEvent: _on_combatant_stabilized,
		CombatantRecoveredEvent: _on_combatant_recovered,
		CombatantKnockedOutEvent: _on_combatant_knocked_out,
		AftermathStartedEvent: _on_aftermath_started,
		CombatantDiedEvent: _on_combatant_died,
		StabilizeAttemptedEvent: _on_stabilize_attempted,
		InitiativeSwappedEvent: _on_initiative_swapped,
		HandsChangedEvent: _on_hands_changed,
		WeaponsDroppedEvent: _on_weapons_dropped,
		ReadiedEvent: _on_readied,
		ReadyTriggeredEvent: _on_ready_triggered,
		ReadiedTakenEvent: _on_readied_taken,
		SavingThrowEvent: _on_saving_throw,
		EscapeAttemptedEvent: _on_escape_attempted,
		GrappleEndedEvent: _on_grapple_ended,
		AssistGivenEvent: _on_assist_given,
		StudiedEvent: _on_studied,
		InfluencedEvent: _on_influenced,
		MagicMissileEvent: _on_magic_missile,
		ChargesSpentEvent: _on_charges_spent,
		ConcentrationSaveEvent: _on_concentration_save,
		ConcentrationLostEvent: _on_concentration_lost,
		CheckAssistedEvent: _on_check_assisted,
	}


## Magie préparée : les charges partent, le sort est gardé.
func _on_charges_spent(event: ChargesSpentEvent) -> void:
	_log.add_line(Texts.charges_spent_line(event))
	_refresh()


func _on_concentration_save(event: ConcentrationSaveEvent) -> void:
	_log.add_line(Texts.concentration_save_line(event))
	_last_roll.show_roll(
		Texts.concentration_save_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant) == event.success)
	)
	_refresh()


func _on_concentration_lost(event: ConcentrationLostEvent) -> void:
	_log.add_line(Texts.concentration_lost_line(event), LOG_MUTED_COLOR)
	_refresh()


## Projectile magique : le journal donne chaque fléchette ; les dégâts
## s'affichent ensuite, cible par cible (DamageDealtEvent).
func _on_magic_missile(event: MagicMissileEvent) -> void:
	_log.add_line(Texts.magic_missile_line(event))
	_last_roll.show_roll(Texts.magic_missile_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant)))
	AudioManager.play(AudioManager.SWING)
	if event.destroyed:
		_log.add_line(Texts.wand_crumbled_line(event), LOG_MUTED_COLOR)
	_refresh()


## Influencer : réussi, l'ennemi quitte le combat ; son pion et sa pastille
## disparaissent.
func _on_influenced(event: InfluencedEvent) -> void:
	_log.add_line(Texts.influenced_line(event))
	_last_roll.show_roll(
		Texts.influenced_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant) == event.success)
	)
	if event.success and _tokens.has(event.target):
		var token: TokenView = _tokens[event.target]
		_float(
			token.position,
			Texts.FLOAT_FLED if event.skill == CharacterDef.INTIMIDATION else Texts.FLOAT_SURRENDERED,
			FLOAT_HEAL_COLOR
		)
		_tokens.erase(event.target)
		token.queue_free()
		_initiative_bar.set_order(state.initiative)
	_refresh()


## Étudier : réussi, ce type de monstre est connu (PV exacts, fiche
## complète), et le reste pour toute l'histoire.
func _on_studied(event: StudiedEvent) -> void:
	_log.add_line(Texts.studied_line(event))
	_last_roll.show_roll(
		Texts.studied_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant) == event.success)
	)
	AudioManager.play(AudioManager.SEARCH)
	if event.success:
		if _story_mode:
			GameState.learn_monster(event.target.definition.id)
		_on_knowledge_changed()
	_refresh()


## Aider à un test : l'allié est aidé (pastille sur son pion).
func _on_assist_given(event: AssistGivenEvent) -> void:
	_log.add_line(Texts.assist_given_line(event))
	_refresh()


## L'aide sert : le test qui suit se lance avec l'avantage.
func _on_check_assisted(event: CheckAssistedEvent) -> void:
	_log.add_line(Texts.check_assisted_line(event), LOG_MUTED_COLOR)
	_refresh()


func _on_hands_changed(event: HandsChangedEvent) -> void:
	_log.add_line(Texts.hands_changed_line(event), LOG_MUTED_COLOR)


func _on_weapons_dropped(event: WeaponsDroppedEvent) -> void:
	_log.add_line(Texts.weapons_dropped_line(event), LOG_MUTED_COLOR)


## Agripper ou Pousser : l'attaquant s'élance, la cible fait son jet.
func _on_saving_throw(event: SavingThrowEvent) -> void:
	_log.add_line(Texts.saving_throw_line(event))
	_last_roll.show_roll(
		Texts.saving_throw_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant) == event.success)
	)
	AudioManager.play(AudioManager.SWING)
	await _tokens[event.source].lunge(_tokens[event.combatant].position)
	if event.success:
		AudioManager.play(AudioManager.MISS)
		_float(_tokens[event.combatant].position, Texts.FLOAT_MISS, FLOAT_MISS_COLOR)
	_refresh()


func _on_escape_attempted(event: EscapeAttemptedEvent) -> void:
	_log.add_line(Texts.escape_line(event))
	_last_roll.show_roll(
		Texts.escape_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant) == event.success)
	)
	_refresh()


func _on_grapple_ended(event: GrappleEndedEvent) -> void:
	var line := Texts.grapple_ended_line(event)
	if not line.is_empty():
		_log.add_line(line, LOG_MUTED_COLOR)
	_refresh()


func _on_initiative_rolled(event: InitiativeRolledEvent) -> void:
	_initiative_bar.set_order(event.entries)
	_log.add_line(Texts.initiative_line(event.entries), LOG_MUTED_COLOR)


func _on_stabilize_attempted(event: StabilizeAttemptedEvent) -> void:
	_log.add_line(Texts.stabilize_line(event), LOG_HEAL_COLOR if event.success else LOG_MUTED_COLOR)
	_last_roll.show_roll(
		Texts.stabilize_line(event), "", LastRollPanel.mood_of(_is_ours(event.patient) == event.success)
	)
	if event.success:
		AudioManager.play(AudioManager.HEAL)
	_tokens[event.patient].refresh()
	_refresh()


func _on_initiative_swapped(event: InitiativeSwappedEvent) -> void:
	_log.add_line(Texts.initiative_swapped_line(event), LOG_MUTED_COLOR)


func _on_turn_started(event: TurnStartedEvent) -> void:
	_help_armed = false
	_magic_charges = 0
	_study_armed = false
	_influence_armed = false
	if event.round != _logged_round:
		_logged_round = event.round
		_log.add_header(Texts.round_header(event.round))
	_log.add_line(Texts.turn_line(event), LOG_TURN_COLOR)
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
	_build_command_bar()


func _on_moved(event: MovedEvent) -> void:
	# Un ennemi caché se déplace sans être vu : son pion reste à sa
	# dernière position connue.
	if event.unseen and event.combatant.side != Combatant.Side.PLAYER:
		return
	_log.add_line(Texts.move_line(event))
	var points: Array[Vector2] = []
	for cell in event.path:
		points.append(_board.cell_center(cell))
	var token := _tokens[event.combatant]
	token.cell = event.path.back()
	await token.move_along(points)


func _on_attack_rolled(event: AttackRolledEvent) -> void:
	var result := event.result
	_log.add_line(Texts.attack_summary(result))
	_log.add_detail(Texts.attack_detail(result))
	var by_player := result.attacker.side == Combatant.Side.PLAYER
	_last_roll.show_roll(
		Texts.attack_summary(result),
		Texts.attack_detail(result),
		LastRollPanel.mood_of(by_player == result.is_hit, by_player and result.is_critical)
	)
	var target_token := _tokens[result.target]
	AudioManager.play(AudioManager.THROW if result.is_ranged else AudioManager.SWING)
	await _tokens[result.attacker].lunge(target_token.position)
	if not result.is_hit:
		AudioManager.play(AudioManager.MISS)
		_float(target_token.position, Texts.FLOAT_MISS, FLOAT_MISS_COLOR)
		return
	if result.is_critical:
		AudioManager.play(AudioManager.CRITICAL)
		_float(target_token.position + Vector2(0, -26), Texts.FLOAT_CRITICAL, FLOAT_CRITICAL_COLOR, 28)
		_shake()
	else:
		AudioManager.play(AudioManager.HIT)
	await target_token.flash()


func _on_damage_dealt(event: DamageDealtEvent) -> void:
	if event.is_graze:
		_log.add_line(Texts.graze_line(event))
		AudioManager.play(AudioManager.GRAZE)
		await _tokens[event.target].flash()
	_float(_tokens[event.target].position, "−%d" % event.amount, FLOAT_DAMAGE_COLOR)
	_tokens[event.target].refresh()
	_refresh()


func _on_effect_applied(event: EffectAppliedEvent) -> void:
	_log.add_line(Texts.effect_applied_line(event))
	_refresh()


func _on_healed(event: HealedEvent) -> void:
	_log.add_line(Texts.healed_line(event), LOG_HEAL_COLOR)
	_last_roll.show_roll(Texts.healed_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant)))
	_float(_tokens[event.combatant].position, "+%d" % event.amount, FLOAT_HEAL_COLOR)
	AudioManager.play(AudioManager.HEAL)
	_tokens[event.combatant].refresh()
	_refresh()


func _on_inspiration_used(event: InspirationUsedEvent) -> void:
	AudioManager.play(AudioManager.INSPIRATION)
	_log.add_line(Texts.inspiration_used_line(event), LOG_TURN_COLOR)


func _on_combatant_downed(event: CombatantDownedEvent) -> void:
	_log.add_line(Texts.downed_line(event.combatant), LOG_DOWN_COLOR)
	AudioManager.play(AudioManager.DOWN)
	_tokens[event.combatant].is_ghost = false
	await _tokens[event.combatant].fall()
	_refresh()


func _on_combatant_died(event: CombatantDiedEvent) -> void:
	_log.add_line(Texts.died_line(event), LOG_DOWN_COLOR)
	AudioManager.play(AudioManager.DEATH)
	_tokens[event.combatant].is_ghost = false
	await _tokens[event.combatant].die()
	_refresh()


func _on_combatant_stabilized(event: CombatantStabilizedEvent) -> void:
	_log.add_line(Texts.stabilized_line(event), LOG_MUTED_COLOR)
	_refresh()


## Option « Assommer » du volet Attaque : une intention, enregistrée comme
## un choix. Bascule l'intention du personnage (action gratuite).
func _on_knock_out_pressed() -> void:
	if _is_player_turn():
		_perform(SetLethalAction.new(_player, not _player.lethal))


func _on_combatant_knocked_out(event: CombatantKnockedOutEvent) -> void:
	_log.add_line(Texts.knocked_out_line(event), LOG_DOWN_COLOR)
	_tokens[event.combatant].refresh()
	await _tokens[event.combatant].fall()


func _on_aftermath_started(event: AftermathStartedEvent) -> void:
	_log.add_line(Texts.aftermath_line(event), LOG_TURN_COLOR)


func _on_combatant_recovered(event: CombatantRecoveredEvent) -> void:
	_log.add_line(Texts.recovered_line(event), LOG_HEAL_COLOR)
	AudioManager.play(AudioManager.HEAL)
	await _tokens[event.combatant].rise()
	_tokens[event.combatant].refresh()
	_refresh()


func _on_death_save(event: DeathSaveEvent) -> void:
	var revived := event.revived
	_log.add_line(Texts.death_save_line(event), LOG_HEAL_COLOR if revived else LOG_DOWN_COLOR)
	# Un jet lancé, pas un échec dû à des dégâts reçus à 0 PV.
	if event.natural > 0:
		_last_roll.show_roll(
			Texts.death_save_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant) == event.success, revived)
		)
	AudioManager.play(AudioManager.HEAL if revived else AudioManager.DEATH_SAVE)
	if revived:
		await _tokens[event.combatant].rise()
	_tokens[event.combatant].refresh()
	_refresh()


func _on_hide_attempted(event: HideAttemptedEvent) -> void:
	_log.add_line(Texts.hide_line(event), LOG_MUTED_COLOR)
	_last_roll.show_roll(Texts.hide_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant) == event.success))
	if event.success:
		AudioManager.play(AudioManager.HIDE)
		_tokens[event.combatant].is_ghost = true
	_refresh()


## Révélé : le pion quitte sa dernière position connue pour sa vraie case.
func _on_revealed(event: RevealedEvent) -> void:
	_log.add_line(Texts.revealed_line(event), LOG_TURN_COLOR)
	AudioManager.play(AudioManager.REVEAL)
	var token := _tokens[event.combatant]
	token.cell = event.cell
	token.position = _board.cell_center(event.cell)
	token.is_ghost = false
	_refresh()


func _on_searched(event: SearchedEvent) -> void:
	_log.add_line(Texts.search_line(event))
	_last_roll.show_roll(
		Texts.search_line(event), "", LastRollPanel.mood_of(_is_ours(event.combatant) != event.found.is_empty())
	)
	AudioManager.play(AudioManager.SEARCH)
	_refresh()


func _on_attacked_empty_cell(event: AttackedEmptyCellEvent) -> void:
	_log.add_line(Texts.empty_cell_attack_line(event))
	AudioManager.play(AudioManager.SWING)
	await _tokens[event.attacker].lunge(_board.cell_center(event.cell))
	_float(_board.cell_center(event.cell), Texts.FLOAT_MISS, FLOAT_MISS_COLOR)
	_refresh()


func _on_action_taken(event: ActionTakenEvent) -> void:
	_log.add_line(Texts.action_line(event))
	_refresh()


func _on_effect_ended(event: EffectEndedEvent) -> void:
	_log.add_line(Texts.effect_ended_line(event), LOG_MUTED_COLOR)
	_refresh()


func _on_reaction_triggered(event: ReactionTriggeredEvent) -> void:
	_log.add_line(Texts.reaction_triggered_line(event), LOG_MUTED_COLOR)


func _on_reaction_declined(event: ReactionDeclinedEvent) -> void:
	_log.add_line(Texts.reaction_declined_line(event), LOG_MUTED_COLOR)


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
	_log.add_line(Texts.end_line(event.winner), LOG_TURN_COLOR)
	AudioManager.play_jingle(
		AudioManager.VICTORY_JINGLE if event.winner == Combatant.Side.PLAYER else AudioManager.DEFEAT_JINGLE
	)
	combat_finished.emit(event.winner)


# --- Saisie du joueur ----------------------------------------------------------


func _is_player_turn() -> bool:
	return not _busy and not state.is_over and state.active() == _player


func _on_cell_clicked(cell: Vector2i) -> void:
	if _picking_ready_cell:
		ready_cell_picked.emit(cell)
		return
	if not _is_player_turn():
		return
	if _magic_charges > 0:
		_aim_dart(cell)
		return
	if _influence_armed:
		_influence_armed = false
		var urged := _enemy_token_at(cell)
		if urged != null:
			await _influence(urged)
		else:
			_set_hint("")
		return
	if _study_armed:
		_study_armed = false
		var studied := _enemy_token_at(cell)
		if studied != null:
			_perform(StudyAction.new(_player, studied))
		else:
			_set_hint("")
		return
	if _help_armed:
		_help_armed = false
		var occupant := state.combatant_at(cell)
		if occupant != null and not Stealth.is_hidden_from(state, occupant, _player):
			await _help(occupant)
		else:
			_set_hint("")
		return
	var action := _action_for_cell(cell)
	if action != null:
		_perform(action)


## Ce que fait un clic sur une case, d'après ce que le joueur voit :
## attaquer l'ennemi affiché, attaquer à l'aveugle la dernière position
## connue d'un ennemi caché (ou toute case avec Maj), sinon s'y déplacer.
func _action_for_cell(cell: Vector2i) -> Action:
	if cell == _player.position:
		return null
	# Un allié mourant au contact : on le stabilise (action Aider).
	var ally := state.combatant_at(cell)
	if ally != null and ally.side == _player.side and ally.is_dying():
		return HelpAction.new(_player, ally)
	var shown := _enemy_token_at(cell)
	# Agripper ou Pousser : seulement un ennemi qu'on voit.
	if _weapon.is_unarmed() and _unarmed_mode != WeaponDef.UNARMED_STRIKE and shown != null:
		var mode := (
			UnarmedStrikeAction.Mode.GRAPPLE
			if _unarmed_mode == UnarmedStrikeAction.GRAPPLE_ID
			else UnarmedStrikeAction.Mode.SHOVE
		)
		return UnarmedStrikeAction.new(_player, shown, mode)
	if shown != null and not Stealth.is_hidden_from(state, shown, _player):
		return _off_hand_or(AttackAction.new(_player, shown, _weapon))
	var hidden_enemy := not Stealth.hidden_enemies_of(state, _player).is_empty()
	if shown != null or (hidden_enemy and Input.is_key_pressed(KEY_SHIFT)):
		return _off_hand_or(AttackAction.at_cell(_player, cell, _weapon))
	return MoveAction.new(_player, cell)


## Action déjà utilisée : la même attaque, de la main libre (propriété
## Light), avec l'arme choisie si elle convient, sinon la première autre
## arme Légère possible. Sinon `attack`, refusée avec sa raison.
func _off_hand_or(attack: AttackAction) -> AttackAction:
	if not state.action_used or state.light_attack_weapon == null:
		return attack
	var candidates: Array[WeaponDef] = [_weapon]
	candidates.append_array(_player.weapons)
	var first: AttackAction = null
	for weapon in candidates:
		var off_hand := AttackAction.new(_player, attack.target, weapon)
		off_hand.cell = attack.cell
		off_hand.off_hand = true
		if first == null:
			first = off_hand
		if off_hand.validate(state).is_empty():
			return off_hand
	return first


## Ennemi vivant dont le pion est affiché sur cette case (éventuellement à
## sa dernière position connue, s'il est caché), ou `null`.
func _enemy_token_at(cell: Vector2i) -> Combatant:
	for combatant: Combatant in _tokens:
		if combatant.side != _player.side and not combatant.is_dead and _tokens[combatant].cell == cell:
			return combatant
	return null


func _on_cell_hovered(cell: Vector2i) -> void:
	_hovered_cell = cell
	# Hors de son tour, la ligne d'aide garde son message (« Tour de
	# l'adversaire… ») : seuls la bulle et les aperçus s'effacent.
	_clear_hover(_is_player_turn())
	if not _is_player_turn() or cell == BoardView.NO_CELL or _sheet.visible:
		return
	if _help_armed:
		_set_hint(Texts.HELP_ARMED_HINT)
		return
	if _study_armed:
		_set_hint(Texts.STUDY_ARMED_HINT)
		return
	if _magic_charges > 0:
		_set_hint(Texts.magic_aim_hint(_magic_targets, MagicAction.darts_for(_magic_charges)))
		return
	if _influence_armed:
		_set_hint(Texts.INFLUENCE_ARMED_HINT)
		return
	var shown := _enemy_token_at(cell)
	if shown != null:
		_hover_enemy(shown, cell)
		return
	var occupant := state.combatant_at(cell)
	if occupant != null and occupant.side == _player.side:
		_hover_ally(occupant)
		return
	_hover_ground(cell)


## Clic droit : la fiche du combattant visible sur cette case (un ennemi
## caché n'en a pas : on ne sait pas qui il est ni s'il est là).
func _on_cell_right_clicked(cell: Vector2i) -> void:
	if _picking_ready_cell:
		ready_cell_picked.emit(BoardView.NO_CELL)
		return
	if not _is_player_turn():
		return
	var combatant := state.combatant_at(cell)
	if combatant != null:
		_open_sheet(combatant)


## Fiche d'un combattant (clic droit sur son pion ou sa pastille), pendant
## son tour.
func _open_sheet(combatant: Combatant) -> void:
	if not _is_player_turn() or Stealth.is_hidden_from(state, combatant, _player):
		return
	var is_enemy := combatant.side != _player.side
	_tooltip.hide_content()
	_action_tip.hide_content()
	_sheet.open(
		Texts.combatant_sheet(combatant, state, is_enemy, _shows_exact_hp(combatant)), _board_area.get_global_rect()
	)


## Survol d'une pastille d'initiative : son pion s'illumine, et une bulle
## sous la pastille dit qui il est (comme au survol du pion).
func _on_chip_hovered(combatant: Combatant, rect: Rect2) -> void:
	_on_chip_unhovered()
	var token := _tokens[combatant]
	token.highlighted = true
	var body := Texts.unit_body(
		combatant,
		Effects.effects_on(state, combatant),
		GridPathfinder.chebyshev(_player.position, token.cell),
		_shows_exact_hp(combatant)
	)
	if combatant.side != _player.side and Stealth.is_hidden_from(state, combatant, _player):
		body = Texts.TOOLTIP_HIDDEN
	_action_tip.show_near(Texts.unit_title(combatant, combatant.side != _player.side), body, rect)


func _on_chip_unhovered() -> void:
	for combatant: Combatant in _tokens:
		_tokens[combatant].highlighted = false
	_action_tip.hide_content()


## Vue tactique : nature des cases, zones de menace de tous les ennemis
## (pour le personnage commandé), nom et PV au-dessus de chaque pion.
func _set_tactical(enabled: bool) -> void:
	_tactical = enabled and state != null
	_board.tactical = _tactical
	var threats: Array[Vector2i] = []
	if _tactical:
		threats.assign(OpportunityAttacks.threat_cells(state, _player).keys())
	_board.tactical_threats = threats
	for combatant: Combatant in _tokens:
		var visible_token := not combatant.is_dead and not Stealth.is_hidden_from(state, combatant, _player)
		_tokens[combatant].label_text = (
			Texts.tactical_label(combatant, _shows_exact_hp(combatant)) if _tactical and visible_token else ""
		)
		_tokens[combatant].label_below = _tokens[combatant].cell.y == 0
	if _tactical:
		_set_hint(Texts.TACTICAL_LEGEND)
	elif state != null:
		_on_cell_hovered(_hovered_cell)


## Curseur de la souris : une main si le clic fait quelque chose, un sens
## interdit s'il serait refusé, la flèche ailleurs.
func _set_cursor(shape: Input.CursorShape) -> void:
	_cursor_shape = shape
	Input.set_default_cursor_shape(shape)


## Efface la bulle et les aperçus du survol précédent. `clear_hint` : la
## ligne d'aide revient au rappel des gestes (pendant son tour) ou se vide.
func _clear_hover(clear_hint: bool = true) -> void:
	_set_cursor(Input.CURSOR_ARROW)
	_tooltip.hide_content()
	_tooltip.keep_clear = Rect2()
	_board.path_preview = []
	_board.path_warning = false
	_board.path_cost = 0
	_board.threat_preview = []
	_board.aim = []
	_board.cover_marks = []
	if clear_hint and not _hint_warning:
		_set_hint(_idle_hint())


## Survol d'un ennemi (ou de sa dernière position connue s'il est caché) :
## qui il est, puis la prévision de l'attaque avec l'arme choisie. Tout vient
## du moteur (AttackEstimate).
func _hover_enemy(enemy: Combatant, cell: Vector2i) -> void:
	var body := Texts.unit_body(
		enemy,
		Effects.effects_on(state, enemy),
		GridPathfinder.chebyshev(_player.position, cell),
		_shows_exact_hp(enemy)
	)
	if Stealth.is_hidden_from(state, enemy, _player):
		body = Texts.TOOLTIP_HIDDEN
	var action := _action_for_cell(cell)
	var attack := action as AttackAction
	var reason := action.validate(state)
	_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	if not reason.is_empty():
		body += "\n" + Texts.refusal(reason)
	elif action is UnarmedStrikeAction:
		body += "\n" + _unarmed_estimate(action as UnarmedStrikeAction)
	elif attack.is_blind():
		body += "\n" + Texts.blind_attack_hint(attack.weapon)
	else:
		var estimate := AttackEstimate.of(state, _player, attack.target, attack.weapon, attack.off_hand)
		body += "\n" + Texts.attack_tooltip(attack.weapon, estimate, attack.off_hand)
		var plan := attack.hands_plan(state)
		if not plan.steps.is_empty():
			body += "\n" + Texts.colored(Texts.hands_plan_line(plan), Palette.MUTED)
		if GridPathfinder.chebyshev(_player.position, enemy.position) > 1:
			_board.aim = [_player.position, enemy.position]
		_board.cover_marks = estimate.cover_cells
		_tooltip.keep_clear = _cells_rect([_player.position, enemy.position])
	_show_unit_tooltip(enemy, body)


## Prévision d'Agripper ou de Pousser : chance que la cible rate sa
## sauvegarde (avec le jet qu'elle choisira), et ce qui l'attend. Tout vient
## du moteur (SavingThrows, CombatState.push_cell).
func _unarmed_estimate(strike: UnarmedStrikeAction) -> String:
	var target := strike.target
	var dc := UnarmedStrikeAction.dc(_player)
	var ability := SavingThrows.choice(state, target, dc)
	var text := Texts.unarmed_tooltip(
		_unarmed_mode,
		dc,
		ability,
		SavingThrows.bonus(target, ability),
		SavingThrows.fail_chance(state, target, dc),
		SavingThrows.auto_fails(target, ability),
		Grappling.push_cell(state, _player, target) != CombatState.NO_CELL
	)
	var plan := strike.hands_plan(state)
	if not plan.steps.is_empty():
		text += "\n" + Texts.colored(Texts.hands_plan_line(plan), Palette.MUTED)
	return text


## Survol d'un allié (ou du personnage commandé) : PV, effets, jets contre la
## mort ; s'il est mourant, la chance de le stabiliser.
func _hover_ally(ally: Combatant) -> void:
	var distance := GridPathfinder.chebyshev(_player.position, ally.position)
	var body := Texts.unit_body(ally, Effects.effects_on(state, ally), distance, true)
	if ally == _player:
		body += "\n" + Texts.colored(Texts.TOOLTIP_YOUR_TURN, Palette.MUTED)
	else:
		var action := _action_for_cell(ally.position)
		if action is HelpAction:
			var reason := action.validate(state)
			body += "\n" + (Texts.stabilize_hint(_player, ally) if reason.is_empty() else Texts.refusal(reason))
			_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	_show_unit_tooltip(ally, body)


func _show_unit_tooltip(combatant: Combatant, body: String) -> void:
	var items := GroundItems.items_at(state, combatant.position)
	if not items.is_empty() and not Stealth.is_hidden_from(state, combatant, _player):
		body += "\n" + Texts.colored(Texts.ground_line(items), Palette.MUTED)
	var fraction := _hp_fraction(combatant)
	_tooltip.show_content(
		Texts.unit_title(combatant, combatant.side != _player.side), body, fraction, TokenView.hp_color(fraction)
	)


## Survol d'une case sans combattant visible : le trajet et son coût sur le
## plateau ; une bulle seulement si la case a une règle (arbre, palissade,
## broussailles) ou si le trajet provoque une attaque d'opportunité.
func _hover_ground(cell: Vector2i) -> void:
	var info := CellInfo.of(state, cell, _player)
	var lines: PackedStringArray = []
	if info.has_rule():
		lines.append(Texts.terrain_rule(info.terrain))
	var items := GroundItems.items_at(state, cell)
	if not items.is_empty():
		lines.append(Texts.ground_line(items))
	var move := _action_for_cell(cell)
	var reason := move.validate(state)
	_set_cursor(Input.CURSOR_POINTING_HAND if reason.is_empty() else Input.CURSOR_FORBIDDEN)
	if move is MoveAction and reason.is_empty():
		var path := Movement.find_path(state, _player, cell)
		var attackers := OpportunityAttacks.opportunity_attackers(state, _player, path)
		_board.path_preview = path
		_board.path_cost = Movement.path_cost(state, _player, path)
		_board.path_warning = not attackers.is_empty()
		var shown: Array[Vector2i] = [_player.position]
		shown.append_array(path)
		_tooltip.keep_clear = _cells_rect(shown)
		if not attackers.is_empty():
			lines.append(Texts.opportunity_warning(attackers))
			_board.threat_preview = _threat_cells_of(attackers)
		var dragged := Grappling.grappled_by(state, _player)
		if not dragged.is_empty():
			lines.append(Texts.drag_note(dragged))
	elif not info.blocks_movement:
		_set_hint(Texts.reason(reason))
	if not Stealth.hidden_enemies_of(state, _player).is_empty():
		var hints: PackedStringArray = []
		if not _hint_label.text.is_empty() and _hint_label.text != _idle_hint():
			hints.append(_hint_label.text)
		hints.append(Texts.BLIND_ATTACK_SHIFT_HINT)
		_set_hint("\n".join(hints))
	if not lines.is_empty():
		var title := (
			Texts.terrain_title(info.terrain)
			if info.has_rule()
			else (Texts.GROUND_LABEL if not items.is_empty() else "")
		)
		_tooltip.show_content(title, "\n".join(lines))


## Rectangle global qui englobe ces cases du plateau : ce que la bulle doit
## éviter de cacher.
func _cells_rect(cells: Array[Vector2i]) -> Rect2:
	var rect := Rect2(_board.to_global(Vector2(cells[0]) * BoardView.CELL_SIZE), Vector2.ONE * BoardView.CELL_SIZE)
	for cell in cells:
		rect = rect.merge(
			Rect2(_board.to_global(Vector2(cell) * BoardView.CELL_SIZE), Vector2.ONE * BoardView.CELL_SIZE)
		)
	return rect


## Cases menacées par ces ennemis : celles qu'on ne quitte pas sans risque.
func _threat_cells_of(attackers: Array[Combatant]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var threats := OpportunityAttacks.threat_cells(state, _player)
	for cell: Vector2i in threats:
		for attacker: Combatant in threats[cell]:
			if attackers.has(attacker):
				cells.append(cell)
				break
	return cells


## Du camp du joueur ? (couleur du bandeau du dernier jet)
static func _is_ours(combatant: Combatant) -> bool:
	return combatant.side == Combatant.Side.PLAYER


## Les PV de ce combattant sont-ils montrés en chiffres ? Toujours pour les
## personnages du joueur ; pour un monstre, une fois son type étudié.
func _shows_exact_hp(combatant: Combatant) -> bool:
	return combatant.side == Combatant.Side.PLAYER or Knowledge.knows(state, combatant.definition)


## Remplissage de la barre de PV montrée pour ce combattant.
func _hp_fraction(combatant: Combatant) -> float:
	if _shows_exact_hp(combatant):
		return clampf(float(combatant.hp) / combatant.definition.max_hp, 0.0, 1.0)
	return HealthStatus.bar_fraction(HealthStatus.of_combatant(combatant))


## Un type de monstre vient d'être étudié : ses PV s'affichent en chiffres
## partout.
func _on_knowledge_changed() -> void:
	for combatant: Combatant in _tokens:
		_tokens[combatant].exact_hp = _shows_exact_hp(combatant)
	if state != null:
		_initiative_bar.refresh(state, _player)
		_on_cell_hovered(_hovered_cell)
		if _tactical:
			_set_tactical(true)


## Barre de commandes du personnage commandé (voir CommandBar) : le volet
## Attaque (ses armes, puis la frappe à mains nues et ses options), puis les
## actions à leur rang, chacune avec sa touche fixe. L'arme choisie sert à
## attaquer ; en changer ne coûte rien (voir docs/rules-deviations.md).
func _build_command_bar() -> void:
	_command_bar.clear()
	_weapon_buttons.clear()
	_unarmed_buttons.clear()
	_action_buttons.clear()
	_action_factories.clear()
	_clear_action_preview()
	# Armes et options à mains nues forment un seul choix.
	var group := ButtonGroup.new()
	_command_bar.add_attack_header(Texts.SECTION_WEAPONS)
	var weapons := _attack_weapons()
	for i in weapons.size():
		var weapon := weapons[i]
		var button := _make_choice_button(group)
		if Icons.has_icon(weapon.id):
			button.icon = Icons.of(weapon.id)
		button.pressed.connect(_on_weapon_pressed.bind(weapon))
		button.mouse_entered.connect(_on_weapon_hovered.bind(weapon, button))
		if i < KeyMap.WEAPON_KEYS.size():
			_command_bar.add_action(
				button,
				CommandBar.Tier.ATTACK,
				_key_shortcut(KeyMap.WEAPON_KEYS[i], true),
				KeyMap.physical_label(KeyMap.WEAPON_KEYS[i])
			)
		else:
			_command_bar.add_action(button, CommandBar.Tier.ATTACK, null, "")
		_weapon_buttons[weapon] = button
	_command_bar.add_attack_header(Texts.UNARMED_SECTION)
	for i in UNARMED_MODES.size():
		var mode := UNARMED_MODES[i]
		var button := _make_choice_button(group)
		button.text = Texts.UNARMED_DAMAGE if mode == WeaponDef.UNARMED_STRIKE else Texts.UNARMED_MODE_NAMES[mode]
		button.icon = Icons.of(mode)
		button.pressed.connect(_on_unarmed_pressed.bind(mode))
		button.mouse_entered.connect(_on_unarmed_hovered.bind(mode, button))
		_command_bar.add_action(
			button,
			CommandBar.Tier.ATTACK,
			_key_shortcut(KeyMap.UNARMED_KEYS[i], true),
			KeyMap.physical_label(KeyMap.UNARMED_KEYS[i])
		)
		_unarmed_buttons[mode] = button
	# Option : assommer plutôt que tuer. Hors du choix d'arme (pas de groupe).
	_command_bar.add_attack_header(Texts.SECTION_ATTACK_OPTION)
	_knock_out_button = _make_bar_button()
	_knock_out_button.toggle_mode = true
	_knock_out_button.text = Texts.KNOCK_OUT
	_knock_out_button.icon = Icons.of(Texts.KNOCK_OUT_ID)
	_knock_out_button.add_child(_cost_stripe(Palette.FREE))
	_knock_out_button.pressed.connect(_on_knock_out_pressed)
	_knock_out_button.mouse_entered.connect(
		func() -> void:
			_show_button_tip(
				Texts.action_tip_title(Texts.KNOCK_OUT, Texts.COST_FREE, Palette.FREE),
				Texts.KNOCK_OUT_TOOLTIP,
				_knock_out_button
			)
	)
	_knock_out_button.mouse_exited.connect(func() -> void: _action_tip.hide_content())
	_command_bar.add_action(
		_knock_out_button,
		CommandBar.Tier.ATTACK,
		_key_shortcut(KeyMap.KNOCK_OUT_KEY, true),
		KeyMap.physical_label(KeyMap.KNOCK_OUT_KEY)
	)

	for kind in StandardAction.ALL:
		_action_factories[kind] = func() -> Action: return StandardAction.new(_player, kind)
	_action_factories[SearchAction.ID] = func() -> Action: return SearchAction.new(_player)
	_action_factories[HideAction.ID] = func() -> Action: return HideAction.new(_player)
	_action_factories[HelpAction.ID] = _help_for_button
	_action_factories[StandUpAction.ID] = func() -> Action: return StandUpAction.new(_player)
	_action_factories[InteractAction.ID] = _interaction_for_button
	_action_factories[Texts.PICK_UP_ID] = _pick_up_for_button
	_action_factories[EscapeGrappleAction.ID] = func() -> Action: return EscapeGrappleAction.new(_player)
	_action_factories[StudyAction.ID] = _study_for_button
	_action_factories[InfluenceAction.ID] = _influence_for_button
	_action_factories[MagicAction.ID] = _magic_for_button
	_action_factories[ReleaseGrappleAction.ID] = _release_for_button
	# Préparer : sa réponse et son déclencheur se choisissent ensuite ; le
	# bouton ne vérifie que l'action du tour.
	_action_factories[ReadyAction.ID] = func() -> Action:
		return ReadyAction.new(_player, ReadyAction.ATTACK, ReadyAction.ADJACENT)
	var common: Array[StringName] = COMMON_ACTIONS.duplicate()
	if _player.definition.second_wind_uses > 0:
		_action_factories[Texts.SECOND_WIND_ID] = func() -> Action: return SecondWindAction.new(_player)
		common.append(Texts.SECOND_WIND_ID)
	for id in common:
		_add_action_button(id, CommandBar.Tier.COMMON)
	for id in SITUATIONAL_ACTIONS:
		_add_action_button(id, CommandBar.Tier.SITUATIONAL)
	for id in MORE_ACTIONS:
		_add_action_button(id, CommandBar.Tier.MORE)


## Bouton d'arme ou d'option à mains nues, dans le volet Attaque.
func _make_choice_button(group: ButtonGroup) -> Button:
	var button := _make_bar_button()
	button.toggle_mode = true
	button.button_group = group
	button.add_child(_cost_stripe(Palette.FREE))
	button.mouse_exited.connect(func() -> void: _action_tip.hide_content())
	return button


func _on_unarmed_pressed(mode: StringName) -> void:
	_weapon = WeaponDef.unarmed_strike()
	_unarmed_mode = mode
	_refresh()


func _on_unarmed_hovered(mode: StringName, button: Button) -> void:
	_clear_action_preview()
	var title := Texts.action_tip_title(Texts.UNARMED_MODE_NAMES[mode], Texts.COST_FREE, Palette.FREE)
	var body := Texts.unarmed_mode_tooltip(_player, mode, UnarmedStrikeAction.dc(_player))
	_show_button_tip(title, body, button)


## Survol du bouton Attaque : l'arme ou l'option choisie, et comment s'en
## servir. Rien quand son volet est ouvert (la bulle le cacherait).
func _on_attack_hovered() -> void:
	if _command_bar.is_flyout_open() or state == null:
		return
	_clear_action_preview()
	var body := ""
	if _weapon.is_unarmed():
		body = Texts.unarmed_mode_tooltip(_player, _unarmed_mode, UnarmedStrikeAction.dc(_player))
	else:
		body = Texts.weapon_tooltip(_player, _weapon)
	body += "\n" + Texts.colored(Texts.ATTACK_SLOT_HINT, Palette.MUTED)
	if _has_off_hand():
		body += "\n" + Texts.colored(Texts.OFF_HAND_REMINDER_TOOLTIP, Palette.MUTED)
	_show_button_tip(
		Texts.action_tip_title(Texts.ATTACK_TITLE, Texts.COST_ACTION, Palette.ACTION), body, _command_bar.attack_button
	)


## Bulle d'un bouton de la barre : au-dessus du bouton, ou à droite de son
## volet.
## Bulle d'un bouton de la barre : en bas du panneau droit, jamais sur le
## plateau (l'aperçu de l'action s'y dessine). Au-dessus d'un volet ouvert
## qui déborde sur le panneau.
func _show_button_tip(title: String, body: String, _button: Button) -> void:
	var area := _side_panel.get_global_rect()
	var flyout := _command_bar.open_flyout_rect()
	if flyout.has_area() and flyout.intersects(area):
		area.size.y = minf(area.size.y, flyout.position.y - area.position.y)
	_action_tip.show_in(title, body, area)


## Une action de situation se présente-t-elle ? Sinon son bouton est
## masqué. On ne fait que lire l'état : la règle reste dans `validate`.
func _situation_applies(id: StringName) -> bool:
	match id:
		SearchAction.ID:
			return not Stealth.hidden_enemies_of(state, _player).is_empty()
		Texts.PICK_UP_ID:
			return not GroundItems.items_in_reach(state, _player).is_empty()
		StandUpAction.ID:
			return Effects.has_effect(state, _player, Effect.PRONE)
		MagicAction.ID:
			return MagicAction.magic_item_of(_player) != null
		EscapeGrappleAction.ID:
			return Grappling.is_grappled(state, _player)
		ReleaseGrappleAction.ID:
			return not Grappling.grappled_by(state, _player).is_empty()
	return true


## Gestes possibles avec le bouton Interagir : sortir une arme rangée,
## ranger une arme tenue, ramasser une arme à portée de main.
func _interactions() -> Array[InteractAction]:
	var found: Array[InteractAction] = []
	var candidates: Array[InteractAction] = []
	for weapon in _player.weapons:
		candidates.append(InteractAction.draw(_player, weapon))
	var stowable: Array[WeaponDef] = []
	for weapon in _player.held:
		if not stowable.has(weapon):
			stowable.append(weapon)
			candidates.append(InteractAction.stow(_player, weapon))
	var offered: Dictionary[String, bool] = {}
	for item in GroundItems.items_in_reach(state, _player):
		var key := "%s %s" % [item.weapon.id, item.cell]
		if not offered.has(key):
			offered[key] = true
			candidates.append(InteractAction.pick_up(_player, item.weapon.id, item.cell))
	for action in candidates:
		if action.validate(state).is_empty():
			found.append(action)
	return found


## Pour le bouton Interagir : un geste possible s'il y en a, sinon un
## ramassage sans objet, refusé avec sa raison.
func _interaction_for_button() -> Action:
	var possible := _interactions()
	if not possible.is_empty():
		return possible[0]
	return InteractAction.new(_player, HandStep.new(HandStep.Kind.PICK_UP, null, _player.position))


## Ramassages possibles maintenant (une arme à portée de main).
func _pick_ups() -> Array[InteractAction]:
	var found: Array[InteractAction] = []
	for action in _interactions():
		if action.step.kind == HandStep.Kind.PICK_UP:
			found.append(action)
	return found


## Pour le bouton Ramasser : un ramassage possible s'il y en a, sinon celui
## d'une arme à portée, refusé avec sa raison (interaction déjà faite…).
func _pick_up_for_button() -> Action:
	var possible := _pick_ups()
	if not possible.is_empty():
		return possible[0]
	var items := GroundItems.items_in_reach(state, _player)
	if not items.is_empty():
		return InteractAction.pick_up(_player, items[0].weapon.id, items[0].cell)
	return InteractAction.new(_player, HandStep.new(HandStep.Kind.PICK_UP, null, _player.position))


## Pour le bouton Lâcher prise : la première créature agrippée, ou aucune
## (refusé avec sa raison).
func _release_for_button() -> Action:
	var held := Grappling.grappled_by(state, _player)
	return ReleaseGrappleAction.new(_player, held[0] if not held.is_empty() else null)


## Deux armes légères : l'attaque de la main libre est possible.
func _has_off_hand() -> bool:
	var light := 0
	for weapon in _player.weapons:
		if weapon.properties.has(WeaponDef.LIGHT):
			light += 1
	return light >= 2


## Couleur du coût d'une action : son liseré et le titre de sa bulle.
static func _cost_color(id: StringName) -> Color:
	match Texts.ACTION_COSTS[id]:
		Texts.COST_ACTION:
			return Palette.ACTION
		Texts.COST_BONUS:
			return Palette.BONUS_ACTION
		Texts.COST_FREE:
			return Palette.FREE
	return Palette.MOVEMENT


## Bouton d'une action, rangé à son rang dans la barre, avec sa touche fixe
## et un liseré à la couleur de son coût.
func _add_action_button(id: StringName, tier: CommandBar.Tier) -> Button:
	var button := _make_bar_button()
	button.text = Texts.action_name(id)
	button.icon = Icons.of(id)
	button.add_child(_cost_stripe(_cost_color(id)))
	button.pressed.connect(_on_action_pressed.bind(id))
	button.mouse_entered.connect(_on_action_hovered.bind(id, button))
	button.mouse_exited.connect(_on_action_unhovered.bind(button))
	if KeyMap.ACTION_KEYS.has(id):
		_command_bar.add_action(
			button, tier, _key_shortcut(KeyMap.ACTION_KEYS[id]), OS.get_keycode_string(KeyMap.ACTION_KEYS[id])
		)
	elif KeyMap.PHYSICAL_ACTION_KEYS.has(id):
		_command_bar.add_action(
			button,
			tier,
			_key_shortcut(KeyMap.PHYSICAL_ACTION_KEYS[id], true),
			KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[id])
		)
	else:
		_command_bar.add_action(button, tier, null, "")
	_action_buttons[id] = button
	return button


## Liseré coloré sur le bord gauche d'un bouton : le coût se lit sans texte.
static func _cost_stripe(color: Color) -> ColorRect:
	var stripe := ColorRect.new()
	stripe.color = color
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Note Godot : les ancres collent le liseré au bord gauche, sur toute la
	# hauteur du bouton, quelle que soit sa taille.
	stripe.anchor_bottom = 1.0
	stripe.offset_left = 3.0
	stripe.offset_top = 4.0
	stripe.offset_right = 7.0
	stripe.offset_bottom = -4.0
	return stripe


## Survol d'un bouton d'action : sa bulle (coût, effet, raison d'un refus) et
## son aperçu sur le plateau.
func _on_action_hovered(id: StringName, button: Button) -> void:
	_hovered_action = id
	_hovered_action_button = button
	_show_action_preview()


func _on_action_unhovered(button: Button) -> void:
	if button == _hovered_action_button:
		_clear_action_preview()


func _clear_action_preview() -> void:
	_hovered_action = &""
	_hovered_action_button = null
	if _action_tip != null:
		_action_tip.hide_content()
	_board.reach_preview = []
	_board.hiding_preview = []
	_board.ring_cells = []
	_board.threats_faded = false
	_board.threat_preview = []


func _show_action_preview() -> void:
	var id := _hovered_action
	if id.is_empty() or state == null:
		return
	_board.reach_preview = []
	_board.hiding_preview = []
	_board.ring_cells = []
	_board.threats_faded = false
	_board.threat_preview = []
	var action: Action = _action_factories[id].call()
	var reason := action.validate(state)
	var lines: PackedStringArray = [Texts.ACTION_DESCRIPTIONS[id]]
	if _is_player_turn():
		var preview := _action_preview_text(id)
		if not preview.is_empty():
			lines.append(Texts.colored(preview, Palette.ALLY))
	if not reason.is_empty():
		lines.append(Texts.refusal(reason))
	var cost: String = Texts.ACTION_COSTS[id]
	var color := _cost_color(id)
	if id == InteractAction.ID or id == Texts.PICK_UP_ID:
		var utilize := InteractAction.needs_utilize(state)
		cost = Texts.COST_UTILIZE if utilize else Texts.COST_FREE
		color = Palette.ACTION if utilize else Palette.FREE
	_show_button_tip(
		Texts.action_tip_title(Texts.action_name(id), cost, color), "\n".join(lines), _hovered_action_button
	)


## Aperçu d'une action sur le plateau, et sa phrase pour la bulle. Tout vient
## du moteur : portée, menaces, qui nous voit, cases pour se cacher.
func _action_preview_text(id: StringName) -> String:
	match id:
		StandardAction.DASH:
			var speed := state.speed_in_squares(_player)
			var current := Movement.reachable_cells(state)
			var extended := Movement.reachable_from(state, _player, _player.position, state.movement_left + speed)
			var extra: Array[Vector2i] = []
			for cell: Vector2i in extended:
				if not current.has(cell):
					extra.append(cell)
			_board.reach_preview = extra
			return Texts.preview_dash(state.movement_left, state.movement_left + speed)
		StandardAction.DISENGAGE:
			var threats := OpportunityAttacks.threat_cells(state, _player)
			var cells: Array[Vector2i] = []
			var threatening: Array[Combatant] = []
			for cell: Vector2i in threats:
				cells.append(cell)
				for enemy: Combatant in threats[cell]:
					if not threatening.has(enemy):
						threatening.append(enemy)
			_board.threat_preview = cells
			_board.threats_faded = true
			return Texts.preview_disengage(threatening)
		StandardAction.DODGE:
			var seeing := Stealth.enemies_seeing(state, _player)
			_board.ring_cells = _token_cells(seeing)
			return Texts.preview_dodge(seeing)
		HideAction.ID:
			_board.hiding_preview = Stealth.hiding_cells(state, _player)
			var seeing := Stealth.enemies_seeing(state, _player)
			_board.ring_cells = _token_cells(seeing)
			var here := Texts.PREVIEW_HIDE_HERE if seeing.is_empty() else Texts.preview_hide_seen(seeing)
			return "%s\n%s" % [Texts.PREVIEW_HIDE_CELLS, here]
		InfluenceAction.ID:
			var urged := _influence_targets()
			_board.ring_cells = _token_cells(urged)
			return Texts.PREVIEW_INFLUENCE if not urged.is_empty() else ""
		StudyAction.ID:
			var unknown: Array[Combatant] = []
			for enemy in state.living_enemies_of(_player):
				if Targeting.can_see(state, _player, enemy) and not Knowledge.knows(state, enemy.definition):
					unknown.append(enemy)
			_board.ring_cells = _token_cells(unknown)
			return Texts.PREVIEW_STUDY if not unknown.is_empty() else ""
		HelpAction.ID:
			var targets: Array[Combatant] = []
			for help in _help_targets():
				targets.append(help.target)
			_board.ring_cells = _token_cells(targets)
			return Texts.PREVIEW_HELP if not targets.is_empty() else ""
		SearchAction.ID:
			var hidden := Stealth.hidden_enemies_of(state, _player)
			_board.ring_cells = _token_cells(hidden)
			return Texts.preview_search(hidden.size())
		StandUpAction.ID:
			return Texts.preview_stand_up(StandUpAction.cost(state, _player))
		InteractAction.ID, Texts.PICK_UP_ID:
			var options: PackedStringArray = []
			var cells: Array[Vector2i] = []
			for action in _interactions() if id == InteractAction.ID else _pick_ups():
				options.append(Texts.hand_step_option(action.step))
				if action.step.kind == HandStep.Kind.PICK_UP:
					cells.append(action.step.cell)
			_board.reach_preview = cells
			return "\n".join(options)
	return ""


## Cases où sont affichés les pions de ces combattants (la dernière position
## connue pour un caché).
func _token_cells(combatants: Array[Combatant]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in combatants:
		cells.append(_tokens[combatant].cell)
	return cells


## Vide une barre de boutons avant de la reconstruire pour un autre
## personnage.
##
## Note Godot : queue_free libère le nœud à la fin de l'image en cours ; on
## le retire d'abord de la barre pour qu'il n'y prenne plus de place.
static func _clear_bar(bar: Container) -> void:
	for child in bar.get_children():
		bar.remove_child(child)
		child.queue_free()


func _make_bar_button() -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, CommandBar.BUTTON_HEIGHT)
	button.add_theme_font_size_override(&"font_size", 16)
	# Le texte ne fixe pas la largeur : trop long, il est coupé par « … ».
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return button


# Note Godot : un Shortcut associé à un bouton le déclenche quand la touche
# est pressée, même sans focus, tant que le bouton est actif et visible.
# `physical` : la touche est repérée par sa position sur le clavier, quelle
# que soit la disposition (AZERTY, QWERTY…).
static func _key_shortcut(key: Key, physical: bool = false) -> Shortcut:
	var event := InputEventKey.new()
	if physical:
		event.physical_keycode = key
	else:
		event.keycode = key
	var shortcut := Shortcut.new()
	shortcut.events = [event]
	return shortcut


func _on_action_pressed(id: StringName) -> void:
	if not _is_player_turn():
		return
	if id == InteractAction.ID or id == Texts.PICK_UP_ID:
		var possible := _interactions() if id == InteractAction.ID else _pick_ups()
		if possible.size() == 1:
			_perform(possible[0])
		elif possible.size() > 1:
			var options: PackedStringArray = []
			for action in possible:
				options.append(Texts.hand_step_option(action.step))
			var picked := await _ask_choice(Texts.INTERACT_PROMPT, options, true)
			if picked >= 0:
				_perform(possible[picked])
		else:
			_set_hint(Texts.reason(_action_from_factory(id).validate(state)), true)
		return
	if id == ReadyAction.ID:
		if _action_from_factory(id).validate(state).is_empty():
			await _choose_ready()
		else:
			_set_hint(Texts.reason(_action_from_factory(id).validate(state)), true)
		return
	if id == MagicAction.ID:
		await _choose_magic()
		return
	if id == InfluenceAction.ID:
		# Un seul ennemi prêt à céder : on lui parle. Sinon, on le désigne.
		var urged := _influence_targets()
		if urged.size() == 1:
			await _influence(urged[0])
		else:
			_influence_armed = not urged.is_empty()
			_set_hint(
				(
					Texts.INFLUENCE_ARMED_HINT
					if _influence_armed
					else Texts.reason(_influence_for_button().validate(state))
				),
				not _influence_armed
			)
		return
	if id == StudyAction.ID:
		# Un seul ennemi à étudier : on l'étudie. Sinon, on le désigne.
		var studies := _study_targets()
		if studies.size() == 1:
			_perform(studies[0])
		else:
			_study_armed = not studies.is_empty()
			_set_hint(
				Texts.STUDY_ARMED_HINT if _study_armed else Texts.reason(_study_for_button().validate(state)),
				not _study_armed
			)
		return
	if id == HelpAction.ID:
		# Une seule créature à aider : on l'aide. Sinon, on la désigne.
		var targets := _help_targets()
		if targets.size() == 1:
			await _help(targets[0].target)
		else:
			_help_armed = not targets.is_empty()
			_set_hint(
				Texts.HELP_ARMED_HINT if _help_armed else Texts.reason(_help_for_button().validate(state)),
				not _help_armed
			)
		return
	_perform(_action_factories[id].call())


## Pour le bouton Magie : une action valide (une charge, toutes les
## fléchettes sur le premier ennemi possible) s'il y en a une, sinon une
## action refusée avec sa raison.
func _magic_for_button() -> Action:
	var item := MagicAction.magic_item_of(_player)
	var targets: Array[Combatant] = []
	for enemy in state.living_enemies_of(_player):
		if MagicAction.can_target(state, _player, enemy).is_empty():
			for i in MagicAction.darts_for(1):
				targets.append(enemy)
			break
	return MagicAction.new(_player, item, 1, targets)


## Magie : les charges se choisissent dans la barre, puis on clique une
## cible par fléchette.
func _choose_magic() -> void:
	var item := MagicAction.magic_item_of(_player)
	var probe := _magic_for_button()
	var reason := probe.validate(state)
	if not reason.is_empty() and reason != Action.INVALID_CHOICE:
		_set_hint(Texts.reason(reason), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for charges in range(1, mini(MagicAction.MAX_CHARGES, _player.quantity_of(item.id)) + 1):
		labels.append(Texts.magic_charges_option(charges, MagicAction.darts_for(charges)))
	var was_busy := _busy
	_busy = true
	_clear_hover()
	_clear_action_preview()
	_refresh()
	_set_hint(Texts.magic_prompt(_player.quantity_of(item.id)))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	_busy = was_busy
	_refresh()
	if picked < 0:
		_set_hint("")
		return
	_magic_charges = picked + 1
	_magic_targets.clear()
	_set_hint(Texts.magic_aim_hint(_magic_targets, MagicAction.darts_for(_magic_charges)))
	_board.ring_cells = _token_cells(_magic_candidates())


## Créatures que les fléchettes peuvent viser maintenant.
func _magic_candidates() -> Array[Combatant]:
	var found: Array[Combatant] = []
	for combatant in state.combatants:
		if combatant != _player and MagicAction.can_target(state, _player, combatant).is_empty():
			found.append(combatant)
	return found


## Une fléchette de plus sur la créature de cette case ; toutes visées, le
## sort part. Un clic sans cible possible annule.
func _aim_dart(cell: Vector2i) -> void:
	var target := state.combatant_at(cell)
	if target == null or target == _player or not MagicAction.can_target(state, _player, target).is_empty():
		_magic_charges = 0
		_magic_targets.clear()
		_board.ring_cells = []
		_set_hint("")
		return
	_magic_targets.append(target)
	var darts := MagicAction.darts_for(_magic_charges)
	if _magic_targets.size() < darts:
		_set_hint(Texts.magic_aim_hint(_magic_targets, darts))
		return
	var cast := MagicAction.new(_player, MagicAction.magic_item_of(_player), _magic_charges, _magic_targets.duplicate())
	_magic_charges = 0
	_magic_targets.clear()
	_board.ring_cells = []
	_set_hint("")
	_perform(cast)


## Façons possibles d'influencer `target` maintenant (Intimidation,
## Persuasion).
func _influences(target: Combatant) -> Array[InfluenceAction]:
	var found: Array[InfluenceAction] = []
	for skill in InfluenceAction.SKILLS:
		var influence := InfluenceAction.new(_player, target, skill)
		if influence.validate(state).is_empty():
			found.append(influence)
	return found


## Ennemis que l'on peut influencer maintenant.
func _influence_targets() -> Array[Combatant]:
	var found: Array[Combatant] = []
	for enemy in state.living_enemies_of(_player):
		if not _influences(enemy).is_empty():
			found.append(enemy)
	return found


## Pour le bouton Influencer : une action valide s'il y en a, sinon une
## action refusée avec sa raison (personne ne cèdera, action prise…).
func _influence_for_button() -> Action:
	for enemy in _influence_targets():
		return _influences(enemy)[0]
	for enemy in state.living_enemies_of(_player):
		if Targeting.can_see(state, _player, enemy) and not enemy.is_down():
			return InfluenceAction.new(_player, enemy, InfluenceAction.SKILLS[0])
	return InfluenceAction.new(_player, null, InfluenceAction.SKILLS[0])


## Influence `target` : la façon (Intimider ou Persuader) se choisit dans la
## barre de commandes.
func _influence(target: Combatant) -> void:
	var options := _influences(target)
	if options.is_empty():
		_set_hint(Texts.reason(InfluenceAction.new(_player, target, InfluenceAction.SKILLS[0]).validate(state)), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for option in options:
		labels.append(
			(
				"%s (%s)"
				% [Texts.INFLUENCE_OPTIONS[option.skill], Texts.signed(_player.definition.skill_bonus(option.skill))]
			)
		)
	var was_busy := _busy
	_busy = true
	_clear_hover()
	_clear_action_preview()
	_refresh()
	_set_hint(Texts.influence_prompt(target))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	_set_hint("")
	_busy = was_busy
	_refresh()
	if picked >= 0:
		_perform(options[picked])


## Actions Étudier possibles maintenant : un ennemi en vue par type de
## monstre encore inconnu.
func _study_targets() -> Array[StudyAction]:
	var found: Array[StudyAction] = []
	var kinds: Array[StringName] = []
	for enemy in state.living_enemies_of(_player):
		var study := StudyAction.new(_player, enemy)
		if not kinds.has(enemy.definition.id) and study.validate(state).is_empty():
			kinds.append(enemy.definition.id)
			found.append(study)
	return found


## Pour le bouton Étudier : une action valide s'il y en a, sinon une
## action refusée avec sa raison (action prise, tous connus…).
func _study_for_button() -> Action:
	var studies := _study_targets()
	if not studies.is_empty():
		return studies[0]
	for enemy in state.living_enemies_of(_player):
		if Targeting.can_see(state, _player, enemy):
			return StudyAction.new(_player, enemy)
	return StudyAction.new(_player, null)


## Actions Aider possibles maintenant, une par créature : distraire un
## ennemi ou stabiliser un mourant au contact, ou aider un allié en vue à
## un test (avec la première compétence possible).
func _help_targets() -> Array[HelpAction]:
	var found: Array[HelpAction] = []
	for combatant in state.combatants:
		if combatant == _player:
			continue
		var help := HelpAction.new(_player, combatant)
		if help.validate(state).is_empty():
			found.append(help)
			continue
		var assists := _assists(combatant)
		if not assists.is_empty():
			found.append(assists[0])
	return found


## Aider à un test : une action par compétence de l'aidant que l'allié
## peut utiliser en combat (ASSIST_SKILLS), dans cet ordre.
func _assists(ally: Combatant) -> Array[HelpAction]:
	var found: Array[HelpAction] = []
	for skill in ASSIST_SKILLS:
		var assist := HelpAction.assist(_player, ally, skill)
		if assist.validate(state).is_empty():
			found.append(assist)
	return found


## Aide `target` : un ennemi ou un mourant directement, un allié debout
## après le choix de la compétence, dans la barre de commandes.
func _help(target: Combatant) -> void:
	var direct := HelpAction.new(_player, target)
	if direct.validate(state).is_empty():
		_perform(direct)
		return
	var assists := _assists(target)
	if assists.is_empty():
		_set_hint(Texts.reason(direct.validate(state)), true)
		return
	var labels: PackedStringArray = []
	var no_icons: Array[Texture2D] = []
	for assist in assists:
		labels.append(Texts.SKILL_NAMES[assist.skill])
	var was_busy := _busy
	_busy = true
	_clear_hover()
	_clear_action_preview()
	_refresh()
	_set_hint(Texts.assist_prompt(target))
	var picked := await _command_bar.choose(labels, no_icons, Texts.CHOICE_CANCEL)
	_set_hint("")
	_busy = was_busy
	_refresh()
	if picked >= 0:
		_perform(assists[picked])


## Pour le bouton Aider : une action valide s'il y en a, sinon une action
## sans cible, refusée avec sa raison (action déjà prise, personne à aider).
func _help_for_button() -> Action:
	var targets := _help_targets()
	return targets[0] if not targets.is_empty() else HelpAction.new(_player, null)


func _on_weapon_hovered(weapon: WeaponDef, button: Button) -> void:
	_clear_action_preview()
	var title := Texts.action_tip_title(weapon.display_name, Texts.COST_FREE, Palette.FREE)
	var body := (
		Texts.weapon_tooltip(_player, weapon)
		+ "\n"
		+ Texts.colored(Texts.weapon_whereabouts(_player, weapon, state), Palette.ALLY)
	)
	_show_button_tip(title, body, button)


## L'arme est-elle sous la main : portée, ou au sol à portée de main ?
## Armes du volet Attaque : celles du personnage, sans ses objets (la
## baguette).
func _attack_weapons() -> Array[WeaponDef]:
	var found: Array[WeaponDef] = []
	for weapon in _player.weapons:
		if weapon.is_weapon():
			found.append(weapon)
	return found


func _can_take(weapon: WeaponDef) -> bool:
	if weapon.is_unarmed():
		return true
	if not weapon.is_weapon():
		return false
	if weapon.has_property(WeaponDef.AMMUNITION) and _player.quantity(weapon) <= 0:
		return false
	return Inventory.carried(_player, weapon) > 0 or GroundItems.item_in_reach(state, _player, weapon.id) != null


func _on_weapon_pressed(weapon: WeaponDef) -> void:
	_weapon = weapon
	_unarmed_mode = WeaponDef.UNARMED_STRIKE
	_refresh()


func _on_end_turn_pressed() -> void:
	_help_armed = false
	_magic_charges = 0
	_study_armed = false
	_influence_armed = false
	if _is_player_turn():
		_perform(EndTurnAction.new(_player))


# --- Affichage -----------------------------------------------------------------


func _refresh() -> void:
	# Une arme ramassée rejoint le volet Attaque : on reconstruit la barre.
	if _weapon_buttons.size() != _attack_weapons().size():
		_build_command_bar()
	_panel.refresh(_player, state)
	_initiative_bar.refresh(state, _player)
	for combatant: Combatant in _tokens:
		_tokens[combatant].conditions = Effects.effects_on(state, combatant)
	_spread_shared_tokens()

	var player_turn := _is_player_turn()
	var reachable: Dictionary[Vector2i, int] = {}
	if player_turn:
		reachable = Movement.reachable_cells(state)
	_board.reachable = reachable
	var attackable: Array[Vector2i] = []
	if player_turn:
		for enemy in state.living_enemies_of(_player):
			var cell := _tokens[enemy].cell
			var action := _action_for_cell(cell)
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
	if _weapon == null or not _can_take(_weapon):
		_weapon = _player.melee_weapon()
		if _weapon == null:
			for weapon in _player.weapons:
				if _can_take(weapon):
					_weapon = weapon
					break
	for weapon: WeaponDef in _weapon_buttons:
		var button := _weapon_buttons[weapon]
		button.text = Texts.weapon_button(_player, weapon)
		button.set_pressed_no_signal(weapon == _weapon)
		button.disabled = not _can_take(weapon)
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
	for id in SITUATIONAL_ACTIONS:
		_action_buttons[id].visible = _situation_applies(id)
	_command_bar.fit()

	# Bouton « Fin de tour » grisé hors du tour du joueur, avec la raison.
	var end_turn_reason := EndTurnAction.new(_player).validate(state)
	_end_turn_button.disabled = _busy or not end_turn_reason.is_empty()
	_end_turn_button.tooltip_text = Texts.reason(end_turn_reason) if not end_turn_reason.is_empty() else ""

	# La bulle et les aperçus suivent le nouvel état.
	_on_cell_hovered(_hovered_cell)
	if not _hovered_action.is_empty() and is_instance_valid(_hovered_action_button):
		_show_action_preview()
	if _tactical:
		_set_tactical(true)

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
	_board_origin = _board.position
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


## Texte flottant au-dessus d'un point du plateau.
func _float(at: Vector2, text: String, color: Color, font_size: int = 24) -> void:
	FloatingText.spawn(_tokens_root, at, text, color, font_size)


## Petite secousse du plateau (coup critique). Ne bloque pas le jeu.
func _shake() -> void:
	var tween := create_tween()
	for i in 4:
		var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * SHAKE_STRENGTH
		tween.tween_property(_board, "position", _board_origin + offset, SHAKE_DURATION / 5.0)
	tween.tween_property(_board, "position", _board_origin, SHAKE_DURATION / 5.0)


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
	if state == null or not _is_player_turn():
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
