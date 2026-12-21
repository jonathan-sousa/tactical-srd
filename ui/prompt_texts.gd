# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
## Questions posées au joueur pendant le combat : réactions, choix des
## jets, action préparée qui se déclenche, gestes avec les mains (voir
## Texts pour les mots communs).
class_name PromptTexts
extends RefCounted

## Esprit tactique : la question, en combat comme dans le récit.
const TACTICAL_MIND_QUESTION := "Esprit tactique : ajouter 1d10 ? (une utilisation de Second souffle, dépensée seulement si le test réussit)"


## Deuxième étape de Préparer, avec la réponse choisie.
static func ready_trigger_prompt(response: String) -> String:
	return "%s : quand ?" % response


## Réponse préparée, en clair : « attaquer (Épée à deux mains) », « agripper »,
## « se déplacer ».
static func ready_response(plan: ReadiedPlan) -> String:
	if plan.response == AttackAction.ID:
		if plan.is_grapple_or_shove():
			return Texts.UNARMED_MODE_NAMES[plan.unarmed_mode].to_lower()
		return "attaquer (%s)" % plan.weapon.display_name
	if plan.response == CastSpellAction.ID:
		if plan.spell.has_attack_roll():
			return plan.spell.display_name
		return (
			"%s (%s)" % [plan.spell.display_name, HudTexts.count(CastSpellAction.targets_for(plan.spell), "fléchette")]
		)
	if plan.response == MagicAction.ID:
		return (
			"Projectile magique (%s, %s)"
			% [
				HudTexts.count(plan.charges, "charge"),
				HudTexts.count(MagicAction.darts_for(plan.item, plan.charges), "fléchette")
			]
		)
	return Texts.READY_RESPONSE_NAMES[plan.response].to_lower()


## Option « Attaquer » de la question Préparer : l'arme choisie se lit sur
## son icône (et dans le déclencheur « à portée ») ; Agripper ou Pousser
## sont nommés.
static func ready_attack_option(weapon: WeaponDef, unarmed_mode: StringName) -> String:
	if weapon.is_unarmed() and Texts.UNARMED_MODE_NAMES.has(unarmed_mode) and unarmed_mode != WeaponDef.UNARMED_STRIKE:
		return Texts.UNARMED_MODE_NAMES[unarmed_mode]
	return "Attaquer"


## Option « à portée » de la question Préparer : « Un ennemi entre à portée
## (Arc court) ».
static func ready_trigger_option(trigger: StringName, weapon: WeaponDef) -> String:
	if trigger == ReadyAction.IN_RANGE:
		return "%s (%s)" % [Texts.READY_TRIGGER_NAMES[trigger], weapon.display_name]
	return Texts.READY_TRIGGER_NAMES[trigger]


## Déclencheur en clair, pour le journal.
static func ready_trigger(plan: ReadiedPlan) -> String:
	match plan.trigger:
		ReadyAction.ADJACENT:
			return "si un ennemi arrive à son contact"
		ReadyAction.IN_RANGE:
			return "si un ennemi entre à portée (%s)" % plan.range_weapon().display_name
	return "si un ennemi apparaît"


## Question du déclencheur : « Gobelin guerrier 1 entre à portée.
## Action préparée : attaquer (Arc court) ? »
static func ready_prompt(window: ReadyWindow) -> String:
	return (
		"%s.\nAction préparée : %s ?"
		% [LogTexts.trigger_happened(window.plan, window.enemy), ready_response(window.plan)]
	)


## Question posée au joueur quand un ennemi quitte son allonge : avec
## quelle arme, ou quelle option de la frappe à mains nues.
static func reaction_weapon_prompt(mover: Combatant) -> String:
	return "%s quitte votre allonge.\nAttaque d'opportunité : avec quoi ?" % mover.display_name


## Une réponse à l'attaque d'opportunité : « Épée à deux mains »,
## « Mains nues : frapper », « Agripper », « Pousser ».
static func reaction_option(weapon: WeaponDef) -> String:
	return (
		"%s : %s" % [weapon.display_name, Texts.UNARMED_DAMAGE.to_lower()]
		if weapon.is_unarmed()
		else weapon.display_name
	)


## Pousser : la cible a raté sa sauvegarde.
static func shove_prompt(window: ShoveWindow) -> String:
	return "%s rate sa sauvegarde.\nLe repousser d'une case, ou le mettre à terre ?" % window.target.display_name


## Bouclier : « Gobelin 1 vous touche (15 contre CA 11). Lancer Bouclier
## (réaction, un emplacement de sort) ? CA 16 jusqu'à votre prochain tour :
## l'attaque manquerait. » Par Magic Initiate : « (réaction, Magic Initiate,
## sans emplacement) ».
static func shield_prompt(window: ShieldWindow) -> String:
	var result := window.result
	var raised := result.target_armor_class + ShieldSpell.ARMOR_CLASS_BONUS
	var outcome := Texts.SHIELD_MISSES if ShieldSpell.turns_into_miss(result) else Texts.SHIELD_STILL_HITS
	var spell := ShieldSpell.spell_of(window.decider)
	var free_cast := CastSpellAction.free_cast_of(window.decider, spell)
	var cost := "un emplacement de sort" if free_cast == null else LogTexts.spell_slot_text(spell, free_cast)
	return (
		"%s vous touche (%d contre CA %d).\nLancer %s (réaction, %s) ? CA %d jusqu'à votre prochain tour : %s"
		% [
			result.attacker.display_name,
			result.total(),
			result.target_armor_class,
			spell.display_name,
			cost,
			raised,
			outcome
		]
	)


