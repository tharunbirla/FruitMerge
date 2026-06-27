extends Node2D

# Game State
var score: int = 0
var high_score: int = 0
var next_level: int = 0
var active_fruit: Fruit = null
var can_drop: bool = true
var game_over: bool = false
var game_started: bool = false

# Audio Settings
var music_volume: float = 0.6
var sfx_volume: float = 0.7
var is_muted: bool = false

# Audio Player Nodes
var bgm_player: AudioStreamPlayer = null

# Timers and settings
var warning_timer: float = 0.0
var warning_time_limit: float = 2.0
var spawn_cooldown_timer: float = 0.0
const SPAWN_COOLDOWN: float = 0.6

# Screen Shake
var shake_intensity: float = 0.0
var shake_decay: float = 5.0

# Preloaded Scenes
var fruit_scene = preload("res://scenes/fruit.tscn")
var merge_particles_scene = preload("res://scenes/merge_particles.tscn")

# Save paths
const SETTINGS_PATH = "user://settings.save"

# Boundaries & Coordinates
const CONTAINER_LEFT = 40.0
const CONTAINER_RIGHT = 500.0
const CONTAINER_BOTTOM = 900.0
const DROPPER_Y = 150.0
const GAME_OVER_Y = 220.0

# UI Pages State
var current_page: Control = null
var ambient_fruits: Array[Node2D] = []
var ambient_spawn_timer: float = 0.0

func _ready() -> void:
	# Load High Score
	load_high_score()
	
	# Apply gorgeous styling to UI
	apply_ui_styles()
	
	# Build the bottom Evolution Guide
	build_evolution_guide()
	
	# Set up physics boundaries
	spawn_physics_walls()
	
	# Pre-render and start Background Music (BGM)
	init_bgm()
	
	# Load Volume & Audio settings
	load_settings()
	
	# Connect UI buttons
	$UI/MainMenu/VBox/PlayBtn.pressed.connect(start_game)
	$UI/MainMenu/VBox/BottomActions/SettingsBtn.pressed.connect(open_settings)
	$UI/MainMenu/VBox/BottomActions/AboutBtn.pressed.connect(open_about)
	$UI/HUD/SettingsBtn.pressed.connect(open_settings_from_game)
	$UI/GameOverMenu/CenterContainer/GameOverBox/RestartBtn.pressed.connect(start_game)
	
	$UI/SettingsMenu/VBox/Header/BackBtn.pressed.connect(close_settings)
	$UI/SettingsMenu/VBox/Content/MuteBtn.pressed.connect(toggle_mute)
	
	$UI/AboutMenu/VBox/Header/BackBtn.pressed.connect(close_about)
	$UI/AboutMenu/VBox/Content/GithubBtn.pressed.connect(open_github)
	
	# Connect sliders
	$UI/SettingsMenu/VBox/Content/MusicSlider.value_changed.connect(_on_music_volume_changed)
	$UI/SettingsMenu/VBox/Content/SFXSlider.value_changed.connect(_on_sfx_volume_changed)
	
	# Apply dynamic hover juice to all buttons
	setup_button_juice($UI/MainMenu/VBox/PlayBtn)
	setup_button_juice($UI/MainMenu/VBox/BottomActions/SettingsBtn)
	setup_button_juice($UI/MainMenu/VBox/BottomActions/AboutBtn)
	setup_button_juice($UI/HUD/SettingsBtn)
	setup_button_juice($UI/GameOverMenu/CenterContainer/GameOverBox/RestartBtn)
	setup_button_juice($UI/SettingsMenu/VBox/Content/MuteBtn)
	setup_button_juice($UI/SettingsMenu/VBox/Header/BackBtn)
	setup_button_juice($UI/AboutMenu/VBox/Header/BackBtn)
	setup_button_juice($UI/AboutMenu/VBox/Content/GithubBtn)
	
	# Set up initial branding logos
	$UI/AboutMenu/VBox/Content/LogoRect.texture = load(GameGlobals.FRUIT_DATA[GameGlobals.MAX_LEVEL]["texture"])
	
	# Initial UI Visibility setup
	$UI/MainMenu.visible = true
	$UI/MainMenu.modulate.a = 1.0
	$UI/MainMenu.position = Vector2.ZERO
	
	$UI/SettingsMenu.visible = false
	$UI/AboutMenu.visible = false
	$UI/HUD.visible = false
	$UI/GameOverMenu.visible = false
	$AimLine.visible = false
	
	current_page = $UI/MainMenu

func _process(delta: float) -> void:
	# Update background menu fruit animations
	update_ambient_menu_fruits(delta)
	
	if not game_started or game_over:
		return
		
	# Update camera shake
	if shake_intensity > 0.05:
		$Camera2D.offset = Vector2(
			randf_range(-shake_intensity, shake_intensity),
			randf_range(-shake_intensity, shake_intensity)
		)
		shake_intensity = lerp(shake_intensity, 0.0, shake_decay * delta)
	else:
		$Camera2D.offset = Vector2.ZERO
		
	# Cooldown timer handling
	if not can_drop:
		spawn_cooldown_timer -= delta
		if spawn_cooldown_timer <= 0.0:
			spawn_next_active_fruit()
			
	# Update active fruit position to match mouse/touch X
	if active_fruit and can_drop:
		update_active_fruit_position()
		update_aim_line()
		
	# Game over checks
	check_game_over_conditions(delta)

func _input(event: InputEvent) -> void:
	if not game_started or game_over or not can_drop or not active_fruit:
		return
		
	# Check for tap/click release to drop
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			# Do not trigger drop if clicking settings button
			var settings_rect = $UI/HUD/SettingsBtn.get_global_rect()
			if settings_rect.has_point(event.global_position):
				return
			drop_active_fruit()

func start_game() -> void:
	play_synth_click()
	
	# Clear ambient menu fruits immediately
	clear_ambient_fruits()
	
	# Reset states
	score = 0
	game_over = false
	game_started = true
	can_drop = false
	warning_timer = 0.0
	$UI/HUD/HeaderPanel/ScoreContainer/ScoreVal.text = "0"
	
	# Clear previous fruits
	for child in $Fruits.get_children():
		child.queue_free()
		
	# Hide menus and show active gameplay HUD
	$UI/MainMenu.visible = false
	$UI/SettingsMenu.visible = false
	$UI/AboutMenu.visible = false
	$UI/GameOverMenu.visible = false
	$UI/HUD.visible = true
	
	# Choose first next level randomly
	next_level = randi() % (GameGlobals.SPAWN_MAX_LEVEL + 1)
	
	# Initial spawn
	spawn_next_active_fruit()

