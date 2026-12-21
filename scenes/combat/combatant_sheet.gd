## Fiche complète d'un combattant, ouverte par un clic droit sur son pion :
## un panneau posé sur le plateau. Échap, un clic ou un clic droit la ferme,
## sans rien déclencher d'autre (ni le menu pause, ni une action).
##
## En deux colonnes, pour tenir dans un écran de 720 px de haut. À gauche,
## un cartouche dessiné : nom et type, CA dans un bouclier, PV et leur
## barre, vitesse en cases, initiative, puis les six caractéristiques en
## cases (modificateur et sauvegarde ; une sauvegarde maîtrisée est en
## négatif), et les effets avec leur pictogramme. À droite, les attaques
## avec l'icône de l'arme, puis compétences, traits et ressources.
##
## Un monstre non étudié (action Étudier) garde ses secrets : son état au
## lieu de ses PV, « ? » dans ses caractéristiques, ses armes sans détail.
## Tout vient du moteur ; les phrases, des classes de textes de ui/. Les mots
## des règles y sont soulignés et s'expliquent au survol (GlossaryLayer).
class_name CombatantSheet
extends PanelContainer

signal closed

const LEFT_WIDTH := 380.0
const RIGHT_WIDTH := 420.0
const COLUMN_GAP := 16.0
## Largeur totale (marges du style Bubble : 12 px de chaque côté).
const WIDTH := LEFT_WIDTH + COLUMN_GAP + RIGHT_WIDTH + 24.0
## Écart entre une image de 32 px et son texte.
const IMAGE_GAP := 8.0
const SPEED_SQUARE := 10.0

var _area := Rect2()
var _name_label := Label.new()
var _kind_label := LinkedLabel.new()
var _shield := ArmorShield.new(ArmorShield.LARGE, true)
var _health_label := LinkedLabel.new()
var _bar := HitPointsBar.new(0.0, 14.0)
var _speed_label := LinkedLabel.new()
var _speed_squares := HBoxContainer.new()
var _initiative_label := LinkedLabel.new()
var _abilities := GridContainer.new()
var _effects := VBoxContainer.new()
var _attacks_title := LinkedLabel.new()
var _attacks := VBoxContainer.new()
var _details := LinkedLabel.new()


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	# La fiche capte la souris : un clic dessus ne passe pas au plateau.
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Fond opaque et liseré, comme les infobulles (ui/theme.tres).
	theme_type_variation = &"Bubble"
	hide()
	for label: LinkedLabel in [_kind_label, _health_label, _speed_label, _initiative_label, _attacks_title]:
		# Note Godot : sans retour à la ligne, `fit_content` donne au texte sa
		# largeur, comme un Label. Un texte court tient ainsi sur une ligne, et
		# la première mise en page (largeur encore inconnue) ne l'allonge pas.
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	add_child(box)
	var left := _column(LEFT_WIDTH)
	_name_label.add_theme_font_size_override(&"font_size", 16)
	left.add_child(_name_label)
	_kind_label.add_theme_color_override(&"default_color", Palette.MUTED)
	left.add_child(_kind_label)
	left.add_child(_stats_row())
	_abilities.columns = 3
	_abilities.add_theme_constant_override(&"h_separation", 8)
	_abilities.add_theme_constant_override(&"v_separation", 8)
	left.add_child(_abilities)
	_effects.add_theme_constant_override(&"separation", 6)
	left.add_child(_effects)
	var right := _column(RIGHT_WIDTH)
	_attacks_title.show_bbcode(Texts.colored("[b]%s[/b]" % Texts.SHEET_ATTACKS, Palette.GOLD))
	right.add_child(_attacks_title)
	_attacks.add_theme_constant_override(&"separation", 6)
	right.add_child(_attacks)
	_details.custom_minimum_size = Vector2(RIGHT_WIDTH, 0)
	right.add_child(_details)
	box.add_child(_row([left, right], int(COLUMN_GAP)))
	var hint := Label.new()
	hint.text = Texts.SHEET_CLOSE
	hint.theme_type_variation = &"MutedLabel"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(hint)


