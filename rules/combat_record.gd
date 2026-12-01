## Enregistrement d'un combat : la graine des dés, la situation de départ et
## chaque choix du joueur, dans l'ordre. Le reste (IA, dés) est déterministe :
## rejouer ces choix avec la même graine redonne exactement le même combat.
##
## Sert de rapport de bug : le fichier JSON suffit à reproduire une partie.
## C'est aussi la base d'une future sauvegarde en plein combat.
##
## Lu depuis `user://`, le fichier est du JSON validé champ par champ, jamais
## une Resource : un fichier modifié à la main ne peut rien exécuter.
class_name CombatRecord
extends RefCounted

## v2 : un groupe de personnages (`party`). Un enregistrement v1, d'avant
## les groupes, se lit encore : un groupe d'un seul Guerrier.
## v3 : les choix de la Chance du Halfelin, de Savage Attacker, de l'arme de
## l'attaque d'opportunité et de l'ordre d'initiative. Un enregistrement v2
## se lit, mais ces choix y étaient automatiques : son rejeu peut diverger.
## v4 : les armes en main et au sol (sortir, ranger, ramasser). Un
## enregistrement v3 se lit ; son rejeu peut diverger (changer d'arme y
## était libre).
## v5 : la frappe à mains nues (arme « unarmed_strike »), Agripper, Pousser,
## se libérer et lâcher prise. Un enregistrement v4 se lit ; son rejeu peut
## diverger (une réaction y était impossible sans arme en main).
## v6 : Préparer, et l'action préparée jouée ou laissée. Un enregistrement
## v5 se lit.
const VERSION := 6

# Types de choix enregistrés.
const MOVE := "move"
const ATTACK := "attack"
const STANDARD := "standard"
const SECOND_WIND := "second_wind"
const SEARCH := "search"
const STUDY := "study"
const INFLUENCE := "influence"
const MAGIC := "magic"
const STAND_UP := "stand_up"
const HIDE := "hide"
const END_TURN := "end_turn"
const OPPORTUNITY_ATTACK := "opportunity_attack"
const DECLINE_REACTION := "decline_reaction"
const USE_INSPIRATION := "use_inspiration"
const DECLINE_INSPIRATION := "decline_inspiration"
const SWAP_INITIATIVE := "swap_initiative"
const DECLINE_SWAP := "decline_swap"
const HELP := "help"
const USE_LUCK := "use_luck"
const DECLINE_LUCK := "decline_luck"
const KEEP_DAMAGE_ROLL := "keep_damage_roll"
const ORDER_INITIATIVE := "order_initiative"
const SET_LETHAL := "set_lethal"
const INTERACT := "interact"
const UNARMED := "unarmed"
const SHOVE_CHOICE := "shove_choice"
const ESCAPE := "escape"
const RELEASE := "release"
const READY := "ready"
const TRIGGER_READIED := "trigger_readied"
const DECLINE_READIED := "decline_readied"
const UNARMED_MODES: Dictionary[String, UnarmedStrikeAction.Mode] = {
	"grapple": UnarmedStrikeAction.Mode.GRAPPLE,
	"shove": UnarmedStrikeAction.Mode.SHOVE,
}
const HAND_STEPS: Dictionary[String, HandStep.Kind] = {
	"draw": HandStep.Kind.DRAW,
	"stow": HandStep.Kind.STOW,
	"pick_up": HandStep.Kind.PICK_UP,
}

var seed_value: int = 0
var encounter_id: StringName
## Situation des personnages au début du combat (elle dépend de l'histoire),
## dans l'ordre du groupe.
var party: Array[PartyMember] = []
## Choix du joueur, tous personnages confondus, encodés par `encode`. Le
## personnage qui joue un choix est celui dont c'est le tour, ou celui qui
## doit répondre à une décision : on ne l'écrit pas.
var entries: Array[Dictionary] = []
## Quand l'Inspiration héroïque était proposée (réglage du joueur) : le rejeu
## doit ouvrir les mêmes décisions.
var inspiration_offer := CombatState.InspirationOffer.ON_FAILURE
## Résultat constaté à la fin du combat, vide tant qu'il n'est pas fini :
## {"winner": int, "round": int, "hp": [int, …]}.
var outcome: Dictionary = {}


## Résultat d'un combat terminé, dans le format de `outcome`.
static func outcome_of(state: CombatState) -> Dictionary:
	var hp: Array[int] = []
	for combatant in state.combatants:
		hp.append(combatant.hp)
	return {"winner": int(state.winner), "round": state.round, "hp": hp}


