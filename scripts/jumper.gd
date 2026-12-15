extends Area2D

## Puissance de l'éjection (vitesse verticale vers le haut, en px/s).
## Pour comparaison, ton saut normal vaut 300.
## ~450 = petit rebond, ~600 = gros rebond, ~800 = très haut.
@export var launch_power: float = 550.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var is_bouncing := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	animated_sprite.animation_finished.connect(_on_animation_finished)

	# Position de repos : frame 0, sans animation
	animated_sprite.animation = "bounce"
	animated_sprite.frame = 0
	animated_sprite.stop()


func _on_body_entered(body: Node2D) -> void:
	if is_bouncing:
		return
	_launch(body)


func _launch(body: Node2D) -> void:
	# Ne s'applique qu'à un joueur vivant
	if not body.has_method("die") or body.dead:
		return

	is_bouncing = true

	# Éjection
	body.velocity.y = -launch_power

	# Évite que ta logique de saut annule ou coupe l'éjection
	body.is_jump_rising = false
	body.coyote_timer = 0.0
	body.jump_buffer_timer = 0.0

	# Anim : on saute direct à la frame 1 (ressort étiré), puis le reste se joue
	animated_sprite.play("bounce")
	animated_sprite.set_frame_and_progress(1, 0.0)


func _on_animation_finished() -> void:
	# Retour à la position de repos
	animated_sprite.frame = 0
	animated_sprite.stop()
	is_bouncing = false

	# Si le joueur est encore dessus, on le relance
	for body in get_overlapping_bodies():
		_launch(body)
