extends Panel

## Kartu item Drag-and-Drop untuk Window 2:
## - Gaya "rak" (pot & bibit di dalam rak bawah ui_panel_shelf_bottom.png).
## - Gaya "melayang" (elemen perawatan Awan Hujan & Matahari Penuh 136x156 px dengan ui_card_weather.png).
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
var token_size: Vector2 = Vector2(124, 68)
var floating_style: bool = false
var quick_use_enabled: bool = false

var _content: Control
var _card_bg_tex: TextureRect
var _swatch_rect: ColorRect
var _icon_rect: TextureRect
var _title_label: Label
var _subtitle_label: Label
var _action_hint_label: Label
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
			_card_bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
			_card_bg_tex.size = token_size
			_content.add_child(_card_bg_tex)
		else:
			var bubble: Panel = Panel.new()
			bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bubble.size = token_size
			bubble.add_theme_stylebox_override("panel", COZY.make_box(COZY.PANEL_BG, COZY.BORDER, 2, 22, 4.0))
			_content.add_child(bubble)
		
		# Border dalam ui_card_weather.png (136x156) berakhir di X=12..123 dan Y=11..144.
		# Kita gunakan padding horizontal 18px dan menempatkan seluruh elemen di Y=18..134.
		var pad_h: float = 18.0
		var inner_w: float = token_size.x - (pad_h * 2.0)
		var swatch_size: Vector2 = Vector2(56, 50)
		var swatch_pos: Vector2 = Vector2((token_size.x - swatch_size.x) * 0.5, 22.0)
		
		_swatch_rect = ColorRect.new()
		_swatch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_swatch_rect.size = swatch_size
		_swatch_rect.position = swatch_pos
		_content.add_child(_swatch_rect)
		
		_icon_rect = TextureRect.new()
		_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon_rect.size = swatch_size
		_icon_rect.position = swatch_pos
		_content.add_child(_icon_rect)
		
		_title_label = _make_label(11, COZY.TEXT, false)
		_title_label.position = Vector2(pad_h, 76.0)
		_title_label.size = Vector2(inner_w, 16.0)
		_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_content.add_child(_title_label)
		
		_subtitle_label = _make_label(11, Color("#3A5A38"), false)
		_subtitle_label.position = Vector2(pad_h, 94.0)
		_subtitle_label.size = Vector2(inner_w, 16.0)
		_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_content.add_child(_subtitle_label)
		
		_action_hint_label = _make_label(10, COZY.TEXT_MUTED, false)
		_action_hint_label.position = Vector2(pad_h, 113.0)
		_action_hint_label.size = Vector2(inner_w, 15.0)
		_action_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_action_hint_label.text = "Drag / Click"
		_content.add_child(_action_hint_label)
		
		# Badge stok berada rapi di pojok kanan atas area dalam kartu (tidak menabrak garis border)
		_badge_box = COZY.make_box(Color("#5A4230"), Color("#FAF3E6"), 1, 10, 2.0)
		_badge_panel = Panel.new()
		_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_badge_panel.size = Vector2(28, 20)
		_badge_panel.position = Vector2(token_size.x - 42.0, 14.0)
		_badge_panel.add_theme_stylebox_override("panel", _badge_box)
		_content.add_child(_badge_panel)
		
		_badge_label = _make_label(11, COZY.PANEL_BG, false)
		_badge_label.size = _badge_panel.size
		_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_badge_panel.add_child(_badge_label)
	else:
		# Kartu item di dalam kompartemen rak bawah: hanya menampilkan ikon visual di tengah + badge stok di pojok kanan atas
		add_theme_stylebox_override("panel", COZY.make_box(Color(COZY.PANEL_BG, 0.94), COZY.BORDER, 1, 8, 3.0))
		
		var icon_w: float = minf(50.0, token_size.x - 10.0)
		var swatch_size: Vector2 = Vector2(icon_w, 50.0)
		var swatch_pos: Vector2 = Vector2((token_size.x - swatch_size.x) * 0.5, (token_size.y - swatch_size.y) * 0.5)
		
		_swatch_rect = ColorRect.new()
		_swatch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_swatch_rect.size = swatch_size
		_swatch_rect.position = swatch_pos
		_content.add_child(_swatch_rect)
		
		_icon_rect = TextureRect.new()
		_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon_rect.size = swatch_size
		_icon_rect.position = swatch_pos
		_content.add_child(_icon_rect)
		
		_title_label = _make_label(10, COZY.TEXT, true)
		_title_label.visible = false
		_content.add_child(_title_label)
		
		_subtitle_label = _make_label(9, COZY.TEXT_MUTED, false)
		_subtitle_label.visible = false
		_content.add_child(_subtitle_label)
		
		# Badge jumlah stok di pojok kanan atas di dalam kartu rak
		_badge_box = COZY.make_box(Color("#5A4230"), Color("#FAF3E6"), 1, 9, 1.0)
		_badge_panel = Panel.new()
		_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_badge_panel.size = Vector2(24, 18)
		_badge_panel.position = Vector2(token_size.x - 27.0, 3.0)
		_badge_panel.add_theme_stylebox_override("panel", _badge_box)
		_content.add_child(_badge_panel)
		
		_badge_label = _make_label(10, COZY.PANEL_BG, false)
		_badge_label.size = _badge_panel.size
		_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_badge_panel.add_child(_badge_label)
	
	_refresh_visual()
	if floating_style:
		_start_bob()