func spawn_next_active_fruit() -> void:
	if game_over:
		return
		
	# Spawning active fruit based on next_level
	var current_level = next_level
	
	# Roll new next level
	next_level = randi() % (GameGlobals.SPAWN_MAX_LEVEL + 1)
	update_next_preview()
	
	# Instantiate and add to scene
	active_fruit = fruit_scene.instantiate()
	$Fruits.add_child(active_fruit)
	active_fruit.init_fruit(current_level, true) # starts frozen
	
	# Set position
	update_active_fruit_position()
	
	can_drop = true
	$AimLine.visible = true

func update_active_fruit_position() -> void:
	if not active_fruit:
		return
	
	var radius = GameGlobals.FRUIT_DATA[active_fruit.level]["radius"]
	var mouse_x = get_global_mouse_position().x
	
	# Clamp X so the fruit does not spawn inside the walls
	var x_min = CONTAINER_LEFT + radius + 4
	var x_max = CONTAINER_RIGHT - radius - 4
	var clamped_x = clamp(mouse_x, x_min, x_max)
	
	active_fruit.global_position = Vector2(clamped_x, DROPPER_Y)

func update_aim_line() -> void:
	if active_fruit and can_drop:
		$AimLine.visible = true
		var start_pos = active_fruit.global_position
		var end_pos = Vector2(start_pos.x, CONTAINER_BOTTOM)
		$AimLine.points = PackedVector2Array([start_pos, end_pos])
	else:
		$AimLine.visible = false

func drop_active_fruit() -> void:
	if not active_fruit:
		return
		
	active_fruit.drop()
	active_fruit = null
	can_drop = false
	$AimLine.visible = false
	spawn_cooldown_timer = SPAWN_COOLDOWN
	
	# Play drop sound
	play_synth_drop()

# Merge handler called from fruit.gd
func merge_fruits(fruit_a: Fruit, fruit_b: Fruit) -> void:
	if game_over:
		return
		
	# Destroy the two fruits that merged
	fruit_a.queue_free()
	fruit_b.queue_free()
	
	var midpoint = (fruit_a.global_position + fruit_b.global_position) / 2.0
	var next_lvl = fruit_a.level + 1
	
	# Play particles
	var particles = merge_particles_scene.instantiate()
	add_child(particles)
	particles.global_position = midpoint
	particles.set_particle_color(GameGlobals.FRUIT_DATA[fruit_a.level]["color"])
	
	# Play synth merge sound
	play_synth_merge(fruit_a.level)
	
	if next_lvl > GameGlobals.MAX_LEVEL:
		# Double Watermelon Merge!
		# Giant score reward and clear them out with screen shake
		add_score(100)
		trigger_camera_shake(12.0)
		spawn_score_pop(midpoint, "+100!", GameGlobals.FRUIT_DATA[GameGlobals.MAX_LEVEL]["color"])
		
		# Spawn mega particles
		var mega_particles = merge_particles_scene.instantiate()
		add_child(mega_particles)
		mega_particles.global_position = midpoint
		mega_particles.amount = 60
		mega_particles.lifetime = 1.0
		mega_particles.initial_velocity_min = 200.0
		mega_particles.initial_velocity_max = 400.0
		mega_particles.set_particle_color(Color.GOLD)
	else:
		# Spawn next fruit level
		var new_fruit = fruit_scene.instantiate()
		$Fruits.call_deferred("add_child", new_fruit)
		
		# Initialize immediately but defer the child addition to prevent physics warnings
		new_fruit.init_fruit(next_lvl, false) # Starts unfrozen/dropped
		new_fruit.global_position = midpoint
		
		# Add score
		var merge_score = GameGlobals.FRUIT_DATA[next_lvl]["score"]
		add_score(merge_score)
		
		# Screen shake based on size
		trigger_camera_shake(next_lvl * 1.5)
		
		# Spawn floating score text
		spawn_score_pop(midpoint, "+" + str(merge_score), GameGlobals.FRUIT_DATA[next_lvl]["color"])

func add_score(pts: int) -> void:
	score += pts
	$UI/HUD/HeaderPanel/ScoreContainer/ScoreVal.text = str(score)
	
	# Score pop scaling animation
	var label = $UI/HUD/HeaderPanel/ScoreContainer/ScoreVal
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	label.scale = Vector2(1.3, 1.3)
	label.pivot_offset = label.size / 2.0
	tween.tween_property(label, "scale", Vector2.ONE, 0.4)
	
	if score > high_score:
		high_score = score
		$UI/HUD/HeaderPanel/HighScoreContainer/HighScoreVal.text = str(high_score)
		save_high_score()

func check_game_over_conditions(delta: float) -> void:
	var fruit_above_line = false
	
	for fruit in $Fruits.get_children():
		if fruit is Fruit and fruit.is_dropped and not fruit.merged:
			# Check if top edge of fruit is above the Game Over line
			var radius = GameGlobals.FRUIT_DATA[fruit.level]["radius"]
			if fruit.global_position.y - radius < GAME_OVER_Y:
				# Must be relatively stationary (settled)
				if fruit.linear_velocity.length() < 12.0:
					fruit_above_line = true
					break
					
	if fruit_above_line:
		warning_timer += delta
		
		# Pulse Game Over line red warning
		var pulse = (sin(Time.get_ticks_msec() / 80.0) + 1.0) / 2.0
		$GameOverLine.default_color = Color(1.0, 0.1, 0.1, 0.4 + 0.6 * pulse)
		$GameOverLine.width = 4.0
		
		if warning_timer >= warning_time_limit:
			trigger_game_over()
	else:
		warning_timer = 0.0
		$GameOverLine.default_color = Color(0.8, 0.2, 0.2, 0.4)
		$GameOverLine.width = 2.0

func trigger_game_over() -> void:
	game_over = true
	$AimLine.visible = false
	
	# Show Game Over screen
	$UI/GameOverMenu/CenterContainer/GameOverBox/FinalScoreLabel.text = "SCORE: " + str(score)
	$UI/GameOverMenu.visible = true
	
	# Play game over sound
	play_synth_gameover()

# Screen Shake Helper
func trigger_camera_shake(intensity: float) -> void:
	shake_intensity = max(shake_intensity, intensity)

# Floating score text animation
func spawn_score_pop(pos: Vector2, text: String, color: Color) -> void:
	var label = Label.new()
	label.text = text
	label.global_position = pos - Vector2(25, 20)
	
	# Outlined style
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_constant_override("shadow_outline_size", 4)
	
	add_child(label)
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(label, "global_position", label.global_position - Vector2(0, 60), 0.7)
	tween.tween_property(label, "modulate:a", 0.0, 0.7)
	
	tween.chain().tween_callback(label.queue_free)

