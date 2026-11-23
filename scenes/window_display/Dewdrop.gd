extends Button

## Objek Embun Pagi (Dewdrop) yang bisa diklik di Ambang Jendela (Window 2)
## untuk menambah GameState.dewdrops += 1.

signal collected()

var _collected_flag: bool = false
var _idle_tween: Tween = null

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	pressed.connect(_on_pressed)
	_play_spawn_and_idle()

func _play_spawn_and_idle() -> void:
	pivot_offset = size * 0.5
	scale = Vector2(0.2, 0.2)
	modulate.a = 0.0
	var spawn_tw: Tween = create_tween().set_parallel(true)
	spawn_tw.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spawn_tw.tween_property(self, "modulate:a", 1.0, 0.18)
	spawn_tw.chain().tween_callback(_start_idle_pulse)

func _start_idle_pulse() -> void:
	if _collected_flag:
		return
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(self, "scale", Vector2(1.08, 1.08), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(self, "scale", Vector2(0.95, 0.95), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_pressed() -> void:
	if _collected_flag:
		return
	_collected_flag = true
	disabled = true
	
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	
	GameState.dewdrops += 1
	AudioManager.play_sfx("dewdrop")
	GameState.inventory_updated.emit()
	SaveManager.save_game()
	collected.emit()
	
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.35, 1.35), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", position.y - 20.0, 0.20)
	tw.tween_property(self, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(queue_free)

func expire_dewdrop() -> void:
	if _collected_flag:
		return
	_collected_flag = true
	disabled = true
	
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(0.15, 0.15), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(queue_free)
