extends Node2D

var radius: float = 40.0
var rect_size: Vector2 = Vector2.ZERO   # if not zero: a bottom-anchored rectangle instead of a circle


func _ready() -> void:
	add_to_group("boss_warning")
	var blink := create_tween().set_loops()
	blink.tween_property(self, "modulate:a", 0.35, 0.15)
	blink.tween_property(self, "modulate:a", 1.0, 0.15)


func setup_circle(r: float) -> void:
	radius = r
	rect_size = Vector2.ZERO
	queue_redraw()


func setup_rect(s: Vector2) -> void:
	rect_size = s
	queue_redraw()


func _draw() -> void:
	var fill := Color(1.0, 0.1, 0.1, 0.3)
	var line := Color(1.0, 0.25, 0.25, 0.95)
	if rect_size == Vector2.ZERO:
		draw_circle(Vector2.ZERO, radius, fill)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, line, 2.0)
	else:
		var rect := Rect2(-rect_size.x / 2.0, -rect_size.y, rect_size.x, rect_size.y)
		draw_rect(rect, fill)
		draw_rect(rect, line, false, 2.0)
