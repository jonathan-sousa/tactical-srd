## Classe de base des actions de combat, pour le joueur comme pour l'IA.
##
## Toujours en deux temps : `validate` dit si l'action est possible (et sinon
## pourquoi), `execute` l'applique et renvoie les événements produits.
## La présentation appelle `validate` pour griser ce qui est impossible.
##
## Les raisons sont des codes, pas des phrases : le texte affiché est choisi
## par la présentation (ui/texts.gd), ce qui garde les textes centralisés.
class_name Action
extends RefCounted

## Ce que coûte une action dans le tour (SRD « Actions », « Bonus Action »,
## « Reactions », « Movement »). FREE : rien (fin de tour, réponse à une
## question, interaction gratuite avec un objet).
enum Cost { ACTION, BONUS_ACTION, REACTION, MOVEMENT, FREE }

# Note GDScript : `&"combat_over"` est un StringName, une chaîne unique en
# mémoire, comme un symbole Ruby (`:combat_over`) : deux StringName égaux se
# comparent d'un coup, sans lire leurs lettres. Codes et identifiants en sont.
const COMBAT_OVER := &"combat_over"
const NOT_YOUR_TURN := &"not_your_turn"
const SAME_CELL := &"same_cell"
const CELL_UNREACHABLE := &"cell_unreachable"
const NOT_ENOUGH_MOVEMENT := &"not_enough_movement"
const ACTION_ALREADY_USED := &"action_already_used"
const TARGET_NOT_ENEMY := &"target_not_enemy"
const TARGET_DEAD := &"target_dead"
const TARGET_OUT_OF_REACH := &"target_out_of_reach"
const NO_WEAPON := &"no_weapon"
const TARGET_OUT_OF_RANGE := &"target_out_of_range"
const TARGET_NOT_VISIBLE := &"target_not_visible"
const NO_AMMUNITION := &"no_ammunition"
const BONUS_ACTION_ALREADY_USED := &"bonus_action_already_used"
const NO_USES_LEFT := &"no_uses_left"
const FEATURE_UNAVAILABLE := &"feature_unavailable"
const DECISION_PENDING := &"decision_pending"
const NO_DECISION_PENDING := &"no_decision_pending"
const NOT_YOUR_DECISION := &"not_your_decision"
const INCAPACITATED := &"incapacitated"
const ALREADY_HIDDEN := &"already_hidden"
const SEEN_BY_ENEMY := &"seen_by_enemy"
const NOTHING_TO_SEARCH := &"nothing_to_search"
const NO_TARGET := &"no_target"
const NOT_PRONE := &"not_prone"
const NO_OFF_HAND_ATTACK := &"no_off_hand_attack"
const OFF_HAND_WEAPON := &"off_hand_weapon"
const NOT_DYING := &"not_dying"
const NO_FREE_HAND := &"no_free_hand"
## Lancer un sort : un emplacement de sort a déjà été dépensé pendant ce
## tour (SRD « One Spell with a Spell Slot per Turn »).
const SPELL_SLOT_ALREADY_USED := &"spell_slot_already_used"
## Lancer un sort : celui-ci se lance par une réaction, quand son
## déclencheur se produit (Bouclier).
const CAST_AS_REACTION := &"cast_as_reaction"
const TOO_MANY_HAND_STEPS := &"too_many_hand_steps"
const NOT_HELD := &"not_held"
const NOTHING_TO_PICK_UP := &"nothing_to_pick_up"
const ITEM_OUT_OF_REACH := &"item_out_of_reach"
const NOTHING_TO_HANDLE := &"nothing_to_handle"
const TARGET_TOO_LARGE := &"target_too_large"
const ALREADY_GRAPPLING := &"already_grappling"
const NOT_GRAPPLED := &"not_grappled"
const NOT_GRAPPLING := &"not_grappling"
const GRAPPLING_HAND := &"grappling_hand"
const NOT_READIED := &"not_readied"
const INVALID_CHOICE := &"invalid_choice"
## Aider à un test : une compétence que l'aidant ne maîtrise pas.
const NOT_PROFICIENT := &"not_proficient"
## Étudier : ce type de monstre est déjà connu.
const ALREADY_KNOWN := &"already_known"
## Influencer : il ne cèdera pas (ni en sang, ni le dernier debout).
const UNWILLING := &"unwilling"
## Influencer : cette façon a déjà échoué sur lui pendant ce combat.
const ALREADY_TRIED := &"already_tried"
## Condition Charmé : on ne peut ni attaquer son charmeur, ni le viser d'un
## sort.
const CHARMED_BY_TARGET := &"charmed_by_target"
## Un sort qui ne vise qu'un type de créature (Immobilisation de personne :
## un humanoïde, SpellDef.target_creature_type).
const TARGET_WRONG_TYPE := &"target_wrong_type"
## Fougue : l'action du tour n'est pas encore prise (la Fougue donne une
## action de plus).
const ACTION_NOT_USED := &"action_not_used"
## Fougue : l'action en plus ne peut pas être l'action Magie.
const SURGED_ACTION_NOT_MAGIC := &"surged_action_not_magic"
## Source de magie : tous les emplacements de sort sont là (on n'en crée
## pas au-delà de la table).
const SPELL_SLOTS_FULL := &"spell_slots_full"
## Source de magie : les points de sorcellerie sont au maximum de la table.
const SORCERY_POINTS_FULL := &"sorcery_points_full"
## Métamagie : l'option ne s'applique pas à ce sort (Sort prudent : un sort
## de zone ; Sort accéléré : un sort d'une action).
const METAMAGIC_UNSUITED := &"metamagic_unsuited"
## Sort accéléré : un sort de niveau 1 ou plus a déjà été lancé ce tour-ci,
## ou un sort accéléré interdit d'en lancer un autre.
const QUICKENED_SPELL_LIMIT := &"quickened_spell_limit"

