extends Node3D

#@onready var spawner: MultiplayerSpawner = $MultiplayerSpawner
#@onready var players_root: Node = $Players
#@onready var voxel_terrain: VoxelTerrain = %VoxelTerrain
#@onready var _light : DirectionalLight3D = $DirectionalLight3D
#@onready var _characters_container : Node = $Players
#@export var player_scene: PackedScene


func _ready():
	# To be used by network manager
	#print("[WORLD] NetworkManager.register_world(self)")
	#NetworkManager.register_world(self)

	print("[WORLD]::_ready::is_server: ", multiplayer.is_server())
	$VoxelTerrain.add_to_group("VoxelTerrain")
	"""
	# Set spawn function so spawner.spawn(peer_id) knows what to create
	spawner.spawn_function = func(peer_id):
		var player = player_scene.instantiate()
		player.name = str(peer_id)
		player.set_multiplayer_authority(int(peer_id))
		return player

	spawner.spawned.connect(func(node):
		print("[WORLD] spawner replicated node: ", node.name)
	)
	"""

"""
func remove_player_for(peer_id: int):
	_remove_player(peer_id)


func _spawn_player(peer_id: int):
	if players_root.get_node_or_null(str(peer_id)) != null:
		print("[WORLD][ERROR] player already exists for peer: ", peer_id)
		return
	print("[WORLD] spawning player for peer: ", peer_id)
	# Use spawner.spawn() instead of add_child directly
	var player = spawner.spawn(peer_id)
	print("[WORLD] player: ", player)
	print("[WORLD] player spawned via spawner: ", player.name if player else "FAILED")

func _remove_player(peer_id: int):
	var player = players_root.get_node_or_null(str(peer_id))
	if player:
		player.queue_free()
		print("[WORLD] removed player: ", peer_id)
"""
