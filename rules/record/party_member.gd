## Ce qu'un personnage joueur garde d'un combat à l'autre : ses PV, les
## ressources qui ne reviennent qu'avec un repos, absent du jeu (Second Wind,
## Inspiration héroïque), ses munitions (flèches) et les armes trouvées
## qu'il garde.
##
## Sert à la progression de l'histoire (GameState), à la sauvegarde
## (SaveManager) et aux enregistrements de combat (CombatRecord). Lu depuis un
## fichier, il est validé champ par champ (`from_dict`).
class_name PartyMember
extends RefCounted

## Identifiant de la fiche (CharacterDef.id).
var id: StringName
var hp: int
## Utilisations restantes des capacités qui en comptent, par id de capacité
## (Combatant.resources). Dans un fichier, elles s'écrivent encore sous les
## anciennes clés `second_wind_uses` et `heroic_inspiration` (voir
## `to_dict`), jusqu'à la sauvegarde v6.
var resources: Dictionary[StringName, int] = {}
## Munitions restantes, par id d'arme (propriété Ammunition : l'arc court et
## ses flèches). Une arme absente a toutes celles de sa fiche.
var ammunition: Dictionary[StringName, int] = {}
## Dés de vie restants (un par niveau ; ils reviennent au repos long, absent
## du jeu). -1 : pas encore connu, la fiche donne le compte (`clamp_to`).
var hit_dice: int = -1
## Frapper pour tuer ou pour assommer (réglage du joueur, voir
## Combatant.lethal).
var lethal: bool = true
## Armes trouvées qu'il garde, en plus de sa fiche : nombre d'exemplaires
## par id d'arme (Combatant.found). Une arme hors de sa fiche qui ne se
## compte pas (une épée) n'en a qu'un.
var extra_weapons: Dictionary[StringName, int] = {}
## Charges restantes des objets magiques qu'il porte (la baguette), par id.
var item_charges: Dictionary[StringName, int] = {}


## Personnage frais : PV et ressources de sa fiche.
static func fresh(definition: CharacterDef) -> PartyMember:
	var member := PartyMember.new()
	member.id = definition.id
	member.hp = definition.max_hp
	member.clamp_to(definition)
	return member


## Situation d'un personnage en combat.
static func of(combatant: Combatant) -> PartyMember:
	var member := PartyMember.new()
	member.id = combatant.definition.id
	member.hp = combatant.hp
	member.resources.assign(combatant.resources)
	member.hit_dice = combatant.hit_dice
	member.lethal = combatant.lethal
	for id in _ammunition_ids(combatant.definition):
		member.ammunition[id] = combatant.quantity_of(id)
	for id in combatant.found:
		var item := combatant.item_by_id(id)
		if item == null or combatant.found[id] <= 0:
			continue
		if item is WeaponDef and (item as WeaponDef).has_property(WeaponDef.THROWN):
			member.extra_weapons[id] = combatant.found[id]
		elif combatant.definition.weapon_by_id(id) == null:
			# Une deuxième épée de même sorte ne servirait à rien : une seule.
			member.extra_weapons[id] = 1
	for item in combatant.items:
		if item is MagicItemDef and member.extra_weapons.has(item.id) and Inventory.carried(combatant, item) > 0:
			member.item_charges[item.id] = combatant.quantity_of(item.id)
	return member


## Situation après un combat (SRD « Ammunition ») : on récupère la moitié
## des munitions tirées, arrondie vers le bas. `before` : la situation au
## début du combat.
static func after_combat(before: PartyMember, combatant: Combatant) -> PartyMember:
	var member := of(combatant)
	# Un objet magique lâché (inconscient) et repris par un allié revient à
	# son porteur : ses charges, inconnues ici, restent celles du début.
	for id in before.item_charges:
		if member.extra_weapons.has(id) and not member.item_charges.has(id):
			member.item_charges[id] = before.item_charges[id]
	for id in member.ammunition:
		var spent := maxi(before.ammunition.get(id, member.ammunition[id]) - member.ammunition[id], 0)
		member.ammunition[id] += spent / 2
	return member


## Armes à munitions de la fiche qui en comptent (arc court : 20 flèches).
static func _ammunition_ids(definition: CharacterDef) -> Array[StringName]:
	var ids: Array[StringName] = []
	for weapon in definition.weapons:
		if weapon.has_property(WeaponDef.AMMUNITION) and definition.weapon_quantities.has(weapon.id):
			ids.append(weapon.id)
	return ids


## Ramène les valeurs dans ce que permet la fiche : de 1 PV au maximum,
## jamais plus de ressources que la fiche n'en donne.
func clamp_to(definition: CharacterDef) -> void:
	hp = clampi(hp, 1, definition.max_hp)
	# Seulement les capacités de la fiche qui comptent leurs utilisations ;
	# une capacité absente du fichier les a toutes.
	var uses_kept: Dictionary[StringName, int] = {}
	for feature in definition.features:
		if feature.uses > 0:
			uses_kept[feature.id] = clampi(resources.get(feature.id, feature.uses), 0, feature.uses)
	resources = uses_kept
	hit_dice = definition.level if hit_dice < 0 else clampi(hit_dice, 0, definition.level)
	var kept: Dictionary[StringName, int] = {}
	for id in _ammunition_ids(definition):
		var full: int = definition.weapon_quantities[id]
		kept[id] = clampi(ammunition.get(id, full), 0, full)
	ammunition = kept


## Utilisations restantes de cette capacité (0 s'il ne l'a pas).
func uses_left(feature_id: StringName) -> int:
	return resources.get(feature_id, 0)


