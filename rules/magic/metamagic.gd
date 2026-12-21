## Les options de Métamagie de l'Ensorceleur (SRD « Metamagic Options »),
## appliquées par Lancer un sort (CastSpellAction.metamagic). Une option
## par sort ; ses points de sorcellerie se paient au lancer.
##
## - Sort prudent (« Careful Spell ») : « When you cast a spell that forces
##   other creatures to make a saving throw, you can protect some of those
##   creatures from the spell's full force. [...] choose a number of those
##   creatures equal to your Charisma modifier (minimum of one Creature).
##   A chosen creature automatically succeeds on its saving throw against
##   the spell, and it takes no damage if it would normally take half
##   damage on a successful save. » Le jeu le propose sur un sort de zone,
##   le seul qui fasse sauvegarder d'autres créatures que la cible ; les
##   créatures épargnées sont les alliés du lanceur pris dans la zone,
##   dans l'ordre de leurs sauvegardes (décision de MJ : le joueur ne les
##   choisit pas, docs/rules-deviations.md).
## - Sort accéléré (« Quickened Spell ») : « When you cast a spell that has
##   a casting time of an action, you can spend 2 Sorcery Points to change
##   the casting time to a Bonus Action for this casting. You can't modify
##   a spell in this way if you've already cast a level 1+ spell on the
##   current turn, nor can you cast a level 1+ spell on this turn after
##   modifying a spell in this way. »
class_name Metamagic
extends RefCounted


## Refus d'appliquer `option` à `spell` lancé par `caster` maintenant, ou
## vide : l'option connue, ses points, un sort qui s'y prête. `spell` nul :
## seulement l'option et ses points (le bouton de l'option).
static func reason(state: CombatState, caster: Combatant, spell: SpellDef, option: StringName) -> StringName:
	var feature := caster.definition.feature(Feature.METAMAGIC) as MetamagicFeature
	if feature == null or not feature.knows(option):
		return Action.FEATURE_UNAVAILABLE
	if caster.uses_left(Feature.FONT_OF_MAGIC) < cost_of(option):
		return Action.NO_USES_LEFT
	if spell == null:
		return &""
	match option:
		MetamagicFeature.CAREFUL_SPELL:
			# Sommeil ne vise déjà que les ennemis : rien à épargner.
			if not spell.has_area() or spell.has_area_effect():
				return Action.METAMAGIC_UNSUITED
		MetamagicFeature.QUICKENED_SPELL:
			if spell.casting_time != SpellDef.CastingTime.ACTION:
				return Action.METAMAGIC_UNSUITED
			if caster.has_used_on_turn(CastSpellAction.LEVELED_SPELL, state.turn_count):
				return Action.QUICKENED_SPELL_LIMIT
	return &""


## Points de sorcellerie que coûte `option`.
static func cost_of(option: StringName) -> int:
	return MetamagicFeature.COSTS.get(option, 0)


## Paie `option` : ses points de sorcellerie ; Sort accéléré est noté au
## tour en cours (plus de sort de niveau 1 ou plus ce tour-ci).
static func spend(state: CombatState, caster: Combatant, option: StringName) -> void:
	for i in cost_of(option):
		caster.spend_use(Feature.FONT_OF_MAGIC)
	if option == MetamagicFeature.QUICKENED_SPELL:
		caster.turn_uses[MetamagicFeature.QUICKENED_SPELL] = state.turn_count


## Sort prudent : les créatures épargnées par `spell` lancé vers
## `direction`, les alliés du lanceur pris dans la zone, dans l'ordre de
## leurs sauvegardes, autant que son modificateur de Charisme (au moins
## une).
static func careful_targets(
	state: CombatState, caster: Combatant, spell: SpellDef, direction: Vector2i
) -> Array[Combatant]:
	var count := careful_count(caster)
	var found: Array[Combatant] = []
	for target in AreaSpells.targets(state, caster, spell, direction):
		if target != caster and target.side == caster.side and found.size() < count:
			found.append(target)
	return found


## Sort prudent : combien de créatures `caster` peut épargner, son
## modificateur de Charisme, au moins une.
static func careful_count(caster: Combatant) -> int:
	return maxi(1, Abilities.modifier(caster.definition.ability_score(Abilities.Ability.CHARISMA)))
