extends Control

signal command(action: String)
signal move_vector(direction: Vector2)
signal defense_mode_changed(mode: String)

var held_directions := {"up": false, "down": false, "left": false, "right": false}
var held_attacks := {"punch_left": false, "punch_right": false, "kick_left": false, "kick_right": false}
var combo_consumed := {"punch": false, "kick": false}
var defense_mode := "directional"
var attack_buttons := {}
var restart_button: Button

func _ready() -> void:
	_build_dpad()
	_build_attack_cluster()
	_build_extra_buttons()
	_build_defense_selector()

func _style_button(button: Button, color: Color, font_size := 18) -> void:
	button.custom_minimum_size = Vector2(76, 66)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = color.darkened(0.15)
	normal.border_color = color.lightened(0.45)
	normal.set_border_width_all(2)
	normal.corner_radius_top_left = 22
	normal.corner_radius_top_right = 22
	normal.corner_radius_bottom_left = 22
	normal.corner_radius_bottom_right = 22
	button.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate()
	pressed.bg_color = color.darkened(0.35)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover", normal)

func _add_button(parent: Control, text_value: String, pos: Vector2, color: Color, action: String, button_size := Vector2(76, 66)) -> Button:
	var button := Button.new()
	button.text = text_value
	button.position = pos
	button.custom_minimum_size = button_size
	button.size = size
	_style_button(button, color)
	parent.add_child(button)
	button.pressed.connect(func(): command.emit(action))
	return button

func _build_dpad() -> void:
	var base := Control.new()
	base.anchor_left = 0.025
	base.anchor_top = 0.68
	base.custom_minimum_size = Vector2(220, 210)
	add_child(base)
	_add_direction_button(base, "▲", Vector2(72, 0), "up")
	_add_direction_button(base, "◀", Vector2(0, 70), "left")
	_add_direction_button(base, "▼", Vector2(72, 140), "down")
	_add_direction_button(base, "▶", Vector2(144, 70), "right")

func _add_direction_button(parent: Control, glyph: String, pos: Vector2, direction: String) -> void:
	var button := Button.new()
	button.text = glyph
	button.position = pos
	button.custom_minimum_size = Vector2(70, 70)
	button.size = Vector2(70, 70)
	_style_button(button, Color(0.12, 0.16, 0.25), 26)
	parent.add_child(button)
	button.button_down.connect(func(): held_directions[direction] = true; _emit_move())
	button.button_up.connect(func(): held_directions[direction] = false; _emit_move())

func _build_attack_cluster() -> void:
	var cluster := Control.new()
	cluster.anchor_left = 1.0
	cluster.anchor_right = 1.0
	cluster.anchor_top = 0.56
	cluster.offset_left = -230
	cluster.offset_right = -12
	cluster.custom_minimum_size = Vector2(218, 210)
	add_child(cluster)
	# Positioning is provisional. The four functions and paired commands are the important part.
	attack_buttons["punch_left"] = _attack_button(cluster, "SOCO E", Vector2(0, 0), Color(0.12, 0.35, 0.8), "punch_left")
	attack_buttons["punch_right"] = _attack_button(cluster, "SOCO D", Vector2(112, 0), Color(0.38, 0.2, 0.75), "punch_right")
	attack_buttons["kick_left"] = _attack_button(cluster, "CHUTE E", Vector2(0, 76), Color(0.72, 0.18, 0.3), "kick_left")
	attack_buttons["kick_right"] = _attack_button(cluster, "CHUTE D", Vector2(112, 76), Color(0.72, 0.43, 0.08), "kick_right")

func _attack_button(parent: Control, label: String, pos: Vector2, color: Color, action: String) -> Button:
	var button := Button.new()
	button.text = label
	button.position = pos
	button.size = Vector2(104, 68)
	button.custom_minimum_size = Vector2(104, 68)
	_style_button(button, color, 15)
	parent.add_child(button)
	button.button_down.connect(func(): _attack_down(action))
	button.button_up.connect(func(): _attack_up(action))
	return button

func _attack_down(action: String) -> void:
	held_attacks[action] = true
	if action.begins_with("punch"):
		if held_attacks["punch_left"] and held_attacks["punch_right"] and not combo_consumed["punch"]:
			combo_consumed["punch"] = true
			command.emit("punch_pair")
	else:
		if held_attacks["kick_left"] and held_attacks["kick_right"] and not combo_consumed["kick"]:
			combo_consumed["kick"] = true
			command.emit("kick_pair")

func _attack_up(action: String) -> void:
	var is_pair_consumed: bool = bool(combo_consumed["punch"] if action.begins_with("punch") else combo_consumed["kick"])
	if not is_pair_consumed:
		command.emit(action)
	held_attacks[action] = false
	if action.begins_with("punch") and not held_attacks["punch_left"] and not held_attacks["punch_right"]:
		combo_consumed["punch"] = false
	if action.begins_with("kick") and not held_attacks["kick_left"] and not held_attacks["kick_right"]:
		combo_consumed["kick"] = false

func _build_extra_buttons() -> void:
	var extras := HBoxContainer.new()
	extras.anchor_left = 1.0
	extras.anchor_right = 1.0
	extras.anchor_top = 0.86
	extras.offset_left = -410
	extras.offset_right = -8
	extras.add_theme_constant_override("separation", 7)
	add_child(extras)
	_add_button(extras, "ESPECIAL", Vector2.ZERO, Color(0.48, 0.12, 0.78), "special", Vector2(94, 54))
	_add_button(extras, "AGARRÃO", Vector2.ZERO, Color(0.18, 0.2, 0.27), "grab", Vector2(94, 54))
	var defense_button := Button.new()
	defense_button.text = "DEFESA"
	defense_button.custom_minimum_size = Vector2(94, 54)
	_style_button(defense_button, Color(0.18, 0.27, 0.38), 15)
	extras.add_child(defense_button)
	defense_button.button_down.connect(func(): command.emit("defend_on"))
	defense_button.button_up.connect(func(): command.emit("defend_off"))
	_add_button(extras, "DASH", Vector2.ZERO, Color(0.12, 0.32, 0.3), "dash", Vector2(80, 54))

func _build_defense_selector() -> void:
	var selector := OptionButton.new()
	selector.anchor_left = 0.02
	selector.anchor_top = 0.05
	selector.add_item("Defesa: Direcional", 0)
	selector.add_item("Defesa: Botão", 1)
	selector.add_item("Defesa: Ambos", 2)
	selector.item_selected.connect(func(index: int):
		defense_mode = ["directional", "button", "both"][index]
		defense_mode_changed.emit(defense_mode)
	)
	add_child(selector)

func _emit_move() -> void:
	var x := float(held_directions["right"]) - float(held_directions["left"])
	var y := float(held_directions["down"]) - float(held_directions["up"])
	move_vector.emit(Vector2(x, y))