## Reprend cette situation pour un combattant tout juste créé.
func apply_to(combatant: Combatant) -> void:
	combatant.hp = mini(hp, combatant.definition.max_hp)
	for id in resources:
		if combatant.resources.has(id):
			combatant.resources[id] = resources[id]
	if hit_dice >= 0:
		combatant.hit_dice = hit_dice
	combatant.lethal = lethal
	for id in extra_weapons:
		var item := DataRegistry.default().item(id)
		if item != null:
			Inventory.keep_found(combatant, item, extra_weapons[id])
	for id in item_charges:
		if combatant.item_by_id(id) != null:
			combatant.quantities[id] = item_charges[id]
	for id in ammunition:
		if combatant.quantities.has(id):
			combatant.quantities[id] = mini(ammunition[id], combatant.definition.weapon_quantities[id])


func to_dict() -> Dictionary:
	return {
		"def_id": str(id),
		"hp_current": hp,
		"second_wind_uses": resources.get(Feature.SECOND_WIND, 0),
		"heroic_inspiration": resources.get(Feature.HEROIC_INSPIRATION, 0) > 0,
		"ammunition": _ammunition_to_dict(),
		"hit_dice": hit_dice,
		"lethal": lethal,
		"extra_weapons": _counts_to_dict(extra_weapons),
		"item_charges": _counts_to_dict(item_charges),
	}


func _ammunition_to_dict() -> Dictionary:
	return _counts_to_dict(ammunition)


static func _counts_to_dict(counts: Dictionary[StringName, int]) -> Dictionary:
	var dict := {}
	for id in counts:
		dict[str(id)] = counts[id]
	return dict


## Lit un personnage écrit par `to_dict`. `null` si un champ manque ou n'a
## pas le bon type. Un personnage enregistré est toujours debout (1 PV ou
## plus) : on enregistre entre deux étapes, ou au début d'un combat.
## `ammunition` est facultatif (fichiers d'avant les flèches) : absent, le
## carquois est plein. `extra_weapons` aussi (fichiers d'avant les armes
## ramassées) : absent, aucune ; une arme inconnue du jeu rend le fichier
## invalide.
static func from_dict(raw: Variant) -> PartyMember:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var dict: Dictionary = raw
	var hp_value: Variant = dict.get("hp_current")
	var uses: Variant = dict.get("second_wind_uses")
	var inspiration: Variant = dict.get("heroic_inspiration")
	if (
		typeof(dict.get("def_id")) != TYPE_STRING
		or not _is_whole_number(hp_value)
		or int(hp_value) < 1
		or not _is_whole_number(uses)
		or int(uses) < 0
		or typeof(inspiration) != TYPE_BOOL
	):
		return null
	var member := PartyMember.new()
	member.id = StringName(dict["def_id"])
	member.hp = int(hp_value)
	member.resources[Feature.SECOND_WIND] = int(uses)
	member.resources[Feature.HEROIC_INSPIRATION] = 1 if inspiration else 0
	# `hit_dice` : absent des fichiers d'avant le repos court (dés intacts).
	var dice_left: Variant = dict.get("hit_dice", -1)
	if not _is_whole_number(dice_left) or int(dice_left) < -1:
		return null
	member.hit_dice = int(dice_left)
	# `lethal` : absent des fichiers d'avant le réglage (létal).
	var lethal_value: Variant = dict.get("lethal", true)
	if typeof(lethal_value) != TYPE_BOOL:
		return null
	member.lethal = lethal_value
	var ammunition: Variant = dict.get("ammunition", {})
	if typeof(ammunition) != TYPE_DICTIONARY:
		return null
	for key: Variant in ammunition:
		var count: Variant = ammunition[key]
		if typeof(key) != TYPE_STRING or not _is_whole_number(count) or int(count) < 0:
			return null
		member.ammunition[StringName(key)] = int(count)
	var extras: Variant = dict.get("extra_weapons", {})
	if typeof(extras) != TYPE_DICTIONARY:
		return null
	for key: Variant in extras:
		var count: Variant = extras[key]
		if (
			typeof(key) != TYPE_STRING
			or DataRegistry.default().item(StringName(key)) == null
			or not _is_whole_number(count)
			or int(count) < 1
		):
			return null
		member.extra_weapons[StringName(key)] = int(count)
	# `item_charges` : absent des fichiers d'avant la baguette.
	var charges: Variant = dict.get("item_charges", {})
	if typeof(charges) != TYPE_DICTIONARY:
		return null
	for key: Variant in charges:
		var left: Variant = charges[key]
		if (
			typeof(key) != TYPE_STRING
			or DataRegistry.default().item(StringName(key)) == null
			or not _is_whole_number(left)
			or int(left) < 0
		):
			return null
		member.item_charges[StringName(key)] = int(left)
	return member


## Lit une liste de personnages (au moins un). Vide si l'un d'eux est
## invalide.
static func list_from(raw: Variant) -> Array[PartyMember]:
	var members: Array[PartyMember] = []
	if typeof(raw) != TYPE_ARRAY or (raw as Array).is_empty():
		return members
	for entry: Variant in raw:
		var member := from_dict(entry)
		if member == null:
			return []
		members.append(member)
	return members


static func list_to(members: Array[PartyMember]) -> Array[Dictionary]:
	var dicts: Array[Dictionary] = []
	for member in members:
		dicts.append(member.to_dict())
	return dicts


# Piège Godot : JSON ne distingue pas entiers et décimaux, tout nombre lu
# devient un float. On accepte 12.0 mais pas 2.5 ni "12".
static func _is_whole_number(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	return typeof(value) == TYPE_FLOAT and is_equal_approx(value, roundf(value))
