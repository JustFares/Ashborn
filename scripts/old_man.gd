extends AnimatedSprite2D

# Replace these with the exact names from your SpriteFrames panel
const BACK_ANIMATION := "back_idle"
const FRONT_ANIMATION := "front_idle"

const INTRO_LINES: Array[String] = [
	"Ah, you're awake. You gave me quite a scare, young knight.",
	"I found you after the attack on the castle. You were barely alive. One more hour and you would have been gone.",
	"Wounds like yours cost dearly. I had to burn your own strength to close them: your double jump, your dash. Both are gone.",
	"Your armor is in tatters. Your sword? I sold it. Herbs and bandages are not free.",
	"I saw Varek's black banners over your castle. If the princess still lives, she is in his keep.",
	"But you won't get far like this. Buy a sword. Buy armor. Earn gold.",
	"I know an old magic. The great beasts of this land carry power in their trophies. Bring me one, and I will give back one of your powers.",
	"Start with the guardian of the trials, in the cave beyond the hills."
]

const REMINDER_LINES: Array[String] = [
	"You have no trophy yet.",
	"Defeat the guardian of the trials, then bring me what it leaves behind."
]

const TROPHY_LINES: Array[String] = [
	"You're back. And you carry the dragon's trophy. Impressive.",
	"Give it here. Good. Now hold still, this will only take a moment.",
	"There. Already done. The trophy's magic works fast.",
	"One of your powers is yours again. Jump twice, young knight: the air will hold you.",
	"Varek's castle lies ahead. End this, knight. Bring her home."
]

const AFTER_LINES: Array[String] = [
	"The wings suit you.",
	"Go. The enemy castle will not wait forever."
]

@onready var zone: Area2D = $InteractionZone
@onready var prompt: Label = $InteractPrompt
@onready var dialogue_box: Panel = $"../DialogueLayer/DialogueBox"

var player_inside: bool = false


func _ready() -> void:
	zone.body_entered.connect(_on_body_entered)
	zone.body_exited.connect(_on_body_exited)
	dialogue_box.finished.connect(update_prompt)
	play(BACK_ANIMATION)
	update_prompt()
	# Does nothing once the objective is already past 0
	dialogue_box.finished.connect(func(): GameData.complete_objective(0))


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = true
		play(FRONT_ANIMATION)
		update_prompt()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false
		play(BACK_ANIMATION)
		update_prompt()


func update_prompt() -> void:
	prompt.visible = player_inside and not dialogue_box.active


func _get_lines() -> Array[String]:
	if GameData.objective_index == 0:
		return INTRO_LINES
	if GameData.has_double_jump:
		return AFTER_LINES
	if GameData.dragon_trophy_collected:
		return TROPHY_LINES
	return REMINDER_LINES


func _unhandled_input(event: InputEvent) -> void:
	if player_inside and not dialogue_box.active and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		var gives_power: bool = GameData.objective_index > 0 \
				and GameData.dragon_trophy_collected \
				and not GameData.has_double_jump
		dialogue_box.start(_get_lines())
		update_prompt()
		if gives_power:
			await dialogue_box.finished
			_grant_double_jump()


func _grant_double_jump() -> void:
	GameData.has_double_jump = true
	GameData.complete_objective(4)   # "Bring the trophy to the old man"
	# Bright flash on the player: the power "comes back" without the trophy doing anything
	var player := get_tree().get_first_node_in_group("player")
	if player:
		var sprite: AnimatedSprite2D = player.animated_sprite
		sprite.modulate = Color(4.0, 4.0, 4.0)
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.8)