## Encode un choix du joueur. Dictionnaire vide si l'action n'est pas un
## choix enregistrable.
static func encode(action: Action) -> Dictionary:
	if action is MoveAction:
		var move := action as MoveAction
		var moved := {"type": MOVE, "cell": _cell_to_array(move.destination)}
		if move.disengage:
			moved["disengage"] = true
		return moved
	if action is AttackAction:
		var attack := action as AttackAction
		return {
			"type": ATTACK,
			"cell": _cell_to_array(attack.cell),
			"weapon": str(attack.weapon.id),
			"blind": attack.is_blind(),
			"off_hand": attack.off_hand
		}
	if action is StandardAction:
		var standard := action as StandardAction
		return {"type": STANDARD, "kind": str(standard.kind), "bonus": standard.bonus_action}
	if action is HideAction:
		return {"type": HIDE, "bonus": (action as HideAction).bonus_action}
	if action is SecondWindAction:
		return {"type": SECOND_WIND}
	if action is SearchAction:
		return {"type": SEARCH}
	if action is StandUpAction:
		return {"type": STAND_UP}
	if action is EndTurnAction:
		return {"type": END_TURN}
	if action is OpportunityAttackAction:
		return {"type": OPPORTUNITY_ATTACK, "weapon": str((action as OpportunityAttackAction).weapon.id)}
	if action is DeclineReactionAction:
		return {"type": DECLINE_REACTION}
	if action is UseInspirationAction:
		return {"type": USE_INSPIRATION}
	if action is DeclineInspirationAction:
		return {"type": DECLINE_INSPIRATION}
	if action is SwapInitiativeAction:
		return {"type": SWAP_INITIATIVE, "ally": _cell_to_array((action as SwapInitiativeAction).ally.position)}
	if action is DeclineSwapAction:
		return {"type": DECLINE_SWAP}
	if action is MagicAction:
		var magic := action as MagicAction
		var cells: Array = []
		for target in magic.targets:
			cells.append(_cell_to_array(target.position))
		return {"type": MAGIC, "item": str(magic.item.id), "charges": magic.charges, "targets": cells}
	if action is InfluenceAction:
		var influence := action as InfluenceAction
		return {"type": INFLUENCE, "cell": _cell_to_array(influence.target.position), "skill": str(influence.skill)}
	if action is StudyAction:
		return {"type": STUDY, "cell": _cell_to_array((action as StudyAction).target.position)}
	if action is HelpAction:
		var help := action as HelpAction
		var helped := {"type": HELP, "cell": _cell_to_array(help.target.position)}
		if not help.skill.is_empty():
			helped["skill"] = str(help.skill)
		return helped
	if action is UseLuckAction:
		return {"type": USE_LUCK}
	if action is DeclineLuckAction:
		return {"type": DECLINE_LUCK}
	if action is KeepDamageRollAction:
		return {"type": KEEP_DAMAGE_ROLL, "index": (action as KeepDamageRollAction).index}
	if action is SetLethalAction:
		return {"type": SET_LETHAL, "lethal": (action as SetLethalAction).lethal}
	if action is InteractAction:
		var step := (action as InteractAction).step
		return {
			"type": INTERACT,
			"kind": HAND_STEPS.find_key(step.kind),
			"weapon": str(step.weapon.id),
			"cell": _cell_to_array(step.cell)
		}
	if action is OrderInitiativeAction:
		return {"type": ORDER_INITIATIVE, "first": _cell_to_array((action as OrderInitiativeAction).first.position)}
	if action is UnarmedStrikeAction:
		var unarmed := action as UnarmedStrikeAction
		var entry := {"type": UNARMED, "mode": UNARMED_MODES.find_key(unarmed.mode), "reaction": unarmed.is_reaction}
		if not unarmed.is_reaction:
			entry["cell"] = _cell_to_array(unarmed.target.position)
		return entry
	if action is ChooseShoveAction:
		return {"type": SHOVE_CHOICE, "push": (action as ChooseShoveAction).push}
	if action is EscapeGrappleAction:
		return {"type": ESCAPE}
	if action is ReadyAction:
		var ready := action as ReadyAction
		var readied_entry := {
			"type": READY,
			"response": str(ready.response),
			"trigger": str(ready.trigger),
			"weapon": str(ready.weapon.id),
			"mode": str(ready.unarmed_mode)
		}
		if ready.charges > 0:
			readied_entry["charges"] = ready.charges
		return readied_entry
	if action is TriggerReadiedAction:
		return {"type": TRIGGER_READIED, "response": encode((action as TriggerReadiedAction).response)}
	if action is DeclineReadiedAction:
		return {"type": DECLINE_READIED}
	if action is ReleaseGrappleAction:
		return {"type": RELEASE, "cell": _cell_to_array((action as ReleaseGrappleAction).target.position)}
	return {}