# Next Fruit Preview UI update
func update_next_preview() -> void:
	var path = GameGlobals.FRUIT_DATA[next_level]["texture"]
	var tex = load(path)
	$UI/HUD/HeaderPanel/NextContainer/PreviewRect.texture = tex

# High Score Save/Load
func load_high_score() -> void:
	if FileAccess.file_exists(GameGlobals.SAVE_PATH):
		var file = FileAccess.open(GameGlobals.SAVE_PATH, FileAccess.READ)
		if file:
			high_score = file.get_32()
			file.close()
	$UI/HUD/HeaderPanel/HighScoreContainer/HighScoreVal.text = str(high_score)

func save_high_score() -> void:
	var file = FileAccess.open(GameGlobals.SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_32(high_score)
		file.close()

# Spawn container boundaries programmatically
func spawn_physics_walls() -> void:
	var walls_body = StaticBody2D.new()
	walls_body.name = "ContainerWalls"
	add_child(walls_body)
	
	# Thick walls to prevent tunneling
	# Left Wall (right edge exactly at x=40)
	var left_shape = CollisionShape2D.new()
	var left_box = RectangleShape2D.new()
	left_box.size = Vector2(40.0, 720.0)
	left_shape.shape = left_box
	left_shape.position = Vector2(20.0, 560.0)
	walls_body.add_child(left_shape)
	
	# Right Wall (left edge exactly at x=500)
	var right_shape = CollisionShape2D.new()
	var right_box = RectangleShape2D.new()
	right_box.size = Vector2(40.0, 720.0)
	right_shape.shape = right_box
	right_shape.position = Vector2(520.0, 560.0)
	walls_body.add_child(right_shape)
	
	# Bottom Wall (top edge exactly at y=900)
	var bottom_shape = CollisionShape2D.new()
	var bottom_box = RectangleShape2D.new()
	bottom_box.size = Vector2(480.0, 40.0)
	bottom_shape.shape = bottom_box
	bottom_shape.position = Vector2(270.0, 920.0)
	walls_body.add_child(bottom_shape)

# Create the dynamic evolution guide at the bottom scroll container
func build_evolution_guide() -> void:
	var list_parent = $UI/HUD/EvolutionPanel/ScrollContainer/EvoList
	for child in list_parent.get_children():
		child.queue_free()
		
	# Build list of 9 fruits
	for i in range(GameGlobals.MAX_LEVEL + 1):
		var data = GameGlobals.FRUIT_DATA[i]
		
		# Thumbnail VBox container
		var vbox = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.custom_minimum_size = Vector2(42, 0)
		
		var rect = TextureRect.new()
		rect.texture = load(data["texture"])
		rect.custom_minimum_size = Vector2(22, 22)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		var label = Label.new()
		label.text = str(i + 1)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 9)
		label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
		
		vbox.add_child(rect)
		vbox.add_child(label)
		list_parent.add_child(vbox)
		
		# Spacer arrow between
		if i < GameGlobals.MAX_LEVEL:
			var arrow = Label.new()
			arrow.text = ">"
			arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			arrow.add_theme_font_size_override("font_size", 10)
			arrow.add_theme_color_override("font_color", Color(0.35, 0.35, 0.45))
			list_parent.add_child(arrow)

