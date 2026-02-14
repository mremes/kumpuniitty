extends Node3D
## Spawns 3D objects on the terrain based on recognized drawings

# Hill parameters (must match terrain)
var hill_height: float = 8.0
var hill_scale: float = 0.02

var spawned_objects: Array[Node3D] = []

func spawn_object(object_type: String, spawn_pos: Vector3 = Vector3.ZERO) -> void:
	var obj: Node3D

	match object_type:
		"sun":
			obj = _create_sun()
		"tree":
			obj = _create_tree()
		"flower":
			obj = _create_flower()
		"rose":
			obj = _create_rose()
		"cloud":
			obj = _create_cloud()
		"mountain":
			obj = _create_mountain()
		"bird":
			obj = _create_bird()
		"rock":
			obj = _create_rock()
		"bush":
			obj = _create_bush()
		"star":
			obj = _create_star()
		_:
			obj = _create_rock()  # Default

	if obj:
		# Position the object
		if spawn_pos == Vector3.ZERO:
			spawn_pos = _get_random_spawn_position()

		obj.position = spawn_pos
		add_child(obj)
		spawned_objects.append(obj)

		# Animate spawn
		_animate_spawn(obj)

func _get_random_spawn_position() -> Vector3:
	var rng = RandomNumberGenerator.new()
	rng.randomize()

	var x = rng.randf_range(-40, 40)
	var z = rng.randf_range(-40, 40)
	var y = _get_hill_height(x, z)

	return Vector3(x, y, z)

func _get_hill_height(x: float, z: float) -> float:
	var height = 0.0
	height += sin(x * hill_scale * 0.5) * cos(z * hill_scale * 0.4) * hill_height
	height += sin(x * hill_scale * 0.3 + 1.0) * cos(z * hill_scale * 0.6 + 0.5) * hill_height * 0.6
	height += sin(x * hill_scale * 1.2 + 2.0) * cos(z * hill_scale * 0.8 + 1.0) * hill_height * 0.3
	height += sin(x * hill_scale * 2.5) * cos(z * hill_scale * 2.0) * hill_height * 0.1
	height += hill_height * 0.5
	return height

func _animate_spawn(obj: Node3D) -> void:
	var original_scale = obj.scale
	obj.scale = Vector3.ZERO

	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property(obj, "scale", original_scale, 0.8)

func _create_sun() -> Node3D:
	var sun = Node3D.new()
	sun.name = "Sun"

	# Sun sphere
	var sphere = MeshInstance3D.new()
	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = 3.0
	sphere_mesh.height = 6.0
	sphere.mesh = sphere_mesh

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.1)
	mat.emission_energy_multiplier = 2.0
	sphere.material_override = mat

	sun.add_child(sphere)

	# Sun rays
	for i in range(8):
		var ray = MeshInstance3D.new()
		var ray_mesh = BoxMesh.new()
		ray_mesh.size = Vector3(0.5, 4.0, 0.5)
		ray.mesh = ray_mesh
		ray.material_override = mat

		var angle = i * TAU / 8
		ray.position = Vector3(cos(angle) * 5, sin(angle) * 5, 0)
		ray.rotation.z = angle - PI/2

		sun.add_child(ray)

	# Position sun high in sky
	sun.position.y = 30

	# Add script for rotation
	var script = GDScript.new()
	script.source_code = """
extends Node3D
func _process(delta):
	rotate_z(delta * 0.2)
"""
	script.reload()
	sun.set_script(script)

	return sun

func _create_tree() -> Node3D:
	var tree = Node3D.new()
	tree.name = "Tree"

	# Trunk
	var trunk = MeshInstance3D.new()
	var trunk_mesh = CylinderMesh.new()
	trunk_mesh.top_radius = 0.3
	trunk_mesh.bottom_radius = 0.5
	trunk_mesh.height = 3.0
	trunk.mesh = trunk_mesh

	var trunk_mat = StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.4, 0.25, 0.1)
	trunk.material_override = trunk_mat
	trunk.position.y = 1.5

	tree.add_child(trunk)

	# Foliage (multiple spheres)
	var foliage_mat = StandardMaterial3D.new()
	foliage_mat.albedo_color = Color(0.2, 0.5, 0.15)

	for i in range(3):
		var foliage = MeshInstance3D.new()
		var foliage_mesh = SphereMesh.new()
		foliage_mesh.radius = 1.5 - i * 0.3
		foliage_mesh.height = 3.0 - i * 0.6
		foliage.mesh = foliage_mesh
		foliage.material_override = foliage_mat
		foliage.position.y = 3.5 + i * 1.2

		tree.add_child(foliage)

	return tree

