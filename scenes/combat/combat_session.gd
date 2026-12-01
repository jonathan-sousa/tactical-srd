## État partagé par le contrôleur de combat et ses composants (lecture des
## événements, survol, barre de commandes, questions) : le combat, le
## personnage commandé, l'arme et les modes choisis, et les vues communes.
## Le contrôleur la crée et la donne à ses enfants (« appeler vers le bas ») ;
## aucun composant ne connaît ses frères.
class_name CombatSession
extends RefCounted

var state: CombatState
## Personnage joueur que l'on commande : celui dont c'est le tour, ou le
## dernier à avoir joué pendant le tour d'un ennemi.
var player: Combatant
var tokens: Dictionary[Combatant, TokenView] = {}
## Vrai pendant qu'une action se joue : les clics sont ignorés.
var busy: bool = false
## Boutons de la barre d'actions, par code d'action, et l'action que chacun
## propose (une fonction qui la construit).
var action_buttons: Dictionary[StringName, Button] = {}
var action_factories: Dictionary[StringName, Callable] = {}
## Arme choisie pour attaquer par le personnage commandé, et les boutons
## des armes. Chaque personnage retrouve l'arme qu'il avait choisie.
var weapon: WeaponDef
var weapon_buttons: Dictionary[WeaponDef, Button] = {}
## Option de la frappe à mains nues choisie, quand `_weapon` est la frappe à
## mains nues (une de UNARMED_MODES), et celle de chaque personnage.
var unarmed_mode: StringName = WeaponDef.UNARMED_STRIKE
## Boutons des options à mains nues, dans le volet Attaque.
var unarmed_buttons: Dictionary[StringName, Button] = {}
## Un refus est-il affiché (le survol ne l'efface pas avant son délai) ?
var hint_warning: bool = false
## Option « Assommer » du volet Attaque (au lieu de tuer, au corps à corps).
var knock_out_button: Button
## Case survolée sur le plateau (BoardView.NO_CELL hors du plateau) : la
## bulle et les aperçus sont recalculés quand l'état change.
var hovered_cell: Vector2i = BoardView.NO_CELL
## Bulle d'information au survol (voir BoardTooltip).
var tooltip: BoardTooltip
## Fiche d'un combattant, au clic droit (voir CombatantSheet).
var sheet: CombatantSheet
## Vue tactique affichée (touche Alt maintenue).
var tactical: bool = false
## Bulle d'un bouton de la barre : au-dessus du bouton, ou à droite de son
## volet.
var action_tip: BoardTooltip
## Bouton d'action survolé (ou qui a le focus), et son code ; vide sinon.
var hovered_action: StringName = &""
var hovered_action_button: Button
## Liste du groupe (PV et état de chaque personnage), au-dessus de la fiche
## du personnage commandé. Cachée quand il est seul.
## Bouton Aider pressé : le prochain clic désigne l'ennemi à distraire ou
## l'allié à stabiliser.
var help_armed: bool = false
## Étudier attend un clic sur l'ennemi à étudier.
var study_armed: bool = false
## Influencer attend un clic sur l'ennemi à influencer.
var influence_armed: bool = false
## Projectile magique : charges choisies, et les cibles des fléchettes déjà
## désignées. 0 charge : on ne vise pas.
var magic_charges: int = 0
var magic_targets: Array[Combatant] = []
## Un déplacement préparé attend sa case : le prochain clic la donne.
var picking_ready_cell: bool = false
var board: BoardView
var command_bar: CommandBar
var hint_label: Label
var decision_panel: PanelContainer
var decision_yes: Button
var decision_no: Button
var board_area: Control
## Service : voir CombatController._action_for_cell.
var action_for_cell: Callable
## Service : voir CombatController._enemy_token_at.
var enemy_token_at: Callable
## Service : voir CombatController._idle_hint.
var idle_hint: Callable
## Service : voir CombatController._is_player_turn.
var is_player_turn: Callable
## Service : voir CombatController._set_hint.
var set_hint: Callable
