extends Node3D

signal attack_started(attack_name: String)
signal health_changed(value: float)

var display_name := "FIGHTER"
var fighter_color := Color.DODGER_BLUE
var is_player := false
var opponent: Node3D
var health := 100.0
var attack_cooldown := 0.0
var attack_flash := 0.0
var mobile_move := Vector2.ZERO
var button_defending := false
var defense_mode := "directional"
var is_defending := false
var dash_timer := 0.0
var facing_sign := 1.0
var vertical_velocity := 0.0
var is_jumping := false
var jump_forward_speed := 0.0
var jump_backward_speed := 0.0
const JUMP_FORCE := 7.5
const GRAVITY := 20.0

func _ready() -> void:
	var capsule := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	capsule.mesh = mesh
	capsule.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = fighter_color
	material.metallic = 0.22
	material.roughness = 0.38
	capsule.material_override = material
	add_child(capsule)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.3
	head_mesh.height = 0.6
	head.mesh = head_mesh
	head.position.y = 1.95
	head.material_override = material
	add_child(head)

func _process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	attack_flash = maxf(0.0, attack_flash - delta)
	dash_timer = maxf(0.0, dash_timer - delta)

	if is_jumping:
		vertical_velocity -= GRAVITY * delta
		position.y += vertical_velocity * delta
		position.x += jump_forward_speed * delta
		position.x = clampf(position.x, -7.5, 7.5)

		if position.y <= 0.0:
			position.y = 0.0
			vertical_velocity = 0.0
			is_jumping = false
			jump_forward_speed = 0.0
	var move := mobile_move
	if is_jumping:
		move.y = 0.0
	if is_player:
		move.x += Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
		if not is_jumping:
			move.y += Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
		if Input.is_action_just_pressed("punch_left"):
			perform_attack("punch_left")
		if Input.is_action_just_pressed("punch_right"):
			perform_attack("punch_right")
		if Input.is_action_just_pressed("kick_left"):
			perform_attack("kick_left")
		if Input.is_action_just_pressed("kick_right"):
			perform_attack("kick_right")
		var directional_defense := move.x * facing_sign < -0.45
		is_defending = button_defending if defense_mode == "button" else directional_defense if defense_mode == "directional" else (button_defending or directional_defense)
		if dash_timer > 0.0:
			move.x = facing_sign * 1.8
		if not is_jumping:
			position += Vector3(move.x, 0, move.y).normalized() * delta * (4.2 if dash_timer <= 0.0 else 8.0)
			position.x = clampf(position.x, -7.5, 7.5)
			position.z = clampf(position.z, -4.0, 4.0)

	_resolve_fighter_overlap()

func _resolve_fighter_overlap() -> void:
	if not is_player or not is_instance_valid(opponent):
		return

	var offset := Vector2(
		global_position.x - opponent.global_position.x,
		global_position.z - opponent.global_position.z
	)
	var distance := offset.length()
	var minimum_separation := 0.95

	if distance >= minimum_separation:
		return

	var direction := offset.normalized()
	if distance < 0.001:
		direction = Vector2(-1.0, 0.0)

	var correction := direction * ((minimum_separation - distance) * 0.5)
	var own_position := global_position
	var opponent_position := opponent.global_position

	own_position.x = clampf(own_position.x + correction.x, -7.5, 7.5)
	own_position.z = clampf(own_position.z + correction.y, -4.0, 4.0)
	opponent_position.x = clampf(opponent_position.x - correction.x, -7.5, 7.5)
	opponent_position.z = clampf(opponent_position.z - correction.y, -4.0, 4.0)

	global_position = own_position
	opponent.global_position = opponent_position

func set_mobile_move(value: Vector2) -> void:
	var was_up := mobile_move.y < -0.5
	var is_up := value.y < -0.5
	mobile_move = value
	if is_player and is_up and not was_up and not is_jumping:
		start_jump(value.x)

func start_jump(horizontal_direction: float = 0.0) -> void:
	if is_jumping:
		return
	is_jumping = true
	vertical_velocity = JUMP_FORCE
	jump_forward_speed = signf(horizontal_direction) * 4.0 if absf(horizontal_direction) > 0.5 else 0.0

func set_defense_mode(mode: String) -> void:
	defense_mode = mode

func set_button_defending(value: bool) -> void:
	button_defending = value

func face_toward(target: Vector3) -> void:
	facing_sign = 1.0 if target.x >= global_position.x else -1.0

func perform_attack(attack_name: String) -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.34 if attack_name.ends_with("pair") else 0.25
	attack_flash = 0.12
	attack_started.emit(attack_name)

func get_attack_damage(attack_name: String) -> float:
	match attack_name:
		"punch_left", "punch_right": return 7.0
		"kick_left", "kick_right": return 9.0
		"punch_pair": return 14.0
		"kick_pair": return 17.0
		"special": return 22.0
		"grab": return 16.0
	return 5.0

func take_hit(amount: float) -> void:
	if is_defending:
		amount *= 0.2
	health = maxf(0.0, health - amount)
	health_changed.emit(health)

func start_dash() -> void:
	dash_timer = 0.16
