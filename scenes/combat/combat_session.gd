## État partagé par le contrôleur de combat et ses composants (lecture des
## événements, survol, barre de commandes, parcours des actions, questions,
## affichage) : le combat, le personnage commandé, l'arme et les modes
## choisis, et les vues communes. Le contrôleur la crée et la donne à ses
## enfants (« appeler vers le bas ») ; aucun composant ne connaît ses frères.
##
## Ce qu'un composant demande à un autre passe par les services ci-dessous :
## des Callables que le contrôleur branche au lancement de la scène.
##
## Note Godot : un Callable est une référence à une méthode d'un objet
## précis (`_combat_hud.refresh`), qu'on appelle plus tard avec `call()`.
## C'est l'équivalent d'un `method(:refresh)` de Ruby lié à son objet.
class_name CombatSession
extends RefCounted

# --- État du combat -------------------------------------------------------------

var state: CombatState
## Personnage joueur que l'on commande : celui dont c'est le tour, ou le
## dernier à avoir joué pendant le tour d'un ennemi.
var player: Combatant
## Pions par combattant (le même dictionnaire pour tous les composants).
var tokens: Dictionary[Combatant, TokenView] = {}
## Vrai pendant qu'une action se joue : les clics sont ignorés.
var busy: bool = false

# --- Choix en cours du joueur -----------------------------------------------------

## Arme choisie pour attaquer par le personnage commandé.
var weapon: WeaponDef
## Option de la frappe à mains nues choisie, quand `weapon` est la frappe à
## mains nues (Frapper, Agripper ou Pousser).
var unarmed_mode: StringName = WeaponDef.UNARMED_STRIKE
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

# --- Survol -------------------------------------------------------------------

## Case survolée sur le plateau (BoardView.NO_CELL hors du plateau) : la
## bulle et les aperçus sont recalculés quand l'état change.
var hovered_cell: Vector2i = BoardView.NO_CELL
## Vue tactique affichée (touche Alt maintenue).
var tactical: bool = false
## Bouton d'action survolé (ou qui a le focus), et son code ; vide sinon.
var hovered_action: StringName = &""
var hovered_action_button: Button
## Un refus est-il affiché (le survol ne l'efface pas avant son délai) ?
var hint_warning: bool = false

# --- Vues communes ----------------------------------------------------------------

var board: BoardView
var board_area: Control
var command_bar: CommandBar
var hint_label: Label
var panel: CharacterPanel
var initiative_bar: InitiativeBar
var end_turn_button: Button
var decision_panel: PanelContainer
var decision_yes: Button
var decision_no: Button
## Bulle d'information au survol du plateau (voir BoardTooltip).
var tooltip: BoardTooltip
## Bulle d'un bouton de la barre, en bas du panneau de droite.
var action_tip: BoardTooltip
## Fiche d'un combattant, au clic droit (voir CombatantSheet).
var sheet: CombatantSheet
## Boutons de la barre d'actions, par code d'action, et l'action que chacun
## propose (une fonction qui la construit).
var action_buttons: Dictionary[StringName, Button] = {}
var action_factories: Dictionary[StringName, Callable] = {}
## Boutons des armes, des options à mains nues et de l'option « Assommer »
## (volet Attaque).
var weapon_buttons: Dictionary[WeaponDef, Button] = {}
var unarmed_buttons: Dictionary[StringName, Button] = {}
var knock_out_button: Button
## Pulsation du bouton Fin de tour (voir CombatHud.set_pulse).
var pulse: Tween

# --- Services : contrôleur ----------------------------------------------------

## Voir le contrôleur : _perform (joue une action), _command (change de
## personnage commandé), _action_from_factory, _on_knock_out_pressed.
var perform: Callable
var command: Callable
var action_from_factory: Callable
var on_knock_out_pressed: Callable

# --- Services : composants ------------------------------------------------------

## Voir CombatHud.
var refresh: Callable
var set_hint: Callable
var idle_hint: Callable
## Voir DecisionPrompt.
var ask_choice: Callable
## Voir ActionBar.
var build_command_bar: Callable
var attack_weapons: Callable
var show_action_preview: Callable
var clear_action_preview: Callable
var token_cells: Callable
## Voir HoverPreview.
var clear_hover: Callable
var on_cell_hovered: Callable
var set_tactical: Callable
## Voir ActionFlows.
var on_action_pressed: Callable
var action_for_cell: Callable
var enemy_token_at: Callable
var is_player_turn: Callable
var interactions: Callable
var interaction_for_button: Callable
var pick_ups: Callable
var pick_up_for_button: Callable
var release_for_button: Callable
var magic_for_button: Callable
var help_targets: Callable
var help_for_button: Callable
var influence_targets: Callable
var influence_for_button: Callable
var study_for_button: Callable
