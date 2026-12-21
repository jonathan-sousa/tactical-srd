## Garde-fou d'une campagne du récit : parcourt toutes les situations où la
## partie peut se trouver (chaque passage, avec chaque combinaison de
## drapeaux et d'objets reçus, chaque issue de test, de danger et de
## combat) et
## rapporte ce qui cloche, en messages pour le développeur :
## - un passage cité qui n'existe pas, un test sans suite d'échec ;
## - une situation sans aucun choix proposé que la bourse permette, hors
##   d'une fin ;
## - une situation d'où aucune fin n'est atteignable (une boucle sans
##   issue) ;
## - un passage jamais atteint.
## Une liste vide : la campagne se termine toujours.
class_name StoryCheck
extends RefCounted

## Au-delà, l'exploration s'arrête et le signale : trop de drapeaux
## indépendants pour tout parcourir.
const MAX_SITUATIONS := 20000
## Marque, parmi ce que la suite lit, la bourse : un choix payant reste à
## venir. Jamais l'id d'un drapeau ni d'un objet.
const COST := &"@cost"


static func problems(campaign: CampaignDef, definitions: Array[CharacterDef]) -> Array[String]:
	var found := _structure_problems(campaign)
	if not found.is_empty():
		return found
	var runs: Array[StoryRun] = []
	var successors: Array[Array] = []
	var ends: Array[bool] = []
	var index_of := {}
	var reached := {}
	var read := _read_names(campaign)
	for start in _settled(StoryRun.start(campaign, definitions)):
		index_of[_key(start, read)] = runs.size()
		runs.append(start)
	var next := 0
	while next < runs.size():
		if runs.size() > MAX_SITUATIONS:
			found.append("Plus de %d situations : exploration arrêtée." % MAX_SITUATIONS)
			return found
		var run := runs[next]
		reached[run.passage_id] = true
		var targets := _targets(run)
		ends.append(run.status() in [StoryRun.Status.ENDED, StoryRun.Status.DEFEATED])
		if targets.is_empty() and not ends[next]:
			found.append("Aucun choix proposé au passage %s (drapeaux : %s)." % [run.passage_id, run.flags])
		var indices: Array[int] = []
		for target in targets:
			var following := run.copy()
			if target.is_empty():
				following.defeat = StoryRun.Defeat.COMBAT
			else:
				following.enter(target)
			for settled in _settled(following):
				var key := _key(settled, read)
				if not index_of.has(key):
					index_of[key] = runs.size()
					runs.append(settled)
				indices.append(index_of[key])
		successors.append(indices)
		next += 1
	found.append_array(_trapped(runs, successors, ends))
	for passage in campaign.passages:
		if not reached.has(passage.id):
			found.append("Passage jamais atteint : %s." % passage.id)
	return found


## Les situations où mène l'arrivée dans un passage, une fois ses repos
## pris et ses dangers passés : le groupe y survit toujours, et un danger
## qui fait des dégâts peut aussi le faire tomber tout entier (défaite). Les
## PV ne sont pas suivis : ils ne choisissent aucune suite.
static func _settled(run: StoryRun) -> Array[StoryRun]:
	run.rest_pending = false
	run.long_rest_pending = false
	var harmful := run.hazards.any(func(effect: StoryEffect) -> bool: return not effect.damage.is_empty())
	run.hazards.clear()
	var found: Array[StoryRun] = [run]
	if harmful:
		var fallen := run.copy()
		fallen.defeat = StoryRun.Defeat.HAZARD
		found.append(fallen)
	return found


## Ce qu'on vérifie sans jouer : les passages cités existent, chaque test a
## ses deux suites et une compétence connue, chaque combat sa victoire,
## chaque danger des dégâts lisibles et un personnage du groupe, chaque aide
## de jeu donnée est listée par la campagne.
static func _structure_problems(campaign: CampaignDef) -> Array[String]:
	var found: Array[String] = []
	if campaign.passage(campaign.first_passage) == null:
		found.append("Premier passage introuvable : %s." % campaign.first_passage)
	var ids := {}
	for passage in campaign.passages:
		if ids.has(passage.id):
			found.append("Passage en double : %s." % passage.id)
		ids[passage.id] = true
		if passage.encounter != null and passage.victory_passage.is_empty():
			found.append("Combat sans passage de victoire : %s." % passage.id)
		for effect in passage.effects:
			if effect.kind == StoryEffect.Kind.GIVE_HANDOUT:
				if effect.handout == null or campaign.handout(effect.handout.id) != effect.handout:
					found.append("Aide de jeu hors de la campagne au passage %s." % passage.id)
				continue
			if effect.kind == StoryEffect.Kind.LEVEL_UP:
				if effect.character == null or not _sheet_ids(campaign).has(effect.to):
					found.append("Montée de niveau sans fiche, ou hors du groupe, au passage %s." % passage.id)
				continue
			if effect.kind != StoryEffect.Kind.SAVING_THROW:
				continue
			if not effect.damage.is_empty() and DiceExpression.parse(effect.damage) == null:
				found.append("Dégâts illisibles au passage %s : %s." % [passage.id, effect.damage])
			if not effect.to.is_empty() and not _sheet_ids(campaign).has(effect.to):
				found.append("Personnage hors du groupe au passage %s : %s." % [passage.id, effect.to])
		for choice in passage.choices:
			if choice.has_test():
				if not CharacterDef.SKILL_ABILITIES.has(choice.skill):
					found.append("Compétence inconnue au passage %s : %s." % [passage.id, choice.skill])
				if choice.success_passage.is_empty() or choice.failure_passage.is_empty():
					found.append("Test sans suite de réussite ou d'échec au passage %s." % passage.id)
		for target in passage.targets():
			if not target.is_empty() and campaign.passage(target) == null:
				found.append("Passage cité introuvable au passage %s : %s." % [passage.id, target])
			elif target.is_empty() and passage.encounter == null:
				found.append("Choix sans passage suivant au passage %s." % passage.id)
	return found


