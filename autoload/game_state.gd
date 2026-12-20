## Progression de la partie : la partie du récit en cours (StoryRun, sur
## une campagne de `res://data/campaigns/`) et ce que le groupe sait des
## monstres. Prévient quand la progression change (la sauvegarde
## automatique s'y abonne).
##
## Note Godot : un autoload est un Node créé au lancement du jeu et
## accessible partout par son nom (ici `GameState`), comme un singleton
## global. Il survit aux changements de scène.
##
## Les règles du récit sont dans StoryRun ; GameState lui fournit les dés,
## prévient la sauvegarde et navigue. La logique (`complete_combat`,
## `complete_story`) ne change jamais de scène : `finish_combat`,
## `finish_story` et `go_to_current` naviguent, via SceneRouter. Les tests
## n'utilisent que la logique.
extends Node

## Émis à chaque nouveau passage, au repos, à la nouvelle partie et à la
## fin. Jamais au milieu d'un test ou d'un danger, ni sur une défaite : la
## sauvegarde reste alors au dernier passage écrit.
signal progress_changed

enum Outcome { VICTORY, DEFEAT }

var registry: DataRegistry
## La campagne jouée : celle de la nouvelle partie ou de la sauvegarde ;
## la première du menu avant toute partie.
var campaign: CampaignDef
## La partie en cours, `null` avant la première. Elle reste après la fin
## de l'histoire (`story_completed`).
var run: StoryRun
var story_completed := false
## PV et ressources de chaque personnage, dans l'ordre du groupe (ceux de
## `run`).
var party: Array[PartyMember]:
	get:
		if run == null:
			var none: Array[PartyMember] = []
			return none
		return run.party
## Types de monstres étudiés (action Étudier), par id de fiche : connus pour
## toute la partie. Sauvegardé.
var known_monsters: Array[StringName] = []
## Dés du récit (tests de compétence, repos). Aléatoires, sauf en mode
## démo (graine) et en test. Sauvegardés par leur état (`dice_state`) : une
## partie reprise relance les mêmes dés, si bien que recharger ne change pas
## l'issue d'un test.
var story_dice: Dice


func _ready() -> void:
	setup(DataRegistry.default())


## Branche le registre des données. Les erreurs des données (fiche
## introuvable, campagne qui ne se termine pas) sont signalées ici : dans un
## jeu exporté, elles passeraient sinon inaperçues jusqu'à la partie.
func setup(p_registry: DataRegistry) -> void:
	registry = p_registry
	campaign = registry.campaigns[0] if not registry.campaigns.is_empty() else null
	for error in registry.errors():
		push_error("Données : %s" % error)
	for checked in registry.campaigns:
		var definitions := _definitions_of(checked)
		if definitions.is_empty():
			continue
		for problem in StoryCheck.problems(checked, definitions):
			push_error("Campagne %s : %s" % [checked.id, problem])


## Fiches du groupe, dans l'ordre de la campagne : celles de la partie en
## cours (un personnage qui a monté de niveau a changé de fiche), sinon
## celles de départ. Vide si l'une manque.
func party_definitions() -> Array[CharacterDef]:
	return run.definitions if run != null else _definitions_of(campaign)


func _definitions_of(of_campaign: CampaignDef) -> Array[CharacterDef]:
	var definitions: Array[CharacterDef] = []
	if of_campaign == null:
		return definitions
	for id in of_campaign.party:
		var definition := registry.character(id)
		if definition == null:
			return []
		definitions.append(definition)
	return definitions


## Une partie est-elle en cours (commencée et pas finie) ?
func has_game() -> bool:
	return run != null and not story_completed


## Le passage en cours, ou `null` sans partie en cours.
func passage() -> PassageDef:
	return run.passage() if has_game() else null


## Commence `p_campaign` (sans elle : la campagne jouée) au premier passage.
func new_game(p_campaign: CampaignDef = null) -> void:
	if p_campaign != null:
		campaign = p_campaign
	run = StoryRun.start(campaign, _definitions_of(campaign))
	story_completed = false
	known_monsters.clear()
	story_dice = null
	_progressed()


