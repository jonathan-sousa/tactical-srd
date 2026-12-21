## Registre des données du jeu : charge les fiches de `res://data` et les
## retrouve par leur id stable. La sauvegarde ne stocke que ces ids.
##
## Objet ordinaire (pas un autoload), donc testable sans lancer le jeu.
##
## Piège Godot : dans un jeu exporté, les .tres sont convertis en binaire et
## renommés (fichiers `.remap`). Parcourir le dossier avec DirAccess marche
## dans l'éditeur mais plus dans l'exécutable. `ResourceLoader.list_directory`
## renvoie les noms d'origine dans les deux cas.
class_name DataRegistry
extends RefCounted

const DATA_ROOT := "res://data"
## Chaque campagne a son dossier dans `campaigns/`, du nom de son id :
## `campaign.tres` (CampaignDef), `passages/`, `handouts/`.
const CAMPAIGNS_FOLDER := "campaigns"
const CAMPAIGN_FILE := "campaign.tres"

# Note GDScript : une variable `static` est partagée par toute la classe
# (comme une variable de classe Ruby `@@x`).
static var _default: DataRegistry

## Les campagnes, dans l'ordre du menu (CampaignDef.order, puis id).
var campaigns: Array[CampaignDef] = []

var _characters: Dictionary[StringName, CharacterDef] = {}
## Armes et objets magiques, dans une seule table : un id désigne un seul
## objet, quel que soit son dossier.
var _items: Dictionary[StringName, ItemDef] = {}
## Armures et boucliers (un bouclier trouvé se retrouve par son id).
var _armor: Dictionary[StringName, ArmorDef] = {}
var _encounters: Dictionary[StringName, EncounterDef] = {}
var _glossary: Dictionary[StringName, GlossaryEntryDef] = {}
var _errors: Array[String] = []


## Charge tout le contenu de `root`. Les problèmes (fichier du mauvais type,
## id différent du nom de fichier) sont listés par `errors()`.
static func load_from(root: String = DATA_ROOT) -> DataRegistry:
	var registry := DataRegistry.new()
	registry._load_folder(root.path_join("characters"), registry._characters, "CharacterDef")
	registry._load_folder(root.path_join("weapons"), registry._items, "WeaponDef")
	# Objets magiques : à charges (la baguette) ou à boire (la potion).
	registry._load_folder(root.path_join("magic_items"), registry._items, "MagicItemDef", "PotionDef")
	registry._load_folder(root.path_join("armor"), registry._armor, "ArmorDef")
	registry._load_folder(root.path_join("encounters"), registry._encounters, "EncounterDef")
	registry._load_folder(root.path_join("glossary"), registry._glossary, "GlossaryEntryDef")
	registry._load_campaigns(root.path_join(CAMPAIGNS_FOLDER))
	return registry


## Le contenu du jeu (`res://data`), chargé une fois. Les règles s'en
## servent pour retrouver un objet par son id (sauvegarde, enregistrement).
static func default() -> DataRegistry:
	if _default == null:
		_default = load_from()
	return _default


# --- Recherche par id ----------------------------------------------------------
# Un id inconnu renvoie `null` sans rien afficher : c'est à l'appelant de
# décider du message (par exemple une sauvegarde qui cite un id disparu).


func character(id: StringName) -> CharacterDef:
	return _characters.get(id)


## Armure ou bouclier.
func armor(id: StringName) -> ArmorDef:
	return _armor.get(id)


## Arme ou objet magique.
func item(id: StringName) -> ItemDef:
	return _items.get(id)


## Arme seulement : `null` pour un objet qui n'en est pas une.
func weapon(id: StringName) -> WeaponDef:
	return _items.get(id) as WeaponDef


func encounter(id: StringName) -> EncounterDef:
	return _encounters.get(id)


## La campagne `id`, ou `null`.
func campaign(id: StringName) -> CampaignDef:
	for found in campaigns:
		if found.id == id:
			return found
	return null


## Un mot du glossaire des règles, ou `null`.
func glossary_entry(id: StringName) -> GlossaryEntryDef:
	return _glossary.get(id)


## Tous les mots du glossaire.
func glossary_entries() -> Array[GlossaryEntryDef]:
	var entries: Array[GlossaryEntryDef] = []
	entries.assign(_glossary.values())
	return entries


func errors() -> Array[String]:
	return _errors


# --- Chargement --------------------------------------------------------------


## `other_class` : un second type admis dans le dossier, s'il y en a un.
func _load_folder(folder: String, into: Dictionary, expected_class: StringName, other_class: StringName = &"") -> void:
	if not DirAccess.dir_exists_absolute(folder):
		_errors.append("Dossier introuvable : %s" % folder)
		return

	for file in ResourceLoader.list_directory(folder):
		if not file.ends_with(".tres"):
			continue
		var path := folder.path_join(file)
		var resource := ResourceLoader.load(path)
		if (
			resource == null
			or resource.get_script() == null
			or not [expected_class, other_class].has((resource.get_script() as Script).get_global_name())
		):
			_errors.append("%s n'est pas un %s." % [path, expected_class])
			continue

		# Convention : l'id est le nom du fichier. Elle garantit aussi l'unicité
		# des ids dans un dossier.
		var id: StringName = resource.get("id")
		var expected_id := StringName(file.get_basename())
		if id != expected_id:
			_errors.append("%s : id « %s » différent du nom de fichier « %s »." % [path, id, expected_id])
			continue
		# Deux dossiers peuvent partager une table (armes et objets magiques).
		if into.has(id):
			_errors.append("%s : id « %s » déjà pris." % [path, id])
			continue
		into[id] = resource


## Charge les campagnes, une par dossier. Qu'elles se terminent toujours,
## GameState le vérifie au démarrage (StoryCheck) : le vérifier ici
## bouclerait, car les copies de partie de StoryCheck relisent les objets
## dans le registre par défaut.
func _load_campaigns(folder: String) -> void:
	if DirAccess.dir_exists_absolute(folder):
		for entry in ResourceLoader.list_directory(folder):
			# Note Godot : list_directory marque un sous-dossier d'un « / » final.
			if entry.ends_with("/"):
				var id := entry.trim_suffix("/")
				_load_campaign(folder.path_join(id).path_join(CAMPAIGN_FILE), StringName(id))
	if campaigns.is_empty():
		_errors.append("Campagne introuvable dans %s" % folder)
		return
	campaigns.sort_custom(
		func(a: CampaignDef, b: CampaignDef) -> bool: return a.order < b.order or (a.order == b.order and a.id < b.id)
	)


func _load_campaign(path: String, folder_id: StringName) -> void:
	if not ResourceLoader.exists(path):
		_errors.append("Campagne introuvable : %s" % path)
		return
	var loaded := ResourceLoader.load(path) as CampaignDef
	if loaded == null:
		_errors.append("%s n'est pas un CampaignDef." % path)
		return
	if loaded.id != folder_id:
		_errors.append("%s : id « %s » différent du dossier « %s »." % [path, loaded.id, folder_id])
		return
	for id in loaded.party:
		if character(id) == null:
			_errors.append("Campagne %s : fiche du groupe « %s » introuvable." % [loaded.id, id])
	campaigns.append(loaded)