# Procedural theme styling in code (glassmorphic dark UI)
func apply_ui_styles() -> void:
	# Style for Header
	var header_style = StyleBoxFlat.new()
	header_style.bg_color = Color(0.08, 0.08, 0.12, 0.7)
	header_style.border_width_left = 1
	header_style.border_width_right = 1
	header_style.border_width_top = 1
	header_style.border_width_bottom = 1
	header_style.border_color = Color(0.2, 0.2, 0.3, 0.5)
	header_style.corner_radius_top_left = 12
	header_style.corner_radius_top_right = 12
	header_style.corner_radius_bottom_left = 12
	header_style.corner_radius_bottom_right = 12
	header_style.shadow_size = 6
	header_style.shadow_color = Color(0, 0, 0, 0.3)
	$UI/HUD/HeaderPanel.add_theme_stylebox_override("panel", header_style)
	
	# Style for container visual border
	var container_style = StyleBoxFlat.new()
	container_style.bg_color = Color(0.04, 0.04, 0.06, 0.5)
	container_style.border_width_left = 3
	container_style.border_width_right = 3
	container_style.border_width_bottom = 3
	container_style.border_color = Color(0.2, 0.2, 0.35, 0.6)
	container_style.corner_radius_bottom_left = 16
	container_style.corner_radius_bottom_right = 16
	$GameContainerVisual.add_theme_stylebox_override("panel", container_style)
	
	# Style for Evolution panel
	var evo_style = StyleBoxFlat.new()
	evo_style.bg_color = Color(0.08, 0.08, 0.12, 0.6)
	evo_style.border_width_top = 1
	evo_style.border_width_left = 1
	evo_style.border_width_right = 1
	evo_style.border_width_bottom = 1
	evo_style.border_color = Color(0.2, 0.2, 0.3, 0.4)
	evo_style.corner_radius_top_left = 10
	evo_style.corner_radius_top_right = 10
	evo_style.corner_radius_bottom_left = 10
	evo_style.corner_radius_bottom_right = 10
	$UI/HUD/EvolutionPanel.add_theme_stylebox_override("panel", evo_style)
	
	# Styles for Buttons (Normal, Hover, Pressed)
	var btn_normal = StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.12, 0.12, 0.20, 0.8)
	btn_normal.border_width_left = 2
	btn_normal.border_width_right = 2
	btn_normal.border_width_top = 2
	btn_normal.border_width_bottom = 2
	btn_normal.border_color = Color(0.25, 0.22, 0.45, 0.5)
	btn_normal.corner_radius_top_left = 12
	btn_normal.corner_radius_top_right = 12
	btn_normal.corner_radius_bottom_left = 12
	btn_normal.corner_radius_bottom_right = 12
	btn_normal.shadow_size = 4
	btn_normal.shadow_color = Color(0, 0, 0, 0.3)
	
	var btn_hover = StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.18, 0.18, 0.30, 0.9)
	btn_hover.border_width_left = 2
	btn_hover.border_width_right = 2
	btn_hover.border_width_top = 2
	btn_hover.border_width_bottom = 2
	btn_hover.border_color = Color(0.42, 0.32, 0.78, 0.7)
	btn_hover.corner_radius_top_left = 12
	btn_hover.corner_radius_top_right = 12
	btn_hover.corner_radius_bottom_left = 12
	btn_hover.corner_radius_bottom_right = 12
	btn_hover.shadow_size = 6
	btn_hover.shadow_color = Color(0.4, 0.2, 0.8, 0.2)
	
	var btn_pressed = StyleBoxFlat.new()
	btn_pressed.bg_color = Color(0.08, 0.08, 0.14, 0.95)
	btn_pressed.border_width_left = 2
	btn_pressed.border_width_right = 2
	btn_pressed.border_width_top = 2
	btn_pressed.border_width_bottom = 2
	btn_pressed.border_color = Color(0.22, 0.12, 0.48, 0.7)
	btn_pressed.corner_radius_top_left = 12
	btn_pressed.corner_radius_top_right = 12
	btn_pressed.corner_radius_bottom_left = 12
	btn_pressed.corner_radius_bottom_right = 12
	
	# Premium style for Play Button (glowing center orb)
	var play_normal = StyleBoxFlat.new()
	play_normal.bg_color = Color(0.38, 0.22, 0.76, 0.85)
	play_normal.border_width_left = 3
	play_normal.border_width_right = 3
	play_normal.border_width_top = 3
	play_normal.border_width_bottom = 3
	play_normal.border_color = Color(0.65, 0.5, 1.0, 0.7)
	play_normal.corner_radius_top_left = 80
	play_normal.corner_radius_top_right = 80
	play_normal.corner_radius_bottom_left = 80
	play_normal.corner_radius_bottom_right = 80
	play_normal.shadow_size = 14
	play_normal.shadow_color = Color(0.5, 0.2, 0.8, 0.35)
	
	var play_hover = StyleBoxFlat.new()
	play_hover.bg_color = Color(0.46, 0.28, 0.88, 0.95)
	play_hover.border_width_left = 4
	play_hover.border_width_right = 4
	play_hover.border_width_top = 4
	play_hover.border_width_bottom = 4
	play_hover.border_color = Color(0.8, 0.65, 1.0, 0.95)
	play_hover.corner_radius_top_left = 80
	play_hover.corner_radius_top_right = 80
	play_hover.corner_radius_bottom_left = 80
	play_hover.corner_radius_bottom_right = 80
	play_hover.shadow_size = 20
	play_hover.shadow_color = Color(0.6, 0.3, 1.0, 0.5)
	
	var play_pressed = StyleBoxFlat.new()
	play_pressed.bg_color = Color(0.26, 0.12, 0.56, 0.95)
	play_pressed.border_width_left = 3
	play_pressed.border_width_right = 3
	play_pressed.border_width_top = 3
	play_pressed.border_width_bottom = 3
	play_pressed.border_color = Color(0.45, 0.3, 0.8, 0.7)
	play_pressed.corner_radius_top_left = 80
	play_pressed.corner_radius_top_right = 80
	play_pressed.corner_radius_bottom_left = 80
	play_pressed.corner_radius_bottom_right = 80
	
	var play_btn = $UI/MainMenu/VBox/PlayBtn
	play_btn.add_theme_stylebox_override("normal", play_normal)
	play_btn.add_theme_stylebox_override("hover", play_hover)
	play_btn.add_theme_stylebox_override("pressed", play_pressed)
	play_btn.add_theme_font_size_override("font_size", 26)
	play_btn.add_theme_color_override("font_color", Color.WHITE)
	play_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	
	# Circular sub-buttons style (Settings, About on menu)
	var sub_normal = StyleBoxFlat.new()
	sub_normal.bg_color = Color(0.12, 0.12, 0.20, 0.75)
	sub_normal.border_width_left = 2
	sub_normal.border_width_right = 2
	sub_normal.border_width_top = 2
	sub_normal.border_width_bottom = 2
	sub_normal.border_color = Color(0.3, 0.25, 0.45, 0.5)
	sub_normal.corner_radius_top_left = 30
	sub_normal.corner_radius_top_right = 30
	sub_normal.corner_radius_bottom_left = 30
	sub_normal.corner_radius_bottom_right = 30
	sub_normal.shadow_size = 4
	sub_normal.shadow_color = Color(0, 0, 0, 0.25)
	
	var sub_hover = StyleBoxFlat.new()
	sub_hover.bg_color = Color(0.18, 0.18, 0.30, 0.90)
	sub_hover.border_width_left = 2
	sub_hover.border_width_right = 2
	sub_hover.border_width_top = 2
	sub_hover.border_width_bottom = 2
	sub_hover.border_color = Color(0.5, 0.4, 0.75, 0.8)
	sub_hover.corner_radius_top_left = 30
	sub_hover.corner_radius_top_right = 30
	sub_hover.corner_radius_bottom_left = 30
	sub_hover.corner_radius_bottom_right = 30
	sub_hover.shadow_size = 6
	sub_hover.shadow_color = Color(0.4, 0.3, 0.8, 0.2)
	
	var sub_pressed = StyleBoxFlat.new()
	sub_pressed.bg_color = Color(0.08, 0.08, 0.14, 0.95)
	sub_pressed.border_width_left = 2
	sub_pressed.border_width_right = 2
	sub_pressed.border_width_top = 2
	sub_pressed.border_width_bottom = 2
	sub_pressed.border_color = Color(0.22, 0.12, 0.48, 0.7)
	sub_pressed.corner_radius_top_left = 30
	sub_pressed.corner_radius_top_right = 30
	sub_pressed.corner_radius_bottom_left = 30
	sub_pressed.corner_radius_bottom_right = 30
	
	var mm_settings_btn = $UI/MainMenu/VBox/BottomActions/SettingsBtn
	mm_settings_btn.add_theme_stylebox_override("normal", sub_normal)
	mm_settings_btn.add_theme_stylebox_override("hover", sub_hover)
	mm_settings_btn.add_theme_stylebox_override("pressed", sub_pressed)
	mm_settings_btn.add_theme_font_size_override("font_size", 24)
	
	var mm_about_btn = $UI/MainMenu/VBox/BottomActions/AboutBtn
	mm_about_btn.add_theme_stylebox_override("normal", sub_normal)
	mm_about_btn.add_theme_stylebox_override("hover", sub_hover)
	mm_about_btn.add_theme_stylebox_override("pressed", sub_pressed)
	mm_about_btn.add_theme_font_size_override("font_size", 24)
	
	# Circular Header Back Buttons style
	var back_normal = StyleBoxFlat.new()
	back_normal.bg_color = Color(0.12, 0.12, 0.20, 0.75)
	back_normal.border_width_left = 2
	back_normal.border_width_right = 2
	back_normal.border_width_top = 2
	back_normal.border_width_bottom = 2
	back_normal.border_color = Color(0.3, 0.25, 0.45, 0.5)
	back_normal.corner_radius_top_left = 25
	back_normal.corner_radius_top_right = 25
	back_normal.corner_radius_bottom_left = 25
	back_normal.corner_radius_bottom_right = 25
	
	var back_hover = StyleBoxFlat.new()
	back_hover.bg_color = Color(0.18, 0.18, 0.30, 0.90)
	back_hover.border_width_left = 2
	back_hover.border_width_right = 2
	back_hover.border_width_top = 2
	back_hover.border_width_bottom = 2
	back_hover.border_color = Color(0.5, 0.4, 0.75, 0.8)
	back_hover.corner_radius_top_left = 25
	back_hover.corner_radius_top_right = 25
	back_hover.corner_radius_bottom_left = 25
	back_hover.corner_radius_bottom_right = 25
	
	$UI/SettingsMenu/VBox/Header/BackBtn.add_theme_stylebox_override("normal", back_normal)
	$UI/SettingsMenu/VBox/Header/BackBtn.add_theme_stylebox_override("hover", back_hover)
	$UI/SettingsMenu/VBox/Header/BackBtn.add_theme_font_size_override("font_size", 20)
	
	$UI/AboutMenu/VBox/Header/BackBtn.add_theme_stylebox_override("normal", back_normal)
	$UI/AboutMenu/VBox/Header/BackBtn.add_theme_stylebox_override("hover", back_hover)
	$UI/AboutMenu/VBox/Header/BackBtn.add_theme_font_size_override("font_size", 20)
	
	# Restart Button style
	var restart_btn = $UI/GameOverMenu/CenterContainer/GameOverBox/RestartBtn
	restart_btn.add_theme_stylebox_override("normal", btn_normal)
	restart_btn.add_theme_stylebox_override("hover", btn_hover)
	restart_btn.add_theme_stylebox_override("pressed", btn_pressed)
	restart_btn.add_theme_font_size_override("font_size", 18)
	
	# Settings page mute button style
	var mute_btn = $UI/SettingsMenu/VBox/Content/MuteBtn
	mute_btn.add_theme_stylebox_override("normal", btn_normal)
	mute_btn.add_theme_stylebox_override("hover", btn_hover)
	mute_btn.add_theme_stylebox_override("pressed", btn_pressed)
	mute_btn.add_theme_font_size_override("font_size", 16)
	
	# About Page GitHub Card Button style
	var git_normal = StyleBoxFlat.new()
	git_normal.bg_color = Color(0.15, 0.20, 0.35, 0.45)
	git_normal.border_width_left = 2
	git_normal.border_width_right = 2
	git_normal.border_width_top = 2
	git_normal.border_width_bottom = 2
	git_normal.border_color = Color(0.3, 0.5, 0.8, 0.6)
	git_normal.corner_radius_top_left = 12
	git_normal.corner_radius_top_right = 12
	git_normal.corner_radius_bottom_left = 12
	git_normal.corner_radius_bottom_right = 12
	
	var git_hover = StyleBoxFlat.new()
	git_hover.bg_color = Color(0.20, 0.28, 0.48, 0.65)
	git_hover.border_width_left = 2
	git_hover.border_width_right = 2
	git_hover.border_width_top = 2
	git_hover.border_width_bottom = 2
	git_hover.border_color = Color(0.4, 0.65, 1.0, 0.8)
	git_hover.corner_radius_top_left = 12
	git_hover.corner_radius_top_right = 12
	git_hover.corner_radius_bottom_left = 12
	git_hover.corner_radius_bottom_right = 12
	git_hover.shadow_size = 4
	git_hover.shadow_color = Color(0.2, 0.4, 0.8, 0.2)
	
	var github_btn = $UI/AboutMenu/VBox/Content/GithubBtn
	github_btn.add_theme_stylebox_override("normal", git_normal)
	github_btn.add_theme_stylebox_override("hover", git_hover)
	github_btn.add_theme_font_size_override("font_size", 16)
	
	# HUD Circular settings button
	var gear_style = StyleBoxFlat.new()
	gear_style.bg_color = Color(0.12, 0.12, 0.18, 0.6)
	gear_style.border_width_left = 1
	gear_style.border_width_right = 1
	gear_style.border_width_top = 1
	gear_style.border_width_bottom = 1
	gear_style.border_color = Color(0.25, 0.25, 0.35, 0.6)
	gear_style.corner_radius_top_left = 20
	gear_style.corner_radius_top_right = 20
	gear_style.corner_radius_bottom_left = 20
	gear_style.corner_radius_bottom_right = 20
	
	var gear_hover = StyleBoxFlat.new()
	gear_hover.bg_color = Color(0.2, 0.2, 0.3, 0.8)
	gear_hover.border_width_left = 1
	gear_hover.border_width_right = 1
	gear_hover.border_width_top = 1
	gear_hover.border_width_bottom = 1
	gear_hover.border_color = Color(0.4, 0.35, 0.55, 0.8)
	gear_hover.corner_radius_top_left = 20
	gear_hover.corner_radius_top_right = 20
	gear_hover.corner_radius_bottom_left = 20
	gear_hover.corner_radius_bottom_right = 20
	
	var hud_settings_btn = $UI/HUD/SettingsBtn
	hud_settings_btn.add_theme_stylebox_override("normal", gear_style)
	hud_settings_btn.add_theme_stylebox_override("hover", gear_hover)
	hud_settings_btn.add_theme_font_size_override("font_size", 20)
	
	# HSlider styling
	var slider_bg = StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.12, 0.12, 0.18, 1.0)
	slider_bg.expand_margin_top = 4
	slider_bg.expand_margin_bottom = 4
	slider_bg.corner_radius_top_left = 4
	slider_bg.corner_radius_top_right = 4
	slider_bg.corner_radius_bottom_left = 4
	slider_bg.corner_radius_bottom_right = 4
	
	var slider_fill = StyleBoxFlat.new()
	slider_fill.bg_color = Color(0.42, 0.32, 0.78, 1.0)
	slider_fill.expand_margin_top = 4
	slider_fill.expand_margin_bottom = 4
	slider_fill.corner_radius_top_left = 4
	slider_fill.corner_radius_bottom_left = 4
	
	$UI/SettingsMenu/VBox/Content/MusicSlider.add_theme_stylebox_override("slider", slider_bg)
	$UI/SettingsMenu/VBox/Content/MusicSlider.add_theme_stylebox_override("grabber_area", slider_fill)
	$UI/SettingsMenu/VBox/Content/MusicSlider.add_theme_stylebox_override("grabber_area_highlight", slider_fill)
	
	$UI/SettingsMenu/VBox/Content/SFXSlider.add_theme_stylebox_override("slider", slider_bg)
	$UI/SettingsMenu/VBox/Content/SFXSlider.add_theme_stylebox_override("grabber_area", slider_fill)
	$UI/SettingsMenu/VBox/Content/SFXSlider.add_theme_stylebox_override("grabber_area_highlight", slider_fill)
	
	# Formatting Labels in Settings
	$UI/SettingsMenu/VBox/Header/Title.add_theme_font_size_override("font_size", 26)
	$UI/SettingsMenu/VBox/Header/Title.add_theme_color_override("font_color", Color(0.7, 0.6, 1.0))
	
	$UI/SettingsMenu/VBox/Content/MusicLabel.add_theme_font_size_override("font_size", 15)
	$UI/SettingsMenu/VBox/Content/MusicLabel.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	
	$UI/SettingsMenu/VBox/Content/SFXLabel.add_theme_font_size_override("font_size", 15)
	$UI/SettingsMenu/VBox/Content/SFXLabel.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	
	# Formatting Labels in About
	$UI/AboutMenu/VBox/Header/Title.add_theme_font_size_override("font_size", 26)
	$UI/AboutMenu/VBox/Header/Title.add_theme_color_override("font_color", Color(0.7, 0.6, 1.0))
	
	$UI/AboutMenu/VBox/Content/AppName.add_theme_font_size_override("font_size", 28)
	$UI/AboutMenu/VBox/Content/AppName.add_theme_color_override("font_color", Color(0.7, 0.6, 1.0))
	
	$UI/AboutMenu/VBox/Content/CreatorTitle.add_theme_font_size_override("font_size", 12)
	$UI/AboutMenu/VBox/Content/CreatorTitle.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	
	$UI/AboutMenu/VBox/Content/CreatorName.add_theme_font_size_override("font_size", 22)
	$UI/AboutMenu/VBox/Content/CreatorName.add_theme_color_override("font_color", Color(0.9, 0.9, 0.98))
	
	$UI/AboutMenu/VBox/Content/Details.add_theme_font_size_override("font_size", 14)
	$UI/AboutMenu/VBox/Content/Details.add_theme_color_override("font_color", Color(0.65, 0.65, 0.75))
	
	# Main Menu Title formatting
	var title_lbl = $UI/MainMenu/VBox/Title
	title_lbl.add_theme_font_size_override("font_size", 46)
	title_lbl.add_theme_color_override("font_color", Color(0.65, 0.55, 1.0))
	
	# Game Over UI formatting
	var go_lbl = $UI/GameOverMenu/CenterContainer/GameOverBox/Title
	go_lbl.add_theme_font_size_override("font_size", 42)
	go_lbl.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
	go_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var final_lbl = $UI/GameOverMenu/CenterContainer/GameOverBox/FinalScoreLabel
	final_lbl.add_theme_font_size_override("font_size", 22)
	final_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Score Text formatting
	$UI/HUD/HeaderPanel/ScoreContainer/ScoreTitle.add_theme_font_size_override("font_size", 11)
	$UI/HUD/HeaderPanel/ScoreContainer/ScoreTitle.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
	$UI/HUD/HeaderPanel/ScoreContainer/ScoreVal.add_theme_font_size_override("font_size", 24)
	
	$UI/HUD/HeaderPanel/HighScoreContainer/HighScoreTitle.add_theme_font_size_override("font_size", 11)
	$UI/HUD/HeaderPanel/HighScoreContainer/HighScoreTitle.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
	$UI/HUD/HeaderPanel/HighScoreContainer/HighScoreVal.add_theme_font_size_override("font_size", 24)
	
	$UI/HUD/HeaderPanel/NextContainer/NextTitle.add_theme_font_size_override("font_size", 11)
	$UI/HUD/HeaderPanel/NextContainer/NextTitle.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
	$UI/HUD/HeaderPanel/NextContainer/NextTitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# ==================== PROCEDURAL AUDIO ENGINE ====================

