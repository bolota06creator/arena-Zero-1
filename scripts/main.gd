extends Node3D

const FighterScript = preload("res://scripts/fighter.gd")
const ControlsScript = preload("res://scripts/mobile_controls.gd")

var player
var rival
var status_label: Label
var result_subtitle: Label
var player_health_bar: ProgressBar
var rival_health_bar: ProgressBar
var defense_mode := "directional" # directional, button, both
var round_over := false
var round_timer := 5.0
func _ready() -> void:
	_build_arena()
	player = _make_fighter("PLAYER", Color(0.12, 0.48, 0.95), Vector3(-2.0, 0.0, 0.0), true)
	rival = _make_fighter("CPU", Color(0.85, 0.18, 0.28), Vector3(2.0, 0.0, 0.0), false)
	player.opponent = rival
	rival.opponent = player
	_build_hud()
	player.attack_started.connect(_on_player_attack)
	rival.attack_started.connect(_on_rival_attack)
	player.health_changed.connect(_update_health)
	rival.health_changed.connect(_update_health)

func _process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(rival):
		return

	if round_over:
		round_timer -= delta
		if round_timer <= 0.0:
			_restart_round()
		return

	_update_cpu(delta)
	player.face_toward(rival.global_position)
	rival.face_toward(player.global_position)
	_update_health()

func _restart_round() -> void:
	round_over = false
	round_timer = 5.0

	player.health = 100.0
	rival.health = 100.0

	player.position = Vector3(-2.0, 0.0, 0.0)
	rival.position = Vector3(2.0, 0.0, 0.0)

	player.attack_cooldown = 0.0
	rival.attack_cooldown = 0.0
	player.attack_flash = 0.0
	rival.attack_flash = 0.0

	player.set_mobile_move(Vector2.ZERO)
	player.set_button_defending(false)
	player.dash_timer = 0.0
	rival.dash_timer = 0.0

	_update_health()
	status_label.text = ""
	result_subtitle.text = ""
	result_subtitle.hide()

func _build_arena() -> void:
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(18, 12)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.075, 0.085, 0.13)
	floor_mat.metallic = 0.45
	floor_mat.roughness = 0.32
	floor_mesh.material_override = floor_mat
	add_child(floor_mesh)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.03, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.46, 0.62)
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -25, 0)
	light.light_energy = 1.4
	add_child(light)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 6.4, 10.5)
	camera.look_at_from_position(Vector3(0, 6.4, 10.5), Vector3(0, 1.0, 0), Vector3.UP)
	camera.current = true
	add_child(camera)
	for x in [-7.0, 7.0]:
		var pillar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.35, 3.0, 0.35)
		pillar.mesh = box
		pillar.position = Vector3(x, 1.5, -3.5)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.22, 0.12, 0.18)
		pillar.material_override = mat
		add_child(pillar)

func _make_fighter(label: String, tint: Color, spawn: Vector3, is_player: bool):
	var body = FighterScript.new()
	body.display_name = label
	body.fighter_color = tint
	body.is_player = is_player
	body.position = spawn
	add_child(body)
	return body

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var top := HBoxContainer.new()
	top.anchor_left = 0.04
	top.anchor_right = 0.96
	top.offset_top = 18
	top.offset_bottom = 70
	top.add_theme_constant_override("separation", 24)
	root.add_child(top)
	player_health_bar = _make_health_bar(Color(0.12, 0.55, 1.0))
	rival_health_bar = _make_health_bar(Color(0.95, 0.2, 0.3))
	top.add_child(player_health_bar)
	var timer := Label.new()
	timer.text = "99"
	timer.add_theme_font_size_override("font_size", 38)
	timer.add_theme_color_override("font_color", Color.WHITE)
	top.add_child(timer)
	top.add_child(rival_health_bar)
	status_label = Label.new()
	status_label.anchor_left = 0.25
	status_label.anchor_right = 0.75
	status_label.anchor_top = 0.14
	status_label.anchor_bottom = 0.14
	status_label.offset_bottom = 60
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 42)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(status_label)
	result_subtitle = Label.new()
	result_subtitle.anchor_left = 0.25
	result_subtitle.anchor_right = 0.75
	result_subtitle.anchor_top = 0.14
	result_subtitle.anchor_bottom = 0.14
	result_subtitle.offset_top = 60
	result_subtitle.offset_bottom = 100
	result_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_subtitle.add_theme_font_size_override("font_size", 24)
	result_subtitle.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(result_subtitle)
	result_subtitle.hide()
	var controls = ControlsScript.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(controls)
	controls.command.connect(_on_mobile_command)
	controls.move_vector.connect(_on_mobile_move)
	controls.defense_mode_changed.connect(_on_defense_mode_changed)
	status_label.text = ""

func _make_health_bar(tint: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(300, 24)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	fill.corner_radius_top_left = 5
	fill.corner_radius_top_right = 5
	fill.corner_radius_bottom_left = 5
	fill.corner_radius_bottom_right = 5
	bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.09, 0.14, 0.9)
	bar.add_theme_stylebox_override("background", bg)
	return bar

func _on_mobile_move(direction: Vector2) -> void:
	if is_instance_valid(player):
		player.set_mobile_move(direction)

func _on_mobile_command(command: String) -> void:
	if not is_instance_valid(player):
		return
	match command:
		"punch_left": player.perform_attack("punch_left")
		"punch_right": player.perform_attack("punch_right")
		"kick_left": player.perform_attack("kick_left")
		"kick_right": player.perform_attack("kick_right")
		"punch_pair": player.perform_attack("punch_pair")
		"kick_pair": player.perform_attack("kick_pair")
		"special": player.perform_attack("special")
		"grab": player.perform_attack("grab")
		"defend_on": player.set_button_defending(true)
		"defend_off": player.set_button_defending(false)
		"dash": player.start_dash()

func _on_player_attack(attack_name: String) -> void:
	if player.global_position.distance_to(rival.global_position) < 2.5:
		rival.take_hit(player.get_attack_damage(attack_name))

func _on_rival_attack(attack_name: String) -> void:
	if rival.global_position.distance_to(player.global_position) < 2.5:
		player.take_hit(rival.get_attack_damage(attack_name))

func _update_cpu(delta: float) -> void:
	var distance: float = rival.global_position.distance_to(player.global_position)
	if distance > 1.8:
		var direction: Vector3 = (player.global_position - rival.global_position).normalized()
		rival.position += Vector3(direction.x, 0, 0) * delta * 1.15
	elif rival.attack_cooldown <= 0.0 and not rival.is_defending:
		rival.perform_attack("punch_right")

func _update_health(_unused = null) -> void:
	if is_instance_valid(player) and is_instance_valid(rival):
		player_health_bar.value = player.health
		rival_health_bar.value = rival.health
		if player.health <= 0:
			_finish_round(false)
		elif rival.health <= 0:
			_finish_round(true)
func _on_defense_mode_changed(mode: String) -> void:
	defense_mode = mode
	player.set_defense_mode(mode)
	pass
func _finish_round(player_won: bool) -> void:
	if round_over:
		return
	round_over = true
	status_label.text = "VITÓRIA" if player_won else "DERROTA"
	result_subtitle.text = "Você venceu" if player_won else "Você perdeu"
	result_subtitle.show()
	round_timer = 5.0