## Reconstruit l'action d'un choix enregistré, pour `actor`. `null` si
## l'entrée est invalide.
static func decode(entry: Dictionary, actor: Combatant, state: CombatState) -> Action:
	match entry.get("type", ""):
		MOVE:
			var destination: Variant = _array_to_cell(entry.get("cell"))
			var disengage: Variant = entry.get("disengage", false)
			if destination == null or typeof(disengage) != TYPE_BOOL:
				return null
			var move := MoveAction.new(actor, destination)
			move.disengage = disengage
			return move
		ATTACK:
			var cell: Variant = _array_to_cell(entry.get("cell"))
			var weapon := _weapon(actor, entry.get("weapon"))
			# `off_hand` : absent des enregistrements d'avant le Roublard.
			var off_hand: Variant = entry.get("off_hand", false)
			if (
				cell == null
				or weapon == null
				or typeof(entry.get("blind")) != TYPE_BOOL
				or typeof(off_hand) != TYPE_BOOL
			):
				return null
			var attack: AttackAction
			if entry["blind"]:
				attack = AttackAction.at_cell(actor, cell, weapon)
			else:
				var target := state.combatant_at(cell)
				if target == null:
					return null
				attack = AttackAction.new(actor, target, weapon)
			attack.off_hand = off_hand
			return attack
		STANDARD:
			var kind: Variant = entry.get("kind")
			if (
				typeof(kind) != TYPE_STRING
				or not StandardAction.ALL.has(StringName(kind))
				or typeof(entry.get("bonus")) != TYPE_BOOL
			):
				return null
			return StandardAction.new(actor, StringName(kind), entry["bonus"])
		HIDE:
			return HideAction.new(actor, entry["bonus"]) if typeof(entry.get("bonus")) == TYPE_BOOL else null
		SECOND_WIND:
			return SecondWindAction.new(actor)
		SEARCH:
			return SearchAction.new(actor)
		STAND_UP:
			return StandUpAction.new(actor)
		END_TURN:
			return EndTurnAction.new(actor)
		OPPORTUNITY_ATTACK:
			# `weapon` : absent avant la v3, la première arme de corps à corps.
			if not entry.has("weapon"):
				return OpportunityAttackAction.new(actor)
			var reaction_weapon := _weapon(actor, entry.get("weapon"))
			return OpportunityAttackAction.new(actor, reaction_weapon) if reaction_weapon != null else null
		DECLINE_REACTION:
			return DeclineReactionAction.new(actor)
		USE_INSPIRATION:
			return UseInspirationAction.new(actor)
		DECLINE_INSPIRATION:
			return DeclineInspirationAction.new(actor)
		SWAP_INITIATIVE:
			# L'allié est désigné par sa case : au début du combat, chacun est
			# sur sa case de départ.
			var ally_cell: Variant = _array_to_cell(entry.get("ally"))
			var ally := state.combatant_at(ally_cell) if ally_cell != null else null
			return SwapInitiativeAction.new(actor, ally) if ally != null else null
		DECLINE_SWAP:
			return DeclineSwapAction.new(actor)
		MAGIC:
			# Une baguette tombée en poussière en préparant le sort : on la
			# retrouve parmi les armes du jeu.
			var magic_item := _weapon(actor, entry.get("item"), true)
			var magic_charges: Variant = entry.get("charges")
			var magic_cells: Variant = entry.get("targets")
			if magic_item == null or not _is_whole_number(magic_charges) or typeof(magic_cells) != TYPE_ARRAY:
				return null
			var magic_targets: Array[Combatant] = []
			for raw_cell: Variant in magic_cells:
				var magic_cell: Variant = _array_to_cell(raw_cell)
				var magic_target := state.combatant_at(magic_cell) if magic_cell != null else null
				if magic_target == null:
					return null
				magic_targets.append(magic_target)
			return MagicAction.new(actor, magic_item, int(magic_charges), magic_targets)
		INFLUENCE:
			var influence_cell: Variant = _array_to_cell(entry.get("cell"))
			var influenced := state.combatant_at(influence_cell) if influence_cell != null else null
			var influence_skill: Variant = entry.get("skill")
			if (
				influenced == null
				or typeof(influence_skill) != TYPE_STRING
				or not InfluenceAction.SKILLS.has(StringName(influence_skill))
			):
				return null
			return InfluenceAction.new(actor, influenced, StringName(influence_skill))
		STUDY:
			var study_cell: Variant = _array_to_cell(entry.get("cell"))
			var studied := state.combatant_at(study_cell) if study_cell != null else null
			return StudyAction.new(actor, studied) if studied != null else null
		HELP:
			var help_cell: Variant = _array_to_cell(entry.get("cell"))
			var helped := state.combatant_at(help_cell) if help_cell != null else null
			if helped == null:
				return null
			if not entry.has("skill"):
				return HelpAction.new(actor, helped)
			var help_skill: Variant = entry["skill"]
			if typeof(help_skill) != TYPE_STRING or not CharacterDef.SKILL_ABILITIES.has(StringName(help_skill)):
				return null
			return HelpAction.assist(actor, helped, StringName(help_skill))
		USE_LUCK:
			return UseLuckAction.new(actor)
		DECLINE_LUCK:
			return DeclineLuckAction.new(actor)
		KEEP_DAMAGE_ROLL:
			var index: Variant = entry.get("index")
			if not _is_whole_number(index) or (int(index) != 0 and int(index) != 1):
				return null
			return KeepDamageRollAction.new(actor, int(index))
		SET_LETHAL:
			return SetLethalAction.new(actor, entry["lethal"]) if typeof(entry.get("lethal")) == TYPE_BOOL else null
		INTERACT:
			var kind: Variant = entry.get("kind")
			var hand_weapon := _weapon(actor, entry.get("weapon"), entry.get("kind") == "pick_up")
			var item_cell: Variant = _array_to_cell(entry.get("cell"))
			if typeof(kind) != TYPE_STRING or not HAND_STEPS.has(kind) or hand_weapon == null or item_cell == null:
				return null
			return InteractAction.new(actor, HandStep.new(HAND_STEPS[kind], hand_weapon, item_cell))
		ORDER_INITIATIVE:
			var first_cell: Variant = _array_to_cell(entry.get("first"))
			var first := state.combatant_at(first_cell) if first_cell != null else null
			return OrderInitiativeAction.new(actor, first) if first != null else null
		UNARMED:
			var mode: Variant = entry.get("mode")
			if typeof(mode) != TYPE_STRING or not UNARMED_MODES.has(mode) or typeof(entry.get("reaction")) != TYPE_BOOL:
				return null
			if entry["reaction"]:
				return UnarmedStrikeAction.reaction(actor, UNARMED_MODES[mode])
			var target_cell: Variant = _array_to_cell(entry.get("cell"))
			var victim := state.combatant_at(target_cell) if target_cell != null else null
			return UnarmedStrikeAction.new(actor, victim, UNARMED_MODES[mode]) if victim != null else null
		SHOVE_CHOICE:
			return ChooseShoveAction.new(actor, entry["push"]) if typeof(entry.get("push")) == TYPE_BOOL else null
		ESCAPE:
			return EscapeGrappleAction.new(actor)
		READY:
			var response: Variant = entry.get("response")
			var trigger: Variant = entry.get("trigger")
			var ready_weapon := _weapon(actor, entry.get("weapon"))
			var unarmed_mode: Variant = entry.get("mode", "")
			if (
				typeof(response) != TYPE_STRING
				or typeof(trigger) != TYPE_STRING
				or ready_weapon == null
				or typeof(unarmed_mode) != TYPE_STRING
			):
				return null
			var ready_charges: Variant = entry.get("charges", 0)
			if not _is_whole_number(ready_charges):
				return null
			return ReadyAction.new(
				actor,
				StringName(response),
				StringName(trigger),
				ready_weapon,
				StringName(unarmed_mode),
				int(ready_charges)
			)
		TRIGGER_READIED:
			if typeof(entry.get("response")) != TYPE_DICTIONARY:
				return null
			var inner := decode(entry["response"], actor, state)
			if inner == null:
				return null
			inner.readied = true
			return TriggerReadiedAction.new(actor, inner)
		DECLINE_READIED:
			return DeclineReadiedAction.new(actor)
		RELEASE:
			var held_cell: Variant = _array_to_cell(entry.get("cell"))
			var held := state.combatant_at(held_cell) if held_cell != null else null
			return ReleaseGrappleAction.new(actor, held) if held != null else null
	return null


