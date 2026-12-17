## Une partie du récit, façon livre-jeu : le passage en cours (PassageDef),
## les drapeaux levés par les effets, le groupe et l'historique des passages
## lus, la bourse du groupe. État pur, sans écran : la scène du récit (jalon L3) l'affiche et lui
## transmet les gestes du joueur.
##
## Ce qu'il attend du joueur (`status`) :
## - CHOOSING : un choix parmi `choices()`, seulement ceux dont les
##   conditions sont remplies (les autres sont cachés) ; un choix trop cher
##   pour la bourse est proposé, mais ne peut pas être joué (`can_afford`) ;
## - TESTING : la réponse à une question du test en cours (`check`, voir
##   SkillCheck), puis la suite selon sa réussite ;
## - RESTING : un repos à prendre, le long (`long_rest`) avant le court,
##   où chacun dit s'il dépense son dé de vie (`rest`) ;
## - FIGHTING : l'issue du combat du passage (`finish_combat`) ;
## - ENDED, DEFEATED : la partie est finie (une fin, ou une défaite sans
##   passage de défaite : l'écran de défaite).
class_name StoryRun
extends RefCounted

enum Status { CHOOSING, TESTING, RESTING, FIGHTING, ENDED, DEFEATED }

var campaign: CampaignDef
## Fiches du groupe, dans l'ordre de `party`.
var definitions: Array[CharacterDef] = []
var party: Array[PartyMember] = []
var passage_id: StringName
var flags: Array[StringName] = []
## Passages lus, dans l'ordre, le passage en cours compris.
var history: Array[StringName] = []
var rest_pending := false
var long_rest_pending := false
## Pièces d'or du groupe.
var gold := 0
## Le test en cours, `null` hors d'un test.
var check: SkillCheck
## Le dernier test fini, pour la carte de jet ; `null` avant le premier.
var last_check: SkillCheck
var defeated := false
## Le choix dont le test est en cours.
var _choice: ChoiceDef


## Nouvelle partie : le groupe frais, au premier passage, ses effets joués.
static func start(p_campaign: CampaignDef, p_definitions: Array[CharacterDef]) -> StoryRun:
	var run := StoryRun.new()
	run.campaign = p_campaign
	run.definitions = p_definitions
	for definition in p_definitions:
		run.party.append(PartyMember.fresh(definition))
	run.enter(p_campaign.first_passage)
	return run


func passage() -> PassageDef:
	return campaign.passage(passage_id)


func status() -> Status:
	if defeated:
		return Status.DEFEATED
	if check != null:
		return Status.TESTING
	if rest_pending or long_rest_pending:
		return Status.RESTING
	if passage().encounter != null:
		return Status.FIGHTING
	if passage().is_end():
		return Status.ENDED
	return Status.CHOOSING


## Les choix proposés : ceux du passage dont toutes les conditions sont
## remplies.
func choices() -> Array[ChoiceDef]:
	var found: Array[ChoiceDef] = []
	if status() != Status.CHOOSING:
		return found
	for choice in passage().choices:
		if choice.conditions.all(func(condition: StoryCondition) -> bool: return is_met(condition)):
			found.append(choice)
	return found


func is_met(condition: StoryCondition) -> bool:
	match condition.kind:
		StoryCondition.Kind.FLAG_SET:
			return flags.has(condition.flag)
		StoryCondition.Kind.FLAG_CLEAR:
			return not flags.has(condition.flag)
	return carries(condition.item.id)


## Un personnage du groupe porte-t-il cet objet (sur sa fiche, ou trouvé) ?
func carries(item_id: StringName) -> bool:
	for i in party.size():
		if party[i].extra_items.has(item_id) or definitions[i].weapon_by_id(item_id) != null:
			return true
	return false


## La bourse suffit-elle à payer ce choix ?
func can_afford(choice: ChoiceDef) -> bool:
	return gold >= choice.cost


