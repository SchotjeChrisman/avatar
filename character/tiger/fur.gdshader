shader_type spatial;
// One of the shells that together make fur: the surface, pushed outwards, with
// only the cross-sections of the strands left. They are short, blunt and lean
// every way, like the wool of a plush toy.
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx, shadows_disabled;

uniform sampler2D base_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// Red is the length, green and blue mark the model's left and right eyelid.
uniform sampler2D fur_length : hint_default_white, filter_linear_mipmap, repeat_enable;
// How far out this shell is: 0 at the skin, 1 at the tips.
uniform float height : hint_range(0.0, 1.0);
// Metres, where fur_length is white.
uniform float longest = 0.026;
// The length on the texture is cut off here. At the edge of the knit it runs up
// to the cream's, which the knit's own scale would turn into spikes.
uniform float most : hint_range(0.0, 1.0) = 1.0;
// Where fur_length is almost white the wool is shaggy: this much longer still,
// and with thicker strands, so fewer of them.
uniform float shag_longer = 1.4;
uniform float shag_hairs = 290.0;
// Strands and tufts along one side of the texture.
uniform float hairs = 420.0;
uniform float tufts = 260.0;
// How much shorter the wool is between the tufts.
uniform float gaps : hint_range(0.0, 1.0) = 0.2;
// Strand widths a strand leans over on its way up.
uniform float lean = 2.8;
// How round the light makes each strand.
uniform float roundness = 0.9;
// How much lighter or darker one strand is than the next.
uniform float shades = 0.32;
uniform float thickness = 0.42;
uniform float droop = 0.25;
uniform float root_shade = 0.4;
uniform float tip_light = 1.0;

// How far the model's left and right eye are closed, 0 to 1.
instance uniform vec2 eyes_closed = vec2(0.0);

float random(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float smooth_random(vec2 place) {
	vec2 cell = floor(place);
	vec2 part = smoothstep(0.0, 1.0, fract(place));
	return mix(
			mix(random(cell), random(cell + vec2(1.0, 0.0)), part.x),
			mix(random(cell + vec2(0.0, 1.0)), random(cell + vec2(1.0, 1.0)), part.x), part.y);
}

// Layers of strands that lean different ways.
const int LAYERS = 3;

// A closed eye is a stitched line, like the mouth: thread along the edges of
// the eyelids, and fur around it short enough not to cover it.
const float THREAD_BEGINS = 0.975;
const float THREAD_THICKNESS = 0.003;
const vec3 THREAD_COLOR = vec3(0.045, 0.022, 0.012);

// 1 at the edge of a closed eyelid, less farther away or while it is still open.
float closed_edge(vec3 marked) {
	return min(dot(marked.gb, eyes_closed), 1.0);
}

float shaggy(vec3 marked) {
	return smoothstep(0.75, 0.97, marked.r);
}

float length_here(vec3 marked) {
	float beside_eye = 1.0 - smoothstep(0.8, THREAD_BEGINS, closed_edge(marked));
	return min(marked.r, most) * mix(1.0, shag_longer, shaggy(marked)) * beside_eye;
}

// Where this shell cuts through one layer of strands: the middle of the strand
// in xy, how far inside it in z, above 0 inside, and its own shade in w.
// The strands of a layer all lean one way. Layers that lean different ways
// give a pile in which every strand can be told from its neighbours.
vec4 strand(vec2 place, float seed, float turn, float tuft) {
	place += lean * height * height * vec2(cos(turn), sin(turn));
	vec2 cell = floor(place);
	float reach = tuft * mix(0.65, 1.0, random(cell + seed));
	vec2 away = 0.7 * (vec2(random(cell + seed + 7.0), random(cell + seed + 19.0)) - 0.5);
	vec2 from_middle = fract(place) - 0.5 - 0.3 * away - 0.4 * away * height;
	// Wool ends blunt, so the strand stays thick until near its tip.
	float left = 1.0 - height / reach;
	float inside = thickness * sqrt(max(left, 0.0)) - length(from_middle) - step(left, 0.0);
	return vec4(from_middle / thickness, inside, random(cell + seed + 41.0));
}

void vertex() {
	vec3 marked = textureLod(fur_length, UV, 0.0).rgb;
	float thread = THREAD_THICKNESS * smoothstep(0.8, THREAD_BEGINS, closed_edge(marked));
	float reach = (length_here(marked) * longest + thread) * height;
	vec3 down = (inverse(MODEL_MATRIX) * vec4(0.0, -1.0, 0.0, 0.0)).xyz;
	VERTEX += normalize(NORMAL + down * droop * height) * reach;
}

void fragment() {
	vec3 marked = texture(fur_length, UV).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	vec2 tuft_place = UV * tufts;
	float tuft = 1.0 - gaps * smoothstep(0.25, 0.75, smooth_random(tuft_place));
	// Which way it leans turns slowly over the cloth, so no layer shows as rows.
	float turn = TAU * smooth_random(tuft_place * 0.35 + 31.0);
	vec4 nearest = vec4(0.0, 0.0, -1.0, 0.0);
	for (int layer = 0; layer < LAYERS; layer++) {
		float part = float(layer) / float(LAYERS);
		float angle = 0.9 * float(layer) + 0.4;
		mat2 turned = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
		// One layer after the other goes over to the thicker strands, which hides the change.
		float across = shaggy(marked) > part + 0.17 ? shag_hairs : hairs;
		vec4 found = strand(turned * UV * across, 53.0 * float(layer), turn + TAU * part, tuft);
		found.xy = found.xy * turned;
		nearest = found.z > nearest.z ? found : nearest;
	}
	bool is_thread = closed_edge(marked) > THREAD_BEGINS;
	if (!is_thread && (nearest.z <= 0.0 || length_here(marked) < 0.02)) {
		discard;
	}
	// Dark deep between the tufts, light on top of them.
	float light = mix(root_shade, tip_light, height);
	ALBEDO = texture(base_color, UV).rgb * light * (1.0 + shades * (nearest.w - 0.5));
	NORMAL = normalize(NORMAL + roundness * (TANGENT * nearest.x - BINORMAL * nearest.y));
	if (is_thread) {
		ALBEDO = THREAD_COLOR;
	}
	RIM = 0.15 * height;
	RIM_TINT = 0.7;
}
