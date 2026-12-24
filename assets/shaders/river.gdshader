// A river that flows (River): ported to Godot 4 from Waterways' river
// shader by Kasper Arnklit Frandsen (MIT License, see THIRD_PARTY.md).
// Two layers of a normal map slide downstream along the flow and swap
// phase, so the water runs without the pattern stretching; foam gathers
// where the flow is fast or the water thin; colour and clarity follow the
// depth of water over the bed, and the bed shows through, bent.
// Targets: Forward+ and Mobile read the depth and the screen behind; the
// browser's Compatibility renderer takes a plainer, opaque path.
// Per-vertex flow from River.build_mesh in COLOR: r, g the flow in UV space
// (0.5 still), b the foam it brings, a a phase offset.
shader_type spatial;
render_mode depth_draw_always, specular_schlick_ggx, cull_back;

group_uniforms surface;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
// Normal map tiling, in pattern repeats per UV unit (across, along).
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.12;
// Metres over which the water's edge fades into the bank.
uniform float edge_fade : hint_range(0.0, 2.0) = 0.4;
group_uniforms;

group_uniforms colour;
uniform vec3 near_color : source_color = vec3(0.30, 0.38, 0.28);
uniform vec3 far_color : source_color = vec3(0.05, 0.13, 0.13);
// Depth (m) at which the water reaches far_color, and how it eases there.
uniform float color_depth : hint_range(0.1, 20.0) = 2.4;
// Depth (m) the eye sees down through, and how far the bed is bent.
uniform float clarity : hint_range(0.1, 20.0) = 1.6;
uniform float refraction : hint_range(0.0, 0.2) = 0.03;
group_uniforms;

group_uniforms flow;
// Pattern cycles per second, and the flow's strength in UV units per cycle.
uniform float flow_speed : hint_range(0.0, 4.0) = 0.6;
uniform float flow_strength : hint_range(0.0, 4.0) = 1.0;
group_uniforms;

group_uniforms foam;
uniform vec3 foam_color : source_color = vec3(0.86, 0.88, 0.84);
uniform float foam_amount : hint_range(0.0, 4.0) = 1.6;
uniform float foam_smoothness : hint_range(0.0, 1.0) = 0.35;
group_uniforms;

group_uniforms flood;
// 0 the river as it runs, 1 the river in its anger: mud, foam, speed.
uniform float fury : hint_range(0.0, 1.0) = 0.0;
// A wave coming down it: z of the crest, height, reach behind and before (m).
uniform vec4 bore = vec4(0.0, 0.0, 7.0, 2.4);
// Blood the stream carries: x, z, radius (m), strength.
uniform vec4 stains[8];
uniform int stain_count = 0;
group_uniforms;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec4 flow_data;
varying vec3 at;
// How much of the wave stands here, 1 on its crest and all down its face.
varying float crest;

// Waterways' FlowUVW: the UV moved back along the flow by how far through
// its cycle this phase is, plus a jump each cycle so the repeats differ;
// z is the phase's weight, 0 as it resets and 1 halfway.
vec3 flow_uvw(vec2 uv_in, vec2 flow, vec2 jump, vec2 tiling, float time, bool phase_b) {
	float offset = phase_b ? 0.5 : 0.0;
	float progress = fract(time + offset);
	vec3 uvw;
	uvw.xy = uv_in - flow * (progress - 0.5);
	uvw.xy *= tiling;
	uvw.xy += offset;
	uvw.xy += (time - progress) * jump;
	uvw.z = 1.0 - abs(1.0 - 2.0 * progress);
	return uvw;
}