func init_bgm() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGM_Player"
	add_child(bgm_player)
	
	# Generate chiptune looping music
	var bgm_stream = generate_bgm_stream()
	bgm_player.stream = bgm_stream
	bgm_player.play()

# Generates 8-second looping 8-bit playful chiptune track
func generate_bgm_stream() -> AudioStreamWAV:
	var stream = AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	
	var mix_rate = 22050
	var bpm = 120.0
	var beat_duration = 60.0 / bpm
	var total_duration = beat_duration * 16.0 # 16 beats = 8.0 seconds
	var total_samples = int(mix_rate * total_duration)
	
	var data = PackedByteArray()
	data.resize(total_samples * 2)
	
	# Note frequency database
	var notes = {
		"": 0.0,
		"C3": 130.81, "E3": 164.81, "F3": 174.61, "G3": 196.00, "A3": 220.00, "B3": 246.94,
		"C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.00, "A4": 440.00, "B4": 493.88,
		"C5": 523.25, "D5": 587.33, "E5": 659.25, "F5": 698.46, "G5": 783.99, "A5": 880.00, "B5": 987.77,
		"C6": 1046.50
	}
	
	# Cute walking C-major chord chord progression bassline (16 beats)
	var bass_seq = [
		"C3", "C3", "E3", "G3",
		"A3", "A3", "C4", "E3",
		"F3", "F3", "A3", "C4",
		"G3", "G3", "B3", "D4"
	]
	
	# Bouncy eighth-note nursery melody with rests (32 steps)
	var mel_seq_8 = [
		"E5", "", "G5", "", "C6", "", "G5", "",
		"C5", "", "E5", "", "A5", "", "E5", "",
		"A4", "", "C5", "", "F5", "", "A5", "",
		"B4", "", "D5", "", "G5", "", "B5", ""
	]
	
	var phase_bass = 0.0
	var phase_mel = 0.0
	
	for i in range(total_samples):
		var t = float(i) / mix_rate
		
		var beat = int(t / beat_duration) % 16
		var beat_time = fmod(t, beat_duration)
		
		var sub_step = int(t / (beat_duration / 2.0)) % 32
		var sub_time = fmod(t, beat_duration / 2.0)
		
		# --- Bass Synthesizer (soft triangle wave) ---
		var bass_note = bass_seq[beat]
		var bass_freq = notes[bass_note] if notes.has(bass_note) else 0.0
		var bass_val = 0.0
		if bass_freq > 0:
			var increment = 2.0 * PI * bass_freq / mix_rate
			phase_bass += increment
			
			# Triangle wave formula
			var p = fmod(phase_bass / (2.0 * PI), 1.0)
			if p < 0.25:
				bass_val = p * 4.0
			elif p < 0.75:
				bass_val = 2.0 - p * 4.0
			else:
				bass_val = p * 4.0 - 4.0
				
			var bass_env = exp(-4.0 * beat_time)
			bass_val *= bass_env * 0.16
			
		# --- Melody Synthesizer (plucky soft woodwind sound) ---
		var mel_note = mel_seq_8[sub_step] if sub_step < mel_seq_8.size() else ""
		var mel_freq = notes[mel_note] if notes.has(mel_note) else 0.0
		var mel_val = 0.0
		if mel_freq > 0:
			var increment = 2.0 * PI * mel_freq / mix_rate
			phase_mel += increment
			
			# Sine blended with second harmonic for an organic woodwind timber
			mel_val = (sin(phase_mel) + 0.35 * sin(2.0 * phase_mel))
			
			var mel_env = exp(-8.0 * sub_time)
			mel_val *= mel_env * 0.09
			
		var mix = bass_val + mel_val
		mix = clamp(mix, -0.99, 0.99)
		
		var sample_int = int(mix * 32767.0)
		var byte1 = sample_int & 0xFF
		var byte2 = (sample_int >> 8) & 0xFF
		
		var idx = i * 2
		data[idx] = byte1
		data[idx + 1] = byte2
		
	stream.data = data
	stream.loop_begin = 0
	stream.loop_end = total_samples
	return stream

