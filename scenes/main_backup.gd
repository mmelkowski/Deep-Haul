# main.gd
extends CanvasLayer

const IP_ADRESS : String = "127.0.0.1"
const PORT : int = 1027

"""
func _on_host_pressed() -> void:
	NetworkManager.host_game()


func _on_join_pressed() -> void:
	NetworkManager.join_game(IP_ADRESS)
"""
"""
@export var world_scene_path : String # res://scenes/world/world.tscn

func _ready():
	# Listen for when the network is ready
	NetworkManager.game_ready.connect(_on_game_ready)

func _on_game_ready():
	# Server tells all clients to load the world
	if not multiplayer.is_server():
		return
		
	# Tell only the newly connected peers, not everyone
	for peer_id in multiplayer.get_peers():
		load_world.rpc_id(peer_id)
	
	if get_tree().current_scene.name != "world":
		load_world()


@rpc("authority", "call_local", "reliable")
func load_world():
	get_tree().change_scene_to_file(world_scene_path)
"""
