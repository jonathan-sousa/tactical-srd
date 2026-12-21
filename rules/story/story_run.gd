## Une partie du récit, façon livre-jeu : le passage en cours (PassageDef),
## les drapeaux levés par les effets, le groupe et l'historique des passages
## lus, la bourse du groupe et ses aides de jeu. État pur, sans écran : la
## scène du récit (jalon L3) l'affiche et lui transmet les gestes du joueur.
##
## Ce qu'il attend du joueur (`status`) :
## - CHOOSING : un choix parmi `choices()`, seulement ceux dont les
##   conditions sont remplies (les autres sont cachés) ; un choix trop cher
##   pour la bourse est proposé, mais ne peut pas être joué (`can_afford`) ;
## - TESTING : la réponse à une question du test en cours (`check`, voir
##   StoryTest), puis la suite selon sa réussite ;
## - SAVING : un danger du passage, dont chaque personnage exposé lance son
##   jet de sauvegarde (`save`, puis les questions de chaque jet) ;
## - RESTING : un repos à prendre, le long (`long_rest`) avant le court,
##   où chacun dit s'il dépense son dé de vie (`rest`) ;
## - FIGHTING : l'issue du combat du passage (`finish_combat`) ;
## - ENDED, DEFEATED : la partie est finie (une fin, ou une défaite :
##   l'écran de défaite). Une défaite vient d'un combat perdu sans passage
##   de défaite, ou d'un danger qui fait tomber tout le groupe (`defeat`).
##
## Hors combat, un personnage qui tombe à 0 PV est stabilisé d'office et
## se relève à 1 PV ; si tout le groupe tombe, la partie est perdue
## (décision du commanditaire, 2026-12-17, docs/rules-deviations.md).
class_name StoryRun
extends RefCounted

enum Status { CHOOSING, TESTING, SAVING, RESTING, FIGHTING, ENDED, DEFEATED }
## D'où vient la défaite : l'écran de défaite propose de réessayer le combat,
## ou de reprendre au dernier choix (la dernière sauvegarde).
enum Defeat { NONE, COMBAT, HAZARD }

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
## Aides de jeu reçues (HandoutDef.id), dans l'ordre où le groupe les a
## trouvées.
var handouts: Array[StringName] = []
## Le test en cours, `null` hors d'un test.
var check: StoryTest
## Le dernier test fini, pour la carte de jet ; `null` avant le premier.
var last_check: StoryTest
var defeat := Defeat.NONE
## Les dangers du passage dont les jets restent à lancer, le premier en
## cours.
var hazards: Array[StoryEffect] = []
## L'issue du dernier danger, pour le récit ; `null` avant le premier.
var last_hazard: HazardResult
## Le choix dont le test est en cours.
var _choice: ChoiceDef
## Le danger en cours : ses jets déjà finis.
var _hazard: HazardResult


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
	if defeat != Defeat.NONE:
		return Status.DEFEATED
	if check != null:
		return Status.TESTING
	if not hazards.is_empty():
		return Status.SAVING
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
	check = StoryTest.skill_check(party[roller], definitions[roller], choice.skill, choice.dc, helped, dice)
	_finish_check(dice)


## Répond à la question du test en cours (StoryTest.answer).
func answer(accepted: bool, dice: Dice) -> void:
	assert(check != null, "Aucun test en cours.")
	check.answer(accepted, dice)
	_finish_check(dice)


## Les personnages exposés à un danger (indices dans le groupe) : celui
## qu'il nomme, ou tout le groupe.
func exposed(effect: StoryEffect) -> Array[int]:
	var found: Array[int] = []
	for i in party.size():
		if effect.to.is_empty() or party[i].id == effect.to:
			found.append(i)
	return found


## Lance le jet de sauvegarde suivant du danger en cours (SAVING) : celui du
## prochain personnage exposé. Le jet peut attendre ses réponses (TESTING,
## `answer`) ; une fois tous les jets finis, les dégâts tombent sur ceux qui
## ont raté (`last_hazard`).
func save(dice: Dice) -> void:
	assert(status() == Status.SAVING, "Aucun danger en cours.")
	var effect := hazards[0]
	if _hazard == null:
		_hazard = HazardResult.new()
		_hazard.effect = effect
	var exposed_members := exposed(effect)
	if _hazard.saves.size() >= exposed_members.size():
		_resolve_hazard(dice)
		return
	var i := exposed_members[_hazard.saves.size()]
	check = StoryTest.saving_throw(party[i], definitions[i], effect.ability, effect.dc, dice)
	_finish_check(dice)


## L'allié qui aide `roller` à ce choix (indice dans le groupe), ou -1 :
## le premier qui maîtrise la compétence, si le choix ne l'interdit pas.
func helper(choice: ChoiceDef, roller: int) -> int:
	if choice.alone or not choice.has_test():
		return -1
	for i in party.size():
		if i != roller and StoryTest.can_help(definitions[i], choice.skill):
			return i
	return -1


## Chance de réussir ce choix pour `roller`, aide comprise.
func success_chance(choice: ChoiceDef, roller: int) -> float:
	return StoryTest.success_chance(definitions[roller], choice.skill, choice.dc, helper(choice, roller) >= 0)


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
			defeat = Defeat.COMBAT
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
	assert(defeat == Defeat.COMBAT, "Aucun combat perdu à reprendre.")
	defeat = Defeat.NONE


