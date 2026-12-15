extends Area2D

## Déplacement relatif depuis la position de départ.
## Ex: (200, 0) = va 200 px vers la droite, puis revient.
## Ex: (0, -120) = monte de 120 px puis redescend.
## Ex: (150, 80) = diagonale. (0, 0) = scie immobile.
@export var move_offset: Vector2 = Vector2(100, 0)

## Vitesse de déplacement en pixels par seconde.
@export var move_speed: float = 60.0

## Pause (en secondes) à chaque extrémité.
@export var wait_at_ends: float = 0.0

## Délai avant le premier mouvement (utile pour décaler plusieurs scies).
@export var start_delay: float = 0.0

## Si coché, la scie commence par aller dans la direction opposée.
@export var start_reversed: bool = false

## Vitesse de l'animation de la scie (1.0 = normal).
@export var anim_speed: float = 1.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var start_pos: Vector2
var end_pos: Vector2


func _ready() -> void:
	# L'animation tourne en boucle, en permanence
	animated_sprite.speed_scale = anim_speed
	animated_sprite.play("spin")

	body_entered.connect(_on_body_entered)

	start_pos = position
	end_pos = start_pos + move_offset

	if start_reversed:
		var tmp := start_pos
		start_pos = end_pos
		end_pos = tmp
		position = start_pos

	if move_offset != Vector2.ZERO and move_speed > 0.0:
		_start_movement()


func _start_movement() -> void:
	var duration := start_pos.distance_to(end_pos) / move_speed

	var tween := create_tween().set_loops()
	tween.set_trans(Tween.TRANS_LINEAR)

	if start_delay > 0.0:
		tween.tween_interval(start_delay)

	tween.tween_property(self, "position", end_pos, duration)
	if wait_at_ends > 0.0:
		tween.tween_interval(wait_at_ends)
	tween.tween_property(self, "position", start_pos, duration)
	if wait_at_ends > 0.0:
		tween.tween_interval(wait_at_ends)


func _on_body_entered(body: Node2D) -> void:
	# Tue le joueur instantanément (ignore l'armure et l'invincibilité)
	if body.has_method("die") and not body.dead:
		body.die()
