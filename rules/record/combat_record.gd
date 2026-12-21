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
## v7 : les capacités de chaque personnage rangées par id dans `resources`,
## ses objets gardés dans `extra_items` (PartyMember.upgrade_legacy). Les
## choix ne changent pas : un enregistrement v6 se rejoue à l'identique.
##
## Un enregistrement d'une version plus ancienne passe par la chaîne de
## migrations (`_migrate`), une étape par version, jusqu'au format courant.
const VERSION := 7

## Voir _decoders.
static var _decoder_table: Dictionary[String, Callable] = {}

var seed_value: int = 0
var encounter_id: StringName
## Situation des personnages au début du combat (elle dépend de l'histoire),
## dans l'ordre du groupe.
var party: Array[PartyMember] = []
## Choix du joueur, tous personnages confondus (Action.to_dict). Le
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


## Reconstruit l'action d'un choix enregistré, pour `actor`, avec le
## `from_dict` de son type. `null` si l'entrée est invalide.
static func action_from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	# Un fichier modifié à la main peut contenir n'importe quoi : le type doit
	# être une chaîne avant d'être cherché dans la table.
	var type: Variant = entry.get("type")
	if typeof(type) != TYPE_STRING:
		return null
	var decoder: Callable = _decoders().get(type, Callable())
	if not decoder.is_valid():
		return null
	return decoder.call(state, actor, entry)


## Lecteur de chaque type de choix (from_dict de l'action), construit
## au premier usage.
static func _decoders() -> Dictionary[String, Callable]:
	if _decoder_table.is_empty():
		_decoder_table = {
			AttackAction.RECORD: AttackAction.from_dict,
			CastShieldAction.RECORD: CastShieldAction.from_dict,
			CastSpellAction.RECORD: CastSpellAction.from_dict,
			ChooseShoveAction.RECORD: ChooseShoveAction.from_dict,
			DeclineInspirationAction.RECORD: DeclineInspirationAction.from_dict,
			DeclineLuckAction.RECORD: DeclineLuckAction.from_dict,
			DeclineReactionAction.RECORD: DeclineReactionAction.from_dict,
			DeclineReadiedAction.RECORD: DeclineReadiedAction.from_dict,
			DeclineShieldAction.RECORD: DeclineShieldAction.from_dict,
			DeclineSwapAction.RECORD: DeclineSwapAction.from_dict,
			EndTurnAction.RECORD: EndTurnAction.from_dict,
			EscapeGrappleAction.RECORD: EscapeGrappleAction.from_dict,
			HelpAction.RECORD: HelpAction.from_dict,
			HideAction.RECORD: HideAction.from_dict,
			InfluenceAction.RECORD: InfluenceAction.from_dict,
			InteractAction.RECORD: InteractAction.from_dict,
			KeepDamageRollAction.RECORD: KeepDamageRollAction.from_dict,
			MagicAction.RECORD: MagicAction.from_dict,
			MoveAction.RECORD: MoveAction.from_dict,
			OpportunityAttackAction.RECORD: OpportunityAttackAction.from_dict,
			OrderInitiativeAction.RECORD: OrderInitiativeAction.from_dict,
			PotionAction.RECORD: PotionAction.from_dict,
			InnateSorceryAction.RECORD: InnateSorceryAction.from_dict,
			ReadyAction.RECORD: ReadyAction.from_dict,
			ActionSurgeAction.RECORD: ActionSurgeAction.from_dict,
			UseTacticalMindAction.RECORD: UseTacticalMindAction.from_dict,
			DeclineTacticalMindAction.RECORD: DeclineTacticalMindAction.from_dict,
			DivineSparkAction.RECORD: DivineSparkAction.from_dict,
			TurnUndeadAction.RECORD: TurnUndeadAction.from_dict,
			CreateSpellSlotAction.RECORD: CreateSpellSlotAction.from_dict,
			ConvertSpellSlotAction.RECORD: ConvertSpellSlotAction.from_dict,
			ReleaseGrappleAction.RECORD: ReleaseGrappleAction.from_dict,
			SearchAction.RECORD: SearchAction.from_dict,
			SecondWindAction.RECORD: SecondWindAction.from_dict,
			SetLethalAction.RECORD: SetLethalAction.from_dict,
			StandUpAction.RECORD: StandUpAction.from_dict,
			StandardAction.RECORD: StandardAction.from_dict,
			StudyAction.RECORD: StudyAction.from_dict,
			SwapInitiativeAction.RECORD: SwapInitiativeAction.from_dict,
			TriggerReadiedAction.RECORD: TriggerReadiedAction.from_dict,
			UnarmedStrikeAction.RECORD: UnarmedStrikeAction.from_dict,
			UseInspirationAction.RECORD: UseInspirationAction.from_dict,
			UseLuckAction.RECORD: UseLuckAction.from_dict,
			WakeAction.RECORD: WakeAction.from_dict,
		}
	return _decoder_table


