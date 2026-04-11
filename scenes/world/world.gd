extends Node3D


func _ready():
	# Add terrain to group to be retreived by player script for digging
	$VoxelTerrain.add_to_group("VoxelTerrain")
	$VoxelTerrain.scale = Vector3(0.25, 0.25, 0.25)
