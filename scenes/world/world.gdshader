shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform int u_transition_mask = 0;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_texture : filter_linear_mipmap, repeat_enable;

uniform float texture_scale = 0.5;
uniform float blend_sharpness = 4.0;
uniform float random_rotation_strength = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 rotate_uv(vec2 uv, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	vec2 center = vec2(0.5);
	uv -= center;
	uv = vec2(uv.x * c - uv.y * s, uv.x * s + uv.y * c);
	uv += center;
	return uv;
}

vec2 get_rotated_uv(vec2 uv) {
	vec2 cell = floor(uv);
	float angle = hash(cell) * 3.14159 * 2.0 * random_rotation_strength;
	return rotate_uv(fract(uv), angle);
}

float get_transvoxel_secondary_factor(int idata) {
	int transition_mask = u_transition_mask & 0xff;
	int cell_border_mask = (idata >> 0) & 63;
	int vertex_border_mask = (idata >> 8) & 63;
	int m = transition_mask & cell_border_mask;
	float t = float(m != 0);
	t *= float((vertex_border_mask & ~transition_mask) == 0);
	return t;
}

vec3 get_transvoxel_position(vec3 vertex_pos, vec4 fdata) {
	int idata = floatBitsToInt(fdata.a);

	float secondary_factor = get_transvoxel_secondary_factor(idata);
	vec3 secondary_position = fdata.xyz;
	vec3 pos = mix(vertex_pos, secondary_position, secondary_factor);

	int itransition = (idata >> 16) & 0xff;
	float transition_cull = float(itransition == 0 || (itransition & u_transition_mask) != 0);
	pos *= transition_cull;

	return pos;
}

void vertex() {
	VERTEX = get_transvoxel_position(VERTEX, CUSTOM0);
}

void fragment() {
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);

	vec3 blend = pow(abs(world_normal), vec3(blend_sharpness));
	blend = blend / (blend.x + blend.y + blend.z);

	vec2 uv_x = world_pos.zy * texture_scale;
	vec2 uv_y = world_pos.xz * texture_scale;
	vec2 uv_z = world_pos.xy * texture_scale;

	vec4 albedo = texture(albedo_texture, get_rotated_uv(uv_x)) * blend.x
				+ texture(albedo_texture, get_rotated_uv(uv_y)) * blend.y
				+ texture(albedo_texture, get_rotated_uv(uv_z)) * blend.z;

	vec3 normal = normalize(
		  (texture(normal_texture, get_rotated_uv(uv_x)).rgb * 2.0 - 1.0) * blend.x
		+ (texture(normal_texture, get_rotated_uv(uv_y)).rgb * 2.0 - 1.0) * blend.y
		+ (texture(normal_texture, get_rotated_uv(uv_z)).rgb * 2.0 - 1.0) * blend.z
	);

	float roughness = texture(roughness_texture, get_rotated_uv(uv_x)).r * blend.x
					+ texture(roughness_texture, get_rotated_uv(uv_y)).r * blend.y
					+ texture(roughness_texture, get_rotated_uv(uv_z)).r * blend.z;

	float ao = texture(ao_texture, get_rotated_uv(uv_x)).r * blend.x
			 + texture(ao_texture, get_rotated_uv(uv_y)).r * blend.y
			 + texture(ao_texture, get_rotated_uv(uv_z)).r * blend.z;

	ALBEDO = albedo.rgb * ao;
	NORMAL_MAP = normal * 0.5 + 0.5;
	ROUGHNESS = roughness;
	AO = ao;
}