## Bouclier à gauche ; à droite, PV et barre, puis vitesse et initiative.
func _stats_row() -> HBoxContainer:
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_theme_constant_override(&"separation", 6)
	right.add_child(_health_label)
	right.add_child(_bar)
	_speed_squares.add_theme_constant_override(&"separation", 3)
	right.add_child(_row([_speed_label, _speed_squares, _initiative_label], 8))
	return _row([_shield, right], 14)


## Ouvre la fiche de `combatant`, centrée dans `area` (coordonnées
## globales). `known` : ses PV, ses caractéristiques et ses capacités sont
## connus (toujours pour un personnage ; pour un monstre, une fois étudié).
func open(state: CombatState, combatant: Combatant, is_enemy: bool, known: bool, area: Rect2) -> void:
	# Silkscreen n'a que des capitales : le nom s'écrit tel quel.
	_name_label.text = combatant.display_name
	_name_label.add_theme_color_override(&"font_color", Palette.DANGER if is_enemy else Palette.ALLY)
	_kind_label.show_text(Texts.kind_line(combatant.definition, is_enemy))
	_shield.armor_class = ArmorClass.of(state, combatant)
	_health_label.show_text(Texts.health_text(combatant, known))
	_bar.fraction = HitPointsBar.fraction_of(combatant, known)
	_show_speed(Movement.speed_in_squares(state, combatant))
	_initiative_label.show_text("· %s %d" % [Texts.SHEET_INITIATIVE, LogTexts.initiative_of(state, combatant)])
	_show_abilities(combatant.definition, known)
	_show_effects(state, combatant)
	_show_attacks(combatant, known)
	var details := HudTexts.sheet_details(combatant, is_enemy, known)
	_details.show_bbcode(details)
	_details.visible = not details.is_empty()
	_area = area
	show()
	_fit()
	# Note Godot : le texte n'est mis en page qu'à la frame suivante ; on
	# ajuste donc encore la taille une fois qu'il l'est (call_deferred).
	_fit.call_deferred()


func _show_speed(squares: int) -> void:
	_speed_label.show_text(Texts.SHEET_SPEED if squares > 0 else "%s %s" % [Texts.SHEET_SPEED, Texts.speed(0)])
	_clear(_speed_squares)
	for i in squares:
		var square := ColorRect.new()
		square.color = Palette.INK
		square.custom_minimum_size = Vector2(SPEED_SQUARE, SPEED_SQUARE)
		square.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_speed_squares.add_child(square)


func _show_abilities(definition: CharacterDef, known: bool) -> void:
	_clear(_abilities)
	for ability: Abilities.Ability in Texts.ABILITY_ABBREVIATIONS:
		var modifier := Texts.SHEET_UNKNOWN_VALUE
		var save := Texts.SHEET_UNKNOWN_VALUE
		if known:
			modifier = Texts.compact_signed(Abilities.modifier(definition.ability_score(ability)))
			save = Texts.compact_signed(definition.saving_throw_bonus(ability))
		var proficient := known and ability in definition.saving_throws
		_abilities.add_child(
			_ability_cell(Texts.ABILITY_ABBREVIATIONS[ability], modifier, Texts.SHEET_SAVE % save, proficient)
		)


