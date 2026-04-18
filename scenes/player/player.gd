extends CharacterBody3D

var speed
const WALK_SPEED = 5.0
const SPRINT_SPEED = 8.0
const JUMP_VELOCITY = 4.8
const SENSITIVITY = 0.004

# Bob variables
const BOB_FREQ = 2.4
const BOB_AMP = 0.08
var t_bob = 0.0

# FOV variables
const BASE_FOV = 75.0
const FOV_CHANGE = 1.5

var gravity = 9.8

# dig var
var dig_size :float = 3.0 #1.5  # TODO change size of hole and grid size
var max_distance = 3.0  # maximum dig location from player

# Node var
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var dig_marker: Marker3D = $Head/Camera3D/DigMarker
@onready var voxel_viewer: VoxelViewer = $VoxelViewer

@export var terrain : NodePath
@export var prefix : String = ""  # added in front of print to debug client/server log

# Terrain
var voxel_terrain: VoxelLodTerrain
var voxel_tool: VoxelTool

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready():
	add_to_group("Player")

	camera.current = is_multiplayer_authority()
	if multiplayer.get_unique_id() == 1:
		prefix = "Server: "
	else:
		prefix = "client: "
	#var voxel_terrain : VoxelTerrain = get_node(terrain)
	voxel_terrain = get_tree().get_first_node_in_group("VoxelTerrain")
	voxel_tool = voxel_terrain.get_voxel_tool()
	print(prefix, "[PLAYER] ready:: id: ", multiplayer.get_unique_id(),"::voxel_terrain:: ", type_string(typeof(voxel_terrain)))

	# Needed
	voxel_viewer.set_network_peer_id(multiplayer.get_unique_id())

	print(prefix, 
		"[PLAYER] ready, authority: ", is_multiplayer_authority(),
		" id: ", multiplayer.get_unique_id())
	
	# Needed for client by voxel
	if multiplayer.get_unique_id() == 1:
		voxel_viewer.requires_data_block_notifications = true

	# if is a remote char
	if not is_multiplayer_authority():
		voxel_viewer.requires_visuals = false
		voxel_viewer.requires_collisions = false
		voxel_viewer.set_network_peer_id(multiplayer.get_unique_id())
		voxel_viewer.set_requires_data_block_notifications(true)

func _unhandled_input(event):
	if not is_multiplayer_authority():
		return  # only handle input for owned player

	if event is InputEventMouseMotion:
		head.rotate_y(-event.relative.x * SENSITIVITY)
		camera.rotate_x(-event.relative.y * SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-90), deg_to_rad(90))

	# TODO remove at some point
	if Input.is_action_just_pressed("mouse_capture_mode_toggle"):
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE: 
			Input.mouse_mode = Input.MOUSE_MODE_CONFINED
		elif Input.mouse_mode == Input.MOUSE_MODE_CONFINED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; 


func _physics_process(delta):
	if not is_multiplayer_authority():
		return  # only simulate physics for owned player

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	if Input.is_action_pressed("sprint"):
		speed = SPRINT_SPEED
	else:
		speed = WALK_SPEED

	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (head.transform.basis * transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if is_on_floor():
		if direction:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 7.0)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 7.0)
	else:
		velocity.x = lerp(velocity.x, direction.x * speed, delta * 3.0)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * 3.0)

	t_bob += delta * velocity.length() * float(is_on_floor())
	camera.transform.origin = _headbob(t_bob)

	var velocity_clamped = clamp(velocity.length(), 0.5, SPRINT_SPEED * 2)
	var target_fov = BASE_FOV + FOV_CHANGE * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)

	move_and_slide()

	if Input.is_action_just_pressed("dig"):
		#voxel_tool.mode = VoxelTool.MODE_REMOVE
		#voxel_tool.do_sphere(dig_marker.global_position, 2.0)
		try_dig()
		

	elif Input.is_action_just_pressed("quit"):
		get_tree().quit()
		
	# send data to server
	#update_server.rpc_id(1, global_position, rotation.y, velocity)
	var mp := get_tree().get_multiplayer()
	if mp.has_multiplayer_peer():
		# Broadcast our position to other peers.
		# Note, for other peers, this is a different script (remote_character.gd).
		rpc(&"receive_position", position)


@rpc("authority", "call_remote", "unreliable")
func receive_position(_unused_pos: Vector3):
	# We currently don't expect this to be called. The actual targetted script is different.
	# I had to define it otherwise Godot throws a lot of errors everytime I call the RPC...
	#push_error("Didn't expect to receive RPC position")
	pass
	# Don't know why I need this but without the player is not sync

func _headbob(time) -> Vector3:
	var pos = Vector3.ZERO
	pos.y = sin(time * BOB_FREQ) * BOB_AMP
	pos.x = cos(time * BOB_FREQ / 2) * BOB_AMP
	return pos


func get_dig_position():
	# 1. Get the current physics state
	var space_state = get_world_3d().direct_space_state
	
	# 2. Define the start and end points
	# Start at the camera, end 'max_distance' meters in front of it
	var start = camera.global_position
	var end = start + (-camera.global_transform.basis.z * max_distance)
	
	# 3. Configure the query
	# TODO look into voxel_tool.raycast --> might be a better tool
	var query = PhysicsRayQueryParameters3D.create(start, end)
	# Optional: Prevent the ray from hitting the player itself
	query.exclude = [self.get_rid()] 
	
	# 4. Cast the ray
	var result = space_state.intersect_ray(query)
	
	# 5. Handle the result
	if result:
		# 'position' is the exact Vector3 coordinate of the surface
		return result.position
	
	return null # Hit nothing


func get_dig_position_voxeltool():
	# TODO might work but now show way off position 
	var start = camera.global_position
	var end = start + (-camera.global_transform.basis.z * max_distance)
	var raycast_result : VoxelRaycastResult = voxel_tool.raycast(start, end, max_distance)
	if raycast_result:
		return raycast_result.position
	return null

func try_dig():
	if not is_multiplayer_authority():
		return
	
	# Get raycast intersect camera and world
	var pos = get_dig_position()
	if not pos:
		print(prefix, "[PLAYER]::try_dig:: dig pos not found")
		return

	# Convert to local space due to scaling the voxel terrain
	var local_pos = voxel_terrain.to_local(pos)

	# The client sends the 'request' to the Server (ID 1)
	request_dig.rpc_id(1, local_pos, dig_size)


@rpc("any_peer", "call_local", "reliable")
func request_dig(voxel_pos: Vector3, req_dig_size:float):
	# 1. VALIDATION
	# This runs ONLY on the Server
	if not multiplayer.is_server():
		return
	
	# 2. APPLY TO TERRAIN
	voxel_tool.mode = VoxelTool.MODE_REMOVE

	voxel_tool.do_sphere(voxel_pos, req_dig_size)
	#voxel_tool.do_sphere(dig_marker.global_position, 2.0)z
	
	# 3. BROADCAST (for supplementary )
	#confirm_dig.rpc(voxel_pos)
"""
@rpc("authority", "call_local", "reliable")
func confirm_dig(voxel_pos: Vector3i):
	# This runs on EVERYONE (Host and all Clients)
	# Use this to play a particle effect or sound at the location
	pass
	#print(voxel_pos)
"""
