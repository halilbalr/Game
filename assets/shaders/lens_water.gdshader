// Water drops on the lens (see src/ui/lens_water.gd). Each drop is a bead of
// water a finger's breadth before the eye: a small, blurred picture of the
// whole view turned about, out of focus and soft at its edge, so that it is
// bright below where the sky falls and dark above; a fresh splash also runs
// a sheet of water across the whole view, rippling it. Runs on every
// renderer, as a canvas shader reading the screen.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
// x, y in screen UV, radius as a share of the screen height, life 1..0.
uniform vec4 drops[24];
uniform float sheet = 0.0;
uniform float aspect = 1.78;
// How much of the view a drop holds, and how far its picture is blurred, as
// shares of the screen.
const float HOLDS = 0.30;
const float BLUR = 0.022;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 in_drop = uv;
	float wet = 0.0;
	float glint = 0.0;
	float shade = 0.0;
	for (int i = 0; i < 24; i++) {
		vec4 d = drops[i];
		if (d.w <= 0.0) {
			continue;
		}
		vec2 o = (uv - d.xy) * vec2(aspect, 1.0);
		// A drying drop shrinks and flattens; a running one is drawn out above.
		float r = d.z * (0.55 + 0.45 * d.w);
		if (dot(o, o) > r * r * 2.2) {
			continue;
		}
		o.y *= o.y < 0.0 ? 0.78 : 1.0;
		// No two alike, and none of them round.
		float turn = atan(o.y, o.x);
		float h = float(i) * 2.4;
		float k = length(o) / (r * (1.0 + 0.13 * sin(turn * 2.0 + h) + 0.08 * sin(turn * 3.0 + h * 1.7)));
		float here = smoothstep(1.0, 0.62, k) * smoothstep(0.0, 0.25, d.w);
		if (here > wet) {
			wet = here;
			in_drop = d.xy + vec2(-o.x / aspect, -o.y) / r * HOLDS * (0.6 + 0.4 * k);
			shade = smoothstep(0.55, 1.0, k);
			glint = smoothstep(0.4, 0.0, length(o / r - vec2(-0.25, -0.4)));
		}
	}
	vec3 c = vec3(0.0);
	if (wet > 0.0) {
		vec2 e = vec2(BLUR / aspect, BLUR);
		in_drop = clamp(in_drop, vec2(0.03), vec2(0.97));
		c = (texture(screen_tex, in_drop + e * vec2(0.9, 0.3)).rgb + texture(screen_tex, in_drop + e * vec2(-0.3, 0.9)).rgb
			+ texture(screen_tex, in_drop + e * vec2(-0.9, -0.3)).rgb + texture(screen_tex, in_drop + e * vec2(0.3, -0.9)).rgb) * 0.25;
		c = c * (1.0 - 0.16 * shade) + c * glint * 0.35 + vec3(glint * 0.05);
	}
	if (sheet > 0.0) {
		vec2 ripple = vec2(sin(uv.y * 38.0 + TIME * 9.0), cos(uv.x * 31.0 - TIME * 7.0)) * 0.007 * sheet;
		vec2 suv = clamp(uv + ripple, vec2(0.001), vec2(0.999));
		// Smeared by the running water: a few taps around the point.
		vec2 s = vec2(0.006, 0.004) * sheet;
		vec3 run = (texture(screen_tex, suv).rgb + texture(screen_tex, suv + s).rgb + texture(screen_tex, suv - s).rgb
			+ texture(screen_tex, suv + vec2(s.x, -s.y)).rgb) * 0.25 + vec3(0.02, 0.04, 0.05) * sheet;
		c = mix(run, c, wet);
	}
	COLOR = vec4(c, max(wet * 0.92, step(0.001, sheet)));
}
