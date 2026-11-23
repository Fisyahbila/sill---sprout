extends Panel

## Komponen kartu item di baki bawah Window 2 yang dapat di-drag (_get_drag_data) ke PotSlot.tscn.

var drag_type: String = "" # "pot" | "seedling" | "water" | "sun"
var pot_id: String = ""
var item_title: String = ""
var item_color: Color = Color(0.8, 0.75, 0.65)
var item_count: int = 0

var _swatch_rect: ColorRect
var _title_label: Label
var _count_label: Label

func _ready() -> void:
	custom_minimum_size = Vector2(124, 92)
	focus_mode = Control.FOCUS_NONE
	
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(vbox)
	
	_swatch_rect = ColorRect.new()
	_swatch_rect.custom_minimum_size = Vector2(0, 22)
	_swatch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_swatch_rect)
	
	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 11)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_title_label)
	
	_count_label = Label.new()
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.add_theme_font_size_override("font_size", 13)
	_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_count_label)
	
	_refresh_visual()

func configure_token(p_drag_type: String, p_title: String, p_color: Color, p_pot_id: String = "") -> void:
	drag_type = p_drag_type
	item_title = p_title
	item_color = p_color
	pot_id = p_pot_id
	_refresh_visual()

func set_count(new_count: int) -> void:
	item_count = maxi(0, new_count)
	_refresh_visual()

func _refresh_visual() -> void:
	if not is_node_ready():
		return
	_swatch_rect.color = item_color
	_title_label.text = item_title
	_count_label.text = "Stok: %d" % item_count
	if item_count > 0:
		modulate = Color(1, 1, 1, 1)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		modulate = Color(0.65, 0.65, 0.65, 0.65)
		mouse_default_cursor_shape = Control.CURSOR_ARROW

func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_count <= 0:
		return null
	
	var preview: Panel = Panel.new()
	preview.custom_minimum_size = Vector2(110, 56)
	
	var preview_bg: ColorRect = ColorRect.new()
	preview_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_bg.color = item_color
	preview.add_child(preview_bg)
	
	var preview_lbl: Label = Label.new()
	preview_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_lbl.add_theme_font_size_override("font_size", 11)
	preview_lbl.add_theme_color_override("font_color", Color(0.12, 0.12, 0.12))
	preview_lbl.text = item_title
	preview.add_child(preview_lbl)
	
	set_drag_preview(preview)
	
	return {
		"drag_type": drag_type,
		"pot_id": pot_id,
		"title": item_title
	}