func update_audio_volumes() -> void:
	if not bgm_player:
		return
		
	if is_muted or music_volume <= 0.0001:
		bgm_player.volume_db = -80.0
	else:
		bgm_player.volume_db = linear_to_db(music_volume)

func play_synth_click() -> void:
	if is_muted or sfx_volume <= 0.0001:
		return
		
	var player = AudioStreamPlayer.new()
	player.name = "SFX_Click"
	add_child(player)
	
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 22050
	generator.buffer_length = 0.1
	player.stream = generator
	player.play()
	
	var playback = player.get_stream_playback()
	if not playback:
		player.queue_free()
		return
		
	var sample_count = int(22050 * 0.04)
	var phase = 0.0
	
	for i in range(sample_count):
		var t = float(i) / sample_count
		var freq = lerp(850.0, 450.0, t)
		var increment = 2.0 * PI * freq / 22050.0
		var envelope = 1.0 - t
		var sample = sin(phase) * envelope * 0.14
		phase += increment
		playback.push_frame(Vector2(sample, sample))
		
	player.volume_db = linear_to_db(sfx_volume)
	get_tree().create_timer(0.2).timeout.connect(player.queue_free)

func play_synth_drop() -> void:
	if is_muted or sfx_volume <= 0.0001:
		return
		
	var player = AudioStreamPlayer.new()
	player.name = "SFX_Drop"
	add_child(player)
	
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 22050
	generator.buffer_length = 0.25
	player.stream = generator
	player.play()
	
	var playback = player.get_stream_playback()
	if not playback:
		player.queue_free()
		return
		
	var sample_count = int(22050 * 0.18)
	var phase = 0.0
	
	for i in range(sample_count):
		var t = float(i) / sample_count
		# Rubbery, bubble-pop cartoon drop sound
		var freq = lerp(340.0, 110.0, t)
		var increment = 2.0 * PI * freq / 22050.0
		var envelope = (1.0 - t) * (1.0 - t)
		var sample = (sin(phase) + 0.4 * sin(2.0 * phase)) * envelope * 0.16
		phase += increment
		playback.push_frame(Vector2(sample, sample))
		
	player.volume_db = linear_to_db(sfx_volume)
	get_tree().create_timer(0.4).timeout.connect(player.queue_free)

