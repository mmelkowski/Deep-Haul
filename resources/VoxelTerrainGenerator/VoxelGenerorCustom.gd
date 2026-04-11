# TODO Attempt to fix the no volume shape appearing
extends VoxelGeneratorScript

const TERRAIN_HEIGHT = 0.0  # Y level of the surface

func _get_used_channels_mask() -> int:
	return 1 << VoxelBuffer.CHANNEL_SDF

func _generate_block(buffer: VoxelBuffer, origin_in_voxels: Vector3i, lod: int) -> void:
	var size = buffer.get_size()
	var lod_scale = 1 << lod  # Voxels are larger at higher LODs

	for z in size.z:
		for x in size.x:
			for y in size.y:
				var world_y = (origin_in_voxels.y + y) * lod_scale
				# Proper SDF gradient: distance to surface, clamped
				var sdf = clamp(float(world_y) - TERRAIN_HEIGHT, -1.0, 1.0)
				buffer.set_voxel_f(sdf, x, y, z, VoxelBuffer.CHANNEL_SDF)
