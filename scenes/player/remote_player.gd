extends CharacterBody3D

@onready var multiplayer_synchronizer: MultiplayerSynchronizer = $MultiplayerSynchronizer

func _ready():
	add_to_group("Remote_Player")

	multiplayer_synchronizer.set_multiplayer_authority(multiplayer.get_unique_id())
	#camera.current = is_multiplayer_authority()

	#print("[PLAYER] :: _ready :: setting terrain", get_node(terrain))
	#var voxel_terrain : VoxelTerrain = get_node(terrain)
	#print("[PLAYER] :: _ready :: voxel_terrain is ", voxel_terrain)
	var voxel_terrain = get_tree().get_first_node_in_group("VoxelTerrain")
	var _voxel_tool = voxel_terrain.get_voxel_tool()
	
	var _mp := get_tree().get_multiplayer()
	# Needed
	#voxel_viewer.set_network_peer_id(multiplayer.get_unique_id())
	
	# Needed for client by voxel
	#if multiplayer.get_unique_id() == 1:
	#	voxel_viewer.requires_data_block_notifications = true

@rpc("any_peer", "call_remote", "unreliable", 0)
func receive_position(pos: Vector3):
	position = pos

# rpc duplicate from player to avoid checksum error
@rpc("any_peer", "call_local", "reliable")
func request_dig(voxel_pos: Vector3):
	var _b = voxel_pos
	pass

@rpc("authority", "call_local", "reliable")
func confirm_dig(voxel_pos: Vector3i):
	var _b = voxel_pos
	pass
