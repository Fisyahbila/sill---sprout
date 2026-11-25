extends Button

## Objek Kelopak Jatuh (FallingPetal) yang menggunakan sprite icon_petal.png
## dan gugur berkala di sekitar pot tanaman mekar. Diklik untuk menambah GameState.petals += 1.

signal collected()

@onready var icon_rect: TextureRect = $IconRect
@onready var fallback_body: ColorRect = $FallbackBody

var _collected_flag: bool = false
var _sway_tween: Tween = null

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	pressed.connect(_on_pressed)
	
	var tex: Texture2D = GameDatabase.get_ui_texture("petal")
	if tex != null:
		icon_rect.texture = tex
		icon_rect.visible = true
		fallback_body.visible = false
	else:
		icon_rect.visible = false
		fallback_body.visible = true
	
	_play_fall_animation()

func _play_fall_animation() -> void:
	pivot_offset = size * 0.5
	var start_y: float = position.y - 32.0
	var target_y: float = position.y
	position.y = start_y
	modulate.a = 0.0
	
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", target_y, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.35)
	tw.chain().tween_callback(_start_idle_sway)

func _start_idle_sway() -> void:
	if _collected_flag:
		return
	var base_x: float = position.x
	_sway_tween = create_tween().set_loops()
	_sway_tween.tween_property(self, "position:x", base_x + 5.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sway_tween.tween_property(self, "position:x", base_x - 5.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_pressed() -> void:
	if _collected_flag:
		return
	_collected_flag = true
	disabled = true
	
	if _sway_tween != null and _sway_tween.is_valid():
		_sway_tween.kill()
	
	GameState.petals += 1
	AudioManager.play_sfx("petal_chime")
	GameState.inventory_updated.emit()
	SaveManager.save_game()
	collected.emit()
	
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.35, 1.35), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", position.y - 22.0, 0.20)
	tw.tween_property(self, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(queue_free)
