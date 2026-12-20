## Cartouche d'un combattant, en tête de la bulle au survol (son pion ou sa
## pastille d'initiative) : sa CA dans un bouclier, ses PV (son état, pour un
## monstre non étudié) et leur barre, les pictogrammes de ses effets. Le nom
## des effets et le reste sont dans le texte de la bulle.
##
## Tout vient du moteur : il ne fait qu'afficher ce qu'il lui demande.
class_name CombatantSummary
extends HBoxContainer

var _shield := ArmorShield.new(ArmorShield.SMALL)
var _health_label := Label.new()
var _bar := HitPointsBar.new(0.0, 12.0)
var _pictos := HBoxContainer.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 10)
	add_child(_shield)
	var middle := VBoxContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	middle.add_theme_constant_override(&"separation", 4)
	middle.add_child(_health_label)
	middle.add_child(_bar)
	add_child(middle)
	_pictos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pictos.add_theme_constant_override(&"separation", 4)
	add_child(_pictos)


## Montre ce combattant ; `exact` : ses PV en chiffres, sinon son état.
func show_combatant(state: CombatState, combatant: Combatant, exact: bool) -> void:
	_shield.armor_class = ArmorClass.of(state, combatant)
	_health_label.text = Texts.health_text(combatant, exact)
	_bar.fraction = HitPointsBar.fraction_of(combatant, exact)
	for child in _pictos.get_children():
		child.queue_free()
	for id in Effects.effects_on(state, combatant):
		var picto := Icons.effect(id)
		if picto != null:
			_pictos.add_child(pictogram(picto))


## Texte du cartouche (CA et PV) : sert aux tests.
func text() -> String:
	return "%s %d · %s" % [Texts.ARMOR_CLASS, _shield.armor_class, _health_label.text]


## Nombre de pictogrammes montrés : sert aux tests.
func pictogram_count() -> int:
	var count := 0
	for child in _pictos.get_children():
		if not child.is_queued_for_deletion():
			count += 1
	return count


## Un pictogramme d'effet, à sa taille (32 px), sans lissage.
static func pictogram(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return rect