func to_json() -> String:
	return (
		JSON
		. stringify(
			{
				"version": VERSION,
				"seed": seed_value,
				"encounter": str(encounter_id),
				"party": PartyMember.to_dict_list(party),
				"entries": entries,
				"outcome": outcome,
				"inspiration_offer": int(inspiration_offer),
			},
			"  "
		)
	)


## Lit un enregistrement. `null` si le texte n'en est pas un valide.
static func from_json(text: String) -> CombatRecord:
	# Note Godot : JSON.parse_string affiche une erreur dans la console pour
	# un texte invalide ; une instance de JSON rend l'erreur sans l'afficher.
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	var raw: Variant = json.data
	var version: Variant = (raw as Dictionary).get("version")
	if not RecordFields.is_whole_number(version) or int(version) < 1 or int(version) > VERSION:
		return null
	var data := _migrate(raw as Dictionary, int(version))
	if (
		not RecordFields.is_whole_number(data.get("seed"))
		or typeof(data.get("encounter")) != TYPE_STRING
		or typeof(data.get("entries")) != TYPE_ARRAY
		or typeof(data.get("outcome")) != TYPE_DICTIONARY
	):
		return null
	var members := PartyMember.from_dict_list(data.get("party"))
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
	if not RecordFields.is_whole_number(offer) or int(offer) < 0 or int(offer) > CombatState.InspirationOffer.NEVER:
		return null
	record.inspiration_offer = int(offer) as CombatState.InspirationOffer
	return record


## Met un enregistrement de la version `version` au format courant, étape
## par étape. Les versions 2 à 5 n'ont changé que les choix possibles, pas
## le fichier : rien à faire pour elles.
static func _migrate(data: Dictionary, version: int) -> Dictionary:
	var migrated := data
	for from in range(version, VERSION):
		match from:
			1:
				migrated = _migrate_v1_to_v2(migrated)
			6:
				migrated = _migrate_v6_to_v7(migrated)
	return migrated


## v1 : le Guerrier seul, décrit par des champs à part.
static func _migrate_v1_to_v2(data: Dictionary) -> Dictionary:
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


## v7 : chaque personnage au format de PartyMember.to_dict. Un groupe mal
## formé passe tel quel : la lecture le refuse.
static func _migrate_v6_to_v7(data: Dictionary) -> Dictionary:
	var party: Variant = data.get("party")
	if typeof(party) != TYPE_ARRAY:
		return data
	var upgraded := data.duplicate()
	var members: Array = []
	for member: Variant in party:
		members.append(PartyMember.upgrade_legacy(member))
	upgraded["party"] = members
	return upgraded


# Le JSON lit tous les nombres en flottants : on remet des entiers.
static func _normalize_outcome(raw: Dictionary) -> Dictionary:
	if (
		raw.is_empty()
		or not RecordFields.is_whole_number(raw.get("winner"))
		or not RecordFields.is_whole_number(raw.get("round"))
		or typeof(raw.get("hp")) != TYPE_ARRAY
	):
		return {}
	var hp: Array[int] = []
	for value: Variant in raw["hp"]:
		if not RecordFields.is_whole_number(value):
			return {}
		hp.append(int(value))
	return {"winner": int(raw["winner"]), "round": int(raw["round"]), "hp": hp}
