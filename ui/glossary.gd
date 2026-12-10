## Mots du glossaire dans un texte : `link` entoure chaque forme connue d'un
## lien BBCode (`[url=<id>]…[/url]`), que RichTextLabel souligne et que
## GlossaryLayer ouvre au survol. Toutes les apparitions sont liées
## (décision du commanditaire, 2026-12-10).
##
## Objet ordinaire, construit à partir des fiches (GlossaryEntryDef) : les
## tests en font un avec leurs propres mots ; le jeu partage celui du
## registre (`shared`).
class_name Glossary
extends RefCounted

## Balise BBCode : `[color=…]`, `[/b]`, `[url=…]`.
const TAG_PATTERN := "\\[[^\\]]*\\]"

static var _shared: Glossary

## Formes cherchées, telles qu'écrites dans le texte → id du mot.
var _ids_by_form: Dictionary[String, StringName] = {}
var _entries: Dictionary[StringName, GlossaryEntryDef] = {}
var _matcher: RegEx
var _tag: RegEx = RegEx.create_from_string(TAG_PATTERN)


func _init(entries: Array[GlossaryEntryDef]) -> void:
	var forms: Array[String] = []
	for entry: GlossaryEntryDef in entries:
		_entries[entry.id] = entry
		for form: String in entry.forms:
			for variant: String in _variants(form):
				if not _ids_by_form.has(variant):
					_ids_by_form[variant] = entry.id
					forms.append(variant)
	if forms.is_empty():
		return
	# La forme la plus longue d'abord : « action bonus » avant « action ».
	forms.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var alternatives: PackedStringArray = []
	for form: String in forms:
		alternatives.append(_pattern_of(form))
	# Note : \p{L} est une lettre de n'importe quel alphabet, accents
	# compris ; un mot n'est reconnu que s'il n'est pas collé à une autre
	# lettre (« portée » ne se lit pas dans « emportée »).
	_matcher = RegEx.create_from_string("(?<![\\p{L}\\p{N}_])(?:%s)(?![\\p{L}\\p{N}_])" % "|".join(alternatives))


## Le glossaire du jeu, construit une fois à partir du registre de données.
static func shared() -> Glossary:
	if _shared == null:
		_shared = Glossary.new(DataRegistry.default().glossary_entries())
	return _shared


## La fiche d'un mot, ou `null`.
func entry(id: StringName) -> GlossaryEntryDef:
	return _entries.get(id)


## Le texte, chaque forme connue entourée de son lien. Le BBCode déjà présent
## reste intact ; rien n'est lié à l'intérieur d'un lien existant, ni vers
## `exclude` (une définition ne renvoie pas à elle-même).
func link(bbcode: String, exclude: StringName = &"") -> String:
	if _matcher == null or bbcode.is_empty():
		return bbcode
	var result := ""
	var cursor := 0
	var in_link := 0
	for tag: RegExMatch in _tag.search_all(bbcode):
		var before := bbcode.substr(cursor, tag.get_start() - cursor)
		result += before if in_link > 0 else _link_plain(before, exclude)
		var text := tag.get_string()
		if text.begins_with("[url"):
			in_link += 1
		elif text == "[/url]":
			in_link = maxi(in_link - 1, 0)
		result += text
		cursor = tag.get_end()
	var rest := bbcode.substr(cursor)
	result += rest if in_link > 0 else _link_plain(rest, exclude)
	return result


## Les ids des mots liés dans un texte, dans l'ordre (sert aux tests et aux
## renvois).
func linked_ids(bbcode: String) -> Array[StringName]:
	var ids: Array[StringName] = []
	if _matcher == null:
		return ids
	for found: RegExMatch in _matcher.search_all(_tag.sub(bbcode, "", true)):
		ids.append(_ids_by_form[_normalized(found.get_string())])
	return ids


func _link_plain(text: String, exclude: StringName) -> String:
	if text.is_empty():
		return text
	var result := ""
	var cursor := 0
	for found: RegExMatch in _matcher.search_all(text):
		var id := _ids_by_form[_normalized(found.get_string())]
		result += text.substr(cursor, found.get_start() - cursor)
		if id == exclude:
			result += found.get_string()
		else:
			result += "[url=%s]%s[/url]" % [id, found.get_string()]
		cursor = found.get_end()
	return result + text.substr(cursor)


## Une forme en minuscule vaut aussi avec sa majuscule initiale.
static func _variants(form: String) -> Array[String]:
	var variants: Array[String] = [form]
	var first := form.left(1)
	if first != first.to_upper():
		variants.append(first.to_upper() + form.substr(1))
	return variants


## L'apostrophe droite et l'apostrophe typographique se valent.
static func _normalized(text: String) -> String:
	return text.replace("’", "'")


static func _pattern_of(form: String) -> String:
	var escaped := ""
	for character: String in form:
		if character == "'" or character == "’":
			escaped += "['’]"
		elif "\\^$.|?*+()[]{}".contains(character):
			escaped += "\\" + character
		else:
			escaped += character
	return escaped
