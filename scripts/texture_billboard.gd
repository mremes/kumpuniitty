extends Node3D
## Spawns a 2D textured plane (billboard) in the 3D world

@export var texture_path: String = "res://textures/rose.png"
@export var billboard_size: Vector2 = Vector2(3.0, 4.0)
@export var spawn_position: Vector3 = Vector3(0, 0, 0)
@export var face_camera: bool = true

var mesh_instance: MeshInstance3D

# Hill parameters (must match terrain)
var hill_height: float = 8.0
var hill_scale: float = 0.02

func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	spawn_texture_billboard()

func spawn_texture_billboard() -> void:
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "TextureBillboard"

	# Create a quad mesh
	var quad = QuadMesh.new()
	quad.size = billboard_size
	mesh_instance.mesh = quad

	# Create material with the texture
	var material = StandardMaterial3D.new()

	# Try to load the texture
	if ResourceLoader.exists(texture_path):
		var texture = load(texture_path)
		material.albedo_texture = texture
		print("Loaded texture: ", texture_path)
	else:
		# Fallback: white with transparency
		material.albedo_color = Color(1, 1, 1, 1)
		push_warning("Texture not found: ", texture_path, " - Please save the rose image there")

	# Make it double-sided and transparent
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5

	# Optional: billboard mode (always face camera)
	if face_camera:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED

	# Disable shading for flat look (like the original drawing)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	mesh_instance.material_override = material

	# Position on terrain
	var pos = spawn_position
	if pos == Vector3.ZERO:
		pos = Vector3(5, 0, 5)  # Default position

	# Get terrain height
	pos.y = _get_hill_height(pos.x, pos.z) + billboard_size.y / 2

	mesh_instance.position = pos

	add_child(mesh_instance)

	# Animate spawn
	var original_scale = mesh_instance.scale
	mesh_instance.scale = Vector3.ZERO

	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property(mesh_instance, "scale", original_scale, 0.8)

	print("Spawned texture billboard at: ", pos)

func _get_hill_height(x: float, z: float) -> float:
	var height = 0.0
	height += sin(x * hill_scale * 0.5) * cos(z * hill_scale * 0.4) * hill_height
	height += sin(x * hill_scale * 0.3 + 1.0) * cos(z * hill_scale * 0.6 + 0.5) * hill_height * 0.6
	height += sin(x * hill_scale * 1.2 + 2.0) * cos(z * hill_scale * 0.8 + 1.0) * hill_height * 0.3
	height += sin(x * hill_scale * 2.5) * cos(z * hill_scale * 2.0) * hill_height * 0.1
	height += hill_height * 0.5
	return height
