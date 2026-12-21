## Lancer un sort (SRD « Casting Spells », par l'action Magie : « you cast
## a spell that has a casting time of an action » ; par l'action bonus pour
## un sort qui le dit, comme Mot de guérison). Le lanceur a l'Incantation
## (SpellcastingFeature) : le sort est l'un des siens. Un sort de niveau 1
## dépense un emplacement ; un sort mineur se lance à volonté.
##
## Un seul emplacement par tour (SRD « One Spell with a Spell Slot per
## Turn » : « On a turn, you can expend only one spell slot to cast a
## spell ») : Mot de guérison puis Soins au même tour, c'est non ; un sort
## mineur reste possible.
##
## Composantes (SRD « Components ») :
## - verbale : on prononce des mots ; un lanceur caché sort de sa cachette
##   (SRD « Hide » : « you cast a spell with a Verbal component ») ;
## - somatique : « a spellcaster must have a hand free to perform these
##   gestures » ; la main du bouclier qui porte le symbole sacré du Clerc
##   suffit (décision de MJ, Combatant.gestures_with_shield).
##
## Cinq formes : Projectile magique (MagicMissile), une cible par
## fléchette ; un sort à jet d'attaque (SpellAttacks), une seule cible ; un
## sort de zone (AreaSpells), lancé dans une direction, sans cible (ou,
## pour Sommeil, SleepSpell, centré sur une intersection) ; un
## sort de soins (HealingSpells), une seule cible ; un sort à sauvegarde
## sur une créature (SaveSpells), une seule cible. Un
## sort préparé (action Préparer) a déjà dépensé son emplacement : libéré
## par la réaction (`readied`), il n'en dépense pas.
##
## Une option de Métamagie (Metamagic) peut changer le sort : Sort prudent
## épargne les alliés pris dans la zone, Sort accéléré le lance par
## l'action bonus.
class_name CastSpellAction
extends Action

const ID := &"cast_spell"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "cast_spell"
## Clé de Combatant.turn_uses : le tour où il a lancé un sort de niveau 1
## ou plus (Sort accéléré, Metamagic).
const LEVELED_SPELL := &"leveled_spell"

var spell: SpellDef
## Une cible par fléchette, dans l'ordre ; la même autant de fois qu'on veut.
## Une seule pour un sort à jet d'attaque, aucune pour un sort de zone.
var targets: Array[Combatant] = []
## Direction d'un sort de zone (l'une de Area.DIRECTIONS), Vector2i.ZERO
## pour un autre sort.
var direction := Vector2i.ZERO
## Intersection de la grille au centre d'une sphère (Sommeil, voir
## SleepSpell), CombatState.NO_CELL pour un autre sort.
var point := CombatState.NO_CELL
## Option de Métamagie (MetamagicFeature.CAREFUL_SPELL, QUICKENED_SPELL),
## vide sans métamagie.
var metamagic: StringName = &""


func _init(
	p_actor: Combatant,
	p_spell: SpellDef,
	p_targets: Array[Combatant],
	p_direction: Vector2i = Vector2i.ZERO,
	p_metamagic: StringName = &""
) -> void:
	super(p_actor)
	spell = p_spell
	targets = p_targets
	direction = p_direction
	metamagic = p_metamagic


## Lancer `p_spell`, un sort de sphère (Sommeil), centré sur
## l'intersection `p_point`.
static func centered_on(
	p_actor: Combatant, p_spell: SpellDef, p_point: Vector2i, p_metamagic: StringName = &""
) -> CastSpellAction:
	var none: Array[Combatant] = []
	var cast := CastSpellAction.new(p_actor, p_spell, none, Vector2i.ZERO, p_metamagic)
	cast.point = p_point
	return cast


## Sorts mineurs et sorts préparés de `combatant`, dans l'ordre de sa
## fiche (vide s'il n'a pas l'Incantation).
static func spells_of(combatant: Combatant) -> Array[SpellDef]:
	if not combatant.definition.has_feature(Feature.SPELLCASTING):
		var none: Array[SpellDef] = []
		return none
	return combatant.definition.spells


## Cibles à choisir pour `spell` lancé à son niveau : une par fléchette,
## une seule pour un jet d'attaque ou des soins, aucune pour un sort de
## zone ; pour un sort qui pose un effet (Bénédiction), c'est un maximum.
static func targets_for(p_spell: SpellDef) -> int:
	if p_spell.has_area():
		return 0
	if p_spell.has_attack_roll() or p_spell.is_healing() or p_spell.has_target_save():
		return 1
	return p_spell.darts_at(p_spell.level)


