extends Node2D

var player_near = false
var potion_bought = false
var armor_bought = false
var weapon_bought = false
@onready var shop_ui: Control = $CanvasLayer/Control
@onready var potion_item: Control = $CanvasLayer/Control/PotionItem
@onready var armor_item: Control = $CanvasLayer/Control/ArmorItem
@onready var weapon_item: Control = $CanvasLayer/Control/WeaponItem
@onready var coins_label: Label = $CanvasLayer/Control/BalancePanel/CoinsLabel
@onready var exit_button: TextureButton = $CanvasLayer/Control/ExitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the shop must still react while the game is paused
	_setup_focus_visuals(shop_ui)


func _process(_delta):
	if player_near and not shop_ui.visible and Input.is_action_just_pressed("interact"):
		update_shop_items()
		update_coins_label()
		shop_ui.visible = true
		get_tree().paused = true
		_focus_first_button()


# B button closes the shop (joypad only: Escape stays reserved for the pause menu)
func _unhandled_input(event: InputEvent) -> void:
	if shop_ui.visible and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		_close_shop()
		get_viewport().set_input_as_handled()


func _close_shop() -> void:
	shop_ui.visible = false
	get_tree().paused = false


func update_coins_label():
	coins_label.text = "Balance :\n" + str(GameData.coins) + " 🪙"


func _on_interaction_zone_body_entered(body: CharacterBody2D) -> void:
	if body.name == "Player":
		player_near = true

func _on_interaction_zone_body_exited(body: CharacterBody2D) -> void:
	if body.name == "Player":
		player_near = false


func _on_exit_button_pressed() -> void:
	_close_shop()


func _on_potion_pressed() -> void:
	if not potion_item.visible:
		return
	var player = get_tree().get_first_node_in_group("player")
	if player and player.health < player.max_health and GameData.coins >= potion_item.price:
		player.heal(1)
		GameData.coins -= potion_item.price
		update_coins_label()
		potion_item.visible = false
		_focus_first_button()


func _on_weapon_pressed() -> void:
	if not weapon_item.visible:
		return

	if GameData.coins >= weapon_item.price:
		GameData.coins -= weapon_item.price
		GameData.has_sword = true
		var player = get_tree().get_first_node_in_group("player")
		if player:
			player.has_sword = true
			player.get_node("SwordPivot/Sword").visible = true
		update_coins_label()
		weapon_item.visible = false
		GameData.complete_objective(1)
		GameData.save_game()
		_focus_first_button()


func _on_armor_pressed() -> void:
	if not armor_item.visible:
		return

	if GameData.coins >= armor_item.price:
		GameData.coins -= armor_item.price
		GameData.has_new_armor = true
		var player = get_tree().get_first_node_in_group("player")
		if player:
			player.has_new_armor = true
			player.max_health = 3
			player.health = 3
			player.update_heart_display()
		update_coins_label()
		armor_item.visible = false
		GameData.complete_objective(2)
		GameData.save_game()
		_focus_first_button()


func update_shop_items():
	weapon_item.visible = not GameData.has_sword
	armor_item.visible = not GameData.has_new_armor


# ---------- Gamepad navigation helpers ----------

# Focus goes to the first item still for sale, otherwise to the Exit button
func _focus_first_button() -> void:
	for item in [weapon_item, armor_item, potion_item]:
		if not item.visible:
			continue
		var candidates: Array = [item]
		candidates.append_array(item.find_children("*", "BaseButton", true, false))
		for node in candidates:
			var control := node as Control
			if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
				control.grab_focus()
				return
	exit_button.grab_focus()


func _setup_focus_visuals(root: Control) -> void:
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode != Control.FOCUS_ALL:
			continue
		control.focus_entered.connect(func(): control.modulate = Color(1.4, 1.3, 0.7))
		control.focus_exited.connect(func(): control.modulate = Color.WHITE)