## Esprit tactique : un test de caractéristique vient d'échouer.
static func tactical_mind_prompt(window: TacticalMindWindow) -> String:
	return "%s.\n%s" % [LogTexts.test_summary(window.test), TACTICAL_MIND_QUESTION]


## Chance du Halfelin : un d20 montre un 1.
static func luck_prompt(window: LuckWindow) -> String:
	return (
		"%s.\n%s : relancer le 1 ? (le nouveau jet s'impose)"
		% [LogTexts.test_summary(window.test), window.feature.display_name]
	)


## Inspiration héroïque sur un d20.
static func inspiration_prompt(test: D20Test) -> String:
	return "%s.\nRelancer le d20 grâce à l'%s ?" % [LogTexts.test_summary(test), Texts.HEROIC_INSPIRATION.to_lower()]


## Inspiration héroïque sur les dégâts : le plus bas des dés de l'arme.
static func damage_inspiration_prompt(result: AttackResult) -> String:
	var lowest := result.damage_roll.natural_rolls.min() as int
	return (
		"Dégâts (%s) : %s.\nRelancer le dé le plus bas (%d) grâce à l'%s ?"
		% [
			result.weapon.display_name,
			LogTexts.damage_detail(result.damage_roll),
			lowest,
			Texts.HEROIC_INSPIRATION.to_lower(),
		]
	)


## Savage Attacker : quel jet de dégâts garder ?
static func savage_attacker_prompt(window: SavageAttackerWindow) -> String:
	return (
		"%s (%s) : deux jets de dégâts. Lequel garder ?"
		% [window.feature.display_name, window.result.weapon.display_name]
	)


## Réponse possible : « 12 (2d6+3 : 5 + 4 + 3) ».
static func damage_choice(roll: DiceRoll) -> String:
	return "%d (%s)" % [roll.total, LogTexts.damage_detail(roll)]


## Repos court : dépenser le dé de vie de ce personnage ?
static func hit_die_prompt(definition: CharacterDef, member: PartyMember) -> String:
	var constitution := Abilities.modifier(definition.constitution)
	return (
		"Repos court : %s (%s %d / %d) dépense-t-il son dé de vie ?\n(d%d %s, au moins 1 PV ; il ne revient qu'au repos long)"
		% [
			definition.display_name,
			Texts.HIT_POINTS,
			member.hp,
			definition.max_hp,
			definition.hit_die,
			LogTexts.signed(constitution).replace(" ", ""),
		]
	)


## Égalité d'initiative entre personnages.
static func initiative_tie_prompt(state: CombatState, window: InitiativeTieWindow) -> String:
	return "Égalité d'initiative (%d) : qui joue en premier ?" % LogTexts.initiative_of(state, window.tied[0])


## Un geste proposé par le bouton Interagir : « Ramasser : Javelot ».
static func hand_step_option(step: HandStep) -> String:
	match step.kind:
		HandStep.Kind.DRAW:
			return "Sortir : %s" % step.item.display_name
		HandStep.Kind.STOW:
			return "Ranger : %s" % step.item.display_name
	return "Ramasser : %s" % step.item.display_name


## Question d'Alert, juste après l'initiative.
static func initiative_swap_prompt(state: CombatState, decider: Combatant, ally: Combatant) -> String:
	return (
		"Échanger votre initiative (%d) avec celle de %s (%d) ? (Alert)"
		% [
			LogTexts.initiative_of(state, decider),
			ally.display_name,
			LogTexts.initiative_of(state, ally),
		]
	)


static func magic_prompt(left: int) -> String:
	return "Projectile magique : combien de charges ? (il en reste %d)" % left


## Question d'Influencer : la façon.
static func influence_prompt(target: Combatant) -> String:
	return "Influencer %s : comment ?" % target.display_name


## Question de l'action Aider sur un allié debout : la compétence.
static func assist_prompt(ally: Combatant) -> String:
	return "Aider %s : avec quelle compétence ?" % ally.display_name


## Magie : le nombre de charges, dans le menu.
static func magic_charges_option(charges: int, darts: int) -> String:
	return "%s : %s" % [HudTexts.count(charges, "charge"), HudTexts.count(darts, "fléchette")]


## Réponse d'une question et sa touche : « Frapper (1) ».
static func choice_option(text: String, key: int) -> String:
	return "%s (%d)" % [text, key]


## Bouton Oui ou Non d'une question, avec sa touche : « Oui (O) ».
static func answer_label(answer: bool) -> String:
	return "%s (O)" % Texts.YES if answer else "%s (N)" % Texts.NO


## Début d'une question quand le groupe compte plusieurs personnages : le
## nom de celui qui décide (« Roublard : »).
static func decider_prefix(decider: Combatant) -> String:
	return "%s : " % decider.display_name


## Influencer, une façon et son bonus : « Intimider (+2) ».
static func influence_option(skill: StringName, bonus: int) -> String:
	return "%s (%s)" % [Texts.INFLUENCE_OPTIONS[skill], LogTexts.signed(bonus)]


## Influencer préparé, une façon et sa cible : « Intimider : Gobelin 1 ».
static func readied_influence_option(skill: StringName, target: Combatant) -> String:
	return "%s : %s" % [Texts.INFLUENCE_OPTIONS[skill], target.display_name]