## Créature que `p_spell` peut viser (voir MagicMissile, SpellAttacks,
## HealingSpells, SaveSpells, BlessSpell). Charmé, on ne vise pas son
## charmeur d'un sort qui nuit.
static func validate_target(state: CombatState, caster: Combatant, p_spell: SpellDef, target: Combatant) -> StringName:
	var harmful := not p_spell.is_healing() and not p_spell.has_target_effect()
	if target != null and harmful and Conditions.is_charmed_by(state, caster, target):
		return CHARMED_BY_TARGET
	if p_spell.has_target_effect():
		return EffectSpells.validate_target(state, caster, p_spell, target)
	if p_spell.has_attack_roll():
		return SpellAttacks.validate_target(state, caster, p_spell, target)
	if p_spell.is_healing():
		return HealingSpells.validate_target(state, caster, p_spell, target)
	if p_spell.has_target_save():
		return SaveSpells.validate_target(state, caster, p_spell, target)
	return MagicMissile.validate_target(state, caster, p_spell, target)


## Refus de lancer `p_spell` maintenant, ou vide : un de ses sorts, un
## emplacement libre et aucun autre dépensé pendant ce tour (sauf sort
## mineur, ou lancé sans emplacement grâce à Initié à la magie), une main
## libre pour la composante somatique ; après un sort accéléré, plus de
## sort de niveau 1 ou plus ce tour-ci (Metamagic). Vaut pour Lancer un
## sort, pour le sort préparé (ReadyAction) et pour Bouclier. L'action ou
## l'action bonus que coûte le sort se vérifie à part (`_validate`).
static func cast_reason(state: CombatState, caster: Combatant, p_spell: SpellDef) -> StringName:
	if p_spell == null or not spells_of(caster).has(p_spell):
		return INVALID_CHOICE
	if not p_spell.is_cantrip() and caster.has_used_on_turn(MetamagicFeature.QUICKENED_SPELL, state.turn_count):
		return QUICKENED_SPELL_LIMIT
	if not p_spell.is_cantrip() and Features.free_cast_feature(caster, p_spell) == null:
		if caster.uses_left(Feature.SPELLCASTING) <= 0:
			return NO_USES_LEFT
		if caster.has_used_on_turn(Feature.SPELLCASTING, state.turn_count):
			return SPELL_SLOT_ALREADY_USED
	if p_spell.somatic and Grappling.free_hands(state, caster) <= 0 and not caster.gestures_with_shield():
		return NO_FREE_HAND
	return &""


## Le sort part : l'usage sans emplacement de Magic Initiate s'il en reste
## un pour ce sort (voir `free_cast_of`, à demander avant), sinon un
## emplacement, noté au tour en cours (aucun pour un sort mineur) ; la
## composante verbale fait sortir de sa cachette.
static func begin_casting(state: CombatState, caster: Combatant, p_spell: SpellDef) -> Array[CombatEvent]:
	if not p_spell.is_cantrip():
		caster.turn_uses[LEVELED_SPELL] = state.turn_count
		var free_cast := free_cast_of(caster, p_spell)
		if free_cast != null:
			caster.spend_use(free_cast.id)
		else:
			caster.spend_use(Feature.SPELLCASTING)
			caster.turn_uses[Feature.SPELLCASTING] = state.turn_count
	if p_spell.verbal:
		return Stealth.reveal(state, caster, CombatantRevealedEvent.CAST)
	var none: Array[CombatEvent] = []
	return none


## La capacité qui ferait lancer `p_spell` sans emplacement (Magic
## Initiate), ou `null` : un emplacement, ou rien pour un sort mineur.
static func free_cast_of(caster: Combatant, p_spell: SpellDef) -> Feature:
	if p_spell.is_cantrip():
		return null
	return Features.free_cast_feature(caster, p_spell)


## Ce que coûte `p_spell` : l'action, l'action bonus ou la réaction de son
## temps d'incantation.
static func cost_of(p_spell: SpellDef) -> Cost:
	match p_spell.casting_time:
		SpellDef.CastingTime.BONUS_ACTION:
			return Cost.BONUS_ACTION
		SpellDef.CastingTime.REACTION:
			return Cost.REACTION
	return Cost.ACTION