## Joue `choice`, en payant son prix. Avec un test, le personnage `roller` (indice dans le
## groupe) le tente, aidé d'office par un allié qui maîtrise la compétence
## (`helper`), sauf si le choix l'interdit ; la suite attend les réponses du
## test (TESTING), puis va au passage de la réussite ou de l'échec.
func choose(choice: ChoiceDef, roller: int, dice: Dice) -> void:
	assert(choices().has(choice), "Ce choix n'est pas proposé.")
	assert(can_afford(choice), "La bourse ne suffit pas.")
	gold -= choice.cost
	if not choice.has_test():
		enter(choice.target)
		return
	_choice = choice
	var helped := helper(choice, roller) >= 0
	check = SkillCheck.roll(party[roller], definitions[roller], choice.skill, choice.dc, helped, dice)
	_finish_check()


## Répond à la question du test en cours (SkillCheck.answer).
func answer(accepted: bool, dice: Dice) -> void:
	assert(check != null, "Aucun test en cours.")
	check.answer(accepted, dice)
	_finish_check()


## L'allié qui aide `roller` à ce choix (indice dans le groupe), ou -1 :
## le premier qui maîtrise la compétence, si le choix ne l'interdit pas.
func helper(choice: ChoiceDef, roller: int) -> int:
	if choice.alone or not choice.has_test():
		return -1
	for i in party.size():
		if i != roller and SkillCheck.can_help(definitions[i], choice.skill):
			return i
	return -1


## Chance de réussir ce choix pour `roller`, aide comprise.
func success_chance(choice: ChoiceDef, roller: int) -> float:
	return SkillCheck.success_chance(definitions[roller], choice.skill, choice.dc, helper(choice, roller) >= 0)


## Le personnage qui a le plus de chances de réussir ce test (le premier, à
## égalité, ou pour un choix sans test).
func best_roller(choice: ChoiceDef) -> int:
	var best := 0
	if not choice.has_test():
		return best
	for i in party.size():
		if success_chance(choice, i) > success_chance(choice, best):
			best = i
	return best


## Repos long en attente (voir LongRest) : rend ce que chacun a récupéré.
func long_rest(dice: Dice) -> Array[LongRestResult]:
	assert(long_rest_pending, "Aucun repos long en attente.")
	var results: Array[LongRestResult] = []
	for i in party.size():
		results.append(LongRest.take(party[i], definitions[i], dice))
	long_rest_pending = false
	return results


## Repos court en attente : `spend[i]` vrai si le personnage i dépense son
## dé de vie (voir ShortRest).
func rest(spend: Array[bool], dice: Dice) -> Array[ShortRestResult]:
	assert(rest_pending and not long_rest_pending, "Aucun repos court en attente, ou le repos long d'abord.")
	var results: Array[ShortRestResult] = []
	for i in party.size():
		var spends := spend[i] if i < spend.size() else false
		results.append(ShortRest.take(party[i], definitions[i], dice, spends))
	rest_pending = false
	return results


## Issue du combat du passage. Après une victoire, `after` est le groupe à
## la fin du combat (PartyMember.after_combat) : chaque personnage debout
## garde ses PV et ses ressources.
func finish_combat(victory: bool, after: Array[PartyMember] = []) -> void:
	assert(status() == Status.FIGHTING, "Aucun combat en cours.")
	var current := passage()
	if not victory:
		if current.defeat_passage.is_empty():
			defeated = true
		else:
			enter(current.defeat_passage)
		return
	for member in after:
		for i in party.size():
			if party[i].id == member.id and member.hp > 0:
				party[i] = member
	enter(current.victory_passage)


## Après une défaite sans passage de défaite : « Réessayer le combat »
## relance le combat du passage. Le groupe est celui d'avant le combat : une
## défaite ne le change pas.
func retry() -> void:
	assert(defeated, "Aucune défaite à reprendre.")
	defeated = false


func to_dict() -> Dictionary:
	var flag_names: Array[String] = []
	for flag in flags:
		flag_names.append(str(flag))
	var read: Array[String] = []
	for id in history:
		read.append(str(id))
	return {
		"passage": str(passage_id),
		"flags": flag_names,
		"history": read,
		"party": PartyMember.to_dict_list(party),
		"rest_pending": rest_pending,
		"long_rest_pending": long_rest_pending,
		"gold": gold,
	}


