extends Node
## Connects WebSocket client to Object Spawner

func _ready() -> void:
	var ws_client = get_node_or_null("../WebSocketClient")
	var spawner = get_node_or_null("../ObjectSpawner")

	if ws_client and spawner:
		ws_client.object_spawn_requested.connect(spawner.spawn_object)
		print("SpawnConnector: Connected WebSocket to ObjectSpawner")
	else:
		push_error("SpawnConnector: Could not find WebSocketClient or ObjectSpawner")