## Case d'une caractéristique : son abréviation, son modificateur en grand,
## sa sauvegarde ; en négatif (fond plein) si la sauvegarde est maîtrisée.
static func _ability_cell(abbreviation: String, modifier: String, save: String, proficient: bool) -> PanelContainer:
	var ink := Palette.PAPER if proficient else Palette.INK
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.frame() if proficient else Palette.PAPER
	style.border_color = Palette.frame()
	style.set_border_width_all(2)
	style.set_content_margin_all(4)
	var cell := PanelContainer.new()
	cell.add_theme_stylebox_override(&"panel", style)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.set_meta(&"proficient", proficient)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	for pair: Array in [[abbreviation, 16], [modifier, 24], [save, 16]]:
		var label := Label.new()
		label.text = pair[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", pair[1])
		label.add_theme_color_override(&"font_color", ink)
		column.add_child(label)
	cell.add_child(column)
	return cell


## Un pictogramme et sa phrase par effet ; l'état à 0 PV d'abord, sans
## pictogramme.
func _show_effects(state: CombatState, combatant: Combatant) -> void:
	_clear(_effects)
	var down := HudTexts.sheet_down_line(combatant)
	if not down.is_empty():
		_effects.add_child(_text_row(null, LinkedLabel.escape(down), LEFT_WIDTH))
	for id in Effects.effects_on(state, combatant):
		_effects.add_child(_text_row(Icons.effect(id), HudTexts.sheet_effect(id), LEFT_WIDTH))
	_effects.visible = _effects.get_child_count() > 0


func _show_attacks(combatant: Combatant, known: bool) -> void:
	_clear(_attacks)
	for weapon in combatant.weapons():
		_attacks.add_child(
			_text_row(Art.texture(weapon.icon), HudTexts.sheet_attack(combatant, weapon, known), RIGHT_WIDTH)
		)


## Une ligne de `width` px : une image de 32 px (ou rien), puis un texte lié.
func _text_row(texture: Texture2D, bbcode: String, width: float) -> HBoxContainer:
	var label := LinkedLabel.new()
	label.custom_minimum_size = Vector2(width - Icons.SIZE - IMAGE_GAP, 0)
	label.show_bbcode(bbcode)
	var image := TextureRect.new()
	image.texture = texture
	image.custom_minimum_size = Vector2(Icons.SIZE, Icons.SIZE)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return _row([image, label], int(IMAGE_GAP))


## Une colonne de la fiche, de largeur fixe.
static func _column(width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(width, 0)
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	column.add_theme_constant_override(&"separation", 8)
	return column


static func _row(children: Array, separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", separation)
	for child: Control in children:
		row.add_child(child)
	return row


## Retire tout de suite les enfants d'une liste (la mise en page ne doit
## plus les compter), puis les libère.
static func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


## Taille au plus juste du contenu, centrée sur le plateau. Plus large que
## lui, elle déborde sur les colonnes, sans sortir de l'écran.
func _fit() -> void:
	size = Vector2(WIDTH, 0)
	reset_size()
	var screen := get_viewport_rect().size
	var at := _area.get_center() - size / 2.0
	global_position = Vector2(
		clampf(at.x, 8.0, maxf(screen.x - size.x - 8.0, 8.0)), clampf(at.y, 8.0, maxf(screen.y - size.y - 8.0, 8.0))
	)


func close() -> void:
	if visible:
		hide()
		closed.emit()


## Texte affiché, sans balises : sert aux tests.
func text() -> String:
	var lines: PackedStringArray = [
		_name_label.text,
		_kind_label.get_parsed_text(),
		"%s %d · %s" % [Texts.ARMOR_CLASS, _shield.armor_class, _health_label.get_parsed_text()],
		"%s %s" % [_speed_label.get_parsed_text(), _initiative_label.get_parsed_text()],
	]
	for cell in _abilities.get_children():
		var parts: PackedStringArray = []
		for label: Label in cell.get_child(0).get_children():
			parts.append(label.text)
		lines.append(" ".join(parts))
	for parent: Control in [_effects, _attacks]:
		for row in parent.get_children():
			lines.append((row.get_child(1) as RichTextLabel).get_parsed_text())
	lines.append(_details.get_parsed_text())
	return "\n".join(lines)


## Les cases des caractéristiques dont la sauvegarde est maîtrisée (en
## négatif), par abréviation : sert aux tests.
func proficient_saves() -> PackedStringArray:
	var found: PackedStringArray = []
	for cell in _abilities.get_children():
		if cell.get_meta(&"proficient", false):
			found.append((cell.get_child(0).get_child(0) as Label).text)
	return found


# Note Godot : _input passe avant _unhandled_input : la fiche ouverte
# consomme Échap avant le menu pause, et le clic avant le plateau.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var button := event as InputEventMouseButton
	var mouse_click := (
		button != null
		and button.pressed
		and (button.button_index == MOUSE_BUTTON_LEFT or button.button_index == MOUSE_BUTTON_RIGHT)
	)
	if event.is_action_pressed("ui_cancel") or mouse_click:
		get_viewport().set_input_as_handled()
		close()