func _create_flower() -> Node3D:
	var flower = Node3D.new()
	flower.name = "Flower"

	# Stem
	var stem = MeshInstance3D.new()
	var stem_mesh = CylinderMesh.new()
	stem_mesh.top_radius = 0.05
	stem_mesh.bottom_radius = 0.08
	stem_mesh.height = 1.0
	stem.mesh = stem_mesh

	var stem_mat = StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.2, 0.5, 0.1)
	stem.material_override = stem_mat
	stem.position.y = 0.5

	flower.add_child(stem)

	# Petals
	var petal_colors = [
		Color(1.0, 0.3, 0.4),
		Color(1.0, 0.6, 0.2),
		Color(0.9, 0.3, 0.8),
		Color(1.0, 1.0, 0.3),
	]
	var petal_color = petal_colors[randi() % petal_colors.size()]

	var petal_mat = StandardMaterial3D.new()
	petal_mat.albedo_color = petal_color

	for i in range(6):
		var petal = MeshInstance3D.new()
		var petal_mesh = SphereMesh.new()
		petal_mesh.radius = 0.2
		petal_mesh.height = 0.3
		petal.mesh = petal_mesh
		petal.material_override = petal_mat

		var angle = i * TAU / 6
		petal.position = Vector3(cos(angle) * 0.25, 1.1, sin(angle) * 0.25)

		flower.add_child(petal)

	# Center
	var center = MeshInstance3D.new()
	var center_mesh = SphereMesh.new()
	center_mesh.radius = 0.15
	center_mesh.height = 0.3
	center.mesh = center_mesh

	var center_mat = StandardMaterial3D.new()
	center_mat.albedo_color = Color(1.0, 0.8, 0.1)
	center.material_override = center_mat
	center.position.y = 1.1

	flower.add_child(center)

	# Add gentle sway animation
	var script = GDScript.new()
	script.source_code = """
extends Node3D
var time = 0.0
func _process(delta):
	time += delta
	rotation.x = sin(time * 2) * 0.1
	rotation.z = cos(time * 1.5) * 0.1
"""
	script.reload()
	flower.set_script(script)

	return flower