## Les fiches du groupe : celles de départ, et celles qu'il prend en montant
## de niveau.
static func _sheet_ids(campaign: CampaignDef) -> Array[StringName]:
	var ids: Array[StringName] = campaign.party.duplicate()
	for passage in campaign.passages:
		for effect in passage.effects:
			if effect.kind == StoryEffect.Kind.LEVEL_UP and effect.character != null:
				ids.append(effect.character.id)
	return ids


## Les suites possibles d'une situation : chaque passage où mènent les choix
## proposés que la bourse permet (réussite et échec d'un test), ou les issues du combat. Une
## défaite sans passage de défaite donne une suite vide : la partie finit.
static func _targets(run: StoryRun) -> Array[StringName]:
	var targets: Array[StringName] = []
	match run.status():
		StoryRun.Status.FIGHTING:
			targets.append(run.passage().victory_passage)
			targets.append(run.passage().defeat_passage)
		StoryRun.Status.CHOOSING:
			for choice in run.choices():
				if run.can_afford(choice):
					targets.append_array(choice.targets())
	return targets


## Les situations d'où aucune fin n'est atteignable.
static func _trapped(runs: Array[StoryRun], successors: Array[Array], ends: Array[bool]) -> Array[String]:
	var predecessors: Array[Array] = []
	predecessors.resize(runs.size())
	for i in runs.size():
		predecessors[i] = []
	for i in runs.size():
		for j: int in successors[i]:
			predecessors[j].append(i)
	var escapes: Array[bool] = ends.duplicate()
	var queue: Array[int] = []
	for i in runs.size():
		if ends[i]:
			queue.append(i)
	while not queue.is_empty():
		var i: int = queue.pop_back()
		for j: int in predecessors[i]:
			if not escapes[j]:
				escapes[j] = true
				queue.append(j)
	var found: Array[String] = []
	for i in runs.size():
		if not escapes[i]:
			found.append(
				"Aucune fin atteignable depuis le passage %s (drapeaux : %s)." % [runs[i].passage_id, runs[i].flags]
			)
	return found


## Pour chaque passage, ce que la suite peut encore lire : les drapeaux et
## les objets que lit une condition de choix de ce passage ou d'un passage
## atteignable depuis lui, et la bourse (`COST`) si un choix payant reste
## atteignable. Le reste ne change plus la suite : un drapeau qu'aucun choix
## ne lira (une trace pour plus tard, ou un lieu qu'on a quitté pour de bon)
## ne distingue pas deux situations. Sans ce tri, chaque action facultative
## d'un lieu qu'on visite dans n'importe quel ordre doublerait
## l'exploration, jusqu'à la fin de l'histoire.
static func _read_names(campaign: CampaignDef) -> Dictionary:
	var live := {}
	var next_of := {}
	for passage in campaign.passages:
		var read := {}
		var targets: Array[StringName] = []
		for choice in passage.choices:
			targets.append_array(choice.targets())
			if choice.cost > 0:
				read[COST] = true
			for condition in choice.conditions:
				if condition.kind == StoryCondition.Kind.ITEM_CARRIED and condition.item != null:
					read[condition.item.id] = true
				else:
					read[condition.flag] = true
		targets.append_array([passage.victory_passage, passage.defeat_passage])
		live[passage.id] = read
		next_of[passage.id] = targets
	var changed := true
	while changed:
		changed = false
		for id: StringName in live:
			var read: Dictionary = live[id]
			for target: StringName in next_of[id]:
				for name: StringName in live.get(target, {}):
					if not read.has(name):
						read[name] = true
						changed = true
	return live


## Ce qui distingue deux situations : le passage, les drapeaux et les objets
## reçus que la suite peut encore lire (`live`, voir `_read_names`), la
## bourse si un choix payant reste à venir, et la défaite.
static func _key(run: StoryRun, live: Dictionary) -> String:
	var read: Dictionary = live.get(run.passage_id, {})
	var flag_names: Array[String] = []
	for flag in run.flags:
		if read.has(flag):
			flag_names.append(str(flag))
	flag_names.sort()
	var items: Array[String] = []
	for member in run.party:
		for id in member.extra_items:
			if read.has(id):
				items.append("%s:%s" % [member.id, id])
	items.sort()
	var gold := run.gold if read.has(COST) else -1
	return "%s|%s|%s|%d|%s" % [run.passage_id, ",".join(flag_names), ",".join(items), gold, run.defeat]
