// What stands in the pit among the dead (BloodPit): milk, wine, water, blood.
// Rings run out from where it is poured in, it lies darker under the walls,
// and the earth it soaks into stains its edge.
shader_type spatial;
render_mode shadows_disabled;

#include "res://assets/shaders/coding.gdshaderinc"
#include "world_common.gdshaderinc"

uniform vec3 stuff : source_color = vec3(0.4, 0.37, 0.28);
// The light it keeps of its own where none falls (blood).
uniform vec3 glow : source_color = vec3(0.0);
uniform vec3 earth : source_color = vec3(0.12, 0.09, 0.065);
// Where something runs into it, in its own plane (m from the middle), and how
// much of it: 0 none.
uniform vec3 poured = vec3(0.0);
// Half the pit's side (m).
uniform float half_side = 0.4;

varying vec2 on;

float rings(vec2 p) {
	float d = distance(p, poured.xy);
	float run = sin(d * 95.0 - TIME * 16.0) * exp(-d * 7.0) * poured.z;
	return run + 0.35 * (vnoise(p * 9.0 + vec2(TIME * 0.21, -TIME * 0.16)) - 0.5) * (0.35 + poured.z);
}

void vertex() {
	on = VERTEX.xz * length(MODEL_MATRIX[0].xyz);
	WORLD_UV(VERTEX, NORMAL, MODEL_MATRIX)
}

void fragment() {
	vec2 e = vec2(0.008, 0.0);
	float h = rings(on);
	vec2 slope = vec2(rings(on + e.xy) - h, rings(on + e.yx) - h);
	// How near a wall.
	float off = half_side - max(abs(on.x), abs(on.y)) + 0.03 * (fbm(on * 14.0) - 0.5);
	float shade = mix(0.32, 1.0, smoothstep(0.0, 0.26, off));
	vec3 col = mix(web_lin(earth), web_lin(stuff), smoothstep(0.012, 0.07, off));
	// It does not mix at once: what was poured last lies in clouds in it.
	col *= 0.86 + 0.28 * fbm(on * 7.0 + h * 0.6);
	ALBEDO = web_out(col * shade);
	EMISSION = web_out(web_lin(glow) * shade);
	ROUGHNESS = 0.08;
	SPECULAR = 0.55;
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * 0.55);
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.55
#include "res://assets/shaders/web_light.gdshaderinc"