func _create_rose() -> Node3D:
	var rose = Node3D.new()
	rose.name = "Rose"

	# Stem
	var stem = MeshInstance3D.new()
	var stem_mesh = CylinderMesh.new()
	stem_mesh.top_radius = 0.04
	stem_mesh.bottom_radius = 0.06
	stem_mesh.height = 1.5
	stem.mesh = stem_mesh

	var stem_mat = StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.15, 0.4, 0.1)
	stem.material_override = stem_mat
	stem.position.y = 0.75

	rose.add_child(stem)

	# Leaves on stem
	var leaf_mat = StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.2, 0.5, 0.15)

	for i in range(2):
		var leaf = MeshInstance3D.new()
		var leaf_mesh = SphereMesh.new()
		leaf_mesh.radius = 0.15
		leaf_mesh.height = 0.08
		leaf.mesh = leaf_mesh
		leaf.material_override = leaf_mat
		leaf.scale = Vector3(1.5, 0.3, 1.0)

		var side = -1 if i == 0 else 1
		leaf.position = Vector3(side * 0.15, 0.5 + i * 0.3, 0)
		leaf.rotation.z = side * 0.5

		rose.add_child(leaf)

	# Rose bloom - multiple layers of petals
	var petal_mat = StandardMaterial3D.new()
	petal_mat.albedo_color = Color(0.85, 0.1, 0.2)  # Deep red

	# Inner petals (tighter, more vertical)
	for i in range(5):
		var petal = MeshInstance3D.new()
		var petal_mesh = SphereMesh.new()
		petal_mesh.radius = 0.12
		petal_mesh.height = 0.2
		petal.mesh = petal_mesh
		petal.material_override = petal_mat
		petal.scale = Vector3(0.8, 1.2, 0.4)

		var angle = i * TAU / 5
		petal.position = Vector3(cos(angle) * 0.08, 1.55, sin(angle) * 0.08)
		petal.rotation.x = -0.3
		petal.rotation.y = angle

		rose.add_child(petal)

	# Middle petals
	for i in range(7):
		var petal = MeshInstance3D.new()
		var petal_mesh = SphereMesh.new()
		petal_mesh.radius = 0.15
		petal_mesh.height = 0.18
		petal.mesh = petal_mesh
		petal.material_override = petal_mat
		petal.scale = Vector3(1.0, 1.0, 0.5)

		var angle = i * TAU / 7 + 0.2
		petal.position = Vector3(cos(angle) * 0.18, 1.5, sin(angle) * 0.18)
		petal.rotation.x = -0.5
		petal.rotation.y = angle

		rose.add_child(petal)

	# Outer petals (more open)
	for i in range(9):
		var petal = MeshInstance3D.new()
		var petal_mesh = SphereMesh.new()
		petal_mesh.radius = 0.18
		petal_mesh.height = 0.15
		petal.mesh = petal_mesh
		petal.material_override = petal_mat
		petal.scale = Vector3(1.2, 0.8, 0.5)

		var angle = i * TAU / 9 + 0.1
		petal.position = Vector3(cos(angle) * 0.28, 1.45, sin(angle) * 0.28)
		petal.rotation.x = -0.8
		petal.rotation.y = angle

		rose.add_child(petal)

	# Gentle sway animation
	var script = GDScript.new()
	script.source_code = """
extends Node3D
var time = 0.0
func _process(delta):
	time += delta
	rotation.x = sin(time * 1.5) * 0.05
	rotation.z = cos(time * 1.2) * 0.05
"""
	script.reload()
	rose.set_script(script)

	return rose

func _create_cloud() -> Node3D:
	var cloud = Node3D.new()
	cloud.name = "Cloud"

	var cloud_mat = StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.9)
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Multiple overlapping spheres
	var positions = [
		Vector3(0, 0, 0),
		Vector3(1.5, 0.3, 0),
		Vector3(-1.2, 0.2, 0),
		Vector3(0.5, 0.5, 0.3),
		Vector3(-0.5, 0.4, -0.3),
	]

	for pos in positions:
		var puff = MeshInstance3D.new()
		var puff_mesh = SphereMesh.new()
		puff_mesh.radius = 1.0 + randf() * 0.5
		puff_mesh.height = puff_mesh.radius * 2
		puff.mesh = puff_mesh
		puff.material_override = cloud_mat
		puff.position = pos

		cloud.add_child(puff)

	# Float high and drift
	cloud.position.y = 20

	var script = GDScript.new()
	script.source_code = """
extends Node3D
var start_x = 0.0
func _ready():
	start_x = position.x
func _process(delta):
	position.x += delta * 0.5
	if position.x > start_x + 80:
		position.x = start_x - 80
	position.y += sin(Time.get_ticks_msec() * 0.001) * delta * 0.2
"""
	script.reload()
	cloud.set_script(script)

	return cloud

func _create_mountain() -> Node3D:
	var mountain = Node3D.new()
	mountain.name = "Mountain"

	# Main peak
	var peak = MeshInstance3D.new()
	var peak_mesh = CylinderMesh.new()
	peak_mesh.top_radius = 0.5
	peak_mesh.bottom_radius = 8.0
	peak_mesh.height = 12.0
	peak.mesh = peak_mesh

	var rock_mat = StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.4, 0.35, 0.3)
	peak.material_override = rock_mat
	peak.position.y = 6

	mountain.add_child(peak)

	# Snow cap
	var snow = MeshInstance3D.new()
	var snow_mesh = CylinderMesh.new()
	snow_mesh.top_radius = 0.3
	snow_mesh.bottom_radius = 2.0
	snow_mesh.height = 3.0
	snow.mesh = snow_mesh

	var snow_mat = StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.95, 0.97, 1.0)
	snow.material_override = snow_mat
	snow.position.y = 10.5

	mountain.add_child(snow)

	return mountain

