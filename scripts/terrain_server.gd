extends VoxelLodTerrain

func _ready():
	# Must be called before terrain processes
	#area_edit_notification_enabled = true
	pass
"""
func _on_area_edited(origin: Vector3i, size: Vector3i):
	if not multiplayer.is_server():
		return
	var peers = get_viewer_network_peer_ids_in_area(origin, size)
	for peer_id in peers:
		_send_edit_to_client.rpc_id(peer_id, origin, size)

@rpc("authority", "call_remote", "reliable")
func _send_edit_to_client(_origin: Vector3i, _size: Vector3i):
	pass  # VoxelTerrainMultiplayerSynchronizer handles the actual data
"""
