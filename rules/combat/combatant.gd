# gdlint: disable=max-public-methods
# Combatant est la façade de l'état d'un combattant, que tout le moteur
# interroge : le détail du bonus d'attaque (carte de jet) vit à côté de son
# total plutôt que dans une classe de plus.
## Un combattant pendant un combat : sa fiche (immuable) et son état courant.
##
## La fiche (`CharacterDef`) est partagée et jamais modifiée ; tout ce qui
## change en combat (PV, case, réaction) vit ici. Les effets temporaires
## sont rangés dans CombatState (voir Effect).
class_name Combatant
extends RefCounted

enum Side { PLAYER, ENEMY }

## CA sans armure, avant la Dextérité (SRD « Unarmored »).
const UNARMORED_ARMOR_CLASS := 10

var definition: CharacterDef
## Nom affiché : celui de la fiche, numéroté quand plusieurs combattants
## partagent la même (« Sbire gobelin 2 », voir CombatState.create_party).
var display_name: String
## Numéro parmi les combattants de même fiche, 0 s'il est seul de sa sorte.
var number: int = 0
var side: Combatant.Side
var hp: int
var cell: Vector2i
## Réaction encore disponible ? Une seule entre deux de ses tours (SRD).
var reaction_available: bool = true
## Utilisations restantes des capacités qui en comptent (Second souffle,
## Inspiration héroïque), par id de capacité (Feature.uses).
var resources: Dictionary[StringName, int] = {}
## Numéro du dernier tour où a servi chaque capacité utilisable une fois par
## tour (Savage Attacker, Attaque sournoise), par id de capacité.
var turn_uses: Dictionary[StringName, int] = {}
## Dés de vie restants (repos court). Un par niveau au départ.
var hit_dice: int
## Objets qu'il a : les armes de sa fiche, puis ce qu'il a ramassé ou
## gardé d'un combat précédent (SRD : on peut ramasser n'importe quel
## objet). La fiche, partagée, ne change jamais.
var items: Array[ItemDef] = []
## Objets trouvés qui sont à lui, par id, en plus de sa fiche : ramassés
## sur le champ de bataille (pas lâchés par un allié) ou gardés d'un
## combat précédent. Ils le suivent au combat suivant, même lancées :
## tout se récupère après le combat (PartyMember.extra_items).
var found: Dictionary[StringName, int] = {}
## Exemplaires restants des armes qui s'épuisent (javelots), munitions
## d'un arc, ou charges d'un objet magique, par id.
var quantities: Dictionary[StringName, int] = {}
## Objets en main (deux mains au plus), parmi `items`. Deux dagues
## tenues comptent deux fois.
var held: Array[ItemDef] = []
## Objets de `items` (sauf ceux qui se comptent, comme les dagues) qu'il
## n'a plus : lâchés au sol.
var lost: Array[StringName] = []
## Bouclier porté : celui de sa fiche, ou un bouclier trouvé qui l'a
## remplacé (PartyMember.shield, le bouclier +1 du trésor de la secte).
var shield: ArmorDef

# À 0 PV (SRD « Dropping to 0 Hit Points ») : un monstre meurt aussitôt, un
# personnage perd connaissance et fait des jets contre la mort.
var dead: bool = false
## Stabilisé : à 0 PV, inconscient, mais sans jet contre la mort à faire.
var stable: bool = false
var death_save_successes: int = 0
var death_save_failures: int = 0

## Frapper pour tuer (réglage du joueur, vrai par défaut). Avec l'option
## « Assommer » (faux), une attaque au corps à corps qui ferait tomber une
## créature à 0 PV la laisse à 1 PV, assommée (SRD « Knocking Out a
## Creature »).
var lethal := true
## Assommé : à 1 PV, inconscient (condition Unconscious), sans jet contre
## la mort. Se réveille s'il regagne des PV (ou après un repos court).
var knocked_out := false
## Endormi par Sommeil (condition Unconscious) : l'effet Effect.ASLEEP le
## tient à jour (Effects), et `is_down` le compte.
var asleep := false
## Paralysé par Immobilisation de personne (condition Paralyzed) : l'effet
## Effect.PARALYZED le tient à jour (Effects), et `is_helpless` le compte.
var paralyzed := false


