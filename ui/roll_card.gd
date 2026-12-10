## Carte de jet : le dernier jet de dés, mis en scène. En haut, qui lance
## quoi ; à droite, la difficulté en grand (CA ou DD) et ce qu'elle désigne ;
## le d20 roule puis s'arrête (deux dés pour l'avantage, celui qu'on écarte
## grisé) ; chaque part du bonus s'ajoute, puis le total et un tampon
## (Touché, Raté, Réussi…). Dessous, la suite : dégâts, avantage, Chance.
##
## Le contenu vient de RollCardTexts : rien n'est calculé ici. L'animation
## suit la vitesse des combats (`Settings.pace()`), ne retient pas le combat
## (personne n'attend la carte) et se passe d'un clic.
##
## Le tampon se lit du côté du joueur : vert si le jet l'arrange, rouge
## sinon, or pour un critique en sa faveur.
##
## Les mots des règles (CA, DD, avantage, les parts du bonus, la suite) sont
## soulignés et s'expliquent au survol (LinkedLabel, GlossaryLayer).
class_name RollCard
extends PanelContainer

const MOOD_COLORS: Dictionary[RollCardContent.Mood, Color] = {
	RollCardContent.Mood.GOOD: Palette.HEAL,
	RollCardContent.Mood.BAD: Palette.DANGER,
	RollCardContent.Mood.CRITICAL: Palette.GOLD,
}
## Durées de l'animation, en secondes à la vitesse 1 (multipliées par
## `Settings.pace()`).
const ROLL_DURATION := 0.2
const LINE_DURATION := 0.06
const STAMP_DURATION := 0.08
## Faces affichées pendant que le dé roule.
const ROLL_FACES := 7
const DIE_SIZE := Vector2(46, 46)
const DISCARDED_TINT := Color(1, 1, 1, 0.35)
const STAMP_TILT := -0.12
const STAMP_MARGIN := 8.0

var content: RollCardContent
var _headline_label: Label
var _dice_row: HBoxContainer
var _die_labels: Array[Label] = []
var _bonus_box: VBoxContainer
var _against_box: VBoxContainer
var _against_label: LinkedLabel
var _against_number_label: Label
var _against_name_label: Label
var _total_row: HBoxContainer
var _total_label: Label
var _stamp: PanelContainer
var _stamp_label: Label
var _stamp_frame: StyleBoxFlat
var _detail_label: LinkedLabel
var _frame: StyleBoxFlat
var _tween: Tween


func _ready() -> void:
	_frame = StyleBoxFlat.new()
	_frame.bg_color = Color(0.1, 0.08, 0.07)
	_frame.set_corner_radius_all(4)
	_frame.border_width_left = 4
	_frame.set_content_margin_all(10.0)
	add_theme_stylebox_override(&"panel", _frame)
	# Un clic sur la carte passe l'animation.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_headline_label = _label(Palette.TEXT)
	_headline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_headline_label)
	box.add_child(_build_roll_row())
	box.add_child(_build_total_row())
	_detail_label = _linked_label(Palette.MUTED)
	box.add_child(_detail_label)
	# Aucun jet encore : la carte attend le premier.
	hide()
	_apply_text_size()
	Settings.large_text_changed.connect(func(_enabled: bool) -> void: _apply_text_size())


## Montre un jet : la carte se remplit, puis s'anime.
func show_roll(roll: RollCardContent) -> void:
	content = roll
	_headline_label.text = roll.headline
	_against_label.show_text(roll.against_label)
	_against_number_label.text = str(roll.against_number)
	_against_name_label.text = roll.against_name
	_against_name_label.visible = not roll.against_name.is_empty()
	_against_box.visible = roll.against_number > 0
	_fill_dice(roll)
	_fill_bonus(roll)
	_total_label.text = "= %d" % roll.total
	_total_label.visible = roll.has_d20()
	_stamp_label.text = roll.stamp
	_stamp.visible = not roll.stamp.is_empty()
	# Le tampon a la taille de son texte, pas celle du précédent.
	_stamp.reset_size()
	_total_row.visible = _total_label.visible or _stamp.visible
	_detail_label.show_text(roll.detail())
	_detail_label.visible = not roll.detail_lines.is_empty()
	var color := MOOD_COLORS[roll.mood]
	_frame.border_color = color
	_stamp_frame.border_color = color
	_stamp_label.add_theme_color_override(&"font_color", color)
	show()
	_animate()


