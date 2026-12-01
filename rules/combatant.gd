# gdlint: disable=max-public-methods
# Exemption temporaire (plan qualité 1.7.2) : à retirer au découpage de Q2.
## Un combattant pendant un combat : sa fiche (immuable) et son état courant.
##
## La fiche (`CharacterDef`) est partagée et jamais modifiée ; tout ce qui
## change en combat (PV, position, réaction) vit ici. Les effets temporaires
## sont rangés dans CombatState (voir Effect).
class_name Combatant
extends RefCounted

enum Side { PLAYER, ENEMY }

var definition: CharacterDef
## Nom affiché : celui de la fiche, numéroté quand plusieurs combattants
## partagent la même (« Sbire gobelin 2 », voir CombatState.create_party).
var display_name: String
## Numéro parmi les combattants de même fiche, 0 s'il est seul de sa sorte.
var number: int = 0
var side: Combatant.Side
var hp: int
var position: Vector2i
## Réaction encore disponible ? Une seule entre deux de ses tours (SRD).
var reaction_available: bool = true
## Utilisations de Second Wind restantes.
var second_wind_uses: int
## Dés de vie restants (repos court). Un par niveau au départ.
var hit_dice: int
## Inspiration héroïque disponible ?
var heroic_inspiration: bool
## Armes qu'il a : celles de sa fiche, puis celles qu'il a ramassées ou
## gardées d'un combat précédent (SRD : on peut ramasser n'importe quel
## objet). La fiche, partagée, ne change jamais.
var weapons: Array[WeaponDef] = []
## Armes trouvées qui sont à lui, par id, en plus de sa fiche : ramassées
## sur le champ de bataille (pas lâchées par un allié) ou gardées d'un
## combat précédent. Elles le suivent au combat suivant, même lancées :
## tout se récupère après le combat (PartyMember.extra_weapons).
var found: Dictionary[StringName, int] = {}
## Exemplaires restants des armes qui s'épuisent (javelots), par id.
var quantities: Dictionary[StringName, int] = {}
## Armes en main (deux mains au plus), parmi `weapons`. Deux dagues
## tenues comptent deux fois.
var held: Array[WeaponDef] = []
## Armes de `weapons` (sauf celles qui se comptent, comme les dagues) qu'il
## n'a plus : lâchées au sol.
var lost: Array[StringName] = []
## Numéro du dernier tour où Savage Attacker a servi (une fois par tour).
var savage_attacker_turn: int = -1
## Numéro du dernier tour où l'Attaque sournoise a servi (une fois par tour).
var sneak_attack_turn: int = -1

# À 0 PV (SRD « Dropping to 0 Hit Points ») : un monstre meurt aussitôt, un
# personnage perd connaissance et fait des jets contre la mort.
var is_dead: bool = false
## Stabilisé : à 0 PV, inconscient, mais sans jet contre la mort à faire.
var is_stable: bool = false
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


func _init(p_definition: CharacterDef, p_side: Combatant.Side, p_position: Vector2i = Vector2i.ZERO) -> void:
	definition = p_definition
	display_name = p_definition.display_name
	side = p_side
	position = p_position
	hp = p_definition.max_hp
	second_wind_uses = p_definition.second_wind_uses
	hit_dice = p_definition.level
	heroic_inspiration = p_definition.heroic_inspiration
	weapons.assign(p_definition.weapons)
	quantities.assign(p_definition.weapon_quantities)
	held.assign(p_definition.starting_hands())


## Hors de combat : mort, à 0 PV et inconscient, ou assommé (condition
## Unconscious : Incapacitated, à terre, vitesse 0).
func is_down() -> bool:
	return hp <= 0 or is_dead or knocked_out


## À 0 PV, vivant et pas stabilisé : jets contre la mort à chaque tour.
func is_dying() -> bool:
	return hp <= 0 and not is_dead and not is_stable


func armor_class() -> int:
	return definition.armor_class


## Bonus au jet d'attaque : modificateur de la caractéristique de l'arme,
## plus le bonus de maîtrise s'il maîtrise l'arme.
func attack_bonus(weapon: WeaponDef) -> int:
	var bonus := damage_modifier(weapon)
	if definition.is_proficient(weapon):
		bonus += definition.proficiency_bonus
	return bonus


