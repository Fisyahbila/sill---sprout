extends Panel

## Kartu item Drag-and-Drop untuk Window 2:
## - Gaya "rak" (pot & bibit di rak bawah ambang jendela).
## - Gaya "melayang" (elemen perawatan Awan Hujan & Matahari Penuh di sisi jendela dengan ui_card_weather.png).
## Mendukung drag ke PotSlot (_get_drag_data) dan klik cepat (sinyal quick_used).

signal quick_used(drag_type: String)

const COZY := preload("res://scripts/CozyTheme.gd")
const CLICK_MAX_DISTANCE: float = 8.0

var drag_type: String = "" # "pot" | "seedling" | "water" | "sun"
var pot_id: String = ""
var item_title: String = ""
var item_subtitle: String = ""
var item_color: Color = Color(0.8, 0.75, 0.65)
var item_texture: Texture2D = null
var item_count: int = 0
var token_size: Vector2 = Vector2(92, 84)
var floating_style: bool = false
var quick_use_enabled: bool = false

var _content: Control
var _card_bg_tex: TextureRect
var _swatch_rect: ColorRect
var _icon_rect: TextureRect
var _title_label: Label
var _subtitle_label: Label
var _badge_panel: Panel
var _badge_label: Label
var _badge_box: StyleBoxFlat
var _press_pos: Vector2 = Vector2.ZERO
var _drag_started: bool = false
var _bob_tween: Tween = null

func _ready() -> void:
	custom_minimum_size = token_size
	size = token_size
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size = token_size
	add_child(_content)
	
	if floating_style:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var card_tex: Texture2D = GameDatabase.get_ui_texture("card_weather")
		if card_tex != null:
			_card_bg_tex = TextureRect.new()
			_card_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_card_bg_tex.texture = card_tex
			_card_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_card_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_card_bg_tex.size = token_size
			_content.add_child(_card_bg_tex)
		else:
			var bubble: Panel = Panel.new()
			bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bubble.size = token_size
			bubble.add_theme_stylebox_override("panel", COZY.make_box(COZY.PANEL_BG, COZY.BORDER, 2, 22, 4.0))
			_content.add_child(bubble)
	else:
		add_theme_stylebox_override("panel", COZY.make_box(COZY.PANEL_BG, COZY.BORDER, 2, 10, 4.0))
	
	var swatch_size: Vector2 = Vector2(54, 46) if floating_style else Vector2(46, 40)
	var swatch_y: float = 14.0 if floating_style else 6.0
	
	_swatch_rect = ColorRect.new()
	_swatch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_swatch_rect.size = swatch_size
	_swatch_rect.position = Vector2((token_size.x - swatch_size.x) * 0.5, swatch_y)
	_content.add_child(_swatch_rect)
	
	_icon_rect = TextureRect.new()
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.size = swatch_size
	_icon_rect.position = _swatch_rect.position
	_content.add_child(_icon_rect)
	
	var pad_h: float = 16.0 if floating_style else 4.0
	var title_y: float = (swatch_y + swatch_size.y + 1.0) if floating_style else (swatch_y + swatch_size.y + 2.0)
	_title_label = _make_label(10 if floating_style else 10, COZY.TEXT)
	_title_label.position = Vector2(pad_h, title_y)
	_title_label.size = Vector2(token_size.x - pad_h * 2.0, 15.0)
	_content.add_child(_title_label)
	
	_subtitle_label = _make_label(9, COZY.TEXT_MUTED)
	_subtitle_label.position = Vector2(pad_h, title_y + 13.0)
	_subtitle_label.size = Vector2(token_size.x - pad_h * 2.0, 14.0)
	_subtitle_label.visible = floating_style
	_content.add_child(_subtitle_label)
	
	# Badge jumlah stok di pojok kanan atas
	_badge_box = COZY.make_box(COZY.BORDER, COZY.BORDER, 0, 11, 2.0)
	_badge_panel = Panel.new()
	_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_panel.size = Vector2(32, 22)
	_badge_panel.position = Vector2(token_size.x - 26.0, -7.0)
	_badge_panel.add_theme_stylebox_override("panel", _badge_box)
	_content.add_child(_badge_panel)
	
	_badge_label = _make_label(12, COZY.PANEL_BG)
	_badge_label.size = _badge_panel.size
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_panel.add_child(_badge_label)
	
	_refresh_visual()
	if floating_style:
		_start_bob()

func _make_label(font_size: int, color: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _start_bob() -> void:
	_bob_tween = create_tween().set_loops()
	_bob_tween.tween_property(_content, "position:y", -5.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bob_tween.tween_property(_content, "position:y", 3.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func configure_token(p_drag_type: String, p_title: String, p_color: Color, p_pot_id: String = "", p_subtitle: String = "", p_texture: Texture2D = null) -> void:
	drag_type = p_drag_type
	item_title = p_title
	item_color = p_color
	pot_id = p_pot_id
	item_subtitle = p_subtitle
	item_texture = p_texture
	_refresh_visual()

func set_count(new_count: int) -> void:
	item_count = maxi(0, new_count)
	_refresh_visual()

func _refresh_visual() -> void:
	if not is_node_ready():
		return
	if item_texture != null:
		_icon_rect.texture = item_texture
		_icon_rect.visible = true
		_swatch_rect.visible = false
	else:
		_icon_rect.visible = false
		_swatch_rect.visible = true
		_swatch_rect.color = item_color
	
	_title_label.text = item_title
	_subtitle_label.text = item_subtitle
	_badge_label.text = str(item_count)
	
	if item_count > 0:
		modulate = Color(1, 1, 1, 1)
		_badge_box.bg_color = COZY.BORDER
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		modulate = Color(1, 1, 1, 0.55)
		_badge_box.bg_color = COZY.TEXT_DISABLED
		mouse_default_cursor_shape = Control.CURSOR_ARROW

func _gui_input(event: InputEvent) -> void:
	if not quick_use_enabled:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_press_pos = mb.position
			_drag_started = false
		elif not _drag_started and _press_pos.distance_to(mb.position) <= CLICK_MAX_DISTANCE:
			if item_count > 0:
				quick_used.emit(drag_type)
			accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_drag_started = true

func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_count <= 0:
		return null
	
	AudioManager.play_sfx("ui_click")
	var preview: Control = Control.new()
	preview.size = Vector2(76, 76)
	
	if item_texture != null:
		var tex_prev: TextureRect = TextureRect.new()
		tex_prev.texture = item_texture
		tex_prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_prev.size = Vector2(72, 72)
		tex_prev.position = Vector2(-36, -36)
		preview.add_child(tex_prev)
	else:
		var box_prev: Panel = Panel.new()
		box_prev.size = Vector2(96, 44)
		box_prev.position = Vector2(-48, -22)
		box_prev.add_theme_stylebox_override("panel", COZY.make_box(item_color, COZY.BORDER, 2, 10, 4.0))
		preview.add_child(box_prev)
	
	set_drag_preview(preview)
	
	return {
		"drag_type": drag_type,
		"pot_id": pot_id,
		"title": item_title
	}
