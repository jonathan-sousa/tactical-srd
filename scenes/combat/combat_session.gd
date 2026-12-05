## État partagé par le contrôleur de combat et ses composants (lecture des
## événements, survol, barre de commandes, parcours des actions, questions,
## affichage) : le combat, le personnage commandé, l'arme et les modes
## choisis, et les vues communes. Le contrôleur la crée et la donne à ses
## enfants (« appeler vers le bas »).
##
## La session ne contient que des données, et les fonctions qui construisent
## l'action de chaque bouton (`action_factories`) : aucun service. Ce que le
## joueur peut faire se lit avec PlayerOptions ; ce qu'un composant demande à un autre passe par une
## référence typée vers lui, réglée dans combat.tscn (voir ActionFlows).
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

## Case survolée sur le plateau (CombatState.NO_CELL hors du plateau) : la
## bulle et les aperçus sont recalculés quand l'état change.
var hovered_cell: Vector2i = CombatState.NO_CELL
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
## propose (une fonction qui la construit, voir PlayerOptions.action_from_factory).
##
## Note Godot : un Callable est une référence à une fonction (ici une
## fonction anonyme, `func() -> Action: ...`), qu'on appelle plus tard avec
## `call()`. C'est l'équivalent d'un bloc ou d'une lambda de Ruby.
var action_buttons: Dictionary[StringName, Button] = {}
var action_factories: Dictionary[StringName, Callable] = {}
## Boutons des armes, des options à mains nues et de l'option « Assommer »
## (volet Attaque).
var weapon_buttons: Dictionary[WeaponDef, Button] = {}
var unarmed_buttons: Dictionary[StringName, Button] = {}
var knock_out_button: Button
## Pulsation du bouton Fin de tour (voir CombatHud.set_pulse).
var pulse: Tween
