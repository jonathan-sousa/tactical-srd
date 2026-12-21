## État partagé par le contrôleur de combat et ses composants (lecture des
## événements, survol, menu de commandes, parcours des actions, questions,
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

## Ce qu'attend le prochain clic sur le plateau, après un bouton :
## - HELP : la créature à aider (ennemi à distraire, allié à stabiliser) ;
## - STUDY, INFLUENCE : l'ennemi à étudier, à influencer ;
## - MAGIC : une cible par fléchette de Projectile magique (baguette ou
##   emplacement de sort) ;
## - READY_CELL : la case d'un déplacement préparé, ou les cibles d'un sort
##   préparé, au déclencheur ;
## - AREA : la direction d'un sort de zone (`magic_spell`), montrée par la
##   case survolée.
## NONE : un clic agit normalement (déplacement, attaque).
enum TargetingMode { NONE, HELP, STUDY, INFLUENCE, MAGIC, READY_CELL, AREA, POTION, DIVINE_SPARK }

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
## Arme et option à mains nues choisies par chaque personnage du groupe : il
## les retrouve quand il reprend la main (voir CombatController.take_command).
var chosen_weapons: Dictionary[Combatant, WeaponDef] = {}
var chosen_unarmed: Dictionary[Combatant, StringName] = {}
## Ce qu'attend le prochain clic sur le plateau.
var mode := TargetingMode.NONE
## Projectile magique (mode MAGIC) : le sort lancé avec un emplacement
## (`null` pour la baguette), les charges choisies de la baguette, et les
## cibles des fléchettes déjà désignées. Sort de zone (mode AREA) : le sort.
var magic_spell: SpellDef
var magic_charges: int = 0
var magic_targets: Array[Combatant] = []
## Option de Métamagie choisie pour le prochain sort (page Sorts), vide
## sans : elle part avec ce sort, et s'oublie à la fin du tour.
var metamagic: StringName = &""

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
var command_menu: CommandMenu
var hint_label: LinkedLabel
## Ligne de narration, à la place de la ligne d'aide quand elle est vide.
var narration_label: LinkedLabel
## Journal en tiroir, et le bouton qui l'ouvre.
var log_drawer: Control
var log_button: Button
var panel: CharacterPanel
var initiative_bar: InitiativeBar
var end_turn_button: Button
var decision_panel: PanelContainer
var decision_yes_button: Button
var decision_no_button: Button
## Bulle d'information au survol du plateau (voir BoardTooltip).
var tooltip: BoardTooltip
## Bulle d'un bouton du menu, en bas du panneau de droite.
var action_tip: BoardTooltip
## Fiche d'un combattant, au clic droit (voir CombatantSheet).
var sheet: CombatantSheet
## Boutons de le menu d'actions, par code d'action, et l'action que chacun
## propose (une fonction qui la construit, voir PlayerOptions.action_from_factory).
##
## Note Godot : un Callable est une référence à une fonction (ici une
## fonction anonyme, `func() -> Action: ...`), qu'on appelle plus tard avec
## `call()`. C'est l'équivalent d'un bloc ou d'une lambda de Ruby.
var action_buttons: Dictionary[StringName, Button] = {}
var action_factories: Dictionary[StringName, Callable] = {}
## Boutons des armes, des options à mains nues et de l'option « Assommer »
## (page Attaquer).
var weapon_buttons: Dictionary[WeaponDef, Button] = {}
var unarmed_buttons: Dictionary[StringName, Button] = {}
var knock_out_button: Button
## Boutons des sorts (page Sorts).
var spell_buttons: Dictionary[SpellDef, Button] = {}
## Boutons des options de Métamagie (page Sorts).
var metamagic_buttons: Dictionary[StringName, Button] = {}
## Pulsation du bouton Fin de tour (voir CombatHud.set_pulse).
var pulse: Tween
