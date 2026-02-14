extends MultiMeshInstance3D

@export var grass_material: ShaderMaterial
@export var grass_mesh: Mesh
@export var grass_count: int = 80000
@export var spawn_radius: float = 80.0
@export var grass_height_min: float = 0.2
@export var grass_height_max: float = 0.4

# Hill parameters (must match hills_terrain.gd)
var hill_height: float = 8.0
var hill_scale: float = 0.02

func _ready() -> void:
	# Wait a frame to ensure terrain is ready
	await get_tree().process_frame
	_generate_grassfield()

func _generate_grassfield() -> void:
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D

	if grass_mesh and grass_material:
		grass_mesh.surface_set_material(0, grass_material)

	mm.mesh = grass_mesh
	mm.instance_count = grass_count

	var rng = RandomNumberGenerator.new()
	rng.seed = 12345

	for i in range(grass_count):
		# Random position within square area
		var x = rng.randf_range(-spawn_radius, spawn_radius)
		var z = rng.randf_range(-spawn_radius, spawn_radius)

		# Get terrain height at this position
		var terrain_y = _get_hill_height(x, z)

		var rotation_y = rng.randf() * TAU
		var height_scale = rng.randf_range(grass_height_min, grass_height_max) / 0.5
		var width_scale = rng.randf_range(0.8, 1.2)

		var transform = Transform3D()
		transform = transform.rotated(Vector3.UP, rotation_y)
		transform = transform.scaled(Vector3(width_scale, height_scale, width_scale))
		transform.origin = Vector3(x, terrain_y + height_scale * 0.25, z)

		mm.set_instance_transform(i, transform)

	multimesh = mm
	print("Generated ", grass_count, " grass blades on hills")

func _get_hill_height(x: float, z: float) -> float:
	var height = 0.0
	height += sin(x * hill_scale * 0.5) * cos(z * hill_scale * 0.4) * hill_height
	height += sin(x * hill_scale * 0.3 + 1.0) * cos(z * hill_scale * 0.6 + 0.5) * hill_height * 0.6
	height += sin(x * hill_scale * 1.2 + 2.0) * cos(z * hill_scale * 0.8 + 1.0) * hill_height * 0.3
	height += sin(x * hill_scale * 2.5) * cos(z * hill_scale * 2.0) * hill_height * 0.1
	height += hill_height * 0.5
	return height