func play_synth_merge(level: int) -> void:
	if is_muted or sfx_volume <= 0.0001:
		return
		
	var player = AudioStreamPlayer.new()
	player.name = "SFX_Merge"
	add_child(player)
	
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 22050
	generator.buffer_length = 0.4
	player.stream = generator
	player.play()
	
	var playback = player.get_stream_playback()
	if not playback:
		player.queue_free()
		return
		
	var sample_count = int(22050 * 0.35)
	var phase = 0.0
	
	# Musical harmonic double-note arpeggio pairs based on merge level
	var scale_pairs = [
		[261.63, 329.63], # C4 -> E4 (Strawberry)
		[329.63, 392.00], # E4 -> G4 (Blackberry)
		[392.00, 523.25], # G4 -> C5 (Plum)
		[523.25, 659.25], # C5 -> E5 (Lemon)
		[659.25, 783.99], # E5 -> G5 (Orange)
		[783.99, 1046.50],# G5 -> C6 (Apple)
		[1046.50, 1318.51],# C6 -> E6 (Pear)
		[1318.51, 1567.98],# E6 -> G6 (Peach)
		[1567.98, 2093.00] # G6 -> C7 (Watermelon)
	]
	
	var notes = scale_pairs[clamp(level, 0, scale_pairs.size() - 1)]
	var f1 = notes[0]
	var f2 = notes[1]
	
	for i in range(sample_count):
		var t = float(i) / sample_count
		var freq = f1
		if t > 0.45:
			freq = f2
			
		var increment = 2.0 * PI * freq / 22050.0
		
		var envelope = 0.0
		if t <= 0.45:
			var t1 = t / 0.45
			envelope = exp(-4.5 * t1)
		else:
			var t2 = (t - 0.45) / 0.55
			envelope = exp(-4.5 * t2)
			
		var sample = sin(phase) * envelope * 0.22
		phase += increment
		playback.push_frame(Vector2(sample, sample))
		
	player.volume_db = linear_to_db(sfx_volume)
	get_tree().create_timer(0.5).timeout.connect(player.queue_free)

func play_synth_gameover() -> void:
	if is_muted or sfx_volume <= 0.0001:
		return
		
	var player = AudioStreamPlayer.new()
	player.name = "SFX_Gameover"
	add_child(player)
	
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 22050
	generator.buffer_length = 1.0
	player.stream = generator
	player.play()
	
	var playback = player.get_stream_playback()
	if not playback:
		player.queue_free()
		return
		
	var sample_count = int(22050 * 0.8)
	var phase = 0.0
	
	for i in range(sample_count):
		var t = float(i) / sample_count
		# Comical wobbly descending cartoon trombone sound
		var freq = lerp(200.0, 50.0, t) + 12.0 * sin(t * PI * 18.0)
		var increment = 2.0 * PI * freq / 22050.0
		var envelope = (1.0 - t) * (0.8 + 0.2 * sin(t * PI * 12.0))
		var sample = (sin(phase) + 0.3 * sin(2.0 * phase)) * envelope * 0.25
		phase += increment
		playback.push_frame(Vector2(sample, sample))
		
	player.volume_db = linear_to_db(sfx_volume)
	get_tree().create_timer(1.2).timeout.connect(player.queue_free)

