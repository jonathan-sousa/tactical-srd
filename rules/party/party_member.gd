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

## Exemplaires gardés au plus d'une arme de jet trouvée : un garde-fou
## contre un fichier modifié à la main, bien au-delà de ce qu'une partie
## ramasse.
const MAX_FOUND_ITEMS := 99

## Identifiant de la fiche (CharacterDef.id).
var id: StringName
var hp: int
## Utilisations restantes des capacités qui en comptent, par id de capacité
## (Combatant.resources).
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
## Objets trouvés qu'il garde, en plus de sa fiche : nombre d'exemplaires
## par id d'objet (Combatant.found), pour une arme de lancer ou une potion.
## Un objet hors de sa fiche qui ne se compte pas (une épée, la baguette)
## n'en a qu'un.
var extra_items: Dictionary[StringName, int] = {}
## Charges restantes des objets magiques qu'il porte (la baguette), par id.
var item_charges: Dictionary[StringName, int] = {}
## Bouclier trouvé qu'il porte à la place de celui de sa fiche (id d'un
## ArmorDef) ; vide : celui de sa fiche.
var shield: StringName = &""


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
		if Inventory.counts(item):
			member.extra_items[id] = combatant.found[id]
		elif combatant.definition.weapon_by_id(id) == null:
			# Une deuxième épée de même sorte ne servirait à rien : une seule.
			member.extra_items[id] = 1
	for item in combatant.items:
		if item is MagicItemDef and member.extra_items.has(item.id) and Inventory.carried(combatant, item) > 0:
			member.item_charges[item.id] = combatant.quantity_of(item.id)
	if combatant.shield != null and combatant.shield != combatant.definition.shield:
		member.shield = combatant.shield.id
	return member


## Situation après un combat (SRD « Ammunition ») : on récupère la moitié
## des munitions tirées, arrondie vers le bas. `before` : la situation au
## début du combat.
static func after_combat(before: PartyMember, combatant: Combatant) -> PartyMember:
	var member := of(combatant)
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
## jamais plus de ressources que la fiche n'en donne. Les objets trouvés
## suivent ce que `of` écrit : un seul exemplaire d'un objet qui ne se lance
## pas, et des charges seulement pour un objet magique, jamais plus que les
## siennes.
func clamp_to(definition: CharacterDef) -> void:
	hp = clampi(hp, 1, definition.max_hp)
	# Seulement les capacités de la fiche qui comptent leurs utilisations ;
	# une capacité absente du fichier les a toutes.
	var uses_kept: Dictionary[StringName, int] = {}
	for feature in definition.features:
		var uses := feature.uses_at(definition.level)
		if uses > 0:
			uses_kept[feature.id] = clampi(resources.get(feature.id, uses), 0, uses)
	resources = uses_kept
	hit_dice = definition.level if hit_dice < 0 else clampi(hit_dice, 0, definition.level)
	var kept: Dictionary[StringName, int] = {}
	for id in _ammunition_ids(definition):
		var full: int = definition.weapon_quantities[id]
		kept[id] = clampi(ammunition.get(id, full), 0, full)
	ammunition = kept
	var items_kept: Dictionary[StringName, int] = {}
	for id in extra_items:
		var item := DataRegistry.default().item(id)
		if item != null and Inventory.counts(item):
			items_kept[id] = clampi(extra_items[id], 1, MAX_FOUND_ITEMS)
		elif item != null:
			items_kept[id] = 1
	extra_items = items_kept
	var charges_kept: Dictionary[StringName, int] = {}
	for id in item_charges:
		var magic_item := DataRegistry.default().item(id) as MagicItemDef
		if magic_item != null:
			charges_kept[id] = clampi(item_charges[id], 0, magic_item.charges)
	item_charges = charges_kept