func _create_bird() -> Node3D:
	var bird = Node3D.new()
	bird.name = "Bird"

	# Body
	var body = MeshInstance3D.new()
	var body_mesh = SphereMesh.new()
	body_mesh.radius = 0.3
	body_mesh.height = 0.5
	body.mesh = body_mesh

	var bird_mat = StandardMaterial3D.new()
	bird_mat.albedo_color = Color(0.2, 0.2, 0.2)
	body.material_override = bird_mat

	bird.add_child(body)

	# Wings
	var wing_mat = StandardMaterial3D.new()
	wing_mat.albedo_color = Color(0.3, 0.3, 0.3)

	for side in [-1, 1]:
		var wing = MeshInstance3D.new()
		var wing_mesh = BoxMesh.new()
		wing_mesh.size = Vector3(0.8, 0.05, 0.3)
		wing.mesh = wing_mesh
		wing.material_override = wing_mat
		wing.position.x = side * 0.5

		bird.add_child(wing)

	# Fly high and move
	bird.position.y = 15

	var script = GDScript.new()
	script.source_code = """
extends Node3D
var time = 0.0
var start_pos = Vector3.ZERO
func _ready():
	start_pos = position
func _process(delta):
	time += delta
	position.x = start_pos.x + sin(time * 0.3) * 30
	position.z = start_pos.z + cos(time * 0.3) * 30
	position.y = start_pos.y + sin(time * 2) * 2
	# Wing flap
	for i in range(1, get_child_count()):
		get_child(i).rotation.z = sin(time * 8) * 0.5
	# Face direction
	rotation.y = time * 0.3 + PI/2
"""
	script.reload()
	bird.set_script(script)

	return bird

func _create_rock() -> Node3D:
	var rock = Node3D.new()
	rock.name = "Rock"

	var rock_mesh = MeshInstance3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = 0.8 + randf() * 0.4
	mesh.height = mesh.radius * 1.5
	rock_mesh.mesh = mesh

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.38, 0.35)
	mat.roughness = 1.0
	rock_mesh.material_override = mat

	rock_mesh.scale = Vector3(1.0 + randf() * 0.3, 0.7 + randf() * 0.3, 1.0 + randf() * 0.3)
	rock_mesh.position.y = mesh.radius * 0.3

	rock.add_child(rock_mesh)

	return rock

func _create_bush() -> Node3D:
	var bush = Node3D.new()
	bush.name = "Bush"

	var bush_mat = StandardMaterial3D.new()
	bush_mat.albedo_color = Color(0.15, 0.4, 0.1)

	for i in range(5):
		var sphere = MeshInstance3D.new()
		var mesh = SphereMesh.new()
		mesh.radius = 0.4 + randf() * 0.3
		mesh.height = mesh.radius * 2
		sphere.mesh = mesh
		sphere.material_override = bush_mat

		sphere.position = Vector3(
			randf() * 0.6 - 0.3,
			mesh.radius * 0.8,
			randf() * 0.6 - 0.3
		)

		bush.add_child(sphere)

	return bush

func _create_star() -> Node3D:
	var star = Node3D.new()
	star.name = "Star"

	var star_mat = StandardMaterial3D.new()
	star_mat.albedo_color = Color(1.0, 1.0, 0.5)
	star_mat.emission_enabled = true
	star_mat.emission = Color(1.0, 0.95, 0.5)
	star_mat.emission_energy_multiplier = 1.5

	# Create star shape with boxes
	var center = MeshInstance3D.new()
	var center_mesh = SphereMesh.new()
	center_mesh.radius = 0.5
	center_mesh.height = 1.0
	center.mesh = center_mesh
	center.material_override = star_mat

	star.add_child(center)

	for i in range(5):
		var point = MeshInstance3D.new()
		var point_mesh = BoxMesh.new()
		point_mesh.size = Vector3(0.3, 1.2, 0.3)
		point.mesh = point_mesh
		point.material_override = star_mat

		var angle = i * TAU / 5 - PI/2
		point.position = Vector3(cos(angle) * 0.8, sin(angle) * 0.8, 0)
		point.rotation.z = angle

		star.add_child(point)

	star.position.y = 25

	var script = GDScript.new()
	script.source_code = """
extends Node3D
func _process(delta):
	rotate_y(delta * 0.5)
	rotate_z(delta * 0.3)
"""
	script.reload()
	star.set_script(script)

	return star
