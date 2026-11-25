extends Control

## Komponen visual 1 kotak tile 2048 yang menampilkan sprite res://assets/art/tiles/
## dan mendukung animasi tween halus (spawn, move, merge, harvest, clear).

@onready var bg_rect: ColorRect = $BgRect
@onready var sprite_rect: TextureRect = $SpriteRect
@onready var border_rect: ReferenceRect = $BorderRect
@onready var level_label: Label = $LevelBadge/LevelLabel
@onready var name_label: Label = $NameLabel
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
	var text_color: Color = Color("#4A3728")
	
	if tile_mode == "nursery":
		data = GameDatabase.NURSERY_TILES.get(tile_level, {})
		badge_text = "BIBIT"
	elif tile_mode == "water":
		data = GameDatabase.WEATHER_WATER_TILES.get(tile_level, {})
		badge_text = "AIR"
		text_color = Color("#1B3854")
	elif tile_mode == "sun":
		data = GameDatabase.WEATHER_SUN_TILES.get(tile_level, {})
		badge_text = "SURYA"
		text_color = Color("#4A3728")
	
	var tile_color: Color = data.get("color", Color(0.85, 0.82, 0.75))
	var tile_name: String = str(data.get("name", "Tile"))
	var tex: Texture2D = GameDatabase.get_tile_texture(tile_mode, tile_level)
	
	bg_rect.color = tile_color.lightened(0.28) if tex != null else tile_color
	border_rect.border_color = Color("#8C6D53")
	
	if tex != null:
		sprite_rect.texture = tex
		sprite_rect.visible = true
	else:
		sprite_rect.visible = false
	
	level_label.text = ""
	name_label.text = ""
	name_label.visible = false
	badge_label.text = ""
	badge_label.visible = false

func play_spawn_anim() -> void:
	pivot_offset = size * 0.5
	scale = Vector2(0.15, 0.15)
	modulate.a = 0.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.13)

func play_merge_pulse() -> void:
	pivot_offset = size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.18, 1.18), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func play_harvest_and_free() -> void:
	pivot_offset = size * 0.5
	z_index = 10
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.28, 1.28), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "position:y", position.y - 26.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)

func play_clear_and_free() -> void:
	pivot_offset = size * 0.5
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(0.1, 0.1), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(queue_free)
