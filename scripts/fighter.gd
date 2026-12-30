extends Node3D

signal attack_started(attack_name: String)
signal health_changed(value: float)

var display_name := "FIGHTER"
var fighter_color := Color.DODGER_BLUE
var is_player := false
var health := 100.0
var attack_cooldown := 0.0
var attack_flash := 0.0
var mobile_move := Vector2.ZERO
var button_defending := false
var defense_mode := "directional"
var is_defending := false
var dash_timer := 0.0
var facing_sign := 1.0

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
	var move := mobile_move
	if is_player:
		move.x += Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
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
		position += Vector3(move.x, 0, move.y).normalized() * delta * (4.2 if dash_timer <= 0.0 else 8.0)
		position.x = clampf(position.x, -7.5, 7.5)
		position.z = clampf(position.z, -4.0, 4.0)

func set_mobile_move(value: Vector2) -> void:
	mobile_move = value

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
