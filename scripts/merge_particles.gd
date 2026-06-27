extends CPUParticles2D

func _ready() -> void:
	emitting = true
	
	# Connect to finished signal to automatically clean up
	if has_signal("finished"):
		finished.connect(queue_free)
	
	# Fallback timer just in case
	get_tree().create_timer(lifetime + 0.1).timeout.connect(
		func():
			if is_inside_tree():
				queue_free()
	)

func set_particle_color(color: Color) -> void:
	self.color = color
