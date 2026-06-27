extends RigidBody2D
class_name Fruit

var level: int = 0
var is_dropped: bool = false
var merged: bool = false
var target_scale: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	# Enable contact monitoring on the Rigidbody
	contact_monitor = true
	max_contacts_reported = 8
	body_entered.connect(_on_body_entered)
	
	# Default setup
	var physics_mat = PhysicsMaterial.new()
	physics_mat.friction = 0.4
	physics_mat.bounce = 0.05
	physics_material_override = physics_mat

# Initialize fruit properties based on its level
func init_fruit(lvl: int, start_frozen: bool = true) -> void:
	level = lvl
	var data = GameGlobals.FRUIT_DATA[lvl]
	
	# Load texture and set scale
	var texture_path = data["texture"]
	var tex = load(texture_path)
	if tex:
		# Wait for _ready if nodes are not initialized yet
		if not is_node_ready():
			await ready
		sprite.texture = tex
		target_scale = data["scale"]
		sprite.scale = Vector2.ZERO # Start at zero for animation
		
		# Set up circle collider
		var circle = CircleShape2D.new()
		circle.radius = data["radius"]
		collision_shape.shape = circle
		
		# Set mass
		mass = data["mass"]
		
		# Set frozen/collision states
		if start_frozen:
			freeze = true
			collision_layer = 0
			collision_mask = 0
		else:
			is_dropped = true
			freeze = false
			collision_layer = 2
			collision_mask = 3
		
		# Tween scale pop animation
		var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(sprite, "scale", Vector2(target_scale, target_scale), 0.3)
	else:
		push_error("Failed to load texture for fruit level " + str(lvl))

# Drop the fruit
func drop() -> void:
	if is_dropped:
		return
	is_dropped = true
	freeze = false
	collision_layer = 2
	collision_mask = 3
	
	# Small initial downward velocity to start the fall immediately
	linear_velocity = Vector2(0, 10)

# Collision signal handler
func _on_body_entered(body: Node) -> void:
	if not is_dropped or merged:
		return
		
	# Check if the colliding body is another Fruit
	if body is Fruit:
		var other_fruit = body as Fruit
		if other_fruit.level == level and other_fruit.is_dropped and not other_fruit.merged:
			# Double-merge prevention: only the fruit with smaller Instance ID handles the spawn
			if get_instance_id() < other_fruit.get_instance_id():
				merged = true
				other_fruit.merged = true
				
				# Call merge in main scene
				var main_scene = get_tree().current_scene
				if main_scene and main_scene.has_method("merge_fruits"):
					main_scene.call_deferred("merge_fruits", self, other_fruit)
