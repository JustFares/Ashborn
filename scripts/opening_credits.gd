
extends Control

@onready var credit_text: Label = $CreditText

const MAIN_MENU := "res://scenes/main_menu.tscn"
var skipped := false

const CREDITS: Array[String] = [
	"""A game by 
	    
		FARES""",
]

func _ready() -> void:
	credit_text.modulate.a = 0.0
	_show_credits()

func _show_credits() -> void:
	for line in CREDITS:
		credit_text.text = line

		var fade_in := create_tween()
		fade_in.tween_property(credit_text, "modulate:a", 1.0, 1.0)
		await fade_in.finished
		if skipped:
			return

		await get_tree().create_timer(1.5).timeout
		if skipped:
			return
		var fade_out := create_tween()
		fade_out.tween_property(credit_text, "modulate:a", 0.0, 1.0)
		await fade_out.finished
		if skipped:
			return

		await get_tree().create_timer(0.3).timeout
		if skipped:
			return
	get_tree().change_scene_to_file(MAIN_MENU)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not skipped:
		skipped = true
		get_tree().change_scene_to_file(MAIN_MENU)
