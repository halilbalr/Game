// Photoscanned stones (Poly Haven, CC0; see Scans and tools/polyhaven/models.py):
// the scan's colour, normal and ARM maps read through the mesh's own UVs,
// the colour toned to the place's stone (as the photographed walls are), each
// stone a little lighter or warmer than the next, and dust (or, with moss,
// green) settled on the faces that look up and round its foot, where it
// meets the ground: there the scan's own dark underside would read as a
// gap under a floating stone.
//
// Targets every renderer (Forward+, Mobile, Compatibility). Three texture
// reads a pixel, no loops, no branches but on uniforms; the mesh carries its
// tangents, so the normal map goes straight to NORMAL_MAP.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

#include "res://assets/shaders/coding.gdshaderinc"

#include "world_common.gdshaderinc"

group_uniforms scan;
uniform sampler2D scan_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D scan_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D scan_arm : hint_default_white, filter_linear_mipmap_anisotropic;
// The scan's mean colour (linear), which toning divides by.
uniform vec3 scan_mean = vec3(0.3);
group_uniforms;
// The colour of the place's stone, and how far the scan is drawn to it.
uniform vec3 tone : source_color = vec3(0.56, 0.53, 0.47);
uniform float tone_amount : hint_range(0.0, 1.0) = 0.7;
// How much one stone differs from the next (lighter, darker, warmer).
uniform float variation : hint_range(0.0, 0.5) = 0.16;
// Dust (or moss) on the upward faces: its colour, and how much of the top
// it covers (0: none).
uniform vec3 dust_color : source_color = vec3(0.55, 0.47, 0.34);
uniform float dust : hint_range(0.0, 1.0) = 0.35;
uniform float bump : hint_range(0.0, 2.0) = 1.0;
// How high the ground's soil climbs a stone's foot, in the mesh's own units
// (the ground is its y = 0, its footprint 0.6 across), and how much of it.
uniform float contact : hint_range(0.0, 0.2) = 0.06;
uniform float contact_amount : hint_range(0.0, 1.0) = 0.8;

// One number per stone, from where it lies: no two alike.
varying flat float stone_id;
varying vec3 up_nrm;
// Height over the ground in the mesh's own units.
varying float over_ground;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	stone_id = hash21(origin.xz * 0.37 + origin.y);
	up_nrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	over_ground = VERTEX.y;
}

void fragment() {
	vec3 a = web_lin(texture(scan_albedo, UV).rgb);
	vec3 arm = texture(scan_arm, UV).rgb;
	vec3 t = web_lin(tone) * (1.0 + (stone_id - 0.5) * 2.0 * variation);
	// Some stones warmer, some greyer.
	t = mix(t, t * vec3(1.07, 0.98, 0.88), step(0.68, fract(stone_id * 7.31)) * 0.7);
	vec3 col = photo_tone(a, scan_mean, t, tone_amount);
	// Settled on the tops, broken up by the stone's own light and dark.
	float lum = dot(photo_ratio(a, scan_mean), vec3(0.33));
	float top = smoothstep(0.45, 0.9, up_nrm.y + (lum - 1.0) * 0.35 + (arm.r - 0.7) * 0.3);
	// At the foot: soil, ragged with the stone's own light and dark.
	float foot = 1.0 - smoothstep(0.0, contact, over_ground + (lum - 1.0) * contact * 0.5);
	float settle = max(dust * top, contact_amount * foot);
	ALBEDO = web_out(mix(col, web_lin(dust_color), settle));
	ROUGHNESS = mix(clamp(arm.g, 0.45, 1.0), 1.0, settle);
	METALLIC = 0.0;
	SPECULAR = 0.35;
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.4;
	NORMAL_MAP = texture(scan_normal, UV).rgb;
	NORMAL_MAP_DEPTH = bump * (1.0 - settle * 0.6);
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.35
#include "res://assets/shaders/web_light.gdshaderinc"
