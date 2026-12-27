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

#include "res://assets/shaders/coding.gdshaderinc"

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
// The mud it carries, thick and thin, and the foam it beats out of it.
uniform vec3 mud_deep : source_color = vec3(0.23, 0.165, 0.105);
uniform vec3 mud_light : source_color = vec3(0.47, 0.375, 0.265);
uniform vec3 froth_color : source_color = vec3(0.83, 0.77, 0.67);
// How fast it tears along (m/s), and the metres one repeat of the foam noise
// covers across and along it, for its boils and for its threads of foam.
uniform float torrent : hint_range(0.0, 12.0) = 3.6;
uniform vec2 boil_size = vec2(11.0, 19.0);
uniform vec2 thread_size = vec2(4.1, 7.3);
// How high its chop stands (m), and how far its crest leans over (m a metre).
uniform float chop : hint_range(0.0, 0.5) = 0.075;
uniform float lean : hint_range(0.0, 2.0) = 0.8;
// It lies down round the eye, or a man up to his chest would look out from
// under it: how much of it is left there, and from how far (m) it is whole.
uniform float chop_by_eye : hint_range(0.0, 1.0) = 0.2;
uniform float chop_whole_at : hint_range(1.0, 40.0) = 8.0;
// Metres of water the eye sees into it, and in which it foams against a thing.
uniform float murk : hint_range(0.01, 1.0) = 0.09;
uniform float beat : hint_range(0.01, 2.0) = 0.4;
// A wave coming down it: z of the crest, height, reach behind and before (m).
uniform vec4 bore = vec4(0.0, 0.0, 7.0, 2.4);
// Blood the stream carries: x, z, radius (m), strength.
uniform vec4 stains[8];
uniform int stain_count = 0;
group_uniforms;

// Where it runs out into the sea: it is gone at the first of these heights
// (m, its own space) and whole at the second.
uniform vec2 outfall = vec2(-1000.0, -999.0);

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

// How dull a flood's surface is, broken as it is by silt and small spray.
const float TURBID = 0.3;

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

