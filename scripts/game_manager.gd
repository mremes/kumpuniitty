extends Node
## Manages the drawing UI and object spawning

const DrawingCanvasScene = preload("res://scenes/drawing_canvas.tscn")

var object_spawner: Node3D
var camera: Camera3D
var current_canvas: Control = null

func _ready() -> void:
	# Get references
	camera = get_node("../Camera3D")

	# Create object spawner
	object_spawner = Node3D.new()
	object_spawner.name = "ObjectSpawner"
	object_spawner.set_script(load("res://scripts/object_spawner.gd"))
	get_parent().add_child(object_spawner)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		# Press D key to open drawing canvas
		if event.keycode == KEY_TAB and current_canvas == null:
			_open_drawing_canvas()

func _open_drawing_canvas() -> void:
	current_canvas = DrawingCanvasScene.instantiate()

	# Connect signals
	current_canvas.drawing_recognized.connect(_on_drawing_recognized)
	current_canvas.canvas_closed.connect(_on_canvas_closed)

	# Connect close button
	var close_btn = current_canvas.get_node("CloseButton")
	if close_btn:
		close_btn.pressed.connect(_on_close_pressed)

	# Add to scene
	get_tree().root.add_child(current_canvas)

	# Notify camera
	if camera:
		camera.set_ui_open(true)

func _on_drawing_recognized(object_type: String, confidence: float) -> void:
	print("Recognized: ", object_type, " with confidence: ", confidence)
	object_spawner.spawn_object(object_type)

func _on_canvas_closed() -> void:
	current_canvas = null
	if camera:
		camera.set_ui_open(false)

func _on_close_pressed() -> void:
	if current_canvas:
		current_canvas.queue_free()
		current_canvas = null
	if camera:
		camera.set_ui_open(false)
