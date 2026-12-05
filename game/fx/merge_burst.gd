extends CPUParticles2D
## Sparks in the merged body's colour. Frees itself when done.


func burst(at: Vector2, tint: Color, radius: float) -> void:
	position = at
	color = tint
	emission_sphere_radius = radius * 0.6
	emitting = true
	finished.connect(queue_free)
