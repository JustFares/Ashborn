extends Area2D

## Hauteur moyenne (en px au-dessus des hélices) où le joueur flotte.
@export var max_height: float = 120.0

## Amplitude du balancement (en px). 0 = joueur immobile.
@export var bob_amount: float = 10.0

## Vitesse du balancement (radians/s). ~2 = lent et doux, ~4 = rapide.
@export var bob_speed: float = 2.5

## Largeur de la zone de vent (en px).
@export var zone_width: float = 32.0

## Vitesse de montée maximale du joueur (px/s).
@export var lift_speed: float = 220.0

## Réactivité du vent. Doit rester supérieur à ta gravité (environ 1100).
@export var lift_accel: float = 1800.0

## Souplesse du suivi de la hauteur cible. Plus c'est haut, plus le joueur
## colle à la cible (et plus le balancement est marqué). 4 à 8 conseillé.
@export var follow_strength: float = 6.0

## Vitesse de l'animation du ventilateur (1.0 = normal).
@export var anim_speed: float = 1.0

## Active ou coupe le ventilateur (utile pour un levier plus tard).
@export var active: bool = true

## Marge de la zone au-dessus de la hauteur max, pour éviter que le joueur
## ne sorte et ne rentre sans cesse de la zone en haut.
const TOP_MARGIN := 24.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var zone: CollisionShape2D = $CollisionShape2D

var time := 0.0


func _ready() -> void:
	# Construit la zone de vent à partir des variables
	var total_height := max_height + bob_amount + TOP_MARGIN
	var rect := RectangleShape2D.new()
	rect.size = Vector2(zone_width, total_height)
	zone.shape = rect
	zone.position = Vector2(0.0, -total_height / 2.0)

	animated_sprite.speed_scale = anim_speed
	animated_sprite.play("spin")


func _physics_process(delta: float) -> void:
	if not active:
		return

	time += delta

	# Hauteur cible : oscille autour de max_height
	var target_height := max_height + sin(time * bob_speed) * bob_amount

	for body in get_overlapping_bodies():
		if not body.has_method("die") or body.dead:
			continue

		# Hauteur actuelle du joueur au-dessus des hélices
		var height := global_position.y - body.global_position.y

		# Écart à la cible : positif = il faut monter, négatif = il faut descendre
		var error := target_height - height

		# Vitesse verticale visée (vers le haut = positif), limitée
		var target_up := clampf(error * follow_strength, -lift_speed, lift_speed)

		# Applique (en Godot, vers le haut = vitesse Y négative)
		body.velocity.y = move_toward(body.velocity.y, -target_up, lift_accel * delta)

		# Évite que ton "jump cut" ne coupe la montée
		body.is_jump_rising = false
