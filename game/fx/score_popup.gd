extends Label
## "+45" floating up from a merge, in the tier's colour.


func pop(at: Vector2, points: int, tint: Color) -> void:
	text = "+%d" % points
	modulate = tint.lightened(0.3)
	position = at - Vector2(60, 20)
	var t := create_tween().set_parallel()
	t.tween_property(self, "position:y", position.y - 70.0, 0.8).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate:a", 0.0, 0.8).set_delay(0.3)
	t.chain().tween_callback(queue_free)
