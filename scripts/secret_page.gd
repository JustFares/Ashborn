extends Area2D

@export var page_index: int = 0          # position of the text in GameData.SECRET_PAGES (starts at 0)
@export var pickup_sound: AudioStream
@onready var visual: AnimatedSprite2D = $Visual



func _ready() -> void:
	# Already collected: the page is gone for good
	if GameData.collected_secrets.has(page_index):
		queue_free()
		return


	body_entered.connect(_on_body_entered)



func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	set_deferred("monitoring", false)
	GameData.collect_secret(page_index)
	_play_sound()
	_show_notice()
	queue_free()


func _play_sound() -> void:
	if pickup_sound == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = pickup_sound
	get_tree().current_scene.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


# Small message at the top of the screen: "Secret page found (3 / 8)"
func _show_notice() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	get_tree().current_scene.add_child(layer)
	var label := Label.new()
	label.text = "Secret page found  (%d / %d)" % [GameData.collected_secrets.size(), GameData.SECRET_PAGES.size()]
	label.text = "Secret found  (%d / %d)" % [GameData.collected_secrets.size(), GameData.SECRET_PAGES.size()]
	if GameData.all_secrets_found():
		label.text = "All secrets found!  Hard Mode unlocked"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.modulate.a = 0.0
	layer.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 24.0
	var tween := layer.create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.3)
	tween.tween_interval(2.2)
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(layer.queue_free)
