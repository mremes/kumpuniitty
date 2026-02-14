extends Control
## Drawing canvas that captures user drawings and identifies what was drawn

signal drawing_recognized(object_type: String, confidence: float)
signal canvas_closed

@export var brush_size: float = 4.0
@export var brush_color: Color = Color.BLACK

var is_drawing: bool = false
var current_stroke: Array[Vector2] = []
var all_strokes: Array = []  # Array of strokes, each stroke is Array[Vector2]
var canvas_texture: ImageTexture
var canvas_image: Image

@onready var canvas_rect: ColorRect = $CanvasRect
@onready var clear_button: Button = $ClearButton
@onready var done_button: Button = $DoneButton
@onready var label: Label = $Label

func _ready() -> void:
	# Create canvas image
	var size = Vector2i(400, 400)
	canvas_image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	canvas_image.fill(Color.WHITE)
	canvas_texture = ImageTexture.create_from_image(canvas_image)

	# Apply texture to canvas
	var style = StyleBoxTexture.new()
	style.texture = canvas_texture
	canvas_rect.add_theme_stylebox_override("panel", style)

	clear_button.pressed.connect(_on_clear_pressed)
	done_button.pressed.connect(_on_done_pressed)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_drawing = true
				current_stroke = []
				_add_point(event.position)
			else:
				is_drawing = false
				if current_stroke.size() > 0:
					all_strokes.append(current_stroke.duplicate())
				current_stroke = []

	elif event is InputEventMouseMotion and is_drawing:
		_add_point(event.position)

func _add_point(pos: Vector2) -> void:
	# Convert to canvas local position
	var canvas_pos = pos - canvas_rect.position

	# Check if within canvas bounds
	if canvas_pos.x >= 0 and canvas_pos.x < canvas_rect.size.x and \
	   canvas_pos.y >= 0 and canvas_pos.y < canvas_rect.size.y:
		current_stroke.append(canvas_pos)
		_draw_point(canvas_pos)

		# Draw line from previous point
		if current_stroke.size() > 1:
			_draw_line(current_stroke[-2], current_stroke[-1])

func _draw_point(pos: Vector2) -> void:
	var img_pos = Vector2i(pos)
	var radius = int(brush_size)

	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if x * x + y * y <= radius * radius:
				var px = img_pos.x + x
				var py = img_pos.y + y
				if px >= 0 and px < canvas_image.get_width() and \
				   py >= 0 and py < canvas_image.get_height():
					canvas_image.set_pixel(px, py, brush_color)

	canvas_texture.update(canvas_image)

func _draw_line(from: Vector2, to: Vector2) -> void:
	var distance = from.distance_to(to)
	var steps = int(distance / 2) + 1

	for i in range(steps):
		var t = float(i) / float(steps)
		var point = from.lerp(to, t)
		_draw_point(point)

func _on_clear_pressed() -> void:
	canvas_image.fill(Color.WHITE)
	canvas_texture.update(canvas_image)
	all_strokes.clear()
	current_stroke.clear()
	label.text = "Draw something!"

func _on_done_pressed() -> void:
	if all_strokes.size() == 0:
		label.text = "Draw something first!"
		return

	var result = _identify_drawing()
	label.text = "Detected: " + result.type + " (" + str(int(result.confidence * 100)) + "%)"

	drawing_recognized.emit(result.type, result.confidence)

	# Close after short delay
	await get_tree().create_timer(1.0).timeout
	canvas_closed.emit()
	queue_free()

