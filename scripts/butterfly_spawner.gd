extends Node3D

@export var butterfly_count: int = 20
@export var spawn_radius: float = 40.0
@export var fly_height_min: float = 5.0
@export var fly_height_max: float = 15.0

var butterflies: Array[Butterfly] = []

# Hill parameters (must match terrain)
var hill_height: float = 8.0
var hill_scale: float = 0.02

class Butterfly:
	var mesh_instance: MeshInstance3D
	var position: Vector3
	var target_position: Vector3
	var speed: float
	var wing_phase: float
	var color: Color

	func _init() -> void:
		wing_phase = randf() * TAU

func _ready() -> void:
	_create_butterflies()

func _create_butterflies() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 54321

	var colors = [
		Color(1.0, 0.5, 0.1),   # Orange monarch
		Color(0.2, 0.4, 0.9),   # Blue morpho
		Color(1.0, 1.0, 0.2),   # Yellow swallowtail
		Color(0.9, 0.2, 0.4),   # Pink/red
		Color(1.0, 1.0, 1.0),   # White cabbage
		Color(0.6, 0.2, 0.8),   # Purple emperor
	]

	for i in range(butterfly_count):
		var butterfly = Butterfly.new()

		var angle = rng.randf() * TAU
		var distance = rng.randf() * spawn_radius
		var x = cos(angle) * distance
		var z = sin(angle) * distance
		var terrain_y = _get_hill_height(x, z)

		butterfly.position = Vector3(
			x,
			terrain_y + rng.randf_range(fly_height_min, fly_height_max),
			z
		)

		butterfly.target_position = _random_target(rng)
		butterfly.speed = rng.randf_range(2.0, 4.0)
		butterfly.wing_phase = rng.randf() * TAU
		butterfly.color = colors[rng.randi() % colors.size()]

		butterfly.mesh_instance = _create_butterfly_mesh(butterfly.color)
		butterfly.mesh_instance.position = butterfly.position
		add_child(butterfly.mesh_instance)

		butterflies.append(butterfly)

func _create_butterfly_mesh(color: Color) -> MeshInstance3D:
	var mesh_instance = MeshInstance3D.new()
	var immediate_mesh = ImmediateMesh.new()
	mesh_instance.mesh = immediate_mesh

	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.3
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	mesh_instance.material_override = material
	return mesh_instance

func _random_target(rng: RandomNumberGenerator) -> Vector3:
	var angle = rng.randf() * TAU
	var distance = rng.randf() * spawn_radius
	var x = cos(angle) * distance
	var z = sin(angle) * distance
	var terrain_y = _get_hill_height(x, z)
	return Vector3(
		x,
		terrain_y + rng.randf_range(fly_height_min, fly_height_max),
		z
	)

func _get_hill_height(x: float, z: float) -> float:
	var height = 0.0
	height += sin(x * hill_scale * 0.5) * cos(z * hill_scale * 0.4) * hill_height
	height += sin(x * hill_scale * 0.3 + 1.0) * cos(z * hill_scale * 0.6 + 0.5) * hill_height * 0.6
	height += sin(x * hill_scale * 1.2 + 2.0) * cos(z * hill_scale * 0.8 + 1.0) * hill_height * 0.3
	height += sin(x * hill_scale * 2.5) * cos(z * hill_scale * 2.0) * hill_height * 0.1
	height += hill_height * 0.5
	return height

func _process(delta: float) -> void:
	var rng = RandomNumberGenerator.new()

	for butterfly in butterflies:
		var direction = (butterfly.target_position - butterfly.position)
		var distance = direction.length()

		if distance < 0.5:
			butterfly.target_position = _random_target(rng)
		else:
			direction = direction.normalized()
			var movement = direction * butterfly.speed * delta

			var wobble = Vector3(
				sin(Time.get_ticks_msec() * 0.005 + butterfly.wing_phase) * 0.3,
				sin(Time.get_ticks_msec() * 0.007 + butterfly.wing_phase) * 0.2,
				cos(Time.get_ticks_msec() * 0.006 + butterfly.wing_phase) * 0.3
			) * delta

			butterfly.position += movement + wobble

		butterfly.wing_phase += delta * 15.0
		butterfly.mesh_instance.position = butterfly.position

		if direction.length() > 0.01:
			var look_target = butterfly.position + direction
			look_target.y = butterfly.position.y
			if butterfly.position.distance_to(look_target) > 0.01:
				butterfly.mesh_instance.look_at(look_target, Vector3.UP)

		_update_butterfly_mesh(butterfly)

func _update_butterfly_mesh(butterfly: Butterfly) -> void:
	var immediate_mesh = butterfly.mesh_instance.mesh as ImmediateMesh
	if immediate_mesh == null:
		return

	immediate_mesh.clear_surfaces()

	var wing_angle = sin(butterfly.wing_phase) * 0.7
	var wing_width = 0.2

	immediate_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)

	var left_wing_tip = Vector3(-wing_width * cos(wing_angle), wing_width * sin(wing_angle), 0)
	immediate_mesh.surface_add_vertex(Vector3(0, 0, 0.06))
	immediate_mesh.surface_add_vertex(left_wing_tip + Vector3(0, 0, 0.06))
	immediate_mesh.surface_add_vertex(left_wing_tip + Vector3(0, 0, -0.06))

	immediate_mesh.surface_add_vertex(Vector3(0, 0, 0.06))
	immediate_mesh.surface_add_vertex(left_wing_tip + Vector3(0, 0, -0.06))
	immediate_mesh.surface_add_vertex(Vector3(0, 0, -0.06))

	var right_wing_tip = Vector3(wing_width * cos(wing_angle), wing_width * sin(wing_angle), 0)
	immediate_mesh.surface_add_vertex(Vector3(0, 0, 0.06))
	immediate_mesh.surface_add_vertex(Vector3(0, 0, -0.06))
	immediate_mesh.surface_add_vertex(right_wing_tip + Vector3(0, 0, -0.06))

	immediate_mesh.surface_add_vertex(Vector3(0, 0, 0.06))
	immediate_mesh.surface_add_vertex(right_wing_tip + Vector3(0, 0, -0.06))
	immediate_mesh.surface_add_vertex(right_wing_tip + Vector3(0, 0, 0.06))

	var body_size = 0.025
	immediate_mesh.surface_add_vertex(Vector3(-body_size, 0, 0.1))
	immediate_mesh.surface_add_vertex(Vector3(body_size, 0, 0.1))
	immediate_mesh.surface_add_vertex(Vector3(0, 0, -0.1))

	immediate_mesh.surface_end()