func _init(p_definition: CharacterDef, p_side: Combatant.Side, p_cell: Vector2i = Vector2i.ZERO) -> void:
	definition = p_definition
	display_name = p_definition.display_name
	side = p_side
	cell = p_cell
	hp = p_definition.max_hp
	for feature in p_definition.features:
		if feature.uses_at(p_definition.level) > 0:
			resources[feature.id] = feature.uses_at(p_definition.level)
	hit_dice = p_definition.level
	items.assign(p_definition.weapons)
	quantities.assign(p_definition.weapon_quantities)
	held.assign(p_definition.starting_hands())
	shield = p_definition.shield


## Hors de combat : mort, à 0 PV et inconscient, assommé ou endormi
## (condition Unconscious : Incapacitated, à terre, vitesse 0).
func is_down() -> bool:
	return hp <= 0 or dead or knocked_out or asleep


## Sans défense : hors de combat (Unconscious) ou paralysé (Paralyzed). Les
## deux conditions ont en commun : vitesse 0, échec automatique aux
## sauvegardes de Force et de Dextérité, avantage aux attaques contre lui,
## et critique pour toute touche à 5 ft ou moins.
func is_helpless() -> bool:
	return is_down() or paralyzed


## À 0 PV, vivant et pas stabilisé : jets contre la mort à chaque tour.
func is_dying() -> bool:
	return hp <= 0 and not dead and not stable


## CA (SRD « Armor Class ») : celle de son armure ; sans armure, celle du
## bloc pour un monstre, 10 + Dextérité pour un personnage (« Unarmored »).
## Un bouclier y ajoute la sienne.
func armor_class() -> int:
	var dexterity_modifier := Abilities.modifier(definition.dexterity)
	var armor_class := UNARMORED_ARMOR_CLASS + dexterity_modifier
	if definition.armor != null:
		armor_class = definition.armor.armor_class_for(dexterity_modifier)
	elif definition.monster:
		armor_class = definition.armor_class
	if shield != null:
		armor_class += shield.armor_class_for(0)
	return armor_class


## Bonus au jet d'attaque : modificateur de la caractéristique de l'arme,
## plus le bonus de maîtrise s'il maîtrise l'arme, plus celui d'une arme
## magique.
func attack_bonus(weapon: WeaponDef) -> int:
	return BonusPart.total(attack_bonus_parts(weapon))


## Le détail du bonus d'attaque : la caractéristique de l'arme (la meilleure
## des deux pour une arme de finesse), puis la maîtrise si l'arme est
## maîtrisée. Jet d'attaque de sort (WeaponDef.spell) : la caractéristique
## d'incantation, puis la maîtrise (SRD « Spell attack modifier = your
## spellcasting ability modifier + your Proficiency Bonus »).
func attack_bonus_parts(weapon: WeaponDef) -> Array[BonusPart]:
	if weapon.spell != null:
		var ability := definition.spellcasting_ability
		var spell_parts: Array[BonusPart] = [
			BonusPart.of_ability(ability, Abilities.modifier(definition.ability_score(ability))),
			BonusPart.new(BonusPart.Source.PROFICIENCY, definition.proficiency_bonus),
		]
		return spell_parts
	var parts: Array[BonusPart] = [BonusPart.of_ability(_damage_ability(weapon), damage_modifier(weapon))]
	if definition.is_proficient(weapon):
		parts.append(BonusPart.new(BonusPart.Source.PROFICIENCY, definition.proficiency_bonus))
	if weapon.magic_bonus != 0:
		parts.append(BonusPart.new(BonusPart.Source.MAGIC, weapon.magic_bonus))
	return parts


## Modificateur ajouté aux dégâts : celui de la caractéristique de l'arme.
## Finesse : la Force ou la Dextérité, au choix (SRD « use your choice of
## your Strength or Dexterity modifier ») ; on prend la meilleure, le même
## modificateur servant au jet et aux dégâts. Un sort n'en ajoute aucun :
## ses dégâts sont ceux qu'il dit.
func damage_modifier(weapon: WeaponDef) -> int:
	if weapon.spell != null:
		return 0
	return Abilities.modifier(definition.ability_score(_damage_ability(weapon)))


## La caractéristique qui sert au jet et aux dégâts de l'arme. À égalité,
## une arme de finesse garde la sienne.
func _damage_ability(weapon: WeaponDef) -> Abilities.Ability:
	if not weapon.has_property(WeaponDef.FINESSE):
		return weapon.ability
	var strength := Abilities.modifier(definition.strength)
	var dexterity := Abilities.modifier(definition.dexterity)
	if strength == dexterity:
		return weapon.ability
	return Abilities.Ability.STRENGTH if strength > dexterity else Abilities.Ability.DEXTERITY


