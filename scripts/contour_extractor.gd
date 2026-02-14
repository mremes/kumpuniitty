extends Node3D
## Extracts contours from a black and white image and creates 3D line geometry

@export var texture_path: String = "res://textures/rose.png"
@export var model_scale: float = 5.0
@export var line_thickness: float = 0.05
@export var spawn_position: Vector3 = Vector3(5, 0, 5)
@export var extrude_depth: float = 0.1  # Slight 3D depth
@export var crop_bottom: float = 0.4  # Remove bottom 40% (stem)

# Hill parameters
var hill_height: float = 8.0
var hill_scale: float = 0.02

var mesh_instance: MeshInstance3D

func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	create_contour_model()

func create_contour_model() -> void:
	if not ResourceLoader.exists(texture_path):
		push_error("Texture not found: ", texture_path)
		return

	var texture = load(texture_path) as Texture2D
	if texture == null:
		push_error("Failed to load texture")
		return

	var image = texture.get_image()
	if image == null:
		push_error("Failed to get image from texture")
		return

	print("Image size: ", image.get_width(), "x", image.get_height())

	# Extract contour points from the image
	var contour_points = extract_contours(image)
	print("Found ", contour_points.size(), " contour points")

	if contour_points.size() < 10:
		push_error("Not enough contour points found")
		return

	# Create 3D mesh from contours
	var root = Node3D.new()
	root.name = "ContourModel"

	# Create line segments for the contours
	var line_mesh = create_line_mesh(contour_points, image.get_width(), image.get_height())
	root.add_child(line_mesh)

	# Position on terrain (on the ground)
	var pos = spawn_position
	pos.y = _get_hill_height(pos.x, pos.z)
	root.position = pos

	add_child(root)

	# Animate spawn
	var original_scale = root.scale
	root.scale = Vector3.ZERO

	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property(root, "scale", original_scale, 0.8)

	# Add gentle rotation
	var script = GDScript.new()
	script.source_code = """
extends Node3D
var time = 0.0
func _process(delta):
	time += delta
	rotation.y = sin(time * 0.3) * 0.2
"""
	script.reload()
	root.set_script(script)

	print("Created contour model at: ", pos)

func extract_contours(image: Image) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var width = image.get_width()
	var height = image.get_height()

	# Sample step (don't check every pixel for performance)
	var step = max(1, min(width, height) / 200)

	# Only scan top portion (remove stem at bottom)
	var max_y = int(height * (1.0 - crop_bottom))

	# Find dark pixels (the lines in the drawing)
	for y in range(0, max_y, step):
		for x in range(0, width, step):
			var pixel = image.get_pixel(x, y)
			var brightness = (pixel.r + pixel.g + pixel.b) / 3.0

			# Check if this is a dark pixel (part of the line art)
			if brightness < 0.3:  # Dark threshold
				# Check if it's an edge (has a light neighbor)
				if is_edge_pixel(image, x, y, step):
					points.append(Vector2(x, y))

	return points

func is_edge_pixel(image: Image, x: int, y: int, step: int) -> bool:
	var width = image.get_width()
	var height = image.get_height()

	# Check neighbors
	var neighbors = [
		Vector2i(x - step, y),
		Vector2i(x + step, y),
		Vector2i(x, y - step),
		Vector2i(x, y + step),
	]

	for n in neighbors:
		if n.x >= 0 and n.x < width and n.y >= 0 and n.y < height:
			var pixel = image.get_pixel(n.x, n.y)
			var brightness = (pixel.r + pixel.g + pixel.b) / 3.0
			if brightness > 0.7:  # Has a light neighbor = edge
				return true

	return false

