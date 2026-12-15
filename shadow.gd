extends Sprite2D

@export_flags_2d_physics var floor_mask: int = 1   # same layer as the TileMap's Collision Layer
@export var max_distance: float = 220.0            # beyond this height the shadow is gone
@export var min_scale_factor: float = 0.4          # how small it gets when the player is high
@export var base_alpha: float = 0.5
@export var y_offset: float = -2.0                 # raise it a bit if the ground hides its lower half

var body: CollisionObject2D
var base_scale: Vector2


func _ready() -> void:
	base_scale = scale   # the Scale you set in the Inspector is the reference
	top_level = true     # does not follow the player's movement
	body = get_parent() as CollisionObject2D


func _physics_process(_delta: float) -> void:
	if body == null or not visible:
		return
	var from := body.global_position
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, max_distance), floor_mask)
	query.exclude = [body.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		modulate.a = 0.0   # nothing below: no shadow
		return

	global_position = hit.position + Vector2(0, y_offset)
	var t := clampf(from.distance_to(hit.position) / max_distance, 0.0, 1.0)
	scale = base_scale * lerpf(1.0, min_scale_factor, t)
	modulate.a = base_alpha * (1.0 - t)