func to_dict() -> Dictionary:
	var flag_names: Array[String] = []
	for flag in flags:
		flag_names.append(str(flag))
	var read: Array[String] = []
	for id in history:
		read.append(str(id))
	var handout_ids: Array[String] = []
	for id in handouts:
		handout_ids.append(str(id))
	return {
		"passage": str(passage_id),
		"flags": flag_names,
		"history": read,
		"party": PartyMember.to_dict_list(party),
		"rest_pending": rest_pending,
		"long_rest_pending": long_rest_pending,
		"gold": gold,
		"handouts": handout_ids,
	}


## Relit une partie écrite par `to_dict`, ou `null` si le fichier ne
## convient pas : passage inconnu de la campagne, groupe qui n'est pas le
## sien (mêmes personnages, même ordre, chacun avec la fiche de départ
## `p_definitions` ou une fiche que la campagne lui donne en montant de
## niveau, CampaignDef.sheet_of), champ manquant ou mal typé. Les valeurs
## sont ramenées dans ce que permettent les fiches. Une aide de jeu inconnue
## de la campagne refuse le fichier, comme un passage inconnu. On n'écrit
## qu'entre deux passages : jamais au milieu d'un test.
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
	var handout_ids: Variant = _names(dict.get("handouts"))
	if handout_ids == null:
		return null
	for id: StringName in handout_ids:
		if p_campaign.handout(id) == null:
			return null
	var members := PartyMember.from_dict_list(dict.get("party"))
	if members.size() != p_definitions.size():
		return null
	var sheets: Array[CharacterDef] = []
	for i in members.size():
		var sheet := p_campaign.sheet_of(p_definitions[i], members[i].id)
		if sheet == null:
			return null
		members[i].clamp_to(sheet)
		sheets.append(sheet)
	var run := StoryRun.new()
	run.campaign = p_campaign
	run.definitions = sheets
	run.party = members
	run.passage_id = StringName(dict["passage"])
	run.flags.assign(flag_names as Array)
	run.history.assign(read as Array)
	run.rest_pending = dict["rest_pending"]
	run.long_rest_pending = dict["long_rest_pending"]
	run.gold = int(dict["gold"])
	run.handouts.assign(handout_ids as Array)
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
	run.handouts = handouts.duplicate()
	run.defeat = defeat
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
					if member.id == effect.to and effect.armor != null:
						member.shield = effect.armor.id
					elif member.id == effect.to:
						member.receive(effect.item)
			StoryEffect.Kind.SHORT_REST:
				rest_pending = true
			StoryEffect.Kind.LONG_REST:
				long_rest_pending = true
			StoryEffect.Kind.GAIN_GOLD:
				gold += effect.gold
			StoryEffect.Kind.PAY_GOLD:
				gold -= mini(effect.gold, gold)
			StoryEffect.Kind.SAVING_THROW:
				hazards.append(effect)
			StoryEffect.Kind.GIVE_HANDOUT:
				if not handouts.has(effect.handout.id):
					handouts.append(effect.handout.id)
			StoryEffect.Kind.LEVEL_UP:
				_level_up(effect)


## Le personnage `effect.to` prend sa fiche du niveau suivant. Les fiches
## sont une nouvelle liste : une copie de la partie (StoryCheck) garde les
## siennes.
func _level_up(effect: StoryEffect) -> void:
	for i in party.size():
		if party[i].id == effect.to:
			party[i].level_up(definitions[i], effect.character)
			definitions = definitions.duplicate()
			definitions[i] = effect.character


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


## Une fois le test fini : pour un choix, va au passage de la réussite ou
## de l'échec ; pour un danger, passe au jet suivant, puis aux dégâts.
func _finish_check(dice: Dice) -> void:
	if not check.is_done():
		return
	var success := check.is_success()
	last_check = check
	check = null
	if _hazard != null:
		_hazard.saves.append(last_check)
		if _hazard.saves.size() >= exposed(_hazard.effect).size():
			_resolve_hazard(dice)
		return
	enter(_choice.success_passage if success else _choice.failure_passage)
	_choice = null


## Tous les jets du danger sont finis : les dégâts, lancés une fois, tombent
## sur ceux qui ont raté. À 0 PV, un personnage est stabilisé et se relève à
## 1 PV ; si tout le groupe tombe, la partie est perdue.
func _resolve_hazard(dice: Dice) -> void:
	var result := _hazard
	var exposed_members := exposed(result.effect)
	var failed: Array[int] = []
	for n in result.saves.size():
		if not result.saves[n].is_success():
			failed.append(exposed_members[n])
	var expression := DiceExpression.parse(result.effect.damage)
	if not failed.is_empty() and expression != null:
		result.damage = dice.roll(expression).total
	for i in failed:
		party[i].hp -= result.damage
		if party[i].hp <= 0:
			party[i].hp = 1
			result.fallen.append(party[i].id)
	if result.fallen.size() == party.size():
		defeat = Defeat.HAZARD
	hazards.pop_front()
	_hazard = null
	last_hazard = result