// The flood at [p] (metres across, metres downstream): x how much foam lies
// there, y how light the mud is, zw the bend of its surface as a normal map.
// It goes by at one speed, so nothing stretches and one phase is enough.
vec4 torrent_at(vec2 p, float breaking) {
	float run = TIME * torrent;
	float boil = texture(foam_tex, (p - vec2(0.0, run)) / boil_size).r;
	// The small rides on the large, a little faster, and is bent by it.
	vec2 q = (p - vec2(0.0, run * 1.25)) / thread_size + (boil - 0.5) * 0.1;
	float fine = texture(foam_tex, q).r;
	float grain = texture(foam_tex, q * 4.3 + 0.37).r;
	// Threads: thin lines where the noise passes its middle; rafts: the tops.
	float thread = 1.0 - smoothstep(0.0, 0.035 + 0.05 * boil + 0.1 * breaking, abs(fine - 0.5));
	float raft = smoothstep(0.62, 0.75, boil * 0.55 + fine * 0.5 + 0.3 * breaking);
	float foam = max(thread * smoothstep(0.38, 0.62, boil + 0.4 * breaking), raft);
	// Bubbles eat holes in it.
	foam *= smoothstep(0.42, 0.6, grain + 0.12 * raft + 0.2 * breaking);
	vec2 bend = mix(texture(normal_tex, (p - vec2(0.0, run)) / boil_size * 1.7).rg, texture(normal_tex, q * 1.9).rg, 0.6);
	return vec4(foam, smoothstep(0.3, 0.75, boil * 0.7 + fine * 0.3), bend);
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
	// The chop of the flood: short seas across one another, all of them going
	// down with it. (x: the height; y, z: its slope along x and z.)
	vec3 c1 = vec3(0.9, 0.75, 3.2), c2 = vec3(-0.55, 1.15, 4.4), c3 = vec3(1.7, 0.4, 2.6);
	vec3 seas = vec3(0.0);
	float p1 = dot(c1, vec3(VERTEX.xz, TIME)), p2 = dot(c2, vec3(VERTEX.xz, TIME)), p3 = dot(c3, vec3(VERTEX.xz, TIME));
	seas += vec3(sin(p1), c1.xy * cos(p1)) + vec3(sin(p2), c2.xy * cos(p2)) + 0.6 * vec3(sin(p3), c3.xy * cos(p3));
	float off = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, CAMERA_POSITION_WORLD.xz);
	seas *= fury * chop * mix(chop_by_eye, 1.0, smoothstep(1.0, chop_whole_at, off));
	at = VERTEX;
	VERTEX.y += h + seas.x;
	// The crest leans over its own foot, downstream.
	VERTEX.z -= lean * tall * exp(-k * k * 4.0);
	NORMAL = normalize(NORMAL + vec3(-seas.y, 0.0, 2.0 * k / w * h - seas.z));
	crest = bore.y > 0.01 ? exp(-k * k * (d > 0.0 ? 3.0 : 0.7)) * min(bore.y, 1.0) : 0.0;
	at.y = VERTEX.y;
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
	n = mix(n, n2, 0.35);
	// (Off, it costs one test: the river is in its anger once in the game.)
	float wild = clamp(fury + crest, 0.0, 1.0);
	vec4 rage = vec4(0.0, 0.5, 0.5, 0.5);
	if (wild > 0.0) {
		rage = torrent_at(vec2(at.x, -at.z), crest);
		n = mix(n, rage.zw, wild * 0.8);
	}
	NORMAL_MAP = vec3(n, 1.0);
	NORMAL_MAP_DEPTH = normal_scale * (1.0 + 0.8 * wild);
	float fbm = texture(foam_tex, a.xy).r * a.z + texture(foam_tex, b.xy).r * b.z;
	fbm *= texture(foam_tex, a2.xy).r * a2.z + texture(foam_tex, b2.xy).r * b2.z;
	fbm = clamp(fbm * foam_amount * 2.0 - 0.5 / foam_amount, 0.0, 1.0);
	float mask = clamp(flow_data.b, 0.0, 1.0);
	// Waterways' blend of soft foam (the noise thinned by the mask) and
	// sharp foam (only where the noise rises past what the mask leaves).
	float foam = mix(clamp(fbm - (1.0 - mask), 0.0, 1.0), clamp(fbm * mask, 0.0, 1.0), foam_smoothness);
	foam = mix(foam, rage.x, wild);
	// The dead have reddened it.
	float blood = 0.0;
	for (int i = 0; i < stain_count; i++) {
		float r = length((at.xz - stains[i].xy) * vec2(1.0, 0.62)) / max(stains[i].z, 0.01);
		blood += stains[i].w * smoothstep(1.0, 0.1, r + (fbm - 0.4) * 0.5);
	}
	blood = clamp(blood, 0.0, 0.8);
	vec3 mud = mix(web_lin(mud_deep), web_lin(mud_light), rage.y);
	vec3 near_now = mix(web_lin(near_color), mud, wild);
	vec3 far_now = mix(web_lin(far_color), mud, wild);
	vec3 foam_now = mix(web_lin(foam_color), web_lin(froth_color), wild);
	near_now = mix(near_now, vec3(0.105, 0.02, 0.013), blood);
	far_now = mix(far_now, vec3(0.05, 0.011, 0.008), blood);
	SPECULAR = 0.25;
	ROUGHNESS = mix(mix(roughness, TURBID, wild), 0.7, foam);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// No reading the scene behind: a deep, slightly see-through river.
	ALBEDO = web_out(mix(mix(near_now, far_now, 0.7), foam_now, foam));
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
	// It foams against whatever stands in its way.
	foam = max(foam, wild * (1.0 - smoothstep(0.0, beat, depth)) * (0.45 + 0.55 * smoothstep(0.35, 0.6, fbm)));
	float see = 1.0 - clamp(depth / mix(mix(clarity, 0.35, blood), murk, wild) + foam, 0.0, 1.0);
	vec3 body = mix(near_now, far_now, shade);
	ALBEDO = web_out(mix(body, foam_now, foam) * (1.0 - see));
	EMISSION = textureLod(screen_tex, bent, roughness * 4.0).rgb * see;
	ALPHA = clamp(depth / mix(edge_fade, murk, wild), 0.0, 1.0);
#endif
	ALPHA *= smoothstep(outfall.x, outfall.y, at.y + (fbm - 0.3) * 0.12);
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.25
#include "res://assets/shaders/web_light.gdshaderinc"
