extends Area2D

@export var dialogue_box: Panel     # DialogueLayer/DialogueBox
@export var end_screen: CanvasLayer # the EndScreen node

@onready var prompt: CanvasItem = $InteractPrompt


const LETTERS: Array[String] = [
	"Hidden letters, bundled in black ribbon. Each one is sealed with a crescent moon, the same mark that hangs above the old man's door.",
	"From the old man, to Varek:\n\"Your armies cannot break the royal wards. My magic can. Strike at dawn, and the castle is yours.\"",
	"From Varek, to the old man:\n\"Then do it, and I will finally rule the whole realm. What is your price?\"",
	"From the old man, to Varek:\n\"The princess. The ritual of the full moon demands the fairest maiden of the realm, and the legend is true: it is {name}. You take the crown. I take the girl.\"",
	"From Varek, to the old man:\n\"One of her knights still breathes. You healed him? Why?\"\nFrom the old man:\n\"A tool, my lord. Nothing more.\"",
	"From the old man, to Varek:\n\"I took his powers so he cannot hurt us. He earns them back one by one, bringing me the trophy of a great beast each time. The ritual needs them. He thinks he is buying back his strength.\"",
	"From the old man, to Varek:\n\"I will send him to your castle, telling him you hold the princess. You, far stronger than he, will end him. No witness will remain.\"\nFrom Varek: \"Send him. No one has ever beaten me.\"",
	"He lied. About everything.\nThe old man has {name}. And the moon is almost full."
]

var player_inside: bool = false
var reading: bool = false


func _ready() -> void:
	prompt.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = true
		prompt.visible = not reading


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false
		prompt.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if player_inside and not reading and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_read_letters()


func _read_letters() -> void:
	reading = true
	prompt.visible = false
	var pages: Array[String] = []
	for page in LETTERS:
		pages.append(page.replace("{name}", GameData.PRINCESS_NAME))
	dialogue_box.start(pages)
	await dialogue_box.finished
	GameData.complete_objective(7)   # "Find the princess" -> "Confront the old man"
	GameData.game_completed = true   # the main menu will change (the princess in the window)
	GameData.save_game()
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.set_physics_process(false)
	end_screen.play()