func create_line_mesh(points: Array[Vector2], img_width: int, img_height: int) -> MeshInstance3D:
	var mesh_inst = MeshInstance3D.new()
	var immediate_mesh = ImmediateMesh.new()

	# Material for the lines
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 1.0, 1.0)  # White
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Convert 2D points to 3D and create tubes/cylinders for each point cluster
	var scale_x = model_scale / img_width
	var scale_y = model_scale / img_height
	var center_x = img_width / 2.0
	var center_y = img_height / 2.0

	# Group nearby points into strokes
	var strokes = group_points_into_strokes(points)

	# Create an ArrayMesh with cylinders for line segments
	var array_mesh = ArrayMesh.new()
	var surface_tool = SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	for stroke in strokes:
		if stroke.size() < 2:
			continue

		for i in range(stroke.size() - 1):
			var p1 = stroke[i]
			var p2 = stroke[i + 1]

			# Convert to 3D coordinates (flip Y, center at origin)
			var pos1 = Vector3(
				(p1.x - center_x) * scale_x,
				(center_y - p1.y) * scale_y,  # Flip Y
				0
			)
			var pos2 = Vector3(
				(p2.x - center_x) * scale_x,
				(center_y - p2.y) * scale_y,
				0
			)

			# Add a tube segment between points
			add_tube_segment(surface_tool, pos1, pos2, line_thickness)

	surface_tool.generate_normals()
	array_mesh = surface_tool.commit()

	mesh_inst.mesh = array_mesh
	mesh_inst.material_override = material

	return mesh_inst

func group_points_into_strokes(points: Array[Vector2]) -> Array:
	var strokes = []
	var used = {}
	var max_gap = 15.0  # Maximum distance between points in same stroke

	for i in range(points.size()):
		if used.has(i):
			continue

		var stroke: Array[Vector2] = []
		var current = points[i]
		stroke.append(current)
		used[i] = true

		# Find connected points
		var found = true
		while found:
			found = false
			var best_idx = -1
			var best_dist = max_gap

			for j in range(points.size()):
				if used.has(j):
					continue

				var dist = current.distance_to(points[j])
				if dist < best_dist:
					best_dist = dist
					best_idx = j

			if best_idx >= 0:
				current = points[best_idx]
				stroke.append(current)
				used[best_idx] = true
				found = true

		if stroke.size() >= 2:
			strokes.append(stroke)

	return strokes

func add_tube_segment(st: SurfaceTool, from: Vector3, to: Vector3, radius: float) -> void:
	var direction = (to - from).normalized()
	var length = from.distance_to(to)

	if length < 0.001:
		return

	# Find perpendicular vectors
	var up = Vector3.UP
	if abs(direction.dot(up)) > 0.9:
		up = Vector3.RIGHT

	var right = direction.cross(up).normalized() * radius
	var forward = direction.cross(right).normalized() * radius

	var segments = 4  # Simplified tube (square cross-section for performance)

	for i in range(segments):
		var angle1 = i * TAU / segments
		var angle2 = (i + 1) * TAU / segments

		var offset1 = right * cos(angle1) + forward * sin(angle1)
		var offset2 = right * cos(angle2) + forward * sin(angle2)

		var v1 = from + offset1
		var v2 = from + offset2
		var v3 = to + offset1
		var v4 = to + offset2

		# Triangle 1
		st.add_vertex(v1)
		st.add_vertex(v2)
		st.add_vertex(v3)

		# Triangle 2
		st.add_vertex(v2)
		st.add_vertex(v4)
		st.add_vertex(v3)

func _get_hill_height(x: float, z: float) -> float:
	var height = 0.0
	height += sin(x * hill_scale * 0.5) * cos(z * hill_scale * 0.4) * hill_height
	height += sin(x * hill_scale * 0.3 + 1.0) * cos(z * hill_scale * 0.6 + 0.5) * hill_height * 0.6
	height += sin(x * hill_scale * 1.2 + 2.0) * cos(z * hill_scale * 0.8 + 1.0) * hill_height * 0.3
	height += sin(x * hill_scale * 2.5) * cos(z * hill_scale * 2.0) * hill_height * 0.1
	height += hill_height * 0.5
	return height