func _identify_drawing() -> Dictionary:
	# Analyze the drawing based on stroke patterns
	var bounds = _get_bounds()
	var aspect_ratio = bounds.size.x / max(bounds.size.y, 1.0)
	var stroke_count = all_strokes.size()
	var total_points = 0
	var is_closed = false
	var has_vertical = false
	var has_horizontal = false

	for stroke in all_strokes:
		total_points += stroke.size()
		if stroke.size() > 2:
			# Check if stroke is closed (circle-like)
			var start = stroke[0]
			var end = stroke[-1]
			if start.distance_to(end) < 30:
				is_closed = true

			# Check for vertical/horizontal strokes
			var stroke_bounds = _get_stroke_bounds(stroke)
			if stroke_bounds.size.y > stroke_bounds.size.x * 2:
				has_vertical = true
			if stroke_bounds.size.x > stroke_bounds.size.y * 2:
				has_horizontal = true

	# Calculate circularity
	var circularity = _calculate_circularity()

	# Identify based on features
	if circularity > 0.7 and is_closed:
		# Circle-like shape
		if aspect_ratio > 1.3:
			return {"type": "cloud", "confidence": 0.75}
		else:
			return {"type": "sun", "confidence": 0.85}

	elif has_vertical and stroke_count <= 3:
		if has_horizontal or stroke_count > 1:
			return {"type": "tree", "confidence": 0.8}
		else:
			return {"type": "flower", "confidence": 0.7}

	elif aspect_ratio > 2.0 and has_horizontal:
		return {"type": "bird", "confidence": 0.65}

	elif stroke_count >= 3 and _has_triangle_shape():
		return {"type": "mountain", "confidence": 0.75}

	elif bounds.size.x > bounds.size.y * 1.5:
		return {"type": "rock", "confidence": 0.6}

	elif _has_star_shape():
		return {"type": "star", "confidence": 0.7}

	else:
		# Default guesses based on simple features
		if is_closed:
			return {"type": "bush", "confidence": 0.5}
		elif has_vertical:
			return {"type": "tree", "confidence": 0.5}
		else:
			return {"type": "rock", "confidence": 0.4}

func _get_bounds() -> Rect2:
	var min_pos = Vector2(INF, INF)
	var max_pos = Vector2(-INF, -INF)

	for stroke in all_strokes:
		for point in stroke:
			min_pos.x = min(min_pos.x, point.x)
			min_pos.y = min(min_pos.y, point.y)
			max_pos.x = max(max_pos.x, point.x)
			max_pos.y = max(max_pos.y, point.y)

	if min_pos.x == INF:
		return Rect2(0, 0, 1, 1)

	return Rect2(min_pos, max_pos - min_pos)

func _get_stroke_bounds(stroke: Array) -> Rect2:
	var min_pos = Vector2(INF, INF)
	var max_pos = Vector2(-INF, -INF)

	for point in stroke:
		min_pos.x = min(min_pos.x, point.x)
		min_pos.y = min(min_pos.y, point.y)
		max_pos.x = max(max_pos.x, point.x)
		max_pos.y = max(max_pos.y, point.y)

	return Rect2(min_pos, max_pos - min_pos)

func _calculate_circularity() -> float:
	if all_strokes.size() == 0:
		return 0.0

	var bounds = _get_bounds()
	var center = bounds.position + bounds.size / 2
	var avg_radius = (bounds.size.x + bounds.size.y) / 4

	if avg_radius < 10:
		return 0.0

	var variance_sum = 0.0
	var point_count = 0

	for stroke in all_strokes:
		for point in stroke:
			var dist = point.distance_to(center)
			var diff = abs(dist - avg_radius) / avg_radius
			variance_sum += diff
			point_count += 1

	if point_count == 0:
		return 0.0

	var avg_variance = variance_sum / point_count
	return clamp(1.0 - avg_variance, 0.0, 1.0)

func _has_triangle_shape() -> bool:
	var bounds = _get_bounds()
	var top_points = 0
	var bottom_points = 0
	var mid_y = bounds.position.y + bounds.size.y / 2

	for stroke in all_strokes:
		for point in stroke:
			if point.y < mid_y:
				top_points += 1
			else:
				bottom_points += 1

	# Triangle has fewer points at top (peak)
	return top_points < bottom_points * 0.7

func _has_star_shape() -> bool:
	# Check for multiple direction changes (spiky)
	var direction_changes = 0

	for stroke in all_strokes:
		if stroke.size() < 3:
			continue

		for i in range(2, stroke.size()):
			var prev_dir = (stroke[i-1] - stroke[i-2]).normalized()
			var curr_dir = (stroke[i] - stroke[i-1]).normalized()
			var angle_diff = abs(prev_dir.angle_to(curr_dir))
			if angle_diff > PI / 4:  # 45 degrees
				direction_changes += 1

	return direction_changes >= 5