func _make_label(font_size: int, color: Color, enable_wrap: bool) -> Label:
	var lbl: Label = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if enable_wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.clip_text = false
	else:
		lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		lbl.clip_text = false
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _start_bob() -> void:
	_bob_tween = create_tween().set_loops()
	_bob_tween.tween_property(_content, "position:y", -4.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bob_tween.tween_property(_content, "position:y", 3.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func configure_token(p_drag_type: String, p_title: String, p_color: Color, p_pot_id: String = "", p_subtitle: String = "", p_texture: Texture2D = null) -> void:
	drag_type = p_drag_type
	item_title = p_title
	item_color = p_color
	pot_id = p_pot_id
	item_subtitle = p_subtitle
	item_texture = p_texture
	_refresh_visual()

func set_card_width(new_width: float) -> void:
	if absf(token_size.x - new_width) < 0.5:
		return
	token_size.x = new_width
	custom_minimum_size = token_size
	size = token_size
	if not is_node_ready():
		return
	_content.size = token_size
	var icon_w: float = minf(50.0, token_size.x - 10.0)
	_swatch_rect.size.x = icon_w
	_swatch_rect.position.x = (token_size.x - icon_w) * 0.5
	_icon_rect.size.x = icon_w
	_icon_rect.position.x = _swatch_rect.position.x
	_badge_panel.position.x = token_size.x - 27.0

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
	
	if not floating_style and not item_title.is_empty():
		if drag_type == "pot":
			tooltip_text = "%s (Stock: %d)\nDrag to an empty slot on the windowsill" % [item_title, item_count]
		elif drag_type == "seedling":
			tooltip_text = "%s (Stock: %d)\nDrag to an empty pot on the windowsill" % [item_title, item_count]
	
	if item_count > 0:
		_icon_rect.modulate = Color(1, 1, 1, 1)
		_swatch_rect.modulate = Color(1, 1, 1, 1)
		_title_label.add_theme_color_override("font_color", COZY.TEXT)
		_badge_box.bg_color = Color("#5A4230")
		_badge_label.add_theme_color_override("font_color", Color("#FAF3E6"))
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		_icon_rect.modulate = Color(1, 1, 1, 0.50)
		_swatch_rect.modulate = Color(1, 1, 1, 0.50)
		_title_label.add_theme_color_override("font_color", Color(COZY.TEXT, 0.78))
		_badge_box.bg_color = Color("#8C6D53")
		_badge_label.add_theme_color_override("font_color", Color("#FAF3E6"))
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