// Distance from the camera to whatever opaque surface is under screen point [uv].
float scene_distance(vec2 uv, mat4 inv_projection) {
	float d = textureLod(depth_tex, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 ndc = vec4(uv * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
#else
	vec4 ndc = vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	vec4 v = inv_projection * ndc;
	return -v.z / v.w;
}

void vertex() {
	flow_data = COLOR;
	float d = VERTEX.z - bore.x;
	float w = d > 0.0 ? bore.z : bore.w;
	float k = d / w;
	// Ragged along the crest, as a wave in a river bed is.
	float tall = bore.y * (0.86 + 0.1 * sin(VERTEX.x * 0.8 + TIME * 2.6) + 0.06 * sin(VERTEX.x * 2.3 - TIME * 3.7));
	float h = tall * exp(-k * k);
	VERTEX.y += h + fury * 0.05 * (sin(VERTEX.x * 1.1 + TIME * 3.1) + sin(VERTEX.z * 0.9 + TIME * 4.3));
	NORMAL = normalize(NORMAL + vec3(0.0, 0.0, 2.0 * k / w * h));
	crest = bore.y > 0.01 ? exp(-k * k * (d > 0.0 ? 3.0 : 0.7)) * min(bore.y, 1.0) : 0.0;
	at = VERTEX;
}

void fragment() {
	vec2 flow = (flow_data.rg - 0.5) * 2.0 * flow_strength;
	float time = TIME * flow_speed + flow_data.a;
	vec3 a = flow_uvw(UV, flow, vec2(0.24, 0.2083333), uv_scale, time, false);
	vec3 b = flow_uvw(UV, flow, vec2(0.24, 0.2083333), uv_scale, time, true);
	vec3 a2 = flow_uvw(UV, flow, vec2(0.20, 0.25), uv_scale * 2.3, time, false);
	vec3 b2 = flow_uvw(UV, flow, vec2(0.20, 0.25), uv_scale * 2.3, time, true);
	vec2 n = texture(normal_tex, a.xy).rg * a.z + texture(normal_tex, b.xy).rg * b.z;
	vec2 n2 = texture(normal_tex, a2.xy).rg * a2.z + texture(normal_tex, b2.xy).rg * b2.z;
	NORMAL_MAP = vec3(mix(n, n2, 0.35), 1.0);
	NORMAL_MAP_DEPTH = normal_scale;
	float fbm = texture(foam_tex, a.xy).r * a.z + texture(foam_tex, b.xy).r * b.z;
	fbm *= texture(foam_tex, a2.xy).r * a2.z + texture(foam_tex, b2.xy).r * b2.z;
	fbm = clamp(fbm * foam_amount * 2.0 - 0.5 / foam_amount, 0.0, 1.0);
	float mask = clamp(flow_data.b + fury * 0.55 + crest * 0.95, 0.0, 1.0);
	// Waterways' blend of soft foam (the noise thinned by the mask) and
	// sharp foam (only where the noise rises past what the mask leaves).
	float foam = mix(clamp(fbm - (1.0 - mask), 0.0, 1.0), clamp(fbm * mask, 0.0, 1.0), foam_smoothness);
	foam = clamp(foam + crest * crest * (0.25 + 0.9 * fbm), 0.0, 1.0);
	// The dead have reddened it.
	float blood = 0.0;
	for (int i = 0; i < stain_count; i++) {
		float r = length((at.xz - stains[i].xy) * vec2(1.0, 0.62)) / max(stains[i].z, 0.01);
		blood += stains[i].w * smoothstep(1.0, 0.1, r + (fbm - 0.4) * 0.5);
	}
	blood = clamp(blood, 0.0, 0.85);
	vec3 near_now = mix(near_color, vec3(0.2, 0.15, 0.09), fury * 0.7);
	vec3 far_now = mix(far_color, vec3(0.075, 0.055, 0.035), fury * 0.7);
	near_now = mix(near_now, vec3(0.2, 0.012, 0.008), blood);
	far_now = mix(far_now, vec3(0.09, 0.006, 0.005), blood);
	SPECULAR = 0.25;
	ROUGHNESS = mix(roughness, 0.6, foam);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// No reading the scene behind: a deep, slightly see-through river.
	ALBEDO = mix(mix(near_now, far_now, 0.7), foam_color, foam);
	ALPHA = 0.92;
#else
	float under = scene_distance(SCREEN_UV, INV_PROJECTION_MATRIX);
	float depth = max(under + VERTEX.z, 0.0);
	vec2 bent = SCREEN_UV - (n - 0.5) * refraction * normal_scale;
	float bent_under = scene_distance(bent, INV_PROJECTION_MATRIX);
	if (bent_under < -VERTEX.z) {
		// What is under the bent point is in front of the water: no bend.
		bent = SCREEN_UV;
	} else {
		depth = max(bent_under + VERTEX.z, 0.0);
	}
	float shade = smoothstep(0.0, 1.0, clamp(depth / color_depth, 0.0, 1.0));
	float see = 1.0 - clamp(depth / mix(clarity, 0.35, max(fury, blood)) + foam, 0.0, 1.0);
	vec3 body = mix(near_now, far_now, shade);
	ALBEDO = mix(body, foam_color, foam) * (1.0 - see);
	EMISSION = textureLod(screen_tex, bent, roughness * 4.0).rgb * see;
	ALPHA = clamp(depth / edge_fade, 0.0, 1.0);
#endif
}
