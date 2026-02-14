extends Camera3D

@export var move_speed: float = 5.0
@export var look_speed: float = 0.003
@export var zoom_speed: float = 2.0

var _mouse_captured: bool = false
var _rotation_x: float = -0.3
var _rotation_y: float = 0.0
var _ui_open: bool = false

func _ready() -> void:
	rotation.x = _rotation_x

func set_ui_open(is_open: bool) -> void:
	_ui_open = is_open
	if is_open:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_mouse_captured = false

func _input(event: InputEvent) -> void:
	if _ui_open:
		return

	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if _mouse_captured:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				_mouse_captured = false

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			_mouse_captured = true

		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			translate_object_local(Vector3(0, 0, -zoom_speed))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			translate_object_local(Vector3(0, 0, zoom_speed))

	if event is InputEventMouseMotion and _mouse_captured:
		_rotation_y -= event.relative.x * look_speed
		_rotation_x -= event.relative.y * look_speed
		_rotation_x = clamp(_rotation_x, -PI/2 + 0.1, PI/2 - 0.1)
		rotation = Vector3(_rotation_x, _rotation_y, 0)

func _process(delta: float) -> void:
	if _ui_open:
		return

	var input_dir = Vector3.ZERO

	if Input.is_key_pressed(KEY_W):
		input_dir.z -= 1
	if Input.is_key_pressed(KEY_S):
		input_dir.z += 1
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1
	if Input.is_key_pressed(KEY_Q):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_E):
		input_dir.y += 1

	var speed = move_speed
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= 2.5

	if input_dir != Vector3.ZERO:
		input_dir = input_dir.normalized()
		translate_object_local(input_dir * speed * delta)