## Reprend une partie sauvegardée (StoryRun.to_dict). Faux si elle ne
## correspond plus aux données du jeu (passage disparu, groupe différent).
## Un monstre inconnu du registre est oublié.
## `dice_state` : l'état des dés du récit (`dice_state`) ; vide, ils
## repartent au hasard. `campaign_id` : la campagne de la partie ; vide, la
## campagne jouée.
func restore(
	saved_run: Dictionary,
	completed: bool,
	known: Array[StringName] = [],
	dice_state: String = "",
	campaign_id: StringName = &"",
) -> bool:
	var saved_campaign := campaign if campaign_id.is_empty() else registry.campaign(campaign_id)
	if saved_campaign == null:
		return false
	var restored := StoryRun.from_dict(saved_run, saved_campaign, _definitions_of(saved_campaign))
	if restored == null:
		return false
	campaign = saved_campaign
	run = restored
	story_completed = completed
	story_dice = Dice.from_state(dice_state.to_int()) if dice_state.is_valid_int() else null
	known_monsters.clear()
	for id in known:
		if registry.character(id) != null and not known_monsters.has(id):
			known_monsters.append(id)
	return true


func learn_monster(id: StringName) -> void:
	if not known_monsters.has(id):
		known_monsters.append(id)


# --- Récit -------------------------------------------------------------------


## Joue un choix du passage ; `roller` (indice dans le groupe) tente son
## test s'il en a un (StoryRun.choose).
func choose(choice: ChoiceDef, roller: int) -> void:
	run.choose(choice, roller, _dice())
	_progressed()


## Répond à la question du test en cours (Chance, Inspiration).
func answer(accepted: bool) -> void:
	run.answer(accepted, _dice())
	_progressed()


## Lance le jet de sauvegarde suivant du danger en cours (StoryRun.save).
func save_against_hazard() -> void:
	run.save(_dice())
	_progressed()


## Les personnages qui peuvent dépenser un dé de vie au repos en attente.
func rest_candidates() -> Array[int]:
	var found: Array[int] = []
	var definitions := party_definitions()
	for i in party.size():
		if ShortRest.can_spend_hit_die(party[i], definitions[i]):
			found.append(i)
	return found


## Prend le repos long en attente (StoryRun.long_rest). Rend ce que chacun
## a récupéré.
func take_long_rest() -> Array[LongRestResult]:
	var results := run.long_rest(_dice())
	_progressed()
	return results


## Prend le repos court en attente : `spend[i]` vrai si le personnage i
## dépense son dé de vie. Rend ce que chacun a récupéré.
func take_short_rest(spend: Array[bool]) -> Array[ShortRestResult]:
	var results := run.rest(spend, _dice())
	_progressed()
	return results


## Issue du combat du passage. Après une victoire, chaque survivant debout
## garde ses PV et ses ressources. Une défaite sans passage de défaite
## laisse la partie sur le combat, sans sauvegarder : « Réessayer » le
## relance avec le groupe d'avant.
func complete_combat(outcome: Outcome, survivors: Array[Combatant] = []) -> void:
	var after: Array[PartyMember] = []
	if outcome == Outcome.VICTORY:
		for survivor in survivors:
			for member in party:
				if member.id == survivor.definition.id and survivor.hp > 0:
					after.append(PartyMember.after_combat(member, survivor))
	run.finish_combat(outcome == Outcome.VICTORY, after)
	_progressed()


## Le dernier passage est lu : l'histoire est finie.
func complete_story() -> void:
	story_completed = true
	progress_changed.emit()


# --- Navigation ----------------------------------------------------------------


func finish_combat(outcome: Outcome, survivors: Array[Combatant] = []) -> void:
	complete_combat(outcome, survivors)
	go_to_current()


func finish_story() -> void:
	complete_story()
	SceneRouter.go_to(SceneRouter.MENU)


## Relance le combat perdu (écran de défaite).
func retry_combat() -> void:
	run.retry()
	SceneRouter.go_to(SceneRouter.COMBAT)


## L'écran de la partie en cours : le récit (il lance lui-même le combat
## d'un passage après ses répliques), l'écran de défaite, ou le menu.
func go_to_current() -> void:
	if not has_game():
		SceneRouter.go_to(SceneRouter.MENU)
	elif run.status() == StoryRun.Status.DEFEATED:
		SceneRouter.go_to(SceneRouter.DEFEAT)
	else:
		SceneRouter.go_to(SceneRouter.STORY)


## Sauvegarde, sauf au milieu d'un test ou d'un danger (la partie ne
## s'écrit qu'entre deux passages) et sauf sur une défaite.
func _progressed() -> void:
	if run.status() not in [StoryRun.Status.TESTING, StoryRun.Status.SAVING, StoryRun.Status.DEFEATED]:
		progress_changed.emit()


## L'état des dés du récit, en texte pour la sauvegarde (Dice.state).
func dice_state() -> String:
	return str(_dice().state())


func _dice() -> Dice:
	if story_dice == null:
		story_dice = Dice.seeded(Autoplay.seed_value) if Autoplay.enabled else Dice.new()
	return story_dice
