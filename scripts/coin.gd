extends Area2D

@onready var game_manager: Node = %GameManager
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var picked := false


func _ready() -> void:
	# Already collected in a previous visit: this coin never comes back
	if GameData.is_gold_claimed(GameData.gold_id(self)):
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if picked or not body.is_in_group("player"):
		return
	picked = true
	GameData.claim_gold(GameData.gold_id(self))
	GameData.coins += 1
	animation_player.play("Pickupanimation")