func _cost(_state: CombatState) -> Cost:
	if metamagic == MetamagicFeature.QUICKENED_SPELL:
		return Cost.BONUS_ACTION
	return cost_of(spell) if spell != null else Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if spell == null:
		return INVALID_CHOICE
	if spell.casting_time == SpellDef.CastingTime.REACTION:
		return CAST_AS_REACTION
	if not metamagic.is_empty():
		# Le sort préparé est déjà lancé : trop tard pour le changer.
		if readied:
			return INVALID_CHOICE
		var metamagic_reason := Metamagic.reason(state, actor, spell, metamagic)
		if not metamagic_reason.is_empty():
			return metamagic_reason
	if _cost(state) == Cost.BONUS_ACTION:
		if state.bonus_action_used:
			return BONUS_ACTION_ALREADY_USED
	elif _is_action_spent(state):
		return ACTION_ALREADY_USED
	elif state.surged and not readied:
		# Lancer un sort, c'est l'action Magie : pas celle de la Fougue.
		return SURGED_ACTION_NOT_MAGIC
	if not readied:
		var reason := cast_reason(state, actor, spell)
		if not reason.is_empty():
			return reason
	if spell.has_target_effect():
		# Jusqu'à `targets_for` créatures, chacune une seule fois.
		if targets.is_empty() or targets.size() > targets_for(spell):
			return INVALID_CHOICE
		for i in targets.size():
			if targets.find(targets[i]) != i:
				return INVALID_CHOICE
	elif targets.size() != targets_for(spell):
		return INVALID_CHOICE
	if spell.has_area_effect():
		if direction != Vector2i.ZERO:
			return INVALID_CHOICE
		var point_reason := SleepSpell.validate_point(state, actor, spell, point)
		if not point_reason.is_empty():
			return point_reason
	elif spell.has_area() != Area.DIRECTIONS.has(direction):
		return INVALID_CHOICE
	for target in targets:
		var target_reason := validate_target(state, actor, spell, target)
		if not target_reason.is_empty():
			return target_reason
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	if _cost(state) == Cost.BONUS_ACTION:
		state.bonus_action_used = true
	else:
		_spend_action(state)
	var events: Array[CombatEvent] = []
	var free_cast: Feature = null
	if readied:
		# L'énergie gardée part : la Concentration n'a plus d'objet.
		Effects.remove_effect(state, actor, Effect.CONCENTRATING)
	else:
		free_cast = free_cast_of(actor, spell)
		events.append_array(begin_casting(state, actor, spell))
	var protected: Array[Combatant] = []
	if not metamagic.is_empty():
		Metamagic.spend(state, actor, metamagic)
		if metamagic == MetamagicFeature.CAREFUL_SPELL:
			protected = Metamagic.careful_targets(state, actor, spell, direction)
		events.append(MetamagicUsedEvent.new(actor, spell, metamagic, protected))
	if spell.has_area_effect():
		events.append_array(SleepSpell.cast(state, actor, spell, point, free_cast, dice))
		return events
	if spell.has_area():
		events.append_array(AreaSpells.cast(state, actor, spell, direction, free_cast, protected, dice))
		return events
	if spell.is_healing():
		events.append_array(HealingSpells.cast(state, actor, spell, targets[0], free_cast, dice))
		return events
	if spell.has_target_effect():
		events.append_array(EffectSpells.cast(state, actor, spell, targets, free_cast))
		return events
	if spell.has_target_save():
		events.append_array(SaveSpells.cast(state, actor, spell, targets[0], dice))
		return events
	if spell.has_attack_roll():
		var weapon := spell.as_weapon()
		events.append_array(AttackSequence.begin(state, actor, targets[0], weapon, dice, false, null, false, readied))
		return events
	var damage := MagicMissile.roll(spell, targets.size(), dice)
	var missile := MagicMissileCastEvent.new(actor, null, 0, targets, damage, 0)
	missile.spell = spell
	missile.slots_left = actor.uses_left(Feature.SPELLCASTING)
	missile.free_cast = free_cast
	missile.readied = readied
	events.append(missile)
	events.append_array(MagicMissile.strike(state, spell, targets, damage))
	events.append_array(state.check_end())
	return events


func to_dict() -> Dictionary:
	var cells: Array = []
	for dart_target in targets:
		cells.append(RecordFields.cell_to_array(dart_target.cell))
	var entry := {"type": RECORD, "spell": str(spell.id), "targets": cells}
	if spell.has_area_effect():
		entry["point"] = RecordFields.cell_to_array(point)
	elif spell.has_area():
		entry["direction"] = RecordFields.cell_to_array(direction)
	if not metamagic.is_empty():
		entry["metamagic"] = str(metamagic)
	return entry


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide (sort que le lanceur n'a pas, case sans créature). La
## direction n'est écrite que pour un sort de zone (depuis la 2.0) : sans
## elle, elle vaut Vector2i.ZERO. L'option de Métamagie n'est écrite que
## si le sort en a une (depuis la 1.13) : sans elle, aucune. Le centre
## d'une sphère (Sommeil, depuis la 1.13) s'écrit sous `point`.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var spell_id: Variant = entry.get("spell")
	var cells: Variant = entry.get("targets")
	if typeof(spell_id) != TYPE_STRING or typeof(cells) != TYPE_ARRAY:
		return null
	var cast_metamagic: Variant = entry.get("metamagic", "")
	if typeof(cast_metamagic) != TYPE_STRING:
		return null
	var cast_direction := Vector2i.ZERO
	if entry.has("direction"):
		var raw_direction: Variant = RecordFields.array_to_cell(entry["direction"])
		if raw_direction == null:
			return null
		cast_direction = raw_direction
	var cast_point := CombatState.NO_CELL
	if entry.has("point"):
		var raw_point: Variant = RecordFields.array_to_cell(entry["point"])
		if raw_point == null:
			return null
		cast_point = raw_point
	var found: SpellDef = null
	for known in spells_of(actor):
		if known.id == StringName(spell_id):
			found = known
	if found == null:
		return null
	var cast_targets: Array[Combatant] = []
	for raw_cell: Variant in cells:
		var cast_target := RecordFields.combatant_at(state, raw_cell)
		if cast_target == null:
			return null
		cast_targets.append(cast_target)
	var cast := CastSpellAction.new(actor, found, cast_targets, cast_direction, StringName(cast_metamagic))
	cast.point = cast_point
	return cast