# ==================== AMBIENT MENU BACKGROUNDS ====================

func update_ambient_menu_fruits(delta: float) -> void:
	# Only spawn ambient fruits when displaying main menus
	if not $UI/MainMenu.visible and not $UI/SettingsMenu.visible and not $UI/AboutMenu.visible:
		clear_ambient_fruits()
		return
		
	# Spawn a new drifting fruit every 1.4 seconds
	ambient_spawn_timer += delta
	if ambient_spawn_timer >= 1.4:
		ambient_spawn_timer = 0.0
		spawn_ambient_menu_fruit()
		
	# Update positions of ambient sprites
	var to_remove = []
	for f in ambient_fruits:
		if is_instance_valid(f):
			f.position.y += 75.0 * delta # Drift downwards slowly
			f.rotation += 0.8 * delta    # Rotate slowly
			
			# Fade out transparency towards bottom of screen
			if f.position.y > 750.0:
				f.modulate.a = clamp((960.0 - f.position.y) / 210.0, 0.0, 0.35)
				
			if f.position.y > 980.0:
				to_remove.append(f)
				f.queue_free()
				
	for r in to_remove:
		ambient_fruits.erase(r)

func spawn_ambient_menu_fruit() -> void:
	var lvl = randi() % 5 # Spawn smaller/medium fruits for background drift
	var sprite = Sprite2D.new()
	sprite.texture = load(GameGlobals.FRUIT_DATA[lvl]["texture"])
	
	var base_scale = GameGlobals.FRUIT_DATA[lvl]["scale"]
	sprite.scale = Vector2(base_scale, base_scale) * 1.4
	
	# Set high transparency so it doesn't distract from UI text
	sprite.modulate = Color(1.0, 1.0, 1.0, 0.35)
	
	# Spawn at random X at the top of the viewport
	sprite.position = Vector2(randf_range(50.0, 490.0), -60.0)
	
	# Add to main node, making sure it resides underneath the CanvasLayer UI
	add_child(sprite)
	ambient_fruits.append(sprite)

func clear_ambient_fruits() -> void:
	for f in ambient_fruits:
		if is_instance_valid(f):
			f.queue_free()
	ambient_fruits.clear()

# ==================== FULL PAGE SLIDING TRANSITIONS ====================

func slide_transition(from_node: Control, to_node: Control, slide_in_from_right: bool) -> void:
	if from_node == to_node:
		return
		
	to_node.visible = true
	to_node.modulate.a = 0.0
	
	# Portrait screen width is 540
	var start_x = 540.0 if slide_in_from_right else -540.0
	var end_x = -540.0 if slide_in_from_right else 540.0
	
	to_node.position.x = start_x
	
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	
	# Slide out current page
	if from_node:
		tween.tween_property(from_node, "position:x", end_x, 0.42)
		tween.tween_property(from_node, "modulate:a", 0.0, 0.3)
		
	# Slide in new page
	tween.tween_property(to_node, "position:x", 0.0, 0.42)
	tween.tween_property(to_node, "modulate:a", 1.0, 0.42)
	
	# Disable old node on completion
	tween.chain().tween_callback(func():
		if from_node:
			from_node.visible = false
	)

# ==================== PAGE CONTROLLERS ====================

func open_settings() -> void:
	play_synth_click()
	slide_transition(current_page, $UI/SettingsMenu, true)
	current_page = $UI/SettingsMenu

func open_settings_from_game() -> void:
	# Instantly switch to settings page (no slide from game board to avoid camera glitches)
	play_synth_click()
	$UI/HUD.visible = false
	$UI/SettingsMenu.visible = true
	$UI/SettingsMenu.position = Vector2.ZERO
	$UI/SettingsMenu.modulate.a = 1.0
	current_page = $UI/SettingsMenu

func close_settings() -> void:
	play_synth_click()
	save_settings()
	if game_started and not game_over:
		# Return back to active game
		$UI/SettingsMenu.visible = false
		$UI/HUD.visible = true
		current_page = null
	else:
		# Return back to Main Menu
		slide_transition(current_page, $UI/MainMenu, false)
		current_page = $UI/MainMenu

func open_about() -> void:
	play_synth_click()
	slide_transition(current_page, $UI/AboutMenu, true)
	current_page = $UI/AboutMenu

func close_about() -> void:
	play_synth_click()
	slide_transition(current_page, $UI/MainMenu, false)
	current_page = $UI/MainMenu

func open_github() -> void:
	play_synth_click()
	OS.shell_open("https://github.com/tharunbirla/fruit-merge")

func toggle_mute() -> void:
	is_muted = not is_muted
	play_synth_click()
	update_settings_ui_labels()
	update_audio_volumes()

func _on_music_volume_changed(val: float) -> void:
	music_volume = val
	update_settings_ui_labels()
	update_audio_volumes()

func _on_sfx_volume_changed(val: float) -> void:
	sfx_volume = val
	update_settings_ui_labels()
	# Play test click
	play_synth_click()

func update_settings_ui_labels() -> void:
	$UI/SettingsMenu/VBox/Content/MusicLabel.text = "Music Volume: " + str(int(music_volume * 100)) + "%"
	$UI/SettingsMenu/VBox/Content/SFXLabel.text = "SFX Volume: " + str(int(sfx_volume * 100)) + "%"
	$UI/SettingsMenu/VBox/Content/MuteBtn.text = "Mute All: " + ("ON" if is_muted else "OFF")

func save_settings() -> void:
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_float(music_volume)
		file.store_float(sfx_volume)
		file.store_8(1 if is_muted else 0)
		file.close()

func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var file = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if file:
			music_volume = file.get_float()
			sfx_volume = file.get_float()
			is_muted = file.get_8() == 1
			file.close()
			
	# Sync values to UI
	$UI/SettingsMenu/VBox/Content/MusicSlider.value = music_volume
	$UI/SettingsMenu/VBox/Content/SFXSlider.value = sfx_volume
	update_settings_ui_labels()
	update_audio_volumes()

# Dynamic button scaling juice for premium modern game menus
func setup_button_juice(btn: Button) -> void:
	btn.pivot_offset = btn.size / 2.0
	btn.resized.connect(func(): btn.pivot_offset = btn.size / 2.0)
	
	# Hover enter
	btn.mouse_entered.connect(func():
		var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.2)
	)
	
	# Hover exit
	btn.mouse_exited.connect(func():
		var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.2)
	)
	
	# Press down
	btn.button_down.connect(func():
		var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.1)
	)
	
	# Release up
	btn.button_up.connect(func():
		var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if btn.get_global_rect().has_point(btn.get_global_mouse_position()):
			tween.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.15)
		else:
			tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.15)
	)