## Modificateur ajouté aux dégâts : celui de la caractéristique de l'arme.
## Finesse : la Force ou la Dextérité, au choix (SRD « use your choice of
## your Strength or Dexterity modifier ») ; on prend la meilleure, le même
## modificateur servant au jet et aux dégâts.
func damage_modifier(weapon: WeaponDef) -> int:
	var modifier := Abilities.modifier(definition.ability_score(weapon.ability))
	if weapon.has_property(WeaponDef.FINESSE):
		modifier = maxi(Abilities.modifier(definition.strength), Abilities.modifier(definition.dexterity))
	return modifier


## Retire des PV sans descendre sous 0. Renvoie les PV réellement perdus.
func take_damage(amount: int) -> int:
	assert(amount >= 0, "Des dégâts ne peuvent pas être négatifs.")
	var lost := mini(amount, hp)
	hp -= lost
	return lost


## Chance du Halfelin : ses 1 au d20 sont relancés.
func is_lucky() -> bool:
	return definition.has_trait(CharacterDef.HALFLING_LUCK)


## Nom court (CharacterDef.short_name), numéroté comme `display_name`.
func short_name() -> String:
	var base := definition.short_name if not definition.short_name.is_empty() else definition.display_name
	return "%s %d" % [base, number] if number > 0 else base


## Rend des PV sans dépasser le maximum. Renvoie les PV réellement rendus.
## Regagner des PV à 0 PV fait reprendre connaissance : les jets contre la
## mort repartent de zéro. Un mort ne regagne rien.
func heal(amount: int) -> int:
	assert(amount >= 0, "Des soins ne peuvent pas être négatifs.")
	if is_dead:
		return 0
	var gained := mini(amount, definition.max_hp - hp)
	hp += gained
	if gained > 0:
		reset_death_saves()
		is_stable = false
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


## Arme de `weapons` portant cet identifiant, ou `null`.
func weapon_by_id(weapon_id: StringName) -> WeaponDef:
	for weapon in weapons:
		if weapon.id == weapon_id:
			return weapon
	return null


## Armes de corps à corps qu'il porte (en main ou rangées), dans l'ordre de
## `weapons`.
func melee_weapons() -> Array[WeaponDef]:
	var melee: Array[WeaponDef] = []
	for weapon in weapons:
		if weapon.kind == WeaponDef.Kind.MELEE and carried(weapon) > 0:
			melee.append(weapon)
	return melee


## Première arme de corps à corps qu'il porte, ou `null`.
func melee_weapon() -> WeaponDef:
	var melee := melee_weapons()
	return melee[0] if not melee.is_empty() else null


# --- Mains et objets ---------------------------------------------------------


## Arme qui se compte en exemplaires (javelots, dagues) ? Les munitions
## d'un arc, elles, ne sont pas l'arc.
func stacks(weapon: WeaponDef) -> bool:
	return weapon.has_property(WeaponDef.THROWN) and quantities.has(weapon.id)


## Exemplaires portés, en main ou rangés.
func carried(weapon: WeaponDef) -> int:
	if stacks(weapon):
		return quantity(weapon)
	return 0 if lost.has(weapon.id) else 1


## Exemplaires rangés (portés, mais pas en main).
func stowed(weapon: WeaponDef) -> int:
	return carried(weapon) - held.count(weapon)


func free_hands() -> int:
	return Hands.COUNT - held.size()


## Récupère une arme ramassée. Une arme qu'il n'avait pas rejoint
## `weapons` : une arme de lancer se compte alors en exemplaires, une arme à
## munitions arrive sans munitions. Renvoie l'exemplaire de `weapons`.
func receive(weapon: WeaponDef) -> WeaponDef:
	var own := _adopt(weapon)
	if stacks(own):
		quantities[own.id] = quantity(own) + 1
	else:
		lost.erase(own.id)
	return own


## Armes gardées d'un combat précédent (PartyMember.extra_weapons) : rangées,
## en plus de celles de sa fiche.
func keep_found(weapon: WeaponDef, count: int) -> void:
	var own := _adopt(weapon)
	if stacks(own):
		quantities[own.id] = quantity(own) + count
	found[own.id] = count


func _adopt(weapon: WeaponDef) -> WeaponDef:
	var own := weapon_by_id(weapon.id)
	if own != null:
		return own
	weapons.append(weapon)
	if weapon.has_property(WeaponDef.THROWN) or weapon.has_property(WeaponDef.AMMUNITION):
		quantities[weapon.id] = 0
	return weapon


## Une arme tenue quitte ses mains et ce qu'il porte (lâchée au sol).
func release(weapon: WeaponDef) -> void:
	held.erase(weapon)
	if stacks(weapon):
		quantities[weapon.id] = quantity(weapon) - 1
	elif not lost.has(weapon.id):
		lost.append(weapon.id)
