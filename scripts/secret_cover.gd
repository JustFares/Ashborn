extends TileMapLayer

@export var fade_time: float = 0.4
@export var player_collision_mask: int = 2         # layer of the player
@export var zone_margin: float = 0.0               # grows the detection zone (pixels)
@export var hide_again_on_exit: bool = false       # true = the passage hides again when the player leaves
@export var reveal_on_crumble: bool = false        # true = also revealed when a crumble tile breaks
@export var debug_print: bool = false

var tween: Tween
var revealed := false
var zone: Area2D
var zone_rect: Rect2 = Rect2()    # zone in local coordinates (only for the automatic zone)
var has_zone_rect := false

func _ready() -> void:
	add_to_group("stalactite")   # reset when the player respawns
	if reveal_on_crumble:
		add_to_group("secret_cover")

	# Detection zone: your own "RevealZone" if it exists, otherwise built from the painted tiles
	if has_node("RevealZone"):
		zone = get_node("RevealZone") as Area2D
	else:
		zone = _build_zone()
	zone.collision_mask = player_collision_mask
	zone.body_entered.connect(_on_zone_entered)
	zone.body_exited.connect(_on_zone_exited)

func _build_zone() -> Area2D:
	var area := Area2D.new()
	area.name = "RevealZone"
	area.collision_layer = 0
	area.monitoring = true
	add_child(area)

	var cell: Vector2 = Vector2(tile_set.tile_size)
	var used: Rect2i = get_used_rect()
	var size: Vector2 = Vector2(used.size) * cell + Vector2(zone_margin, zone_margin) * 2.0
	var top_left: Vector2 = Vector2(used.position) * cell - Vector2(zone_margin, zone_margin)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = top_left + size / 2.0
	area.add_child(shape)

	zone_rect = Rect2(top_left, size)
	has_zone_rect = true

	if debug_print:
		print("SecretCover zone: top-left ", top_left, " size ", size)
	return area

func _on_zone_entered(body: Node2D) -> void:
	if debug_print:
		print("SecretCover entered by: ", body.name)
	if body.is_in_group("player"):
		reveal()

func _on_zone_exited(body: Node2D) -> void:
	if hide_again_on_exit and body.is_in_group("player"):
		conceal()

func _player_inside() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return false
	if has_zone_rect:
		# Geometric check: works right after a teleport, before the physics update
		return zone_rect.has_point(to_local(player.global_position))
	return zone.overlaps_body(player)

func reveal() -> void:
	if revealed:
		return
	revealed = true
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, fade_time)

func conceal() -> void:
	revealed = false
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, fade_time)

# Called when the player respawns: hides the passage again, unless the player is inside it
func reset() -> void:
	if tween != null:
		tween.kill()
	if _player_inside():
		revealed = true
		modulate.a = 0.0
		if debug_print:
			print("SecretCover reset: player is inside, passage stays open")
	else:
		revealed = false
		modulate.a = 1.0