var actor: Combatant
## Jouée en réaction, comme action préparée (voir ReadyAction) : elle ne
## dépense pas l'action du tour en cours, qui est celui d'un autre.
var readied := false


func _init(p_actor: Combatant) -> void:
	actor = p_actor


## Renvoie un code de raison si l'action est impossible, une chaîne vide sinon.
##
## Pendant une décision en attente (CombatState.pending), seules les
## actions qui y répondent sont possibles, et seulement pour le combattant
## qui doit décider. Sinon, seules les autres, pour le combattant dont
## c'est le tour.
func validate(state: CombatState) -> StringName:
	if state.over:
		return COMBAT_OVER
	var decision := state.pending
	var answered := answers()
	if decision != null:
		if answered == null or decision.get_script() != answered:
			return DECISION_PENDING
		if decision.decider != actor:
			return NOT_YOUR_DECISION
	elif answered != null:
		return NO_DECISION_PENDING
	elif state.active() != actor:
		return NOT_YOUR_TURN
	# Condition Incapacitated : ni action, ni action bonus, ni réaction.
	if actor.is_down() and not is_usable_while_incapacitated():
		return INCAPACITATED
	# Engourdi par Sommeil ou renvoyé (Incapacitated, mais debout) : se
	# déplacer reste possible.
	if (
		Conditions.is_incapacitated(state, actor)
		and not is_usable_while_incapacitated()
		and cost(state) != Cost.MOVEMENT
	):
		return INCAPACITATED
	return _validate(state)


## Type de décision en attente (sous-classe de PendingDecision) à laquelle
## cette action répond, ou `null` pour une action ordinaire.
func answers() -> Script:
	return null


## Possible même inconscient ? Seulement finir son tour (et répondre à une
## relance de jet contre la mort).
func is_usable_while_incapacitated() -> bool:
	return false


## Ce que l'action coûte, ici et maintenant. Une action préparée qui se
## déclenche prend la réaction (SRD « Ready »), quelle qu'elle soit.
func cost(state: CombatState) -> Cost:
	return Cost.REACTION if readied else _cost(state)


## Applique l'action. À n'appeler qu'après un `validate` vide.
func execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	assert(validate(state).is_empty(), "Action invalide : %s" % validate(state))
	# La fin du combat peut lancer des dés (heures avant le réveil d'un
	# personnage stabilisé) : ceux de l'action qui la provoque.
	state.current_dice = dice
	var events := _execute(state, dice)
	# Puis ce qui attendait la fin de l'action : un déplacement suspendu par
	# une action préparée, et le déclencheur d'une action préparée.
	events.append_array(state.after_action())
	return events


## L'action du tour est-elle déjà prise ? Jamais pour une action préparée :
## elle a été payée au tour où on l'a préparée.
func _is_action_spent(state: CombatState) -> bool:
	return not readied and state.action_used


## Prend l'action du tour, sauf pour une action préparée.
func _spend_action(state: CombatState) -> void:
	if not readied:
		state.action_used = true


# Les sous-classes redéfinissent ces méthodes. Note Godot : GDScript a des
# méthodes abstraites depuis Godot 4.5 (`@abstract`), mais celles-ci ont un
# corps par défaut, et gdtoolkit 4.5.0 ne lit peut-être pas l'annotation.
# Par défaut, une action ne coûte rien : fin de tour, réponse à une décision.
func _cost(_state: CombatState) -> Cost:
	return Cost.FREE


func _validate(_state: CombatState) -> StringName:
	return &""


func _execute(_state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	return []


## Choix enregistrable (CombatRecord) : son type (`RECORD` de la classe)
## et ce qu'il faut pour le rejouer. Vide si l'action n'est pas un choix
## enregistrable. Chaque action enregistrable a aussi un
## `static func from_dict(state, actor, entry)` qui la relit.
func to_dict() -> Dictionary:
	return {}
