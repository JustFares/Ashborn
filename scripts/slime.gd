extends Node2D

const SPEED = 40
var direction = 1
var health = 3
var dead : bool

@onready var ray_cast_right: RayCast2D = $RayCastRIGHT
@onready var ray_cast_left: RayCast2D = $RayCastLEFT
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var killzone: Area2D = $Killzone
@onready var die: AudioStreamPlayer2D = $die
@export var floor_check_distance: float = 12.0
@onready var floor_check: RayCast2D = $FloorCheck


func _process(delta: float) -> void:
	if dead :
		return
	if ray_cast_right.is_colliding():
		direction = -1
		animated_sprite.flip_h = true
	if ray_cast_left.is_colliding():
		direction = 1
		animated_sprite.flip_h = false
	# Turn around at ledges
	floor_check.position.x = direction * floor_check_distance
	floor_check.force_raycast_update()
	if not floor_check.is_colliding():
		direction *= -1
		animated_sprite.flip_h = direction < 0
	position.x += direction * SPEED * delta


func take_damage(amount):
	if dead:
		return
	health -= amount

	if health <= 0:
		dead = true
		killzone.monitoring = false
		# Gold only the FIRST time this slime is killed (it still respawns, but without gold)
		var id := GameData.gold_id(self)
		if not GameData.is_gold_claimed(id):
			GameData.claim_gold(id)
			GameData.coins += 5
		die.play()
		animated_sprite.play("hurt")
		await animated_sprite.animation_finished
		queue_free()