func to_json() -> String:
	return (
		JSON
		. stringify(
			{
				"version": VERSION,
				"seed": seed_value,
				"encounter": str(encounter_id),
				"party": PartyMember.list_to(party),
				"entries": entries,
				"outcome": outcome,
				"inspiration_offer": int(inspiration_offer),
			},
			"  "
		)
	)


## Lit un enregistrement. `null` si le texte n'en est pas un valide.
static func from_json(text: String) -> CombatRecord:
	var raw: Variant = JSON.parse_string(text)
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var data: Dictionary = raw
	if data.get("version") == 1.0:
		data = _upgrade_v1(data)
	elif not [2.0, 3.0, 4.0, 5.0, float(VERSION)].has(data.get("version")):
		return null
	if (
		not _is_whole_number(data.get("seed"))
		or typeof(data.get("encounter")) != TYPE_STRING
		or typeof(data.get("entries")) != TYPE_ARRAY
		or typeof(data.get("outcome")) != TYPE_DICTIONARY
	):
		return null
	var members := PartyMember.list_from(data.get("party"))
	if members.is_empty():
		return null
	var record := CombatRecord.new()
	record.seed_value = int(data["seed"])
	record.encounter_id = StringName(data["encounter"])
	record.party = members
	for entry: Variant in data["entries"]:
		if typeof(entry) != TYPE_DICTIONARY:
			return null
		record.entries.append(entry)
	record.outcome = _normalize_outcome(data["outcome"])
	# Absent avant la v3 : la proposition après un échec.
	var offer: Variant = data.get("inspiration_offer", 0.0)
	if not _is_whole_number(offer) or int(offer) < 0 or int(offer) > CombatState.InspirationOffer.NEVER:
		return null
	record.inspiration_offer = int(offer) as CombatState.InspirationOffer
	return record


