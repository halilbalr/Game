// What a leaf looks like, for leaves.gdshader (trees) and bush.gdshader:
// sprigs from assets/foliage/leaves.png (tools/foliage/bake_leaves.py), whose
// red is how light a leaf is, green and blue its slope, alpha where there is
// any leaf. Light falls through it, and fire takes it (Fire.take_tree).
#include "res://assets/shaders/coding.gdshaderinc"

uniform sampler2D leaf_tex : filter_linear_mipmap, repeat_disable;
uniform vec2 leaf_size = vec2(1536.0, 768.0);
uniform vec3 twig : source_color = vec3(0.24, 0.18, 0.12);
// How far fire has had it: 0 green, 1 black and thin.
uniform float scorch : hint_range(0.0, 1.0) = 0.0;
uniform float shine_through = 0.4;

varying vec3 where;

void fragment() {
	vec4 leaf = texture(leaf_tex, UV);
	// Far off, where a whole sprig is a few pixels, its mean is thinner than its
	// leaves: made up for, so a tree does not go bald with distance.
	vec2 px = UV * leaf_size;
	float level = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	float there = leaf.a * (1.0 + 0.12 * max(level - 4.0, 0.0));
	if (there < 0.49 + 0.3 * scorch * (0.5 + fract(UV2.x * 7.3))) {
		discard;
	}
	float is_leaf = smoothstep(0.17, 0.27, leaf.r);
	float light = clamp((leaf.r - 0.3) / 0.7, 0.0, 1.0);
	vec3 green = COLOR.rgb * mix(0.28, 1.5, light);
	// The palest are yellower, as young leaves and old ones are.
	green = mix(green, green * vec3(1.25, 1.08, 0.6), smoothstep(0.72, 1.0, light) * 0.5);
	vec3 col = mix(web_lin(twig), green, is_leaf);
	float patch_ = 0.5 + 0.5 * sin(where.x * 2.3 + 1.7 * sin(where.y * 1.9)) * sin(where.z * 2.6 + where.y * 1.3);
	float burnt = smoothstep(0.0, 0.35, scorch * 1.35 - patch_ * 0.35);
	col = mix(col, vec3(0.05, 0.035, 0.025), burnt * 0.94);
	EMISSION = web_out(vec3(1.6, 0.38, 0.05) * burnt * smoothstep(0.72, 1.0, patch_ * (0.86 + 0.14 * sin(TIME * 3.0 + where.x * 5.0))));
	ALBEDO = web_out(col);
	// The normals stand out from the crown, not from the card: a tree is lit as
	// one round thing, each leaf a little its own way.
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) {
		n = -n;
	}
	vec2 slope = (leaf.gb - 0.5) * 2.0;
	NORMAL = normalize(n + (normalize(dFdx(VERTEX) + 1e-7) * slope.x + normalize(-dFdy(VERTEX) + 1e-7) * slope.y) * 0.7 * smoothstep(4.5, 1.5, level));
	ROUGHNESS = mix(0.85, 0.6, is_leaf * (1.0 - burnt));
	SPECULAR = 0.2 * COLOR.a;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.55;
	BACKLIGHT = web_out(green * vec3(1.1, 1.25, 0.5) * shine_through * is_leaf * (1.0 - burnt) * COLOR.a);
}

#define WEB_LIGHT
#define WEB_SPECULAR 0.2
#include "res://assets/shaders/web_light.gdshaderinc"
