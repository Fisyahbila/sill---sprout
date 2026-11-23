extends Control

## Komponen visual 1 kotak tile 2048 yang mendukung animasi tween (spawn, move, merge, harvest).

@onready var bg_rect: ColorRect = $BgRect
@onready var border_rect: ReferenceRect = $BorderRect
@onready var level_label: Label = $VBox/LevelLabel
@onready var name_label: Label = $VBox/NameLabel
@onready var badge_label: Label = $BadgeLabel

var tile_mode: String = "nursery" # "nursery" | "water" | "sun"
var tile_level: int = 2

func setup_tile(mode: String, level: int) -> void:
	tile_mode = mode
	tile_level = level
	_refresh_visual()

func _refresh_visual() -> void:
	if not is_node_ready():
		return
	
	var data: Dictionary = {}
	var badge_text: String = ""
	var text_color: Color = Color(0.18, 0.16, 0.14, 1.0)
	
	if tile_mode == "nursery":
		data = GameDatabase.NURSERY_TILES.get(tile_level, {})
		badge_text = "BIBIT"
	elif tile_mode == "water":
		data = GameDatabase.WEATHER_WATER_TILES.get(tile_level, {})
		badge_text = "AIR"
		text_color = Color(0.10, 0.20, 0.32, 1.0)
	elif tile_mode == "sun":
		data = GameDatabase.WEATHER_SUN_TILES.get(tile_level, {})
		badge_text = "SURYA"
		text_color = Color(0.32, 0.18, 0.08, 1.0)
	
	var tile_color: Color = data.get("color", Color(0.85, 0.82, 0.75))
	var tile_name: String = str(data.get("name", "Tile"))
	
	bg_rect.color = tile_color
	level_label.text = str(tile_level)
	level_label.add_theme_color_override("font_color", text_color)
	name_label.text = tile_name
	name_label.add_theme_color_override("font_color", text_color)
	badge_label.text = badge_text
	badge_label.add_theme_color_override("font_color", text_color * Color(1, 1, 1, 0.75))

func play_spawn_anim() -> void:
	pivot_offset = size * 0.5
	scale = Vector2(0.2, 0.2)
	modulate.a = 0.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.12)

func play_merge_pulse() -> void:
	pivot_offset = size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.16, 1.16), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func play_harvest_and_free() -> void:
	pivot_offset = size * 0.5
	z_index = 10
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.25, 1.25), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "position:y", position.y - 24.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.16)
	tw.tween_callback(queue_free)

func play_clear_and_free() -> void:
	pivot_offset = size * 0.5
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(0.1, 0.1), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(queue_free)