## Relit une partie écrite par `to_dict`, ou `null` si le fichier ne
## convient pas : passage inconnu de la campagne, groupe qui n'est pas le
## sien (mêmes fiches, même ordre), champ manquant ou mal typé. Les valeurs
## sont ramenées dans ce que permettent les fiches. On n'écrit qu'entre deux
## passages : jamais au milieu d'un test.
static func from_dict(raw: Variant, p_campaign: CampaignDef, p_definitions: Array[CharacterDef]) -> StoryRun:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var dict: Dictionary = raw
	if typeof(dict.get("passage")) != TYPE_STRING or p_campaign.passage(StringName(dict["passage"])) == null:
		return null
	var flag_names: Variant = _names(dict.get("flags"))
	var read: Variant = _names(dict.get("history"))
	if flag_names == null or read == null or typeof(dict.get("rest_pending")) != TYPE_BOOL:
		return null
	if typeof(dict.get("long_rest_pending")) != TYPE_BOOL:
		return null
	if not RecordFields.is_whole_number(dict.get("gold")) or int(dict["gold"]) < 0:
		return null
	var members := PartyMember.from_dict_list(dict.get("party"))
	if members.size() != p_definitions.size():
		return null
	for i in members.size():
		if members[i].id != p_definitions[i].id:
			return null
		members[i].clamp_to(p_definitions[i])
	var run := StoryRun.new()
	run.campaign = p_campaign
	run.definitions = p_definitions
	run.party = members
	run.passage_id = StringName(dict["passage"])
	run.flags.assign(flag_names as Array)
	run.history.assign(read as Array)
	run.rest_pending = dict["rest_pending"]
	run.long_rest_pending = dict["long_rest_pending"]
	run.gold = int(dict["gold"])
	return run


## Copie de la partie, entre deux passages : le groupe, les drapeaux, la
## bourse. Sert
## à StoryCheck, qui explore toutes les suites.
func copy() -> StoryRun:
	var run := StoryRun.new()
	run.campaign = campaign
	run.definitions = definitions
	for member in party:
		run.party.append(PartyMember.from_dict(member.to_dict()))
	run.passage_id = passage_id
	run.flags = flags.duplicate()
	run.history = history.duplicate()
	run.rest_pending = rest_pending
	run.long_rest_pending = long_rest_pending
	run.gold = gold
	run.defeated = defeated
	return run


## Va au passage `id` et joue ses effets : la suite d'un choix, d'un test
## ou d'un combat.
func enter(id: StringName) -> void:
	passage_id = id
	history.append(id)
	for effect in passage().effects:
		match effect.kind:
			StoryEffect.Kind.SET_FLAG:
				if not flags.has(effect.flag):
					flags.append(effect.flag)
			StoryEffect.Kind.CLEAR_FLAG:
				flags.erase(effect.flag)
			StoryEffect.Kind.GIVE_ITEM:
				for member in party:
					if member.id == effect.to:
						member.receive(effect.item)
			StoryEffect.Kind.SHORT_REST:
				rest_pending = true
			StoryEffect.Kind.LONG_REST:
				long_rest_pending = true
			StoryEffect.Kind.GAIN_GOLD:
				gold += effect.gold
			StoryEffect.Kind.PAY_GOLD:
				gold -= mini(effect.gold, gold)


## Une liste de noms écrite par `to_dict`, ou `null` si elle n'en est pas
## une.
static func _names(raw: Variant) -> Variant:
	if typeof(raw) != TYPE_ARRAY:
		return null
	var names: Array[StringName] = []
	for entry: Variant in raw:
		if typeof(entry) != TYPE_STRING:
			return null
		names.append(StringName(entry))
	return names


## Une fois le test fini, va au passage de la réussite ou de l'échec.
func _finish_check() -> void:
	if not check.is_done():
		return
	var success := check.is_success()
	last_check = check
	check = null
	enter(_choice.success_passage if success else _choice.failure_passage)
	_choice = null
