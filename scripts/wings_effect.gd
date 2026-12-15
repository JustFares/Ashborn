extends AnimatedSprite2D


func _ready() -> void:
	var base_scale := scale
	scale = base_scale * 0.6
	play("flap")
	# Small pop + fade out, so even a 1-frame drawing looks fine
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", base_scale, 0.12)
	tween.tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.05)
	tween.finished.connect(queue_free)
