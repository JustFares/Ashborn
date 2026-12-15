extends Area2D

var direction: Vector2 = Vector2.RIGHT
var speed: float = 250.0
var lifetime: float = 5.0


func _ready() -> void:
	add_to_group("boss_projectile")
	body_entered.connect(_on_body_entered)


func setup(dir: Vector2, spd: float) -> void:
	direction = dir
	speed = spd
	rotation = dir.angle()


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	# Safety: free the fireball after a few seconds no matter what
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(1)
	# Hits the player or a wall: either way the fireball disappears
	queue_free()
