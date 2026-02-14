extends Node3D
## Creates visible wind gust effects that travel across the grassfield

@export var gust_count: int = 5
@export var field_size: float = 40.0
@export var gust_speed: float = 8.0
@export var gust_interval: float = 3.0

var gusts: Array[WindGust] = []
var time_since_gust: float = 0.0
var grass_material: ShaderMaterial

class WindGust:
	var position: Vector3
	var direction: Vector3
	var speed: float
	var strength: float
	var lifetime: float
	var max_lifetime: float

func _ready() -> void:
	# Try to get reference to grass material for wind effect sync
	var grassfield = get_parent().get_node_or_null("Grassfield")
	if grassfield and grassfield.grass_material:
		grass_material = grassfield.grass_material

func _process(delta: float) -> void:
	time_since_gust += delta

	# Spawn new gusts periodically
	if time_since_gust >= gust_interval and gusts.size() < gust_count:
		_spawn_gust()
		time_since_gust = 0.0

	# Update existing gusts
	var gusts_to_remove: Array[int] = []

	for i in range(gusts.size()):
		var gust = gusts[i]
		gust.lifetime += delta
		gust.position += gust.direction * gust.speed * delta

		# Check if gust has left the field or expired
		if gust.lifetime > gust.max_lifetime:
			gusts_to_remove.append(i)
		elif abs(gust.position.x) > field_size * 1.5 or abs(gust.position.z) > field_size * 1.5:
			gusts_to_remove.append(i)

	# Remove expired gusts (reverse order to maintain indices)
	for i in range(gusts_to_remove.size() - 1, -1, -1):
		gusts.remove_at(gusts_to_remove[i])

	# Update grass shader with combined wind effect
	_update_wind_shader()

func _spawn_gust() -> void:
	var gust = WindGust.new()

	# Random edge position to start from
	var rng = RandomNumberGenerator.new()
	rng.randomize()

	var edge = rng.randi() % 4
	match edge:
		0:  # Left edge
			gust.position = Vector3(-field_size, 0, rng.randf_range(-field_size, field_size))
			gust.direction = Vector3(1, 0, rng.randf_range(-0.3, 0.3)).normalized()
		1:  # Right edge
			gust.position = Vector3(field_size, 0, rng.randf_range(-field_size, field_size))
			gust.direction = Vector3(-1, 0, rng.randf_range(-0.3, 0.3)).normalized()
		2:  # Front edge
			gust.position = Vector3(rng.randf_range(-field_size, field_size), 0, -field_size)
			gust.direction = Vector3(rng.randf_range(-0.3, 0.3), 0, 1).normalized()
		3:  # Back edge
			gust.position = Vector3(rng.randf_range(-field_size, field_size), 0, field_size)
			gust.direction = Vector3(rng.randf_range(-0.3, 0.3), 0, -1).normalized()

	gust.speed = gust_speed * rng.randf_range(0.7, 1.3)
	gust.strength = rng.randf_range(0.3, 0.8)
	gust.lifetime = 0.0
	gust.max_lifetime = (field_size * 3.0) / gust.speed

	gusts.append(gust)

func _update_wind_shader() -> void:
	if grass_material == null:
		return

	# Calculate combined wind strength from all gusts
	var combined_strength = 0.3  # Base wind

	for gust in gusts:
		# Wind strength falls off with lifetime (gust dissipates)
		var life_factor = 1.0 - (gust.lifetime / gust.max_lifetime)
		combined_strength += gust.strength * life_factor * 0.3

	combined_strength = clamp(combined_strength, 0.1, 1.0)

	# Update shader parameters
	grass_material.set_shader_parameter("wind_strength", combined_strength)
