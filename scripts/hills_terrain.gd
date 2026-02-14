extends MeshInstance3D
## Generates rolling hills terrain like the Windows 95 "Bliss" wallpaper

@export var terrain_size: float = 200.0
@export var terrain_resolution: int = 128
@export var hill_height: float = 8.0
@export var hill_scale: float = 0.02

func _ready() -> void:
	_generate_terrain()

func _generate_terrain() -> void:
	var plane_mesh = PlaneMesh.new()
	plane_mesh.size = Vector2(terrain_size, terrain_size)
	plane_mesh.subdivide_width = terrain_resolution
	plane_mesh.subdivide_depth = terrain_resolution

	# Convert to ArrayMesh so we can modify vertices
	var array_mesh = ArrayMesh.new()
	var surface_arrays = plane_mesh.get_mesh_arrays()

	var vertices: PackedVector3Array = surface_arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = surface_arrays[Mesh.ARRAY_NORMAL]

	# Modify vertices to create rolling hills
	for i in range(vertices.size()):
		var v = vertices[i]
		var height = _get_hill_height(v.x, v.z)
		vertices[i] = Vector3(v.x, height, v.z)

	# Recalculate normals
	normals = _calculate_normals(vertices, surface_arrays[Mesh.ARRAY_INDEX])

	surface_arrays[Mesh.ARRAY_VERTEX] = vertices
	surface_arrays[Mesh.ARRAY_NORMAL] = normals

	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_arrays)

	# Create grass material for terrain
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.28, 0.52, 0.15)  # Vibrant green like Bliss
	material.roughness = 0.9

	array_mesh.surface_set_material(0, material)
	mesh = array_mesh

func _get_hill_height(x: float, z: float) -> float:
	# Multiple overlapping sine waves for natural rolling hills
	var height = 0.0

	# Large rolling hills
	height += sin(x * hill_scale * 0.5) * cos(z * hill_scale * 0.4) * hill_height
	height += sin(x * hill_scale * 0.3 + 1.0) * cos(z * hill_scale * 0.6 + 0.5) * hill_height * 0.6

	# Medium undulations
	height += sin(x * hill_scale * 1.2 + 2.0) * cos(z * hill_scale * 0.8 + 1.0) * hill_height * 0.3

	# Small bumps
	height += sin(x * hill_scale * 2.5) * cos(z * hill_scale * 2.0) * hill_height * 0.1

	# Offset so we're mostly above zero
	height += hill_height * 0.5

	return height

# Get height at any world position (for grass placement)
func get_height_at(x: float, z: float) -> float:
	return _get_hill_height(x, z)

func _calculate_normals(vertices: PackedVector3Array, indices: PackedInt32Array) -> PackedVector3Array:
	var normals = PackedVector3Array()
	normals.resize(vertices.size())

	# Initialize normals to zero
	for i in range(normals.size()):
		normals[i] = Vector3.ZERO

	# Calculate face normals and accumulate
	for i in range(0, indices.size(), 3):
		var i0 = indices[i]
		var i1 = indices[i + 1]
		var i2 = indices[i + 2]

		var v0 = vertices[i0]
		var v1 = vertices[i1]
		var v2 = vertices[i2]

		var edge1 = v1 - v0
		var edge2 = v2 - v0
		var face_normal = edge1.cross(edge2).normalized()

		normals[i0] += face_normal
		normals[i1] += face_normal
		normals[i2] += face_normal

	# Normalize all normals
	for i in range(normals.size()):
		normals[i] = normals[i].normalized()

	return normals
