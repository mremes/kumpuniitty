extends Node
## WebSocket client that connects to the web drawing server

signal object_spawn_requested(object_type: String, confidence: float)

@export var server_url: String = "ws://localhost:9080"
@export var auto_reconnect: bool = true
@export var reconnect_delay: float = 2.0

var socket: WebSocketPeer
var connected: bool = false

func _ready() -> void:
	socket = WebSocketPeer.new()
	_connect_to_server()

func _connect_to_server() -> void:
	var err = socket.connect_to_url(server_url)
	if err != OK:
		print("WebSocket: Failed to connect to ", server_url)
		if auto_reconnect:
			await get_tree().create_timer(reconnect_delay).timeout
			_connect_to_server()
	else:
		print("WebSocket: Connecting to ", server_url)

func _process(_delta: float) -> void:
	socket.poll()

	var state = socket.get_ready_state()

	match state:
		WebSocketPeer.STATE_OPEN:
			if not connected:
				connected = true
				print("WebSocket: Connected to drawing server!")

			while socket.get_available_packet_count():
				var packet = socket.get_packet()
				_handle_message(packet.get_string_from_utf8())

		WebSocketPeer.STATE_CLOSING:
			pass

		WebSocketPeer.STATE_CLOSED:
			if connected:
				connected = false
				var code = socket.get_close_code()
				print("WebSocket: Disconnected with code ", code)

				if auto_reconnect:
					await get_tree().create_timer(reconnect_delay).timeout
					_connect_to_server()

func _handle_message(message: String) -> void:
	var json = JSON.new()
	var error = json.parse(message)

	if error != OK:
		print("WebSocket: Invalid JSON received")
		return

	var data = json.data

	if data.has("type") and data.type == "spawn":
		var object_type = data.get("object", "rock")
		var confidence = data.get("confidence", 0.5)
		print("WebSocket: Spawn request - ", object_type, " (", confidence * 100, "% confidence)")
		object_spawn_requested.emit(object_type, confidence)

func send_message(data: Dictionary) -> void:
	if connected:
		socket.send_text(JSON.stringify(data))
