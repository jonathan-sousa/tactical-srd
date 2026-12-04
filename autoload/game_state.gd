## Progression de la partie : étape courante de l'histoire et état persistant
## du personnage. Avance dans `story.tres` et prévient quand la progression
## change (la sauvegarde automatique s'y abonne).
##
## Note Godot : un autoload est un Node créé au lancement du jeu et
## accessible partout par son nom (ici `GameState`), comme un singleton
## global. Il survit aux changements de scène.
##
## La logique (`complete_step`) ne change jamais de scène : elle dit
## seulement quoi afficher ensuite. C'est `enter`/`go_to_current_step` qui
## navigue, via SceneRouter. Les tests n'utilisent que la logique.
extends Node

## Émis à chaque nouvelle étape franchie, à la nouvelle partie et à la fin.
signal progress_changed

enum Outcome { DONE, VICTORY, DEFEAT }
enum Next { STEP, DEFEAT_SCREEN, END }

var registry: DataRegistry
var story: StoryDef
## Étape en cours. Vide quand aucune partie n'est en cours.
var current_step_id: StringName = &""
var story_completed := false
## PV et ressources de chaque personnage, dans l'ordre du groupe. Il n'y a
## pas de repos long : ce qui ne revient qu'avec lui est compté sur toute la
## partie. Une étape peut offrir un repos court (StoryStep.short_rest).
var party: Array[PartyMember] = []
## Ce qu'a rapporté le dernier repos court, pour le raconter au début du
## dialogue de l'étape. Vidé une fois lu (`take_rest_report`).
var rest_report: Array[ShortRestResult] = []
## Repos court en attente : le joueur doit encore dire qui dépense son dé de
## vie (question posée au début du dialogue). Sauvegardé.
var pending_rest := false
## Types de monstres étudiés (action Étudier), par id de fiche : connus pour
## toute la partie. Sauvegardé.
var known_monsters: Array[StringName] = []
## Dés du repos court. Aléatoires, sauf en mode démo (graine) et en test.
var rest_dice: Dice


func _ready() -> void:
	setup(DataRegistry.default())


func setup(p_registry: DataRegistry) -> void:
	registry = p_registry
	story = registry.story
	for error in registry.errors():
		push_error("Données : %s" % error)
	# Garde-fou : dans un jeu exporté, un registre vide passerait sinon
	# inaperçu jusqu'au premier combat.
	if story == null:
		return
	if story.party.is_empty():
		push_error("Données : l'histoire ne nomme aucun personnage du groupe.")
	for id in story.party:
		if registry.character(id) == null:
			push_error("Données : fiche du joueur « %s » introuvable." % id)


## Fiches du groupe, dans l'ordre. Vide si l'une d'elles manque.
func party_definitions() -> Array[CharacterDef]:
	var definitions: Array[CharacterDef] = []
	if story == null:
		return definitions
	for id in story.party:
		var definition := registry.character(id)
		if definition == null:
			return []
		definitions.append(definition)
	return definitions


func has_game() -> bool:
	return not current_step_id.is_empty()


func current_step() -> StoryStep:
	if story == null or current_step_id.is_empty():
		return null
	return story.get_step(current_step_id)


func new_game() -> void:
	current_step_id = story.first_step
	story_completed = false
	pending_rest = false
	known_monsters.clear()
	party.clear()
	for definition in party_definitions():
		party.append(PartyMember.fresh(definition))
	progress_changed.emit()


## Reprend une partie sauvegardée. Renvoie faux si l'étape n'existe plus ou
## si le groupe sauvegardé n'est pas celui du jeu (mêmes fiches, même ordre).
## Les valeurs sont ramenées dans ce que permettent les fiches.
## Les monstres étudiés qui n'existent plus dans les données sont oubliés.
func restore(
	step_id: StringName,
	members: Array[PartyMember],
	completed: bool,
	rest_waiting: bool = false,
	known: Array[StringName] = []
) -> bool:
	if not step_id.is_empty() and story.get_step(step_id) == null:
		return false
	var definitions := party_definitions()
	if members.size() != definitions.size():
		return false
	for i in members.size():
		if members[i].id != definitions[i].id:
			return false
	for i in members.size():
		members[i].clamp_to(definitions[i])
	current_step_id = step_id
	party = members
	story_completed = completed
	pending_rest = rest_waiting
	known_monsters.clear()
	for id in known:
		if registry.character(id) != null and not known_monsters.has(id):
			known_monsters.append(id)
	return true