## Retire des PV sans descendre sous 0. Renvoie les PV réellement perdus.
func take_damage(amount: int) -> int:
	assert(amount >= 0, "Des dégâts ne peuvent pas être négatifs.")
	var lost := mini(amount, hp)
	hp -= lost
	return lost


## Utilisations restantes de cette capacité (0 s'il ne l'a pas).
func uses_left(feature_id: StringName) -> int:
	return resources.get(feature_id, 0)


## Dépense une utilisation de cette capacité, s'il lui en reste.
func spend_use(feature_id: StringName) -> void:
	if uses_left(feature_id) > 0:
		resources[feature_id] -= 1


## Cette capacité a-t-elle déjà servi au tour numéro `turn` ?
func has_used_on_turn(feature_id: StringName, turn: int) -> bool:
	return turn_uses.get(feature_id, -1) == turn


## Nom court (CharacterDef.short_name), numéroté comme `display_name`.
func short_name() -> String:
	var base := definition.short_name if not definition.short_name.is_empty() else definition.display_name
	return numbered(base, number)


## Nom suivi de son numéro (« Gobelin guerrier 2 ») ; sans numéro à 0.
static func numbered(base: String, p_number: int) -> String:
	return "%s %d" % [base, p_number] if p_number > 0 else base


## Rend des PV sans dépasser le maximum. Renvoie les PV réellement rendus.
## Regagner des PV à 0 PV fait reprendre connaissance : les jets contre la
## mort repartent de zéro. Un mort ne regagne rien.
func heal(amount: int) -> int:
	assert(amount >= 0, "Des soins ne peuvent pas être négatifs.")
	if dead:
		return 0
	var gained := mini(amount, definition.max_hp - hp)
	hp += gained
	if gained > 0:
		reset_death_saves()
		stable = false
		knocked_out = false
	return gained


func reset_death_saves() -> void:
	death_save_successes = 0
	death_save_failures = 0


## Exemplaires restants de cette arme (1 pour une arme qui ne s'épuise pas).
## Pour une arme à munitions (arc court), ce sont ses munitions.
func quantity(weapon: WeaponDef) -> int:
	return quantity_of(weapon.id)


func quantity_of(id: StringName) -> int:
	return quantities.get(id, 1)


## Objet de `items` portant cet identifiant, ou `null`.
func item_by_id(item_id: StringName) -> ItemDef:
	for item in items:
		if item.id == item_id:
			return item
	return null


## Arme de `items` portant cet identifiant, ou `null`.
func weapon_by_id(weapon_id: StringName) -> WeaponDef:
	return item_by_id(weapon_id) as WeaponDef


## Ses armes, dans l'ordre de `items` (le choix d'arme de l'IA en dépend).
func weapons() -> Array[WeaponDef]:
	var found_weapons: Array[WeaponDef] = []
	for item in items:
		if item is WeaponDef:
			found_weapons.append(item as WeaponDef)
	return found_weapons


## Armes de corps à corps qu'il porte (en main ou rangées), dans l'ordre de
## `items`.
func melee_weapons() -> Array[WeaponDef]:
	var melee: Array[WeaponDef] = []
	for weapon in weapons():
		if weapon.kind == WeaponDef.Kind.MELEE and Inventory.carried(self, weapon) > 0:
			melee.append(weapon)
	return melee


## Première arme de corps à corps qu'il porte, ou `null`.
func melee_weapon() -> WeaponDef:
	var melee := melee_weapons()
	return melee[0] if not melee.is_empty() else null


## Mains sans arme : celles qui ne tiennent pas le bouclier, moins les armes
## tenues. Ce ne sont pas les mains libres, qui dépendent aussi des créatures
## agrippées : voir Grappling.free_hands.
func hands_without_weapon() -> int:
	return hand_count() - held.size()


## Mains pour tenir, agripper ou faire les gestes d'un sort : deux, moins
## celle du bouclier.
func hand_count() -> int:
	return Hands.COUNT - (1 if shield != null else 0)


## La main du bouclier fait-elle les gestes des sorts (symbole sacré porté
## sur le bouclier) ?
func gestures_with_shield() -> bool:
	return shield != null and definition.holy_symbol_on_shield
