extends TileMapLayer


# Removes the solid tiles hiding the stairs
func open(instant: bool = false) -> void:
	collision_enabled = false
	if instant:
		modulate.a = 0.0
		return
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.8)