## Objet trouvé dans l'histoire : il rejoint les objets gardés du
## personnage (PartyMember.extra_weapons), avec toutes ses charges. Une
## seule fois.
func _give(item: ItemDef, to: StringName) -> void:
	for member in party:
		if member.id == to and not member.extra_weapons.has(item.id):
			member.extra_weapons[item.id] = 1
			if item is MagicItemDef:
				member.item_charges[item.id] = (item as MagicItemDef).charges


## Un type de monstre vient d'être étudié : il le reste pour toute la partie.
func learn_monster(id: StringName) -> void:
	if not known_monsters.has(id):
		known_monsters.append(id)


## L'étape courante est terminée avec ce résultat. Renvoie ce qu'il faut
## afficher ensuite, sans changer de scène. Après une victoire, `survivors`
## est le groupe à la fin du combat : chacun garde ses PV et ses ressources.
func complete_step(outcome: Outcome, survivors: Array[Combatant] = []) -> Next:
	var step := current_step()
	assert(step != null, "Aucune étape en cours.")

	if outcome == Outcome.DEFEAT:
		if step.defeat_step.is_empty():
			# On reste sur le combat : « Réessayer » le relance à l'identique.
			return Next.DEFEAT_SCREEN
		current_step_id = step.defeat_step
		progress_changed.emit()
		return Next.STEP

	if outcome == Outcome.VICTORY:
		for survivor in survivors:
			for i in party.size():
				if party[i].id == survivor.definition.id and survivor.hp > 0:
					party[i] = PartyMember.after_combat(party[i], survivor)

	if step.is_end():
		current_step_id = &""
		story_completed = true
		progress_changed.emit()
		return Next.END

	current_step_id = step.next_step
	var next_step := current_step()
	if next_step != null and next_step.short_rest:
		pending_rest = true
	if next_step != null and next_step.gift != null:
		_give(next_step.gift, next_step.gift_to)
	progress_changed.emit()
	return Next.STEP


## Personnages qui peuvent dépenser un dé de vie au repos court en attente
## (indices dans le groupe).
func rest_candidates() -> Array[int]:
	var found: Array[int] = []
	var definitions := party_definitions()
	for i in party.size():
		if ShortRest.can_spend_hit_die(party[i], definitions[i]):
			found.append(i)
	return found


## Repos court du groupe : `spend[i]` vrai si le personnage i dépense son dé
## de vie ; Second Wind revient (voir ShortRest). Le compte rendu attend
## d'être lu (`take_rest_report`), et la partie est sauvegardée.
func take_short_rest(spend: Array[bool]) -> void:
	if rest_dice == null:
		rest_dice = Dice.seeded(Autoplay.seed_value) if Autoplay.enabled else Dice.new()
	rest_report.clear()
	var definitions := party_definitions()
	for i in party.size():
		var spends := spend[i] if i < spend.size() else false
		rest_report.append(ShortRest.take(party[i], definitions[i], rest_dice, spends))
	pending_rest = false
	progress_changed.emit()


## Compte rendu du dernier repos court, une seule fois.
func take_rest_report() -> Array[ShortRestResult]:
	var report := rest_report.duplicate()
	rest_report.clear()
	return report


# --- Navigation ----------------------------------------------------------------


## Termine l'étape puis affiche la suite.
func finish_step(outcome: Outcome, survivors: Array[Combatant] = []) -> void:
	enter(complete_step(outcome, survivors))


func enter(next: Next) -> void:
	match next:
		Next.STEP:
			go_to_current_step()
		Next.DEFEAT_SCREEN:
			SceneRouter.go_to(SceneRouter.DEFEAT)
		Next.END:
			SceneRouter.go_to(SceneRouter.MENU)


## Affiche la scène de l'étape courante (dialogue ou combat).
func go_to_current_step() -> void:
	var step := current_step()
	if step == null:
		SceneRouter.go_to(SceneRouter.MENU)
	elif step.kind == StoryStep.Kind.DIALOGUE:
		SceneRouter.go_to(SceneRouter.DIALOGUE)
	else:
		SceneRouter.go_to(SceneRouter.COMBAT)