## v1 : le Guerrier seul, décrit par des champs à part.
static func _upgrade_v1(data: Dictionary) -> Dictionary:
	var upgraded := data.duplicate()
	upgraded["party"] = [
		{
			"def_id": data.get("player"),
			"hp_current": data.get("player_hp"),
			"second_wind_uses": data.get("second_wind_uses"),
			"heroic_inspiration": data.get("heroic_inspiration"),
		}
	]
	return upgraded


# Le JSON lit tous les nombres en flottants : on remet des entiers.
static func _normalize_outcome(raw: Dictionary) -> Dictionary:
	if (
		raw.is_empty()
		or not _is_whole_number(raw.get("winner"))
		or not _is_whole_number(raw.get("round"))
		or typeof(raw.get("hp")) != TYPE_ARRAY
	):
		return {}
	var hp: Array[int] = []
	for value: Variant in raw["hp"]:
		if not _is_whole_number(value):
			return {}
		hp.append(int(value))
	return {"winner": int(raw["winner"]), "round": int(raw["round"]), "hp": hp}


static func _is_whole_number(value: Variant) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and float(value) == floorf(float(value))


static func _cell_to_array(cell: Vector2i) -> Array[int]:
	return [cell.x, cell.y]


static func _array_to_cell(raw: Variant) -> Variant:
	if typeof(raw) != TYPE_ARRAY or (raw as Array).size() != 2:
		return null
	if not _is_whole_number(raw[0]) or not _is_whole_number(raw[1]):
		return null
	return Vector2i(int(raw[0]), int(raw[1]))


## Arme `raw` de `actor`, ou `null`. `to_pick_up` : il ne l'a peut-être
## pas encore, puisqu'il va la ramasser ; on la cherche parmi les armes du
## jeu.
static func _weapon(actor: Combatant, raw: Variant, to_pick_up: bool = false) -> WeaponDef:
	if typeof(raw) != TYPE_STRING:
		return null
	if raw == str(WeaponDef.UNARMED_STRIKE):
		return WeaponDef.unarmed_strike()
	for weapon in actor.weapons:
		if str(weapon.id) == raw:
			return weapon
	return WeaponDef.find(StringName(raw)) if to_pick_up else null