## Montée de niveau (SRD « Level Advancement ») : le personnage passe de la
## fiche `from` à la fiche `to`. Ses PV et ses PV maximum gagnent autant
## (« Hit Point maximum increases »), il gagne un dé de vie par niveau, et
## chaque capacité gagne ce que la nouvelle fiche lui donne de plus (un
## emplacement de sort au niveau 2) ; une capacité nouvelle arrive avec
## toutes ses utilisations. Les objets trouvés restent.
func level_up(from: CharacterDef, to: CharacterDef) -> void:
	id = to.id
	hp += maxi(to.max_hp - from.max_hp, 0)
	hit_dice = (from.level if hit_dice < 0 else hit_dice) + maxi(to.level - from.level, 0)
	for feature in to.features:
		var before := from.feature(feature.id)
		var uses := feature.uses_at(to.level)
		if before == null:
			resources[feature.id] = uses
		else:
			var gained := maxi(uses - before.uses_at(from.level), 0)
			resources[feature.id] = resources.get(feature.id, before.uses_at(from.level)) + gained
	clamp_to(to)


## Objet trouvé dans l'histoire : il rejoint les objets gardés
## (`extra_items`), avec toutes ses charges pour un objet magique. Une seule
## fois : un objet déjà gardé ne change pas, sauf une potion, qui se compte.
func receive(item: ItemDef) -> void:
	if item is PotionDef:
		extra_items[item.id] = mini(extra_items.get(item.id, 0) + 1, MAX_FOUND_ITEMS)
		return
	if extra_items.has(item.id):
		return
	extra_items[item.id] = 1
	if item is MagicItemDef:
		item_charges[item.id] = (item as MagicItemDef).charges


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
	if not shield.is_empty():
		combatant.shield = DataRegistry.default().armor(shield)
	for id in extra_items:
		var item := DataRegistry.default().item(id)
		if item != null:
			Inventory.keep_found(combatant, item, extra_items[id])
	for id in item_charges:
		if combatant.item_by_id(id) != null:
			combatant.quantities[id] = item_charges[id]
	# Seules les armes à munitions de la fiche en comptent : une autre clé
	# (fichier modifié à la main) est ignorée.
	for id in _ammunition_ids(combatant.definition):
		if ammunition.has(id) and combatant.quantities.has(id):
			combatant.quantities[id] = mini(ammunition[id], combatant.definition.weapon_quantities[id])


func to_dict() -> Dictionary:
	var dict := {
		"def_id": str(id),
		"hp_current": hp,
		"resources": _counts_to_dict(resources),
		"ammunition": _counts_to_dict(ammunition),
		"hit_dice": hit_dice,
		"lethal": lethal,
		"extra_items": _counts_to_dict(extra_items),
		"item_charges": _counts_to_dict(item_charges),
	}
	# Écrit seulement s'il y en a un : les fichiers sans bouclier trouvé ne
	# changent pas.
	if not shield.is_empty():
		dict["shield"] = str(shield)
	return dict


static func _counts_to_dict(counts: Dictionary[StringName, int]) -> Dictionary:
	var dict := {}
	for id in counts:
		dict[str(id)] = counts[id]
	return dict