## Passe l'animation : la carte montre aussitôt le jet entier.
func finish() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_show_faces(1.0)
	for line in _bonus_box.get_children():
		(line as Control).modulate = Color.WHITE
	_total_label.modulate = Color.WHITE
	_stamp.modulate = Color.WHITE
	_stamp.scale = Vector2.ONE


func is_animating() -> bool:
	return _tween != null and _tween.is_running()


# --- Lecture (tests, scénarios) ------------------------------------------------


func headline() -> String:
	return _headline_label.text


func detail() -> String:
	return _detail_label.get_parsed_text()


func stamp() -> String:
	return _stamp_label.text if _stamp.visible else ""


func bonus_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for line in _bonus_box.get_children():
		lines.append((line as LinkedLabel).get_parsed_text())
	return lines


# --- Construction --------------------------------------------------------------


func _build_roll_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dice_row = HBoxContainer.new()
	_dice_row.add_theme_constant_override(&"separation", 6)
	_dice_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_dice_row)
	_bonus_box = VBoxContainer.new()
	_bonus_box.add_theme_constant_override(&"separation", 0)
	_bonus_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_bonus_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bonus_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_bonus_box)
	_against_box = VBoxContainer.new()
	_against_box.add_theme_constant_override(&"separation", -4)
	_against_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_against_box)
	_against_label = _linked_label(Palette.MUTED)
	# Sans retour à la ligne : « CA » garde sa largeur dans la colonne étroite.
	_against_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_against_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_against_box.add_child(_against_label)
	_against_number_label = _label(Palette.TEXT)
	_against_name_label = _label(Palette.MUTED)
	_against_name_label.custom_minimum_size.x = 96
	_against_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for label: Label in [_against_number_label, _against_name_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_against_box.add_child(label)
	return row


func _build_total_row() -> HBoxContainer:
	_total_row = HBoxContainer.new()
	_total_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_total_label = _label(Palette.GOLD)
	_total_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_total_row.add_child(_total_label)
	_stamp = PanelContainer.new()
	_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_frame = StyleBoxFlat.new()
	_stamp_frame.draw_center = false
	_stamp_frame.set_border_width_all(3)
	_stamp_frame.set_corner_radius_all(3)
	_stamp_frame.content_margin_left = 10.0
	_stamp_frame.content_margin_right = 10.0
	_stamp.add_theme_stylebox_override(&"panel", _stamp_frame)
	_stamp.rotation = STAMP_TILT
	_stamp_label = _label(Palette.TEXT)
	_stamp.add_child(_stamp_label)
	# Note Godot : un conteneur remet droits et à l'échelle 1 les enfants qu'il
	# place. Le tampon vit donc dans un simple Control, qui réserve sa place
	# dans la ligne et le laisse pencher.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_stamp)
	# Le pivot d'un Control est en haut à gauche ; on le replace au centre
	# du tampon pour qu'il s'écrase sur place.
	_stamp.resized.connect(
		func() -> void:
			_stamp.pivot_offset = _stamp.size / 2.0
			# Un peu de marge : le tampon penché dépasse de sa boîte.
			holder.custom_minimum_size = _stamp.size + Vector2(STAMP_MARGIN, 0)
	)
	_total_row.add_child(holder)
	return _total_row


func _fill_dice(roll: RollCardContent) -> void:
	while _die_labels.size() < roll.dice.size():
		var die := PanelContainer.new()
		var face := StyleBoxFlat.new()
		face.bg_color = Palette.TEXT
		face.set_corner_radius_all(6)
		die.add_theme_stylebox_override(&"panel", face)
		die.custom_minimum_size = DIE_SIZE
		die.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		die.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := _label(Color(0.1, 0.08, 0.07))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		die.add_child(label)
		_dice_row.add_child(die)
		_die_labels.append(label)
		_apply_text_size()
	for i in _die_labels.size():
		(_die_labels[i].get_parent() as Control).visible = i < roll.dice.size()
	_dice_row.visible = roll.has_d20()


func _fill_bonus(roll: RollCardContent) -> void:
	for line in _bonus_box.get_children():
		_bonus_box.remove_child(line)
		line.queue_free()
	for text in roll.bonus_lines:
		var line := _linked_label(Palette.TEXT)
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.set_font_size(Settings.font_size(15, 18))
		_bonus_box.add_child(line)
		line.show_text(text)


# --- Animation -----------------------------------------------------------------


## Le dé roule (des faces tirées de son propre résultat, sans toucher aux
## dés du combat), puis le bonus, le total et le tampon tombent un à un.
func _animate() -> void:
	if _tween != null:
		_tween.kill()
	var hidden := Color(1, 1, 1, 0)
	for line in _bonus_box.get_children():
		(line as Control).modulate = hidden
	_total_label.modulate = hidden
	_stamp.modulate = hidden
	var pace := Settings.pace()
	# Note Godot : un Tween enchaîne des étapes dans le temps, comme une
	# animation CSS ; `tween_method` appelle une méthode avec une valeur qui
	# va de 0 à 1.
	_tween = create_tween()
	if content.has_d20():
		_tween.tween_method(_show_faces, 0.0, 1.0, ROLL_DURATION * pace)
	else:
		_show_faces(1.0)
	for line in _bonus_box.get_children():
		_tween.tween_property(line, "modulate", Color.WHITE, LINE_DURATION * pace)
	_tween.tween_property(_total_label, "modulate", Color.WHITE, LINE_DURATION * pace)
	_tween.tween_callback(func() -> void: _stamp.scale = Vector2(1.6, 1.6))
	_tween.tween_property(_stamp, "modulate", Color.WHITE, STAMP_DURATION * pace)
	_tween.parallel().tween_property(_stamp, "scale", Vector2.ONE, STAMP_DURATION * pace)


## Avant la fin (`progress` < 1), des faces qui changent ; à 1, les vrais
## dés, celui qu'on écarte grisé.
func _show_faces(progress: float) -> void:
	if content == null:
		return
	var step := floori(progress * ROLL_FACES)
	for i in content.dice.size():
		var label := _die_labels[i]
		var die := label.get_parent() as Control
		if progress >= 1.0:
			label.text = str(content.dice[i])
			die.modulate = Color.WHITE if i == content.kept else DISCARDED_TINT
		else:
			label.text = str((content.dice[i] + 7 * (step + 1) + 3 * i) % 20 + 1)
			die.modulate = Color.WHITE


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and is_animating():
		finish()
		accept_event()


func _label(color: Color) -> Label:
	var label := Label.new()
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Un texte aux mots liés au glossaire (LinkedLabel), dans cette couleur.
func _linked_label(color: Color) -> LinkedLabel:
	var label := LinkedLabel.new()
	label.add_theme_color_override(&"default_color", color)
	return label


func _apply_text_size() -> void:
	_headline_label.add_theme_font_size_override(&"font_size", Settings.font_size(16, 20))
	_detail_label.set_font_size(Settings.font_size(14, 17))
	_against_label.set_font_size(Settings.font_size(13, 16))
	_against_number_label.add_theme_font_size_override(&"font_size", Settings.font_size(34, 40))
	_against_name_label.add_theme_font_size_override(&"font_size", Settings.font_size(12, 15))
	_total_label.add_theme_font_size_override(&"font_size", Settings.font_size(26, 30))
	_stamp_label.add_theme_font_size_override(&"font_size", Settings.font_size(18, 22))
	for label in _die_labels:
		label.add_theme_font_size_override(&"font_size", Settings.font_size(24, 28))
	for line in _bonus_box.get_children():
		(line as LinkedLabel).set_font_size(Settings.font_size(15, 18))