## Lit un personnage écrit par `to_dict`. `null` si un champ manque ou n'a
## pas le bon type. Un personnage enregistré est toujours debout (1 PV ou
## plus) : on enregistre entre deux étapes, ou au début d'un combat.
## `resources` est obligatoire ; une capacité qui n'est pas sur la fiche y
## est ignorée (`clamp_to`). `ammunition` est facultatif (fichiers d'avant
## les flèches) : absent, le carquois est plein. `extra_items` aussi
## (fichiers d'avant les armes ramassées) : absent, aucun ; un objet inconnu
## du jeu rend le fichier invalide. Un fichier d'avant la sauvegarde v6 et
## l'enregistrement v7 passe d'abord par `upgrade_legacy`.
static func from_dict(raw: Variant) -> PartyMember:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var dict: Dictionary = raw
	var hp_value: Variant = dict.get("hp_current")
	if (
		typeof(dict.get("def_id")) != TYPE_STRING
		or not RecordFields.is_whole_number(hp_value)
		or int(hp_value) < 1
		or typeof(dict.get("resources")) != TYPE_DICTIONARY
	):
		return null
	var member := PartyMember.new()
	member.id = StringName(dict["def_id"])
	member.hp = int(hp_value)
	var resources: Dictionary = dict["resources"]
	for key: Variant in resources:
		var left: Variant = resources[key]
		if typeof(key) != TYPE_STRING or not RecordFields.is_whole_number(left) or int(left) < 0:
			return null
		member.resources[StringName(key)] = int(left)
	# `hit_dice` : absent des fichiers d'avant le repos court (dés intacts).
	var dice_left: Variant = dict.get("hit_dice", -1)
	if not RecordFields.is_whole_number(dice_left) or int(dice_left) < -1:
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
		if typeof(key) != TYPE_STRING or not RecordFields.is_whole_number(count) or int(count) < 0:
			return null
		member.ammunition[StringName(key)] = int(count)
	var extras: Variant = dict.get("extra_items", {})
	if typeof(extras) != TYPE_DICTIONARY:
		return null
	for key: Variant in extras:
		var count: Variant = extras[key]
		if (
			typeof(key) != TYPE_STRING
			or DataRegistry.default().item(StringName(key)) == null
			or not RecordFields.is_whole_number(count)
			or int(count) < 1
		):
			return null
		member.extra_items[StringName(key)] = int(count)
	# `item_charges` : absent des fichiers d'avant la baguette.
	var charges: Variant = dict.get("item_charges", {})
	if typeof(charges) != TYPE_DICTIONARY:
		return null
	for key: Variant in charges:
		var left: Variant = charges[key]
		if (
			typeof(key) != TYPE_STRING
			or DataRegistry.default().item(StringName(key)) == null
			or not RecordFields.is_whole_number(left)
			or int(left) < 0
		):
			return null
		member.item_charges[StringName(key)] = int(left)
	# `shield` : absent sans bouclier trouvé, et des fichiers d'avant.
	var worn: Variant = dict.get("shield", "")
	if typeof(worn) != TYPE_STRING or (worn != "" and DataRegistry.default().armor(StringName(worn)) == null):
		return null
	member.shield = StringName(worn)
	return member


## Lit une liste de personnages (au moins un). Vide si l'un d'eux est
## invalide.
static func from_dict_list(raw: Variant) -> Array[PartyMember]:
	var members: Array[PartyMember] = []
	if typeof(raw) != TYPE_ARRAY or (raw as Array).is_empty():
		return members
	for entry: Variant in raw:
		var member := from_dict(entry)
		if member == null:
			return []
		members.append(member)
	return members


static func to_dict_list(members: Array[PartyMember]) -> Array[Dictionary]:
	var dicts: Array[Dictionary] = []
	for member in members:
		dicts.append(member.to_dict())
	return dicts


## Personnage écrit avant la sauvegarde v6 et l'enregistrement v7, mis au
## format de `to_dict` : les utilisations de Second Wind
## (`second_wind_uses`) et l'Inspiration héroïque (`heroic_inspiration`,
## oui ou non) passent dans `resources`, par id de capacité ;
## `extra_weapons` devient `extra_items`. Fonction pure, appelée par les
## migrations de SaveManager et de CombatRecord. Une valeur absente ou mal
## formée passe telle quelle : `from_dict` la refuse toujours.
static func upgrade_legacy(raw: Variant) -> Variant:
	if typeof(raw) != TYPE_DICTIONARY or (raw as Dictionary).has("resources"):
		return raw
	var upgraded: Dictionary = (raw as Dictionary).duplicate(true)
	var inspiration: Variant = upgraded.get("heroic_inspiration")
	if typeof(inspiration) == TYPE_BOOL:
		inspiration = 1 if inspiration else 0
	upgraded["resources"] = {
		str(Feature.SECOND_WIND): upgraded.get("second_wind_uses"),
		str(Feature.HEROIC_INSPIRATION): inspiration,
	}
	upgraded.erase("second_wind_uses")
	upgraded.erase("heroic_inspiration")
	if upgraded.has("extra_weapons"):
		upgraded["extra_items"] = upgraded["extra_weapons"]
		upgraded.erase("extra_weapons")
	return upgraded
